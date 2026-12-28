; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Index select, first launch, 22 loads a thread for long rows.
; LDS 20592 B, kernarg 24 B, code 38580 B.
bits 64

    db 0x70, 0x50, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x08, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf410a100, 0xf8000008    ; 00024: s_load_b96 s[4:6], s[0:1], 0x8 nv
    dd 0x9302ff72, 0x0004000c    ; 0002c: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x8b038f72    ; 00034: s_and_b32 s3, ttmp6, 15
    dd 0x81028102    ; 00038: s_add_co_i32 s2, s2, 1
    dd 0xb887199c    ; 0003c: s_getreg_b32 s7, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96020275    ; 00040: s_mul_i32 s2, ttmp9, s2
    dd 0xbf8704d9    ; 00044: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81030203    ; 00048: s_add_co_i32 s3, s3, s2
    dd 0xbf068007    ; 0004c: s_cmp_eq_u32 s7, 0
    dd 0x98030375    ; 00050: s_cselect_b32 s3, ttmp9, s3
    dd 0xbfc70000    ; 00054: s_wait_kmcnt 0x0
    dd 0x96020405    ; 00058: s_mul_i32 s2, s5, s4
    dd 0xbf090203    ; 0005c: s_cmp_ge_u32 s3, s2
    dd 0xbfa2001e    ; 00060: s_cbranch_scc1 30
    dd 0xbe826505    ; 00064: s_cvt_f32_u32 s2, s5
    dd 0x81840580    ; 00068: s_sub_co_i32 s4, 0, s5
    dd 0xbf87029a    ; 0006c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 00070: v_s_rcp_f32 s2, s2
    dd 0xa202ff02, 0x4f7ffffe    ; 00078: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 00080: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 00084: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 00088: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 0008c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 00090: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 00094: s_add_co_i32 s2, s2, s4
    dd 0xbf870499    ; 00098: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96820203    ; 0009c: s_mul_hi_u32 s2, s3, s2
    dd 0x96040502    ; 000a0: s_mul_i32 s4, s2, s5
    dd 0x81068102    ; 000a4: s_add_co_i32 s6, s2, 1
    dd 0x81840403    ; 000a8: s_sub_co_i32 s4, s3, s4
    dd 0xbf870009    ; 000ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81870504    ; 000b0: s_sub_co_i32 s7, s4, s5
    dd 0xbf090504    ; 000b4: s_cmp_ge_u32 s4, s5
    dd 0x98020206    ; 000b8: s_cselect_b32 s2, s6, s2
    dd 0x98040407    ; 000bc: s_cselect_b32 s4, s7, s4
    dd 0x81068102    ; 000c0: s_add_co_i32 s6, s2, 1
    dd 0xbf090504    ; 000c4: s_cmp_ge_u32 s4, s5
    dd 0x98020206    ; 000c8: s_cselect_b32 s2, s6, s2
    dd 0xbf870499    ; 000cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96040502    ; 000d0: s_mul_i32 s4, s2, s5
    dd 0x81980403    ; 000d4: s_sub_co_i32 s24, s3, s4
    dd 0xbfa00020    ; 000d8: s_branch 32
    dd 0x8a858106    ; 000dc: s_max_u32 s5, s6, 1
    dd 0x81830203    ; 000e0: s_sub_co_i32 s3, s3, s2
    dd 0xbe866505    ; 000e4: s_cvt_f32_u32 s6, s5
    dd 0x81870580    ; 000e8: s_sub_co_i32 s7, 0, s5
    dd 0xbf87029a    ; 000ec: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840006, 0x02010006    ; 000f0: v_s_rcp_f32 s6, s6
    dd 0xa206ff06, 0x4f7ffffe    ; 000f8: s_mul_f32 s6, s6, 0x4f7ffffe
    dd 0xbf87059b    ; 00100: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe866706    ; 00104: s_cvt_u32_f32 s6, s6
    dd 0x96070607    ; 00108: s_mul_i32 s7, s7, s6
    dd 0xbf870499    ; 0010c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870706    ; 00110: s_mul_hi_u32 s7, s6, s7
    dd 0x81060706    ; 00114: s_add_co_i32 s6, s6, s7
    dd 0xbf870499    ; 00118: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96820603    ; 0011c: s_mul_hi_u32 s2, s3, s6
    dd 0x96060502    ; 00120: s_mul_i32 s6, s2, s5
    dd 0x81078102    ; 00124: s_add_co_i32 s7, s2, 1
    dd 0x81860603    ; 00128: s_sub_co_i32 s6, s3, s6
    dd 0xbf870009    ; 0012c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81880506    ; 00130: s_sub_co_i32 s8, s6, s5
    dd 0xbf090506    ; 00134: s_cmp_ge_u32 s6, s5
    dd 0x98020207    ; 00138: s_cselect_b32 s2, s7, s2
    dd 0x98060608    ; 0013c: s_cselect_b32 s6, s8, s6
    dd 0x81078102    ; 00140: s_add_co_i32 s7, s2, 1
    dd 0xbf090506    ; 00144: s_cmp_ge_u32 s6, s5
    dd 0x98020207    ; 00148: s_cselect_b32 s2, s7, s2
    dd 0xbf870009    ; 0014c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x96050502    ; 00150: s_mul_i32 s5, s2, s5
    dd 0x81020402    ; 00154: s_add_co_i32 s2, s2, s4
    dd 0x81980503    ; 00158: s_sub_co_i32 s24, s3, s5
    dd 0xf4102000, 0xf8000000    ; 0015c: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0xbe830080    ; 00164: s_mov_b32 s3, 0
    dd 0xbf870009    ; 00168: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84828702    ; 0016c: s_lshl_b64 s[2:3], s[2:3], 7
    dd 0xbfc70000    ; 00170: s_wait_kmcnt 0x0
    dd 0xa9820200    ; 00174: s_add_nc_u64 s[2:3], s[0:1], s[2:3]
    dd 0xf4004301, 0xf8000038    ; 00178: s_load_b128 s[12:15], s[2:3], 0x38
    dd 0xbfc70000    ; 00180: s_wait_kmcnt 0x0
    dd 0xbf0b0d0c    ; 00184: s_cmp_le_u32 s12, s13
    dd 0xbfa22414    ; 00188: s_cbranch_scc1 9236
    dd 0xbf850001    ; 0018c: s_clause 0x1
    dd 0xf400a501, 0xf8000048    ; 00190: s_load_b96 s[20:22], s[2:3], 0x48
    dd 0xf4002001, 0xf8000000    ; 00198: s_load_b64 s[0:1], s[2:3], 0x0
    dd 0x8119c10c    ; 001a0: s_add_co_i32 s25, s12, -1
    dd 0xcf552083, 0x00000087, 0x02400001    ; 001a4: v_dual_lshrrev_b32 v1, 3, v0 :: v_dual_bitop2_b32 v2, 7, v0 bitop3:0x40
    dd 0x85108219    ; 001b0: s_lshr_b32 s16, s25, 2
    dd 0x7e9c0280    ; 001b4: v_mov_b32_e32 v78, 0
    dd 0xbfc70000    ; 001b8: s_wait_kmcnt 0x0
    dd 0xbf068016    ; 001bc: s_cmp_eq_u32 s22, 0
    dd 0x981a80c1    ; 001c0: s_cselect_b32 s26, -1, 0
    dd 0xbf870009    ; 001c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a1a7e    ; 001c8: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfa4001e    ; 001cc: s_cbranch_vccnz 30
    dd 0xd6350003, 0x00601f01    ; 001d0: v_mad_u32 v3, v1, s15, s24
    dd 0xbf870121    ; 001d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 001dc: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 001e4: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 001ec: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 001f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 001f4: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 001fc: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 00204: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 00208: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 0020c: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 00214: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 00218: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 0021c: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 00224: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00228: s_clause 0x1
    dd 0xee05c07c, 0x00000056, 0x00000006    ; 0022c: global_load_b128 v[86:89], v[6:7], off
    dd 0xee05c07c, 0x00000052, 0x00000004    ; 00238: global_load_b128 v[82:85], v[4:5], off
    dd 0xbfa00008    ; 00244: s_branch 8
    dd 0xca100080, 0x56560080    ; 00248: v_dual_mov_b32 v86, 0 :: v_dual_mov_b32 v87, 0
    dd 0xca100080, 0x58580080    ; 00250: v_dual_mov_b32 v88, 0 :: v_dual_mov_b32 v89, 0
    dd 0xca100080, 0x52520080    ; 00258: v_dual_mov_b32 v82, 0 :: v_dual_mov_b32 v83, 0
    dd 0xca100080, 0x54540080    ; 00260: v_dual_mov_b32 v84, 0 :: v_dual_mov_b32 v85, 0
    dd 0xcf212080, 0x000000c0, 0x7054014f    ; 00268: v_dual_mov_b32 v79, 0 :: v_dual_bitop2_b32 v112, 64, v1 bitop3:0x54
    dd 0xca100080, 0x50500080    ; 00274: v_dual_mov_b32 v80, 0 :: v_dual_mov_b32 v81, 0
    dd 0xca100080, 0x4a4a0080    ; 0027c: v_dual_mov_b32 v74, 0 :: v_dual_mov_b32 v75, 0
    dd 0xca100080, 0x4c4c0080    ; 00284: v_dual_mov_b32 v76, 0 :: v_dual_mov_b32 v77, 0
    dd 0xbf088216    ; 0028c: s_cmp_gt_u32 s22, 2
    dd 0x981780c1    ; 00290: s_cselect_b32 s23, -1, 0
    dd 0xbf0a8316    ; 00294: s_cmp_lt_u32 s22, 3
    dd 0xbfa2001e    ; 00298: s_cbranch_scc1 30
    dd 0xd6350003, 0x00601f70    ; 0029c: v_mad_u32 v3, v112, s15, s24
    dd 0xbf88ff83    ; 002a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 002a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 002ac: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 002b4: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 002bc: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 002c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 002c4: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 002cc: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 002d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 002d8: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 002dc: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 002e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 002e8: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 002ec: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 002f4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 002f8: s_clause 0x1
    dd 0xee05c07c, 0x0000004e, 0x00000006    ; 002fc: global_load_b128 v[78:81], v[6:7], off
    dd 0xee05c07c, 0x0000004a, 0x00000004    ; 00308: global_load_b128 v[74:77], v[4:5], off
    dd 0xbe8400ff, 0x00000080    ; 00314: s_mov_b32 s4, 0x80
    dd 0xbf870009    ; 0031c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6f54013e    ; 00320: v_dual_mov_b32 v62, 0 :: v_dual_bitop2_b32 v111, s4, v1 bitop3:0x54
    dd 0xbf088416    ; 0032c: s_cmp_gt_u32 s22, 4
    dd 0x980d80c1    ; 00330: s_cselect_b32 s13, -1, 0
    dd 0xbf0a8516    ; 00334: s_cmp_lt_u32 s22, 5
    dd 0xbfa2001f    ; 00338: s_cbranch_scc1 31
    dd 0xd6350003, 0x00601f6f    ; 0033c: v_mad_u32 v3, v111, s15, s24
    dd 0xbf88ff83    ; 00344: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 00348: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 0034c: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 00354: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 0035c: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 00360: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 00364: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 0036c: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 00374: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 00378: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 0037c: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 00384: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 00388: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 0038c: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 00394: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00398: s_clause 0x1
    dd 0xee05c07c, 0x00000046, 0x00000006    ; 0039c: global_load_b128 v[70:73], v[6:7], off
    dd 0xee05c07c, 0x00000042, 0x00000004    ; 003a8: global_load_b128 v[66:69], v[4:5], off
    dd 0xbfa00008    ; 003b4: s_branch 8
    dd 0xca100080, 0x46460080    ; 003b8: v_dual_mov_b32 v70, 0 :: v_dual_mov_b32 v71, 0
    dd 0xca100080, 0x48480080    ; 003c0: v_dual_mov_b32 v72, 0 :: v_dual_mov_b32 v73, 0
    dd 0xca100080, 0x42420080    ; 003c8: v_dual_mov_b32 v66, 0 :: v_dual_mov_b32 v67, 0
    dd 0xca100080, 0x44440080    ; 003d0: v_dual_mov_b32 v68, 0 :: v_dual_mov_b32 v69, 0
    dd 0xbe8400ff, 0x000000c0    ; 003d8: s_mov_b32 s4, 0xc0
    dd 0xbf870009    ; 003e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6e54013f    ; 003e4: v_dual_mov_b32 v63, 0 :: v_dual_bitop2_b32 v110, s4, v1 bitop3:0x54
    dd 0xca100080, 0x40400080    ; 003f0: v_dual_mov_b32 v64, 0 :: v_dual_mov_b32 v65, 0
    dd 0xca100080, 0x3a3a0080    ; 003f8: v_dual_mov_b32 v58, 0 :: v_dual_mov_b32 v59, 0
    dd 0xca100080, 0x3c3c0080    ; 00400: v_dual_mov_b32 v60, 0 :: v_dual_mov_b32 v61, 0
    dd 0xbf088616    ; 00408: s_cmp_gt_u32 s22, 6
    dd 0x980b80c1    ; 0040c: s_cselect_b32 s11, -1, 0
    dd 0xbf0a8716    ; 00410: s_cmp_lt_u32 s22, 7
    dd 0xbfa2001e    ; 00414: s_cbranch_scc1 30
    dd 0xd6350003, 0x00601f6e    ; 00418: v_mad_u32 v3, v110, s15, s24
    dd 0xbf88ff83    ; 00420: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 00424: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 00428: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 00430: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 00438: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 0043c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 00440: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 00448: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 00450: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 00454: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 00458: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 00460: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 00464: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 00468: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 00470: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00474: s_clause 0x1
    dd 0xee05c07c, 0x0000003e, 0x00000006    ; 00478: global_load_b128 v[62:65], v[6:7], off
    dd 0xee05c07c, 0x0000003a, 0x00000004    ; 00484: global_load_b128 v[58:61], v[4:5], off
    dd 0xbe8400ff, 0x00000100    ; 00490: s_mov_b32 s4, 0x100
    dd 0xbf870009    ; 00498: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6d54012e    ; 0049c: v_dual_mov_b32 v46, 0 :: v_dual_bitop2_b32 v109, s4, v1 bitop3:0x54
    dd 0xbf088816    ; 004a8: s_cmp_gt_u32 s22, 8
    dd 0x980a80c1    ; 004ac: s_cselect_b32 s10, -1, 0
    dd 0xbf0a8916    ; 004b0: s_cmp_lt_u32 s22, 9
    dd 0xbfa2001f    ; 004b4: s_cbranch_scc1 31
    dd 0xd6350003, 0x00601f6d    ; 004b8: v_mad_u32 v3, v109, s15, s24
    dd 0xbf88ff83    ; 004c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 004c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 004c8: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 004d0: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 004d8: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 004dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 004e0: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 004e8: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 004f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 004f4: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 004f8: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 00500: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 00504: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 00508: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 00510: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00514: s_clause 0x1
    dd 0xee05c07c, 0x00000036, 0x00000006    ; 00518: global_load_b128 v[54:57], v[6:7], off
    dd 0xee05c07c, 0x00000032, 0x00000004    ; 00524: global_load_b128 v[50:53], v[4:5], off
    dd 0xbfa00008    ; 00530: s_branch 8
    dd 0xca100080, 0x36360080    ; 00534: v_dual_mov_b32 v54, 0 :: v_dual_mov_b32 v55, 0
    dd 0xca100080, 0x38380080    ; 0053c: v_dual_mov_b32 v56, 0 :: v_dual_mov_b32 v57, 0
    dd 0xca100080, 0x32320080    ; 00544: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v51, 0
    dd 0xca100080, 0x34340080    ; 0054c: v_dual_mov_b32 v52, 0 :: v_dual_mov_b32 v53, 0
    dd 0xbe8400ff, 0x00000140    ; 00554: s_mov_b32 s4, 0x140
    dd 0xbf870009    ; 0055c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6c54012f    ; 00560: v_dual_mov_b32 v47, 0 :: v_dual_bitop2_b32 v108, s4, v1 bitop3:0x54
    dd 0xca100080, 0x30300080    ; 0056c: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 0
    dd 0xca100080, 0x2a2a0080    ; 00574: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 0057c: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xbf088a16    ; 00584: s_cmp_gt_u32 s22, 10
    dd 0x980980c1    ; 00588: s_cselect_b32 s9, -1, 0
    dd 0xbf0a8b16    ; 0058c: s_cmp_lt_u32 s22, 11
    dd 0xbfa2001e    ; 00590: s_cbranch_scc1 30
    dd 0xd6350003, 0x00601f6c    ; 00594: v_mad_u32 v3, v108, s15, s24
    dd 0xbf88ff83    ; 0059c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 005a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 005a4: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 005ac: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 005b4: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 005b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 005bc: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 005c4: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 005cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 005d0: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 005d4: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 005dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 005e0: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 005e4: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 005ec: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 005f0: s_clause 0x1
    dd 0xee05c07c, 0x0000002e, 0x00000006    ; 005f4: global_load_b128 v[46:49], v[6:7], off
    dd 0xee05c07c, 0x0000002a, 0x00000004    ; 00600: global_load_b128 v[42:45], v[4:5], off
    dd 0xbe8400ff, 0x00000180    ; 0060c: s_mov_b32 s4, 0x180
    dd 0xbf870009    ; 00614: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6b54011e    ; 00618: v_dual_mov_b32 v30, 0 :: v_dual_bitop2_b32 v107, s4, v1 bitop3:0x54
    dd 0xbf088c16    ; 00624: s_cmp_gt_u32 s22, 12
    dd 0x980880c1    ; 00628: s_cselect_b32 s8, -1, 0
    dd 0xbf0a8d16    ; 0062c: s_cmp_lt_u32 s22, 13
    dd 0xbfa2001f    ; 00630: s_cbranch_scc1 31
    dd 0xd6350003, 0x00601f6b    ; 00634: v_mad_u32 v3, v107, s15, s24
    dd 0xbf88ff83    ; 0063c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 00640: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 00644: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 0064c: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 00654: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 00658: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 0065c: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 00664: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 0066c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 00670: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 00674: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 0067c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 00680: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 00684: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 0068c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00690: s_clause 0x1
    dd 0xee05c07c, 0x00000026, 0x00000006    ; 00694: global_load_b128 v[38:41], v[6:7], off
    dd 0xee05c07c, 0x00000022, 0x00000004    ; 006a0: global_load_b128 v[34:37], v[4:5], off
    dd 0xbfa00008    ; 006ac: s_branch 8
    dd 0xca100080, 0x26260080    ; 006b0: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x28280080    ; 006b8: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x22220080    ; 006c0: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 006c8: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xbe8400ff, 0x000001c0    ; 006d0: s_mov_b32 s4, 0x1c0
    dd 0xbf870009    ; 006d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6a54011f    ; 006dc: v_dual_mov_b32 v31, 0 :: v_dual_bitop2_b32 v106, s4, v1 bitop3:0x54
    dd 0xca100080, 0x20200080    ; 006e8: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xca100080, 0x1a1a0080    ; 006f0: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x1c1c0080    ; 006f8: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xbf088e16    ; 00700: s_cmp_gt_u32 s22, 14
    dd 0x980780c1    ; 00704: s_cselect_b32 s7, -1, 0
    dd 0xbf0a8f16    ; 00708: s_cmp_lt_u32 s22, 15
    dd 0xbfa2001e    ; 0070c: s_cbranch_scc1 30
    dd 0xd6350003, 0x00601f6a    ; 00710: v_mad_u32 v3, v106, s15, s24
    dd 0xbf88ff83    ; 00718: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 0071c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 00720: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 00728: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 00730: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 00734: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 00738: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 00740: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 00748: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 0074c: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 00750: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 00758: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 0075c: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 00760: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 00768: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0076c: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x00000006    ; 00770: global_load_b128 v[30:33], v[6:7], off
    dd 0xee05c07c, 0x0000001a, 0x00000004    ; 0077c: global_load_b128 v[26:29], v[4:5], off
    dd 0xbe8400ff, 0x00000200    ; 00788: s_mov_b32 s4, 0x200
    dd 0xbf870009    ; 00790: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6954010e    ; 00794: v_dual_mov_b32 v14, 0 :: v_dual_bitop2_b32 v105, s4, v1 bitop3:0x54
    dd 0xbf089016    ; 007a0: s_cmp_gt_u32 s22, 16
    dd 0x980680c1    ; 007a4: s_cselect_b32 s6, -1, 0
    dd 0xbf0a9116    ; 007a8: s_cmp_lt_u32 s22, 17
    dd 0xbfa2001f    ; 007ac: s_cbranch_scc1 31
    dd 0xd6350003, 0x00601f69    ; 007b0: v_mad_u32 v3, v105, s15, s24
    dd 0xbf88ff83    ; 007b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 007bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 007c0: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 007c8: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 007d0: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 007d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 007d8: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 007e0: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 007e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 007ec: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 007f0: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 007f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 007fc: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 00800: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 00808: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0080c: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x00000006    ; 00810: global_load_b128 v[22:25], v[6:7], off
    dd 0xee05c07c, 0x00000012, 0x00000004    ; 0081c: global_load_b128 v[18:21], v[4:5], off
    dd 0xbfa00008    ; 00828: s_branch 8
    dd 0xca100080, 0x16160080    ; 0082c: v_dual_mov_b32 v22, 0 :: v_dual_mov_b32 v23, 0
    dd 0xca100080, 0x18180080    ; 00834: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v25, 0
    dd 0xca100080, 0x12120080    ; 0083c: v_dual_mov_b32 v18, 0 :: v_dual_mov_b32 v19, 0
    dd 0xca100080, 0x14140080    ; 00844: v_dual_mov_b32 v20, 0 :: v_dual_mov_b32 v21, 0
    dd 0xbe8400ff, 0x00000240    ; 0084c: s_mov_b32 s4, 0x240
    dd 0xbf870009    ; 00854: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x6854010f    ; 00858: v_dual_mov_b32 v15, 0 :: v_dual_bitop2_b32 v104, s4, v1 bitop3:0x54
    dd 0xca100080, 0x10100080    ; 00864: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x0a0a0080    ; 0086c: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 00874: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xbf089216    ; 0087c: s_cmp_gt_u32 s22, 18
    dd 0x980580c1    ; 00880: s_cselect_b32 s5, -1, 0
    dd 0xbf0a9316    ; 00884: s_cmp_lt_u32 s22, 19
    dd 0xbfa2001e    ; 00888: s_cbranch_scc1 30
    dd 0xd6350003, 0x00601f68    ; 0088c: v_mad_u32 v3, v104, s15, s24
    dd 0xbf88ff83    ; 00894: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 00898: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 0089c: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 008a4: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 008ac: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 008b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04090703    ; 008b4: v_lshl_or_b32 v3, v3, 3, v2
    dd 0xca220080, 0x05040882    ; 008bc: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf870112    ; 008c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26060610    ; 008c8: v_min_u32_e32 v3, s16, v3
    dd 0xd6520006, 0x00010504    ; 008cc: v_lshl_add_u64 v[6:7], v[4:5], 2, s[0:1]
    dd 0xbf870092    ; 008d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30080682    ; 008d8: v_lshlrev_b32_e32 v4, 2, v3
    dd 0xd6520004, 0x00010504    ; 008dc: v_lshl_add_u64 v[4:5], v[4:5], 2, s[0:1]
    dd 0xbf880f9f    ; 008e4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 008e8: s_clause 0x1
    dd 0xee05c07c, 0x0000000e, 0x00000006    ; 008ec: global_load_b128 v[14:17], v[6:7], off
    dd 0xee05c07c, 0x0000000a, 0x00000004    ; 008f8: global_load_b128 v[10:13], v[4:5], off
    dd 0x38ce02ff, 0x00000280    ; 00904: v_or_b32_e32 v103, 0x280, v1
    dd 0xbf089416    ; 0090c: s_cmp_gt_u32 s22, 20
    dd 0x980480c1    ; 00910: s_cselect_b32 s4, -1, 0
    dd 0xbf0a9516    ; 00914: s_cmp_lt_u32 s22, 21
    dd 0xbfa20024    ; 00918: s_cbranch_scc1 36
    dd 0xd6350003, 0x00601f67    ; 0091c: v_mad_u32 v3, v103, s15, s24
    dd 0xbf88ff83    ; 00924: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870121    ; 00928: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090703    ; 0092c: v_lshl_or_b32 v4, v3, 3, v2
    dd 0xd6460003, 0x040d0a0f    ; 00934: v_lshl_add_u32 v3, s15, 5, v3
    dd 0x26080810    ; 0093c: v_min_u32_e32 v4, s16, v4
    dd 0xbf870112    ; 00940: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04090703    ; 00944: v_lshl_or_b32 v5, v3, 3, v2
    dd 0xca220080, 0x03020882    ; 0094c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 00954: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080a10    ; 00958: v_min_u32_e32 v4, s16, v5
    dd 0xd652005a, 0x00010502    ; 0095c: v_lshl_add_u64 v[90:91], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00964: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040882    ; 00968: v_lshlrev_b32_e32 v2, 2, v4
    dd 0xd652005c, 0x00010502    ; 0096c: v_lshl_add_u64 v[92:93], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00974: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00978: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x0000005a    ; 0097c: global_load_b128 v[6:9], v[90:91], off
    dd 0xee05c07c, 0x00000002, 0x0000005c    ; 00988: global_load_b128 v[2:5], v[92:93], off
    dd 0xd44a0000, 0x02020080    ; 00994: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbfc50000    ; 0099c: s_wait_xcnt 0x0
    dd 0xbe812000    ; 009a0: s_and_saveexec_b32 s1, s0
    dd 0xbfa6000e    ; 009a4: s_cbranch_execnz 14
    dd 0xbfa00012    ; 009a8: s_branch 18
    dd 0xbf88ff87    ; 009ac: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca100080, 0x06060080    ; 009b0: v_dual_mov_b32 v6, 0 :: v_dual_mov_b32 v7, 0
    dd 0xca100080, 0x08080080    ; 009b8: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xca100080, 0x02020080    ; 009c0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xbf88ff83    ; 009c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x04040080    ; 009cc: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xd44a0000, 0x02020080    ; 009d4: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbe812000    ; 009dc: s_and_saveexec_b32 s1, s0
    dd 0xbf88ff87    ; 009e0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7eb40280    ; 009e4: v_mov_b32_e32 v90, 0
    dd 0xbf880f9f    ; 009e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340020, 0x00005a5a    ; 009ec: ds_store_b32 v90, v90 offset:32
    dd 0x8c7e017e    ; 009f4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xf4004401, 0xf8000028    ; 009f8: s_load_b128 s[16:19], s[2:3], 0x28
    dd 0xbf88ff83    ; 00a00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x5c000076    ; 00a04: v_dual_lshlrev_b32 v118, 2, v0 :: v_dual_mov_b32 v92, 0
    dd 0xbf0d800e    ; 00a10: s_bitcmp1_b32 s14, 0
    dd 0xbf880f9f    ; 00a14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341030, 0x00005c76    ; 00a18: ds_store_b32 v118, v92 offset:4144
    dd 0xd8341434, 0x00005c76    ; 00a20: ds_store_b32 v118, v92 offset:5172
    dd 0xd8341838, 0x00005c76    ; 00a28: ds_store_b32 v118, v92 offset:6200
    dd 0xd8341c3c, 0x00005c76    ; 00a30: ds_store_b32 v118, v92 offset:7228
    dd 0xd8342040, 0x00005c76    ; 00a38: ds_store_b32 v118, v92 offset:8256
    dd 0xd8342444, 0x00005c76    ; 00a40: ds_store_b32 v118, v92 offset:9284
    dd 0xd8342848, 0x00005c76    ; 00a48: ds_store_b32 v118, v92 offset:10312
    dd 0xd8342c4c, 0x00005c76    ; 00a50: ds_store_b32 v118, v92 offset:11340
    dd 0xd8343050, 0x00005c76    ; 00a58: ds_store_b32 v118, v92 offset:12368
    dd 0xd8343454, 0x00005c76    ; 00a60: ds_store_b32 v118, v92 offset:13396
    dd 0xd8343858, 0x00005c76    ; 00a68: ds_store_b32 v118, v92 offset:14424
    dd 0xd8343c5c, 0x00005c76    ; 00a70: ds_store_b32 v118, v92 offset:15452
    dd 0xd8344060, 0x00005c76    ; 00a78: ds_store_b32 v118, v92 offset:16480
    dd 0xd8344464, 0x00005c76    ; 00a80: ds_store_b32 v118, v92 offset:17508
    dd 0xd8344868, 0x00005c76    ; 00a88: ds_store_b32 v118, v92 offset:18536
    dd 0xd8344c6c, 0x00005c76    ; 00a90: ds_store_b32 v118, v92 offset:19564
    dd 0x36ccec9c    ; 00a98: v_and_b32_e32 v102, 28, v118
    dd 0xbfc50000    ; 00a9c: s_wait_xcnt 0x0
    dd 0x9803c119    ; 00aa0: s_cselect_b32 s3, s25, -1
    dd 0x8b6a1a7e    ; 00aa4: s_and_b32 vcc_lo, exec_lo, s26
    dd 0xbfc60000    ; 00aa8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00aac: s_barrier_signal -1
    dd 0xbf94ffff    ; 00ab0: s_barrier_wait 0xffff
    dd 0xbfa422fa    ; 00ab4: s_cbranch_vccnz 8954
    dd 0xbfc00001    ; 00ab8: s_wait_loadcnt 0x1
    dd 0x36b4acff, 0x7fffffff    ; 00abc: v_and_b32_e32 v90, 0x7fffffff, v86
    dd 0xd635005b, 0x00601f01    ; 00ac4: v_mad_u32 v91, v1, s15, s24
    dd 0xbfc00000    ; 00acc: s_wait_loadcnt 0x0
    dd 0x36c4a6ff, 0x7fffffff    ; 00ad0: v_and_b32_e32 v98, 0x7fffffff, v83
    dd 0x36c8aaff, 0x7fffffff    ; 00ad8: v_and_b32_e32 v100, 0x7fffffff, v85
    dd 0x7c9ab480    ; 00ae0: v_cmp_ne_u32_e32 vcc_lo, 0, v90
    dd 0xbf88ff83    ; 00ae4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36b8aeff, 0x7fffffff    ; 00ae8: v_and_b32_e32 v92, 0x7fffffff, v87
    dd 0xd656005a, 0x05990b5b    ; 00af0: v_lshl_or_b32 v90, v91, 5, v102
    dd 0x02acac80    ; 00af8: v_cndmask_b32_e32 v86, 0, v86, vcc_lo
    dd 0xbf870223    ; 00afc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c9ab880    ; 00b00: v_cmp_ne_u32_e32 vcc_lo, 0, v92
    dd 0xd646005b, 0x056d0a0f    ; 00b04: v_lshl_add_u32 v91, s15, 5, v91
    dd 0xcf252080, 0x6a570082, 0x60545a57    ; 00b0c: v_dual_cndmask_b32 v87, 0, v87, vcc_lo :: v_dual_bitop2_b32 v96, 2, v90 bitop3:0x54
    dd 0xbf870194    ; 00b18: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c82acc1    ; 00b1c: v_cmp_lt_i32_e32 vcc_lo, -1, v86
    dd 0xd656005b, 0x05990b5b    ; 00b20: v_lshl_or_b32 v91, v91, 5, v102
    dd 0xd501005c, 0x01a9fec1, 0x80000000    ; 00b28: v_cndmask_b32_e64 v92, -1, 0x80000000, vcc_lo
    dd 0xbf870194    ; 00b34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c82aec1    ; 00b38: v_cmp_lt_i32_e32 vcc_lo, -1, v87
    dd 0x38cab681    ; 00b3c: v_or_b32_e32 v101, 1, v91
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 00b40: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94b403    ; 00b4c: v_cmp_eq_u32_e32 vcc_lo, s3, v90
    dd 0xbf8700a2    ; 00b50: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3aaeaf5d    ; 00b54: v_xor_b32_e32 v87, v93, v87
    dd 0x36bab0ff, 0x7fffffff    ; 00b58: v_and_b32_e32 v93, 0x7fffffff, v88
    dd 0xd44d0002, 0x0202ba80    ; 00b60: v_cmp_ne_u32_e64 s2, 0, v93
    dd 0x3aacad5c    ; 00b68: v_xor_b32_e32 v86, v92, v86
    dd 0xbf870112    ; 00b6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x02580081, 0x5c545a58    ; 00b70: v_dual_cndmask_b32 v88, 0, v88, s2 :: v_dual_bitop2_b32 v92, 1, v90 bitop3:0x54
    dd 0xd5010056, 0x01a9ff56, 0xff800000    ; 00b7c: v_cndmask_b32_e64 v86, v86, 0xff800000, vcc_lo
    dd 0xd44c0002, 0x0202b40c    ; 00b88: v_cmp_gt_u32_e64 s2, s12, v90
    dd 0xbf8701a3    ; 00b90: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x0202b803    ; 00b94: v_cmp_eq_u32_e64 s1, s3, v92
    dd 0x38b4b483    ; 00b9c: v_or_b32_e32 v90, 3, v90
    dd 0xd5010056, 0x000aac80    ; 00ba0: v_cndmask_b32_e64 v86, 0, v86, s2
    dd 0xd44c0002, 0x0202b80c    ; 00ba8: v_cmp_gt_u32_e64 s2, s12, v92
    dd 0x36b8b2ff, 0x7fffffff    ; 00bb0: v_and_b32_e32 v92, 0x7fffffff, v89
    dd 0xd5010057, 0x0005ff57, 0xff800000    ; 00bb8: v_cndmask_b32_e64 v87, v87, 0xff800000, s1
    dd 0xbf870194    ; 00bc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501005e, 0x01a90156    ; 00bc8: v_cndmask_b32_e64 v94, v86, 0, vcc_lo
    dd 0x7c9ab880    ; 00bd0: v_cmp_ne_u32_e32 vcc_lo, 0, v92
    dd 0xbf8704b3    ; 00bd4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd5010057, 0x000aae80    ; 00bd8: v_cndmask_b32_e64 v87, 0, v87, s2
    dd 0xd4410002, 0x0202b0c1    ; 00be0: v_cmp_lt_i32_e64 s2, -1, v88
    dd 0xbe8e00ff, 0x7fffffff    ; 00be8: s_mov_b32 s14, 0x7fffffff
    dd 0xcf252080, 0x6a59000e, 0x5c405259    ; 00bf0: v_dual_cndmask_b32 v89, 0, v89, vcc_lo :: v_dual_bitop2_b32 v92, s14, v82 bitop3:0x40
    dd 0xd501005f, 0x00050157    ; 00bfc: v_cndmask_b32_e64 v95, v87, 0, s1
    dd 0xd501005d, 0x0009fec1, 0x80000000    ; 00c04: v_cndmask_b32_e64 v93, -1, 0x80000000, s2
    dd 0xbf870193    ; 00c10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c82b2c1    ; 00c14: v_cmp_lt_i32_e32 vcc_lo, -1, v89
    dd 0x28c2bf5e    ; 00c18: v_max_u32_e32 v97, v94, v95
    dd 0xbf870133    ; 00c1c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3ab0b15d    ; 00c20: v_xor_b32_e32 v88, v93, v88
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 00c24: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9ab880    ; 00c30: v_cmp_ne_u32_e32 vcc_lo, 0, v92
    dd 0xcf252080, 0x6a52015d, 0x59145952    ; 00c34: v_dual_cndmask_b32 v82, 0, v82, vcc_lo :: v_dual_bitop2_b32 v89, v93, v89 bitop3:0x14
    dd 0x7c94c003    ; 00c40: v_cmp_eq_u32_e32 vcc_lo, s3, v96
    dd 0xbf870122    ; 00c44: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x0202a4c1    ; 00c48: v_cmp_lt_i32_e64 s1, -1, v82
    dd 0xd5010058, 0x01a9ff58, 0xff800000    ; 00c50: v_cndmask_b32_e64 v88, v88, 0xff800000, vcc_lo
    dd 0xd501005c, 0x0005fec1, 0x80000000    ; 00c5c: v_cndmask_b32_e64 v92, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202c00c    ; 00c68: v_cmp_gt_u32_e64 s1, s12, v96
    dd 0xbf870121    ; 00c70: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x0158015c, 0x52145258    ; 00c74: v_dual_cndmask_b32 v88, 0, v88, s1 :: v_dual_bitop2_b32 v82, v92, v82 bitop3:0x14
    dd 0xd44a0001, 0x0202b403    ; 00c80: v_cmp_eq_u32_e64 s1, s3, v90
    dd 0xd501005c, 0x01a90158    ; 00c88: v_cndmask_b32_e64 v92, v88, 0, vcc_lo
    dd 0xbf870232    ; 00c90: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010059, 0x0005ff59, 0xff800000    ; 00c94: v_cndmask_b32_e64 v89, v89, 0xff800000, s1
    dd 0x7c98b40c    ; 00ca0: v_cmp_gt_u32_e32 vcc_lo, s12, v90
    dd 0x26b4bf5e    ; 00ca4: v_min_u32_e32 v90, v94, v95
    dd 0x28bab961    ; 00ca8: v_max_u32_e32 v93, v97, v92
    dd 0xd621005e, 0x0572bf5e    ; 00cac: v_med3_u32 v94, v94, v95, v92
    dd 0x02b2b280    ; 00cb4: v_cndmask_b32_e32 v89, 0, v89, vcc_lo
    dd 0x7c94b603    ; 00cb8: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf8701b2    ; 00cbc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010060, 0x00050159    ; 00cc0: v_cndmask_b32_e64 v96, v89, 0, s1
    dd 0xd5010052, 0x01a9ff52, 0xff800000    ; 00cc8: v_cndmask_b32_e64 v82, v82, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 00cd4: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26bec15d    ; 00cdc: v_min_u32_e32 v95, v93, v96
    dd 0x28bac15d    ; 00ce0: v_max_u32_e32 v93, v93, v96
    dd 0xbf870193    ; 00ce4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010052, 0x0006a480    ; 00ce8: v_cndmask_b32_e64 v82, 0, v82, s1
    dd 0x28bcbf5e    ; 00cf0: v_max_u32_e32 v94, v94, v95
    dd 0xbf8701b2    ; 00cf4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010060, 0x01a90152    ; 00cf8: v_cndmask_b32_e64 v96, v82, 0, vcc_lo
    dd 0x7c9ac480    ; 00d00: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x36c4a8ff, 0x7fffffff    ; 00d04: v_and_b32_e32 v98, 0x7fffffff, v84
    dd 0x28c6c15d    ; 00d0c: v_max_u32_e32 v99, v93, v96
    dd 0x02a6a680    ; 00d10: v_cndmask_b32_e32 v83, 0, v83, vcc_lo
    dd 0x26bac15d    ; 00d14: v_min_u32_e32 v93, v93, v96
    dd 0xbf870232    ; 00d18: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c82a6c1    ; 00d1c: v_cmp_lt_i32_e32 vcc_lo, -1, v83
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 00d20: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 00d2c: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x28c4bb5e    ; 00d30: v_max_u32_e32 v98, v94, v93
    dd 0xbf870093    ; 00d34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a540160, 0x53145354    ; 00d38: v_dual_cndmask_b32 v84, 0, v84, vcc_lo :: v_dual_bitop2_b32 v83, v96, v83 bitop3:0x14
    dd 0x7c82a8c1    ; 00d44: v_cmp_lt_i32_e32 vcc_lo, -1, v84
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 00d48: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 00d54: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8b682    ; 00d58: v_or_b32_e32 v100, 2, v91
    dd 0x38b6b683    ; 00d5c: v_or_b32_e32 v91, 3, v91
    dd 0xbf870124    ; 00d60: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a550160, 0x54145455    ; 00d64: v_dual_cndmask_b32 v85, 0, v85, vcc_lo :: v_dual_bitop2_b32 v84, v96, v84 bitop3:0x14
    dd 0x7c94ca03    ; 00d70: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xd4410001, 0x0202aac1    ; 00d74: v_cmp_lt_i32_e64 s1, -1, v85
    dd 0xd5010053, 0x01a9ff53, 0xff800000    ; 00d7c: v_cndmask_b32_e64 v83, v83, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 00d88: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010060, 0x0005fec1, 0x80000000    ; 00d8c: v_cndmask_b32_e64 v96, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 00d98: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xcf252080, 0x01530160, 0x55145553    ; 00da0: v_dual_cndmask_b32 v83, 0, v83, s1 :: v_dual_bitop2_b32 v85, v96, v85 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 00dac: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xbf870112    ; 00db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010060, 0x01a90153    ; 00db8: v_cndmask_b32_e64 v96, v83, 0, vcc_lo
    dd 0xd5010054, 0x0005ff54, 0xff800000    ; 00dc0: v_cndmask_b32_e64 v84, v84, 0xff800000, s1
    dd 0x7c98c80c    ; 00dcc: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0xbf870223    ; 00dd0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c8c163    ; 00dd4: v_max_u32_e32 v100, v99, v96
    dd 0x26c0c163    ; 00dd8: v_min_u32_e32 v96, v99, v96
    dd 0x02a8a880    ; 00ddc: v_cndmask_b32_e32 v84, 0, v84, vcc_lo
    dd 0x7c94b603    ; 00de0: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf870002    ; 00de4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd5010063, 0x00050154    ; 00de8: v_cndmask_b32_e64 v99, v84, 0, s1
    dd 0xd5010055, 0x01a9ff55, 0xff800000    ; 00df0: v_cndmask_b32_e64 v85, v85, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 00dfc: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26b6b961    ; 00e04: v_min_u32_e32 v91, v97, v92
    dd 0x28b8c162    ; 00e08: v_max_u32_e32 v92, v98, v96
    dd 0x28c2c764    ; 00e0c: v_max_u32_e32 v97, v100, v99
    dd 0x26c6c764    ; 00e10: v_min_u32_e32 v99, v100, v99
    dd 0xd5010055, 0x0006aa80    ; 00e14: v_cndmask_b32_e64 v85, 0, v85, s1
    dd 0xd621005a, 0x057eb75a    ; 00e1c: v_med3_u32 v90, v90, v91, v95
    dd 0x26b6bb5e    ; 00e24: v_min_u32_e32 v91, v94, v93
    dd 0x26bac162    ; 00e28: v_min_u32_e32 v93, v98, v96
    dd 0x28bcc75c    ; 00e2c: v_max_u32_e32 v94, v92, v99
    dd 0xd5010064, 0x01a90155    ; 00e30: v_cndmask_b32_e64 v100, v85, 0, vcc_lo
    dd 0xbf8701a3    ; 00e38: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0576b75a    ; 00e3c: v_max3_u32 v90, v90, v91, v93
    dd 0x26bac75c    ; 00e44: v_min_u32_e32 v93, v92, v99
    dd 0x26bec961    ; 00e48: v_min_u32_e32 v95, v97, v100
    dd 0x28b8c961    ; 00e4c: v_max_u32_e32 v92, v97, v100
    dd 0xbf870122    ; 00e50: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26c0bf5e    ; 00e54: v_min_u32_e32 v96, v94, v95
    dd 0x28b6bf5e    ; 00e58: v_max_u32_e32 v91, v94, v95
    dd 0xd61e005a, 0x0582bb5a    ; 00e5c: v_max3_u32 v90, v90, v93, v96
    dd 0x8b017e17    ; 00e64: s_and_b32 s1, s23, exec_lo
    dd 0xbfa100f3    ; 00e68: s_cbranch_scc0 243
    dd 0xbfc00001    ; 00e6c: s_wait_loadcnt 0x1
    dd 0x36ba9cff, 0x7fffffff    ; 00e70: v_and_b32_e32 v93, 0x7fffffff, v78
    dd 0xd635005f, 0x00601f70    ; 00e78: v_mad_u32 v95, v112, s15, s24
    dd 0xbf8704a2    ; 00e80: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 00e84: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 00e88: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a4e0001, 0x5e404f4e    ; 00e90: v_dual_cndmask_b32 v78, 0, v78, vcc_lo :: v_dual_bitop2_b32 v94, s1, v79 bitop3:0x40
    dd 0xbf870211    ; 00e9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 00ea0: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 00ea4: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x029e9e80    ; 00eac: v_cndmask_b32_e32 v79, 0, v79, vcc_lo
    dd 0xbf870194    ; 00eb0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c829cc1    ; 00eb4: v_cmp_lt_i32_e32 vcc_lo, -1, v78
    dd 0x38c4bc81    ; 00eb8: v_or_b32_e32 v98, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 00ebc: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 00ec4: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c829ec1    ; 00ed0: v_cmp_lt_i32_e32 vcc_lo, -1, v79
    dd 0xbf870194    ; 00ed4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x0202c403    ; 00ed8: v_cmp_eq_u32_e64 s1, s3, v98
    dd 0x3a9c9d5d    ; 00ee0: v_xor_b32_e32 v78, v93, v78
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 00ee4: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 00ef0: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf870212    ; 00ef4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a9e9f60    ; 00ef8: v_xor_b32_e32 v79, v96, v79
    dd 0xd501004e, 0x01a9ff4e, 0xff800000    ; 00efc: v_cndmask_b32_e64 v78, v78, 0xff800000, vcc_lo
    dd 0x36c2a0ff, 0x7fffffff    ; 00f08: v_and_b32_e32 v97, 0x7fffffff, v80
    dd 0xbfc00000    ; 00f10: s_wait_loadcnt 0x0
    dd 0x36c094ff, 0x7fffffff    ; 00f14: v_and_b32_e32 v96, 0x7fffffff, v74
    dd 0xd501004f, 0x0005ff4f, 0xff800000    ; 00f1c: v_cndmask_b32_e64 v79, v79, 0xff800000, s1
    dd 0xd501004e, 0x000a9c80    ; 00f28: v_cndmask_b32_e64 v78, 0, v78, s2
    dd 0xd44d0002, 0x0202c280    ; 00f30: v_cmp_ne_u32_e64 s2, 0, v97
    dd 0xbf870112    ; 00f38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010061, 0x01a9014e    ; 00f3c: v_cndmask_b32_e64 v97, v78, 0, vcc_lo
    dd 0xd5010050, 0x000aa080    ; 00f44: v_cndmask_b32_e64 v80, 0, v80, s2
    dd 0xd44c0002, 0x0202c40c    ; 00f4c: v_cmp_gt_u32_e64 s2, s12, v98
    dd 0x36baa2ff, 0x7fffffff    ; 00f54: v_and_b32_e32 v93, 0x7fffffff, v81
    dd 0xbf870004    ; 00f5c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c6c35c    ; 00f60: v_min_u32_e32 v99, v92, v97
    dd 0xbf88ff83    ; 00f64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c35c    ; 00f68: v_max_u32_e32 v92, v92, v97
    dd 0xd501004f, 0x000a9e80    ; 00f6c: v_cndmask_b32_e64 v79, 0, v79, s2
    dd 0x7c9aba80    ; 00f74: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c2c75b    ; 00f78: v_max_u32_e32 v97, v91, v99
    dd 0x26b6c75b    ; 00f7c: v_min_u32_e32 v91, v91, v99
    dd 0xbf8701b4    ; 00f80: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010062, 0x0005014f    ; 00f84: v_cndmask_b32_e64 v98, v79, 0, s1
    dd 0x02a2a280    ; 00f8c: v_cndmask_b32_e32 v81, 0, v81, vcc_lo
    dd 0x7c82a0c1    ; 00f90: v_cmp_lt_i32_e32 vcc_lo, -1, v80
    dd 0x26c8c55c    ; 00f94: v_min_u32_e32 v100, v92, v98
    dd 0x28b8c55c    ; 00f98: v_max_u32_e32 v92, v92, v98
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 00f9c: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9ac080    ; 00fa8: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0x38c0bc82    ; 00fac: v_or_b32_e32 v96, 2, v94
    dd 0x26c6c961    ; 00fb0: v_min_u32_e32 v99, v97, v100
    dd 0x28c2c961    ; 00fb4: v_max_u32_e32 v97, v97, v100
    dd 0xcf252080, 0x6a4a015d, 0x5014504a    ; 00fb8: v_dual_cndmask_b32 v74, 0, v74, vcc_lo :: v_dual_bitop2_b32 v80, v93, v80 bitop3:0x14
    dd 0x7c82a2c1    ; 00fc4: v_cmp_lt_i32_e32 vcc_lo, -1, v81
    dd 0xd44c0001, 0x0202c00c    ; 00fc8: v_cmp_gt_u32_e64 s1, s12, v96
    dd 0xd61e005a, 0x058eb75a    ; 00fd0: v_max3_u32 v90, v90, v91, v99
    dd 0x38b6bc83    ; 00fd8: v_or_b32_e32 v91, 3, v94
    dd 0x36c498ff, 0x7fffffff    ; 00fdc: v_and_b32_e32 v98, 0x7fffffff, v76
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 00fe4: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94c003    ; 00ff0: v_cmp_eq_u32_e32 vcc_lo, s3, v96
    dd 0x36c096ff, 0x7fffffff    ; 00ff4: v_and_b32_e32 v96, 0x7fffffff, v75
    dd 0x36c89aff, 0x7fffffff    ; 00ffc: v_and_b32_e32 v100, 0x7fffffff, v77
    dd 0xbf870134    ; 01004: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3aa2a35d    ; 01008: v_xor_b32_e32 v81, v93, v81
    dd 0xd5010050, 0x01a9ff50, 0xff800000    ; 0100c: v_cndmask_b32_e64 v80, v80, 0xff800000, vcc_lo
    dd 0xd646005d, 0x057d0a0f    ; 01018: v_lshl_add_u32 v93, s15, 5, v95
    dd 0xd5010050, 0x0006a080    ; 01020: v_cndmask_b32_e64 v80, 0, v80, s1
    dd 0xd4410001, 0x020294c1    ; 01028: v_cmp_lt_i32_e64 s1, -1, v74
    dd 0xbf870193    ; 01030: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd656005d, 0x05990b5d    ; 01034: v_lshl_or_b32 v93, v93, 5, v102
    dd 0xd501005f, 0x01a90150    ; 0103c: v_cndmask_b32_e64 v95, v80, 0, vcc_lo
    dd 0x7c94b603    ; 01044: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf870004    ; 01048: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd501005e, 0x0005fec1, 0x80000000    ; 0104c: v_cndmask_b32_e64 v94, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202b60c    ; 01058: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x38caba81    ; 01060: v_or_b32_e32 v101, 1, v93
    dd 0x28b6bf5c    ; 01064: v_max_u32_e32 v91, v92, v95
    dd 0xd5010051, 0x01a9ff51, 0xff800000    ; 01068: v_cndmask_b32_e64 v81, v81, 0xff800000, vcc_lo
    dd 0x3a94955e    ; 01074: v_xor_b32_e32 v74, v94, v74
    dd 0x26bcbf5c    ; 01078: v_min_u32_e32 v94, v92, v95
    dd 0xbf8701a3    ; 0107c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010051, 0x0006a280    ; 01080: v_cndmask_b32_e64 v81, 0, v81, s1
    dd 0xd44a0001, 0x0202ba03    ; 01088: v_cmp_eq_u32_e64 s1, s3, v93
    dd 0x28b8bd61    ; 01090: v_max_u32_e32 v92, v97, v94
    dd 0x26bcbd61    ; 01094: v_min_u32_e32 v94, v97, v94
    dd 0xbf870214    ; 01098: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90151    ; 0109c: v_cndmask_b32_e64 v95, v81, 0, vcc_lo
    dd 0xd501004a, 0x0005ff4a, 0xff800000    ; 010a4: v_cndmask_b32_e64 v74, v74, 0xff800000, s1
    dd 0x7c98ba0c    ; 010b0: v_cmp_gt_u32_e32 vcc_lo, s12, v93
    dd 0xbf870223    ; 010b4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c2bf5b    ; 010b8: v_min_u32_e32 v97, v91, v95
    dd 0x28b6bf5b    ; 010bc: v_max_u32_e32 v91, v91, v95
    dd 0x02949480    ; 010c0: v_cndmask_b32_e32 v74, 0, v74, vcc_lo
    dd 0x7c9ac080    ; 010c4: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0xbf870224    ; 010c8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c0c35c    ; 010cc: v_max_u32_e32 v96, v92, v97
    dd 0x26b8c35c    ; 010d0: v_min_u32_e32 v92, v92, v97
    dd 0xd501005f, 0x0005014a    ; 010d4: v_cndmask_b32_e64 v95, v74, 0, s1
    dd 0x02969680    ; 010dc: v_cndmask_b32_e32 v75, 0, v75, vcc_lo
    dd 0xbf870193    ; 010e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572bd5a    ; 010e4: v_max3_u32 v90, v90, v94, v92
    dd 0x28c6bf5b    ; 010ec: v_max_u32_e32 v99, v91, v95
    dd 0xbf8701c3    ; 010f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8296c1    ; 010f4: v_cmp_lt_i32_e32 vcc_lo, -1, v75
    dd 0x26b6bf5b    ; 010f8: v_min_u32_e32 v91, v91, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 010fc: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 01108: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x28c4b760    ; 0110c: v_max_u32_e32 v98, v96, v91
    dd 0x26b6b760    ; 01110: v_min_u32_e32 v91, v96, v91
    dd 0xbf870094    ; 01114: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a4c015f, 0x4b144b4c    ; 01118: v_dual_cndmask_b32 v76, 0, v76, vcc_lo :: v_dual_bitop2_b32 v75, v95, v75 bitop3:0x14
    dd 0x7c8298c1    ; 01124: v_cmp_lt_i32_e32 vcc_lo, -1, v76
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 01128: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 01134: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8ba82    ; 01138: v_or_b32_e32 v100, 2, v93
    dd 0x38baba83    ; 0113c: v_or_b32_e32 v93, 3, v93
    dd 0xbf870124    ; 01140: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a4d015f, 0x4c144c4d    ; 01144: v_dual_cndmask_b32 v77, 0, v77, vcc_lo :: v_dual_bitop2_b32 v76, v95, v76 bitop3:0x14
    dd 0x7c94ca03    ; 01150: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xd4410001, 0x02029ac1    ; 01154: v_cmp_lt_i32_e64 s1, -1, v77
    dd 0xd501004b, 0x01a9ff4b, 0xff800000    ; 0115c: v_cndmask_b32_e64 v75, v75, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 01168: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 0116c: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 01178: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xcf252080, 0x014b015f, 0x4d144d4b    ; 01180: v_dual_cndmask_b32 v75, 0, v75, s1 :: v_dual_bitop2_b32 v77, v95, v77 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 0118c: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xbf870112    ; 01194: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501005f, 0x01a9014b    ; 01198: v_cndmask_b32_e64 v95, v75, 0, vcc_lo
    dd 0xd501004c, 0x0005ff4c, 0xff800000    ; 011a0: v_cndmask_b32_e64 v76, v76, 0xff800000, s1
    dd 0x7c98c80c    ; 011ac: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0xbf870223    ; 011b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c8bf63    ; 011b4: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 011b8: v_min_u32_e32 v95, v99, v95
    dd 0x02989880    ; 011bc: v_cndmask_b32_e32 v76, 0, v76, vcc_lo
    dd 0x7c94ba03    ; 011c0: v_cmp_eq_u32_e32 vcc_lo, s3, v93
    dd 0xbf870193    ; 011c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26b8bf62    ; 011c8: v_min_u32_e32 v92, v98, v95
    dd 0xd5010063, 0x0005014c    ; 011cc: v_cndmask_b32_e64 v99, v76, 0, s1
    dd 0xd501004d, 0x01a9ff4d, 0xff800000    ; 011d4: v_cndmask_b32_e64 v77, v77, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202ba0c    ; 011e0: v_cmp_gt_u32_e64 s1, s12, v93
    dd 0x28babf62    ; 011e8: v_max_u32_e32 v93, v98, v95
    dd 0xd61e005a, 0x0572b75a    ; 011ec: v_max3_u32 v90, v90, v91, v92
    dd 0x28c2c764    ; 011f4: v_max_u32_e32 v97, v100, v99
    dd 0x26c6c764    ; 011f8: v_min_u32_e32 v99, v100, v99
    dd 0xd501004d, 0x00069a80    ; 011fc: v_cndmask_b32_e64 v77, 0, v77, s1
    dd 0xbf870112    ; 01204: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28bcc75d    ; 01208: v_max_u32_e32 v94, v93, v99
    dd 0xd5010064, 0x01a9014d    ; 0120c: v_cndmask_b32_e64 v100, v77, 0, vcc_lo
    dd 0x26bac75d    ; 01214: v_min_u32_e32 v93, v93, v99
    dd 0xbf870122    ; 01218: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26bec961    ; 0121c: v_min_u32_e32 v95, v97, v100
    dd 0x28b8c961    ; 01220: v_max_u32_e32 v92, v97, v100
    dd 0x26c0bf5e    ; 01224: v_min_u32_e32 v96, v94, v95
    dd 0x28b6bf5e    ; 01228: v_max_u32_e32 v91, v94, v95
    dd 0xbf870002    ; 0122c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e005a, 0x0582bb5a    ; 01230: v_max3_u32 v90, v90, v93, v96
    dd 0x38ea02ff, 0x000000a0    ; 01238: v_or_b32_e32 v117, 0xa0, v1
    dd 0x8b017e0d    ; 01240: s_and_b32 s1, s13, exec_lo
    dd 0xbfa1068b    ; 01244: s_cbranch_scc0 1675
    dd 0xbfc00001    ; 01248: s_wait_loadcnt 0x1
    dd 0x36ba8cff, 0x7fffffff    ; 0124c: v_and_b32_e32 v93, 0x7fffffff, v70
    dd 0xd635005f, 0x00601f6f    ; 01254: v_mad_u32 v95, v111, s15, s24
    dd 0xbfc00000    ; 0125c: s_wait_loadcnt 0x0
    dd 0x36c88aff, 0x7fffffff    ; 01260: v_and_b32_e32 v100, 0x7fffffff, v69
    dd 0xbf8704a3    ; 01268: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 0126c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 01270: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a460001, 0x5e404746    ; 01278: v_dual_cndmask_b32 v70, 0, v70, vcc_lo :: v_dual_bitop2_b32 v94, s1, v71 bitop3:0x40
    dd 0xbf870231    ; 01284: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 01288: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 0128c: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x028e8e80    ; 01294: v_cndmask_b32_e32 v71, 0, v71, vcc_lo
    dd 0x7c828cc1    ; 01298: v_cmp_lt_i32_e32 vcc_lo, -1, v70
    dd 0xbf870243    ; 0129c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38c2bc81    ; 012a0: v_or_b32_e32 v97, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 012a4: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 012ac: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c828ec1    ; 012b8: v_cmp_lt_i32_e32 vcc_lo, -1, v71
    dd 0xd44a0001, 0x0202c203    ; 012bc: v_cmp_eq_u32_e64 s1, s3, v97
    dd 0xbf870133    ; 012c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a8c8d5d    ; 012c8: v_xor_b32_e32 v70, v93, v70
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 012cc: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 012d8: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0x3a8e8f5f    ; 012dc: v_xor_b32_e32 v71, v95, v71
    dd 0xbf870234    ; 012e0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010046, 0x01a9ff46, 0xff800000    ; 012e4: v_cndmask_b32_e64 v70, v70, 0xff800000, vcc_lo
    dd 0x36c090ff, 0x7fffffff    ; 012f0: v_and_b32_e32 v96, 0x7fffffff, v72
    dd 0x36be84ff, 0x7fffffff    ; 012f8: v_and_b32_e32 v95, 0x7fffffff, v66
    dd 0xd5010047, 0x0005ff47, 0xff800000    ; 01300: v_cndmask_b32_e64 v71, v71, 0xff800000, s1
    dd 0xbf870214    ; 0130c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010046, 0x000a8c80    ; 01310: v_cndmask_b32_e64 v70, 0, v70, s2
    dd 0xd44d0002, 0x0202c080    ; 01318: v_cmp_ne_u32_e64 s2, 0, v96
    dd 0xbf870112    ; 01320: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010060, 0x01a90146    ; 01324: v_cndmask_b32_e64 v96, v70, 0, vcc_lo
    dd 0xd5010048, 0x000a9080    ; 0132c: v_cndmask_b32_e64 v72, 0, v72, s2
    dd 0xd44c0002, 0x0202c20c    ; 01334: v_cmp_gt_u32_e64 s2, s12, v97
    dd 0x36ba92ff, 0x7fffffff    ; 0133c: v_and_b32_e32 v93, 0x7fffffff, v73
    dd 0xbf870004    ; 01344: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c4c15c    ; 01348: v_min_u32_e32 v98, v92, v96
    dd 0xbf88ff83    ; 0134c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c15c    ; 01350: v_max_u32_e32 v92, v92, v96
    dd 0xd5010047, 0x000a8e80    ; 01354: v_cndmask_b32_e64 v71, 0, v71, s2
    dd 0x7c9aba80    ; 0135c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c0c55b    ; 01360: v_max_u32_e32 v96, v91, v98
    dd 0x26b6c55b    ; 01364: v_min_u32_e32 v91, v91, v98
    dd 0xbf8701b4    ; 01368: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010061, 0x00050147    ; 0136c: v_cndmask_b32_e64 v97, v71, 0, s1
    dd 0x02929280    ; 01374: v_cndmask_b32_e32 v73, 0, v73, vcc_lo
    dd 0x7c8290c1    ; 01378: v_cmp_lt_i32_e32 vcc_lo, -1, v72
    dd 0x26c6c35c    ; 0137c: v_min_u32_e32 v99, v92, v97
    dd 0x28b8c35c    ; 01380: v_max_u32_e32 v92, v92, v97
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01384: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9abe80    ; 01390: v_cmp_ne_u32_e32 vcc_lo, 0, v95
    dd 0x38bebc82    ; 01394: v_or_b32_e32 v95, 2, v94
    dd 0x26c4c760    ; 01398: v_min_u32_e32 v98, v96, v99
    dd 0x38bcbc83    ; 0139c: v_or_b32_e32 v94, 3, v94
    dd 0xcf252080, 0x6a42015d, 0x48144842    ; 013a0: v_dual_cndmask_b32 v66, 0, v66, vcc_lo :: v_dual_bitop2_b32 v72, v93, v72 bitop3:0x14
    dd 0x7c8292c1    ; 013ac: v_cmp_lt_i32_e32 vcc_lo, -1, v73
    dd 0xd44c0001, 0x0202be0c    ; 013b0: v_cmp_gt_u32_e64 s1, s12, v95
    dd 0xd61e005a, 0x058ab75a    ; 013b8: v_max3_u32 v90, v90, v91, v98
    dd 0xd635005b, 0x00601f75    ; 013c0: v_mad_u32 v91, v117, s15, s24
    dd 0x36c286ff, 0x7fffffff    ; 013c8: v_and_b32_e32 v97, 0x7fffffff, v67
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 013d0: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94be03    ; 013dc: v_cmp_eq_u32_e32 vcc_lo, s3, v95
    dd 0x28c0c760    ; 013e0: v_max_u32_e32 v96, v96, v99
    dd 0x36c488ff, 0x7fffffff    ; 013e4: v_and_b32_e32 v98, 0x7fffffff, v68
    dd 0xbf870134    ; 013ec: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a92935d    ; 013f0: v_xor_b32_e32 v73, v93, v73
    dd 0xd5010048, 0x01a9ff48, 0xff800000    ; 013f4: v_cndmask_b32_e64 v72, v72, 0xff800000, vcc_lo
    dd 0xd656005b, 0x05990b5b    ; 01400: v_lshl_or_b32 v91, v91, 5, v102
    dd 0xd5010048, 0x00069080    ; 01408: v_cndmask_b32_e64 v72, 0, v72, s1
    dd 0xd4410001, 0x020284c1    ; 01410: v_cmp_lt_i32_e64 s1, -1, v66
    dd 0xbf870193    ; 01418: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38cab681    ; 0141c: v_or_b32_e32 v101, 1, v91
    dd 0xd501005f, 0x01a90148    ; 01420: v_cndmask_b32_e64 v95, v72, 0, vcc_lo
    dd 0x7c94bc03    ; 01428: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf8701b4    ; 0142c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501005d, 0x0005fec1, 0x80000000    ; 01430: v_cndmask_b32_e64 v93, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202bc0c    ; 0143c: v_cmp_gt_u32_e64 s1, s12, v94
    dd 0xd5010049, 0x01a9ff49, 0xff800000    ; 01444: v_cndmask_b32_e64 v73, v73, 0xff800000, vcc_lo
    dd 0x3a84855d    ; 01450: v_xor_b32_e32 v66, v93, v66
    dd 0x26babf5c    ; 01454: v_min_u32_e32 v93, v92, v95
    dd 0x28b8bf5c    ; 01458: v_max_u32_e32 v92, v92, v95
    dd 0xbf870224    ; 0145c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010049, 0x00069280    ; 01460: v_cndmask_b32_e64 v73, 0, v73, s1
    dd 0xd44a0001, 0x0202b603    ; 01468: v_cmp_eq_u32_e64 s1, s3, v91
    dd 0x28bcbb60    ; 01470: v_max_u32_e32 v94, v96, v93
    dd 0x26babb60    ; 01474: v_min_u32_e32 v93, v96, v93
    dd 0xbf870214    ; 01478: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90149    ; 0147c: v_cndmask_b32_e64 v95, v73, 0, vcc_lo
    dd 0xd5010042, 0x0005ff42, 0xff800000    ; 01484: v_cndmask_b32_e64 v66, v66, 0xff800000, s1
    dd 0x7c98b60c    ; 01490: v_cmp_gt_u32_e32 vcc_lo, s12, v91
    dd 0xbf870223    ; 01494: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c0bf5c    ; 01498: v_min_u32_e32 v96, v92, v95
    dd 0x28b8bf5c    ; 0149c: v_max_u32_e32 v92, v92, v95
    dd 0x02848480    ; 014a0: v_cndmask_b32_e32 v66, 0, v66, vcc_lo
    dd 0x7c9ac280    ; 014a4: v_cmp_ne_u32_e32 vcc_lo, 0, v97
    dd 0xbf870194    ; 014a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c2c15e    ; 014ac: v_max_u32_e32 v97, v94, v96
    dd 0xd501005f, 0x00050142    ; 014b0: v_cndmask_b32_e64 v95, v66, 0, s1
    dd 0x02868680    ; 014b8: v_cndmask_b32_e32 v67, 0, v67, vcc_lo
    dd 0xbf870112    ; 014bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28c6bf5c    ; 014c0: v_max_u32_e32 v99, v92, v95
    dd 0x7c8286c1    ; 014c4: v_cmp_lt_i32_e32 vcc_lo, -1, v67
    dd 0x26b8bf5c    ; 014c8: v_min_u32_e32 v92, v92, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 014cc: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 014d8: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0xbf870193    ; 014dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c4b961    ; 014e0: v_max_u32_e32 v98, v97, v92
    dd 0xcf252080, 0x6a44015f, 0x43144344    ; 014e4: v_dual_cndmask_b32 v68, 0, v68, vcc_lo :: v_dual_bitop2_b32 v67, v95, v67 bitop3:0x14
    dd 0xbf870251    ; 014f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8288c1    ; 014f4: v_cmp_lt_i32_e32 vcc_lo, -1, v68
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 014f8: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 01504: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8b682    ; 01508: v_or_b32_e32 v100, 2, v91
    dd 0x38b6b683    ; 0150c: v_or_b32_e32 v91, 3, v91
    dd 0xcf252080, 0x6a45015f, 0x44144445    ; 01510: v_dual_cndmask_b32 v69, 0, v69, vcc_lo :: v_dual_bitop2_b32 v68, v95, v68 bitop3:0x14
    dd 0x7c94ca03    ; 0151c: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xbf870122    ; 01520: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02028ac1    ; 01524: v_cmp_lt_i32_e64 s1, -1, v69
    dd 0xd5010043, 0x01a9ff43, 0xff800000    ; 0152c: v_cndmask_b32_e64 v67, v67, 0xff800000, vcc_lo
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 01538: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 01544: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xbf870121    ; 0154c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x0143015f, 0x45144543    ; 01550: v_dual_cndmask_b32 v67, 0, v67, s1 :: v_dual_bitop2_b32 v69, v95, v69 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 0155c: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xd501005f, 0x01a90143    ; 01564: v_cndmask_b32_e64 v95, v67, 0, vcc_lo
    dd 0xbf8701a2    ; 0156c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010044, 0x0005ff44, 0xff800000    ; 01570: v_cndmask_b32_e64 v68, v68, 0xff800000, s1
    dd 0x7c98c80c    ; 0157c: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0x28c8bf63    ; 01580: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 01584: v_min_u32_e32 v95, v99, v95
    dd 0xbf870124    ; 01588: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02888880    ; 0158c: v_cndmask_b32_e32 v68, 0, v68, vcc_lo
    dd 0x7c94b603    ; 01590: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xd5010063, 0x00050144    ; 01594: v_cndmask_b32_e64 v99, v68, 0, s1
    dd 0xd5010045, 0x01a9ff45, 0xff800000    ; 0159c: v_cndmask_b32_e64 v69, v69, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 015a8: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26b6c15e    ; 015b0: v_min_u32_e32 v91, v94, v96
    dd 0x28bcbf62    ; 015b4: v_max_u32_e32 v94, v98, v95
    dd 0x28c0c764    ; 015b8: v_max_u32_e32 v96, v100, v99
    dd 0x26c6c764    ; 015bc: v_min_u32_e32 v99, v100, v99
    dd 0xd5010045, 0x00068a80    ; 015c0: v_cndmask_b32_e64 v69, 0, v69, s1
    dd 0xd61e005a, 0x056ebb5a    ; 015c8: v_max3_u32 v90, v90, v93, v91
    dd 0x26b6b961    ; 015d0: v_min_u32_e32 v91, v97, v92
    dd 0x26b8bf62    ; 015d4: v_min_u32_e32 v92, v98, v95
    dd 0x28bac75e    ; 015d8: v_max_u32_e32 v93, v94, v99
    dd 0xd5010064, 0x01a90145    ; 015dc: v_cndmask_b32_e64 v100, v69, 0, vcc_lo
    dd 0x26bcc75e    ; 015e4: v_min_u32_e32 v94, v94, v99
    dd 0xbf870194    ; 015e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572b75a    ; 015ec: v_max3_u32 v90, v90, v91, v92
    dd 0x26bec960    ; 015f4: v_min_u32_e32 v95, v96, v100
    dd 0x28b8c960    ; 015f8: v_max_u32_e32 v92, v96, v100
    dd 0xbf870122    ; 015fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26c2bf5d    ; 01600: v_min_u32_e32 v97, v93, v95
    dd 0x28b6bf5d    ; 01604: v_max_u32_e32 v91, v93, v95
    dd 0xd61e005a, 0x0586bd5a    ; 01608: v_max3_u32 v90, v90, v94, v97
    dd 0x8b017e0b    ; 01610: s_and_b32 s1, s11, exec_lo
    dd 0xbfa20599    ; 01614: s_cbranch_scc1 1433
    dd 0x38e802ff, 0x00000120    ; 01618: v_or_b32_e32 v116, 0x120, v1
    dd 0x8b017e0a    ; 01620: s_and_b32 s1, s10, exec_lo
    dd 0xbfa1068c    ; 01624: s_cbranch_scc0 1676
    dd 0xbfc00001    ; 01628: s_wait_loadcnt 0x1
    dd 0x36ba6cff, 0x7fffffff    ; 0162c: v_and_b32_e32 v93, 0x7fffffff, v54
    dd 0xd635005f, 0x00601f6d    ; 01634: v_mad_u32 v95, v109, s15, s24
    dd 0xbfc00000    ; 0163c: s_wait_loadcnt 0x0
    dd 0x36c86aff, 0x7fffffff    ; 01640: v_and_b32_e32 v100, 0x7fffffff, v53
    dd 0xbf8704a3    ; 01648: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 0164c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 01650: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a360001, 0x5e403736    ; 01658: v_dual_cndmask_b32 v54, 0, v54, vcc_lo :: v_dual_bitop2_b32 v94, s1, v55 bitop3:0x40
    dd 0xbf870231    ; 01664: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 01668: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 0166c: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x026e6e80    ; 01674: v_cndmask_b32_e32 v55, 0, v55, vcc_lo
    dd 0x7c826cc1    ; 01678: v_cmp_lt_i32_e32 vcc_lo, -1, v54
    dd 0xbf870243    ; 0167c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38c2bc81    ; 01680: v_or_b32_e32 v97, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 01684: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 0168c: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c826ec1    ; 01698: v_cmp_lt_i32_e32 vcc_lo, -1, v55
    dd 0xd44a0001, 0x0202c203    ; 0169c: v_cmp_eq_u32_e64 s1, s3, v97
    dd 0xbf870133    ; 016a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a6c6d5d    ; 016a8: v_xor_b32_e32 v54, v93, v54
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 016ac: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 016b8: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0x3a6e6f5f    ; 016bc: v_xor_b32_e32 v55, v95, v55
    dd 0xbf870234    ; 016c0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010036, 0x01a9ff36, 0xff800000    ; 016c4: v_cndmask_b32_e64 v54, v54, 0xff800000, vcc_lo
    dd 0x36c070ff, 0x7fffffff    ; 016d0: v_and_b32_e32 v96, 0x7fffffff, v56
    dd 0x36be64ff, 0x7fffffff    ; 016d8: v_and_b32_e32 v95, 0x7fffffff, v50
    dd 0xd5010037, 0x0005ff37, 0xff800000    ; 016e0: v_cndmask_b32_e64 v55, v55, 0xff800000, s1
    dd 0xbf870214    ; 016ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010036, 0x000a6c80    ; 016f0: v_cndmask_b32_e64 v54, 0, v54, s2
    dd 0xd44d0002, 0x0202c080    ; 016f8: v_cmp_ne_u32_e64 s2, 0, v96
    dd 0xbf870112    ; 01700: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010060, 0x01a90136    ; 01704: v_cndmask_b32_e64 v96, v54, 0, vcc_lo
    dd 0xd5010038, 0x000a7080    ; 0170c: v_cndmask_b32_e64 v56, 0, v56, s2
    dd 0xd44c0002, 0x0202c20c    ; 01714: v_cmp_gt_u32_e64 s2, s12, v97
    dd 0x36ba72ff, 0x7fffffff    ; 0171c: v_and_b32_e32 v93, 0x7fffffff, v57
    dd 0xbf870004    ; 01724: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c4c15c    ; 01728: v_min_u32_e32 v98, v92, v96
    dd 0xbf88ff83    ; 0172c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c15c    ; 01730: v_max_u32_e32 v92, v92, v96
    dd 0xd5010037, 0x000a6e80    ; 01734: v_cndmask_b32_e64 v55, 0, v55, s2
    dd 0x7c9aba80    ; 0173c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c0c55b    ; 01740: v_max_u32_e32 v96, v91, v98
    dd 0x26b6c55b    ; 01744: v_min_u32_e32 v91, v91, v98
    dd 0xbf8701b4    ; 01748: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010061, 0x00050137    ; 0174c: v_cndmask_b32_e64 v97, v55, 0, s1
    dd 0x02727280    ; 01754: v_cndmask_b32_e32 v57, 0, v57, vcc_lo
    dd 0x7c8270c1    ; 01758: v_cmp_lt_i32_e32 vcc_lo, -1, v56
    dd 0x26c6c35c    ; 0175c: v_min_u32_e32 v99, v92, v97
    dd 0x28b8c35c    ; 01760: v_max_u32_e32 v92, v92, v97
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01764: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9abe80    ; 01770: v_cmp_ne_u32_e32 vcc_lo, 0, v95
    dd 0x38bebc82    ; 01774: v_or_b32_e32 v95, 2, v94
    dd 0x26c4c760    ; 01778: v_min_u32_e32 v98, v96, v99
    dd 0x38bcbc83    ; 0177c: v_or_b32_e32 v94, 3, v94
    dd 0xcf252080, 0x6a32015d, 0x38143832    ; 01780: v_dual_cndmask_b32 v50, 0, v50, vcc_lo :: v_dual_bitop2_b32 v56, v93, v56 bitop3:0x14
    dd 0x7c8272c1    ; 0178c: v_cmp_lt_i32_e32 vcc_lo, -1, v57
    dd 0xd44c0001, 0x0202be0c    ; 01790: v_cmp_gt_u32_e64 s1, s12, v95
    dd 0xd61e005a, 0x058ab75a    ; 01798: v_max3_u32 v90, v90, v91, v98
    dd 0xd635005b, 0x00601f74    ; 017a0: v_mad_u32 v91, v116, s15, s24
    dd 0x36c266ff, 0x7fffffff    ; 017a8: v_and_b32_e32 v97, 0x7fffffff, v51
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 017b0: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94be03    ; 017bc: v_cmp_eq_u32_e32 vcc_lo, s3, v95
    dd 0x28c0c760    ; 017c0: v_max_u32_e32 v96, v96, v99
    dd 0x36c468ff, 0x7fffffff    ; 017c4: v_and_b32_e32 v98, 0x7fffffff, v52
    dd 0xbf870134    ; 017cc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a72735d    ; 017d0: v_xor_b32_e32 v57, v93, v57
    dd 0xd5010038, 0x01a9ff38, 0xff800000    ; 017d4: v_cndmask_b32_e64 v56, v56, 0xff800000, vcc_lo
    dd 0xd656005b, 0x05990b5b    ; 017e0: v_lshl_or_b32 v91, v91, 5, v102
    dd 0xd5010038, 0x00067080    ; 017e8: v_cndmask_b32_e64 v56, 0, v56, s1
    dd 0xd4410001, 0x020264c1    ; 017f0: v_cmp_lt_i32_e64 s1, -1, v50
    dd 0xbf870193    ; 017f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38cab681    ; 017fc: v_or_b32_e32 v101, 1, v91
    dd 0xd501005f, 0x01a90138    ; 01800: v_cndmask_b32_e64 v95, v56, 0, vcc_lo
    dd 0x7c94bc03    ; 01808: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf8701b4    ; 0180c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501005d, 0x0005fec1, 0x80000000    ; 01810: v_cndmask_b32_e64 v93, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202bc0c    ; 0181c: v_cmp_gt_u32_e64 s1, s12, v94
    dd 0xd5010039, 0x01a9ff39, 0xff800000    ; 01824: v_cndmask_b32_e64 v57, v57, 0xff800000, vcc_lo
    dd 0x3a64655d    ; 01830: v_xor_b32_e32 v50, v93, v50
    dd 0x26babf5c    ; 01834: v_min_u32_e32 v93, v92, v95
    dd 0x28b8bf5c    ; 01838: v_max_u32_e32 v92, v92, v95
    dd 0xbf870224    ; 0183c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010039, 0x00067280    ; 01840: v_cndmask_b32_e64 v57, 0, v57, s1
    dd 0xd44a0001, 0x0202b603    ; 01848: v_cmp_eq_u32_e64 s1, s3, v91
    dd 0x28bcbb60    ; 01850: v_max_u32_e32 v94, v96, v93
    dd 0x26babb60    ; 01854: v_min_u32_e32 v93, v96, v93
    dd 0xbf870214    ; 01858: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90139    ; 0185c: v_cndmask_b32_e64 v95, v57, 0, vcc_lo
    dd 0xd5010032, 0x0005ff32, 0xff800000    ; 01864: v_cndmask_b32_e64 v50, v50, 0xff800000, s1
    dd 0x7c98b60c    ; 01870: v_cmp_gt_u32_e32 vcc_lo, s12, v91
    dd 0xbf870223    ; 01874: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c0bf5c    ; 01878: v_min_u32_e32 v96, v92, v95
    dd 0x28b8bf5c    ; 0187c: v_max_u32_e32 v92, v92, v95
    dd 0x02646480    ; 01880: v_cndmask_b32_e32 v50, 0, v50, vcc_lo
    dd 0x7c9ac280    ; 01884: v_cmp_ne_u32_e32 vcc_lo, 0, v97
    dd 0xbf870194    ; 01888: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c2c15e    ; 0188c: v_max_u32_e32 v97, v94, v96
    dd 0xd501005f, 0x00050132    ; 01890: v_cndmask_b32_e64 v95, v50, 0, s1
    dd 0x02666680    ; 01898: v_cndmask_b32_e32 v51, 0, v51, vcc_lo
    dd 0xbf870112    ; 0189c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28c6bf5c    ; 018a0: v_max_u32_e32 v99, v92, v95
    dd 0x7c8266c1    ; 018a4: v_cmp_lt_i32_e32 vcc_lo, -1, v51
    dd 0x26b8bf5c    ; 018a8: v_min_u32_e32 v92, v92, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 018ac: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 018b8: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0xbf870193    ; 018bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c4b961    ; 018c0: v_max_u32_e32 v98, v97, v92
    dd 0xcf252080, 0x6a34015f, 0x33143334    ; 018c4: v_dual_cndmask_b32 v52, 0, v52, vcc_lo :: v_dual_bitop2_b32 v51, v95, v51 bitop3:0x14
    dd 0xbf870251    ; 018d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8268c1    ; 018d4: v_cmp_lt_i32_e32 vcc_lo, -1, v52
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 018d8: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 018e4: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8b682    ; 018e8: v_or_b32_e32 v100, 2, v91
    dd 0x38b6b683    ; 018ec: v_or_b32_e32 v91, 3, v91
    dd 0xcf252080, 0x6a35015f, 0x34143435    ; 018f0: v_dual_cndmask_b32 v53, 0, v53, vcc_lo :: v_dual_bitop2_b32 v52, v95, v52 bitop3:0x14
    dd 0x7c94ca03    ; 018fc: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xbf870122    ; 01900: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02026ac1    ; 01904: v_cmp_lt_i32_e64 s1, -1, v53
    dd 0xd5010033, 0x01a9ff33, 0xff800000    ; 0190c: v_cndmask_b32_e64 v51, v51, 0xff800000, vcc_lo
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 01918: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 01924: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xbf870121    ; 0192c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x0133015f, 0x35143533    ; 01930: v_dual_cndmask_b32 v51, 0, v51, s1 :: v_dual_bitop2_b32 v53, v95, v53 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 0193c: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xd501005f, 0x01a90133    ; 01944: v_cndmask_b32_e64 v95, v51, 0, vcc_lo
    dd 0xbf8701a2    ; 0194c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010034, 0x0005ff34, 0xff800000    ; 01950: v_cndmask_b32_e64 v52, v52, 0xff800000, s1
    dd 0x7c98c80c    ; 0195c: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0x28c8bf63    ; 01960: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 01964: v_min_u32_e32 v95, v99, v95
    dd 0xbf870124    ; 01968: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02686880    ; 0196c: v_cndmask_b32_e32 v52, 0, v52, vcc_lo
    dd 0x7c94b603    ; 01970: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xd5010063, 0x00050134    ; 01974: v_cndmask_b32_e64 v99, v52, 0, s1
    dd 0xd5010035, 0x01a9ff35, 0xff800000    ; 0197c: v_cndmask_b32_e64 v53, v53, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 01988: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26b6c15e    ; 01990: v_min_u32_e32 v91, v94, v96
    dd 0x28bcbf62    ; 01994: v_max_u32_e32 v94, v98, v95
    dd 0x28c0c764    ; 01998: v_max_u32_e32 v96, v100, v99
    dd 0x26c6c764    ; 0199c: v_min_u32_e32 v99, v100, v99
    dd 0xd5010035, 0x00066a80    ; 019a0: v_cndmask_b32_e64 v53, 0, v53, s1
    dd 0xd61e005a, 0x056ebb5a    ; 019a8: v_max3_u32 v90, v90, v93, v91
    dd 0x26b6b961    ; 019b0: v_min_u32_e32 v91, v97, v92
    dd 0x26b8bf62    ; 019b4: v_min_u32_e32 v92, v98, v95
    dd 0x28bac75e    ; 019b8: v_max_u32_e32 v93, v94, v99
    dd 0xd5010064, 0x01a90135    ; 019bc: v_cndmask_b32_e64 v100, v53, 0, vcc_lo
    dd 0x26bcc75e    ; 019c4: v_min_u32_e32 v94, v94, v99
    dd 0xbf870194    ; 019c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572b75a    ; 019cc: v_max3_u32 v90, v90, v91, v92
    dd 0x26bec960    ; 019d4: v_min_u32_e32 v95, v96, v100
    dd 0x28b8c960    ; 019d8: v_max_u32_e32 v92, v96, v100
    dd 0xbf870122    ; 019dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26c2bf5d    ; 019e0: v_min_u32_e32 v97, v93, v95
    dd 0x28b6bf5d    ; 019e4: v_max_u32_e32 v91, v93, v95
    dd 0xd61e005a, 0x0586bd5a    ; 019e8: v_max3_u32 v90, v90, v94, v97
    dd 0x8b017e09    ; 019f0: s_and_b32 s1, s9, exec_lo
    dd 0xbfa2059a    ; 019f4: s_cbranch_scc1 1434
    dd 0x38e602ff, 0x000001a0    ; 019f8: v_or_b32_e32 v115, 0x1a0, v1
    dd 0x8b017e08    ; 01a00: s_and_b32 s1, s8, exec_lo
    dd 0xbfa1068d    ; 01a04: s_cbranch_scc0 1677
    dd 0xbfc00001    ; 01a08: s_wait_loadcnt 0x1
    dd 0x36ba4cff, 0x7fffffff    ; 01a0c: v_and_b32_e32 v93, 0x7fffffff, v38
    dd 0xd635005f, 0x00601f6b    ; 01a14: v_mad_u32 v95, v107, s15, s24
    dd 0xbfc00000    ; 01a1c: s_wait_loadcnt 0x0
    dd 0x36c84aff, 0x7fffffff    ; 01a20: v_and_b32_e32 v100, 0x7fffffff, v37
    dd 0xbf8704a3    ; 01a28: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 01a2c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 01a30: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a260001, 0x5e402726    ; 01a38: v_dual_cndmask_b32 v38, 0, v38, vcc_lo :: v_dual_bitop2_b32 v94, s1, v39 bitop3:0x40
    dd 0xbf870231    ; 01a44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 01a48: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 01a4c: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x024e4e80    ; 01a54: v_cndmask_b32_e32 v39, 0, v39, vcc_lo
    dd 0x7c824cc1    ; 01a58: v_cmp_lt_i32_e32 vcc_lo, -1, v38
    dd 0xbf870243    ; 01a5c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38c2bc81    ; 01a60: v_or_b32_e32 v97, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 01a64: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01a6c: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c824ec1    ; 01a78: v_cmp_lt_i32_e32 vcc_lo, -1, v39
    dd 0xd44a0001, 0x0202c203    ; 01a7c: v_cmp_eq_u32_e64 s1, s3, v97
    dd 0xbf870133    ; 01a84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a4c4d5d    ; 01a88: v_xor_b32_e32 v38, v93, v38
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 01a8c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 01a98: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0x3a4e4f5f    ; 01a9c: v_xor_b32_e32 v39, v95, v39
    dd 0xbf870234    ; 01aa0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010026, 0x01a9ff26, 0xff800000    ; 01aa4: v_cndmask_b32_e64 v38, v38, 0xff800000, vcc_lo
    dd 0x36c050ff, 0x7fffffff    ; 01ab0: v_and_b32_e32 v96, 0x7fffffff, v40
    dd 0x36be44ff, 0x7fffffff    ; 01ab8: v_and_b32_e32 v95, 0x7fffffff, v34
    dd 0xd5010027, 0x0005ff27, 0xff800000    ; 01ac0: v_cndmask_b32_e64 v39, v39, 0xff800000, s1
    dd 0xbf870214    ; 01acc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010026, 0x000a4c80    ; 01ad0: v_cndmask_b32_e64 v38, 0, v38, s2
    dd 0xd44d0002, 0x0202c080    ; 01ad8: v_cmp_ne_u32_e64 s2, 0, v96
    dd 0xbf870112    ; 01ae0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010060, 0x01a90126    ; 01ae4: v_cndmask_b32_e64 v96, v38, 0, vcc_lo
    dd 0xd5010028, 0x000a5080    ; 01aec: v_cndmask_b32_e64 v40, 0, v40, s2
    dd 0xd44c0002, 0x0202c20c    ; 01af4: v_cmp_gt_u32_e64 s2, s12, v97
    dd 0x36ba52ff, 0x7fffffff    ; 01afc: v_and_b32_e32 v93, 0x7fffffff, v41
    dd 0xbf870004    ; 01b04: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c4c15c    ; 01b08: v_min_u32_e32 v98, v92, v96
    dd 0xbf88ff83    ; 01b0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c15c    ; 01b10: v_max_u32_e32 v92, v92, v96
    dd 0xd5010027, 0x000a4e80    ; 01b14: v_cndmask_b32_e64 v39, 0, v39, s2
    dd 0x7c9aba80    ; 01b1c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c0c55b    ; 01b20: v_max_u32_e32 v96, v91, v98
    dd 0x26b6c55b    ; 01b24: v_min_u32_e32 v91, v91, v98
    dd 0xbf8701b4    ; 01b28: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010061, 0x00050127    ; 01b2c: v_cndmask_b32_e64 v97, v39, 0, s1
    dd 0x02525280    ; 01b34: v_cndmask_b32_e32 v41, 0, v41, vcc_lo
    dd 0x7c8250c1    ; 01b38: v_cmp_lt_i32_e32 vcc_lo, -1, v40
    dd 0x26c6c35c    ; 01b3c: v_min_u32_e32 v99, v92, v97
    dd 0x28b8c35c    ; 01b40: v_max_u32_e32 v92, v92, v97
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01b44: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9abe80    ; 01b50: v_cmp_ne_u32_e32 vcc_lo, 0, v95
    dd 0x38bebc82    ; 01b54: v_or_b32_e32 v95, 2, v94
    dd 0x26c4c760    ; 01b58: v_min_u32_e32 v98, v96, v99
    dd 0x38bcbc83    ; 01b5c: v_or_b32_e32 v94, 3, v94
    dd 0xcf252080, 0x6a22015d, 0x28142822    ; 01b60: v_dual_cndmask_b32 v34, 0, v34, vcc_lo :: v_dual_bitop2_b32 v40, v93, v40 bitop3:0x14
    dd 0x7c8252c1    ; 01b6c: v_cmp_lt_i32_e32 vcc_lo, -1, v41
    dd 0xd44c0001, 0x0202be0c    ; 01b70: v_cmp_gt_u32_e64 s1, s12, v95
    dd 0xd61e005a, 0x058ab75a    ; 01b78: v_max3_u32 v90, v90, v91, v98
    dd 0xd635005b, 0x00601f73    ; 01b80: v_mad_u32 v91, v115, s15, s24
    dd 0x36c246ff, 0x7fffffff    ; 01b88: v_and_b32_e32 v97, 0x7fffffff, v35
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01b90: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94be03    ; 01b9c: v_cmp_eq_u32_e32 vcc_lo, s3, v95
    dd 0x28c0c760    ; 01ba0: v_max_u32_e32 v96, v96, v99
    dd 0x36c448ff, 0x7fffffff    ; 01ba4: v_and_b32_e32 v98, 0x7fffffff, v36
    dd 0xbf870134    ; 01bac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a52535d    ; 01bb0: v_xor_b32_e32 v41, v93, v41
    dd 0xd5010028, 0x01a9ff28, 0xff800000    ; 01bb4: v_cndmask_b32_e64 v40, v40, 0xff800000, vcc_lo
    dd 0xd656005b, 0x05990b5b    ; 01bc0: v_lshl_or_b32 v91, v91, 5, v102
    dd 0xd5010028, 0x00065080    ; 01bc8: v_cndmask_b32_e64 v40, 0, v40, s1
    dd 0xd4410001, 0x020244c1    ; 01bd0: v_cmp_lt_i32_e64 s1, -1, v34
    dd 0xbf870193    ; 01bd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38cab681    ; 01bdc: v_or_b32_e32 v101, 1, v91
    dd 0xd501005f, 0x01a90128    ; 01be0: v_cndmask_b32_e64 v95, v40, 0, vcc_lo
    dd 0x7c94bc03    ; 01be8: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf8701b4    ; 01bec: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501005d, 0x0005fec1, 0x80000000    ; 01bf0: v_cndmask_b32_e64 v93, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202bc0c    ; 01bfc: v_cmp_gt_u32_e64 s1, s12, v94
    dd 0xd5010029, 0x01a9ff29, 0xff800000    ; 01c04: v_cndmask_b32_e64 v41, v41, 0xff800000, vcc_lo
    dd 0x3a44455d    ; 01c10: v_xor_b32_e32 v34, v93, v34
    dd 0x26babf5c    ; 01c14: v_min_u32_e32 v93, v92, v95
    dd 0x28b8bf5c    ; 01c18: v_max_u32_e32 v92, v92, v95
    dd 0xbf870224    ; 01c1c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010029, 0x00065280    ; 01c20: v_cndmask_b32_e64 v41, 0, v41, s1
    dd 0xd44a0001, 0x0202b603    ; 01c28: v_cmp_eq_u32_e64 s1, s3, v91
    dd 0x28bcbb60    ; 01c30: v_max_u32_e32 v94, v96, v93
    dd 0x26babb60    ; 01c34: v_min_u32_e32 v93, v96, v93
    dd 0xbf870214    ; 01c38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90129    ; 01c3c: v_cndmask_b32_e64 v95, v41, 0, vcc_lo
    dd 0xd5010022, 0x0005ff22, 0xff800000    ; 01c44: v_cndmask_b32_e64 v34, v34, 0xff800000, s1
    dd 0x7c98b60c    ; 01c50: v_cmp_gt_u32_e32 vcc_lo, s12, v91
    dd 0xbf870223    ; 01c54: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c0bf5c    ; 01c58: v_min_u32_e32 v96, v92, v95
    dd 0x28b8bf5c    ; 01c5c: v_max_u32_e32 v92, v92, v95
    dd 0x02444480    ; 01c60: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c9ac280    ; 01c64: v_cmp_ne_u32_e32 vcc_lo, 0, v97
    dd 0xbf870194    ; 01c68: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c2c15e    ; 01c6c: v_max_u32_e32 v97, v94, v96
    dd 0xd501005f, 0x00050122    ; 01c70: v_cndmask_b32_e64 v95, v34, 0, s1
    dd 0x02464680    ; 01c78: v_cndmask_b32_e32 v35, 0, v35, vcc_lo
    dd 0xbf870112    ; 01c7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28c6bf5c    ; 01c80: v_max_u32_e32 v99, v92, v95
    dd 0x7c8246c1    ; 01c84: v_cmp_lt_i32_e32 vcc_lo, -1, v35
    dd 0x26b8bf5c    ; 01c88: v_min_u32_e32 v92, v92, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 01c8c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 01c98: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0xbf870193    ; 01c9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c4b961    ; 01ca0: v_max_u32_e32 v98, v97, v92
    dd 0xcf252080, 0x6a24015f, 0x23142324    ; 01ca4: v_dual_cndmask_b32 v36, 0, v36, vcc_lo :: v_dual_bitop2_b32 v35, v95, v35 bitop3:0x14
    dd 0xbf870251    ; 01cb0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8248c1    ; 01cb4: v_cmp_lt_i32_e32 vcc_lo, -1, v36
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 01cb8: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 01cc4: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8b682    ; 01cc8: v_or_b32_e32 v100, 2, v91
    dd 0x38b6b683    ; 01ccc: v_or_b32_e32 v91, 3, v91
    dd 0xcf252080, 0x6a25015f, 0x24142425    ; 01cd0: v_dual_cndmask_b32 v37, 0, v37, vcc_lo :: v_dual_bitop2_b32 v36, v95, v36 bitop3:0x14
    dd 0x7c94ca03    ; 01cdc: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xbf870122    ; 01ce0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02024ac1    ; 01ce4: v_cmp_lt_i32_e64 s1, -1, v37
    dd 0xd5010023, 0x01a9ff23, 0xff800000    ; 01cec: v_cndmask_b32_e64 v35, v35, 0xff800000, vcc_lo
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 01cf8: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 01d04: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xbf870121    ; 01d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x0123015f, 0x25142523    ; 01d10: v_dual_cndmask_b32 v35, 0, v35, s1 :: v_dual_bitop2_b32 v37, v95, v37 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 01d1c: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xd501005f, 0x01a90123    ; 01d24: v_cndmask_b32_e64 v95, v35, 0, vcc_lo
    dd 0xbf8701a2    ; 01d2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010024, 0x0005ff24, 0xff800000    ; 01d30: v_cndmask_b32_e64 v36, v36, 0xff800000, s1
    dd 0x7c98c80c    ; 01d3c: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0x28c8bf63    ; 01d40: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 01d44: v_min_u32_e32 v95, v99, v95
    dd 0xbf870124    ; 01d48: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02484880    ; 01d4c: v_cndmask_b32_e32 v36, 0, v36, vcc_lo
    dd 0x7c94b603    ; 01d50: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xd5010063, 0x00050124    ; 01d54: v_cndmask_b32_e64 v99, v36, 0, s1
    dd 0xd5010025, 0x01a9ff25, 0xff800000    ; 01d5c: v_cndmask_b32_e64 v37, v37, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 01d68: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26b6c15e    ; 01d70: v_min_u32_e32 v91, v94, v96
    dd 0x28bcbf62    ; 01d74: v_max_u32_e32 v94, v98, v95
    dd 0x28c0c764    ; 01d78: v_max_u32_e32 v96, v100, v99
    dd 0x26c6c764    ; 01d7c: v_min_u32_e32 v99, v100, v99
    dd 0xd5010025, 0x00064a80    ; 01d80: v_cndmask_b32_e64 v37, 0, v37, s1
    dd 0xd61e005a, 0x056ebb5a    ; 01d88: v_max3_u32 v90, v90, v93, v91
    dd 0x26b6b961    ; 01d90: v_min_u32_e32 v91, v97, v92
    dd 0x26b8bf62    ; 01d94: v_min_u32_e32 v92, v98, v95
    dd 0x28bac75e    ; 01d98: v_max_u32_e32 v93, v94, v99
    dd 0xd5010064, 0x01a90125    ; 01d9c: v_cndmask_b32_e64 v100, v37, 0, vcc_lo
    dd 0x26bcc75e    ; 01da4: v_min_u32_e32 v94, v94, v99
    dd 0xbf870194    ; 01da8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572b75a    ; 01dac: v_max3_u32 v90, v90, v91, v92
    dd 0x26bec960    ; 01db4: v_min_u32_e32 v95, v96, v100
    dd 0x28b8c960    ; 01db8: v_max_u32_e32 v92, v96, v100
    dd 0xbf870122    ; 01dbc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26c2bf5d    ; 01dc0: v_min_u32_e32 v97, v93, v95
    dd 0x28b6bf5d    ; 01dc4: v_max_u32_e32 v91, v93, v95
    dd 0xd61e005a, 0x0586bd5a    ; 01dc8: v_max3_u32 v90, v90, v94, v97
    dd 0x8b017e07    ; 01dd0: s_and_b32 s1, s7, exec_lo
    dd 0xbfa2059b    ; 01dd4: s_cbranch_scc1 1435
    dd 0x38e402ff, 0x00000220    ; 01dd8: v_or_b32_e32 v114, 0x220, v1
    dd 0x8b017e06    ; 01de0: s_and_b32 s1, s6, exec_lo
    dd 0xbfa1068e    ; 01de4: s_cbranch_scc0 1678
    dd 0xbfc00001    ; 01de8: s_wait_loadcnt 0x1
    dd 0x36ba2cff, 0x7fffffff    ; 01dec: v_and_b32_e32 v93, 0x7fffffff, v22
    dd 0xd635005f, 0x00601f69    ; 01df4: v_mad_u32 v95, v105, s15, s24
    dd 0xbfc00000    ; 01dfc: s_wait_loadcnt 0x0
    dd 0x36c82aff, 0x7fffffff    ; 01e00: v_and_b32_e32 v100, 0x7fffffff, v21
    dd 0xbf8704a3    ; 01e08: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 01e0c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 01e10: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a160001, 0x5e401716    ; 01e18: v_dual_cndmask_b32 v22, 0, v22, vcc_lo :: v_dual_bitop2_b32 v94, s1, v23 bitop3:0x40
    dd 0xbf870231    ; 01e24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 01e28: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 01e2c: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x022e2e80    ; 01e34: v_cndmask_b32_e32 v23, 0, v23, vcc_lo
    dd 0x7c822cc1    ; 01e38: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xbf870243    ; 01e3c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38c2bc81    ; 01e40: v_or_b32_e32 v97, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 01e44: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01e4c: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c822ec1    ; 01e58: v_cmp_lt_i32_e32 vcc_lo, -1, v23
    dd 0xd44a0001, 0x0202c203    ; 01e5c: v_cmp_eq_u32_e64 s1, s3, v97
    dd 0xbf870133    ; 01e64: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a2c2d5d    ; 01e68: v_xor_b32_e32 v22, v93, v22
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 01e6c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 01e78: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0x3a2e2f5f    ; 01e7c: v_xor_b32_e32 v23, v95, v23
    dd 0xbf870234    ; 01e80: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010016, 0x01a9ff16, 0xff800000    ; 01e84: v_cndmask_b32_e64 v22, v22, 0xff800000, vcc_lo
    dd 0x36c030ff, 0x7fffffff    ; 01e90: v_and_b32_e32 v96, 0x7fffffff, v24
    dd 0x36be24ff, 0x7fffffff    ; 01e98: v_and_b32_e32 v95, 0x7fffffff, v18
    dd 0xd5010017, 0x0005ff17, 0xff800000    ; 01ea0: v_cndmask_b32_e64 v23, v23, 0xff800000, s1
    dd 0xbf870214    ; 01eac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010016, 0x000a2c80    ; 01eb0: v_cndmask_b32_e64 v22, 0, v22, s2
    dd 0xd44d0002, 0x0202c080    ; 01eb8: v_cmp_ne_u32_e64 s2, 0, v96
    dd 0xbf870112    ; 01ec0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010060, 0x01a90116    ; 01ec4: v_cndmask_b32_e64 v96, v22, 0, vcc_lo
    dd 0xd5010018, 0x000a3080    ; 01ecc: v_cndmask_b32_e64 v24, 0, v24, s2
    dd 0xd44c0002, 0x0202c20c    ; 01ed4: v_cmp_gt_u32_e64 s2, s12, v97
    dd 0x36ba32ff, 0x7fffffff    ; 01edc: v_and_b32_e32 v93, 0x7fffffff, v25
    dd 0xbf870004    ; 01ee4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c4c15c    ; 01ee8: v_min_u32_e32 v98, v92, v96
    dd 0xbf88ff83    ; 01eec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c15c    ; 01ef0: v_max_u32_e32 v92, v92, v96
    dd 0xd5010017, 0x000a2e80    ; 01ef4: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x7c9aba80    ; 01efc: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c0c55b    ; 01f00: v_max_u32_e32 v96, v91, v98
    dd 0x26b6c55b    ; 01f04: v_min_u32_e32 v91, v91, v98
    dd 0xbf8701b4    ; 01f08: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010061, 0x00050117    ; 01f0c: v_cndmask_b32_e64 v97, v23, 0, s1
    dd 0x02323280    ; 01f14: v_cndmask_b32_e32 v25, 0, v25, vcc_lo
    dd 0x7c8230c1    ; 01f18: v_cmp_lt_i32_e32 vcc_lo, -1, v24
    dd 0x26c6c35c    ; 01f1c: v_min_u32_e32 v99, v92, v97
    dd 0x28b8c35c    ; 01f20: v_max_u32_e32 v92, v92, v97
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01f24: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9abe80    ; 01f30: v_cmp_ne_u32_e32 vcc_lo, 0, v95
    dd 0x38bebc82    ; 01f34: v_or_b32_e32 v95, 2, v94
    dd 0x26c4c760    ; 01f38: v_min_u32_e32 v98, v96, v99
    dd 0x38bcbc83    ; 01f3c: v_or_b32_e32 v94, 3, v94
    dd 0xcf252080, 0x6a12015d, 0x18141812    ; 01f40: v_dual_cndmask_b32 v18, 0, v18, vcc_lo :: v_dual_bitop2_b32 v24, v93, v24 bitop3:0x14
    dd 0x7c8232c1    ; 01f4c: v_cmp_lt_i32_e32 vcc_lo, -1, v25
    dd 0xd44c0001, 0x0202be0c    ; 01f50: v_cmp_gt_u32_e64 s1, s12, v95
    dd 0xd61e005a, 0x058ab75a    ; 01f58: v_max3_u32 v90, v90, v91, v98
    dd 0xd635005b, 0x00601f72    ; 01f60: v_mad_u32 v91, v114, s15, s24
    dd 0x36c226ff, 0x7fffffff    ; 01f68: v_and_b32_e32 v97, 0x7fffffff, v19
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 01f70: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94be03    ; 01f7c: v_cmp_eq_u32_e32 vcc_lo, s3, v95
    dd 0x28c0c760    ; 01f80: v_max_u32_e32 v96, v96, v99
    dd 0x36c428ff, 0x7fffffff    ; 01f84: v_and_b32_e32 v98, 0x7fffffff, v20
    dd 0xbf870134    ; 01f8c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a32335d    ; 01f90: v_xor_b32_e32 v25, v93, v25
    dd 0xd5010018, 0x01a9ff18, 0xff800000    ; 01f94: v_cndmask_b32_e64 v24, v24, 0xff800000, vcc_lo
    dd 0xd656005b, 0x05990b5b    ; 01fa0: v_lshl_or_b32 v91, v91, 5, v102
    dd 0xd5010018, 0x00063080    ; 01fa8: v_cndmask_b32_e64 v24, 0, v24, s1
    dd 0xd4410001, 0x020224c1    ; 01fb0: v_cmp_lt_i32_e64 s1, -1, v18
    dd 0xbf870193    ; 01fb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38cab681    ; 01fbc: v_or_b32_e32 v101, 1, v91
    dd 0xd501005f, 0x01a90118    ; 01fc0: v_cndmask_b32_e64 v95, v24, 0, vcc_lo
    dd 0x7c94bc03    ; 01fc8: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf8701b4    ; 01fcc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501005d, 0x0005fec1, 0x80000000    ; 01fd0: v_cndmask_b32_e64 v93, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202bc0c    ; 01fdc: v_cmp_gt_u32_e64 s1, s12, v94
    dd 0xd5010019, 0x01a9ff19, 0xff800000    ; 01fe4: v_cndmask_b32_e64 v25, v25, 0xff800000, vcc_lo
    dd 0x3a24255d    ; 01ff0: v_xor_b32_e32 v18, v93, v18
    dd 0x26babf5c    ; 01ff4: v_min_u32_e32 v93, v92, v95
    dd 0x28b8bf5c    ; 01ff8: v_max_u32_e32 v92, v92, v95
    dd 0xbf870224    ; 01ffc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010019, 0x00063280    ; 02000: v_cndmask_b32_e64 v25, 0, v25, s1
    dd 0xd44a0001, 0x0202b603    ; 02008: v_cmp_eq_u32_e64 s1, s3, v91
    dd 0x28bcbb60    ; 02010: v_max_u32_e32 v94, v96, v93
    dd 0x26babb60    ; 02014: v_min_u32_e32 v93, v96, v93
    dd 0xbf870214    ; 02018: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90119    ; 0201c: v_cndmask_b32_e64 v95, v25, 0, vcc_lo
    dd 0xd5010012, 0x0005ff12, 0xff800000    ; 02024: v_cndmask_b32_e64 v18, v18, 0xff800000, s1
    dd 0x7c98b60c    ; 02030: v_cmp_gt_u32_e32 vcc_lo, s12, v91
    dd 0xbf870223    ; 02034: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c0bf5c    ; 02038: v_min_u32_e32 v96, v92, v95
    dd 0x28b8bf5c    ; 0203c: v_max_u32_e32 v92, v92, v95
    dd 0x02242480    ; 02040: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c9ac280    ; 02044: v_cmp_ne_u32_e32 vcc_lo, 0, v97
    dd 0xbf870194    ; 02048: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c2c15e    ; 0204c: v_max_u32_e32 v97, v94, v96
    dd 0xd501005f, 0x00050112    ; 02050: v_cndmask_b32_e64 v95, v18, 0, s1
    dd 0x02262680    ; 02058: v_cndmask_b32_e32 v19, 0, v19, vcc_lo
    dd 0xbf870112    ; 0205c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28c6bf5c    ; 02060: v_max_u32_e32 v99, v92, v95
    dd 0x7c8226c1    ; 02064: v_cmp_lt_i32_e32 vcc_lo, -1, v19
    dd 0x26b8bf5c    ; 02068: v_min_u32_e32 v92, v92, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 0206c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 02078: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0xbf870193    ; 0207c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c4b961    ; 02080: v_max_u32_e32 v98, v97, v92
    dd 0xcf252080, 0x6a14015f, 0x13141314    ; 02084: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_bitop2_b32 v19, v95, v19 bitop3:0x14
    dd 0xbf870251    ; 02090: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8228c1    ; 02094: v_cmp_lt_i32_e32 vcc_lo, -1, v20
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 02098: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 020a4: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8b682    ; 020a8: v_or_b32_e32 v100, 2, v91
    dd 0x38b6b683    ; 020ac: v_or_b32_e32 v91, 3, v91
    dd 0xcf252080, 0x6a15015f, 0x14141415    ; 020b0: v_dual_cndmask_b32 v21, 0, v21, vcc_lo :: v_dual_bitop2_b32 v20, v95, v20 bitop3:0x14
    dd 0x7c94ca03    ; 020bc: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xbf870122    ; 020c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02022ac1    ; 020c4: v_cmp_lt_i32_e64 s1, -1, v21
    dd 0xd5010013, 0x01a9ff13, 0xff800000    ; 020cc: v_cndmask_b32_e64 v19, v19, 0xff800000, vcc_lo
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 020d8: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 020e4: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xbf870121    ; 020ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x0113015f, 0x15141513    ; 020f0: v_dual_cndmask_b32 v19, 0, v19, s1 :: v_dual_bitop2_b32 v21, v95, v21 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 020fc: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xd501005f, 0x01a90113    ; 02104: v_cndmask_b32_e64 v95, v19, 0, vcc_lo
    dd 0xbf8701a2    ; 0210c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010014, 0x0005ff14, 0xff800000    ; 02110: v_cndmask_b32_e64 v20, v20, 0xff800000, s1
    dd 0x7c98c80c    ; 0211c: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0x28c8bf63    ; 02120: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 02124: v_min_u32_e32 v95, v99, v95
    dd 0xbf870124    ; 02128: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02282880    ; 0212c: v_cndmask_b32_e32 v20, 0, v20, vcc_lo
    dd 0x7c94b603    ; 02130: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xd5010063, 0x00050114    ; 02134: v_cndmask_b32_e64 v99, v20, 0, s1
    dd 0xd5010015, 0x01a9ff15, 0xff800000    ; 0213c: v_cndmask_b32_e64 v21, v21, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 02148: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26b6c15e    ; 02150: v_min_u32_e32 v91, v94, v96
    dd 0x28bcbf62    ; 02154: v_max_u32_e32 v94, v98, v95
    dd 0x28c0c764    ; 02158: v_max_u32_e32 v96, v100, v99
    dd 0x26c6c764    ; 0215c: v_min_u32_e32 v99, v100, v99
    dd 0xd5010015, 0x00062a80    ; 02160: v_cndmask_b32_e64 v21, 0, v21, s1
    dd 0xd61e005a, 0x056ebb5a    ; 02168: v_max3_u32 v90, v90, v93, v91
    dd 0x26b6b961    ; 02170: v_min_u32_e32 v91, v97, v92
    dd 0x26b8bf62    ; 02174: v_min_u32_e32 v92, v98, v95
    dd 0x28bac75e    ; 02178: v_max_u32_e32 v93, v94, v99
    dd 0xd5010064, 0x01a90115    ; 0217c: v_cndmask_b32_e64 v100, v21, 0, vcc_lo
    dd 0x26bcc75e    ; 02184: v_min_u32_e32 v94, v94, v99
    dd 0xbf870194    ; 02188: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572b75a    ; 0218c: v_max3_u32 v90, v90, v91, v92
    dd 0x26bec960    ; 02194: v_min_u32_e32 v95, v96, v100
    dd 0x28b8c960    ; 02198: v_max_u32_e32 v92, v96, v100
    dd 0xbf870122    ; 0219c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26c2bf5d    ; 021a0: v_min_u32_e32 v97, v93, v95
    dd 0x28b6bf5d    ; 021a4: v_max_u32_e32 v91, v93, v95
    dd 0xd61e005a, 0x0586bd5a    ; 021a8: v_max3_u32 v90, v90, v94, v97
    dd 0x8b017e05    ; 021b0: s_and_b32 s1, s5, exec_lo
    dd 0xbfa2059c    ; 021b4: s_cbranch_scc1 1436
    dd 0x38e202ff, 0x000002a0    ; 021b8: v_or_b32_e32 v113, 0x2a0, v1
    dd 0x8b017e04    ; 021c0: s_and_b32 s1, s4, exec_lo
    dd 0xbfa100f2    ; 021c4: s_cbranch_scc0 242
    dd 0xbfc00001    ; 021c8: s_wait_loadcnt 0x1
    dd 0x36ba0cff, 0x7fffffff    ; 021cc: v_and_b32_e32 v93, 0x7fffffff, v6
    dd 0xd635005f, 0x00601f67    ; 021d4: v_mad_u32 v95, v103, s15, s24
    dd 0xbfc00000    ; 021dc: s_wait_loadcnt 0x0
    dd 0x36c80aff, 0x7fffffff    ; 021e0: v_and_b32_e32 v100, 0x7fffffff, v5
    dd 0xbf8704a3    ; 021e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 021ec: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 021f0: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a060001, 0x5e400706    ; 021f8: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v94, s1, v7 bitop3:0x40
    dd 0xbf870231    ; 02204: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 02208: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 0220c: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x020e0e80    ; 02214: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c820cc1    ; 02218: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xbf870243    ; 0221c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38c2bc81    ; 02220: v_or_b32_e32 v97, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 02224: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 0222c: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c820ec1    ; 02238: v_cmp_lt_i32_e32 vcc_lo, -1, v7
    dd 0xd44a0001, 0x0202c203    ; 0223c: v_cmp_eq_u32_e64 s1, s3, v97
    dd 0xbf870133    ; 02244: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a0c0d5d    ; 02248: v_xor_b32_e32 v6, v93, v6
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 0224c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 02258: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0x3a0e0f5f    ; 0225c: v_xor_b32_e32 v7, v95, v7
    dd 0xbf870234    ; 02260: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010006, 0x01a9ff06, 0xff800000    ; 02264: v_cndmask_b32_e64 v6, v6, 0xff800000, vcc_lo
    dd 0x36c010ff, 0x7fffffff    ; 02270: v_and_b32_e32 v96, 0x7fffffff, v8
    dd 0x36be04ff, 0x7fffffff    ; 02278: v_and_b32_e32 v95, 0x7fffffff, v2
    dd 0xd5010007, 0x0005ff07, 0xff800000    ; 02280: v_cndmask_b32_e64 v7, v7, 0xff800000, s1
    dd 0xbf870214    ; 0228c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010006, 0x000a0c80    ; 02290: v_cndmask_b32_e64 v6, 0, v6, s2
    dd 0xd44d0002, 0x0202c080    ; 02298: v_cmp_ne_u32_e64 s2, 0, v96
    dd 0xbf870112    ; 022a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010060, 0x01a90106    ; 022a4: v_cndmask_b32_e64 v96, v6, 0, vcc_lo
    dd 0xd5010008, 0x000a1080    ; 022ac: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd44c0002, 0x0202c20c    ; 022b4: v_cmp_gt_u32_e64 s2, s12, v97
    dd 0x36ba12ff, 0x7fffffff    ; 022bc: v_and_b32_e32 v93, 0x7fffffff, v9
    dd 0xbf870004    ; 022c4: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c4c15c    ; 022c8: v_min_u32_e32 v98, v92, v96
    dd 0xbf88ff83    ; 022cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c15c    ; 022d0: v_max_u32_e32 v92, v92, v96
    dd 0xd5010007, 0x000a0e80    ; 022d4: v_cndmask_b32_e64 v7, 0, v7, s2
    dd 0x7c9aba80    ; 022dc: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c0c55b    ; 022e0: v_max_u32_e32 v96, v91, v98
    dd 0x26b6c55b    ; 022e4: v_min_u32_e32 v91, v91, v98
    dd 0xbf8701b4    ; 022e8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010061, 0x00050107    ; 022ec: v_cndmask_b32_e64 v97, v7, 0, s1
    dd 0x02121280    ; 022f4: v_cndmask_b32_e32 v9, 0, v9, vcc_lo
    dd 0x7c8210c1    ; 022f8: v_cmp_lt_i32_e32 vcc_lo, -1, v8
    dd 0x26c6c35c    ; 022fc: v_min_u32_e32 v99, v92, v97
    dd 0x28b8c35c    ; 02300: v_max_u32_e32 v92, v92, v97
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 02304: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9abe80    ; 02310: v_cmp_ne_u32_e32 vcc_lo, 0, v95
    dd 0x38bebc82    ; 02314: v_or_b32_e32 v95, 2, v94
    dd 0x26c4c760    ; 02318: v_min_u32_e32 v98, v96, v99
    dd 0x38bcbc83    ; 0231c: v_or_b32_e32 v94, 3, v94
    dd 0xcf252080, 0x6a02015d, 0x08140802    ; 02320: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_bitop2_b32 v8, v93, v8 bitop3:0x14
    dd 0x7c8212c1    ; 0232c: v_cmp_lt_i32_e32 vcc_lo, -1, v9
    dd 0xd44c0001, 0x0202be0c    ; 02330: v_cmp_gt_u32_e64 s1, s12, v95
    dd 0xd61e005a, 0x058ab75a    ; 02338: v_max3_u32 v90, v90, v91, v98
    dd 0xd635005b, 0x00601f71    ; 02340: v_mad_u32 v91, v113, s15, s24
    dd 0x36c206ff, 0x7fffffff    ; 02348: v_and_b32_e32 v97, 0x7fffffff, v3
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 02350: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94be03    ; 0235c: v_cmp_eq_u32_e32 vcc_lo, s3, v95
    dd 0x28c0c760    ; 02360: v_max_u32_e32 v96, v96, v99
    dd 0x36c408ff, 0x7fffffff    ; 02364: v_and_b32_e32 v98, 0x7fffffff, v4
    dd 0xbf870134    ; 0236c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a12135d    ; 02370: v_xor_b32_e32 v9, v93, v9
    dd 0xd5010008, 0x01a9ff08, 0xff800000    ; 02374: v_cndmask_b32_e64 v8, v8, 0xff800000, vcc_lo
    dd 0xd656005b, 0x05990b5b    ; 02380: v_lshl_or_b32 v91, v91, 5, v102
    dd 0xd5010008, 0x00061080    ; 02388: v_cndmask_b32_e64 v8, 0, v8, s1
    dd 0xd4410001, 0x020204c1    ; 02390: v_cmp_lt_i32_e64 s1, -1, v2
    dd 0xbf870193    ; 02398: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38cab681    ; 0239c: v_or_b32_e32 v101, 1, v91
    dd 0xd501005f, 0x01a90108    ; 023a0: v_cndmask_b32_e64 v95, v8, 0, vcc_lo
    dd 0x7c94bc03    ; 023a8: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf8701b4    ; 023ac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501005d, 0x0005fec1, 0x80000000    ; 023b0: v_cndmask_b32_e64 v93, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202bc0c    ; 023bc: v_cmp_gt_u32_e64 s1, s12, v94
    dd 0xd5010009, 0x01a9ff09, 0xff800000    ; 023c4: v_cndmask_b32_e64 v9, v9, 0xff800000, vcc_lo
    dd 0x3a04055d    ; 023d0: v_xor_b32_e32 v2, v93, v2
    dd 0x26babf5c    ; 023d4: v_min_u32_e32 v93, v92, v95
    dd 0x28b8bf5c    ; 023d8: v_max_u32_e32 v92, v92, v95
    dd 0xbf870224    ; 023dc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010009, 0x00061280    ; 023e0: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44a0001, 0x0202b603    ; 023e8: v_cmp_eq_u32_e64 s1, s3, v91
    dd 0x28bcbb60    ; 023f0: v_max_u32_e32 v94, v96, v93
    dd 0x26babb60    ; 023f4: v_min_u32_e32 v93, v96, v93
    dd 0xbf870214    ; 023f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90109    ; 023fc: v_cndmask_b32_e64 v95, v9, 0, vcc_lo
    dd 0xd5010002, 0x0005ff02, 0xff800000    ; 02404: v_cndmask_b32_e64 v2, v2, 0xff800000, s1
    dd 0x7c98b60c    ; 02410: v_cmp_gt_u32_e32 vcc_lo, s12, v91
    dd 0xbf870223    ; 02414: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c0bf5c    ; 02418: v_min_u32_e32 v96, v92, v95
    dd 0x28b8bf5c    ; 0241c: v_max_u32_e32 v92, v92, v95
    dd 0x02040480    ; 02420: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c9ac280    ; 02424: v_cmp_ne_u32_e32 vcc_lo, 0, v97
    dd 0xbf870194    ; 02428: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c2c15e    ; 0242c: v_max_u32_e32 v97, v94, v96
    dd 0xd501005f, 0x00050102    ; 02430: v_cndmask_b32_e64 v95, v2, 0, s1
    dd 0x02060680    ; 02438: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870112    ; 0243c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28c6bf5c    ; 02440: v_max_u32_e32 v99, v92, v95
    dd 0x7c8206c1    ; 02444: v_cmp_lt_i32_e32 vcc_lo, -1, v3
    dd 0x26b8bf5c    ; 02448: v_min_u32_e32 v92, v92, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 0244c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 02458: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0xbf870193    ; 0245c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28c4b961    ; 02460: v_max_u32_e32 v98, v97, v92
    dd 0xcf252080, 0x6a04015f, 0x03140304    ; 02464: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_bitop2_b32 v3, v95, v3 bitop3:0x14
    dd 0xbf870251    ; 02470: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8208c1    ; 02474: v_cmp_lt_i32_e32 vcc_lo, -1, v4
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 02478: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 02484: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8b682    ; 02488: v_or_b32_e32 v100, 2, v91
    dd 0x38b6b683    ; 0248c: v_or_b32_e32 v91, 3, v91
    dd 0xcf252080, 0x6a05015f, 0x04140405    ; 02490: v_dual_cndmask_b32 v5, 0, v5, vcc_lo :: v_dual_bitop2_b32 v4, v95, v4 bitop3:0x14
    dd 0x7c94ca03    ; 0249c: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xbf870122    ; 024a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02020ac1    ; 024a4: v_cmp_lt_i32_e64 s1, -1, v5
    dd 0xd5010003, 0x01a9ff03, 0xff800000    ; 024ac: v_cndmask_b32_e64 v3, v3, 0xff800000, vcc_lo
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 024b8: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 024c4: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xbf870121    ; 024cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x0103015f, 0x05140503    ; 024d0: v_dual_cndmask_b32 v3, 0, v3, s1 :: v_dual_bitop2_b32 v5, v95, v5 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 024dc: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xd501005f, 0x01a90103    ; 024e4: v_cndmask_b32_e64 v95, v3, 0, vcc_lo
    dd 0xbf8701a2    ; 024ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010004, 0x0005ff04, 0xff800000    ; 024f0: v_cndmask_b32_e64 v4, v4, 0xff800000, s1
    dd 0x7c98c80c    ; 024fc: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0x28c8bf63    ; 02500: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 02504: v_min_u32_e32 v95, v99, v95
    dd 0xbf870124    ; 02508: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02080880    ; 0250c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c94b603    ; 02510: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xd5010063, 0x00050104    ; 02514: v_cndmask_b32_e64 v99, v4, 0, s1
    dd 0xd5010005, 0x01a9ff05, 0xff800000    ; 0251c: v_cndmask_b32_e64 v5, v5, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202b60c    ; 02528: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x26b6c15e    ; 02530: v_min_u32_e32 v91, v94, v96
    dd 0x28bcbf62    ; 02534: v_max_u32_e32 v94, v98, v95
    dd 0x28c0c764    ; 02538: v_max_u32_e32 v96, v100, v99
    dd 0x26c6c764    ; 0253c: v_min_u32_e32 v99, v100, v99
    dd 0xd5010005, 0x00060a80    ; 02540: v_cndmask_b32_e64 v5, 0, v5, s1
    dd 0xd61e005a, 0x056ebb5a    ; 02548: v_max3_u32 v90, v90, v93, v91
    dd 0x26b6b961    ; 02550: v_min_u32_e32 v91, v97, v92
    dd 0x26b8bf62    ; 02554: v_min_u32_e32 v92, v98, v95
    dd 0x28bac75e    ; 02558: v_max_u32_e32 v93, v94, v99
    dd 0xd5010064, 0x01a90105    ; 0255c: v_cndmask_b32_e64 v100, v5, 0, vcc_lo
    dd 0x26bcc75e    ; 02564: v_min_u32_e32 v94, v94, v99
    dd 0xbf870194    ; 02568: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572b75a    ; 0256c: v_max3_u32 v90, v90, v91, v92
    dd 0x26bec960    ; 02574: v_min_u32_e32 v95, v96, v100
    dd 0x28b8c960    ; 02578: v_max_u32_e32 v92, v96, v100
    dd 0xbf870122    ; 0257c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26c2bf5d    ; 02580: v_min_u32_e32 v97, v93, v95
    dd 0x28b6bf5d    ; 02584: v_max_u32_e32 v91, v93, v95
    dd 0xd61e005a, 0x0586bd5a    ; 02588: v_max3_u32 v90, v90, v94, v97
    dd 0x36c2009f    ; 02590: v_and_b32_e32 v97, 31, v0
    dd 0xbe8e0080    ; 02594: s_mov_b32 s14, 0
    dd 0xbf870121    ; 02598: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30bcc282    ; 0259c: v_lshlrev_b32_e32 v94, 2, v97
    dd 0xd44a0001, 0x0202c280    ; 025a0: v_cmp_eq_u32_e64 s1, 0, v97
    dd 0x3ababcc0    ; 025a8: v_xor_b32_e32 v93, 64, v94
    dd 0x3abebca0    ; 025ac: v_xor_b32_e32 v95, 32, v94
    dd 0x3ac0bc90    ; 025b0: v_xor_b32_e32 v96, 16, v94
    dd 0xbf882f9f    ; 025b4: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x5d005c5d    ; 025b8: ds_bpermute_b32 v93, v93, v92
    dd 0xbfc60000    ; 025c0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 025c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28babb5c    ; 025c8: v_max_u32_e32 v93, v92, v93
    dd 0xbf880f9f    ; 025cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005d5f    ; 025d0: ds_bpermute_b32 v95, v95, v93
    dd 0xbfc60000    ; 025d8: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 025dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28babf5d    ; 025e0: v_max_u32_e32 v93, v93, v95
    dd 0xbf880f9f    ; 025e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005d60    ; 025e8: ds_bpermute_b32 v95, v96, v93
    dd 0xbf88ff83    ; 025f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3ac0bc88    ; 025f4: v_xor_b32_e32 v96, 8, v94
    dd 0x3abcbc84    ; 025f8: v_xor_b32_e32 v94, 4, v94
    dd 0xbfc60000    ; 025fc: s_wait_dscnt 0x0
    dd 0x28babf5d    ; 02600: v_max_u32_e32 v93, v93, v95
    dd 0xbf880f9f    ; 02604: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005d60    ; 02608: ds_bpermute_b32 v95, v96, v93
    dd 0xbfc60000    ; 02610: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 02614: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28babf5d    ; 02618: v_max_u32_e32 v93, v93, v95
    dd 0xbf880f9f    ; 0261c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5e005d5e    ; 02620: ds_bpermute_b32 v94, v94, v93
    dd 0xbe822001    ; 02628: s_and_saveexec_b32 s2, s1
    dd 0xbfa50007    ; 0262c: s_cbranch_execz 7
    dd 0xbfc60000    ; 02630: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 02634: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28babd5d    ; 02638: v_max_u32_e32 v93, v93, v94
    dd 0x7ebc0280    ; 0263c: v_mov_b32_e32 v94, 0
    dd 0xbf880f9f    ; 02640: s_wait_alu depctr_va_vdst(0)
    dd 0xd8200020, 0x00005d5e    ; 02644: ds_max_u32 v94, v93 offset:32
    dd 0x8c7e027e    ; 0264c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 02650: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02654: s_barrier_signal -1
    dd 0xbf88ff83    ; 02658: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf212080, 0x0000008f, 0x6340005d    ; 0265c: v_dual_mov_b32 v93, 0 :: v_dual_bitop2_b32 v99, 15, v0 bitop3:0x40
    dd 0xca2000c1, 0x6264ecff, 0x0000007c    ; 02668: v_dual_mov_b32 v98, -1 :: v_dual_add_nc_u32 v101, 0x7c, v118
    dd 0x4af0ecff, 0x00000078    ; 02674: v_add_nc_u32_e32 v120, 0x78, v118
    dd 0x4af2ecff, 0x00000070    ; 0267c: v_add_nc_u32_e32 v121, 0x70, v118
    dd 0x4af8ecff, 0x00000060    ; 02684: v_add_nc_u32_e32 v124, 0x60, v118
    dd 0x84281481    ; 0268c: s_lshl_b32 s40, 1, s20
    dd 0xcf4100c1, 0x005c00c1, 0x5f005b5e    ; 02690: v_dual_add_nc_u32 v94, -1, v92 :: v_dual_add_nc_u32 v95, -1, v91
    dd 0x4ac0b4c1    ; 0269c: v_add_nc_u32_e32 v96, -1, v90
    dd 0xd44c0006, 0x0202c282    ; 026a0: v_cmp_gt_u32_e64 s6, 2, v97
    dd 0xd44c0005, 0x0202c284    ; 026a8: v_cmp_gt_u32_e64 s5, 4, v97
    dd 0xd44c0004, 0x0202c288    ; 026b0: v_cmp_gt_u32_e64 s4, 8, v97
    dd 0xd6340577, 0x8bfd8176, 0x0000007c    ; 026b8: v_bitop3_b32 v119, v118, 64, 0x7c bitop3:0x6c
    dd 0xbf94ffff    ; 026c4: s_barrier_wait 0xffff
    dd 0xbf88af9f    ; 026c8: s_wait_alu depctr_va_vdst(10)
    dd 0xd8d80020, 0x6400005d    ; 026cc: ds_load_b32 v100, v93 offset:32
    dd 0xd44c0003, 0x0202c290    ; 026d4: v_cmp_gt_u32_e64 s3, 16, v97
    dd 0xd44a0002, 0x0202c29f    ; 026dc: v_cmp_eq_u32_e64 s2, 31, v97
    dd 0xd44a0007, 0x020200ff, 0x000000ff    ; 026e4: v_cmp_eq_u32_e64 s7, 0xff, v0
    dd 0xbe8800ff, 0x0000007c    ; 026f0: s_mov_b32 s8, 0x7c
    dd 0xbf870009    ; 026f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212081, 0x00000008, 0x7b406561    ; 026fc: v_dual_mov_b32 v97, 1 :: v_dual_bitop2_b32 v123, s8, v101 bitop3:0x40
    dd 0x36f4f0ff, 0x0000007c    ; 02708: v_and_b32_e32 v122, 0x7c, v120
    dd 0x36f2f2ff, 0x0000007c    ; 02710: v_and_b32_e32 v121, 0x7c, v121
    dd 0x36f0f8ff, 0x0000007c    ; 02718: v_and_b32_e32 v120, 0x7c, v124
    dd 0x16f8c6ff, 0x00000404    ; 02720: v_mul_u32_u24_e32 v124, 0x404, v99
    dd 0x81082815    ; 02728: s_add_co_i32 s8, s21, s40
    dd 0xbe8c0091    ; 0272c: s_mov_b32 s12, 17
    dd 0x850a8108    ; 02730: s_lshr_b32 s10, s8, 1
    dd 0xbe890080    ; 02734: s_mov_b32 s9, 0
    dd 0xbfc60000    ; 02738: s_wait_dscnt 0x0
    dd 0x7e5e0564    ; 0273c: v_readfirstlane_b32 s47, v100
    dd 0xbe8b002f    ; 02740: s_mov_b32 s11, s47
    dd 0xbfa00007    ; 02744: s_branch 7
    dd 0x84080c08    ; 02748: s_lshl_b32 s8, s8, s12
    dd 0x810cc80c    ; 0274c: s_add_co_i32 s12, s12, -8
    dd 0x818b080b    ; 02750: s_sub_co_i32 s11, s11, s8
    dd 0xbe8800c1    ; 02754: s_mov_b32 s8, -1
    dd 0xbf870009    ; 02758: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a087e    ; 0275c: s_and_b32 vcc_lo, exec_lo, s8
    dd 0xbfa30529    ; 02760: s_cbranch_vccz 1321
    dd 0x4cc6b80b    ; 02764: v_sub_nc_u32_e32 v99, s11, v92
    dd 0xd44c0008, 0x0202bc0b    ; 02768: v_cmp_gt_u32_e64 s8, s11, v94
    dd 0xbf870092    ; 02770: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32c6c60c    ; 02774: v_lshrrev_b32_e32 v99, s12, v99
    dd 0x7c98c6ff, 0x00000100    ; 02778: v_cmp_gt_u32_e32 vcc_lo, 0x100, v99
    dd 0x8b0d6a08    ; 02780: s_and_b32 s13, s8, vcc_lo
    dd 0xbf870009    ; 02784: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200d    ; 02788: s_and_saveexec_b32 s8, s13
    dd 0xd6460063, 0x05f10563    ; 0278c: v_lshl_add_u32 v99, v99, 2, v124
    dd 0xbf880f9f    ; 02794: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00006163    ; 02798: ds_add_u32 v99, v97 offset:4144
    dd 0x8c7e087e    ; 027a0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf88ff83    ; 027a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cc6b60b    ; 027a8: v_sub_nc_u32_e32 v99, s11, v91
    dd 0xd44c0008, 0x0202be0b    ; 027ac: v_cmp_gt_u32_e64 s8, s11, v95
    dd 0xbf870092    ; 027b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32c6c60c    ; 027b8: v_lshrrev_b32_e32 v99, s12, v99
    dd 0x7c98c6ff, 0x00000100    ; 027bc: v_cmp_gt_u32_e32 vcc_lo, 0x100, v99
    dd 0x8b0d6a08    ; 027c4: s_and_b32 s13, s8, vcc_lo
    dd 0xbf870009    ; 027c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200d    ; 027cc: s_and_saveexec_b32 s8, s13
    dd 0xd6460063, 0x05f10563    ; 027d0: v_lshl_add_u32 v99, v99, 2, v124
    dd 0xbf880f9f    ; 027d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00006163    ; 027dc: ds_add_u32 v99, v97 offset:4144
    dd 0x8c7e087e    ; 027e4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf88ff83    ; 027e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cc6b40b    ; 027ec: v_sub_nc_u32_e32 v99, s11, v90
    dd 0xd44c0008, 0x0202c00b    ; 027f0: v_cmp_gt_u32_e64 s8, s11, v96
    dd 0xbf870092    ; 027f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32c6c60c    ; 027fc: v_lshrrev_b32_e32 v99, s12, v99
    dd 0x7c98c6ff, 0x00000100    ; 02800: v_cmp_gt_u32_e32 vcc_lo, 0x100, v99
    dd 0x8b0d6a08    ; 02808: s_and_b32 s13, s8, vcc_lo
    dd 0xbf870009    ; 0280c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200d    ; 02810: s_and_saveexec_b32 s8, s13
    dd 0xd6460063, 0x05f10563    ; 02814: v_lshl_add_u32 v99, v99, 2, v124
    dd 0xbf880f9f    ; 0281c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00006163    ; 02820: ds_add_u32 v99, v97 offset:4144
    dd 0x8c7e087e    ; 02828: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 0282c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02830: s_barrier_signal -1
    dd 0x7e100500    ; 02834: v_readfirstlane_b32 s8, v0
    dd 0x850d8508    ; 02838: s_lshr_b32 s13, s8, 5
    dd 0xbf94ffff    ; 0283c: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 02840: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81030, 0x63000076    ; 02844: ds_load_b32 v99, v118 offset:4144
    dd 0xd8d81434, 0x64000076    ; 0284c: ds_load_b32 v100, v118 offset:5172
    dd 0xd8d81838, 0x65000076    ; 02854: ds_load_b32 v101, v118 offset:6200
    dd 0xd8d81c3c, 0x7d000076    ; 0285c: ds_load_b32 v125, v118 offset:7228
    dd 0xd8d82040, 0x7e000076    ; 02864: ds_load_b32 v126, v118 offset:8256
    dd 0xd8d82444, 0x7f000076    ; 0286c: ds_load_b32 v127, v118 offset:9284
    dd 0xd8d82848, 0x80000076    ; 02874: ds_load_b32 v128, v118 offset:10312
    dd 0xd8d82c4c, 0x81000076    ; 0287c: ds_load_b32 v129, v118 offset:11340
    dd 0xbfc60006    ; 02884: s_wait_dscnt 0x6
    dd 0x4ac6c764    ; 02888: v_add_nc_u32_e32 v99, v100, v99
    dd 0xbf880f9f    ; 0288c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83050, 0x64000076    ; 02890: ds_load_b32 v100, v118 offset:12368
    dd 0xd8d83454, 0x82000076    ; 02898: ds_load_b32 v130, v118 offset:13396
    dd 0xbfc60006    ; 028a0: s_wait_dscnt 0x6
    dd 0xd6550063, 0x05f6c765    ; 028a4: v_add3_u32 v99, v101, v99, v125
    dd 0xbf880f9f    ; 028ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83858, 0x65000076    ; 028b0: ds_load_b32 v101, v118 offset:14424
    dd 0xd8d83c5c, 0x7d000076    ; 028b8: ds_load_b32 v125, v118 offset:15452
    dd 0xbfc60006    ; 028c0: s_wait_dscnt 0x6
    dd 0xd6550063, 0x05fec77e    ; 028c4: v_add3_u32 v99, v126, v99, v127
    dd 0xbf880f9f    ; 028cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84060, 0x7e000076    ; 028d0: ds_load_b32 v126, v118 offset:16480
    dd 0xd8d84464, 0x7f000076    ; 028d8: ds_load_b32 v127, v118 offset:17508
    dd 0xd8d84868, 0x83000076    ; 028e0: ds_load_b32 v131, v118 offset:18536
    dd 0xd8d84c6c, 0x84000076    ; 028e8: ds_load_b32 v132, v118 offset:19564
    dd 0xd8341030, 0x00005d76    ; 028f0: ds_store_b32 v118, v93 offset:4144
    dd 0xd8341434, 0x00005d76    ; 028f8: ds_store_b32 v118, v93 offset:5172
    dd 0xd8341838, 0x00005d76    ; 02900: ds_store_b32 v118, v93 offset:6200
    dd 0xd8341c3c, 0x00005d76    ; 02908: ds_store_b32 v118, v93 offset:7228
    dd 0xd8342040, 0x00005d76    ; 02910: ds_store_b32 v118, v93 offset:8256
    dd 0xd8342444, 0x00005d76    ; 02918: ds_store_b32 v118, v93 offset:9284
    dd 0xd8342848, 0x00005d76    ; 02920: ds_store_b32 v118, v93 offset:10312
    dd 0xd8342c4c, 0x00005d76    ; 02928: ds_store_b32 v118, v93 offset:11340
    dd 0xd8343050, 0x00005d76    ; 02930: ds_store_b32 v118, v93 offset:12368
    dd 0xd8343454, 0x00005d76    ; 02938: ds_store_b32 v118, v93 offset:13396
    dd 0xd8343858, 0x00005d76    ; 02940: ds_store_b32 v118, v93 offset:14424
    dd 0xd8343c5c, 0x00005d76    ; 02948: ds_store_b32 v118, v93 offset:15452
    dd 0xd8344060, 0x00005d76    ; 02950: ds_store_b32 v118, v93 offset:16480
    dd 0xd8344464, 0x00005d76    ; 02958: ds_store_b32 v118, v93 offset:17508
    dd 0xd8344868, 0x00005d76    ; 02960: ds_store_b32 v118, v93 offset:18536
    dd 0xd8344c6c, 0x00005d76    ; 02968: ds_store_b32 v118, v93 offset:19564
    dd 0xbfc60018    ; 02970: s_wait_dscnt 0x18
    dd 0xd6550063, 0x0606c780    ; 02974: v_add3_u32 v99, v128, v99, v129
    dd 0xbfc60016    ; 0297c: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 02980: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550063, 0x060ac764    ; 02984: v_add3_u32 v99, v100, v99, v130
    dd 0xbfc60014    ; 0298c: s_wait_dscnt 0x14
    dd 0xd6550063, 0x05f6c765    ; 02990: v_add3_u32 v99, v101, v99, v125
    dd 0xbfc60012    ; 02998: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 0299c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550063, 0x05fec77e    ; 029a0: v_add3_u32 v99, v126, v99, v127
    dd 0xbfc60010    ; 029a8: s_wait_dscnt 0x10
    dd 0xd6550063, 0x0612c783    ; 029ac: v_add3_u32 v99, v131, v99, v132
    dd 0xbf880f9f    ; 029b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x6400637b    ; 029b8: ds_bpermute_b32 v100, v123, v99
    dd 0xbfc60000    ; 029c0: s_wait_dscnt 0x0
    dd 0xd5010064, 0x00050164    ; 029c4: v_cndmask_b32_e64 v100, v100, 0, s1
    dd 0xbf870001    ; 029cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4ac8c764    ; 029d0: v_add_nc_u32_e32 v100, v100, v99
    dd 0xbf880f9f    ; 029d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x6500647a    ; 029d8: ds_bpermute_b32 v101, v122, v100
    dd 0xbfc60000    ; 029e0: s_wait_dscnt 0x0
    dd 0xd5010065, 0x00190165    ; 029e4: v_cndmask_b32_e64 v101, v101, 0, s6
    dd 0xbf88ff83    ; 029ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 029f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4ac8c965    ; 029f4: v_add_nc_u32_e32 v100, v101, v100
    dd 0xbf880f9f    ; 029f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x65006479    ; 029fc: ds_bpermute_b32 v101, v121, v100
    dd 0xbfc60000    ; 02a04: s_wait_dscnt 0x0
    dd 0xd5010065, 0x00150165    ; 02a08: v_cndmask_b32_e64 v101, v101, 0, s5
    dd 0xbf88ff83    ; 02a10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02a14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4ac8c965    ; 02a18: v_add_nc_u32_e32 v100, v101, v100
    dd 0xbf880f9f    ; 02a1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x65006478    ; 02a20: ds_bpermute_b32 v101, v120, v100
    dd 0xbfc60000    ; 02a28: s_wait_dscnt 0x0
    dd 0xd5010065, 0x00110165    ; 02a2c: v_cndmask_b32_e64 v101, v101, 0, s4
    dd 0xbf88ff83    ; 02a34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02a38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4ac8c965    ; 02a3c: v_add_nc_u32_e32 v100, v101, v100
    dd 0xbf880f9f    ; 02a40: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x65006477    ; 02a44: ds_bpermute_b32 v101, v119, v100
    dd 0xbfc60000    ; 02a4c: s_wait_dscnt 0x0
    dd 0xd5010065, 0x000d0165    ; 02a50: v_cndmask_b32_e64 v101, v101, 0, s3
    dd 0xbf88ff83    ; 02a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02a5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4ac8c965    ; 02a60: v_add_nc_u32_e32 v100, v101, v100
    dd 0xbe972002    ; 02a64: s_and_saveexec_b32 s23, s2
    dd 0x8419820d    ; 02a68: s_lshl_b32 s25, s13, 2
    dd 0xbf870009    ; 02a6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7eca0219    ; 02a70: v_mov_b32_e32 v101, s25
    dd 0xbf880f9f    ; 02a74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00006465    ; 02a78: ds_store_b32 v101, v100
    dd 0x8c7e177e    ; 02a80: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfc60000    ; 02a84: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02a88: s_barrier_signal -1
    dd 0xbf07800d    ; 02a8c: s_cmp_lg_u32 s13, 0
    dd 0x986a80c1    ; 02a90: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 02a94: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 02a98: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x7e00005d    ; 02a9c: ds_load_b128 v[126:129], v93
    dd 0xdbf80010, 0x8200005d    ; 02aa4: ds_load_b96 v[130:132], v93 offset:16
    dd 0xbfc60001    ; 02aac: s_wait_dscnt 0x1
    dd 0xbf88ff8b    ; 02ab0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x02cafc80    ; 02ab4: v_cndmask_b32_e32 v101, 0, v126, vcc_lo
    dd 0x986a80c1    ; 02ab8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 02abc: s_cmp_gt_u32 s8, 0x5f
    dd 0x02fafe80    ; 02ac4: v_cndmask_b32_e32 v125, 0, v127, vcc_lo
    dd 0x986a80c1    ; 02ac8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 02acc: s_cmp_gt_u32 s8, 0x7f
    dd 0x02fd0080    ; 02ad4: v_cndmask_b32_e32 v126, 0, v128, vcc_lo
    dd 0x986a80c1    ; 02ad8: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4acacb7d    ; 02adc: v_add_nc_u32_e32 v101, v125, v101
    dd 0x02fb0280    ; 02ae0: v_cndmask_b32_e32 v125, 0, v129, vcc_lo
    dd 0xbf08ff08, 0x0000009f    ; 02ae4: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 02aec: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf8704d2    ; 02af0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x4acafd65    ; 02af4: v_add_nc_u32_e32 v101, v101, v126
    dd 0xbfc60000    ; 02af8: s_wait_dscnt 0x0
    dd 0x02fd0480    ; 02afc: v_cndmask_b32_e32 v126, 0, v130, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 02b00: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 02b08: s_cselect_b32 vcc_lo, -1, 0
    dd 0xcf409165, 0x007d0080, 0x7d6a8365    ; 02b0c: v_dual_add_nc_u32 v101, v101, v125 :: v_dual_cndmask_b32 v125, 0, v131, vcc_lo
    dd 0xbf08ff08, 0x000000df    ; 02b18: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 02b20: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870091    ; 02b24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca610880, 0x7e64fd65    ; 02b28: v_dual_cndmask_b32 v126, 0, v132 :: v_dual_add_nc_u32 v101, v101, v126
    dd 0x4acafb65    ; 02b30: v_add_nc_u32_e32 v101, v101, v125
    dd 0xbf870091    ; 02b34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550064, 0x0592fd65    ; 02b38: v_add3_u32 v100, v101, v126, v100
    dd 0x4cc8c764    ; 02b40: v_sub_nc_u32_e32 v100, v100, v99
    dd 0xbf870091    ; 02b44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4ac8c809    ; 02b48: v_add_nc_u32_e32 v100, s9, v100
    dd 0x4ac6c764    ; 02b4c: v_add_nc_u32_e32 v99, v100, v99
    dd 0x7c98c815    ; 02b50: v_cmp_gt_u32_e32 vcc_lo, s21, v100
    dd 0xbf870002    ; 02b54: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44b0008, 0x0202c615    ; 02b58: v_cmp_le_u32_e64 s8, s21, v99
    dd 0xd44c0009, 0x0202c615    ; 02b60: v_cmp_gt_u32_e64 s9, s21, v99
    dd 0x8b0d086a    ; 02b68: s_and_b32 s13, vcc_lo, s8
    dd 0x8c086a09    ; 02b6c: s_or_b32 s8, s9, vcc_lo
    dd 0xbe89200d    ; 02b70: s_and_saveexec_b32 s9, s13
    dd 0xbfa5000c    ; 02b74: s_cbranch_execz 12
    dd 0xbf08870c    ; 02b78: s_cmp_gt_u32 s12, 7
    dd 0x980d280a    ; 02b7c: s_cselect_b32 s13, s10, s40
    dd 0x91087e08    ; 02b80: s_and_not1_b32 s8, s8, exec_lo
    dd 0x7c98c60d    ; 02b84: v_cmp_gt_u32_e32 vcc_lo, s13, v99
    dd 0xd5207c63, 0x01aa0080    ; 02b88: v_add_co_ci_u32_e64 v99, null, 0, v0, vcc_lo
    dd 0xbf886f9f    ; 02b90: s_wait_alu depctr_va_vdst(6)
    dd 0xd834002c, 0x0000645d    ; 02b94: ds_store_b32 v93, v100 offset:44
    dd 0xbf880f9f    ; 02b9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380a09, 0x0000635d    ; 02ba0: ds_store_2addr_b32 v93, v99, v0 offset0:9 offset1:10
    dd 0x8c7e097e    ; 02ba8: s_or_b32 exec_lo, exec_lo, s9
    dd 0x8b090807    ; 02bac: s_and_b32 s9, s7, s8
    dd 0xbf870009    ; 02bb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 02bb4: s_and_saveexec_b32 s8, s9
    dd 0xd8340024, 0x0000625d    ; 02bb8: ds_store_b32 v93, v98 offset:36
    dd 0x8c7e087e    ; 02bc0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 02bc4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02bc8: s_barrier_signal -1
    dd 0xbf94ffff    ; 02bcc: s_barrier_wait 0xffff
    dd 0xbf882f87    ; 02bd0: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(1)
    dd 0xd8dc0a09, 0x6400005d    ; 02bd4: ds_load_2addr_b32 v[100:101], v93 offset0:9 offset1:10
    dd 0xbf880f87    ; 02bdc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xd8d8002c, 0x6300005d    ; 02be0: ds_load_b32 v99, v93 offset:44
    dd 0xbfc60001    ; 02be8: s_wait_dscnt 0x1
    dd 0x7e100564    ; 02bec: v_readfirstlane_b32 s8, v100
    dd 0x7e1a0565    ; 02bf0: v_readfirstlane_b32 s13, v101
    dd 0xbfc60000    ; 02bf4: s_wait_dscnt 0x0
    dd 0x7e120563    ; 02bf8: v_readfirstlane_b32 s9, v99
    dd 0xbf07c108    ; 02bfc: s_cmp_lg_u32 s8, -1
    dd 0xbfa10011    ; 02c00: s_cbranch_scc0 17
    dd 0xbf070d08    ; 02c04: s_cmp_lg_u32 s8, s13
    dd 0x980d80c1    ; 02c08: s_cselect_b32 s13, -1, 0
    dd 0xbf0a880c    ; 02c0c: s_cmp_lt_u32 s12, 8
    dd 0x981780c1    ; 02c10: s_cselect_b32 s23, -1, 0
    dd 0xbf870499    ; 02c14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0d170d    ; 02c18: s_or_b32 s13, s13, s23
    dd 0x8b6a0d7e    ; 02c1c: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xbfa3fec9    ; 02c20: s_cbranch_vccz 65225
    dd 0xbf078008    ; 02c24: s_cmp_lg_u32 s8, 0
    dd 0xbfa1000f    ; 02c28: s_cbranch_scc0 15
    dd 0x84080c08    ; 02c2c: s_lshl_b32 s8, s8, s12
    dd 0xbf8704b9    ; 02c30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x810dc108    ; 02c34: s_add_co_i32 s13, s8, -1
    dd 0xbe880080    ; 02c38: s_mov_b32 s8, 0
    dd 0x8a8e0d0b    ; 02c3c: s_max_u32 s14, s11, s13
    dd 0x818e0d0e    ; 02c40: s_sub_co_i32 s14, s14, s13
    dd 0xbfa0fec4    ; 02c44: s_branch 65220
    dd 0xbf06980c    ; 02c48: s_cmp_eq_u32 s12, 24
    dd 0xbe8c0098    ; 02c4c: s_mov_b32 s12, 24
    dd 0xbfa10003    ; 02c50: s_cbranch_scc0 3
    dd 0xbe8e0080    ; 02c54: s_mov_b32 s14, 0
    dd 0xbe880080    ; 02c58: s_mov_b32 s8, 0
    dd 0xbfa0febe    ; 02c5c: s_branch 65214
    dd 0xbe890080    ; 02c60: s_mov_b32 s9, 0
    dd 0xbfa0febb    ; 02c64: s_branch 65211
    dd 0x810e810b    ; 02c68: s_add_co_i32 s14, s11, 1
    dd 0xbe880080    ; 02c6c: s_mov_b32 s8, 0
    dd 0xbfa0feb9    ; 02c70: s_branch 65209
    dd 0x8b017e0b    ; 02c74: s_and_b32 s1, s11, exec_lo
    dd 0xbfa1fa67    ; 02c78: s_cbranch_scc0 64103
    dd 0xbfc00001    ; 02c7c: s_wait_loadcnt 0x1
    dd 0x36ba7cff, 0x7fffffff    ; 02c80: v_and_b32_e32 v93, 0x7fffffff, v62
    dd 0xd635005f, 0x00601f6e    ; 02c88: v_mad_u32 v95, v110, s15, s24
    dd 0xbf8704a2    ; 02c90: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 02c94: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 02c98: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a3e0001, 0x5e403f3e    ; 02ca0: v_dual_cndmask_b32 v62, 0, v62, vcc_lo :: v_dual_bitop2_b32 v94, s1, v63 bitop3:0x40
    dd 0xbf870211    ; 02cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 02cb0: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 02cb4: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x027e7e80    ; 02cbc: v_cndmask_b32_e32 v63, 0, v63, vcc_lo
    dd 0xbf870194    ; 02cc0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c827cc1    ; 02cc4: v_cmp_lt_i32_e32 vcc_lo, -1, v62
    dd 0x38c4bc81    ; 02cc8: v_or_b32_e32 v98, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 02ccc: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 02cd4: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c827ec1    ; 02ce0: v_cmp_lt_i32_e32 vcc_lo, -1, v63
    dd 0xbf870194    ; 02ce4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x0202c403    ; 02ce8: v_cmp_eq_u32_e64 s1, s3, v98
    dd 0x3a7c7d5d    ; 02cf0: v_xor_b32_e32 v62, v93, v62
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 02cf4: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 02d00: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf870212    ; 02d04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a7e7f60    ; 02d08: v_xor_b32_e32 v63, v96, v63
    dd 0xd501003e, 0x01a9ff3e, 0xff800000    ; 02d0c: v_cndmask_b32_e64 v62, v62, 0xff800000, vcc_lo
    dd 0x36c280ff, 0x7fffffff    ; 02d18: v_and_b32_e32 v97, 0x7fffffff, v64
    dd 0xbfc00000    ; 02d20: s_wait_loadcnt 0x0
    dd 0x36c074ff, 0x7fffffff    ; 02d24: v_and_b32_e32 v96, 0x7fffffff, v58
    dd 0xd501003f, 0x0005ff3f, 0xff800000    ; 02d2c: v_cndmask_b32_e64 v63, v63, 0xff800000, s1
    dd 0xd501003e, 0x000a7c80    ; 02d38: v_cndmask_b32_e64 v62, 0, v62, s2
    dd 0xd44d0002, 0x0202c280    ; 02d40: v_cmp_ne_u32_e64 s2, 0, v97
    dd 0xbf870112    ; 02d48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010061, 0x01a9013e    ; 02d4c: v_cndmask_b32_e64 v97, v62, 0, vcc_lo
    dd 0xd5010040, 0x000a8080    ; 02d54: v_cndmask_b32_e64 v64, 0, v64, s2
    dd 0xd44c0002, 0x0202c40c    ; 02d5c: v_cmp_gt_u32_e64 s2, s12, v98
    dd 0x36ba82ff, 0x7fffffff    ; 02d64: v_and_b32_e32 v93, 0x7fffffff, v65
    dd 0xbf870004    ; 02d6c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c6c35c    ; 02d70: v_min_u32_e32 v99, v92, v97
    dd 0xbf88ff83    ; 02d74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c35c    ; 02d78: v_max_u32_e32 v92, v92, v97
    dd 0xd501003f, 0x000a7e80    ; 02d7c: v_cndmask_b32_e64 v63, 0, v63, s2
    dd 0x7c9aba80    ; 02d84: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c2c75b    ; 02d88: v_max_u32_e32 v97, v91, v99
    dd 0x26b6c75b    ; 02d8c: v_min_u32_e32 v91, v91, v99
    dd 0xbf8701b4    ; 02d90: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010062, 0x0005013f    ; 02d94: v_cndmask_b32_e64 v98, v63, 0, s1
    dd 0x02828280    ; 02d9c: v_cndmask_b32_e32 v65, 0, v65, vcc_lo
    dd 0x7c8280c1    ; 02da0: v_cmp_lt_i32_e32 vcc_lo, -1, v64
    dd 0x26c8c55c    ; 02da4: v_min_u32_e32 v100, v92, v98
    dd 0x28b8c55c    ; 02da8: v_max_u32_e32 v92, v92, v98
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 02dac: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9ac080    ; 02db8: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0x38c0bc82    ; 02dbc: v_or_b32_e32 v96, 2, v94
    dd 0x26c6c961    ; 02dc0: v_min_u32_e32 v99, v97, v100
    dd 0x28c2c961    ; 02dc4: v_max_u32_e32 v97, v97, v100
    dd 0xcf252080, 0x6a3a015d, 0x4014403a    ; 02dc8: v_dual_cndmask_b32 v58, 0, v58, vcc_lo :: v_dual_bitop2_b32 v64, v93, v64 bitop3:0x14
    dd 0x7c8282c1    ; 02dd4: v_cmp_lt_i32_e32 vcc_lo, -1, v65
    dd 0xd44c0001, 0x0202c00c    ; 02dd8: v_cmp_gt_u32_e64 s1, s12, v96
    dd 0xd61e005a, 0x058eb75a    ; 02de0: v_max3_u32 v90, v90, v91, v99
    dd 0x38b6bc83    ; 02de8: v_or_b32_e32 v91, 3, v94
    dd 0x36c478ff, 0x7fffffff    ; 02dec: v_and_b32_e32 v98, 0x7fffffff, v60
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 02df4: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94c003    ; 02e00: v_cmp_eq_u32_e32 vcc_lo, s3, v96
    dd 0x36c076ff, 0x7fffffff    ; 02e04: v_and_b32_e32 v96, 0x7fffffff, v59
    dd 0x36c87aff, 0x7fffffff    ; 02e0c: v_and_b32_e32 v100, 0x7fffffff, v61
    dd 0xbf870134    ; 02e14: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a82835d    ; 02e18: v_xor_b32_e32 v65, v93, v65
    dd 0xd5010040, 0x01a9ff40, 0xff800000    ; 02e1c: v_cndmask_b32_e64 v64, v64, 0xff800000, vcc_lo
    dd 0xd646005d, 0x057d0a0f    ; 02e28: v_lshl_add_u32 v93, s15, 5, v95
    dd 0xd5010040, 0x00068080    ; 02e30: v_cndmask_b32_e64 v64, 0, v64, s1
    dd 0xd4410001, 0x020274c1    ; 02e38: v_cmp_lt_i32_e64 s1, -1, v58
    dd 0xbf870193    ; 02e40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd656005d, 0x05990b5d    ; 02e44: v_lshl_or_b32 v93, v93, 5, v102
    dd 0xd501005f, 0x01a90140    ; 02e4c: v_cndmask_b32_e64 v95, v64, 0, vcc_lo
    dd 0x7c94b603    ; 02e54: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf870004    ; 02e58: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd501005e, 0x0005fec1, 0x80000000    ; 02e5c: v_cndmask_b32_e64 v94, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202b60c    ; 02e68: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x38caba81    ; 02e70: v_or_b32_e32 v101, 1, v93
    dd 0x28b6bf5c    ; 02e74: v_max_u32_e32 v91, v92, v95
    dd 0xd5010041, 0x01a9ff41, 0xff800000    ; 02e78: v_cndmask_b32_e64 v65, v65, 0xff800000, vcc_lo
    dd 0x3a74755e    ; 02e84: v_xor_b32_e32 v58, v94, v58
    dd 0x26bcbf5c    ; 02e88: v_min_u32_e32 v94, v92, v95
    dd 0xbf8701a3    ; 02e8c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010041, 0x00068280    ; 02e90: v_cndmask_b32_e64 v65, 0, v65, s1
    dd 0xd44a0001, 0x0202ba03    ; 02e98: v_cmp_eq_u32_e64 s1, s3, v93
    dd 0x28b8bd61    ; 02ea0: v_max_u32_e32 v92, v97, v94
    dd 0x26bcbd61    ; 02ea4: v_min_u32_e32 v94, v97, v94
    dd 0xbf870214    ; 02ea8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90141    ; 02eac: v_cndmask_b32_e64 v95, v65, 0, vcc_lo
    dd 0xd501003a, 0x0005ff3a, 0xff800000    ; 02eb4: v_cndmask_b32_e64 v58, v58, 0xff800000, s1
    dd 0x7c98ba0c    ; 02ec0: v_cmp_gt_u32_e32 vcc_lo, s12, v93
    dd 0xbf870223    ; 02ec4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c2bf5b    ; 02ec8: v_min_u32_e32 v97, v91, v95
    dd 0x28b6bf5b    ; 02ecc: v_max_u32_e32 v91, v91, v95
    dd 0x02747480    ; 02ed0: v_cndmask_b32_e32 v58, 0, v58, vcc_lo
    dd 0x7c9ac080    ; 02ed4: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0xbf870224    ; 02ed8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c0c35c    ; 02edc: v_max_u32_e32 v96, v92, v97
    dd 0x26b8c35c    ; 02ee0: v_min_u32_e32 v92, v92, v97
    dd 0xd501005f, 0x0005013a    ; 02ee4: v_cndmask_b32_e64 v95, v58, 0, s1
    dd 0x02767680    ; 02eec: v_cndmask_b32_e32 v59, 0, v59, vcc_lo
    dd 0xbf870193    ; 02ef0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572bd5a    ; 02ef4: v_max3_u32 v90, v90, v94, v92
    dd 0x28c6bf5b    ; 02efc: v_max_u32_e32 v99, v91, v95
    dd 0xbf8701c3    ; 02f00: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8276c1    ; 02f04: v_cmp_lt_i32_e32 vcc_lo, -1, v59
    dd 0x26b6bf5b    ; 02f08: v_min_u32_e32 v91, v91, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 02f0c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 02f18: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x28c4b760    ; 02f1c: v_max_u32_e32 v98, v96, v91
    dd 0x26b6b760    ; 02f20: v_min_u32_e32 v91, v96, v91
    dd 0xbf870094    ; 02f24: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a3c015f, 0x3b143b3c    ; 02f28: v_dual_cndmask_b32 v60, 0, v60, vcc_lo :: v_dual_bitop2_b32 v59, v95, v59 bitop3:0x14
    dd 0x7c8278c1    ; 02f34: v_cmp_lt_i32_e32 vcc_lo, -1, v60
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 02f38: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 02f44: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8ba82    ; 02f48: v_or_b32_e32 v100, 2, v93
    dd 0x38baba83    ; 02f4c: v_or_b32_e32 v93, 3, v93
    dd 0xbf870124    ; 02f50: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a3d015f, 0x3c143c3d    ; 02f54: v_dual_cndmask_b32 v61, 0, v61, vcc_lo :: v_dual_bitop2_b32 v60, v95, v60 bitop3:0x14
    dd 0x7c94ca03    ; 02f60: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xd4410001, 0x02027ac1    ; 02f64: v_cmp_lt_i32_e64 s1, -1, v61
    dd 0xd501003b, 0x01a9ff3b, 0xff800000    ; 02f6c: v_cndmask_b32_e64 v59, v59, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 02f78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 02f7c: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 02f88: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xcf252080, 0x013b015f, 0x3d143d3b    ; 02f90: v_dual_cndmask_b32 v59, 0, v59, s1 :: v_dual_bitop2_b32 v61, v95, v61 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 02f9c: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xbf870112    ; 02fa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501005f, 0x01a9013b    ; 02fa8: v_cndmask_b32_e64 v95, v59, 0, vcc_lo
    dd 0xd501003c, 0x0005ff3c, 0xff800000    ; 02fb0: v_cndmask_b32_e64 v60, v60, 0xff800000, s1
    dd 0x7c98c80c    ; 02fbc: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0xbf870223    ; 02fc0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c8bf63    ; 02fc4: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 02fc8: v_min_u32_e32 v95, v99, v95
    dd 0x02787880    ; 02fcc: v_cndmask_b32_e32 v60, 0, v60, vcc_lo
    dd 0x7c94ba03    ; 02fd0: v_cmp_eq_u32_e32 vcc_lo, s3, v93
    dd 0xbf870193    ; 02fd4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26b8bf62    ; 02fd8: v_min_u32_e32 v92, v98, v95
    dd 0xd5010063, 0x0005013c    ; 02fdc: v_cndmask_b32_e64 v99, v60, 0, s1
    dd 0xd501003d, 0x01a9ff3d, 0xff800000    ; 02fe4: v_cndmask_b32_e64 v61, v61, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202ba0c    ; 02ff0: v_cmp_gt_u32_e64 s1, s12, v93
    dd 0x28babf62    ; 02ff8: v_max_u32_e32 v93, v98, v95
    dd 0xd61e005a, 0x0572b75a    ; 02ffc: v_max3_u32 v90, v90, v91, v92
    dd 0x28c2c764    ; 03004: v_max_u32_e32 v97, v100, v99
    dd 0x26c6c764    ; 03008: v_min_u32_e32 v99, v100, v99
    dd 0xd501003d, 0x00067a80    ; 0300c: v_cndmask_b32_e64 v61, 0, v61, s1
    dd 0xbf870112    ; 03014: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28bcc75d    ; 03018: v_max_u32_e32 v94, v93, v99
    dd 0xd5010064, 0x01a9013d    ; 0301c: v_cndmask_b32_e64 v100, v61, 0, vcc_lo
    dd 0x26bac75d    ; 03024: v_min_u32_e32 v93, v93, v99
    dd 0xbf870122    ; 03028: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26bec961    ; 0302c: v_min_u32_e32 v95, v97, v100
    dd 0x28b8c961    ; 03030: v_max_u32_e32 v92, v97, v100
    dd 0x26c0bf5e    ; 03034: v_min_u32_e32 v96, v94, v95
    dd 0x28b6bf5e    ; 03038: v_max_u32_e32 v91, v94, v95
    dd 0xbf870002    ; 0303c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e005a, 0x0582bb5a    ; 03040: v_max3_u32 v90, v90, v93, v96
    dd 0x38e802ff, 0x00000120    ; 03048: v_or_b32_e32 v116, 0x120, v1
    dd 0x8b017e0a    ; 03050: s_and_b32 s1, s10, exec_lo
    dd 0xbfa2f974    ; 03054: s_cbranch_scc1 63860
    dd 0x8b017e09    ; 03058: s_and_b32 s1, s9, exec_lo
    dd 0xbfa1fa66    ; 0305c: s_cbranch_scc0 64102
    dd 0xbfc00001    ; 03060: s_wait_loadcnt 0x1
    dd 0x36ba5cff, 0x7fffffff    ; 03064: v_and_b32_e32 v93, 0x7fffffff, v46
    dd 0xd635005f, 0x00601f6c    ; 0306c: v_mad_u32 v95, v108, s15, s24
    dd 0xbf8704a2    ; 03074: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 03078: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 0307c: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a2e0001, 0x5e402f2e    ; 03084: v_dual_cndmask_b32 v46, 0, v46, vcc_lo :: v_dual_bitop2_b32 v94, s1, v47 bitop3:0x40
    dd 0xbf870211    ; 03090: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 03094: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 03098: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x025e5e80    ; 030a0: v_cndmask_b32_e32 v47, 0, v47, vcc_lo
    dd 0xbf870194    ; 030a4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c825cc1    ; 030a8: v_cmp_lt_i32_e32 vcc_lo, -1, v46
    dd 0x38c4bc81    ; 030ac: v_or_b32_e32 v98, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 030b0: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 030b8: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c825ec1    ; 030c4: v_cmp_lt_i32_e32 vcc_lo, -1, v47
    dd 0xbf870194    ; 030c8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x0202c403    ; 030cc: v_cmp_eq_u32_e64 s1, s3, v98
    dd 0x3a5c5d5d    ; 030d4: v_xor_b32_e32 v46, v93, v46
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 030d8: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 030e4: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf870212    ; 030e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a5e5f60    ; 030ec: v_xor_b32_e32 v47, v96, v47
    dd 0xd501002e, 0x01a9ff2e, 0xff800000    ; 030f0: v_cndmask_b32_e64 v46, v46, 0xff800000, vcc_lo
    dd 0x36c260ff, 0x7fffffff    ; 030fc: v_and_b32_e32 v97, 0x7fffffff, v48
    dd 0xbfc00000    ; 03104: s_wait_loadcnt 0x0
    dd 0x36c054ff, 0x7fffffff    ; 03108: v_and_b32_e32 v96, 0x7fffffff, v42
    dd 0xd501002f, 0x0005ff2f, 0xff800000    ; 03110: v_cndmask_b32_e64 v47, v47, 0xff800000, s1
    dd 0xd501002e, 0x000a5c80    ; 0311c: v_cndmask_b32_e64 v46, 0, v46, s2
    dd 0xd44d0002, 0x0202c280    ; 03124: v_cmp_ne_u32_e64 s2, 0, v97
    dd 0xbf870112    ; 0312c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010061, 0x01a9012e    ; 03130: v_cndmask_b32_e64 v97, v46, 0, vcc_lo
    dd 0xd5010030, 0x000a6080    ; 03138: v_cndmask_b32_e64 v48, 0, v48, s2
    dd 0xd44c0002, 0x0202c40c    ; 03140: v_cmp_gt_u32_e64 s2, s12, v98
    dd 0x36ba62ff, 0x7fffffff    ; 03148: v_and_b32_e32 v93, 0x7fffffff, v49
    dd 0xbf870004    ; 03150: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c6c35c    ; 03154: v_min_u32_e32 v99, v92, v97
    dd 0xbf88ff83    ; 03158: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c35c    ; 0315c: v_max_u32_e32 v92, v92, v97
    dd 0xd501002f, 0x000a5e80    ; 03160: v_cndmask_b32_e64 v47, 0, v47, s2
    dd 0x7c9aba80    ; 03168: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c2c75b    ; 0316c: v_max_u32_e32 v97, v91, v99
    dd 0x26b6c75b    ; 03170: v_min_u32_e32 v91, v91, v99
    dd 0xbf8701b4    ; 03174: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010062, 0x0005012f    ; 03178: v_cndmask_b32_e64 v98, v47, 0, s1
    dd 0x02626280    ; 03180: v_cndmask_b32_e32 v49, 0, v49, vcc_lo
    dd 0x7c8260c1    ; 03184: v_cmp_lt_i32_e32 vcc_lo, -1, v48
    dd 0x26c8c55c    ; 03188: v_min_u32_e32 v100, v92, v98
    dd 0x28b8c55c    ; 0318c: v_max_u32_e32 v92, v92, v98
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 03190: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9ac080    ; 0319c: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0x38c0bc82    ; 031a0: v_or_b32_e32 v96, 2, v94
    dd 0x26c6c961    ; 031a4: v_min_u32_e32 v99, v97, v100
    dd 0x28c2c961    ; 031a8: v_max_u32_e32 v97, v97, v100
    dd 0xcf252080, 0x6a2a015d, 0x3014302a    ; 031ac: v_dual_cndmask_b32 v42, 0, v42, vcc_lo :: v_dual_bitop2_b32 v48, v93, v48 bitop3:0x14
    dd 0x7c8262c1    ; 031b8: v_cmp_lt_i32_e32 vcc_lo, -1, v49
    dd 0xd44c0001, 0x0202c00c    ; 031bc: v_cmp_gt_u32_e64 s1, s12, v96
    dd 0xd61e005a, 0x058eb75a    ; 031c4: v_max3_u32 v90, v90, v91, v99
    dd 0x38b6bc83    ; 031cc: v_or_b32_e32 v91, 3, v94
    dd 0x36c458ff, 0x7fffffff    ; 031d0: v_and_b32_e32 v98, 0x7fffffff, v44
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 031d8: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94c003    ; 031e4: v_cmp_eq_u32_e32 vcc_lo, s3, v96
    dd 0x36c056ff, 0x7fffffff    ; 031e8: v_and_b32_e32 v96, 0x7fffffff, v43
    dd 0x36c85aff, 0x7fffffff    ; 031f0: v_and_b32_e32 v100, 0x7fffffff, v45
    dd 0xbf870134    ; 031f8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a62635d    ; 031fc: v_xor_b32_e32 v49, v93, v49
    dd 0xd5010030, 0x01a9ff30, 0xff800000    ; 03200: v_cndmask_b32_e64 v48, v48, 0xff800000, vcc_lo
    dd 0xd646005d, 0x057d0a0f    ; 0320c: v_lshl_add_u32 v93, s15, 5, v95
    dd 0xd5010030, 0x00066080    ; 03214: v_cndmask_b32_e64 v48, 0, v48, s1
    dd 0xd4410001, 0x020254c1    ; 0321c: v_cmp_lt_i32_e64 s1, -1, v42
    dd 0xbf870193    ; 03224: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd656005d, 0x05990b5d    ; 03228: v_lshl_or_b32 v93, v93, 5, v102
    dd 0xd501005f, 0x01a90130    ; 03230: v_cndmask_b32_e64 v95, v48, 0, vcc_lo
    dd 0x7c94b603    ; 03238: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf870004    ; 0323c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd501005e, 0x0005fec1, 0x80000000    ; 03240: v_cndmask_b32_e64 v94, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202b60c    ; 0324c: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x38caba81    ; 03254: v_or_b32_e32 v101, 1, v93
    dd 0x28b6bf5c    ; 03258: v_max_u32_e32 v91, v92, v95
    dd 0xd5010031, 0x01a9ff31, 0xff800000    ; 0325c: v_cndmask_b32_e64 v49, v49, 0xff800000, vcc_lo
    dd 0x3a54555e    ; 03268: v_xor_b32_e32 v42, v94, v42
    dd 0x26bcbf5c    ; 0326c: v_min_u32_e32 v94, v92, v95
    dd 0xbf8701a3    ; 03270: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010031, 0x00066280    ; 03274: v_cndmask_b32_e64 v49, 0, v49, s1
    dd 0xd44a0001, 0x0202ba03    ; 0327c: v_cmp_eq_u32_e64 s1, s3, v93
    dd 0x28b8bd61    ; 03284: v_max_u32_e32 v92, v97, v94
    dd 0x26bcbd61    ; 03288: v_min_u32_e32 v94, v97, v94
    dd 0xbf870214    ; 0328c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90131    ; 03290: v_cndmask_b32_e64 v95, v49, 0, vcc_lo
    dd 0xd501002a, 0x0005ff2a, 0xff800000    ; 03298: v_cndmask_b32_e64 v42, v42, 0xff800000, s1
    dd 0x7c98ba0c    ; 032a4: v_cmp_gt_u32_e32 vcc_lo, s12, v93
    dd 0xbf870223    ; 032a8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c2bf5b    ; 032ac: v_min_u32_e32 v97, v91, v95
    dd 0x28b6bf5b    ; 032b0: v_max_u32_e32 v91, v91, v95
    dd 0x02545480    ; 032b4: v_cndmask_b32_e32 v42, 0, v42, vcc_lo
    dd 0x7c9ac080    ; 032b8: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0xbf870224    ; 032bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c0c35c    ; 032c0: v_max_u32_e32 v96, v92, v97
    dd 0x26b8c35c    ; 032c4: v_min_u32_e32 v92, v92, v97
    dd 0xd501005f, 0x0005012a    ; 032c8: v_cndmask_b32_e64 v95, v42, 0, s1
    dd 0x02565680    ; 032d0: v_cndmask_b32_e32 v43, 0, v43, vcc_lo
    dd 0xbf870193    ; 032d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572bd5a    ; 032d8: v_max3_u32 v90, v90, v94, v92
    dd 0x28c6bf5b    ; 032e0: v_max_u32_e32 v99, v91, v95
    dd 0xbf8701c3    ; 032e4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8256c1    ; 032e8: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0x26b6bf5b    ; 032ec: v_min_u32_e32 v91, v91, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 032f0: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 032fc: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x28c4b760    ; 03300: v_max_u32_e32 v98, v96, v91
    dd 0x26b6b760    ; 03304: v_min_u32_e32 v91, v96, v91
    dd 0xbf870094    ; 03308: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a2c015f, 0x2b142b2c    ; 0330c: v_dual_cndmask_b32 v44, 0, v44, vcc_lo :: v_dual_bitop2_b32 v43, v95, v43 bitop3:0x14
    dd 0x7c8258c1    ; 03318: v_cmp_lt_i32_e32 vcc_lo, -1, v44
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 0331c: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 03328: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8ba82    ; 0332c: v_or_b32_e32 v100, 2, v93
    dd 0x38baba83    ; 03330: v_or_b32_e32 v93, 3, v93
    dd 0xbf870124    ; 03334: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a2d015f, 0x2c142c2d    ; 03338: v_dual_cndmask_b32 v45, 0, v45, vcc_lo :: v_dual_bitop2_b32 v44, v95, v44 bitop3:0x14
    dd 0x7c94ca03    ; 03344: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xd4410001, 0x02025ac1    ; 03348: v_cmp_lt_i32_e64 s1, -1, v45
    dd 0xd501002b, 0x01a9ff2b, 0xff800000    ; 03350: v_cndmask_b32_e64 v43, v43, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 0335c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 03360: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 0336c: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xcf252080, 0x012b015f, 0x2d142d2b    ; 03374: v_dual_cndmask_b32 v43, 0, v43, s1 :: v_dual_bitop2_b32 v45, v95, v45 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 03380: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xbf870112    ; 03388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501005f, 0x01a9012b    ; 0338c: v_cndmask_b32_e64 v95, v43, 0, vcc_lo
    dd 0xd501002c, 0x0005ff2c, 0xff800000    ; 03394: v_cndmask_b32_e64 v44, v44, 0xff800000, s1
    dd 0x7c98c80c    ; 033a0: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0xbf870223    ; 033a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c8bf63    ; 033a8: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 033ac: v_min_u32_e32 v95, v99, v95
    dd 0x02585880    ; 033b0: v_cndmask_b32_e32 v44, 0, v44, vcc_lo
    dd 0x7c94ba03    ; 033b4: v_cmp_eq_u32_e32 vcc_lo, s3, v93
    dd 0xbf870193    ; 033b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26b8bf62    ; 033bc: v_min_u32_e32 v92, v98, v95
    dd 0xd5010063, 0x0005012c    ; 033c0: v_cndmask_b32_e64 v99, v44, 0, s1
    dd 0xd501002d, 0x01a9ff2d, 0xff800000    ; 033c8: v_cndmask_b32_e64 v45, v45, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202ba0c    ; 033d4: v_cmp_gt_u32_e64 s1, s12, v93
    dd 0x28babf62    ; 033dc: v_max_u32_e32 v93, v98, v95
    dd 0xd61e005a, 0x0572b75a    ; 033e0: v_max3_u32 v90, v90, v91, v92
    dd 0x28c2c764    ; 033e8: v_max_u32_e32 v97, v100, v99
    dd 0x26c6c764    ; 033ec: v_min_u32_e32 v99, v100, v99
    dd 0xd501002d, 0x00065a80    ; 033f0: v_cndmask_b32_e64 v45, 0, v45, s1
    dd 0xbf870112    ; 033f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28bcc75d    ; 033fc: v_max_u32_e32 v94, v93, v99
    dd 0xd5010064, 0x01a9012d    ; 03400: v_cndmask_b32_e64 v100, v45, 0, vcc_lo
    dd 0x26bac75d    ; 03408: v_min_u32_e32 v93, v93, v99
    dd 0xbf870122    ; 0340c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26bec961    ; 03410: v_min_u32_e32 v95, v97, v100
    dd 0x28b8c961    ; 03414: v_max_u32_e32 v92, v97, v100
    dd 0x26c0bf5e    ; 03418: v_min_u32_e32 v96, v94, v95
    dd 0x28b6bf5e    ; 0341c: v_max_u32_e32 v91, v94, v95
    dd 0xbf870002    ; 03420: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e005a, 0x0582bb5a    ; 03424: v_max3_u32 v90, v90, v93, v96
    dd 0x38e602ff, 0x000001a0    ; 0342c: v_or_b32_e32 v115, 0x1a0, v1
    dd 0x8b017e08    ; 03434: s_and_b32 s1, s8, exec_lo
    dd 0xbfa2f973    ; 03438: s_cbranch_scc1 63859
    dd 0x8b017e07    ; 0343c: s_and_b32 s1, s7, exec_lo
    dd 0xbfa1fa65    ; 03440: s_cbranch_scc0 64101
    dd 0xbfc00001    ; 03444: s_wait_loadcnt 0x1
    dd 0x36ba3cff, 0x7fffffff    ; 03448: v_and_b32_e32 v93, 0x7fffffff, v30
    dd 0xd635005f, 0x00601f6a    ; 03450: v_mad_u32 v95, v106, s15, s24
    dd 0xbf8704a2    ; 03458: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 0345c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 03460: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a1e0001, 0x5e401f1e    ; 03468: v_dual_cndmask_b32 v30, 0, v30, vcc_lo :: v_dual_bitop2_b32 v94, s1, v31 bitop3:0x40
    dd 0xbf870211    ; 03474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 03478: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 0347c: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x023e3e80    ; 03484: v_cndmask_b32_e32 v31, 0, v31, vcc_lo
    dd 0xbf870194    ; 03488: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c823cc1    ; 0348c: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0x38c4bc81    ; 03490: v_or_b32_e32 v98, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 03494: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 0349c: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c823ec1    ; 034a8: v_cmp_lt_i32_e32 vcc_lo, -1, v31
    dd 0xbf870194    ; 034ac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x0202c403    ; 034b0: v_cmp_eq_u32_e64 s1, s3, v98
    dd 0x3a3c3d5d    ; 034b8: v_xor_b32_e32 v30, v93, v30
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 034bc: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 034c8: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf870212    ; 034cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a3e3f60    ; 034d0: v_xor_b32_e32 v31, v96, v31
    dd 0xd501001e, 0x01a9ff1e, 0xff800000    ; 034d4: v_cndmask_b32_e64 v30, v30, 0xff800000, vcc_lo
    dd 0x36c240ff, 0x7fffffff    ; 034e0: v_and_b32_e32 v97, 0x7fffffff, v32
    dd 0xbfc00000    ; 034e8: s_wait_loadcnt 0x0
    dd 0x36c034ff, 0x7fffffff    ; 034ec: v_and_b32_e32 v96, 0x7fffffff, v26
    dd 0xd501001f, 0x0005ff1f, 0xff800000    ; 034f4: v_cndmask_b32_e64 v31, v31, 0xff800000, s1
    dd 0xd501001e, 0x000a3c80    ; 03500: v_cndmask_b32_e64 v30, 0, v30, s2
    dd 0xd44d0002, 0x0202c280    ; 03508: v_cmp_ne_u32_e64 s2, 0, v97
    dd 0xbf870112    ; 03510: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010061, 0x01a9011e    ; 03514: v_cndmask_b32_e64 v97, v30, 0, vcc_lo
    dd 0xd5010020, 0x000a4080    ; 0351c: v_cndmask_b32_e64 v32, 0, v32, s2
    dd 0xd44c0002, 0x0202c40c    ; 03524: v_cmp_gt_u32_e64 s2, s12, v98
    dd 0x36ba42ff, 0x7fffffff    ; 0352c: v_and_b32_e32 v93, 0x7fffffff, v33
    dd 0xbf870004    ; 03534: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c6c35c    ; 03538: v_min_u32_e32 v99, v92, v97
    dd 0xbf88ff83    ; 0353c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c35c    ; 03540: v_max_u32_e32 v92, v92, v97
    dd 0xd501001f, 0x000a3e80    ; 03544: v_cndmask_b32_e64 v31, 0, v31, s2
    dd 0x7c9aba80    ; 0354c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c2c75b    ; 03550: v_max_u32_e32 v97, v91, v99
    dd 0x26b6c75b    ; 03554: v_min_u32_e32 v91, v91, v99
    dd 0xbf8701b4    ; 03558: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010062, 0x0005011f    ; 0355c: v_cndmask_b32_e64 v98, v31, 0, s1
    dd 0x02424280    ; 03564: v_cndmask_b32_e32 v33, 0, v33, vcc_lo
    dd 0x7c8240c1    ; 03568: v_cmp_lt_i32_e32 vcc_lo, -1, v32
    dd 0x26c8c55c    ; 0356c: v_min_u32_e32 v100, v92, v98
    dd 0x28b8c55c    ; 03570: v_max_u32_e32 v92, v92, v98
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 03574: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9ac080    ; 03580: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0x38c0bc82    ; 03584: v_or_b32_e32 v96, 2, v94
    dd 0x26c6c961    ; 03588: v_min_u32_e32 v99, v97, v100
    dd 0x28c2c961    ; 0358c: v_max_u32_e32 v97, v97, v100
    dd 0xcf252080, 0x6a1a015d, 0x2014201a    ; 03590: v_dual_cndmask_b32 v26, 0, v26, vcc_lo :: v_dual_bitop2_b32 v32, v93, v32 bitop3:0x14
    dd 0x7c8242c1    ; 0359c: v_cmp_lt_i32_e32 vcc_lo, -1, v33
    dd 0xd44c0001, 0x0202c00c    ; 035a0: v_cmp_gt_u32_e64 s1, s12, v96
    dd 0xd61e005a, 0x058eb75a    ; 035a8: v_max3_u32 v90, v90, v91, v99
    dd 0x38b6bc83    ; 035b0: v_or_b32_e32 v91, 3, v94
    dd 0x36c438ff, 0x7fffffff    ; 035b4: v_and_b32_e32 v98, 0x7fffffff, v28
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 035bc: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94c003    ; 035c8: v_cmp_eq_u32_e32 vcc_lo, s3, v96
    dd 0x36c036ff, 0x7fffffff    ; 035cc: v_and_b32_e32 v96, 0x7fffffff, v27
    dd 0x36c83aff, 0x7fffffff    ; 035d4: v_and_b32_e32 v100, 0x7fffffff, v29
    dd 0xbf870134    ; 035dc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a42435d    ; 035e0: v_xor_b32_e32 v33, v93, v33
    dd 0xd5010020, 0x01a9ff20, 0xff800000    ; 035e4: v_cndmask_b32_e64 v32, v32, 0xff800000, vcc_lo
    dd 0xd646005d, 0x057d0a0f    ; 035f0: v_lshl_add_u32 v93, s15, 5, v95
    dd 0xd5010020, 0x00064080    ; 035f8: v_cndmask_b32_e64 v32, 0, v32, s1
    dd 0xd4410001, 0x020234c1    ; 03600: v_cmp_lt_i32_e64 s1, -1, v26
    dd 0xbf870193    ; 03608: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd656005d, 0x05990b5d    ; 0360c: v_lshl_or_b32 v93, v93, 5, v102
    dd 0xd501005f, 0x01a90120    ; 03614: v_cndmask_b32_e64 v95, v32, 0, vcc_lo
    dd 0x7c94b603    ; 0361c: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf870004    ; 03620: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd501005e, 0x0005fec1, 0x80000000    ; 03624: v_cndmask_b32_e64 v94, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202b60c    ; 03630: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x38caba81    ; 03638: v_or_b32_e32 v101, 1, v93
    dd 0x28b6bf5c    ; 0363c: v_max_u32_e32 v91, v92, v95
    dd 0xd5010021, 0x01a9ff21, 0xff800000    ; 03640: v_cndmask_b32_e64 v33, v33, 0xff800000, vcc_lo
    dd 0x3a34355e    ; 0364c: v_xor_b32_e32 v26, v94, v26
    dd 0x26bcbf5c    ; 03650: v_min_u32_e32 v94, v92, v95
    dd 0xbf8701a3    ; 03654: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010021, 0x00064280    ; 03658: v_cndmask_b32_e64 v33, 0, v33, s1
    dd 0xd44a0001, 0x0202ba03    ; 03660: v_cmp_eq_u32_e64 s1, s3, v93
    dd 0x28b8bd61    ; 03668: v_max_u32_e32 v92, v97, v94
    dd 0x26bcbd61    ; 0366c: v_min_u32_e32 v94, v97, v94
    dd 0xbf870214    ; 03670: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90121    ; 03674: v_cndmask_b32_e64 v95, v33, 0, vcc_lo
    dd 0xd501001a, 0x0005ff1a, 0xff800000    ; 0367c: v_cndmask_b32_e64 v26, v26, 0xff800000, s1
    dd 0x7c98ba0c    ; 03688: v_cmp_gt_u32_e32 vcc_lo, s12, v93
    dd 0xbf870223    ; 0368c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c2bf5b    ; 03690: v_min_u32_e32 v97, v91, v95
    dd 0x28b6bf5b    ; 03694: v_max_u32_e32 v91, v91, v95
    dd 0x02343480    ; 03698: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c9ac080    ; 0369c: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0xbf870224    ; 036a0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c0c35c    ; 036a4: v_max_u32_e32 v96, v92, v97
    dd 0x26b8c35c    ; 036a8: v_min_u32_e32 v92, v92, v97
    dd 0xd501005f, 0x0005011a    ; 036ac: v_cndmask_b32_e64 v95, v26, 0, s1
    dd 0x02363680    ; 036b4: v_cndmask_b32_e32 v27, 0, v27, vcc_lo
    dd 0xbf870193    ; 036b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572bd5a    ; 036bc: v_max3_u32 v90, v90, v94, v92
    dd 0x28c6bf5b    ; 036c4: v_max_u32_e32 v99, v91, v95
    dd 0xbf8701c3    ; 036c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8236c1    ; 036cc: v_cmp_lt_i32_e32 vcc_lo, -1, v27
    dd 0x26b6bf5b    ; 036d0: v_min_u32_e32 v91, v91, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 036d4: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 036e0: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x28c4b760    ; 036e4: v_max_u32_e32 v98, v96, v91
    dd 0x26b6b760    ; 036e8: v_min_u32_e32 v91, v96, v91
    dd 0xbf870094    ; 036ec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a1c015f, 0x1b141b1c    ; 036f0: v_dual_cndmask_b32 v28, 0, v28, vcc_lo :: v_dual_bitop2_b32 v27, v95, v27 bitop3:0x14
    dd 0x7c8238c1    ; 036fc: v_cmp_lt_i32_e32 vcc_lo, -1, v28
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 03700: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 0370c: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8ba82    ; 03710: v_or_b32_e32 v100, 2, v93
    dd 0x38baba83    ; 03714: v_or_b32_e32 v93, 3, v93
    dd 0xbf870124    ; 03718: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a1d015f, 0x1c141c1d    ; 0371c: v_dual_cndmask_b32 v29, 0, v29, vcc_lo :: v_dual_bitop2_b32 v28, v95, v28 bitop3:0x14
    dd 0x7c94ca03    ; 03728: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xd4410001, 0x02023ac1    ; 0372c: v_cmp_lt_i32_e64 s1, -1, v29
    dd 0xd501001b, 0x01a9ff1b, 0xff800000    ; 03734: v_cndmask_b32_e64 v27, v27, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 03740: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 03744: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 03750: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xcf252080, 0x011b015f, 0x1d141d1b    ; 03758: v_dual_cndmask_b32 v27, 0, v27, s1 :: v_dual_bitop2_b32 v29, v95, v29 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 03764: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xbf870112    ; 0376c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501005f, 0x01a9011b    ; 03770: v_cndmask_b32_e64 v95, v27, 0, vcc_lo
    dd 0xd501001c, 0x0005ff1c, 0xff800000    ; 03778: v_cndmask_b32_e64 v28, v28, 0xff800000, s1
    dd 0x7c98c80c    ; 03784: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0xbf870223    ; 03788: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c8bf63    ; 0378c: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 03790: v_min_u32_e32 v95, v99, v95
    dd 0x02383880    ; 03794: v_cndmask_b32_e32 v28, 0, v28, vcc_lo
    dd 0x7c94ba03    ; 03798: v_cmp_eq_u32_e32 vcc_lo, s3, v93
    dd 0xbf870193    ; 0379c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26b8bf62    ; 037a0: v_min_u32_e32 v92, v98, v95
    dd 0xd5010063, 0x0005011c    ; 037a4: v_cndmask_b32_e64 v99, v28, 0, s1
    dd 0xd501001d, 0x01a9ff1d, 0xff800000    ; 037ac: v_cndmask_b32_e64 v29, v29, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202ba0c    ; 037b8: v_cmp_gt_u32_e64 s1, s12, v93
    dd 0x28babf62    ; 037c0: v_max_u32_e32 v93, v98, v95
    dd 0xd61e005a, 0x0572b75a    ; 037c4: v_max3_u32 v90, v90, v91, v92
    dd 0x28c2c764    ; 037cc: v_max_u32_e32 v97, v100, v99
    dd 0x26c6c764    ; 037d0: v_min_u32_e32 v99, v100, v99
    dd 0xd501001d, 0x00063a80    ; 037d4: v_cndmask_b32_e64 v29, 0, v29, s1
    dd 0xbf870112    ; 037dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28bcc75d    ; 037e0: v_max_u32_e32 v94, v93, v99
    dd 0xd5010064, 0x01a9011d    ; 037e4: v_cndmask_b32_e64 v100, v29, 0, vcc_lo
    dd 0x26bac75d    ; 037ec: v_min_u32_e32 v93, v93, v99
    dd 0xbf870122    ; 037f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26bec961    ; 037f4: v_min_u32_e32 v95, v97, v100
    dd 0x28b8c961    ; 037f8: v_max_u32_e32 v92, v97, v100
    dd 0x26c0bf5e    ; 037fc: v_min_u32_e32 v96, v94, v95
    dd 0x28b6bf5e    ; 03800: v_max_u32_e32 v91, v94, v95
    dd 0xbf870002    ; 03804: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e005a, 0x0582bb5a    ; 03808: v_max3_u32 v90, v90, v93, v96
    dd 0x38e402ff, 0x00000220    ; 03810: v_or_b32_e32 v114, 0x220, v1
    dd 0x8b017e06    ; 03818: s_and_b32 s1, s6, exec_lo
    dd 0xbfa2f972    ; 0381c: s_cbranch_scc1 63858
    dd 0x8b017e05    ; 03820: s_and_b32 s1, s5, exec_lo
    dd 0xbfa1fa64    ; 03824: s_cbranch_scc0 64100
    dd 0xbfc00001    ; 03828: s_wait_loadcnt 0x1
    dd 0x36ba1cff, 0x7fffffff    ; 0382c: v_and_b32_e32 v93, 0x7fffffff, v14
    dd 0xd635005f, 0x00601f68    ; 03834: v_mad_u32 v95, v104, s15, s24
    dd 0xbf8704a2    ; 0383c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9aba80    ; 03840: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0xbe8100ff, 0x7fffffff    ; 03844: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a0e0001, 0x5e400f0e    ; 0384c: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_bitop2_b32 v94, s1, v15 bitop3:0x40
    dd 0xbf870211    ; 03858: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9abc80    ; 0385c: v_cmp_ne_u32_e32 vcc_lo, 0, v94
    dd 0xd656005e, 0x05990b5f    ; 03860: v_lshl_or_b32 v94, v95, 5, v102
    dd 0x021e1e80    ; 03868: v_cndmask_b32_e32 v15, 0, v15, vcc_lo
    dd 0xbf870194    ; 0386c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c821cc1    ; 03870: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0x38c4bc81    ; 03874: v_or_b32_e32 v98, 1, v94
    dd 0xd44c0002, 0x0202bc0c    ; 03878: v_cmp_gt_u32_e64 s2, s12, v94
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 03880: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c821ec1    ; 0388c: v_cmp_lt_i32_e32 vcc_lo, -1, v15
    dd 0xbf870194    ; 03890: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x0202c403    ; 03894: v_cmp_eq_u32_e64 s1, s3, v98
    dd 0x3a1c1d5d    ; 0389c: v_xor_b32_e32 v14, v93, v14
    dd 0xd5010060, 0x01a9fec1, 0x80000000    ; 038a0: v_cndmask_b32_e64 v96, -1, 0x80000000, vcc_lo
    dd 0x7c94bc03    ; 038ac: v_cmp_eq_u32_e32 vcc_lo, s3, v94
    dd 0xbf870212    ; 038b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a1e1f60    ; 038b4: v_xor_b32_e32 v15, v96, v15
    dd 0xd501000e, 0x01a9ff0e, 0xff800000    ; 038b8: v_cndmask_b32_e64 v14, v14, 0xff800000, vcc_lo
    dd 0x36c220ff, 0x7fffffff    ; 038c4: v_and_b32_e32 v97, 0x7fffffff, v16
    dd 0xbfc00000    ; 038cc: s_wait_loadcnt 0x0
    dd 0x36c014ff, 0x7fffffff    ; 038d0: v_and_b32_e32 v96, 0x7fffffff, v10
    dd 0xd501000f, 0x0005ff0f, 0xff800000    ; 038d8: v_cndmask_b32_e64 v15, v15, 0xff800000, s1
    dd 0xd501000e, 0x000a1c80    ; 038e4: v_cndmask_b32_e64 v14, 0, v14, s2
    dd 0xd44d0002, 0x0202c280    ; 038ec: v_cmp_ne_u32_e64 s2, 0, v97
    dd 0xbf870112    ; 038f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010061, 0x01a9010e    ; 038f8: v_cndmask_b32_e64 v97, v14, 0, vcc_lo
    dd 0xd5010010, 0x000a2080    ; 03900: v_cndmask_b32_e64 v16, 0, v16, s2
    dd 0xd44c0002, 0x0202c40c    ; 03908: v_cmp_gt_u32_e64 s2, s12, v98
    dd 0x36ba22ff, 0x7fffffff    ; 03910: v_and_b32_e32 v93, 0x7fffffff, v17
    dd 0xbf870004    ; 03918: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26c6c35c    ; 0391c: v_min_u32_e32 v99, v92, v97
    dd 0xbf88ff83    ; 03920: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28b8c35c    ; 03924: v_max_u32_e32 v92, v92, v97
    dd 0xd501000f, 0x000a1e80    ; 03928: v_cndmask_b32_e64 v15, 0, v15, s2
    dd 0x7c9aba80    ; 03930: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x28c2c75b    ; 03934: v_max_u32_e32 v97, v91, v99
    dd 0x26b6c75b    ; 03938: v_min_u32_e32 v91, v91, v99
    dd 0xbf8701b4    ; 0393c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010062, 0x0005010f    ; 03940: v_cndmask_b32_e64 v98, v15, 0, s1
    dd 0x02222280    ; 03948: v_cndmask_b32_e32 v17, 0, v17, vcc_lo
    dd 0x7c8220c1    ; 0394c: v_cmp_lt_i32_e32 vcc_lo, -1, v16
    dd 0x26c8c55c    ; 03950: v_min_u32_e32 v100, v92, v98
    dd 0x28b8c55c    ; 03954: v_max_u32_e32 v92, v92, v98
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 03958: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c9ac080    ; 03964: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0x38c0bc82    ; 03968: v_or_b32_e32 v96, 2, v94
    dd 0x26c6c961    ; 0396c: v_min_u32_e32 v99, v97, v100
    dd 0x28c2c961    ; 03970: v_max_u32_e32 v97, v97, v100
    dd 0xcf252080, 0x6a0a015d, 0x1014100a    ; 03974: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v16, v93, v16 bitop3:0x14
    dd 0x7c8222c1    ; 03980: v_cmp_lt_i32_e32 vcc_lo, -1, v17
    dd 0xd44c0001, 0x0202c00c    ; 03984: v_cmp_gt_u32_e64 s1, s12, v96
    dd 0xd61e005a, 0x058eb75a    ; 0398c: v_max3_u32 v90, v90, v91, v99
    dd 0x38b6bc83    ; 03994: v_or_b32_e32 v91, 3, v94
    dd 0x36c418ff, 0x7fffffff    ; 03998: v_and_b32_e32 v98, 0x7fffffff, v12
    dd 0xd501005d, 0x01a9fec1, 0x80000000    ; 039a0: v_cndmask_b32_e64 v93, -1, 0x80000000, vcc_lo
    dd 0x7c94c003    ; 039ac: v_cmp_eq_u32_e32 vcc_lo, s3, v96
    dd 0x36c016ff, 0x7fffffff    ; 039b0: v_and_b32_e32 v96, 0x7fffffff, v11
    dd 0x36c81aff, 0x7fffffff    ; 039b8: v_and_b32_e32 v100, 0x7fffffff, v13
    dd 0xbf870134    ; 039c0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a22235d    ; 039c4: v_xor_b32_e32 v17, v93, v17
    dd 0xd5010010, 0x01a9ff10, 0xff800000    ; 039c8: v_cndmask_b32_e64 v16, v16, 0xff800000, vcc_lo
    dd 0xd646005d, 0x057d0a0f    ; 039d4: v_lshl_add_u32 v93, s15, 5, v95
    dd 0xd5010010, 0x00062080    ; 039dc: v_cndmask_b32_e64 v16, 0, v16, s1
    dd 0xd4410001, 0x020214c1    ; 039e4: v_cmp_lt_i32_e64 s1, -1, v10
    dd 0xbf870193    ; 039ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd656005d, 0x05990b5d    ; 039f0: v_lshl_or_b32 v93, v93, 5, v102
    dd 0xd501005f, 0x01a90110    ; 039f8: v_cndmask_b32_e64 v95, v16, 0, vcc_lo
    dd 0x7c94b603    ; 03a00: v_cmp_eq_u32_e32 vcc_lo, s3, v91
    dd 0xbf870004    ; 03a04: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd501005e, 0x0005fec1, 0x80000000    ; 03a08: v_cndmask_b32_e64 v94, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202b60c    ; 03a14: v_cmp_gt_u32_e64 s1, s12, v91
    dd 0x38caba81    ; 03a1c: v_or_b32_e32 v101, 1, v93
    dd 0x28b6bf5c    ; 03a20: v_max_u32_e32 v91, v92, v95
    dd 0xd5010011, 0x01a9ff11, 0xff800000    ; 03a24: v_cndmask_b32_e64 v17, v17, 0xff800000, vcc_lo
    dd 0x3a14155e    ; 03a30: v_xor_b32_e32 v10, v94, v10
    dd 0x26bcbf5c    ; 03a34: v_min_u32_e32 v94, v92, v95
    dd 0xbf8701a3    ; 03a38: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010011, 0x00062280    ; 03a3c: v_cndmask_b32_e64 v17, 0, v17, s1
    dd 0xd44a0001, 0x0202ba03    ; 03a44: v_cmp_eq_u32_e64 s1, s3, v93
    dd 0x28b8bd61    ; 03a4c: v_max_u32_e32 v92, v97, v94
    dd 0x26bcbd61    ; 03a50: v_min_u32_e32 v94, v97, v94
    dd 0xbf870214    ; 03a54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501005f, 0x01a90111    ; 03a58: v_cndmask_b32_e64 v95, v17, 0, vcc_lo
    dd 0xd501000a, 0x0005ff0a, 0xff800000    ; 03a60: v_cndmask_b32_e64 v10, v10, 0xff800000, s1
    dd 0x7c98ba0c    ; 03a6c: v_cmp_gt_u32_e32 vcc_lo, s12, v93
    dd 0xbf870223    ; 03a70: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26c2bf5b    ; 03a74: v_min_u32_e32 v97, v91, v95
    dd 0x28b6bf5b    ; 03a78: v_max_u32_e32 v91, v91, v95
    dd 0x02141480    ; 03a7c: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c9ac080    ; 03a80: v_cmp_ne_u32_e32 vcc_lo, 0, v96
    dd 0xbf870224    ; 03a84: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c0c35c    ; 03a88: v_max_u32_e32 v96, v92, v97
    dd 0x26b8c35c    ; 03a8c: v_min_u32_e32 v92, v92, v97
    dd 0xd501005f, 0x0005010a    ; 03a90: v_cndmask_b32_e64 v95, v10, 0, s1
    dd 0x02161680    ; 03a98: v_cndmask_b32_e32 v11, 0, v11, vcc_lo
    dd 0xbf870193    ; 03a9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e005a, 0x0572bd5a    ; 03aa0: v_max3_u32 v90, v90, v94, v92
    dd 0x28c6bf5b    ; 03aa8: v_max_u32_e32 v99, v91, v95
    dd 0xbf8701c3    ; 03aac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8216c1    ; 03ab0: v_cmp_lt_i32_e32 vcc_lo, -1, v11
    dd 0x26b6bf5b    ; 03ab4: v_min_u32_e32 v91, v91, v95
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 03ab8: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac480    ; 03ac4: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x28c4b760    ; 03ac8: v_max_u32_e32 v98, v96, v91
    dd 0x26b6b760    ; 03acc: v_min_u32_e32 v91, v96, v91
    dd 0xbf870094    ; 03ad0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a0c015f, 0x0b140b0c    ; 03ad4: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v11, v95, v11 bitop3:0x14
    dd 0x7c8218c1    ; 03ae0: v_cmp_lt_i32_e32 vcc_lo, -1, v12
    dd 0xd501005f, 0x01a9fec1, 0x80000000    ; 03ae4: v_cndmask_b32_e64 v95, -1, 0x80000000, vcc_lo
    dd 0x7c9ac880    ; 03af0: v_cmp_ne_u32_e32 vcc_lo, 0, v100
    dd 0x38c8ba82    ; 03af4: v_or_b32_e32 v100, 2, v93
    dd 0x38baba83    ; 03af8: v_or_b32_e32 v93, 3, v93
    dd 0xbf870124    ; 03afc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0d015f, 0x0c140c0d    ; 03b00: v_dual_cndmask_b32 v13, 0, v13, vcc_lo :: v_dual_bitop2_b32 v12, v95, v12 bitop3:0x14
    dd 0x7c94ca03    ; 03b0c: v_cmp_eq_u32_e32 vcc_lo, s3, v101
    dd 0xd4410001, 0x02021ac1    ; 03b10: v_cmp_lt_i32_e64 s1, -1, v13
    dd 0xd501000b, 0x01a9ff0b, 0xff800000    ; 03b18: v_cndmask_b32_e64 v11, v11, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 03b24: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501005f, 0x0005fec1, 0x80000000    ; 03b28: v_cndmask_b32_e64 v95, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202ca0c    ; 03b34: v_cmp_gt_u32_e64 s1, s12, v101
    dd 0xcf252080, 0x010b015f, 0x0d140d0b    ; 03b3c: v_dual_cndmask_b32 v11, 0, v11, s1 :: v_dual_bitop2_b32 v13, v95, v13 bitop3:0x14
    dd 0xd44a0001, 0x0202c803    ; 03b48: v_cmp_eq_u32_e64 s1, s3, v100
    dd 0xbf870112    ; 03b50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501005f, 0x01a9010b    ; 03b54: v_cndmask_b32_e64 v95, v11, 0, vcc_lo
    dd 0xd501000c, 0x0005ff0c, 0xff800000    ; 03b5c: v_cndmask_b32_e64 v12, v12, 0xff800000, s1
    dd 0x7c98c80c    ; 03b68: v_cmp_gt_u32_e32 vcc_lo, s12, v100
    dd 0xbf870223    ; 03b6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28c8bf63    ; 03b70: v_max_u32_e32 v100, v99, v95
    dd 0x26bebf63    ; 03b74: v_min_u32_e32 v95, v99, v95
    dd 0x02181880    ; 03b78: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0x7c94ba03    ; 03b7c: v_cmp_eq_u32_e32 vcc_lo, s3, v93
    dd 0xbf870193    ; 03b80: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26b8bf62    ; 03b84: v_min_u32_e32 v92, v98, v95
    dd 0xd5010063, 0x0005010c    ; 03b88: v_cndmask_b32_e64 v99, v12, 0, s1
    dd 0xd501000d, 0x01a9ff0d, 0xff800000    ; 03b90: v_cndmask_b32_e64 v13, v13, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202ba0c    ; 03b9c: v_cmp_gt_u32_e64 s1, s12, v93
    dd 0x28babf62    ; 03ba4: v_max_u32_e32 v93, v98, v95
    dd 0xd61e005a, 0x0572b75a    ; 03ba8: v_max3_u32 v90, v90, v91, v92
    dd 0x28c2c764    ; 03bb0: v_max_u32_e32 v97, v100, v99
    dd 0x26c6c764    ; 03bb4: v_min_u32_e32 v99, v100, v99
    dd 0xd501000d, 0x00061a80    ; 03bb8: v_cndmask_b32_e64 v13, 0, v13, s1
    dd 0xbf870112    ; 03bc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28bcc75d    ; 03bc4: v_max_u32_e32 v94, v93, v99
    dd 0xd5010064, 0x01a9010d    ; 03bc8: v_cndmask_b32_e64 v100, v13, 0, vcc_lo
    dd 0x26bac75d    ; 03bd0: v_min_u32_e32 v93, v93, v99
    dd 0xbf870122    ; 03bd4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26bec961    ; 03bd8: v_min_u32_e32 v95, v97, v100
    dd 0x28b8c961    ; 03bdc: v_max_u32_e32 v92, v97, v100
    dd 0x26c0bf5e    ; 03be0: v_min_u32_e32 v96, v94, v95
    dd 0x28b6bf5e    ; 03be4: v_max_u32_e32 v91, v94, v95
    dd 0xbf870002    ; 03be8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e005a, 0x0582bb5a    ; 03bec: v_max3_u32 v90, v90, v93, v96
    dd 0x38e202ff, 0x000002a0    ; 03bf4: v_or_b32_e32 v113, 0x2a0, v1
    dd 0x8b017e04    ; 03bfc: s_and_b32 s1, s4, exec_lo
    dd 0xbfa2f971    ; 03c00: s_cbranch_scc1 63857
    dd 0xbfa0fa62    ; 03c04: s_branch 64098
    dd 0xbe9c0080    ; 03c08: s_mov_b32 s28, 0
    dd 0x8ab0810e    ; 03c0c: s_max_u32 s48, s14, 1
    dd 0xbe9d001c    ; 03c10: s_mov_b32 s29, s28
    dd 0xbe9e001c    ; 03c14: s_mov_b32 s30, s28
    dd 0xbe9f001c    ; 03c18: s_mov_b32 s31, s28
    dd 0x7eb43a1c    ; 03c1c: v_mov_b64_e32 v[90:91], s[28:29]
    dd 0xbf88ff83    ; 03c20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7eb83a1e    ; 03c24: v_mov_b64_e32 v[92:93], s[30:31]
    dd 0x84088216    ; 03c28: s_lshl_b32 s8, s22, 2
    dd 0x982ec180    ; 03c2c: s_cselect_b32 s46, 0, -1
    dd 0xbf870009    ; 03c30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a2e7e    ; 03c34: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa40015    ; 03c38: s_cbranch_vccnz 21
    dd 0xbfc00001    ; 03c3c: s_wait_loadcnt 0x1
    dd 0x7c96ac30    ; 03c40: v_cmp_le_u32_e32 vcc_lo, s48, v86
    dd 0x7eb80280    ; 03c44: v_mov_b32_e32 v92, 0
    dd 0xd501005a, 0x01a90280    ; 03c48: v_cndmask_b32_e64 v90, 0, 1, vcc_lo
    dd 0x7c98ae30    ; 03c50: v_cmp_gt_u32_e32 vcc_lo, s48, v87
    dd 0xd501005b, 0x01a90082    ; 03c54: v_cndmask_b32_e64 v91, 2, 0, vcc_lo
    dd 0x7c98b030    ; 03c5c: v_cmp_gt_u32_e32 vcc_lo, s48, v88
    dd 0xbf8700d2    ; 03c60: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x38b4b55b    ; 03c64: v_or_b32_e32 v90, v91, v90
    dd 0xd501005d, 0x01a90084    ; 03c68: v_cndmask_b32_e64 v93, 4, 0, vcc_lo
    dd 0x7c98b230    ; 03c70: v_cmp_gt_u32_e32 vcc_lo, s48, v89
    dd 0xd658005b, 0x02010080    ; 03c74: v_or3_b32 v91, 0, 0, 0
    dd 0xd501005e, 0x01a90088    ; 03c7c: v_cndmask_b32_e64 v94, 8, 0, vcc_lo
    dd 0xd658005a, 0x057ab55d    ; 03c84: v_or3_b32 v90, v93, v90, v94
    dd 0x7eba035c    ; 03c8c: v_mov_b32_e32 v93, v92
    dd 0xbf088408    ; 03c90: s_cmp_gt_u32 s8, 4
    dd 0x982d80c1    ; 03c94: s_cselect_b32 s45, -1, 0
    dd 0xbf0a8508    ; 03c98: s_cmp_lt_u32 s8, 5
    dd 0xbfa2095c    ; 03c9c: s_cbranch_scc1 2396
    dd 0xbfc00000    ; 03ca0: s_wait_loadcnt 0x0
    dd 0x7c98a430    ; 03ca4: v_cmp_gt_u32_e32 vcc_lo, s48, v82
    dd 0xd658005b, 0x0202b680    ; 03ca8: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a90090    ; 03cb0: v_cndmask_b32_e64 v94, 16, 0, vcc_lo
    dd 0x7c98a630    ; 03cb8: v_cmp_gt_u32_e32 vcc_lo, s48, v83
    dd 0xbf870133    ; 03cbc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 03cc0: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900a0    ; 03cc8: v_cndmask_b32_e64 v95, 32, 0, vcc_lo
    dd 0x7c98a830    ; 03cd0: v_cmp_gt_u32_e32 vcc_lo, s48, v84
    dd 0xd658005a, 0x057eb55e    ; 03cd4: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900c0    ; 03cdc: v_cndmask_b32_e64 v94, 64, 0, vcc_lo
    dd 0x7c98aa30    ; 03ce4: v_cmp_gt_u32_e32 vcc_lo, s48, v85
    dd 0xd501005f, 0x01a900ff, 0x00000080    ; 03ce8: v_cndmask_b32_e64 v95, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 03cf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 03cf8: v_or3_b32 v90, v94, v90, v95
    dd 0xbf088808    ; 03d00: s_cmp_gt_u32 s8, 8
    dd 0x982c80c1    ; 03d04: s_cselect_b32 s44, -1, 0
    dd 0xbf0a8908    ; 03d08: s_cmp_lt_u32 s8, 9
    dd 0xbfa10944    ; 03d0c: s_cbranch_scc0 2372
    dd 0xbf088c08    ; 03d10: s_cmp_gt_u32 s8, 12
    dd 0x982b80c1    ; 03d14: s_cselect_b32 s43, -1, 0
    dd 0xbf0a8d08    ; 03d18: s_cmp_lt_u32 s8, 13
    dd 0xbfa2095f    ; 03d1c: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 03d20: s_wait_loadcnt 0x0
    dd 0x7c989430    ; 03d24: v_cmp_gt_u32_e32 vcc_lo, s48, v74
    dd 0xd658005b, 0x0202b680    ; 03d28: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00001000    ; 03d30: v_cndmask_b32_e64 v94, 0x1000, 0, vcc_lo
    dd 0x7c989630    ; 03d3c: v_cmp_gt_u32_e32 vcc_lo, s48, v75
    dd 0xbf870133    ; 03d40: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 03d44: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00002000    ; 03d4c: v_cndmask_b32_e64 v95, 0x2000, 0, vcc_lo
    dd 0x7c989830    ; 03d58: v_cmp_gt_u32_e32 vcc_lo, s48, v76
    dd 0xd658005a, 0x057eb55e    ; 03d5c: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00004000    ; 03d64: v_cndmask_b32_e64 v94, 0x4000, 0, vcc_lo
    dd 0x7c989a30    ; 03d70: v_cmp_gt_u32_e32 vcc_lo, s48, v77
    dd 0xd501005f, 0x01a900ff, 0x00008000    ; 03d74: v_cndmask_b32_e64 v95, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 03d80: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 03d84: v_or3_b32 v90, v94, v90, v95
    dd 0xbf089008    ; 03d8c: s_cmp_gt_u32 s8, 16
    dd 0x982a80c1    ; 03d90: s_cselect_b32 s42, -1, 0
    dd 0xbf0a9108    ; 03d94: s_cmp_lt_u32 s8, 17
    dd 0xbfa10944    ; 03d98: s_cbranch_scc0 2372
    dd 0xbf089408    ; 03d9c: s_cmp_gt_u32 s8, 20
    dd 0x982980c1    ; 03da0: s_cselect_b32 s41, -1, 0
    dd 0xbf0a9508    ; 03da4: s_cmp_lt_u32 s8, 21
    dd 0xbfa2095f    ; 03da8: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 03dac: s_wait_loadcnt 0x0
    dd 0x7c988430    ; 03db0: v_cmp_gt_u32_e32 vcc_lo, s48, v66
    dd 0xd658005b, 0x0202b680    ; 03db4: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00100000    ; 03dbc: v_cndmask_b32_e64 v94, 0x100000, 0, vcc_lo
    dd 0x7c988630    ; 03dc8: v_cmp_gt_u32_e32 vcc_lo, s48, v67
    dd 0xbf870133    ; 03dcc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 03dd0: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00200000    ; 03dd8: v_cndmask_b32_e64 v95, 0x200000, 0, vcc_lo
    dd 0x7c988830    ; 03de4: v_cmp_gt_u32_e32 vcc_lo, s48, v68
    dd 0xd658005a, 0x057eb55e    ; 03de8: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00400000    ; 03df0: v_cndmask_b32_e64 v94, 0x400000, 0, vcc_lo
    dd 0x7c988a30    ; 03dfc: v_cmp_gt_u32_e32 vcc_lo, s48, v69
    dd 0xd501005f, 0x01a900ff, 0x00800000    ; 03e00: v_cndmask_b32_e64 v95, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 03e0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 03e10: v_or3_b32 v90, v94, v90, v95
    dd 0xbf089808    ; 03e18: s_cmp_gt_u32 s8, 24
    dd 0x982780c1    ; 03e1c: s_cselect_b32 s39, -1, 0
    dd 0xbf0a9908    ; 03e20: s_cmp_lt_u32 s8, 25
    dd 0xbfa10944    ; 03e24: s_cbranch_scc0 2372
    dd 0xbf089c08    ; 03e28: s_cmp_gt_u32 s8, 28
    dd 0x982680c1    ; 03e2c: s_cselect_b32 s38, -1, 0
    dd 0xbf0a9d08    ; 03e30: s_cmp_lt_u32 s8, 29
    dd 0xbfa2095f    ; 03e34: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 03e38: s_wait_loadcnt 0x0
    dd 0x7c987430    ; 03e3c: v_cmp_gt_u32_e32 vcc_lo, s48, v58
    dd 0xd658005b, 0x0202b680    ; 03e40: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x10000000    ; 03e48: v_cndmask_b32_e64 v94, 0x10000000, 0, vcc_lo
    dd 0x7c987630    ; 03e54: v_cmp_gt_u32_e32 vcc_lo, s48, v59
    dd 0xbf870133    ; 03e58: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 03e5c: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x20000000    ; 03e64: v_cndmask_b32_e64 v95, 0x20000000, 0, vcc_lo
    dd 0x7c987830    ; 03e70: v_cmp_gt_u32_e32 vcc_lo, s48, v60
    dd 0xd658005a, 0x057eb55e    ; 03e74: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900f4    ; 03e7c: v_cndmask_b32_e64 v94, 2.0, 0, vcc_lo
    dd 0x7c987a30    ; 03e84: v_cmp_gt_u32_e32 vcc_lo, s48, v61
    dd 0xd501005f, 0x01a900ff, 0x80000000    ; 03e88: v_cndmask_b32_e64 v95, 0x80000000, 0, vcc_lo
    dd 0xbf870001    ; 03e94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 03e98: v_or3_b32 v90, v94, v90, v95
    dd 0xbf08a008    ; 03ea0: s_cmp_gt_u32 s8, 32
    dd 0x982580c1    ; 03ea4: s_cselect_b32 s37, -1, 0
    dd 0xbf0aa108    ; 03ea8: s_cmp_lt_u32 s8, 33
    dd 0xbfa10945    ; 03eac: s_cbranch_scc0 2373
    dd 0xbf08a408    ; 03eb0: s_cmp_gt_u32 s8, 36
    dd 0x982480c1    ; 03eb4: s_cselect_b32 s36, -1, 0
    dd 0xbf0aa508    ; 03eb8: s_cmp_lt_u32 s8, 37
    dd 0xbfa2095c    ; 03ebc: s_cbranch_scc1 2396
    dd 0xbfc00000    ; 03ec0: s_wait_loadcnt 0x0
    dd 0x7c986430    ; 03ec4: v_cmp_gt_u32_e32 vcc_lo, s48, v50
    dd 0xd658005a, 0x0202b480    ; 03ec8: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a90090    ; 03ed0: v_cndmask_b32_e64 v94, 16, 0, vcc_lo
    dd 0x7c986630    ; 03ed8: v_cmp_gt_u32_e32 vcc_lo, s48, v51
    dd 0xbf870133    ; 03edc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 03ee0: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900a0    ; 03ee8: v_cndmask_b32_e64 v95, 32, 0, vcc_lo
    dd 0x7c986830    ; 03ef0: v_cmp_gt_u32_e32 vcc_lo, s48, v52
    dd 0xd658005b, 0x057eb75e    ; 03ef4: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900c0    ; 03efc: v_cndmask_b32_e64 v94, 64, 0, vcc_lo
    dd 0x7c986a30    ; 03f04: v_cmp_gt_u32_e32 vcc_lo, s48, v53
    dd 0xd501005f, 0x01a900ff, 0x00000080    ; 03f08: v_cndmask_b32_e64 v95, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 03f14: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 03f18: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08a808    ; 03f20: s_cmp_gt_u32 s8, 40
    dd 0x982380c1    ; 03f24: s_cselect_b32 s35, -1, 0
    dd 0xbf0aa908    ; 03f28: s_cmp_lt_u32 s8, 41
    dd 0xbfa10944    ; 03f2c: s_cbranch_scc0 2372
    dd 0xbf08ac08    ; 03f30: s_cmp_gt_u32 s8, 44
    dd 0x982280c1    ; 03f34: s_cselect_b32 s34, -1, 0
    dd 0xbf0aad08    ; 03f38: s_cmp_lt_u32 s8, 45
    dd 0xbfa2095f    ; 03f3c: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 03f40: s_wait_loadcnt 0x0
    dd 0x7c985430    ; 03f44: v_cmp_gt_u32_e32 vcc_lo, s48, v42
    dd 0xd658005a, 0x0202b480    ; 03f48: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00001000    ; 03f50: v_cndmask_b32_e64 v94, 0x1000, 0, vcc_lo
    dd 0x7c985630    ; 03f5c: v_cmp_gt_u32_e32 vcc_lo, s48, v43
    dd 0xbf870133    ; 03f60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 03f64: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00002000    ; 03f6c: v_cndmask_b32_e64 v95, 0x2000, 0, vcc_lo
    dd 0x7c985830    ; 03f78: v_cmp_gt_u32_e32 vcc_lo, s48, v44
    dd 0xd658005b, 0x057eb75e    ; 03f7c: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00004000    ; 03f84: v_cndmask_b32_e64 v94, 0x4000, 0, vcc_lo
    dd 0x7c985a30    ; 03f90: v_cmp_gt_u32_e32 vcc_lo, s48, v45
    dd 0xd501005f, 0x01a900ff, 0x00008000    ; 03f94: v_cndmask_b32_e64 v95, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 03fa0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 03fa4: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08b008    ; 03fac: s_cmp_gt_u32 s8, 48
    dd 0x982180c1    ; 03fb0: s_cselect_b32 s33, -1, 0
    dd 0xbf0ab108    ; 03fb4: s_cmp_lt_u32 s8, 49
    dd 0xbfa10944    ; 03fb8: s_cbranch_scc0 2372
    dd 0xbf08b408    ; 03fbc: s_cmp_gt_u32 s8, 52
    dd 0x981f80c1    ; 03fc0: s_cselect_b32 s31, -1, 0
    dd 0xbf0ab508    ; 03fc4: s_cmp_lt_u32 s8, 53
    dd 0xbfa2095f    ; 03fc8: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 03fcc: s_wait_loadcnt 0x0
    dd 0x7c984430    ; 03fd0: v_cmp_gt_u32_e32 vcc_lo, s48, v34
    dd 0xd658005a, 0x0202b480    ; 03fd4: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00100000    ; 03fdc: v_cndmask_b32_e64 v94, 0x100000, 0, vcc_lo
    dd 0x7c984630    ; 03fe8: v_cmp_gt_u32_e32 vcc_lo, s48, v35
    dd 0xbf870133    ; 03fec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 03ff0: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00200000    ; 03ff8: v_cndmask_b32_e64 v95, 0x200000, 0, vcc_lo
    dd 0x7c984830    ; 04004: v_cmp_gt_u32_e32 vcc_lo, s48, v36
    dd 0xd658005b, 0x057eb75e    ; 04008: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00400000    ; 04010: v_cndmask_b32_e64 v94, 0x400000, 0, vcc_lo
    dd 0x7c984a30    ; 0401c: v_cmp_gt_u32_e32 vcc_lo, s48, v37
    dd 0xd501005f, 0x01a900ff, 0x00800000    ; 04020: v_cndmask_b32_e64 v95, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 0402c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 04030: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08b808    ; 04038: s_cmp_gt_u32 s8, 56
    dd 0x981e80c1    ; 0403c: s_cselect_b32 s30, -1, 0
    dd 0xbf0ab908    ; 04040: s_cmp_lt_u32 s8, 57
    dd 0xbfa10944    ; 04044: s_cbranch_scc0 2372
    dd 0xbf08bc08    ; 04048: s_cmp_gt_u32 s8, 60
    dd 0x981d80c1    ; 0404c: s_cselect_b32 s29, -1, 0
    dd 0xbf0abd08    ; 04050: s_cmp_lt_u32 s8, 61
    dd 0xbfa2095f    ; 04054: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 04058: s_wait_loadcnt 0x0
    dd 0x7c983430    ; 0405c: v_cmp_gt_u32_e32 vcc_lo, s48, v26
    dd 0xd658005a, 0x0202b480    ; 04060: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x10000000    ; 04068: v_cndmask_b32_e64 v94, 0x10000000, 0, vcc_lo
    dd 0x7c983630    ; 04074: v_cmp_gt_u32_e32 vcc_lo, s48, v27
    dd 0xbf870133    ; 04078: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 0407c: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x20000000    ; 04084: v_cndmask_b32_e64 v95, 0x20000000, 0, vcc_lo
    dd 0x7c983830    ; 04090: v_cmp_gt_u32_e32 vcc_lo, s48, v28
    dd 0xd658005b, 0x057eb75e    ; 04094: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900f4    ; 0409c: v_cndmask_b32_e64 v94, 2.0, 0, vcc_lo
    dd 0x7c983a30    ; 040a4: v_cmp_gt_u32_e32 vcc_lo, s48, v29
    dd 0xd501005f, 0x01a900ff, 0x80000000    ; 040a8: v_cndmask_b32_e64 v95, 0x80000000, 0, vcc_lo
    dd 0xbf870001    ; 040b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 040b8: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08c008    ; 040c0: s_cmp_gt_u32 s8, 64
    dd 0x981c80c1    ; 040c4: s_cselect_b32 s28, -1, 0
    dd 0xbf0aff08, 0x00000041    ; 040c8: s_cmp_lt_u32 s8, 0x41
    dd 0xbfa10945    ; 040d0: s_cbranch_scc0 2373
    dd 0xbf08ff08, 0x00000044    ; 040d4: s_cmp_gt_u32 s8, 0x44
    dd 0x981b80c1    ; 040dc: s_cselect_b32 s27, -1, 0
    dd 0xbf0aff08, 0x00000045    ; 040e0: s_cmp_lt_u32 s8, 0x45
    dd 0xbfa2095c    ; 040e8: s_cbranch_scc1 2396
    dd 0xbfc00000    ; 040ec: s_wait_loadcnt 0x0
    dd 0x7c982430    ; 040f0: v_cmp_gt_u32_e32 vcc_lo, s48, v18
    dd 0xd658005d, 0x0202ba80    ; 040f4: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a90090    ; 040fc: v_cndmask_b32_e64 v94, 16, 0, vcc_lo
    dd 0x7c982630    ; 04104: v_cmp_gt_u32_e32 vcc_lo, s48, v19
    dd 0xbf870133    ; 04108: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 0410c: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900a0    ; 04114: v_cndmask_b32_e64 v95, 32, 0, vcc_lo
    dd 0x7c982830    ; 0411c: v_cmp_gt_u32_e32 vcc_lo, s48, v20
    dd 0xd658005c, 0x057eb95e    ; 04120: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900c0    ; 04128: v_cndmask_b32_e64 v94, 64, 0, vcc_lo
    dd 0x7c982a30    ; 04130: v_cmp_gt_u32_e32 vcc_lo, s48, v21
    dd 0xd501005f, 0x01a900ff, 0x00000080    ; 04134: v_cndmask_b32_e64 v95, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 04140: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 04144: v_or3_b32 v92, v94, v92, v95
    dd 0xbf08ff08, 0x00000048    ; 0414c: s_cmp_gt_u32 s8, 0x48
    dd 0x981a80c1    ; 04154: s_cselect_b32 s26, -1, 0
    dd 0xbf0aff08, 0x00000049    ; 04158: s_cmp_lt_u32 s8, 0x49
    dd 0xbfa10944    ; 04160: s_cbranch_scc0 2372
    dd 0xbf08ff08, 0x0000004c    ; 04164: s_cmp_gt_u32 s8, 0x4c
    dd 0x981980c1    ; 0416c: s_cselect_b32 s25, -1, 0
    dd 0xbf0aff08, 0x0000004d    ; 04170: s_cmp_lt_u32 s8, 0x4d
    dd 0xbfa2095f    ; 04178: s_cbranch_scc1 2399
    dd 0xbfc00000    ; 0417c: s_wait_loadcnt 0x0
    dd 0x7c981430    ; 04180: v_cmp_gt_u32_e32 vcc_lo, s48, v10
    dd 0xd658005d, 0x0202ba80    ; 04184: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00001000    ; 0418c: v_cndmask_b32_e64 v94, 0x1000, 0, vcc_lo
    dd 0x7c981630    ; 04198: v_cmp_gt_u32_e32 vcc_lo, s48, v11
    dd 0xbf870133    ; 0419c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 041a0: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00002000    ; 041a8: v_cndmask_b32_e64 v95, 0x2000, 0, vcc_lo
    dd 0x7c981830    ; 041b4: v_cmp_gt_u32_e32 vcc_lo, s48, v12
    dd 0xd658005c, 0x057eb95e    ; 041b8: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00004000    ; 041c0: v_cndmask_b32_e64 v94, 0x4000, 0, vcc_lo
    dd 0x7c981a30    ; 041cc: v_cmp_gt_u32_e32 vcc_lo, s48, v13
    dd 0xd501005f, 0x01a900ff, 0x00008000    ; 041d0: v_cndmask_b32_e64 v95, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 041dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 041e0: v_or3_b32 v92, v94, v92, v95
    dd 0xbf08ff08, 0x00000050    ; 041e8: s_cmp_gt_u32 s8, 0x50
    dd 0x981780c1    ; 041f0: s_cselect_b32 s23, -1, 0
    dd 0xbf0aff08, 0x00000051    ; 041f4: s_cmp_lt_u32 s8, 0x51
    dd 0xbfa10944    ; 041fc: s_cbranch_scc0 2372
    dd 0xbf08ff08, 0x00000054    ; 04200: s_cmp_gt_u32 s8, 0x54
    dd 0x981680c1    ; 04208: s_cselect_b32 s22, -1, 0
    dd 0xbf0aff08, 0x00000055    ; 0420c: s_cmp_lt_u32 s8, 0x55
    dd 0xbfa2001b    ; 04214: s_cbranch_scc1 27
    dd 0xbfc00000    ; 04218: s_wait_loadcnt 0x0
    dd 0x7c980430    ; 0421c: v_cmp_gt_u32_e32 vcc_lo, s48, v2
    dd 0xd658005d, 0x0202ba80    ; 04220: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00100000    ; 04228: v_cndmask_b32_e64 v94, 0x100000, 0, vcc_lo
    dd 0x7c980630    ; 04234: v_cmp_gt_u32_e32 vcc_lo, s48, v3
    dd 0xbf870133    ; 04238: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 0423c: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00200000    ; 04244: v_cndmask_b32_e64 v95, 0x200000, 0, vcc_lo
    dd 0x7c980830    ; 04250: v_cmp_gt_u32_e32 vcc_lo, s48, v4
    dd 0xd658005c, 0x057eb95e    ; 04254: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00400000    ; 0425c: v_cndmask_b32_e64 v94, 0x400000, 0, vcc_lo
    dd 0x7c980a30    ; 04268: v_cmp_gt_u32_e32 vcc_lo, s48, v5
    dd 0xd501005f, 0x01a900ff, 0x00800000    ; 0426c: v_cndmask_b32_e64 v95, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 04278: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 0427c: v_or3_b32 v92, v94, v92, v95
    dd 0xd71e005e, 0x0201015a    ; 04284: v_bcnt_u32_b32 v94, v90, 0
    dd 0xbf8701a2    ; 0428c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd71e005f, 0x0201015c    ; 04290: v_bcnt_u32_b32 v95, v92, 0
    dd 0x7e180500    ; 04298: v_readfirstlane_b32 s12, v0
    dd 0xd71e005e, 0x0202bd5b    ; 0429c: v_bcnt_u32_b32 v94, v91, v94
    dd 0xbf8700a3    ; 042a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd71e005d, 0x0202bf5d    ; 042a8: v_bcnt_u32_b32 v93, v93, v95
    dd 0x8508850c    ; 042b0: s_lshr_b32 s8, s12, 5
    dd 0x4ababd5d    ; 042b4: v_add_nc_u32_e32 v93, v93, v94
    dd 0xbf880f9f    ; 042b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5e005d7b    ; 042bc: ds_bpermute_b32 v94, v123, v93
    dd 0xbfc60000    ; 042c4: s_wait_dscnt 0x0
    dd 0xd501005e, 0x0005015e    ; 042c8: v_cndmask_b32_e64 v94, v94, 0, s1
    dd 0xbf870001    ; 042d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbb5e    ; 042d4: v_add_nc_u32_e32 v94, v94, v93
    dd 0xbf880f9f    ; 042d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e7a    ; 042dc: ds_bpermute_b32 v95, v122, v94
    dd 0xbfc60000    ; 042e4: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0019015f    ; 042e8: v_cndmask_b32_e64 v95, v95, 0, s6
    dd 0xbf88ff83    ; 042f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 042f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 042f8: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 042fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e79    ; 04300: ds_bpermute_b32 v95, v121, v94
    dd 0xbfc60000    ; 04308: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0015015f    ; 0430c: v_cndmask_b32_e64 v95, v95, 0, s5
    dd 0xbf88ff83    ; 04314: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700d1    ; 04318: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4abcbd5f    ; 0431c: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 04320: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e78    ; 04324: ds_bpermute_b32 v95, v120, v94
    dd 0xbfc60000    ; 0432c: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0011015f    ; 04330: v_cndmask_b32_e64 v95, v95, 0, s4
    dd 0x4abebd5f    ; 04338: v_add_nc_u32_e32 v95, v95, v94
    dd 0xbf880f83    ; 0433c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x5e005f77    ; 04340: ds_bpermute_b32 v94, v119, v95
    dd 0xbfc60000    ; 04348: s_wait_dscnt 0x0
    dd 0xd5010060, 0x000d015e    ; 0434c: v_cndmask_b32_e64 v96, v94, 0, s3
    dd 0xbf8704a1    ; 04354: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xca200080, 0x5e7cbf60    ; 04358: v_dual_mov_b32 v94, 0 :: v_dual_add_nc_u32 v125, v96, v95
    dd 0xbe892002    ; 04360: s_and_saveexec_b32 s9, s2
    dd 0x8d09097e    ; 04364: s_xor_b32 s9, exec_lo, s9
    dd 0x840a8208    ; 04368: s_lshl_b32 s10, s8, 2
    dd 0xbf88ff83    ; 0436c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7ebe020a    ; 04370: v_mov_b32_e32 v95, s10
    dd 0xbf880f9f    ; 04374: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00007d5f    ; 04378: ds_store_b32 v95, v125
    dd 0x8c7e097e    ; 04380: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbfc60000    ; 04384: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04388: s_barrier_signal -1
    dd 0xbf078008    ; 0438c: s_cmp_lg_u32 s8, 0
    dd 0x986a80c1    ; 04390: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf0c    ; 04394: s_cmp_gt_u32 s12, 63
    dd 0x980880c1    ; 04398: s_cselect_b32 s8, -1, 0
    dd 0xbf08ff0c, 0x0000005f    ; 0439c: s_cmp_gt_u32 s12, 0x5f
    dd 0x980980c1    ; 043a4: s_cselect_b32 s9, -1, 0
    dd 0xbf08ff0c, 0x0000007f    ; 043a8: s_cmp_gt_u32 s12, 0x7f
    dd 0x980a80c1    ; 043b0: s_cselect_b32 s10, -1, 0
    dd 0xbf08ff0c, 0x0000009f    ; 043b4: s_cmp_gt_u32 s12, 0x9f
    dd 0x980b80c1    ; 043bc: s_cselect_b32 s11, -1, 0
    dd 0xbf94ffff    ; 043c0: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 043c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x6200005e    ; 043c8: ds_load_b128 v[98:101], v94
    dd 0xbf88ff83    ; 043d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0010, 0x5e00005e    ; 043d4: ds_load_b128 v[94:97], v94 offset:16
    dd 0xbf08ff0c, 0x000000bf    ; 043dc: s_cmp_gt_u32 s12, 0xbf
    dd 0x980d80c1    ; 043e4: s_cselect_b32 s13, -1, 0
    dd 0xbf08ff0c, 0x000000df    ; 043e8: s_cmp_gt_u32 s12, 0xdf
    dd 0x980c80c1    ; 043f0: s_cselect_b32 s12, -1, 0
    dd 0xbfc60001    ; 043f4: s_wait_dscnt 0x1
    dd 0x4afcc563    ; 043f8: v_add_nc_u32_e32 v126, v99, v98
    dd 0xbf870091    ; 043fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4afcc97e    ; 04400: v_add_nc_u32_e32 v126, v126, v100
    dd 0x4afccb7e    ; 04404: v_add_nc_u32_e32 v126, v126, v101
    dd 0xbfc60000    ; 04408: s_wait_dscnt 0x0
    dd 0xbf870091    ; 0440c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4afcbd7e    ; 04410: v_add_nc_u32_e32 v126, v126, v94
    dd 0x4afcbf7e    ; 04414: v_add_nc_u32_e32 v126, v126, v95
    dd 0xbf870091    ; 04418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4afcc17e    ; 0441c: v_add_nc_u32_e32 v126, v126, v96
    dd 0x4ac2c37e    ; 04420: v_add_nc_u32_e32 v97, v126, v97
    dd 0xbf870001    ; 04424: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e620561    ; 04428: v_readfirstlane_b32 s49, v97
    dd 0xbf0b2831    ; 0442c: s_cmp_le_u32 s49, s40
    dd 0xbfa208d9    ; 04430: s_cbranch_scc1 2265
    dd 0xca100081, 0x5a5a0080    ; 04434: v_dual_mov_b32 v90, 1 :: v_dual_mov_b32 v91, 0
    dd 0x7eb802c1    ; 0443c: v_mov_b32_e32 v92, -1
    dd 0xbe890080    ; 04440: s_mov_b32 s9, 0
    dd 0xbfa00003    ; 04444: s_branch 3
    dd 0xbe8e0080    ; 04448: s_mov_b32 s14, 0
    dd 0x8b087e08    ; 0444c: s_and_b32 s8, s8, exec_lo
    dd 0xbfa208ea    ; 04450: s_cbranch_scc1 2282
    dd 0x8188302f    ; 04454: s_sub_co_i32 s8, s47, s48
    dd 0xbf870499    ; 04458: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8a0a08    ; 0445c: s_clz_i32_u32 s10, s8
    dd 0x818a0a98    ; 04460: s_sub_co_i32 s10, 24, s10
    dd 0xbf08ff08, 0x000000ff    ; 04464: s_cmp_gt_u32 s8, 0xff
    dd 0x980a800a    ; 0446c: s_cselect_b32 s10, s10, 0
    dd 0x8b6a2e7e    ; 04470: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbfa40044    ; 04474: s_cbranch_vccnz 68
    dd 0xbfc00001    ; 04478: s_wait_loadcnt 0x1
    dd 0x7c96ac30    ; 0447c: v_cmp_le_u32_e32 vcc_lo, s48, v86
    dd 0xd44e0008, 0x0202ac2f    ; 04480: v_cmp_ge_u32_e64 s8, s47, v86
    dd 0x8b0b086a    ; 04488: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0448c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04490: s_and_saveexec_b32 s8, s11
    dd 0xbfa50008    ; 04494: s_cbranch_execz 8
    dd 0x4cbaac2f    ; 04498: v_sub_nc_u32_e32 v93, s47, v86
    dd 0xbf870091    ; 0449c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 044a0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 044a4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 044ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 044b0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 044b8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96ae30    ; 044bc: v_cmp_le_u32_e32 vcc_lo, s48, v87
    dd 0xd44e0008, 0x0202ae2f    ; 044c0: v_cmp_ge_u32_e64 s8, s47, v87
    dd 0x8b0b086a    ; 044c8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 044cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 044d0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 044d4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 044d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaae2f    ; 044dc: v_sub_nc_u32_e32 v93, s47, v87
    dd 0xbf870091    ; 044e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 044e4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 044e8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 044f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 044f4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 044fc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96b030    ; 04500: v_cmp_le_u32_e32 vcc_lo, s48, v88
    dd 0xd44e0008, 0x0202b02f    ; 04504: v_cmp_ge_u32_e64 s8, s47, v88
    dd 0x8b0b086a    ; 0450c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04510: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04514: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04518: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0451c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbab02f    ; 04520: v_sub_nc_u32_e32 v93, s47, v88
    dd 0xbf870091    ; 04524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04528: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0452c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04534: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04538: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04540: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96b230    ; 04544: v_cmp_le_u32_e32 vcc_lo, s48, v89
    dd 0xd44e0008, 0x0202b22f    ; 04548: v_cmp_ge_u32_e64 s8, s47, v89
    dd 0x8b0b086a    ; 04550: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04554: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04558: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0455c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04560: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbab22f    ; 04564: v_sub_nc_u32_e32 v93, s47, v89
    dd 0xbf870091    ; 04568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0456c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04570: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04578: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0457c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04584: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04588: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e2d    ; 0458c: s_and_b32 s8, s45, exec_lo
    dd 0xbfa102e5    ; 04590: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04594: s_wait_loadcnt 0x0
    dd 0x7c96a430    ; 04598: v_cmp_le_u32_e32 vcc_lo, s48, v82
    dd 0xd44e0008, 0x0202a42f    ; 0459c: v_cmp_ge_u32_e64 s8, s47, v82
    dd 0x8b0b086a    ; 045a4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 045a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 045ac: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 045b0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 045b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaa42f    ; 045b8: v_sub_nc_u32_e32 v93, s47, v82
    dd 0xbf870091    ; 045bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 045c0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 045c4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 045cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 045d0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 045d8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96a630    ; 045dc: v_cmp_le_u32_e32 vcc_lo, s48, v83
    dd 0xd44e0008, 0x0202a62f    ; 045e0: v_cmp_ge_u32_e64 s8, s47, v83
    dd 0x8b0b086a    ; 045e8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 045ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 045f0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 045f4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 045f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaa62f    ; 045fc: v_sub_nc_u32_e32 v93, s47, v83
    dd 0xbf870091    ; 04600: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04604: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04608: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04610: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04614: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0461c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96a830    ; 04620: v_cmp_le_u32_e32 vcc_lo, s48, v84
    dd 0xd44e0008, 0x0202a82f    ; 04624: v_cmp_ge_u32_e64 s8, s47, v84
    dd 0x8b0b086a    ; 0462c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04630: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04634: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04638: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0463c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaa82f    ; 04640: v_sub_nc_u32_e32 v93, s47, v84
    dd 0xbf870091    ; 04644: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04648: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0464c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04654: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04658: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04660: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96aa30    ; 04664: v_cmp_le_u32_e32 vcc_lo, s48, v85
    dd 0xd44e0008, 0x0202aa2f    ; 04668: v_cmp_ge_u32_e64 s8, s47, v85
    dd 0x8b0b086a    ; 04670: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04674: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04678: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0467c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04680: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaaa2f    ; 04684: v_sub_nc_u32_e32 v93, s47, v85
    dd 0xbf870091    ; 04688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0468c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04690: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04698: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0469c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 046a4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 046a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e2c    ; 046ac: s_and_b32 s8, s44, exec_lo
    dd 0xbfa2029f    ; 046b0: s_cbranch_scc1 671
    dd 0x8b087e2b    ; 046b4: s_and_b32 s8, s43, exec_lo
    dd 0xbfa102e5    ; 046b8: s_cbranch_scc0 741
    dd 0xbfc00000    ; 046bc: s_wait_loadcnt 0x0
    dd 0x7c969430    ; 046c0: v_cmp_le_u32_e32 vcc_lo, s48, v74
    dd 0xd44e0008, 0x0202942f    ; 046c4: v_cmp_ge_u32_e64 s8, s47, v74
    dd 0x8b0b086a    ; 046cc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 046d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 046d4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 046d8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 046dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba942f    ; 046e0: v_sub_nc_u32_e32 v93, s47, v74
    dd 0xbf870091    ; 046e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 046e8: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 046ec: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 046f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 046f8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04700: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969630    ; 04704: v_cmp_le_u32_e32 vcc_lo, s48, v75
    dd 0xd44e0008, 0x0202962f    ; 04708: v_cmp_ge_u32_e64 s8, s47, v75
    dd 0x8b0b086a    ; 04710: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04714: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04718: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0471c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04720: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba962f    ; 04724: v_sub_nc_u32_e32 v93, s47, v75
    dd 0xbf870091    ; 04728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0472c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04730: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04738: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0473c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04744: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969830    ; 04748: v_cmp_le_u32_e32 vcc_lo, s48, v76
    dd 0xd44e0008, 0x0202982f    ; 0474c: v_cmp_ge_u32_e64 s8, s47, v76
    dd 0x8b0b086a    ; 04754: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04758: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0475c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04760: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04764: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba982f    ; 04768: v_sub_nc_u32_e32 v93, s47, v76
    dd 0xbf870091    ; 0476c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04770: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04774: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 0477c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04780: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04788: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969a30    ; 0478c: v_cmp_le_u32_e32 vcc_lo, s48, v77
    dd 0xd44e0008, 0x02029a2f    ; 04790: v_cmp_ge_u32_e64 s8, s47, v77
    dd 0x8b0b086a    ; 04798: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0479c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 047a0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 047a4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 047a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba9a2f    ; 047ac: v_sub_nc_u32_e32 v93, s47, v77
    dd 0xbf870091    ; 047b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 047b4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 047b8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 047c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 047c4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 047cc: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 047d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e2a    ; 047d4: s_and_b32 s8, s42, exec_lo
    dd 0xbfa2029f    ; 047d8: s_cbranch_scc1 671
    dd 0x8b087e29    ; 047dc: s_and_b32 s8, s41, exec_lo
    dd 0xbfa102e5    ; 047e0: s_cbranch_scc0 741
    dd 0xbfc00000    ; 047e4: s_wait_loadcnt 0x0
    dd 0x7c968430    ; 047e8: v_cmp_le_u32_e32 vcc_lo, s48, v66
    dd 0xd44e0008, 0x0202842f    ; 047ec: v_cmp_ge_u32_e64 s8, s47, v66
    dd 0x8b0b086a    ; 047f4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 047f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 047fc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04800: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04804: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba842f    ; 04808: v_sub_nc_u32_e32 v93, s47, v66
    dd 0xbf870091    ; 0480c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04810: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04814: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 0481c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04820: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04828: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968630    ; 0482c: v_cmp_le_u32_e32 vcc_lo, s48, v67
    dd 0xd44e0008, 0x0202862f    ; 04830: v_cmp_ge_u32_e64 s8, s47, v67
    dd 0x8b0b086a    ; 04838: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0483c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04840: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04844: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04848: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba862f    ; 0484c: v_sub_nc_u32_e32 v93, s47, v67
    dd 0xbf870091    ; 04850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04854: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04858: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04860: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04864: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0486c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968830    ; 04870: v_cmp_le_u32_e32 vcc_lo, s48, v68
    dd 0xd44e0008, 0x0202882f    ; 04874: v_cmp_ge_u32_e64 s8, s47, v68
    dd 0x8b0b086a    ; 0487c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04880: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04884: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04888: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0488c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba882f    ; 04890: v_sub_nc_u32_e32 v93, s47, v68
    dd 0xbf870091    ; 04894: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04898: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0489c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 048a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 048a8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 048b0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968a30    ; 048b4: v_cmp_le_u32_e32 vcc_lo, s48, v69
    dd 0xd44e0008, 0x02028a2f    ; 048b8: v_cmp_ge_u32_e64 s8, s47, v69
    dd 0x8b0b086a    ; 048c0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 048c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 048c8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 048cc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 048d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba8a2f    ; 048d4: v_sub_nc_u32_e32 v93, s47, v69
    dd 0xbf870091    ; 048d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 048dc: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 048e0: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 048e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 048ec: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 048f4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 048f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e27    ; 048fc: s_and_b32 s8, s39, exec_lo
    dd 0xbfa2029f    ; 04900: s_cbranch_scc1 671
    dd 0x8b087e26    ; 04904: s_and_b32 s8, s38, exec_lo
    dd 0xbfa102e5    ; 04908: s_cbranch_scc0 741
    dd 0xbfc00000    ; 0490c: s_wait_loadcnt 0x0
    dd 0x7c967430    ; 04910: v_cmp_le_u32_e32 vcc_lo, s48, v58
    dd 0xd44e0008, 0x0202742f    ; 04914: v_cmp_ge_u32_e64 s8, s47, v58
    dd 0x8b0b086a    ; 0491c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04920: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04924: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04928: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0492c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba742f    ; 04930: v_sub_nc_u32_e32 v93, s47, v58
    dd 0xbf870091    ; 04934: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04938: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0493c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04944: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04948: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04950: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967630    ; 04954: v_cmp_le_u32_e32 vcc_lo, s48, v59
    dd 0xd44e0008, 0x0202762f    ; 04958: v_cmp_ge_u32_e64 s8, s47, v59
    dd 0x8b0b086a    ; 04960: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04964: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04968: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0496c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04970: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba762f    ; 04974: v_sub_nc_u32_e32 v93, s47, v59
    dd 0xbf870091    ; 04978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0497c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04980: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04988: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0498c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04994: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967830    ; 04998: v_cmp_le_u32_e32 vcc_lo, s48, v60
    dd 0xd44e0008, 0x0202782f    ; 0499c: v_cmp_ge_u32_e64 s8, s47, v60
    dd 0x8b0b086a    ; 049a4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 049a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 049ac: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 049b0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 049b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba782f    ; 049b8: v_sub_nc_u32_e32 v93, s47, v60
    dd 0xbf870091    ; 049bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 049c0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 049c4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 049cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 049d0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 049d8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967a30    ; 049dc: v_cmp_le_u32_e32 vcc_lo, s48, v61
    dd 0xd44e0008, 0x02027a2f    ; 049e0: v_cmp_ge_u32_e64 s8, s47, v61
    dd 0x8b0b086a    ; 049e8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 049ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 049f0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 049f4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 049f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba7a2f    ; 049fc: v_sub_nc_u32_e32 v93, s47, v61
    dd 0xbf870091    ; 04a00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04a04: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04a08: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04a10: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04a14: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04a1c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04a20: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e25    ; 04a24: s_and_b32 s8, s37, exec_lo
    dd 0xbfa2029f    ; 04a28: s_cbranch_scc1 671
    dd 0x8b087e24    ; 04a2c: s_and_b32 s8, s36, exec_lo
    dd 0xbfa102e5    ; 04a30: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04a34: s_wait_loadcnt 0x0
    dd 0x7c966430    ; 04a38: v_cmp_le_u32_e32 vcc_lo, s48, v50
    dd 0xd44e0008, 0x0202642f    ; 04a3c: v_cmp_ge_u32_e64 s8, s47, v50
    dd 0x8b0b086a    ; 04a44: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04a48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04a4c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04a50: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04a54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba642f    ; 04a58: v_sub_nc_u32_e32 v93, s47, v50
    dd 0xbf870091    ; 04a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04a60: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04a64: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04a6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04a70: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04a78: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966630    ; 04a7c: v_cmp_le_u32_e32 vcc_lo, s48, v51
    dd 0xd44e0008, 0x0202662f    ; 04a80: v_cmp_ge_u32_e64 s8, s47, v51
    dd 0x8b0b086a    ; 04a88: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04a8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04a90: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04a94: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04a98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba662f    ; 04a9c: v_sub_nc_u32_e32 v93, s47, v51
    dd 0xbf870091    ; 04aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04aa4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04aa8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04ab0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04ab4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04abc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966830    ; 04ac0: v_cmp_le_u32_e32 vcc_lo, s48, v52
    dd 0xd44e0008, 0x0202682f    ; 04ac4: v_cmp_ge_u32_e64 s8, s47, v52
    dd 0x8b0b086a    ; 04acc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04ad0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04ad4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04ad8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04adc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba682f    ; 04ae0: v_sub_nc_u32_e32 v93, s47, v52
    dd 0xbf870091    ; 04ae4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04ae8: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04aec: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04af4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04af8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04b00: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966a30    ; 04b04: v_cmp_le_u32_e32 vcc_lo, s48, v53
    dd 0xd44e0008, 0x02026a2f    ; 04b08: v_cmp_ge_u32_e64 s8, s47, v53
    dd 0x8b0b086a    ; 04b10: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04b14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04b18: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04b1c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04b20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba6a2f    ; 04b24: v_sub_nc_u32_e32 v93, s47, v53
    dd 0xbf870091    ; 04b28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04b2c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04b30: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04b38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04b3c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04b44: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04b48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e23    ; 04b4c: s_and_b32 s8, s35, exec_lo
    dd 0xbfa2029f    ; 04b50: s_cbranch_scc1 671
    dd 0x8b087e22    ; 04b54: s_and_b32 s8, s34, exec_lo
    dd 0xbfa102e5    ; 04b58: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04b5c: s_wait_loadcnt 0x0
    dd 0x7c965430    ; 04b60: v_cmp_le_u32_e32 vcc_lo, s48, v42
    dd 0xd44e0008, 0x0202542f    ; 04b64: v_cmp_ge_u32_e64 s8, s47, v42
    dd 0x8b0b086a    ; 04b6c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04b70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04b74: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04b78: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04b7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba542f    ; 04b80: v_sub_nc_u32_e32 v93, s47, v42
    dd 0xbf870091    ; 04b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04b88: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04b8c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04b94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04b98: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04ba0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965630    ; 04ba4: v_cmp_le_u32_e32 vcc_lo, s48, v43
    dd 0xd44e0008, 0x0202562f    ; 04ba8: v_cmp_ge_u32_e64 s8, s47, v43
    dd 0x8b0b086a    ; 04bb0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04bb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04bb8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04bbc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04bc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba562f    ; 04bc4: v_sub_nc_u32_e32 v93, s47, v43
    dd 0xbf870091    ; 04bc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04bcc: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04bd0: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04bdc: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04be4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965830    ; 04be8: v_cmp_le_u32_e32 vcc_lo, s48, v44
    dd 0xd44e0008, 0x0202582f    ; 04bec: v_cmp_ge_u32_e64 s8, s47, v44
    dd 0x8b0b086a    ; 04bf4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04bf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04bfc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04c00: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04c04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba582f    ; 04c08: v_sub_nc_u32_e32 v93, s47, v44
    dd 0xbf870091    ; 04c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04c10: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04c14: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04c1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04c20: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04c28: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965a30    ; 04c2c: v_cmp_le_u32_e32 vcc_lo, s48, v45
    dd 0xd44e0008, 0x02025a2f    ; 04c30: v_cmp_ge_u32_e64 s8, s47, v45
    dd 0x8b0b086a    ; 04c38: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04c3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04c40: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04c44: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04c48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba5a2f    ; 04c4c: v_sub_nc_u32_e32 v93, s47, v45
    dd 0xbf870091    ; 04c50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04c54: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04c58: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04c60: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04c64: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04c6c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04c70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e21    ; 04c74: s_and_b32 s8, s33, exec_lo
    dd 0xbfa2029f    ; 04c78: s_cbranch_scc1 671
    dd 0x8b087e1f    ; 04c7c: s_and_b32 s8, s31, exec_lo
    dd 0xbfa102e5    ; 04c80: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04c84: s_wait_loadcnt 0x0
    dd 0x7c964430    ; 04c88: v_cmp_le_u32_e32 vcc_lo, s48, v34
    dd 0xd44e0008, 0x0202442f    ; 04c8c: v_cmp_ge_u32_e64 s8, s47, v34
    dd 0x8b0b086a    ; 04c94: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04c98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04c9c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04ca0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba442f    ; 04ca8: v_sub_nc_u32_e32 v93, s47, v34
    dd 0xbf870091    ; 04cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04cb0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04cb4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04cbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04cc0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04cc8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964630    ; 04ccc: v_cmp_le_u32_e32 vcc_lo, s48, v35
    dd 0xd44e0008, 0x0202462f    ; 04cd0: v_cmp_ge_u32_e64 s8, s47, v35
    dd 0x8b0b086a    ; 04cd8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04cdc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04ce0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04ce4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04ce8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba462f    ; 04cec: v_sub_nc_u32_e32 v93, s47, v35
    dd 0xbf870091    ; 04cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04cf4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04cf8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04d00: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04d04: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04d0c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964830    ; 04d10: v_cmp_le_u32_e32 vcc_lo, s48, v36
    dd 0xd44e0008, 0x0202482f    ; 04d14: v_cmp_ge_u32_e64 s8, s47, v36
    dd 0x8b0b086a    ; 04d1c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04d20: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04d24: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04d28: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04d2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba482f    ; 04d30: v_sub_nc_u32_e32 v93, s47, v36
    dd 0xbf870091    ; 04d34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04d38: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04d3c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04d44: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04d48: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04d50: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964a30    ; 04d54: v_cmp_le_u32_e32 vcc_lo, s48, v37
    dd 0xd44e0008, 0x02024a2f    ; 04d58: v_cmp_ge_u32_e64 s8, s47, v37
    dd 0x8b0b086a    ; 04d60: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04d64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04d68: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04d6c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba4a2f    ; 04d74: v_sub_nc_u32_e32 v93, s47, v37
    dd 0xbf870091    ; 04d78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04d7c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04d80: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04d88: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04d8c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04d94: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04d98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1e    ; 04d9c: s_and_b32 s8, s30, exec_lo
    dd 0xbfa2029f    ; 04da0: s_cbranch_scc1 671
    dd 0x8b087e1d    ; 04da4: s_and_b32 s8, s29, exec_lo
    dd 0xbfa102e5    ; 04da8: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04dac: s_wait_loadcnt 0x0
    dd 0x7c963430    ; 04db0: v_cmp_le_u32_e32 vcc_lo, s48, v26
    dd 0xd44e0008, 0x0202342f    ; 04db4: v_cmp_ge_u32_e64 s8, s47, v26
    dd 0x8b0b086a    ; 04dbc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04dc0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04dc4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04dc8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04dcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba342f    ; 04dd0: v_sub_nc_u32_e32 v93, s47, v26
    dd 0xbf870091    ; 04dd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04dd8: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04ddc: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04de4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04de8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04df0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963630    ; 04df4: v_cmp_le_u32_e32 vcc_lo, s48, v27
    dd 0xd44e0008, 0x0202362f    ; 04df8: v_cmp_ge_u32_e64 s8, s47, v27
    dd 0x8b0b086a    ; 04e00: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04e04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04e08: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04e0c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04e10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba362f    ; 04e14: v_sub_nc_u32_e32 v93, s47, v27
    dd 0xbf870091    ; 04e18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04e1c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04e20: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04e28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04e2c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04e34: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963830    ; 04e38: v_cmp_le_u32_e32 vcc_lo, s48, v28
    dd 0xd44e0008, 0x0202382f    ; 04e3c: v_cmp_ge_u32_e64 s8, s47, v28
    dd 0x8b0b086a    ; 04e44: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04e48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04e4c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04e50: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04e54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba382f    ; 04e58: v_sub_nc_u32_e32 v93, s47, v28
    dd 0xbf870091    ; 04e5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04e60: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04e64: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04e70: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04e78: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963a30    ; 04e7c: v_cmp_le_u32_e32 vcc_lo, s48, v29
    dd 0xd44e0008, 0x02023a2f    ; 04e80: v_cmp_ge_u32_e64 s8, s47, v29
    dd 0x8b0b086a    ; 04e88: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04e8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04e90: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04e94: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04e98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba3a2f    ; 04e9c: v_sub_nc_u32_e32 v93, s47, v29
    dd 0xbf870091    ; 04ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04ea4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04ea8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04eb0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04eb4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04ebc: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04ec0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1c    ; 04ec4: s_and_b32 s8, s28, exec_lo
    dd 0xbfa2029f    ; 04ec8: s_cbranch_scc1 671
    dd 0x8b087e1b    ; 04ecc: s_and_b32 s8, s27, exec_lo
    dd 0xbfa102e5    ; 04ed0: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04ed4: s_wait_loadcnt 0x0
    dd 0x7c962430    ; 04ed8: v_cmp_le_u32_e32 vcc_lo, s48, v18
    dd 0xd44e0008, 0x0202242f    ; 04edc: v_cmp_ge_u32_e64 s8, s47, v18
    dd 0x8b0b086a    ; 04ee4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04ee8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04eec: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04ef0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04ef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba242f    ; 04ef8: v_sub_nc_u32_e32 v93, s47, v18
    dd 0xbf870091    ; 04efc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04f00: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04f04: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04f0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04f10: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04f18: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962630    ; 04f1c: v_cmp_le_u32_e32 vcc_lo, s48, v19
    dd 0xd44e0008, 0x0202262f    ; 04f20: v_cmp_ge_u32_e64 s8, s47, v19
    dd 0x8b0b086a    ; 04f28: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04f2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04f30: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04f34: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04f38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba262f    ; 04f3c: v_sub_nc_u32_e32 v93, s47, v19
    dd 0xbf870091    ; 04f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04f44: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04f48: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04f50: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04f54: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04f5c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962830    ; 04f60: v_cmp_le_u32_e32 vcc_lo, s48, v20
    dd 0xd44e0008, 0x0202282f    ; 04f64: v_cmp_ge_u32_e64 s8, s47, v20
    dd 0x8b0b086a    ; 04f6c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04f70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04f74: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04f78: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04f7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba282f    ; 04f80: v_sub_nc_u32_e32 v93, s47, v20
    dd 0xbf870091    ; 04f84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04f88: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04f8c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04f94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04f98: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04fa0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962a30    ; 04fa4: v_cmp_le_u32_e32 vcc_lo, s48, v21
    dd 0xd44e0008, 0x02022a2f    ; 04fa8: v_cmp_ge_u32_e64 s8, s47, v21
    dd 0x8b0b086a    ; 04fb0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 04fb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 04fb8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 04fbc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 04fc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba2a2f    ; 04fc4: v_sub_nc_u32_e32 v93, s47, v21
    dd 0xbf870091    ; 04fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 04fcc: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 04fd0: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 04fd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 04fdc: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 04fe4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 04fe8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1a    ; 04fec: s_and_b32 s8, s26, exec_lo
    dd 0xbfa2029f    ; 04ff0: s_cbranch_scc1 671
    dd 0x8b087e19    ; 04ff4: s_and_b32 s8, s25, exec_lo
    dd 0xbfa102e5    ; 04ff8: s_cbranch_scc0 741
    dd 0xbfc00000    ; 04ffc: s_wait_loadcnt 0x0
    dd 0x7c961430    ; 05000: v_cmp_le_u32_e32 vcc_lo, s48, v10
    dd 0xd44e0008, 0x0202142f    ; 05004: v_cmp_ge_u32_e64 s8, s47, v10
    dd 0x8b0b086a    ; 0500c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05010: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05014: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05018: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0501c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba142f    ; 05020: v_sub_nc_u32_e32 v93, s47, v10
    dd 0xbf870091    ; 05024: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05028: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0502c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05034: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05038: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05040: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961630    ; 05044: v_cmp_le_u32_e32 vcc_lo, s48, v11
    dd 0xd44e0008, 0x0202162f    ; 05048: v_cmp_ge_u32_e64 s8, s47, v11
    dd 0x8b0b086a    ; 05050: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05054: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05058: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0505c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05060: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba162f    ; 05064: v_sub_nc_u32_e32 v93, s47, v11
    dd 0xbf870091    ; 05068: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0506c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05070: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05078: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0507c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05084: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961830    ; 05088: v_cmp_le_u32_e32 vcc_lo, s48, v12
    dd 0xd44e0008, 0x0202182f    ; 0508c: v_cmp_ge_u32_e64 s8, s47, v12
    dd 0x8b0b086a    ; 05094: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05098: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0509c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 050a0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 050a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba182f    ; 050a8: v_sub_nc_u32_e32 v93, s47, v12
    dd 0xbf870091    ; 050ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 050b0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 050b4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 050bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 050c0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 050c8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961a30    ; 050cc: v_cmp_le_u32_e32 vcc_lo, s48, v13
    dd 0xd44e0008, 0x02021a2f    ; 050d0: v_cmp_ge_u32_e64 s8, s47, v13
    dd 0x8b0b086a    ; 050d8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 050dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 050e0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 050e4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 050e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba1a2f    ; 050ec: v_sub_nc_u32_e32 v93, s47, v13
    dd 0xbf870091    ; 050f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 050f4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 050f8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05100: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05104: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0510c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05110: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e17    ; 05114: s_and_b32 s8, s23, exec_lo
    dd 0xbfa2029f    ; 05118: s_cbranch_scc1 671
    dd 0x8b087e16    ; 0511c: s_and_b32 s8, s22, exec_lo
    dd 0xbfa202e5    ; 05120: s_cbranch_scc1 741
    dd 0xbfa00329    ; 05124: s_branch 809
    dd 0x8b087e2c    ; 05128: s_and_b32 s8, s44, exec_lo
    dd 0xbfa1fd61    ; 0512c: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05130: s_wait_loadcnt 0x1
    dd 0x7c969c30    ; 05134: v_cmp_le_u32_e32 vcc_lo, s48, v78
    dd 0xd44e0008, 0x02029c2f    ; 05138: v_cmp_ge_u32_e64 s8, s47, v78
    dd 0x8b0b086a    ; 05140: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05148: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0514c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05150: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba9c2f    ; 05154: v_sub_nc_u32_e32 v93, s47, v78
    dd 0xbf870091    ; 05158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0515c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05160: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05168: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0516c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05174: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969e30    ; 05178: v_cmp_le_u32_e32 vcc_lo, s48, v79
    dd 0xd44e0008, 0x02029e2f    ; 0517c: v_cmp_ge_u32_e64 s8, s47, v79
    dd 0x8b0b086a    ; 05184: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05188: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0518c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05190: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05194: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba9e2f    ; 05198: v_sub_nc_u32_e32 v93, s47, v79
    dd 0xbf870091    ; 0519c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 051a0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 051a4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 051ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 051b0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 051b8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96a030    ; 051bc: v_cmp_le_u32_e32 vcc_lo, s48, v80
    dd 0xd44e0008, 0x0202a02f    ; 051c0: v_cmp_ge_u32_e64 s8, s47, v80
    dd 0x8b0b086a    ; 051c8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 051cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 051d0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 051d4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 051d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaa02f    ; 051dc: v_sub_nc_u32_e32 v93, s47, v80
    dd 0xbf870091    ; 051e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 051e4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 051e8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 051f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 051f4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 051fc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c96a230    ; 05200: v_cmp_le_u32_e32 vcc_lo, s48, v81
    dd 0xd44e0008, 0x0202a22f    ; 05204: v_cmp_ge_u32_e64 s8, s47, v81
    dd 0x8b0b086a    ; 0520c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05210: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05214: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05218: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0521c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cbaa22f    ; 05220: v_sub_nc_u32_e32 v93, s47, v81
    dd 0xbf870091    ; 05224: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05228: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0522c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05234: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05238: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05240: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05244: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e2b    ; 05248: s_and_b32 s8, s43, exec_lo
    dd 0xbfa2fd1b    ; 0524c: s_cbranch_scc1 64795
    dd 0x8b087e2a    ; 05250: s_and_b32 s8, s42, exec_lo
    dd 0xbfa1fd61    ; 05254: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05258: s_wait_loadcnt 0x1
    dd 0x7c968c30    ; 0525c: v_cmp_le_u32_e32 vcc_lo, s48, v70
    dd 0xd44e0008, 0x02028c2f    ; 05260: v_cmp_ge_u32_e64 s8, s47, v70
    dd 0x8b0b086a    ; 05268: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0526c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05270: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05274: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05278: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba8c2f    ; 0527c: v_sub_nc_u32_e32 v93, s47, v70
    dd 0xbf870091    ; 05280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05284: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05288: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05290: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05294: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0529c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968e30    ; 052a0: v_cmp_le_u32_e32 vcc_lo, s48, v71
    dd 0xd44e0008, 0x02028e2f    ; 052a4: v_cmp_ge_u32_e64 s8, s47, v71
    dd 0x8b0b086a    ; 052ac: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 052b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 052b4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 052b8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 052bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba8e2f    ; 052c0: v_sub_nc_u32_e32 v93, s47, v71
    dd 0xbf870091    ; 052c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 052c8: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 052cc: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 052d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 052d8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 052e0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969030    ; 052e4: v_cmp_le_u32_e32 vcc_lo, s48, v72
    dd 0xd44e0008, 0x0202902f    ; 052e8: v_cmp_ge_u32_e64 s8, s47, v72
    dd 0x8b0b086a    ; 052f0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 052f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 052f8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 052fc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05300: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba902f    ; 05304: v_sub_nc_u32_e32 v93, s47, v72
    dd 0xbf870091    ; 05308: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0530c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05310: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05318: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0531c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05324: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969230    ; 05328: v_cmp_le_u32_e32 vcc_lo, s48, v73
    dd 0xd44e0008, 0x0202922f    ; 0532c: v_cmp_ge_u32_e64 s8, s47, v73
    dd 0x8b0b086a    ; 05334: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05338: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0533c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05340: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05344: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba922f    ; 05348: v_sub_nc_u32_e32 v93, s47, v73
    dd 0xbf870091    ; 0534c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05350: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05354: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 0535c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05360: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05368: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 0536c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e29    ; 05370: s_and_b32 s8, s41, exec_lo
    dd 0xbfa2fd1b    ; 05374: s_cbranch_scc1 64795
    dd 0x8b087e27    ; 05378: s_and_b32 s8, s39, exec_lo
    dd 0xbfa1fd61    ; 0537c: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05380: s_wait_loadcnt 0x1
    dd 0x7c967c30    ; 05384: v_cmp_le_u32_e32 vcc_lo, s48, v62
    dd 0xd44e0008, 0x02027c2f    ; 05388: v_cmp_ge_u32_e64 s8, s47, v62
    dd 0x8b0b086a    ; 05390: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05394: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05398: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0539c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 053a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba7c2f    ; 053a4: v_sub_nc_u32_e32 v93, s47, v62
    dd 0xbf870091    ; 053a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 053ac: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 053b0: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 053b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 053bc: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 053c4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967e30    ; 053c8: v_cmp_le_u32_e32 vcc_lo, s48, v63
    dd 0xd44e0008, 0x02027e2f    ; 053cc: v_cmp_ge_u32_e64 s8, s47, v63
    dd 0x8b0b086a    ; 053d4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 053d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 053dc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 053e0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 053e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba7e2f    ; 053e8: v_sub_nc_u32_e32 v93, s47, v63
    dd 0xbf870091    ; 053ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 053f0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 053f4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 053fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05400: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05408: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968030    ; 0540c: v_cmp_le_u32_e32 vcc_lo, s48, v64
    dd 0xd44e0008, 0x0202802f    ; 05410: v_cmp_ge_u32_e64 s8, s47, v64
    dd 0x8b0b086a    ; 05418: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0541c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05420: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05424: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05428: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba802f    ; 0542c: v_sub_nc_u32_e32 v93, s47, v64
    dd 0xbf870091    ; 05430: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05434: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05438: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05440: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05444: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0544c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968230    ; 05450: v_cmp_le_u32_e32 vcc_lo, s48, v65
    dd 0xd44e0008, 0x0202822f    ; 05454: v_cmp_ge_u32_e64 s8, s47, v65
    dd 0x8b0b086a    ; 0545c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05460: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05464: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05468: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0546c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba822f    ; 05470: v_sub_nc_u32_e32 v93, s47, v65
    dd 0xbf870091    ; 05474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05478: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0547c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05484: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05488: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05490: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05494: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e26    ; 05498: s_and_b32 s8, s38, exec_lo
    dd 0xbfa2fd1b    ; 0549c: s_cbranch_scc1 64795
    dd 0x8b087e25    ; 054a0: s_and_b32 s8, s37, exec_lo
    dd 0xbfa1fd61    ; 054a4: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 054a8: s_wait_loadcnt 0x1
    dd 0x7c966c30    ; 054ac: v_cmp_le_u32_e32 vcc_lo, s48, v54
    dd 0xd44e0008, 0x02026c2f    ; 054b0: v_cmp_ge_u32_e64 s8, s47, v54
    dd 0x8b0b086a    ; 054b8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 054bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 054c0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 054c4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 054c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba6c2f    ; 054cc: v_sub_nc_u32_e32 v93, s47, v54
    dd 0xbf870091    ; 054d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 054d4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 054d8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 054e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 054e4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 054ec: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966e30    ; 054f0: v_cmp_le_u32_e32 vcc_lo, s48, v55
    dd 0xd44e0008, 0x02026e2f    ; 054f4: v_cmp_ge_u32_e64 s8, s47, v55
    dd 0x8b0b086a    ; 054fc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05500: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05504: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05508: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0550c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba6e2f    ; 05510: v_sub_nc_u32_e32 v93, s47, v55
    dd 0xbf870091    ; 05514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05518: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0551c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05524: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05528: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05530: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967030    ; 05534: v_cmp_le_u32_e32 vcc_lo, s48, v56
    dd 0xd44e0008, 0x0202702f    ; 05538: v_cmp_ge_u32_e64 s8, s47, v56
    dd 0x8b0b086a    ; 05540: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05544: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05548: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0554c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05550: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba702f    ; 05554: v_sub_nc_u32_e32 v93, s47, v56
    dd 0xbf870091    ; 05558: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0555c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05560: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05568: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0556c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05574: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967230    ; 05578: v_cmp_le_u32_e32 vcc_lo, s48, v57
    dd 0xd44e0008, 0x0202722f    ; 0557c: v_cmp_ge_u32_e64 s8, s47, v57
    dd 0x8b0b086a    ; 05584: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05588: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0558c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05590: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05594: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba722f    ; 05598: v_sub_nc_u32_e32 v93, s47, v57
    dd 0xbf870091    ; 0559c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 055a0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 055a4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 055ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 055b0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 055b8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 055bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e24    ; 055c0: s_and_b32 s8, s36, exec_lo
    dd 0xbfa2fd1b    ; 055c4: s_cbranch_scc1 64795
    dd 0x8b087e23    ; 055c8: s_and_b32 s8, s35, exec_lo
    dd 0xbfa1fd61    ; 055cc: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 055d0: s_wait_loadcnt 0x1
    dd 0x7c965c30    ; 055d4: v_cmp_le_u32_e32 vcc_lo, s48, v46
    dd 0xd44e0008, 0x02025c2f    ; 055d8: v_cmp_ge_u32_e64 s8, s47, v46
    dd 0x8b0b086a    ; 055e0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 055e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 055e8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 055ec: s_cbranch_execz 9
    dd 0xbf88ff83    ; 055f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba5c2f    ; 055f4: v_sub_nc_u32_e32 v93, s47, v46
    dd 0xbf870091    ; 055f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 055fc: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05600: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05608: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0560c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05614: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965e30    ; 05618: v_cmp_le_u32_e32 vcc_lo, s48, v47
    dd 0xd44e0008, 0x02025e2f    ; 0561c: v_cmp_ge_u32_e64 s8, s47, v47
    dd 0x8b0b086a    ; 05624: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05628: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0562c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05630: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05634: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba5e2f    ; 05638: v_sub_nc_u32_e32 v93, s47, v47
    dd 0xbf870091    ; 0563c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05640: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05644: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 0564c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05650: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05658: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966030    ; 0565c: v_cmp_le_u32_e32 vcc_lo, s48, v48
    dd 0xd44e0008, 0x0202602f    ; 05660: v_cmp_ge_u32_e64 s8, s47, v48
    dd 0x8b0b086a    ; 05668: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0566c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05670: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05674: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05678: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba602f    ; 0567c: v_sub_nc_u32_e32 v93, s47, v48
    dd 0xbf870091    ; 05680: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05684: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05688: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05690: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05694: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0569c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966230    ; 056a0: v_cmp_le_u32_e32 vcc_lo, s48, v49
    dd 0xd44e0008, 0x0202622f    ; 056a4: v_cmp_ge_u32_e64 s8, s47, v49
    dd 0x8b0b086a    ; 056ac: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 056b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 056b4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 056b8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 056bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba622f    ; 056c0: v_sub_nc_u32_e32 v93, s47, v49
    dd 0xbf870091    ; 056c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 056c8: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 056cc: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 056d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 056d8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 056e0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 056e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e22    ; 056e8: s_and_b32 s8, s34, exec_lo
    dd 0xbfa2fd1b    ; 056ec: s_cbranch_scc1 64795
    dd 0x8b087e21    ; 056f0: s_and_b32 s8, s33, exec_lo
    dd 0xbfa1fd61    ; 056f4: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 056f8: s_wait_loadcnt 0x1
    dd 0x7c964c30    ; 056fc: v_cmp_le_u32_e32 vcc_lo, s48, v38
    dd 0xd44e0008, 0x02024c2f    ; 05700: v_cmp_ge_u32_e64 s8, s47, v38
    dd 0x8b0b086a    ; 05708: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0570c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05710: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05714: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05718: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba4c2f    ; 0571c: v_sub_nc_u32_e32 v93, s47, v38
    dd 0xbf870091    ; 05720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05724: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05728: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05730: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05734: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0573c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964e30    ; 05740: v_cmp_le_u32_e32 vcc_lo, s48, v39
    dd 0xd44e0008, 0x02024e2f    ; 05744: v_cmp_ge_u32_e64 s8, s47, v39
    dd 0x8b0b086a    ; 0574c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05750: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05754: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05758: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0575c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba4e2f    ; 05760: v_sub_nc_u32_e32 v93, s47, v39
    dd 0xbf870091    ; 05764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05768: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0576c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05774: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05778: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05780: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965030    ; 05784: v_cmp_le_u32_e32 vcc_lo, s48, v40
    dd 0xd44e0008, 0x0202502f    ; 05788: v_cmp_ge_u32_e64 s8, s47, v40
    dd 0x8b0b086a    ; 05790: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05794: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05798: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0579c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 057a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba502f    ; 057a4: v_sub_nc_u32_e32 v93, s47, v40
    dd 0xbf870091    ; 057a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 057ac: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 057b0: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 057b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 057bc: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 057c4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965230    ; 057c8: v_cmp_le_u32_e32 vcc_lo, s48, v41
    dd 0xd44e0008, 0x0202522f    ; 057cc: v_cmp_ge_u32_e64 s8, s47, v41
    dd 0x8b0b086a    ; 057d4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 057d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 057dc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 057e0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 057e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba522f    ; 057e8: v_sub_nc_u32_e32 v93, s47, v41
    dd 0xbf870091    ; 057ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 057f0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 057f4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 057fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05800: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05808: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 0580c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1f    ; 05810: s_and_b32 s8, s31, exec_lo
    dd 0xbfa2fd1b    ; 05814: s_cbranch_scc1 64795
    dd 0x8b087e1e    ; 05818: s_and_b32 s8, s30, exec_lo
    dd 0xbfa1fd61    ; 0581c: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05820: s_wait_loadcnt 0x1
    dd 0x7c963c30    ; 05824: v_cmp_le_u32_e32 vcc_lo, s48, v30
    dd 0xd44e0008, 0x02023c2f    ; 05828: v_cmp_ge_u32_e64 s8, s47, v30
    dd 0x8b0b086a    ; 05830: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05834: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05838: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0583c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05840: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba3c2f    ; 05844: v_sub_nc_u32_e32 v93, s47, v30
    dd 0xbf870091    ; 05848: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 0584c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05850: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05858: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 0585c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05864: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963e30    ; 05868: v_cmp_le_u32_e32 vcc_lo, s48, v31
    dd 0xd44e0008, 0x02023e2f    ; 0586c: v_cmp_ge_u32_e64 s8, s47, v31
    dd 0x8b0b086a    ; 05874: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05878: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0587c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05880: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05884: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba3e2f    ; 05888: v_sub_nc_u32_e32 v93, s47, v31
    dd 0xbf870091    ; 0588c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05890: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05894: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 0589c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 058a0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 058a8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964030    ; 058ac: v_cmp_le_u32_e32 vcc_lo, s48, v32
    dd 0xd44e0008, 0x0202402f    ; 058b0: v_cmp_ge_u32_e64 s8, s47, v32
    dd 0x8b0b086a    ; 058b8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 058bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 058c0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 058c4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 058c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba402f    ; 058cc: v_sub_nc_u32_e32 v93, s47, v32
    dd 0xbf870091    ; 058d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 058d4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 058d8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 058e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 058e4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 058ec: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964230    ; 058f0: v_cmp_le_u32_e32 vcc_lo, s48, v33
    dd 0xd44e0008, 0x0202422f    ; 058f4: v_cmp_ge_u32_e64 s8, s47, v33
    dd 0x8b0b086a    ; 058fc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05900: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05904: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05908: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0590c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba422f    ; 05910: v_sub_nc_u32_e32 v93, s47, v33
    dd 0xbf870091    ; 05914: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05918: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 0591c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05924: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05928: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05930: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05934: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1d    ; 05938: s_and_b32 s8, s29, exec_lo
    dd 0xbfa2fd1b    ; 0593c: s_cbranch_scc1 64795
    dd 0x8b087e1c    ; 05940: s_and_b32 s8, s28, exec_lo
    dd 0xbfa1fd61    ; 05944: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05948: s_wait_loadcnt 0x1
    dd 0x7c962c30    ; 0594c: v_cmp_le_u32_e32 vcc_lo, s48, v22
    dd 0xd44e0008, 0x02022c2f    ; 05950: v_cmp_ge_u32_e64 s8, s47, v22
    dd 0x8b0b086a    ; 05958: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0595c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05960: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05964: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05968: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba2c2f    ; 0596c: v_sub_nc_u32_e32 v93, s47, v22
    dd 0xbf870091    ; 05970: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05974: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05978: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05980: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05984: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 0598c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962e30    ; 05990: v_cmp_le_u32_e32 vcc_lo, s48, v23
    dd 0xd44e0008, 0x02022e2f    ; 05994: v_cmp_ge_u32_e64 s8, s47, v23
    dd 0x8b0b086a    ; 0599c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 059a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 059a4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 059a8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 059ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba2e2f    ; 059b0: v_sub_nc_u32_e32 v93, s47, v23
    dd 0xbf870091    ; 059b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 059b8: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 059bc: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 059c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 059c8: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 059d0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963030    ; 059d4: v_cmp_le_u32_e32 vcc_lo, s48, v24
    dd 0xd44e0008, 0x0202302f    ; 059d8: v_cmp_ge_u32_e64 s8, s47, v24
    dd 0x8b0b086a    ; 059e0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 059e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 059e8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 059ec: s_cbranch_execz 9
    dd 0xbf88ff83    ; 059f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba302f    ; 059f4: v_sub_nc_u32_e32 v93, s47, v24
    dd 0xbf870091    ; 059f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 059fc: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05a00: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05a08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05a0c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05a14: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963230    ; 05a18: v_cmp_le_u32_e32 vcc_lo, s48, v25
    dd 0xd44e0008, 0x0202322f    ; 05a1c: v_cmp_ge_u32_e64 s8, s47, v25
    dd 0x8b0b086a    ; 05a24: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05a28: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05a2c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05a30: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05a34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba322f    ; 05a38: v_sub_nc_u32_e32 v93, s47, v25
    dd 0xbf870091    ; 05a3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05a40: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05a44: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05a50: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05a58: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05a5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1b    ; 05a60: s_and_b32 s8, s27, exec_lo
    dd 0xbfa2fd1b    ; 05a64: s_cbranch_scc1 64795
    dd 0x8b087e1a    ; 05a68: s_and_b32 s8, s26, exec_lo
    dd 0xbfa1fd61    ; 05a6c: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05a70: s_wait_loadcnt 0x1
    dd 0x7c961c30    ; 05a74: v_cmp_le_u32_e32 vcc_lo, s48, v14
    dd 0xd44e0008, 0x02021c2f    ; 05a78: v_cmp_ge_u32_e64 s8, s47, v14
    dd 0x8b0b086a    ; 05a80: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05a84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05a88: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05a8c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05a90: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba1c2f    ; 05a94: v_sub_nc_u32_e32 v93, s47, v14
    dd 0xbf870091    ; 05a98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05a9c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05aa0: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05aa8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05aac: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05ab4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961e30    ; 05ab8: v_cmp_le_u32_e32 vcc_lo, s48, v15
    dd 0xd44e0008, 0x02021e2f    ; 05abc: v_cmp_ge_u32_e64 s8, s47, v15
    dd 0x8b0b086a    ; 05ac4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05ac8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05acc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05ad0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05ad4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba1e2f    ; 05ad8: v_sub_nc_u32_e32 v93, s47, v15
    dd 0xbf870091    ; 05adc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05ae0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05ae4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05aec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05af0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05af8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962030    ; 05afc: v_cmp_le_u32_e32 vcc_lo, s48, v16
    dd 0xd44e0008, 0x0202202f    ; 05b00: v_cmp_ge_u32_e64 s8, s47, v16
    dd 0x8b0b086a    ; 05b08: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05b0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05b10: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05b14: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05b18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba202f    ; 05b1c: v_sub_nc_u32_e32 v93, s47, v16
    dd 0xbf870091    ; 05b20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05b24: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05b28: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05b30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05b34: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05b3c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962230    ; 05b40: v_cmp_le_u32_e32 vcc_lo, s48, v17
    dd 0xd44e0008, 0x0202222f    ; 05b44: v_cmp_ge_u32_e64 s8, s47, v17
    dd 0x8b0b086a    ; 05b4c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05b50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05b54: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05b58: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05b5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba222f    ; 05b60: v_sub_nc_u32_e32 v93, s47, v17
    dd 0xbf870091    ; 05b64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05b68: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05b6c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05b74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05b78: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05b80: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05b84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e19    ; 05b88: s_and_b32 s8, s25, exec_lo
    dd 0xbfa2fd1b    ; 05b8c: s_cbranch_scc1 64795
    dd 0x8b087e17    ; 05b90: s_and_b32 s8, s23, exec_lo
    dd 0xbfa1fd61    ; 05b94: s_cbranch_scc0 64865
    dd 0xbfc00001    ; 05b98: s_wait_loadcnt 0x1
    dd 0x7c960c30    ; 05b9c: v_cmp_le_u32_e32 vcc_lo, s48, v6
    dd 0xd44e0008, 0x02020c2f    ; 05ba0: v_cmp_ge_u32_e64 s8, s47, v6
    dd 0x8b0b086a    ; 05ba8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05bac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05bb0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05bb4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05bb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba0c2f    ; 05bbc: v_sub_nc_u32_e32 v93, s47, v6
    dd 0xbf870091    ; 05bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05bc4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05bc8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05bd0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05bd4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05bdc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960e30    ; 05be0: v_cmp_le_u32_e32 vcc_lo, s48, v7
    dd 0xd44e0008, 0x02020e2f    ; 05be4: v_cmp_ge_u32_e64 s8, s47, v7
    dd 0x8b0b086a    ; 05bec: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05bf0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05bf4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05bf8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05bfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba0e2f    ; 05c00: v_sub_nc_u32_e32 v93, s47, v7
    dd 0xbf870091    ; 05c04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05c08: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05c0c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05c14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05c18: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05c20: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961030    ; 05c24: v_cmp_le_u32_e32 vcc_lo, s48, v8
    dd 0xd44e0008, 0x0202102f    ; 05c28: v_cmp_ge_u32_e64 s8, s47, v8
    dd 0x8b0b086a    ; 05c30: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05c34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05c38: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05c3c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05c40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba102f    ; 05c44: v_sub_nc_u32_e32 v93, s47, v8
    dd 0xbf870091    ; 05c48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05c4c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05c50: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05c58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05c5c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05c64: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961230    ; 05c68: v_cmp_le_u32_e32 vcc_lo, s48, v9
    dd 0xd44e0008, 0x0202122f    ; 05c6c: v_cmp_ge_u32_e64 s8, s47, v9
    dd 0x8b0b086a    ; 05c74: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05c78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05c7c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05c80: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05c84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba122f    ; 05c88: v_sub_nc_u32_e32 v93, s47, v9
    dd 0xbf870091    ; 05c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05c90: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05c94: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05c9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05ca0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05ca8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 05cac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e16    ; 05cb0: s_and_b32 s8, s22, exec_lo
    dd 0xbfa10045    ; 05cb4: s_cbranch_scc0 69
    dd 0xbfc00000    ; 05cb8: s_wait_loadcnt 0x0
    dd 0x7c960430    ; 05cbc: v_cmp_le_u32_e32 vcc_lo, s48, v2
    dd 0xd44e0008, 0x0202042f    ; 05cc0: v_cmp_ge_u32_e64 s8, s47, v2
    dd 0x8b0b086a    ; 05cc8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05ccc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05cd0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05cd4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05cd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba042f    ; 05cdc: v_sub_nc_u32_e32 v93, s47, v2
    dd 0xbf870091    ; 05ce0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05ce4: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05ce8: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05cf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05cf4: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05cfc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960630    ; 05d00: v_cmp_le_u32_e32 vcc_lo, s48, v3
    dd 0xd44e0008, 0x0202062f    ; 05d04: v_cmp_ge_u32_e64 s8, s47, v3
    dd 0x8b0b086a    ; 05d0c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05d10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05d14: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05d18: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05d1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba062f    ; 05d20: v_sub_nc_u32_e32 v93, s47, v3
    dd 0xbf870091    ; 05d24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05d28: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05d2c: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05d34: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05d38: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05d40: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960830    ; 05d44: v_cmp_le_u32_e32 vcc_lo, s48, v4
    dd 0xd44e0008, 0x0202082f    ; 05d48: v_cmp_ge_u32_e64 s8, s47, v4
    dd 0x8b0b086a    ; 05d50: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05d54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05d58: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05d5c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05d60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba082f    ; 05d64: v_sub_nc_u32_e32 v93, s47, v4
    dd 0xbf870091    ; 05d68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05d6c: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05d70: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05d78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05d7c: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05d84: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960a30    ; 05d88: v_cmp_le_u32_e32 vcc_lo, s48, v5
    dd 0xd44e0008, 0x02020a2f    ; 05d8c: v_cmp_ge_u32_e64 s8, s47, v5
    dd 0x8b0b086a    ; 05d94: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 05d98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 05d9c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 05da0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 05da4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4cba0a2f    ; 05da8: v_sub_nc_u32_e32 v93, s47, v5
    dd 0xbf870091    ; 05dac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32baba0a    ; 05db0: v_lshrrev_b32_e32 v93, s10, v93
    dd 0xd646005d, 0x05f1055d    ; 05db4: v_lshl_add_u32 v93, v93, 2, v124
    dd 0xbf880f9f    ; 05dbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00005a5d    ; 05dc0: ds_add_u32 v93, v90 offset:4144
    dd 0x8c7e087e    ; 05dc8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 05dcc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05dd0: s_barrier_signal -1
    dd 0x7e100500    ; 05dd4: v_readfirstlane_b32 s8, v0
    dd 0x850b8508    ; 05dd8: s_lshr_b32 s11, s8, 5
    dd 0xbf94ffff    ; 05ddc: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 05de0: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81030, 0x5d000076    ; 05de4: ds_load_b32 v93, v118 offset:4144
    dd 0xd8d81434, 0x5e000076    ; 05dec: ds_load_b32 v94, v118 offset:5172
    dd 0xd8d81838, 0x5f000076    ; 05df4: ds_load_b32 v95, v118 offset:6200
    dd 0xd8d81c3c, 0x60000076    ; 05dfc: ds_load_b32 v96, v118 offset:7228
    dd 0xd8d82040, 0x61000076    ; 05e04: ds_load_b32 v97, v118 offset:8256
    dd 0xd8d82444, 0x62000076    ; 05e0c: ds_load_b32 v98, v118 offset:9284
    dd 0xd8d82848, 0x63000076    ; 05e14: ds_load_b32 v99, v118 offset:10312
    dd 0xd8d82c4c, 0x64000076    ; 05e1c: ds_load_b32 v100, v118 offset:11340
    dd 0xbfc60006    ; 05e24: s_wait_dscnt 0x6
    dd 0x4ababb5e    ; 05e28: v_add_nc_u32_e32 v93, v94, v93
    dd 0xbf880f9f    ; 05e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83050, 0x5e000076    ; 05e30: ds_load_b32 v94, v118 offset:12368
    dd 0xd8d83454, 0x65000076    ; 05e38: ds_load_b32 v101, v118 offset:13396
    dd 0xbfc60006    ; 05e40: s_wait_dscnt 0x6
    dd 0xd655005d, 0x0582bb5f    ; 05e44: v_add3_u32 v93, v95, v93, v96
    dd 0xbf880f9f    ; 05e4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83858, 0x5f000076    ; 05e50: ds_load_b32 v95, v118 offset:14424
    dd 0xd8d83c5c, 0x60000076    ; 05e58: ds_load_b32 v96, v118 offset:15452
    dd 0xbfc60006    ; 05e60: s_wait_dscnt 0x6
    dd 0xd655005d, 0x058abb61    ; 05e64: v_add3_u32 v93, v97, v93, v98
    dd 0xbf880f9f    ; 05e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84060, 0x61000076    ; 05e70: ds_load_b32 v97, v118 offset:16480
    dd 0xd8d84464, 0x62000076    ; 05e78: ds_load_b32 v98, v118 offset:17508
    dd 0xd8d84868, 0x7d000076    ; 05e80: ds_load_b32 v125, v118 offset:18536
    dd 0xd8d84c6c, 0x7e000076    ; 05e88: ds_load_b32 v126, v118 offset:19564
    dd 0xd8341030, 0x00005b76    ; 05e90: ds_store_b32 v118, v91 offset:4144
    dd 0xd8341434, 0x00005b76    ; 05e98: ds_store_b32 v118, v91 offset:5172
    dd 0xd8341838, 0x00005b76    ; 05ea0: ds_store_b32 v118, v91 offset:6200
    dd 0xd8341c3c, 0x00005b76    ; 05ea8: ds_store_b32 v118, v91 offset:7228
    dd 0xd8342040, 0x00005b76    ; 05eb0: ds_store_b32 v118, v91 offset:8256
    dd 0xd8342444, 0x00005b76    ; 05eb8: ds_store_b32 v118, v91 offset:9284
    dd 0xd8342848, 0x00005b76    ; 05ec0: ds_store_b32 v118, v91 offset:10312
    dd 0xd8342c4c, 0x00005b76    ; 05ec8: ds_store_b32 v118, v91 offset:11340
    dd 0xd8343050, 0x00005b76    ; 05ed0: ds_store_b32 v118, v91 offset:12368
    dd 0xd8343454, 0x00005b76    ; 05ed8: ds_store_b32 v118, v91 offset:13396
    dd 0xd8343858, 0x00005b76    ; 05ee0: ds_store_b32 v118, v91 offset:14424
    dd 0xd8343c5c, 0x00005b76    ; 05ee8: ds_store_b32 v118, v91 offset:15452
    dd 0xd8344060, 0x00005b76    ; 05ef0: ds_store_b32 v118, v91 offset:16480
    dd 0xd8344464, 0x00005b76    ; 05ef8: ds_store_b32 v118, v91 offset:17508
    dd 0xd8344868, 0x00005b76    ; 05f00: ds_store_b32 v118, v91 offset:18536
    dd 0xd8344c6c, 0x00005b76    ; 05f08: ds_store_b32 v118, v91 offset:19564
    dd 0xbfc60018    ; 05f10: s_wait_dscnt 0x18
    dd 0xd655005d, 0x0592bb63    ; 05f14: v_add3_u32 v93, v99, v93, v100
    dd 0xbfc60016    ; 05f1c: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 05f20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655005d, 0x0596bb5e    ; 05f24: v_add3_u32 v93, v94, v93, v101
    dd 0xbfc60014    ; 05f2c: s_wait_dscnt 0x14
    dd 0xd655005d, 0x0582bb5f    ; 05f30: v_add3_u32 v93, v95, v93, v96
    dd 0xbfc60012    ; 05f38: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 05f3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655005d, 0x058abb61    ; 05f40: v_add3_u32 v93, v97, v93, v98
    dd 0xbfc60010    ; 05f48: s_wait_dscnt 0x10
    dd 0xd655005d, 0x05fabb7d    ; 05f4c: v_add3_u32 v93, v125, v93, v126
    dd 0xbf880f9f    ; 05f54: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5e005d7b    ; 05f58: ds_bpermute_b32 v94, v123, v93
    dd 0xbfc60000    ; 05f60: s_wait_dscnt 0x0
    dd 0xd501005e, 0x0005015e    ; 05f64: v_cndmask_b32_e64 v94, v94, 0, s1
    dd 0xbf870001    ; 05f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbb5e    ; 05f70: v_add_nc_u32_e32 v94, v94, v93
    dd 0xbf880f9f    ; 05f74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e7a    ; 05f78: ds_bpermute_b32 v95, v122, v94
    dd 0xbfc60000    ; 05f80: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0019015f    ; 05f84: v_cndmask_b32_e64 v95, v95, 0, s6
    dd 0xbf88ff83    ; 05f8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 05f90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 05f94: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 05f98: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e79    ; 05f9c: ds_bpermute_b32 v95, v121, v94
    dd 0xbfc60000    ; 05fa4: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0015015f    ; 05fa8: v_cndmask_b32_e64 v95, v95, 0, s5
    dd 0xbf88ff83    ; 05fb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 05fb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 05fb8: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 05fbc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e78    ; 05fc0: ds_bpermute_b32 v95, v120, v94
    dd 0xbfc60000    ; 05fc8: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0011015f    ; 05fcc: v_cndmask_b32_e64 v95, v95, 0, s4
    dd 0xbf88ff83    ; 05fd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 05fd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 05fdc: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 05fe0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e77    ; 05fe4: ds_bpermute_b32 v95, v119, v94
    dd 0xbfc60000    ; 05fec: s_wait_dscnt 0x0
    dd 0xd501005f, 0x000d015f    ; 05ff0: v_cndmask_b32_e64 v95, v95, 0, s3
    dd 0xbf88ff83    ; 05ff8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 05ffc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 06000: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbe8c2002    ; 06004: s_and_saveexec_b32 s12, s2
    dd 0x840d820b    ; 06008: s_lshl_b32 s13, s11, 2
    dd 0xbf870009    ; 0600c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7ebe020d    ; 06010: v_mov_b32_e32 v95, s13
    dd 0xbf880f9f    ; 06014: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00005e5f    ; 06018: ds_store_b32 v95, v94
    dd 0x8c7e0c7e    ; 06020: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 06024: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06028: s_barrier_signal -1
    dd 0xbf07800b    ; 0602c: s_cmp_lg_u32 s11, 0
    dd 0x986a80c1    ; 06030: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 06034: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 06038: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x6000005b    ; 0603c: ds_load_b128 v[96:99], v91
    dd 0xdbf80010, 0x7e00005b    ; 06044: ds_load_b96 v[126:128], v91 offset:16
    dd 0xbfc60001    ; 0604c: s_wait_dscnt 0x1
    dd 0xbf88ff8b    ; 06050: s_wait_alu depctr_vm_vsrc(2)
    dd 0x02bec080    ; 06054: v_cndmask_b32_e32 v95, 0, v96, vcc_lo
    dd 0x986a80c1    ; 06058: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 0605c: s_cmp_gt_u32 s8, 0x5f
    dd 0x02c0c280    ; 06064: v_cndmask_b32_e32 v96, 0, v97, vcc_lo
    dd 0x986a80c1    ; 06068: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 0606c: s_cmp_gt_u32 s8, 0x7f
    dd 0x02c2c480    ; 06074: v_cndmask_b32_e32 v97, 0, v98, vcc_lo
    dd 0x986a80c1    ; 06078: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4abebf60    ; 0607c: v_add_nc_u32_e32 v95, v96, v95
    dd 0x02c0c680    ; 06080: v_cndmask_b32_e32 v96, 0, v99, vcc_lo
    dd 0xbf08ff08, 0x0000009f    ; 06084: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 0608c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 06090: s_wait_dscnt 0x0
    dd 0xcf40915f, 0x00610080, 0x616a7e5f    ; 06094: v_dual_add_nc_u32 v95, v95, v97 :: v_dual_cndmask_b32 v97, 0, v126, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 060a0: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 060a8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 060ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca60fe80, 0x605ec15f    ; 060b0: v_dual_cndmask_b32 v96, 0, v127 :: v_dual_add_nc_u32 v95, v95, v96
    dd 0xbf08ff08, 0x000000df    ; 060b8: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 060c0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 060c4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf40915f, 0x00610080, 0x616a805f    ; 060c8: v_dual_add_nc_u32 v95, v95, v97 :: v_dual_cndmask_b32 v97, 0, v128, vcc_lo
    dd 0xbf870091    ; 060d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4abec15f    ; 060d8: v_add_nc_u32_e32 v95, v95, v96
    dd 0xd655005e, 0x057ac35f    ; 060dc: v_add3_u32 v94, v95, v97, v94
    dd 0xbf870091    ; 060e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4cbcbb5e    ; 060e8: v_sub_nc_u32_e32 v94, v94, v93
    dd 0x4abcbc09    ; 060ec: v_add_nc_u32_e32 v94, s9, v94
    dd 0xbf870121    ; 060f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4ababb5e    ; 060f4: v_add_nc_u32_e32 v93, v94, v93
    dd 0x7c98bc15    ; 060f8: v_cmp_gt_u32_e32 vcc_lo, s21, v94
    dd 0xd44b0008, 0x0202ba15    ; 060fc: v_cmp_le_u32_e64 s8, s21, v93
    dd 0xd44c0009, 0x0202ba15    ; 06104: v_cmp_gt_u32_e64 s9, s21, v93
    dd 0x8b0b086a    ; 0610c: s_and_b32 s11, vcc_lo, s8
    dd 0x8c086a09    ; 06110: s_or_b32 s8, s9, vcc_lo
    dd 0xbe89200b    ; 06114: s_and_saveexec_b32 s9, s11
    dd 0xbfa5000a    ; 06118: s_cbranch_execz 10
    dd 0x7c98ba28    ; 0611c: v_cmp_gt_u32_e32 vcc_lo, s40, v93
    dd 0x91087e08    ; 06120: s_and_not1_b32 s8, s8, exec_lo
    dd 0xd5207c5d, 0x01aa0080    ; 06124: v_add_co_ci_u32_e64 v93, null, 0, v0, vcc_lo
    dd 0xbf886f9f    ; 0612c: s_wait_alu depctr_va_vdst(6)
    dd 0xd834002c, 0x00005e5b    ; 06130: ds_store_b32 v91, v94 offset:44
    dd 0xbf880f9f    ; 06138: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380a09, 0x00005d5b    ; 0613c: ds_store_2addr_b32 v91, v93, v0 offset0:9 offset1:10
    dd 0x8c7e097e    ; 06144: s_or_b32 exec_lo, exec_lo, s9
    dd 0x8b090807    ; 06148: s_and_b32 s9, s7, s8
    dd 0xbf870009    ; 0614c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 06150: s_and_saveexec_b32 s8, s9
    dd 0xd8340024, 0x00005c5b    ; 06154: ds_store_b32 v91, v92 offset:36
    dd 0x8c7e087e    ; 0615c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 06160: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06164: s_barrier_signal -1
    dd 0xbe8800c1    ; 06168: s_mov_b32 s8, -1
    dd 0xbf94ffff    ; 0616c: s_barrier_wait 0xffff
    dd 0xbf882f87    ; 06170: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(1)
    dd 0xd8dc0a09, 0x5e00005b    ; 06174: ds_load_2addr_b32 v[94:95], v91 offset0:9 offset1:10
    dd 0xbf880f87    ; 0617c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xd8d8002c, 0x5d00005b    ; 06180: ds_load_b32 v93, v91 offset:44
    dd 0xbfc60001    ; 06188: s_wait_dscnt 0x1
    dd 0x7e16055e    ; 0618c: v_readfirstlane_b32 s11, v94
    dd 0x7e18055f    ; 06190: v_readfirstlane_b32 s12, v95
    dd 0xbfc60000    ; 06194: s_wait_dscnt 0x0
    dd 0x7e12055d    ; 06198: v_readfirstlane_b32 s9, v93
    dd 0xbf06c10b    ; 0619c: s_cmp_eq_u32 s11, -1
    dd 0xbfa2f8a9    ; 061a0: s_cbranch_scc1 63657
    dd 0xbf060c0b    ; 061a4: s_cmp_eq_u32 s11, s12
    dd 0x980c80c1    ; 061a8: s_cselect_b32 s12, -1, 0
    dd 0xbf07800a    ; 061ac: s_cmp_lg_u32 s10, 0
    dd 0x980d80c1    ; 061b0: s_cselect_b32 s13, -1, 0
    dd 0xbf870499    ; 061b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0c0d0c    ; 061b8: s_and_b32 s12, s12, s13
    dd 0x8b0c7e0c    ; 061bc: s_and_b32 s12, s12, exec_lo
    dd 0xbfa1000a    ; 061c0: s_cbranch_scc0 10
    dd 0x84080a0b    ; 061c4: s_lshl_b32 s8, s11, s10
    dd 0x840a0ac1    ; 061c8: s_lshl_b32 s10, -1, s10
    dd 0x81af082f    ; 061cc: s_sub_co_i32 s47, s47, s8
    dd 0xbe881e0a    ; 061d0: s_not_b32 s8, s10
    dd 0x818a302f    ; 061d4: s_sub_co_i32 s10, s47, s48
    dd 0x818b082f    ; 061d8: s_sub_co_i32 s11, s47, s8
    dd 0xbf08080a    ; 061dc: s_cmp_gt_u32 s10, s8
    dd 0xbe880080    ; 061e0: s_mov_b32 s8, 0
    dd 0x9830300b    ; 061e4: s_cselect_b32 s48, s11, s48
    dd 0xbfa0f898    ; 061e8: s_branch 63640
    dd 0x840a0a0b    ; 061ec: s_lshl_b32 s10, s11, s10
    dd 0x810d812f    ; 061f0: s_add_co_i32 s13, s47, 1
    dd 0x810ac10a    ; 061f4: s_add_co_i32 s10, s10, -1
    dd 0xbf870499    ; 061f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8a8c0a2f    ; 061fc: s_max_u32 s12, s47, s10
    dd 0x818a0a0c    ; 06200: s_sub_co_i32 s10, s12, s10
    dd 0xbf06800b    ; 06204: s_cmp_eq_u32 s11, 0
    dd 0x980e0a0d    ; 06208: s_cselect_b32 s14, s13, s10
    dd 0xbfa0f88f    ; 0620c: s_branch 63631
    dd 0xbf088808    ; 06210: s_cmp_gt_u32 s8, 8
    dd 0x982c80c1    ; 06214: s_cselect_b32 s44, -1, 0
    dd 0xbf0a8908    ; 06218: s_cmp_lt_u32 s8, 9
    dd 0xbfa2f6bc    ; 0621c: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 06220: s_wait_loadcnt 0x1
    dd 0x7c989c30    ; 06224: v_cmp_gt_u32_e32 vcc_lo, s48, v78
    dd 0xd658005b, 0x0202b680    ; 06228: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00000100    ; 06230: v_cndmask_b32_e64 v94, 0x100, 0, vcc_lo
    dd 0x7c989e30    ; 0623c: v_cmp_gt_u32_e32 vcc_lo, s48, v79
    dd 0xbf870133    ; 06240: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 06244: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00000200    ; 0624c: v_cndmask_b32_e64 v95, 0x200, 0, vcc_lo
    dd 0x7c98a030    ; 06258: v_cmp_gt_u32_e32 vcc_lo, s48, v80
    dd 0xd658005a, 0x057eb55e    ; 0625c: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00000400    ; 06264: v_cndmask_b32_e64 v94, 0x400, 0, vcc_lo
    dd 0x7c98a230    ; 06270: v_cmp_gt_u32_e32 vcc_lo, s48, v81
    dd 0xd501005f, 0x01a900ff, 0x00000800    ; 06274: v_cndmask_b32_e64 v95, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 06280: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 06284: v_or3_b32 v90, v94, v90, v95
    dd 0xbf088c08    ; 0628c: s_cmp_gt_u32 s8, 12
    dd 0x982b80c1    ; 06290: s_cselect_b32 s43, -1, 0
    dd 0xbf0a8d08    ; 06294: s_cmp_lt_u32 s8, 13
    dd 0xbfa1f6a1    ; 06298: s_cbranch_scc0 63137
    dd 0xbf089008    ; 0629c: s_cmp_gt_u32 s8, 16
    dd 0x982a80c1    ; 062a0: s_cselect_b32 s42, -1, 0
    dd 0xbf0a9108    ; 062a4: s_cmp_lt_u32 s8, 17
    dd 0xbfa2f6bc    ; 062a8: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 062ac: s_wait_loadcnt 0x1
    dd 0x7c988c30    ; 062b0: v_cmp_gt_u32_e32 vcc_lo, s48, v70
    dd 0xd658005b, 0x0202b680    ; 062b4: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00010000    ; 062bc: v_cndmask_b32_e64 v94, 0x10000, 0, vcc_lo
    dd 0x7c988e30    ; 062c8: v_cmp_gt_u32_e32 vcc_lo, s48, v71
    dd 0xbf870133    ; 062cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 062d0: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00020000    ; 062d8: v_cndmask_b32_e64 v95, 0x20000, 0, vcc_lo
    dd 0x7c989030    ; 062e4: v_cmp_gt_u32_e32 vcc_lo, s48, v72
    dd 0xd658005a, 0x057eb55e    ; 062e8: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00040000    ; 062f0: v_cndmask_b32_e64 v94, 0x40000, 0, vcc_lo
    dd 0x7c989230    ; 062fc: v_cmp_gt_u32_e32 vcc_lo, s48, v73
    dd 0xd501005f, 0x01a900ff, 0x00080000    ; 06300: v_cndmask_b32_e64 v95, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 0630c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 06310: v_or3_b32 v90, v94, v90, v95
    dd 0xbf089408    ; 06318: s_cmp_gt_u32 s8, 20
    dd 0x982980c1    ; 0631c: s_cselect_b32 s41, -1, 0
    dd 0xbf0a9508    ; 06320: s_cmp_lt_u32 s8, 21
    dd 0xbfa1f6a1    ; 06324: s_cbranch_scc0 63137
    dd 0xbf089808    ; 06328: s_cmp_gt_u32 s8, 24
    dd 0x982780c1    ; 0632c: s_cselect_b32 s39, -1, 0
    dd 0xbf0a9908    ; 06330: s_cmp_lt_u32 s8, 25
    dd 0xbfa2f6bc    ; 06334: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 06338: s_wait_loadcnt 0x1
    dd 0x7c987c30    ; 0633c: v_cmp_gt_u32_e32 vcc_lo, s48, v62
    dd 0xd658005b, 0x0202b680    ; 06340: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x01000000    ; 06348: v_cndmask_b32_e64 v94, 0x1000000, 0, vcc_lo
    dd 0x7c987e30    ; 06354: v_cmp_gt_u32_e32 vcc_lo, s48, v63
    dd 0xbf870133    ; 06358: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 0635c: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x02000000    ; 06364: v_cndmask_b32_e64 v95, 0x2000000, 0, vcc_lo
    dd 0x7c988030    ; 06370: v_cmp_gt_u32_e32 vcc_lo, s48, v64
    dd 0xd658005a, 0x057eb55e    ; 06374: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x04000000    ; 0637c: v_cndmask_b32_e64 v94, 0x4000000, 0, vcc_lo
    dd 0x7c988230    ; 06388: v_cmp_gt_u32_e32 vcc_lo, s48, v65
    dd 0xd501005f, 0x01a900ff, 0x08000000    ; 0638c: v_cndmask_b32_e64 v95, 0x8000000, 0, vcc_lo
    dd 0xbf870001    ; 06398: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 0639c: v_or3_b32 v90, v94, v90, v95
    dd 0xbf089c08    ; 063a4: s_cmp_gt_u32 s8, 28
    dd 0x982680c1    ; 063a8: s_cselect_b32 s38, -1, 0
    dd 0xbf0a9d08    ; 063ac: s_cmp_lt_u32 s8, 29
    dd 0xbfa1f6a1    ; 063b0: s_cbranch_scc0 63137
    dd 0xbf08a008    ; 063b4: s_cmp_gt_u32 s8, 32
    dd 0x982580c1    ; 063b8: s_cselect_b32 s37, -1, 0
    dd 0xbf0aa108    ; 063bc: s_cmp_lt_u32 s8, 33
    dd 0xbfa2f6bb    ; 063c0: s_cbranch_scc1 63163
    dd 0xbfc00001    ; 063c4: s_wait_loadcnt 0x1
    dd 0x7c966c30    ; 063c8: v_cmp_le_u32_e32 vcc_lo, s48, v54
    dd 0xd658005a, 0x0202b480    ; 063cc: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a90280    ; 063d4: v_cndmask_b32_e64 v94, 0, 1, vcc_lo
    dd 0x7c986e30    ; 063dc: v_cmp_gt_u32_e32 vcc_lo, s48, v55
    dd 0xbf870133    ; 063e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 063e4: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a90082    ; 063ec: v_cndmask_b32_e64 v95, 2, 0, vcc_lo
    dd 0x7c987030    ; 063f4: v_cmp_gt_u32_e32 vcc_lo, s48, v56
    dd 0xd658005b, 0x057eb75e    ; 063f8: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a90084    ; 06400: v_cndmask_b32_e64 v94, 4, 0, vcc_lo
    dd 0x7c987230    ; 06408: v_cmp_gt_u32_e32 vcc_lo, s48, v57
    dd 0xd501005f, 0x01a90088    ; 0640c: v_cndmask_b32_e64 v95, 8, 0, vcc_lo
    dd 0xbf870001    ; 06414: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 06418: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08a408    ; 06420: s_cmp_gt_u32 s8, 36
    dd 0x982480c1    ; 06424: s_cselect_b32 s36, -1, 0
    dd 0xbf0aa508    ; 06428: s_cmp_lt_u32 s8, 37
    dd 0xbfa1f6a4    ; 0642c: s_cbranch_scc0 63140
    dd 0xbf08a808    ; 06430: s_cmp_gt_u32 s8, 40
    dd 0x982380c1    ; 06434: s_cselect_b32 s35, -1, 0
    dd 0xbf0aa908    ; 06438: s_cmp_lt_u32 s8, 41
    dd 0xbfa2f6bc    ; 0643c: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 06440: s_wait_loadcnt 0x1
    dd 0x7c985c30    ; 06444: v_cmp_gt_u32_e32 vcc_lo, s48, v46
    dd 0xd658005a, 0x0202b480    ; 06448: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00000100    ; 06450: v_cndmask_b32_e64 v94, 0x100, 0, vcc_lo
    dd 0x7c985e30    ; 0645c: v_cmp_gt_u32_e32 vcc_lo, s48, v47
    dd 0xbf870133    ; 06460: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 06464: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00000200    ; 0646c: v_cndmask_b32_e64 v95, 0x200, 0, vcc_lo
    dd 0x7c986030    ; 06478: v_cmp_gt_u32_e32 vcc_lo, s48, v48
    dd 0xd658005b, 0x057eb75e    ; 0647c: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00000400    ; 06484: v_cndmask_b32_e64 v94, 0x400, 0, vcc_lo
    dd 0x7c986230    ; 06490: v_cmp_gt_u32_e32 vcc_lo, s48, v49
    dd 0xd501005f, 0x01a900ff, 0x00000800    ; 06494: v_cndmask_b32_e64 v95, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 064a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 064a4: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08ac08    ; 064ac: s_cmp_gt_u32 s8, 44
    dd 0x982280c1    ; 064b0: s_cselect_b32 s34, -1, 0
    dd 0xbf0aad08    ; 064b4: s_cmp_lt_u32 s8, 45
    dd 0xbfa1f6a1    ; 064b8: s_cbranch_scc0 63137
    dd 0xbf08b008    ; 064bc: s_cmp_gt_u32 s8, 48
    dd 0x982180c1    ; 064c0: s_cselect_b32 s33, -1, 0
    dd 0xbf0ab108    ; 064c4: s_cmp_lt_u32 s8, 49
    dd 0xbfa2f6bc    ; 064c8: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 064cc: s_wait_loadcnt 0x1
    dd 0x7c984c30    ; 064d0: v_cmp_gt_u32_e32 vcc_lo, s48, v38
    dd 0xd658005a, 0x0202b480    ; 064d4: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00010000    ; 064dc: v_cndmask_b32_e64 v94, 0x10000, 0, vcc_lo
    dd 0x7c984e30    ; 064e8: v_cmp_gt_u32_e32 vcc_lo, s48, v39
    dd 0xbf870133    ; 064ec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 064f0: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00020000    ; 064f8: v_cndmask_b32_e64 v95, 0x20000, 0, vcc_lo
    dd 0x7c985030    ; 06504: v_cmp_gt_u32_e32 vcc_lo, s48, v40
    dd 0xd658005b, 0x057eb75e    ; 06508: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00040000    ; 06510: v_cndmask_b32_e64 v94, 0x40000, 0, vcc_lo
    dd 0x7c985230    ; 0651c: v_cmp_gt_u32_e32 vcc_lo, s48, v41
    dd 0xd501005f, 0x01a900ff, 0x00080000    ; 06520: v_cndmask_b32_e64 v95, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 0652c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 06530: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08b408    ; 06538: s_cmp_gt_u32 s8, 52
    dd 0x981f80c1    ; 0653c: s_cselect_b32 s31, -1, 0
    dd 0xbf0ab508    ; 06540: s_cmp_lt_u32 s8, 53
    dd 0xbfa1f6a1    ; 06544: s_cbranch_scc0 63137
    dd 0xbf08b808    ; 06548: s_cmp_gt_u32 s8, 56
    dd 0x981e80c1    ; 0654c: s_cselect_b32 s30, -1, 0
    dd 0xbf0ab908    ; 06550: s_cmp_lt_u32 s8, 57
    dd 0xbfa2f6bc    ; 06554: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 06558: s_wait_loadcnt 0x1
    dd 0x7c983c30    ; 0655c: v_cmp_gt_u32_e32 vcc_lo, s48, v30
    dd 0xd658005a, 0x0202b480    ; 06560: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x01000000    ; 06568: v_cndmask_b32_e64 v94, 0x1000000, 0, vcc_lo
    dd 0x7c983e30    ; 06574: v_cmp_gt_u32_e32 vcc_lo, s48, v31
    dd 0xbf870133    ; 06578: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 0657c: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x02000000    ; 06584: v_cndmask_b32_e64 v95, 0x2000000, 0, vcc_lo
    dd 0x7c984030    ; 06590: v_cmp_gt_u32_e32 vcc_lo, s48, v32
    dd 0xd658005b, 0x057eb75e    ; 06594: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x04000000    ; 0659c: v_cndmask_b32_e64 v94, 0x4000000, 0, vcc_lo
    dd 0x7c984230    ; 065a8: v_cmp_gt_u32_e32 vcc_lo, s48, v33
    dd 0xd501005f, 0x01a900ff, 0x08000000    ; 065ac: v_cndmask_b32_e64 v95, 0x8000000, 0, vcc_lo
    dd 0xbf870001    ; 065b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 065bc: v_or3_b32 v91, v94, v91, v95
    dd 0xbf08bc08    ; 065c4: s_cmp_gt_u32 s8, 60
    dd 0x981d80c1    ; 065c8: s_cselect_b32 s29, -1, 0
    dd 0xbf0abd08    ; 065cc: s_cmp_lt_u32 s8, 61
    dd 0xbfa1f6a1    ; 065d0: s_cbranch_scc0 63137
    dd 0xbf08c008    ; 065d4: s_cmp_gt_u32 s8, 64
    dd 0x981c80c1    ; 065d8: s_cselect_b32 s28, -1, 0
    dd 0xbf0aff08, 0x00000041    ; 065dc: s_cmp_lt_u32 s8, 0x41
    dd 0xbfa2f6bb    ; 065e4: s_cbranch_scc1 63163
    dd 0xbfc00001    ; 065e8: s_wait_loadcnt 0x1
    dd 0x7c962c30    ; 065ec: v_cmp_le_u32_e32 vcc_lo, s48, v22
    dd 0xd658005d, 0x0201015d    ; 065f0: v_or3_b32 v93, v93, 0, 0
    dd 0xd501005e, 0x01a90280    ; 065f8: v_cndmask_b32_e64 v94, 0, 1, vcc_lo
    dd 0x7c982e30    ; 06600: v_cmp_gt_u32_e32 vcc_lo, s48, v23
    dd 0xbf870133    ; 06604: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 06608: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a90082    ; 06610: v_cndmask_b32_e64 v95, 2, 0, vcc_lo
    dd 0x7c983030    ; 06618: v_cmp_gt_u32_e32 vcc_lo, s48, v24
    dd 0xd658005c, 0x057ebd5c    ; 0661c: v_or3_b32 v92, v92, v94, v95
    dd 0xd501005e, 0x01a90084    ; 06624: v_cndmask_b32_e64 v94, 4, 0, vcc_lo
    dd 0x7c983230    ; 0662c: v_cmp_gt_u32_e32 vcc_lo, s48, v25
    dd 0xd501005f, 0x01a90088    ; 06630: v_cndmask_b32_e64 v95, 8, 0, vcc_lo
    dd 0xbf870001    ; 06638: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 0663c: v_or3_b32 v92, v94, v92, v95
    dd 0xbf08ff08, 0x00000044    ; 06644: s_cmp_gt_u32 s8, 0x44
    dd 0x981b80c1    ; 0664c: s_cselect_b32 s27, -1, 0
    dd 0xbf0aff08, 0x00000045    ; 06650: s_cmp_lt_u32 s8, 0x45
    dd 0xbfa1f6a4    ; 06658: s_cbranch_scc0 63140
    dd 0xbf08ff08, 0x00000048    ; 0665c: s_cmp_gt_u32 s8, 0x48
    dd 0x981a80c1    ; 06664: s_cselect_b32 s26, -1, 0
    dd 0xbf0aff08, 0x00000049    ; 06668: s_cmp_lt_u32 s8, 0x49
    dd 0xbfa2f6bc    ; 06670: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 06674: s_wait_loadcnt 0x1
    dd 0x7c981c30    ; 06678: v_cmp_gt_u32_e32 vcc_lo, s48, v14
    dd 0xd658005d, 0x0202ba80    ; 0667c: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00000100    ; 06684: v_cndmask_b32_e64 v94, 0x100, 0, vcc_lo
    dd 0x7c981e30    ; 06690: v_cmp_gt_u32_e32 vcc_lo, s48, v15
    dd 0xbf870133    ; 06694: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 06698: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00000200    ; 066a0: v_cndmask_b32_e64 v95, 0x200, 0, vcc_lo
    dd 0x7c982030    ; 066ac: v_cmp_gt_u32_e32 vcc_lo, s48, v16
    dd 0xd658005c, 0x057eb95e    ; 066b0: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00000400    ; 066b8: v_cndmask_b32_e64 v94, 0x400, 0, vcc_lo
    dd 0x7c982230    ; 066c4: v_cmp_gt_u32_e32 vcc_lo, s48, v17
    dd 0xd501005f, 0x01a900ff, 0x00000800    ; 066c8: v_cndmask_b32_e64 v95, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 066d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 066d8: v_or3_b32 v92, v94, v92, v95
    dd 0xbf08ff08, 0x0000004c    ; 066e0: s_cmp_gt_u32 s8, 0x4c
    dd 0x981980c1    ; 066e8: s_cselect_b32 s25, -1, 0
    dd 0xbf0aff08, 0x0000004d    ; 066ec: s_cmp_lt_u32 s8, 0x4d
    dd 0xbfa1f6a1    ; 066f4: s_cbranch_scc0 63137
    dd 0xbf08ff08, 0x00000050    ; 066f8: s_cmp_gt_u32 s8, 0x50
    dd 0x981780c1    ; 06700: s_cselect_b32 s23, -1, 0
    dd 0xbf0aff08, 0x00000051    ; 06704: s_cmp_lt_u32 s8, 0x51
    dd 0xbfa2f6bc    ; 0670c: s_cbranch_scc1 63164
    dd 0xbfc00001    ; 06710: s_wait_loadcnt 0x1
    dd 0x7c980c30    ; 06714: v_cmp_gt_u32_e32 vcc_lo, s48, v6
    dd 0xd658005d, 0x0202ba80    ; 06718: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00010000    ; 06720: v_cndmask_b32_e64 v94, 0x10000, 0, vcc_lo
    dd 0x7c980e30    ; 0672c: v_cmp_gt_u32_e32 vcc_lo, s48, v7
    dd 0xbf870133    ; 06730: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 06734: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00020000    ; 0673c: v_cndmask_b32_e64 v95, 0x20000, 0, vcc_lo
    dd 0x7c981030    ; 06748: v_cmp_gt_u32_e32 vcc_lo, s48, v8
    dd 0xd658005c, 0x057eb95e    ; 0674c: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00040000    ; 06754: v_cndmask_b32_e64 v94, 0x40000, 0, vcc_lo
    dd 0x7c981230    ; 06760: v_cmp_gt_u32_e32 vcc_lo, s48, v9
    dd 0xd501005f, 0x01a900ff, 0x00080000    ; 06764: v_cndmask_b32_e64 v95, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 06770: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 06774: v_or3_b32 v92, v94, v92, v95
    dd 0xbf08ff08, 0x00000054    ; 0677c: s_cmp_gt_u32 s8, 0x54
    dd 0x981680c1    ; 06784: s_cselect_b32 s22, -1, 0
    dd 0xbf0aff08, 0x00000055    ; 06788: s_cmp_lt_u32 s8, 0x55
    dd 0xbfa1f6a1    ; 06790: s_cbranch_scc0 63137
    dd 0xbfa0f6bb    ; 06794: s_branch 63163
    dd 0xcf249080, 0x6a620080, 0x62086361    ; 06798: v_dual_cndmask_b32 v97, 0, v98, vcc_lo :: v_dual_cndmask_b32 v98, 0, v99, s8
    dd 0xbf88ff83    ; 067a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x09640080, 0x5e0b5e63    ; 067a8: v_dual_cndmask_b32 v99, 0, v100, s9 :: v_dual_cndmask_b32 v94, 0, v94, s11
    dd 0xcf249080, 0x0d5f0080, 0x600c605f    ; 067b4: v_dual_cndmask_b32 v95, 0, v95, s13 :: v_dual_cndmask_b32 v96, 0, v96, s12
    dd 0xbf870093    ; 067c0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4ac2c362    ; 067c4: v_add_nc_u32_e32 v97, v98, v97
    dd 0xcf250080, 0x0a650161, 0x61006362    ; 067c8: v_dual_cndmask_b32 v98, 0, v101, s10 :: v_dual_add_nc_u32 v97, v97, v99
    dd 0xbf870091    ; 067d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4ac2c561    ; 067d8: v_add_nc_u32_e32 v97, v97, v98
    dd 0x4abcbd61    ; 067dc: v_add_nc_u32_e32 v94, v97, v94
    dd 0xbf870091    ; 067e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4abcbf5e    ; 067e4: v_add_nc_u32_e32 v94, v94, v95
    dd 0x4abcc15e    ; 067e8: v_add_nc_u32_e32 v94, v94, v96
    dd 0xbf870091    ; 067ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4cbabb5e    ; 067f0: v_sub_nc_u32_e32 v93, v94, v93
    dd 0x4abafb5d    ; 067f4: v_add_nc_u32_e32 v93, v93, v125
    dd 0xbfa001e9    ; 067f8: s_branch 489
    dd 0xbe880080    ; 067fc: s_mov_b32 s8, 0
    dd 0x8b6a2e7e    ; 06800: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xbe890008    ; 06804: s_mov_b32 s9, s8
    dd 0xbe8a0008    ; 06808: s_mov_b32 s10, s8
    dd 0xbe8b0008    ; 0680c: s_mov_b32 s11, s8
    dd 0xbf88ff83    ; 06810: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7eb43a08    ; 06814: v_mov_b64_e32 v[90:91], s[8:9]
    dd 0x7eb83a0a    ; 06818: v_mov_b64_e32 v[92:93], s[10:11]
    dd 0x8a87810e    ; 0681c: s_max_u32 s7, s14, 1
    dd 0xbfa40015    ; 06820: s_cbranch_vccnz 21
    dd 0xbfc00001    ; 06824: s_wait_loadcnt 0x1
    dd 0x7c96ac07    ; 06828: v_cmp_le_u32_e32 vcc_lo, s7, v86
    dd 0x7eb80280    ; 0682c: v_mov_b32_e32 v92, 0
    dd 0xd501005a, 0x01a90280    ; 06830: v_cndmask_b32_e64 v90, 0, 1, vcc_lo
    dd 0x7c98ae07    ; 06838: v_cmp_gt_u32_e32 vcc_lo, s7, v87
    dd 0xd501005b, 0x01a90082    ; 0683c: v_cndmask_b32_e64 v91, 2, 0, vcc_lo
    dd 0x7c98b007    ; 06844: v_cmp_gt_u32_e32 vcc_lo, s7, v88
    dd 0xbf8700d2    ; 06848: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x38b4b55b    ; 0684c: v_or_b32_e32 v90, v91, v90
    dd 0xd501005d, 0x01a90084    ; 06850: v_cndmask_b32_e64 v93, 4, 0, vcc_lo
    dd 0x7c98b207    ; 06858: v_cmp_gt_u32_e32 vcc_lo, s7, v89
    dd 0xd658005b, 0x02010080    ; 0685c: v_or3_b32 v91, 0, 0, 0
    dd 0xd501005e, 0x01a90088    ; 06864: v_cndmask_b32_e64 v94, 8, 0, vcc_lo
    dd 0xd658005a, 0x057ab55d    ; 0686c: v_or3_b32 v90, v93, v90, v94
    dd 0x7eba035c    ; 06874: v_mov_b32_e32 v93, v92
    dd 0x8b087e2d    ; 06878: s_and_b32 s8, s45, exec_lo
    dd 0xbfa10a59    ; 0687c: s_cbranch_scc0 2649
    dd 0xbfc00000    ; 06880: s_wait_loadcnt 0x0
    dd 0x7c98a407    ; 06884: v_cmp_gt_u32_e32 vcc_lo, s7, v82
    dd 0xd658005b, 0x0202b680    ; 06888: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a90090    ; 06890: v_cndmask_b32_e64 v94, 16, 0, vcc_lo
    dd 0x7c98a607    ; 06898: v_cmp_gt_u32_e32 vcc_lo, s7, v83
    dd 0xbf870133    ; 0689c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 068a0: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900a0    ; 068a8: v_cndmask_b32_e64 v95, 32, 0, vcc_lo
    dd 0x7c98a807    ; 068b0: v_cmp_gt_u32_e32 vcc_lo, s7, v84
    dd 0xd658005a, 0x057eb55e    ; 068b4: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900c0    ; 068bc: v_cndmask_b32_e64 v94, 64, 0, vcc_lo
    dd 0x7c98aa07    ; 068c4: v_cmp_gt_u32_e32 vcc_lo, s7, v85
    dd 0xd501005f, 0x01a900ff, 0x00000080    ; 068c8: v_cndmask_b32_e64 v95, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 068d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 068d8: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e2c    ; 068e0: s_and_b32 s8, s44, exec_lo
    dd 0xbfa20a41    ; 068e4: s_cbranch_scc1 2625
    dd 0x8b087e2b    ; 068e8: s_and_b32 s8, s43, exec_lo
    dd 0xbfa10a5c    ; 068ec: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 068f0: s_wait_loadcnt 0x0
    dd 0x7c989407    ; 068f4: v_cmp_gt_u32_e32 vcc_lo, s7, v74
    dd 0xd658005b, 0x0202b680    ; 068f8: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00001000    ; 06900: v_cndmask_b32_e64 v94, 0x1000, 0, vcc_lo
    dd 0x7c989607    ; 0690c: v_cmp_gt_u32_e32 vcc_lo, s7, v75
    dd 0xbf870133    ; 06910: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 06914: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00002000    ; 0691c: v_cndmask_b32_e64 v95, 0x2000, 0, vcc_lo
    dd 0x7c989807    ; 06928: v_cmp_gt_u32_e32 vcc_lo, s7, v76
    dd 0xd658005a, 0x057eb55e    ; 0692c: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00004000    ; 06934: v_cndmask_b32_e64 v94, 0x4000, 0, vcc_lo
    dd 0x7c989a07    ; 06940: v_cmp_gt_u32_e32 vcc_lo, s7, v77
    dd 0xd501005f, 0x01a900ff, 0x00008000    ; 06944: v_cndmask_b32_e64 v95, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 06950: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 06954: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e2a    ; 0695c: s_and_b32 s8, s42, exec_lo
    dd 0xbfa20a41    ; 06960: s_cbranch_scc1 2625
    dd 0x8b087e29    ; 06964: s_and_b32 s8, s41, exec_lo
    dd 0xbfa10a5c    ; 06968: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 0696c: s_wait_loadcnt 0x0
    dd 0x7c988407    ; 06970: v_cmp_gt_u32_e32 vcc_lo, s7, v66
    dd 0xd658005b, 0x0202b680    ; 06974: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00100000    ; 0697c: v_cndmask_b32_e64 v94, 0x100000, 0, vcc_lo
    dd 0x7c988607    ; 06988: v_cmp_gt_u32_e32 vcc_lo, s7, v67
    dd 0xbf870133    ; 0698c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 06990: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00200000    ; 06998: v_cndmask_b32_e64 v95, 0x200000, 0, vcc_lo
    dd 0x7c988807    ; 069a4: v_cmp_gt_u32_e32 vcc_lo, s7, v68
    dd 0xd658005a, 0x057eb55e    ; 069a8: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00400000    ; 069b0: v_cndmask_b32_e64 v94, 0x400000, 0, vcc_lo
    dd 0x7c988a07    ; 069bc: v_cmp_gt_u32_e32 vcc_lo, s7, v69
    dd 0xd501005f, 0x01a900ff, 0x00800000    ; 069c0: v_cndmask_b32_e64 v95, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 069cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 069d0: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e27    ; 069d8: s_and_b32 s8, s39, exec_lo
    dd 0xbfa20a41    ; 069dc: s_cbranch_scc1 2625
    dd 0x8b087e26    ; 069e0: s_and_b32 s8, s38, exec_lo
    dd 0xbfa10a5c    ; 069e4: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 069e8: s_wait_loadcnt 0x0
    dd 0x7c987407    ; 069ec: v_cmp_gt_u32_e32 vcc_lo, s7, v58
    dd 0xd658005b, 0x0202b680    ; 069f0: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x10000000    ; 069f8: v_cndmask_b32_e64 v94, 0x10000000, 0, vcc_lo
    dd 0x7c987607    ; 06a04: v_cmp_gt_u32_e32 vcc_lo, s7, v59
    dd 0xbf870133    ; 06a08: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 06a0c: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x20000000    ; 06a14: v_cndmask_b32_e64 v95, 0x20000000, 0, vcc_lo
    dd 0x7c987807    ; 06a20: v_cmp_gt_u32_e32 vcc_lo, s7, v60
    dd 0xd658005a, 0x057eb55e    ; 06a24: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900f4    ; 06a2c: v_cndmask_b32_e64 v94, 2.0, 0, vcc_lo
    dd 0x7c987a07    ; 06a34: v_cmp_gt_u32_e32 vcc_lo, s7, v61
    dd 0xd501005f, 0x01a900ff, 0x80000000    ; 06a38: v_cndmask_b32_e64 v95, 0x80000000, 0, vcc_lo
    dd 0xbf870001    ; 06a44: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 06a48: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e25    ; 06a50: s_and_b32 s8, s37, exec_lo
    dd 0xbfa20a42    ; 06a54: s_cbranch_scc1 2626
    dd 0x8b087e24    ; 06a58: s_and_b32 s8, s36, exec_lo
    dd 0xbfa10a59    ; 06a5c: s_cbranch_scc0 2649
    dd 0xbfc00000    ; 06a60: s_wait_loadcnt 0x0
    dd 0x7c986407    ; 06a64: v_cmp_gt_u32_e32 vcc_lo, s7, v50
    dd 0xd658005a, 0x0202b480    ; 06a68: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a90090    ; 06a70: v_cndmask_b32_e64 v94, 16, 0, vcc_lo
    dd 0x7c986607    ; 06a78: v_cmp_gt_u32_e32 vcc_lo, s7, v51
    dd 0xbf870133    ; 06a7c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 06a80: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900a0    ; 06a88: v_cndmask_b32_e64 v95, 32, 0, vcc_lo
    dd 0x7c986807    ; 06a90: v_cmp_gt_u32_e32 vcc_lo, s7, v52
    dd 0xd658005b, 0x057eb75e    ; 06a94: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900c0    ; 06a9c: v_cndmask_b32_e64 v94, 64, 0, vcc_lo
    dd 0x7c986a07    ; 06aa4: v_cmp_gt_u32_e32 vcc_lo, s7, v53
    dd 0xd501005f, 0x01a900ff, 0x00000080    ; 06aa8: v_cndmask_b32_e64 v95, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 06ab4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 06ab8: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e23    ; 06ac0: s_and_b32 s8, s35, exec_lo
    dd 0xbfa20a41    ; 06ac4: s_cbranch_scc1 2625
    dd 0x8b087e22    ; 06ac8: s_and_b32 s8, s34, exec_lo
    dd 0xbfa10a5c    ; 06acc: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 06ad0: s_wait_loadcnt 0x0
    dd 0x7c985407    ; 06ad4: v_cmp_gt_u32_e32 vcc_lo, s7, v42
    dd 0xd658005a, 0x0202b480    ; 06ad8: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00001000    ; 06ae0: v_cndmask_b32_e64 v94, 0x1000, 0, vcc_lo
    dd 0x7c985607    ; 06aec: v_cmp_gt_u32_e32 vcc_lo, s7, v43
    dd 0xbf870133    ; 06af0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 06af4: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00002000    ; 06afc: v_cndmask_b32_e64 v95, 0x2000, 0, vcc_lo
    dd 0x7c985807    ; 06b08: v_cmp_gt_u32_e32 vcc_lo, s7, v44
    dd 0xd658005b, 0x057eb75e    ; 06b0c: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00004000    ; 06b14: v_cndmask_b32_e64 v94, 0x4000, 0, vcc_lo
    dd 0x7c985a07    ; 06b20: v_cmp_gt_u32_e32 vcc_lo, s7, v45
    dd 0xd501005f, 0x01a900ff, 0x00008000    ; 06b24: v_cndmask_b32_e64 v95, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 06b30: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 06b34: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e21    ; 06b3c: s_and_b32 s8, s33, exec_lo
    dd 0xbfa20a41    ; 06b40: s_cbranch_scc1 2625
    dd 0x8b087e1f    ; 06b44: s_and_b32 s8, s31, exec_lo
    dd 0xbfa10a5c    ; 06b48: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 06b4c: s_wait_loadcnt 0x0
    dd 0x7c984407    ; 06b50: v_cmp_gt_u32_e32 vcc_lo, s7, v34
    dd 0xd658005a, 0x0202b480    ; 06b54: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00100000    ; 06b5c: v_cndmask_b32_e64 v94, 0x100000, 0, vcc_lo
    dd 0x7c984607    ; 06b68: v_cmp_gt_u32_e32 vcc_lo, s7, v35
    dd 0xbf870133    ; 06b6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 06b70: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00200000    ; 06b78: v_cndmask_b32_e64 v95, 0x200000, 0, vcc_lo
    dd 0x7c984807    ; 06b84: v_cmp_gt_u32_e32 vcc_lo, s7, v36
    dd 0xd658005b, 0x057eb75e    ; 06b88: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00400000    ; 06b90: v_cndmask_b32_e64 v94, 0x400000, 0, vcc_lo
    dd 0x7c984a07    ; 06b9c: v_cmp_gt_u32_e32 vcc_lo, s7, v37
    dd 0xd501005f, 0x01a900ff, 0x00800000    ; 06ba0: v_cndmask_b32_e64 v95, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 06bac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 06bb0: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e1e    ; 06bb8: s_and_b32 s8, s30, exec_lo
    dd 0xbfa20a41    ; 06bbc: s_cbranch_scc1 2625
    dd 0x8b087e1d    ; 06bc0: s_and_b32 s8, s29, exec_lo
    dd 0xbfa10a5c    ; 06bc4: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 06bc8: s_wait_loadcnt 0x0
    dd 0x7c983407    ; 06bcc: v_cmp_gt_u32_e32 vcc_lo, s7, v26
    dd 0xd658005a, 0x0202b480    ; 06bd0: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x10000000    ; 06bd8: v_cndmask_b32_e64 v94, 0x10000000, 0, vcc_lo
    dd 0x7c983607    ; 06be4: v_cmp_gt_u32_e32 vcc_lo, s7, v27
    dd 0xbf870133    ; 06be8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 06bec: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x20000000    ; 06bf4: v_cndmask_b32_e64 v95, 0x20000000, 0, vcc_lo
    dd 0x7c983807    ; 06c00: v_cmp_gt_u32_e32 vcc_lo, s7, v28
    dd 0xd658005b, 0x057eb75e    ; 06c04: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900f4    ; 06c0c: v_cndmask_b32_e64 v94, 2.0, 0, vcc_lo
    dd 0x7c983a07    ; 06c14: v_cmp_gt_u32_e32 vcc_lo, s7, v29
    dd 0xd501005f, 0x01a900ff, 0x80000000    ; 06c18: v_cndmask_b32_e64 v95, 0x80000000, 0, vcc_lo
    dd 0xbf870001    ; 06c24: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 06c28: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e1c    ; 06c30: s_and_b32 s8, s28, exec_lo
    dd 0xbfa20a42    ; 06c34: s_cbranch_scc1 2626
    dd 0x8b087e1b    ; 06c38: s_and_b32 s8, s27, exec_lo
    dd 0xbfa10a59    ; 06c3c: s_cbranch_scc0 2649
    dd 0xbfc00000    ; 06c40: s_wait_loadcnt 0x0
    dd 0x7c982407    ; 06c44: v_cmp_gt_u32_e32 vcc_lo, s7, v18
    dd 0xd658005d, 0x0202ba80    ; 06c48: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a90090    ; 06c50: v_cndmask_b32_e64 v94, 16, 0, vcc_lo
    dd 0x7c982607    ; 06c58: v_cmp_gt_u32_e32 vcc_lo, s7, v19
    dd 0xbf870133    ; 06c5c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 06c60: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900a0    ; 06c68: v_cndmask_b32_e64 v95, 32, 0, vcc_lo
    dd 0x7c982807    ; 06c70: v_cmp_gt_u32_e32 vcc_lo, s7, v20
    dd 0xd658005c, 0x057eb95e    ; 06c74: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900c0    ; 06c7c: v_cndmask_b32_e64 v94, 64, 0, vcc_lo
    dd 0x7c982a07    ; 06c84: v_cmp_gt_u32_e32 vcc_lo, s7, v21
    dd 0xd501005f, 0x01a900ff, 0x00000080    ; 06c88: v_cndmask_b32_e64 v95, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 06c94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 06c98: v_or3_b32 v92, v94, v92, v95
    dd 0x8b087e1a    ; 06ca0: s_and_b32 s8, s26, exec_lo
    dd 0xbfa20a41    ; 06ca4: s_cbranch_scc1 2625
    dd 0x8b087e19    ; 06ca8: s_and_b32 s8, s25, exec_lo
    dd 0xbfa10a5c    ; 06cac: s_cbranch_scc0 2652
    dd 0xbfc00000    ; 06cb0: s_wait_loadcnt 0x0
    dd 0x7c981407    ; 06cb4: v_cmp_gt_u32_e32 vcc_lo, s7, v10
    dd 0xd658005d, 0x0202ba80    ; 06cb8: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00001000    ; 06cc0: v_cndmask_b32_e64 v94, 0x1000, 0, vcc_lo
    dd 0x7c981607    ; 06ccc: v_cmp_gt_u32_e32 vcc_lo, s7, v11
    dd 0xbf870133    ; 06cd0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 06cd4: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00002000    ; 06cdc: v_cndmask_b32_e64 v95, 0x2000, 0, vcc_lo
    dd 0x7c981807    ; 06ce8: v_cmp_gt_u32_e32 vcc_lo, s7, v12
    dd 0xd658005c, 0x057eb95e    ; 06cec: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00004000    ; 06cf4: v_cndmask_b32_e64 v94, 0x4000, 0, vcc_lo
    dd 0x7c981a07    ; 06d00: v_cmp_gt_u32_e32 vcc_lo, s7, v13
    dd 0xd501005f, 0x01a900ff, 0x00008000    ; 06d04: v_cndmask_b32_e64 v95, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 06d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 06d14: v_or3_b32 v92, v94, v92, v95
    dd 0x8b087e17    ; 06d1c: s_and_b32 s8, s23, exec_lo
    dd 0xbfa20a41    ; 06d20: s_cbranch_scc1 2625
    dd 0x8b087e16    ; 06d24: s_and_b32 s8, s22, exec_lo
    dd 0xbfa1001b    ; 06d28: s_cbranch_scc0 27
    dd 0xbfc00000    ; 06d2c: s_wait_loadcnt 0x0
    dd 0x7c980407    ; 06d30: v_cmp_gt_u32_e32 vcc_lo, s7, v2
    dd 0xd658005d, 0x0202ba80    ; 06d34: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00100000    ; 06d3c: v_cndmask_b32_e64 v94, 0x100000, 0, vcc_lo
    dd 0x7c980607    ; 06d48: v_cmp_gt_u32_e32 vcc_lo, s7, v3
    dd 0xbf870133    ; 06d4c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 06d50: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00200000    ; 06d58: v_cndmask_b32_e64 v95, 0x200000, 0, vcc_lo
    dd 0x7c980807    ; 06d64: v_cmp_gt_u32_e32 vcc_lo, s7, v4
    dd 0xd658005c, 0x057eb95e    ; 06d68: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00400000    ; 06d70: v_cndmask_b32_e64 v94, 0x400000, 0, vcc_lo
    dd 0x7c980a07    ; 06d7c: v_cmp_gt_u32_e32 vcc_lo, s7, v5
    dd 0xd501005f, 0x01a900ff, 0x00800000    ; 06d80: v_cndmask_b32_e64 v95, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 06d8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 06d90: v_or3_b32 v92, v94, v92, v95
    dd 0xd71e005e, 0x0201015a    ; 06d98: v_bcnt_u32_b32 v94, v90, 0
    dd 0xbf870112    ; 06da0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd71e005f, 0x0201015c    ; 06da4: v_bcnt_u32_b32 v95, v92, 0
    dd 0xd71e005e, 0x0202bd5b    ; 06dac: v_bcnt_u32_b32 v94, v91, v94
    dd 0xbf870092    ; 06db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71e005d, 0x0202bf5d    ; 06db8: v_bcnt_u32_b32 v93, v93, v95
    dd 0x4ababd5d    ; 06dc0: v_add_nc_u32_e32 v93, v93, v94
    dd 0xbf880f9f    ; 06dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5e005d7b    ; 06dc8: ds_bpermute_b32 v94, v123, v93
    dd 0xbfc60000    ; 06dd0: s_wait_dscnt 0x0
    dd 0xd501005e, 0x0005015e    ; 06dd4: v_cndmask_b32_e64 v94, v94, 0, s1
    dd 0xbf870001    ; 06ddc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbb5e    ; 06de0: v_add_nc_u32_e32 v94, v94, v93
    dd 0xbf880f9f    ; 06de4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e7a    ; 06de8: ds_bpermute_b32 v95, v122, v94
    dd 0xbfc60000    ; 06df0: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0019015f    ; 06df4: v_cndmask_b32_e64 v95, v95, 0, s6
    dd 0xbf88ff83    ; 06dfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06e00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 06e04: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 06e08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e79    ; 06e0c: ds_bpermute_b32 v95, v121, v94
    dd 0xbfc60000    ; 06e14: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0015015f    ; 06e18: v_cndmask_b32_e64 v95, v95, 0, s5
    dd 0xbf88ff83    ; 06e20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06e24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 06e28: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 06e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e78    ; 06e30: ds_bpermute_b32 v95, v120, v94
    dd 0xbfc60000    ; 06e38: s_wait_dscnt 0x0
    dd 0xd501005f, 0x0011015f    ; 06e3c: v_cndmask_b32_e64 v95, v95, 0, s4
    dd 0xbf88ff83    ; 06e44: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 06e48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4abcbd5f    ; 06e4c: v_add_nc_u32_e32 v94, v95, v94
    dd 0xbf880f9f    ; 06e50: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x5f005e77    ; 06e54: ds_bpermute_b32 v95, v119, v94
    dd 0xbfc60000    ; 06e5c: s_wait_dscnt 0x0
    dd 0xd5010060, 0x000d015f    ; 06e60: v_cndmask_b32_e64 v96, v95, 0, s3
    dd 0x7e060500    ; 06e68: v_readfirstlane_b32 s3, v0
    dd 0xbf88ff83    ; 06e6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8704b2    ; 06e70: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xca200080, 0x5f5ebd60    ; 06e74: v_dual_mov_b32 v95, 0 :: v_dual_add_nc_u32 v94, v96, v94
    dd 0x85018503    ; 06e7c: s_lshr_b32 s1, s3, 5
    dd 0xbe842002    ; 06e80: s_and_saveexec_b32 s4, s2
    dd 0x8d02047e    ; 06e84: s_xor_b32 s2, exec_lo, s4
    dd 0x84048201    ; 06e88: s_lshl_b32 s4, s1, 2
    dd 0xbf870009    ; 06e8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7ec00204    ; 06e90: v_mov_b32_e32 v96, s4
    dd 0xbf880f9f    ; 06e94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00005e60    ; 06e98: ds_store_b32 v96, v94
    dd 0x8c7e027e    ; 06ea0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 06ea4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06ea8: s_barrier_signal -1
    dd 0xbf078001    ; 06eac: s_cmp_lg_u32 s1, 0
    dd 0x986a80c1    ; 06eb0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf03    ; 06eb4: s_cmp_gt_u32 s3, 63
    dd 0x980180c1    ; 06eb8: s_cselect_b32 s1, -1, 0
    dd 0xbf08ff03, 0x0000005f    ; 06ebc: s_cmp_gt_u32 s3, 0x5f
    dd 0xbf94ffff    ; 06ec4: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 06ec8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x6000005f    ; 06ecc: ds_load_b128 v[96:99], v95
    dd 0xdbfc0010, 0x7600005f    ; 06ed4: ds_load_b128 v[118:121], v95 offset:16
    dd 0xbfc60001    ; 06edc: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 06ee0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x6a600080, 0x6401615f    ; 06ee4: v_dual_cndmask_b32 v95, 0, v96, vcc_lo :: v_dual_cndmask_b32 v100, 0, v97, s1
    dd 0x986a80c1    ; 06ef0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x0000007f    ; 06ef4: s_cmp_gt_u32 s3, 0x7f
    dd 0xca60c480, 0x6560c161    ; 06efc: v_dual_cndmask_b32 v101, 0, v98 :: v_dual_add_nc_u32 v96, v97, v96
    dd 0x986a80c1    ; 06f04: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x0000009f    ; 06f08: s_cmp_gt_u32 s3, 0x9f
    dd 0x02c2c680    ; 06f10: v_cndmask_b32_e32 v97, 0, v99, vcc_lo
    dd 0x986a80c1    ; 06f14: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4abebf64    ; 06f18: v_add_nc_u32_e32 v95, v100, v95
    dd 0x4ac0c560    ; 06f1c: v_add_nc_u32_e32 v96, v96, v98
    dd 0xbfc60000    ; 06f20: s_wait_dscnt 0x0
    dd 0x02c4ec80    ; 06f24: v_cndmask_b32_e32 v98, 0, v118, vcc_lo
    dd 0xbf08ff03, 0x000000bf    ; 06f28: s_cmp_gt_u32 s3, 0xbf
    dd 0xbf8700b2    ; 06f30: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf41015f, 0x00650160, 0x6000635f    ; 06f34: v_dual_add_nc_u32 v95, v95, v101 :: v_dual_add_nc_u32 v96, v96, v99
    dd 0x986a80c1    ; 06f40: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x000000df    ; 06f44: s_cmp_gt_u32 s3, 0xdf
    dd 0xcf40915f, 0x00610080, 0x616a775f    ; 06f4c: v_dual_add_nc_u32 v95, v95, v97 :: v_dual_cndmask_b32 v97, 0, v119, vcc_lo
    dd 0x986a80c1    ; 06f58: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4ac0ed60    ; 06f5c: v_add_nc_u32_e32 v96, v96, v118
    dd 0xbf870092    ; 06f60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca60f080, 0x625ec55f    ; 06f64: v_dual_cndmask_b32 v98, 0, v120 :: v_dual_add_nc_u32 v95, v95, v98
    dd 0xcf410160, 0x0077015f, 0x5f006160    ; 06f6c: v_dual_add_nc_u32 v96, v96, v119 :: v_dual_add_nc_u32 v95, v95, v97
    dd 0xbf870091    ; 06f78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410160, 0x0078015f, 0x5f006260    ; 06f7c: v_dual_add_nc_u32 v96, v96, v120 :: v_dual_add_nc_u32 v95, v95, v98
    dd 0x4cbabb5f    ; 06f88: v_sub_nc_u32_e32 v93, v95, v93
    dd 0xbf870091    ; 06f8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410160, 0x0079015d, 0x5d005e5f    ; 06f90: v_dual_add_nc_u32 v95, v96, v121 :: v_dual_add_nc_u32 v93, v93, v94
    dd 0x7e62055f    ; 06f9c: v_readfirstlane_b32 s49, v95
    dd 0xbf870001    ; 06fa0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xbf082831    ; 06fa4: s_cmp_gt_u32 s49, s40
    dd 0x980180c1    ; 06fa8: s_cselect_b32 s1, -1, 0
    dd 0x8b6a2e7e    ; 06fac: s_and_b32 vcc_lo, exec_lo, s46
    dd 0xd501005b, 0x0005015b    ; 06fb0: v_cndmask_b32_e64 v91, v91, 0, s1
    dd 0xd501005a, 0x0005015a    ; 06fb8: v_cndmask_b32_e64 v90, v90, 0, s1
    dd 0xbfa4004e    ; 06fc0: s_cbranch_vccnz 78
    dd 0xbf8700a1    ; 06fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36bcb481    ; 06fc8: v_and_b32_e32 v94, 1, v90
    dd 0xbe82007e    ; 06fcc: s_mov_b32 s2, exec_lo
    dd 0x7d94bc81    ; 06fd0: v_cmpx_eq_u32_e32 1, v94
    dd 0xbfa5000e    ; 06fd4: s_cbranch_execz 14
    dd 0xd635005f, 0x00601f01    ; 06fd8: v_mad_u32 v95, v1, s15, s24
    dd 0xbfc00001    ; 06fe0: s_wait_loadcnt 0x1
    dd 0xcf408081, 0x005d0156, 0x5e000060    ; 06fe4: v_dual_add_nc_u32 v96, 1, v93 :: v_dual_mov_b32 v94, v86
    dd 0xbf870191    ; 06ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220160, 0x5d56ba83    ; 06ff4: v_dual_mov_b32 v93, v96 :: v_dual_lshlrev_b32 v86, 3, v93
    dd 0xd656005f, 0x05990b5f    ; 06ffc: v_lshl_or_b32 v95, v95, 5, v102
    dd 0xbf880f9f    ; 07004: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005e56    ; 07008: ds_store_b64 v86, v[94:95] offset:48
    dd 0x8c7e027e    ; 07010: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00001    ; 07014: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 07018: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c0056, 0x02001f01    ; 0701c: v_mul_lo_u32 v86, v1, s15
    dd 0x36bcb482    ; 07024: v_and_b32_e32 v94, 2, v90
    dd 0xbe82007e    ; 07028: s_mov_b32 s2, exec_lo
    dd 0xbf870112    ; 0702c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6470056, 0x02143156    ; 07030: v_add_lshl_u32 v86, v86, s24, 5
    dd 0x7d9abc80    ; 07038: v_cmpx_ne_u32_e32 0, v94
    dd 0xbfa5000c    ; 0703c: s_cbranch_execz 12
    dd 0xcf408081, 0x005d0157, 0x5e000060    ; 07040: v_dual_add_nc_u32 v96, 1, v93 :: v_dual_mov_b32 v94, v87
    dd 0xbf870113    ; 0704c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd658005f, 0x0206cd56    ; 07050: v_or3_b32 v95, v86, v102, 1
    dd 0xcf448083, 0x005d0160, 0x5d000057    ; 07058: v_dual_lshlrev_b32 v87, 3, v93 :: v_dual_mov_b32 v93, v96
    dd 0xbf880f9f    ; 07064: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005e57    ; 07068: ds_store_b64 v87, v[94:95] offset:48
    dd 0x8c7e027e    ; 07070: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07074: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36aeb484    ; 07078: v_and_b32_e32 v87, 4, v90
    dd 0xbe82007e    ; 0707c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07080: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9aae80    ; 07084: v_cmpx_ne_u32_e32 0, v87
    dd 0xbfa5000a    ; 07088: s_cbranch_execz 10
    dd 0xca200158, 0x5e56ba81    ; 0708c: v_dual_mov_b32 v94, v88 :: v_dual_add_nc_u32 v87, 1, v93
    dd 0xd658005f, 0x020acd56    ; 07094: v_or3_b32 v95, v86, v102, 2
    dd 0xbf870002    ; 0709c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220157, 0x5d58ba83    ; 070a0: v_dual_mov_b32 v93, v87 :: v_dual_lshlrev_b32 v88, 3, v93
    dd 0xbf880f9f    ; 070a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005e58    ; 070ac: ds_store_b64 v88, v[94:95] offset:48
    dd 0x8c7e027e    ; 070b4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x36aeb488    ; 070b8: v_and_b32_e32 v87, 8, v90
    dd 0xbe82007e    ; 070bc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 070c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9aae80    ; 070c4: v_cmpx_ne_u32_e32 0, v87
    dd 0xbfa5000b    ; 070c8: s_cbranch_execz 11
    dd 0xbf88ff83    ; 070cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4ab0ba81    ; 070d0: v_add_nc_u32_e32 v88, 1, v93
    dd 0xd6580057, 0x020ecd56    ; 070d4: v_or3_b32 v87, v86, v102, 3
    dd 0xca220159, 0x5658ba83    ; 070dc: v_dual_mov_b32 v86, v89 :: v_dual_lshlrev_b32 v89, 3, v93
    dd 0xbf870003    ; 070e4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7eba0358    ; 070e8: v_mov_b32_e32 v93, v88
    dd 0xbf881f9f    ; 070ec: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340030, 0x00005659    ; 070f0: ds_store_b64 v89, v[86:87] offset:48
    dd 0x8c7e027e    ; 070f8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 070fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e2d    ; 07100: s_and_b32 s2, s45, exec_lo
    dd 0xbfa103e2    ; 07104: s_cbranch_scc0 994
    dd 0xbfc00001    ; 07108: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 0710c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36acb490    ; 07110: v_and_b32_e32 v86, 16, v90
    dd 0xbf870001    ; 07114: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9aac80    ; 07118: v_cmp_ne_u32_e32 vcc_lo, 0, v86
    dd 0x38ac02a0    ; 0711c: v_or_b32_e32 v86, 32, v1
    dd 0xbe82206a    ; 07120: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 07124: s_cbranch_execz 15
    dd 0xbf8700b1    ; 07128: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350057, 0x00601f56    ; 0712c: v_mad_u32 v87, v86, s15, s24
    dd 0xbfc00000    ; 07134: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d0152, 0x5800005e    ; 07138: v_dual_add_nc_u32 v94, 1, v93 :: v_dual_mov_b32 v88, v82
    dd 0xca22015e, 0x5d52ba83    ; 07144: v_dual_mov_b32 v93, v94 :: v_dual_lshlrev_b32 v82, 3, v93
    dd 0xbf870003    ; 0714c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560059, 0x05990b57    ; 07150: v_lshl_or_b32 v89, v87, 5, v102
    dd 0xbf880f9f    ; 07158: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005852    ; 0715c: ds_store_b64 v82, v[88:89] offset:48
    dd 0x8c7e027e    ; 07164: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 07168: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0716c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36a4b4a0    ; 07170: v_and_b32_e32 v82, 32, v90
    dd 0xbe82007e    ; 07174: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07178: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9aa480    ; 0717c: v_cmpx_ne_u32_e32 0, v82
    dd 0xbfa50010    ; 07180: s_cbranch_execz 16
    dd 0xd72c0052, 0x02001f56    ; 07184: v_mul_lo_u32 v82, v86, s15
    dd 0x4ab0ba81    ; 0718c: v_add_nc_u32_e32 v88, 1, v93
    dd 0xbf870122    ; 07190: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470057, 0x02143152    ; 07194: v_add_lshl_u32 v87, v82, s24, 5
    dd 0x7ea40353    ; 0719c: v_mov_b32_e32 v82, v83
    dd 0xd6580053, 0x0206cd57    ; 071a0: v_or3_b32 v83, v87, v102, 1
    dd 0xbf870004    ; 071a8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x005d0158, 0x5d000057    ; 071ac: v_dual_lshlrev_b32 v87, 3, v93 :: v_dual_mov_b32 v93, v88
    dd 0xbf880f9f    ; 071b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005257    ; 071bc: ds_store_b64 v87, v[82:83] offset:48
    dd 0x8c7e027e    ; 071c4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 071c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36a4b4c0    ; 071cc: v_and_b32_e32 v82, 64, v90
    dd 0xbe82007e    ; 071d0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 071d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9aa480    ; 071d8: v_cmpx_ne_u32_e32 0, v82
    dd 0xbfa50010    ; 071dc: s_cbranch_execz 16
    dd 0xd72c0052, 0x02001f56    ; 071e0: v_mul_lo_u32 v82, v86, s15
    dd 0x4aaeba81    ; 071e8: v_add_nc_u32_e32 v87, 1, v93
    dd 0xbf8701a2    ; 071ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470053, 0x02143152    ; 071f0: v_add_lshl_u32 v83, v82, s24, 5
    dd 0xcf211154, 0x00000083, 0x54005d52    ; 071f8: v_dual_mov_b32 v82, v84 :: v_dual_lshlrev_b32 v84, 3, v93
    dd 0x7eba0357    ; 07204: v_mov_b32_e32 v93, v87
    dd 0xbf870003    ; 07208: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580053, 0x020acd53    ; 0720c: v_or3_b32 v83, v83, v102, 2
    dd 0xbf880f9f    ; 07214: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005254    ; 07218: ds_store_b64 v84, v[82:83] offset:48
    dd 0x8c7e027e    ; 07220: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07224: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36a4b4ff, 0x00000080    ; 07228: v_and_b32_e32 v82, 0x80, v90
    dd 0xbe82007e    ; 07230: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07234: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9aa480    ; 07238: v_cmpx_ne_u32_e32 0, v82
    dd 0xbfa5000f    ; 0723c: s_cbranch_execz 15
    dd 0xd72c0052, 0x02001f56    ; 07240: v_mul_lo_u32 v82, v86, s15
    dd 0x4aa8ba81    ; 07248: v_add_nc_u32_e32 v84, 1, v93
    dd 0xbf8701a2    ; 0724c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470053, 0x02143152    ; 07250: v_add_lshl_u32 v83, v82, s24, 5
    dd 0xca220155, 0x5254ba83    ; 07258: v_dual_mov_b32 v82, v85 :: v_dual_lshlrev_b32 v85, 3, v93
    dd 0x7eba0354    ; 07260: v_mov_b32_e32 v93, v84
    dd 0xbf870003    ; 07264: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580053, 0x020ecd53    ; 07268: v_or3_b32 v83, v83, v102, 3
    dd 0xbf880f9f    ; 07270: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00005255    ; 07274: ds_store_b64 v85, v[82:83] offset:48
    dd 0x8c7e027e    ; 0727c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07280: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e2c    ; 07284: s_and_b32 s2, s44, exec_lo
    dd 0xbfa20383    ; 07288: s_cbranch_scc1 899
    dd 0x8b027e2b    ; 0728c: s_and_b32 s2, s43, exec_lo
    dd 0xbfa103e0    ; 07290: s_cbranch_scc0 992
    dd 0xbfc00001    ; 07294: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 07298: s_wait_alu depctr_vm_vsrc(0)
    dd 0x369cb4ff, 0x00001000    ; 0729c: v_and_b32_e32 v78, 0x1000, v90
    dd 0xbf870001    ; 072a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a9c80    ; 072a8: v_cmp_ne_u32_e32 vcc_lo, 0, v78
    dd 0x389c02ff, 0x00000060    ; 072ac: v_or_b32_e32 v78, 0x60, v1
    dd 0xbe82206a    ; 072b4: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 072b8: s_cbranch_execz 15
    dd 0xbf8700b1    ; 072bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd635004f, 0x00601f4e    ; 072c0: v_mad_u32 v79, v78, s15, s24
    dd 0xbfc00000    ; 072c8: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d014a, 0x50000052    ; 072cc: v_dual_add_nc_u32 v82, 1, v93 :: v_dual_mov_b32 v80, v74
    dd 0xca220152, 0x5d4aba83    ; 072d8: v_dual_mov_b32 v93, v82 :: v_dual_lshlrev_b32 v74, 3, v93
    dd 0xbf870003    ; 072e0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560051, 0x05990b4f    ; 072e4: v_lshl_or_b32 v81, v79, 5, v102
    dd 0xbf880f9f    ; 072ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000504a    ; 072f0: ds_store_b64 v74, v[80:81] offset:48
    dd 0x8c7e027e    ; 072f8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 072fc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07300: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3694b4ff, 0x00002000    ; 07304: v_and_b32_e32 v74, 0x2000, v90
    dd 0xbe82007e    ; 0730c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07310: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 07314: v_cmpx_ne_u32_e32 0, v74
    dd 0xbfa50010    ; 07318: s_cbranch_execz 16
    dd 0xd72c004a, 0x02001f4e    ; 0731c: v_mul_lo_u32 v74, v78, s15
    dd 0x4aa0ba81    ; 07324: v_add_nc_u32_e32 v80, 1, v93
    dd 0xbf870122    ; 07328: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647004f, 0x0214314a    ; 0732c: v_add_lshl_u32 v79, v74, s24, 5
    dd 0x7e94034b    ; 07334: v_mov_b32_e32 v74, v75
    dd 0xd658004b, 0x0206cd4f    ; 07338: v_or3_b32 v75, v79, v102, 1
    dd 0xbf870004    ; 07340: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x005d0150, 0x5d00004f    ; 07344: v_dual_lshlrev_b32 v79, 3, v93 :: v_dual_mov_b32 v93, v80
    dd 0xbf880f9f    ; 07350: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004a4f    ; 07354: ds_store_b64 v79, v[74:75] offset:48
    dd 0x8c7e027e    ; 0735c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07360: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3694b4ff, 0x00004000    ; 07364: v_and_b32_e32 v74, 0x4000, v90
    dd 0xbe82007e    ; 0736c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07370: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 07374: v_cmpx_ne_u32_e32 0, v74
    dd 0xbfa50010    ; 07378: s_cbranch_execz 16
    dd 0xd72c004a, 0x02001f4e    ; 0737c: v_mul_lo_u32 v74, v78, s15
    dd 0x4a9eba81    ; 07384: v_add_nc_u32_e32 v79, 1, v93
    dd 0xbf8701a2    ; 07388: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647004b, 0x0214314a    ; 0738c: v_add_lshl_u32 v75, v74, s24, 5
    dd 0xcf21114c, 0x00000083, 0x4c005d4a    ; 07394: v_dual_mov_b32 v74, v76 :: v_dual_lshlrev_b32 v76, 3, v93
    dd 0x7eba034f    ; 073a0: v_mov_b32_e32 v93, v79
    dd 0xbf870003    ; 073a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658004b, 0x020acd4b    ; 073a8: v_or3_b32 v75, v75, v102, 2
    dd 0xbf880f9f    ; 073b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004a4c    ; 073b4: ds_store_b64 v76, v[74:75] offset:48
    dd 0x8c7e027e    ; 073bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 073c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3694b4ff, 0x00008000    ; 073c4: v_and_b32_e32 v74, 0x8000, v90
    dd 0xbe82007e    ; 073cc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 073d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 073d4: v_cmpx_ne_u32_e32 0, v74
    dd 0xbfa5000f    ; 073d8: s_cbranch_execz 15
    dd 0xd72c004a, 0x02001f4e    ; 073dc: v_mul_lo_u32 v74, v78, s15
    dd 0x4a98ba81    ; 073e4: v_add_nc_u32_e32 v76, 1, v93
    dd 0xbf8701a2    ; 073e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647004b, 0x0214314a    ; 073ec: v_add_lshl_u32 v75, v74, s24, 5
    dd 0xca22014d, 0x4a4cba83    ; 073f4: v_dual_mov_b32 v74, v77 :: v_dual_lshlrev_b32 v77, 3, v93
    dd 0x7eba034c    ; 073fc: v_mov_b32_e32 v93, v76
    dd 0xbf870003    ; 07400: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658004b, 0x020ecd4b    ; 07404: v_or3_b32 v75, v75, v102, 3
    dd 0xbf880f9f    ; 0740c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004a4d    ; 07410: ds_store_b64 v77, v[74:75] offset:48
    dd 0x8c7e027e    ; 07418: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0741c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e2a    ; 07420: s_and_b32 s2, s42, exec_lo
    dd 0xbfa2037d    ; 07424: s_cbranch_scc1 893
    dd 0x8b027e29    ; 07428: s_and_b32 s2, s41, exec_lo
    dd 0xbfa103da    ; 0742c: s_cbranch_scc0 986
    dd 0xbfc00001    ; 07430: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 07434: s_wait_alu depctr_vm_vsrc(0)
    dd 0x368cb4ff, 0x00100000    ; 07438: v_and_b32_e32 v70, 0x100000, v90
    dd 0xbe82007e    ; 07440: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07444: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8c80    ; 07448: v_cmpx_ne_u32_e32 0, v70
    dd 0xbfa5000e    ; 0744c: s_cbranch_execz 14
    dd 0xd6350047, 0x00601f75    ; 07450: v_mad_u32 v71, v117, s15, s24
    dd 0xbfc00000    ; 07458: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d0142, 0x46000048    ; 0745c: v_dual_add_nc_u32 v72, 1, v93 :: v_dual_mov_b32 v70, v66
    dd 0xbf870191    ; 07468: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220148, 0x5d42ba83    ; 0746c: v_dual_mov_b32 v93, v72 :: v_dual_lshlrev_b32 v66, 3, v93
    dd 0xd6560047, 0x05990b47    ; 07474: v_lshl_or_b32 v71, v71, 5, v102
    dd 0xbf880f9f    ; 0747c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004642    ; 07480: ds_store_b64 v66, v[70:71] offset:48
    dd 0x8c7e027e    ; 07488: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 0748c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07490: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3684b4ff, 0x00200000    ; 07494: v_and_b32_e32 v66, 0x200000, v90
    dd 0xbe82007e    ; 0749c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 074a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 074a4: v_cmpx_ne_u32_e32 0, v66
    dd 0xbfa5000f    ; 074a8: s_cbranch_execz 15
    dd 0xd72c0042, 0x02001f75    ; 074ac: v_mul_lo_u32 v66, v117, s15
    dd 0x4a8eba81    ; 074b4: v_add_nc_u32_e32 v71, 1, v93
    dd 0xbf870122    ; 074b8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470046, 0x02143142    ; 074bc: v_add_lshl_u32 v70, v66, s24, 5
    dd 0x7e840343    ; 074c4: v_mov_b32_e32 v66, v67
    dd 0xd6580043, 0x0206cd46    ; 074c8: v_or3_b32 v67, v70, v102, 1
    dd 0xbf870004    ; 074d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220147, 0x5d46ba83    ; 074d4: v_dual_mov_b32 v93, v71 :: v_dual_lshlrev_b32 v70, 3, v93
    dd 0xbf880f9f    ; 074dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004246    ; 074e0: ds_store_b64 v70, v[66:67] offset:48
    dd 0x8c7e027e    ; 074e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 074ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3684b4ff, 0x00400000    ; 074f0: v_and_b32_e32 v66, 0x400000, v90
    dd 0xbe82007e    ; 074f8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 074fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 07500: v_cmpx_ne_u32_e32 0, v66
    dd 0xbfa50010    ; 07504: s_cbranch_execz 16
    dd 0xd72c0042, 0x02001f75    ; 07508: v_mul_lo_u32 v66, v117, s15
    dd 0x4a8cba81    ; 07510: v_add_nc_u32_e32 v70, 1, v93
    dd 0xbf8701a2    ; 07514: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470043, 0x02143142    ; 07518: v_add_lshl_u32 v67, v66, s24, 5
    dd 0xcf211144, 0x00000083, 0x44005d42    ; 07520: v_dual_mov_b32 v66, v68 :: v_dual_lshlrev_b32 v68, 3, v93
    dd 0x7eba0346    ; 0752c: v_mov_b32_e32 v93, v70
    dd 0xbf870003    ; 07530: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580043, 0x020acd43    ; 07534: v_or3_b32 v67, v67, v102, 2
    dd 0xbf880f9f    ; 0753c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004244    ; 07540: ds_store_b64 v68, v[66:67] offset:48
    dd 0x8c7e027e    ; 07548: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0754c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3684b4ff, 0x00800000    ; 07550: v_and_b32_e32 v66, 0x800000, v90
    dd 0xbe82007e    ; 07558: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0755c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 07560: v_cmpx_ne_u32_e32 0, v66
    dd 0xbfa5000f    ; 07564: s_cbranch_execz 15
    dd 0xd72c0042, 0x02001f75    ; 07568: v_mul_lo_u32 v66, v117, s15
    dd 0x4a88ba81    ; 07570: v_add_nc_u32_e32 v68, 1, v93
    dd 0xbf8701a2    ; 07574: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470043, 0x02143142    ; 07578: v_add_lshl_u32 v67, v66, s24, 5
    dd 0xca220145, 0x4244ba83    ; 07580: v_dual_mov_b32 v66, v69 :: v_dual_lshlrev_b32 v69, 3, v93
    dd 0x7eba0344    ; 07588: v_mov_b32_e32 v93, v68
    dd 0xbf870003    ; 0758c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580043, 0x020ecd43    ; 07590: v_or3_b32 v67, v67, v102, 3
    dd 0xbf880f9f    ; 07598: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004245    ; 0759c: ds_store_b64 v69, v[66:67] offset:48
    dd 0x8c7e027e    ; 075a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 075a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e27    ; 075ac: s_and_b32 s2, s39, exec_lo
    dd 0xbfa2037b    ; 075b0: s_cbranch_scc1 891
    dd 0x8b027e26    ; 075b4: s_and_b32 s2, s38, exec_lo
    dd 0xbfa103d8    ; 075b8: s_cbranch_scc0 984
    dd 0xbfc00001    ; 075bc: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 075c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x367cb4ff, 0x10000000    ; 075c4: v_and_b32_e32 v62, 0x10000000, v90
    dd 0xbf870001    ; 075cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a7c80    ; 075d0: v_cmp_ne_u32_e32 vcc_lo, 0, v62
    dd 0x387c02ff, 0x000000e0    ; 075d4: v_or_b32_e32 v62, 0xe0, v1
    dd 0xbe82206a    ; 075dc: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 075e0: s_cbranch_execz 15
    dd 0xbf8700b1    ; 075e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd635003f, 0x00601f3e    ; 075e8: v_mad_u32 v63, v62, s15, s24
    dd 0xbfc00000    ; 075f0: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d013a, 0x40000042    ; 075f4: v_dual_add_nc_u32 v66, 1, v93 :: v_dual_mov_b32 v64, v58
    dd 0xca220142, 0x5d3aba83    ; 07600: v_dual_mov_b32 v93, v66 :: v_dual_lshlrev_b32 v58, 3, v93
    dd 0xbf870003    ; 07608: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560041, 0x05990b3f    ; 0760c: v_lshl_or_b32 v65, v63, 5, v102
    dd 0xbf880f9f    ; 07614: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000403a    ; 07618: ds_store_b64 v58, v[64:65] offset:48
    dd 0x8c7e027e    ; 07620: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 07624: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07628: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3674b4ff, 0x20000000    ; 0762c: v_and_b32_e32 v58, 0x20000000, v90
    dd 0xbe82007e    ; 07634: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07638: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7480    ; 0763c: v_cmpx_ne_u32_e32 0, v58
    dd 0xbfa50010    ; 07640: s_cbranch_execz 16
    dd 0xd72c003a, 0x02001f3e    ; 07644: v_mul_lo_u32 v58, v62, s15
    dd 0x4a80ba81    ; 0764c: v_add_nc_u32_e32 v64, 1, v93
    dd 0xbf870122    ; 07650: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647003f, 0x0214313a    ; 07654: v_add_lshl_u32 v63, v58, s24, 5
    dd 0x7e74033b    ; 0765c: v_mov_b32_e32 v58, v59
    dd 0xd658003b, 0x0206cd3f    ; 07660: v_or3_b32 v59, v63, v102, 1
    dd 0xbf870004    ; 07668: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x005d0140, 0x5d00003f    ; 0766c: v_dual_lshlrev_b32 v63, 3, v93 :: v_dual_mov_b32 v93, v64
    dd 0xbf880f9f    ; 07678: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003a3f    ; 0767c: ds_store_b64 v63, v[58:59] offset:48
    dd 0x8c7e027e    ; 07684: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07688: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3674b4f4    ; 0768c: v_and_b32_e32 v58, 2.0, v90
    dd 0xbe82007e    ; 07690: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07694: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7480    ; 07698: v_cmpx_ne_u32_e32 0, v58
    dd 0xbfa50010    ; 0769c: s_cbranch_execz 16
    dd 0xd72c003a, 0x02001f3e    ; 076a0: v_mul_lo_u32 v58, v62, s15
    dd 0x4a7eba81    ; 076a8: v_add_nc_u32_e32 v63, 1, v93
    dd 0xbf8701a2    ; 076ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647003b, 0x0214313a    ; 076b0: v_add_lshl_u32 v59, v58, s24, 5
    dd 0xcf21113c, 0x00000083, 0x3c005d3a    ; 076b8: v_dual_mov_b32 v58, v60 :: v_dual_lshlrev_b32 v60, 3, v93
    dd 0x7eba033f    ; 076c4: v_mov_b32_e32 v93, v63
    dd 0xbf870003    ; 076c8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x020acd3b    ; 076cc: v_or3_b32 v59, v59, v102, 2
    dd 0xbf880f9f    ; 076d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003a3c    ; 076d8: ds_store_b64 v60, v[58:59] offset:48
    dd 0x8c7e027e    ; 076e0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 076e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3674b4ff, 0x80000000    ; 076e8: v_and_b32_e32 v58, 0x80000000, v90
    dd 0xbe82007e    ; 076f0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 076f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7480    ; 076f8: v_cmpx_ne_u32_e32 0, v58
    dd 0xbfa5000f    ; 076fc: s_cbranch_execz 15
    dd 0xd72c003a, 0x02001f3e    ; 07700: v_mul_lo_u32 v58, v62, s15
    dd 0x4a78ba81    ; 07708: v_add_nc_u32_e32 v60, 1, v93
    dd 0xbf8701a2    ; 0770c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647003b, 0x0214313a    ; 07710: v_add_lshl_u32 v59, v58, s24, 5
    dd 0xca22013d, 0x3a3cba83    ; 07718: v_dual_mov_b32 v58, v61 :: v_dual_lshlrev_b32 v61, 3, v93
    dd 0x7eba033c    ; 07720: v_mov_b32_e32 v93, v60
    dd 0xbf870003    ; 07724: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x020ecd3b    ; 07728: v_or3_b32 v59, v59, v102, 3
    dd 0xbf880f9f    ; 07730: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003a3d    ; 07734: ds_store_b64 v61, v[58:59] offset:48
    dd 0x8c7e027e    ; 0773c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07740: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e25    ; 07744: s_and_b32 s2, s37, exec_lo
    dd 0xbfa20376    ; 07748: s_cbranch_scc1 886
    dd 0x8b027e24    ; 0774c: s_and_b32 s2, s36, exec_lo
    dd 0xbfa103cf    ; 07750: s_cbranch_scc0 975
    dd 0xbfc00001    ; 07754: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 07758: s_wait_alu depctr_vm_vsrc(0)
    dd 0x366cb690    ; 0775c: v_and_b32_e32 v54, 16, v91
    dd 0xbe82007e    ; 07760: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07764: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6c80    ; 07768: v_cmpx_ne_u32_e32 0, v54
    dd 0xbfa5000e    ; 0776c: s_cbranch_execz 14
    dd 0xd6350037, 0x00601f74    ; 07770: v_mad_u32 v55, v116, s15, s24
    dd 0xbfc00000    ; 07778: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d0132, 0x36000038    ; 0777c: v_dual_add_nc_u32 v56, 1, v93 :: v_dual_mov_b32 v54, v50
    dd 0xbf870191    ; 07788: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220138, 0x5d32ba83    ; 0778c: v_dual_mov_b32 v93, v56 :: v_dual_lshlrev_b32 v50, 3, v93
    dd 0xd6560037, 0x05990b37    ; 07794: v_lshl_or_b32 v55, v55, 5, v102
    dd 0xbf880f9f    ; 0779c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003632    ; 077a0: ds_store_b64 v50, v[54:55] offset:48
    dd 0x8c7e027e    ; 077a8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 077ac: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 077b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3664b6a0    ; 077b4: v_and_b32_e32 v50, 32, v91
    dd 0xbe82007e    ; 077b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 077bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 077c0: v_cmpx_ne_u32_e32 0, v50
    dd 0xbfa5000f    ; 077c4: s_cbranch_execz 15
    dd 0xd72c0032, 0x02001f74    ; 077c8: v_mul_lo_u32 v50, v116, s15
    dd 0x4a6eba81    ; 077d0: v_add_nc_u32_e32 v55, 1, v93
    dd 0xbf870122    ; 077d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470036, 0x02143132    ; 077d8: v_add_lshl_u32 v54, v50, s24, 5
    dd 0x7e640333    ; 077e0: v_mov_b32_e32 v50, v51
    dd 0xd6580033, 0x0206cd36    ; 077e4: v_or3_b32 v51, v54, v102, 1
    dd 0xbf870004    ; 077ec: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220137, 0x5d36ba83    ; 077f0: v_dual_mov_b32 v93, v55 :: v_dual_lshlrev_b32 v54, 3, v93
    dd 0xbf880f9f    ; 077f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003236    ; 077fc: ds_store_b64 v54, v[50:51] offset:48
    dd 0x8c7e027e    ; 07804: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07808: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3664b6c0    ; 0780c: v_and_b32_e32 v50, 64, v91
    dd 0xbe82007e    ; 07810: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07814: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 07818: v_cmpx_ne_u32_e32 0, v50
    dd 0xbfa50010    ; 0781c: s_cbranch_execz 16
    dd 0xd72c0032, 0x02001f74    ; 07820: v_mul_lo_u32 v50, v116, s15
    dd 0x4a6cba81    ; 07828: v_add_nc_u32_e32 v54, 1, v93
    dd 0xbf8701a2    ; 0782c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470033, 0x02143132    ; 07830: v_add_lshl_u32 v51, v50, s24, 5
    dd 0xcf211134, 0x00000083, 0x34005d32    ; 07838: v_dual_mov_b32 v50, v52 :: v_dual_lshlrev_b32 v52, 3, v93
    dd 0x7eba0336    ; 07844: v_mov_b32_e32 v93, v54
    dd 0xbf870003    ; 07848: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580033, 0x020acd33    ; 0784c: v_or3_b32 v51, v51, v102, 2
    dd 0xbf880f9f    ; 07854: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003234    ; 07858: ds_store_b64 v52, v[50:51] offset:48
    dd 0x8c7e027e    ; 07860: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07864: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3664b6ff, 0x00000080    ; 07868: v_and_b32_e32 v50, 0x80, v91
    dd 0xbe82007e    ; 07870: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07874: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 07878: v_cmpx_ne_u32_e32 0, v50
    dd 0xbfa5000f    ; 0787c: s_cbranch_execz 15
    dd 0xd72c0032, 0x02001f74    ; 07880: v_mul_lo_u32 v50, v116, s15
    dd 0x4a68ba81    ; 07888: v_add_nc_u32_e32 v52, 1, v93
    dd 0xbf8701a2    ; 0788c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470033, 0x02143132    ; 07890: v_add_lshl_u32 v51, v50, s24, 5
    dd 0xca220135, 0x3234ba83    ; 07898: v_dual_mov_b32 v50, v53 :: v_dual_lshlrev_b32 v53, 3, v93
    dd 0x7eba0334    ; 078a0: v_mov_b32_e32 v93, v52
    dd 0xbf870003    ; 078a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580033, 0x020ecd33    ; 078a8: v_or3_b32 v51, v51, v102, 3
    dd 0xbf880f9f    ; 078b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003235    ; 078b4: ds_store_b64 v53, v[50:51] offset:48
    dd 0x8c7e027e    ; 078bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 078c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e23    ; 078c4: s_and_b32 s2, s35, exec_lo
    dd 0xbfa20373    ; 078c8: s_cbranch_scc1 883
    dd 0x8b027e22    ; 078cc: s_and_b32 s2, s34, exec_lo
    dd 0xbfa103d0    ; 078d0: s_cbranch_scc0 976
    dd 0xbfc00001    ; 078d4: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 078d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365cb6ff, 0x00001000    ; 078dc: v_and_b32_e32 v46, 0x1000, v91
    dd 0xbf870001    ; 078e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a5c80    ; 078e8: v_cmp_ne_u32_e32 vcc_lo, 0, v46
    dd 0x385c02ff, 0x00000160    ; 078ec: v_or_b32_e32 v46, 0x160, v1
    dd 0xbe82206a    ; 078f4: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 078f8: s_cbranch_execz 15
    dd 0xbf8700b1    ; 078fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd635002f, 0x00601f2e    ; 07900: v_mad_u32 v47, v46, s15, s24
    dd 0xbfc00000    ; 07908: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d012a, 0x30000032    ; 0790c: v_dual_add_nc_u32 v50, 1, v93 :: v_dual_mov_b32 v48, v42
    dd 0xca220132, 0x5d2aba83    ; 07918: v_dual_mov_b32 v93, v50 :: v_dual_lshlrev_b32 v42, 3, v93
    dd 0xbf870003    ; 07920: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560031, 0x05990b2f    ; 07924: v_lshl_or_b32 v49, v47, 5, v102
    dd 0xbf880f9f    ; 0792c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000302a    ; 07930: ds_store_b64 v42, v[48:49] offset:48
    dd 0x8c7e027e    ; 07938: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 0793c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07940: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3654b6ff, 0x00002000    ; 07944: v_and_b32_e32 v42, 0x2000, v91
    dd 0xbe82007e    ; 0794c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07950: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 07954: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa50010    ; 07958: s_cbranch_execz 16
    dd 0xd72c002a, 0x02001f2e    ; 0795c: v_mul_lo_u32 v42, v46, s15
    dd 0x4a60ba81    ; 07964: v_add_nc_u32_e32 v48, 1, v93
    dd 0xbf870122    ; 07968: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647002f, 0x0214312a    ; 0796c: v_add_lshl_u32 v47, v42, s24, 5
    dd 0x7e54032b    ; 07974: v_mov_b32_e32 v42, v43
    dd 0xd658002b, 0x0206cd2f    ; 07978: v_or3_b32 v43, v47, v102, 1
    dd 0xbf870004    ; 07980: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x005d0130, 0x5d00002f    ; 07984: v_dual_lshlrev_b32 v47, 3, v93 :: v_dual_mov_b32 v93, v48
    dd 0xbf880f9f    ; 07990: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2f    ; 07994: ds_store_b64 v47, v[42:43] offset:48
    dd 0x8c7e027e    ; 0799c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 079a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3654b6ff, 0x00004000    ; 079a4: v_and_b32_e32 v42, 0x4000, v91
    dd 0xbe82007e    ; 079ac: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 079b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 079b4: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa50010    ; 079b8: s_cbranch_execz 16
    dd 0xd72c002a, 0x02001f2e    ; 079bc: v_mul_lo_u32 v42, v46, s15
    dd 0x4a5eba81    ; 079c4: v_add_nc_u32_e32 v47, 1, v93
    dd 0xbf8701a2    ; 079c8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002b, 0x0214312a    ; 079cc: v_add_lshl_u32 v43, v42, s24, 5
    dd 0xcf21112c, 0x00000083, 0x2c005d2a    ; 079d4: v_dual_mov_b32 v42, v44 :: v_dual_lshlrev_b32 v44, 3, v93
    dd 0x7eba032f    ; 079e0: v_mov_b32_e32 v93, v47
    dd 0xbf870003    ; 079e4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002b, 0x020acd2b    ; 079e8: v_or3_b32 v43, v43, v102, 2
    dd 0xbf880f9f    ; 079f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2c    ; 079f4: ds_store_b64 v44, v[42:43] offset:48
    dd 0x8c7e027e    ; 079fc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07a00: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3654b6ff, 0x00008000    ; 07a04: v_and_b32_e32 v42, 0x8000, v91
    dd 0xbe82007e    ; 07a0c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 07a14: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa5000f    ; 07a18: s_cbranch_execz 15
    dd 0xd72c002a, 0x02001f2e    ; 07a1c: v_mul_lo_u32 v42, v46, s15
    dd 0x4a58ba81    ; 07a24: v_add_nc_u32_e32 v44, 1, v93
    dd 0xbf8701a2    ; 07a28: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002b, 0x0214312a    ; 07a2c: v_add_lshl_u32 v43, v42, s24, 5
    dd 0xca22012d, 0x2a2cba83    ; 07a34: v_dual_mov_b32 v42, v45 :: v_dual_lshlrev_b32 v45, 3, v93
    dd 0x7eba032c    ; 07a3c: v_mov_b32_e32 v93, v44
    dd 0xbf870003    ; 07a40: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002b, 0x020ecd2b    ; 07a44: v_or3_b32 v43, v43, v102, 3
    dd 0xbf880f9f    ; 07a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2d    ; 07a50: ds_store_b64 v45, v[42:43] offset:48
    dd 0x8c7e027e    ; 07a58: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07a5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e21    ; 07a60: s_and_b32 s2, s33, exec_lo
    dd 0xbfa2036d    ; 07a64: s_cbranch_scc1 877
    dd 0x8b027e1f    ; 07a68: s_and_b32 s2, s31, exec_lo
    dd 0xbfa103ca    ; 07a6c: s_cbranch_scc0 970
    dd 0xbfc00001    ; 07a70: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 07a74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364cb6ff, 0x00100000    ; 07a78: v_and_b32_e32 v38, 0x100000, v91
    dd 0xbe82007e    ; 07a80: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07a84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 07a88: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000e    ; 07a8c: s_cbranch_execz 14
    dd 0xd6350027, 0x00601f73    ; 07a90: v_mad_u32 v39, v115, s15, s24
    dd 0xbfc00000    ; 07a98: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x005d0122, 0x26000028    ; 07a9c: v_dual_add_nc_u32 v40, 1, v93 :: v_dual_mov_b32 v38, v34
    dd 0xbf870191    ; 07aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220128, 0x5d22ba83    ; 07aac: v_dual_mov_b32 v93, v40 :: v_dual_lshlrev_b32 v34, 3, v93
    dd 0xd6560027, 0x05990b27    ; 07ab4: v_lshl_or_b32 v39, v39, 5, v102
    dd 0xbf880f9f    ; 07abc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002622    ; 07ac0: ds_store_b64 v34, v[38:39] offset:48
    dd 0x8c7e027e    ; 07ac8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 07acc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07ad0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3644b6ff, 0x00200000    ; 07ad4: v_and_b32_e32 v34, 0x200000, v91
    dd 0xbe82007e    ; 07adc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07ae0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 07ae4: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5000f    ; 07ae8: s_cbranch_execz 15
    dd 0xd72c0022, 0x02001f73    ; 07aec: v_mul_lo_u32 v34, v115, s15
    dd 0x4a4eba81    ; 07af4: v_add_nc_u32_e32 v39, 1, v93
    dd 0xbf870122    ; 07af8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470026, 0x02143122    ; 07afc: v_add_lshl_u32 v38, v34, s24, 5
    dd 0x7e440323    ; 07b04: v_mov_b32_e32 v34, v35
    dd 0xd6580023, 0x0206cd26    ; 07b08: v_or3_b32 v35, v38, v102, 1
    dd 0xbf870004    ; 07b10: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220127, 0x5d26ba83    ; 07b14: v_dual_mov_b32 v93, v39 :: v_dual_lshlrev_b32 v38, 3, v93
    dd 0xbf880f9f    ; 07b1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002226    ; 07b20: ds_store_b64 v38, v[34:35] offset:48
    dd 0x8c7e027e    ; 07b28: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07b2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3644b6ff, 0x00400000    ; 07b30: v_and_b32_e32 v34, 0x400000, v91
    dd 0xbe82007e    ; 07b38: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07b3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 07b40: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa50010    ; 07b44: s_cbranch_execz 16
    dd 0xd72c0022, 0x02001f73    ; 07b48: v_mul_lo_u32 v34, v115, s15
    dd 0x4a4cba81    ; 07b50: v_add_nc_u32_e32 v38, 1, v93
    dd 0xbf8701a2    ; 07b54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470023, 0x02143122    ; 07b58: v_add_lshl_u32 v35, v34, s24, 5
    dd 0xcf211124, 0x00000083, 0x24005d22    ; 07b60: v_dual_mov_b32 v34, v36 :: v_dual_lshlrev_b32 v36, 3, v93
    dd 0x7eba0326    ; 07b6c: v_mov_b32_e32 v93, v38
    dd 0xbf870003    ; 07b70: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580023, 0x020acd23    ; 07b74: v_or3_b32 v35, v35, v102, 2
    dd 0xbf880f9f    ; 07b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002224    ; 07b80: ds_store_b64 v36, v[34:35] offset:48
    dd 0x8c7e027e    ; 07b88: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07b8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3644b6ff, 0x00800000    ; 07b90: v_and_b32_e32 v34, 0x800000, v91
    dd 0xbe82007e    ; 07b98: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07b9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 07ba0: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5000f    ; 07ba4: s_cbranch_execz 15
    dd 0xd72c0022, 0x02001f73    ; 07ba8: v_mul_lo_u32 v34, v115, s15
    dd 0x4a48ba81    ; 07bb0: v_add_nc_u32_e32 v36, 1, v93
    dd 0xbf8701a2    ; 07bb4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470023, 0x02143122    ; 07bb8: v_add_lshl_u32 v35, v34, s24, 5
    dd 0xca220125, 0x2224ba83    ; 07bc0: v_dual_mov_b32 v34, v37 :: v_dual_lshlrev_b32 v37, 3, v93
    dd 0x7eba0324    ; 07bc8: v_mov_b32_e32 v93, v36
    dd 0xbf870003    ; 07bcc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580023, 0x020ecd23    ; 07bd0: v_or3_b32 v35, v35, v102, 3
    dd 0xbf880f9f    ; 07bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002225    ; 07bdc: ds_store_b64 v37, v[34:35] offset:48
    dd 0x8c7e027e    ; 07be4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07be8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010022, 0x0005015c    ; 07bec: v_cndmask_b32_e64 v34, v92, 0, s1
    dd 0x8b027e1e    ; 07bf4: s_and_b32 s2, s30, exec_lo
    dd 0xbfa2036c    ; 07bf8: s_cbranch_scc1 876
    dd 0x8b027e1d    ; 07bfc: s_and_b32 s2, s29, exec_lo
    dd 0xbfa103c9    ; 07c00: s_cbranch_scc0 969
    dd 0xbf88ff83    ; 07c04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363cb6ff, 0x10000000    ; 07c08: v_and_b32_e32 v30, 0x10000000, v91
    dd 0xbf870001    ; 07c10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a3c80    ; 07c14: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0x383c02ff, 0x000001e0    ; 07c18: v_or_b32_e32 v30, 0x1e0, v1
    dd 0xbe82206a    ; 07c20: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000d    ; 07c24: s_cbranch_execz 13
    dd 0xbf8700a1    ; 07c28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd635001f, 0x00601f1e    ; 07c2c: v_mad_u32 v31, v30, s15, s24
    dd 0xca20011a, 0x2022ba81    ; 07c34: v_dual_mov_b32 v32, v26 :: v_dual_add_nc_u32 v35, 1, v93
    dd 0xca220123, 0x5d1aba83    ; 07c3c: v_dual_mov_b32 v93, v35 :: v_dual_lshlrev_b32 v26, 3, v93
    dd 0xbf870003    ; 07c44: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560021, 0x05990b1f    ; 07c48: v_lshl_or_b32 v33, v31, 5, v102
    dd 0xbf880f9f    ; 07c50: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000201a    ; 07c54: ds_store_b64 v26, v[32:33] offset:48
    dd 0x8c7e027e    ; 07c5c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07c60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3634b6ff, 0x20000000    ; 07c64: v_and_b32_e32 v26, 0x20000000, v91
    dd 0xbe82007e    ; 07c6c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07c70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 07c74: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa50010    ; 07c78: s_cbranch_execz 16
    dd 0xd72c001a, 0x02001f1e    ; 07c7c: v_mul_lo_u32 v26, v30, s15
    dd 0x4a40ba81    ; 07c84: v_add_nc_u32_e32 v32, 1, v93
    dd 0xbf870122    ; 07c88: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647001f, 0x0214311a    ; 07c8c: v_add_lshl_u32 v31, v26, s24, 5
    dd 0x7e34031b    ; 07c94: v_mov_b32_e32 v26, v27
    dd 0xd658001b, 0x0206cd1f    ; 07c98: v_or3_b32 v27, v31, v102, 1
    dd 0xbf870004    ; 07ca0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x005d0120, 0x5d00001f    ; 07ca4: v_dual_lshlrev_b32 v31, 3, v93 :: v_dual_mov_b32 v93, v32
    dd 0xbf880f9f    ; 07cb0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1f    ; 07cb4: ds_store_b64 v31, v[26:27] offset:48
    dd 0x8c7e027e    ; 07cbc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07cc0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3634b6f4    ; 07cc4: v_and_b32_e32 v26, 2.0, v91
    dd 0xbe82007e    ; 07cc8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07ccc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 07cd0: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa50010    ; 07cd4: s_cbranch_execz 16
    dd 0xd72c001a, 0x02001f1e    ; 07cd8: v_mul_lo_u32 v26, v30, s15
    dd 0x4a3eba81    ; 07ce0: v_add_nc_u32_e32 v31, 1, v93
    dd 0xbf8701a2    ; 07ce4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001b, 0x0214311a    ; 07ce8: v_add_lshl_u32 v27, v26, s24, 5
    dd 0xcf21111c, 0x00000083, 0x1c005d1a    ; 07cf0: v_dual_mov_b32 v26, v28 :: v_dual_lshlrev_b32 v28, 3, v93
    dd 0x7eba031f    ; 07cfc: v_mov_b32_e32 v93, v31
    dd 0xbf870003    ; 07d00: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001b, 0x020acd1b    ; 07d04: v_or3_b32 v27, v27, v102, 2
    dd 0xbf880f9f    ; 07d0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1c    ; 07d10: ds_store_b64 v28, v[26:27] offset:48
    dd 0x8c7e027e    ; 07d18: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07d1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe82007e    ; 07d20: s_mov_b32 s2, exec_lo
    dd 0x7d88b680    ; 07d24: v_cmpx_gt_i32_e32 0, v91
    dd 0xbfa50010    ; 07d28: s_cbranch_execz 16
    dd 0xbf88ff83    ; 07d2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c001a, 0x02001f1e    ; 07d30: v_mul_lo_u32 v26, v30, s15
    dd 0x4a38ba81    ; 07d38: v_add_nc_u32_e32 v28, 1, v93
    dd 0xbf8701a2    ; 07d3c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001b, 0x0214311a    ; 07d40: v_add_lshl_u32 v27, v26, s24, 5
    dd 0xca22011d, 0x1a1cba83    ; 07d48: v_dual_mov_b32 v26, v29 :: v_dual_lshlrev_b32 v29, 3, v93
    dd 0x7eba031c    ; 07d50: v_mov_b32_e32 v93, v28
    dd 0xbf870003    ; 07d54: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001b, 0x020ecd1b    ; 07d58: v_or3_b32 v27, v27, v102, 3
    dd 0xbf880f9f    ; 07d60: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1d    ; 07d64: ds_store_b64 v29, v[26:27] offset:48
    dd 0x8c7e027e    ; 07d6c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07d70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1c    ; 07d74: s_and_b32 s2, s28, exec_lo
    dd 0xbfa2036d    ; 07d78: s_cbranch_scc1 877
    dd 0x8b027e1b    ; 07d7c: s_and_b32 s2, s27, exec_lo
    dd 0xbfa103c5    ; 07d80: s_cbranch_scc0 965
    dd 0xbf88ff83    ; 07d84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c4490    ; 07d88: v_and_b32_e32 v22, 16, v34
    dd 0xbe82007e    ; 07d8c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07d90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 07d94: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000d    ; 07d98: s_cbranch_execz 13
    dd 0xd6350017, 0x00601f72    ; 07d9c: v_mad_u32 v23, v114, s15, s24
    dd 0xcf408081, 0x005d0112, 0x16000018    ; 07da4: v_dual_add_nc_u32 v24, 1, v93 :: v_dual_mov_b32 v22, v18
    dd 0xbf870191    ; 07db0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220118, 0x5d12ba83    ; 07db4: v_dual_mov_b32 v93, v24 :: v_dual_lshlrev_b32 v18, 3, v93
    dd 0xd6560017, 0x05990b17    ; 07dbc: v_lshl_or_b32 v23, v23, 5, v102
    dd 0xbf880f9f    ; 07dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001612    ; 07dc8: ds_store_b64 v18, v[22:23] offset:48
    dd 0x8c7e027e    ; 07dd0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07dd4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362444a0    ; 07dd8: v_and_b32_e32 v18, 32, v34
    dd 0xbe82007e    ; 07ddc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07de0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 07de4: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa5000f    ; 07de8: s_cbranch_execz 15
    dd 0xd72c0012, 0x02001f72    ; 07dec: v_mul_lo_u32 v18, v114, s15
    dd 0x4a2eba81    ; 07df4: v_add_nc_u32_e32 v23, 1, v93
    dd 0xbf870122    ; 07df8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470016, 0x02143112    ; 07dfc: v_add_lshl_u32 v22, v18, s24, 5
    dd 0x7e240313    ; 07e04: v_mov_b32_e32 v18, v19
    dd 0xd6580013, 0x0206cd16    ; 07e08: v_or3_b32 v19, v22, v102, 1
    dd 0xbf870004    ; 07e10: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220117, 0x5d16ba83    ; 07e14: v_dual_mov_b32 v93, v23 :: v_dual_lshlrev_b32 v22, 3, v93
    dd 0xbf880f9f    ; 07e1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001216    ; 07e20: ds_store_b64 v22, v[18:19] offset:48
    dd 0x8c7e027e    ; 07e28: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07e2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362444c0    ; 07e30: v_and_b32_e32 v18, 64, v34
    dd 0xbe82007e    ; 07e34: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07e38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 07e3c: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa50010    ; 07e40: s_cbranch_execz 16
    dd 0xd72c0012, 0x02001f72    ; 07e44: v_mul_lo_u32 v18, v114, s15
    dd 0x4a2cba81    ; 07e4c: v_add_nc_u32_e32 v22, 1, v93
    dd 0xbf8701a2    ; 07e50: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470013, 0x02143112    ; 07e54: v_add_lshl_u32 v19, v18, s24, 5
    dd 0xcf211114, 0x00000083, 0x14005d12    ; 07e5c: v_dual_mov_b32 v18, v20 :: v_dual_lshlrev_b32 v20, 3, v93
    dd 0x7eba0316    ; 07e68: v_mov_b32_e32 v93, v22
    dd 0xbf870003    ; 07e6c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580013, 0x020acd13    ; 07e70: v_or3_b32 v19, v19, v102, 2
    dd 0xbf880f9f    ; 07e78: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001214    ; 07e7c: ds_store_b64 v20, v[18:19] offset:48
    dd 0x8c7e027e    ; 07e84: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07e88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362444ff, 0x00000080    ; 07e8c: v_and_b32_e32 v18, 0x80, v34
    dd 0xbe82007e    ; 07e94: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07e98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 07e9c: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa5000f    ; 07ea0: s_cbranch_execz 15
    dd 0xd72c0012, 0x02001f72    ; 07ea4: v_mul_lo_u32 v18, v114, s15
    dd 0x4a28ba81    ; 07eac: v_add_nc_u32_e32 v20, 1, v93
    dd 0xbf8701a2    ; 07eb0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470013, 0x02143112    ; 07eb4: v_add_lshl_u32 v19, v18, s24, 5
    dd 0xca220115, 0x1214ba83    ; 07ebc: v_dual_mov_b32 v18, v21 :: v_dual_lshlrev_b32 v21, 3, v93
    dd 0x7eba0314    ; 07ec4: v_mov_b32_e32 v93, v20
    dd 0xbf870003    ; 07ec8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580013, 0x020ecd13    ; 07ecc: v_or3_b32 v19, v19, v102, 3
    dd 0xbf880f9f    ; 07ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001215    ; 07ed8: ds_store_b64 v21, v[18:19] offset:48
    dd 0x8c7e027e    ; 07ee0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07ee4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1a    ; 07ee8: s_and_b32 s2, s26, exec_lo
    dd 0xbfa2036c    ; 07eec: s_cbranch_scc1 876
    dd 0x8b027e19    ; 07ef0: s_and_b32 s2, s25, exec_lo
    dd 0xbfa103c8    ; 07ef4: s_cbranch_scc0 968
    dd 0xbf88ff83    ; 07ef8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c44ff, 0x00001000    ; 07efc: v_and_b32_e32 v14, 0x1000, v34
    dd 0x380202ff, 0x00000260    ; 07f04: v_or_b32_e32 v1, 0x260, v1
    dd 0xbe82007e    ; 07f0c: s_mov_b32 s2, exec_lo
    dd 0xbf870002    ; 07f10: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7d9a1c80    ; 07f14: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000e    ; 07f18: s_cbranch_execz 14
    dd 0xbf8700a2    ; 07f1c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd635000f, 0x00601f01    ; 07f20: v_mad_u32 v15, v1, s15, s24
    dd 0xcf408081, 0x005d010a, 0x0e000010    ; 07f28: v_dual_add_nc_u32 v16, 1, v93 :: v_dual_mov_b32 v14, v10
    dd 0xca220110, 0x5d0aba83    ; 07f34: v_dual_mov_b32 v93, v16 :: v_dual_lshlrev_b32 v10, 3, v93
    dd 0xbf870003    ; 07f3c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd656000f, 0x05990b0f    ; 07f40: v_lshl_or_b32 v15, v15, 5, v102
    dd 0xbf880f9f    ; 07f48: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e0a    ; 07f4c: ds_store_b64 v10, v[14:15] offset:48
    dd 0x8c7e027e    ; 07f54: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07f58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361444ff, 0x00002000    ; 07f5c: v_and_b32_e32 v10, 0x2000, v34
    dd 0xbe82007e    ; 07f64: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07f68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 07f6c: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000f    ; 07f70: s_cbranch_execz 15
    dd 0xd72c000a, 0x02001f01    ; 07f74: v_mul_lo_u32 v10, v1, s15
    dd 0x4a1eba81    ; 07f7c: v_add_nc_u32_e32 v15, 1, v93
    dd 0xbf870122    ; 07f80: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647000e, 0x0214310a    ; 07f84: v_add_lshl_u32 v14, v10, s24, 5
    dd 0x7e14030b    ; 07f8c: v_mov_b32_e32 v10, v11
    dd 0xd658000b, 0x0206cd0e    ; 07f90: v_or3_b32 v11, v14, v102, 1
    dd 0xbf870004    ; 07f98: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22010f, 0x5d0eba83    ; 07f9c: v_dual_mov_b32 v93, v15 :: v_dual_lshlrev_b32 v14, 3, v93
    dd 0xbf880f9f    ; 07fa4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0e    ; 07fa8: ds_store_b64 v14, v[10:11] offset:48
    dd 0x8c7e027e    ; 07fb0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 07fb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361444ff, 0x00004000    ; 07fb8: v_and_b32_e32 v10, 0x4000, v34
    dd 0xbe82007e    ; 07fc0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 07fc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 07fc8: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa50010    ; 07fcc: s_cbranch_execz 16
    dd 0xd72c000a, 0x02001f01    ; 07fd0: v_mul_lo_u32 v10, v1, s15
    dd 0x4a1cba81    ; 07fd8: v_add_nc_u32_e32 v14, 1, v93
    dd 0xbf8701a2    ; 07fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000b, 0x0214310a    ; 07fe0: v_add_lshl_u32 v11, v10, s24, 5
    dd 0xcf21110c, 0x00000083, 0x0c005d0a    ; 07fe8: v_dual_mov_b32 v10, v12 :: v_dual_lshlrev_b32 v12, 3, v93
    dd 0x7eba030e    ; 07ff4: v_mov_b32_e32 v93, v14
    dd 0xbf870003    ; 07ff8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000b, 0x020acd0b    ; 07ffc: v_or3_b32 v11, v11, v102, 2
    dd 0xbf880f9f    ; 08004: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0c    ; 08008: ds_store_b64 v12, v[10:11] offset:48
    dd 0x8c7e027e    ; 08010: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08014: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361444ff, 0x00008000    ; 08018: v_and_b32_e32 v10, 0x8000, v34
    dd 0xbe82007e    ; 08020: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08024: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 08028: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa50011    ; 0802c: s_cbranch_execz 17
    dd 0xd72c0001, 0x02001f01    ; 08030: v_mul_lo_u32 v1, v1, s15
    dd 0xcf408081, 0x005d010d, 0x0a00000c    ; 08038: v_dual_add_nc_u32 v12, 1, v93 :: v_dual_mov_b32 v10, v13
    dd 0xbf870092    ; 08044: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 08048: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd658000b, 0x020ecd01    ; 08050: v_or3_b32 v11, v1, v102, 3
    dd 0xbf870003    ; 08058: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf448083, 0x005d010c, 0x5d000001    ; 0805c: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v12
    dd 0xbf880f9f    ; 08068: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a01    ; 0806c: ds_store_b64 v1, v[10:11] offset:48
    dd 0x8c7e027e    ; 08074: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e17    ; 0807c: s_and_b32 s2, s23, exec_lo
    dd 0xbfa20367    ; 08080: s_cbranch_scc1 871
    dd 0x8b027e16    ; 08084: s_and_b32 s2, s22, exec_lo
    dd 0xbfa203c9    ; 08088: s_cbranch_scc1 969
    dd 0xbfa00424    ; 0808c: s_branch 1060
    dd 0x8b027e2c    ; 08090: s_and_b32 s2, s44, exec_lo
    dd 0xbfa1fc7d    ; 08094: s_cbranch_scc0 64637
    dd 0xbfc00000    ; 08098: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0809c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36a4b4ff, 0x00000100    ; 080a0: v_and_b32_e32 v82, 0x100, v90
    dd 0xbe82007e    ; 080a8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 080ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9aa480    ; 080b0: v_cmpx_ne_u32_e32 0, v82
    dd 0xbfa5000d    ; 080b4: s_cbranch_execz 13
    dd 0xd6350053, 0x00601f70    ; 080b8: v_mad_u32 v83, v112, s15, s24
    dd 0xcf408081, 0x005d014e, 0x52000054    ; 080c0: v_dual_add_nc_u32 v84, 1, v93 :: v_dual_mov_b32 v82, v78
    dd 0xbf870191    ; 080cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220154, 0x5d4eba83    ; 080d0: v_dual_mov_b32 v93, v84 :: v_dual_lshlrev_b32 v78, 3, v93
    dd 0xd6560053, 0x05990b53    ; 080d8: v_lshl_or_b32 v83, v83, 5, v102
    dd 0xbf880f9f    ; 080e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000524e    ; 080e4: ds_store_b64 v78, v[82:83] offset:48
    dd 0x8c7e027e    ; 080ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 080f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x369cb4ff, 0x00000200    ; 080f4: v_and_b32_e32 v78, 0x200, v90
    dd 0xbe82007e    ; 080fc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08100: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9c80    ; 08104: v_cmpx_ne_u32_e32 0, v78
    dd 0xbfa5000f    ; 08108: s_cbranch_execz 15
    dd 0xd72c004e, 0x02001f70    ; 0810c: v_mul_lo_u32 v78, v112, s15
    dd 0x4aa6ba81    ; 08114: v_add_nc_u32_e32 v83, 1, v93
    dd 0xbf870122    ; 08118: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470052, 0x0214314e    ; 0811c: v_add_lshl_u32 v82, v78, s24, 5
    dd 0x7e9c034f    ; 08124: v_mov_b32_e32 v78, v79
    dd 0xd658004f, 0x0206cd52    ; 08128: v_or3_b32 v79, v82, v102, 1
    dd 0xbf870004    ; 08130: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220153, 0x5d52ba83    ; 08134: v_dual_mov_b32 v93, v83 :: v_dual_lshlrev_b32 v82, 3, v93
    dd 0xbf880f9f    ; 0813c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004e52    ; 08140: ds_store_b64 v82, v[78:79] offset:48
    dd 0x8c7e027e    ; 08148: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0814c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x369cb4ff, 0x00000400    ; 08150: v_and_b32_e32 v78, 0x400, v90
    dd 0xbe82007e    ; 08158: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0815c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9c80    ; 08160: v_cmpx_ne_u32_e32 0, v78
    dd 0xbfa50010    ; 08164: s_cbranch_execz 16
    dd 0xd72c004e, 0x02001f70    ; 08168: v_mul_lo_u32 v78, v112, s15
    dd 0x4aa4ba81    ; 08170: v_add_nc_u32_e32 v82, 1, v93
    dd 0xbf8701a2    ; 08174: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647004f, 0x0214314e    ; 08178: v_add_lshl_u32 v79, v78, s24, 5
    dd 0xcf211150, 0x00000083, 0x50005d4e    ; 08180: v_dual_mov_b32 v78, v80 :: v_dual_lshlrev_b32 v80, 3, v93
    dd 0x7eba0352    ; 0818c: v_mov_b32_e32 v93, v82
    dd 0xbf870003    ; 08190: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658004f, 0x020acd4f    ; 08194: v_or3_b32 v79, v79, v102, 2
    dd 0xbf880f9f    ; 0819c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004e50    ; 081a0: ds_store_b64 v80, v[78:79] offset:48
    dd 0x8c7e027e    ; 081a8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 081ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x369cb4ff, 0x00000800    ; 081b0: v_and_b32_e32 v78, 0x800, v90
    dd 0xbe82007e    ; 081b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 081bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9c80    ; 081c0: v_cmpx_ne_u32_e32 0, v78
    dd 0xbfa5000f    ; 081c4: s_cbranch_execz 15
    dd 0xd72c004e, 0x02001f70    ; 081c8: v_mul_lo_u32 v78, v112, s15
    dd 0x4aa0ba81    ; 081d0: v_add_nc_u32_e32 v80, 1, v93
    dd 0xbf8701a2    ; 081d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647004f, 0x0214314e    ; 081d8: v_add_lshl_u32 v79, v78, s24, 5
    dd 0xca220151, 0x4e50ba83    ; 081e0: v_dual_mov_b32 v78, v81 :: v_dual_lshlrev_b32 v81, 3, v93
    dd 0x7eba0350    ; 081e8: v_mov_b32_e32 v93, v80
    dd 0xbf870003    ; 081ec: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658004f, 0x020ecd4f    ; 081f0: v_or3_b32 v79, v79, v102, 3
    dd 0xbf880f9f    ; 081f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004e51    ; 081fc: ds_store_b64 v81, v[78:79] offset:48
    dd 0x8c7e027e    ; 08204: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08208: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e2b    ; 0820c: s_and_b32 s2, s43, exec_lo
    dd 0xbfa2fc20    ; 08210: s_cbranch_scc1 64544
    dd 0x8b027e2a    ; 08214: s_and_b32 s2, s42, exec_lo
    dd 0xbfa1fc83    ; 08218: s_cbranch_scc0 64643
    dd 0xbfc00000    ; 0821c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 08220: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3694b4ff, 0x00010000    ; 08224: v_and_b32_e32 v74, 0x10000, v90
    dd 0xbe82007e    ; 0822c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08230: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 08234: v_cmpx_ne_u32_e32 0, v74
    dd 0xbfa5000d    ; 08238: s_cbranch_execz 13
    dd 0xd635004b, 0x00601f6f    ; 0823c: v_mad_u32 v75, v111, s15, s24
    dd 0xcf408081, 0x005d0146, 0x4a00004c    ; 08244: v_dual_add_nc_u32 v76, 1, v93 :: v_dual_mov_b32 v74, v70
    dd 0xbf870191    ; 08250: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22014c, 0x5d46ba83    ; 08254: v_dual_mov_b32 v93, v76 :: v_dual_lshlrev_b32 v70, 3, v93
    dd 0xd656004b, 0x05990b4b    ; 0825c: v_lshl_or_b32 v75, v75, 5, v102
    dd 0xbf880f9f    ; 08264: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004a46    ; 08268: ds_store_b64 v70, v[74:75] offset:48
    dd 0x8c7e027e    ; 08270: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08274: s_wait_alu depctr_vm_vsrc(0)
    dd 0x368cb4ff, 0x00020000    ; 08278: v_and_b32_e32 v70, 0x20000, v90
    dd 0xbe82007e    ; 08280: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08284: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8c80    ; 08288: v_cmpx_ne_u32_e32 0, v70
    dd 0xbfa5000f    ; 0828c: s_cbranch_execz 15
    dd 0xd72c0046, 0x02001f6f    ; 08290: v_mul_lo_u32 v70, v111, s15
    dd 0x4a96ba81    ; 08298: v_add_nc_u32_e32 v75, 1, v93
    dd 0xbf870122    ; 0829c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647004a, 0x02143146    ; 082a0: v_add_lshl_u32 v74, v70, s24, 5
    dd 0x7e8c0347    ; 082a8: v_mov_b32_e32 v70, v71
    dd 0xd6580047, 0x0206cd4a    ; 082ac: v_or3_b32 v71, v74, v102, 1
    dd 0xbf870004    ; 082b4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22014b, 0x5d4aba83    ; 082b8: v_dual_mov_b32 v93, v75 :: v_dual_lshlrev_b32 v74, 3, v93
    dd 0xbf880f9f    ; 082c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000464a    ; 082c4: ds_store_b64 v74, v[70:71] offset:48
    dd 0x8c7e027e    ; 082cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 082d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x368cb4ff, 0x00040000    ; 082d4: v_and_b32_e32 v70, 0x40000, v90
    dd 0xbe82007e    ; 082dc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 082e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8c80    ; 082e4: v_cmpx_ne_u32_e32 0, v70
    dd 0xbfa50010    ; 082e8: s_cbranch_execz 16
    dd 0xd72c0046, 0x02001f6f    ; 082ec: v_mul_lo_u32 v70, v111, s15
    dd 0x4a94ba81    ; 082f4: v_add_nc_u32_e32 v74, 1, v93
    dd 0xbf8701a2    ; 082f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470047, 0x02143146    ; 082fc: v_add_lshl_u32 v71, v70, s24, 5
    dd 0xcf211148, 0x00000083, 0x48005d46    ; 08304: v_dual_mov_b32 v70, v72 :: v_dual_lshlrev_b32 v72, 3, v93
    dd 0x7eba034a    ; 08310: v_mov_b32_e32 v93, v74
    dd 0xbf870003    ; 08314: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580047, 0x020acd47    ; 08318: v_or3_b32 v71, v71, v102, 2
    dd 0xbf880f9f    ; 08320: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004648    ; 08324: ds_store_b64 v72, v[70:71] offset:48
    dd 0x8c7e027e    ; 0832c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08330: s_wait_alu depctr_vm_vsrc(0)
    dd 0x368cb4ff, 0x00080000    ; 08334: v_and_b32_e32 v70, 0x80000, v90
    dd 0xbe82007e    ; 0833c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08340: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8c80    ; 08344: v_cmpx_ne_u32_e32 0, v70
    dd 0xbfa5000f    ; 08348: s_cbranch_execz 15
    dd 0xd72c0046, 0x02001f6f    ; 0834c: v_mul_lo_u32 v70, v111, s15
    dd 0x4a90ba81    ; 08354: v_add_nc_u32_e32 v72, 1, v93
    dd 0xbf8701a2    ; 08358: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470047, 0x02143146    ; 0835c: v_add_lshl_u32 v71, v70, s24, 5
    dd 0xca220149, 0x4648ba83    ; 08364: v_dual_mov_b32 v70, v73 :: v_dual_lshlrev_b32 v73, 3, v93
    dd 0x7eba0348    ; 0836c: v_mov_b32_e32 v93, v72
    dd 0xbf870003    ; 08370: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580047, 0x020ecd47    ; 08374: v_or3_b32 v71, v71, v102, 3
    dd 0xbf880f9f    ; 0837c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00004649    ; 08380: ds_store_b64 v73, v[70:71] offset:48
    dd 0x8c7e027e    ; 08388: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0838c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e29    ; 08390: s_and_b32 s2, s41, exec_lo
    dd 0xbfa2fc26    ; 08394: s_cbranch_scc1 64550
    dd 0x8b027e27    ; 08398: s_and_b32 s2, s39, exec_lo
    dd 0xbfa1fc85    ; 0839c: s_cbranch_scc0 64645
    dd 0xbfc00000    ; 083a0: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 083a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3684b4ff, 0x01000000    ; 083a8: v_and_b32_e32 v66, 0x1000000, v90
    dd 0xbe82007e    ; 083b0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 083b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 083b8: v_cmpx_ne_u32_e32 0, v66
    dd 0xbfa5000d    ; 083bc: s_cbranch_execz 13
    dd 0xd6350043, 0x00601f6e    ; 083c0: v_mad_u32 v67, v110, s15, s24
    dd 0xcf408081, 0x005d013e, 0x42000044    ; 083c8: v_dual_add_nc_u32 v68, 1, v93 :: v_dual_mov_b32 v66, v62
    dd 0xbf870191    ; 083d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220144, 0x5d3eba83    ; 083d8: v_dual_mov_b32 v93, v68 :: v_dual_lshlrev_b32 v62, 3, v93
    dd 0xd6560043, 0x05990b43    ; 083e0: v_lshl_or_b32 v67, v67, 5, v102
    dd 0xbf880f9f    ; 083e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000423e    ; 083ec: ds_store_b64 v62, v[66:67] offset:48
    dd 0x8c7e027e    ; 083f4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 083f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x367cb4ff, 0x02000000    ; 083fc: v_and_b32_e32 v62, 0x2000000, v90
    dd 0xbe82007e    ; 08404: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08408: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7c80    ; 0840c: v_cmpx_ne_u32_e32 0, v62
    dd 0xbfa5000f    ; 08410: s_cbranch_execz 15
    dd 0xd72c003e, 0x02001f6e    ; 08414: v_mul_lo_u32 v62, v110, s15
    dd 0x4a86ba81    ; 0841c: v_add_nc_u32_e32 v67, 1, v93
    dd 0xbf870122    ; 08420: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470042, 0x0214313e    ; 08424: v_add_lshl_u32 v66, v62, s24, 5
    dd 0x7e7c033f    ; 0842c: v_mov_b32_e32 v62, v63
    dd 0xd658003f, 0x0206cd42    ; 08430: v_or3_b32 v63, v66, v102, 1
    dd 0xbf870004    ; 08438: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220143, 0x5d42ba83    ; 0843c: v_dual_mov_b32 v93, v67 :: v_dual_lshlrev_b32 v66, 3, v93
    dd 0xbf880f9f    ; 08444: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003e42    ; 08448: ds_store_b64 v66, v[62:63] offset:48
    dd 0x8c7e027e    ; 08450: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08454: s_wait_alu depctr_vm_vsrc(0)
    dd 0x367cb4ff, 0x04000000    ; 08458: v_and_b32_e32 v62, 0x4000000, v90
    dd 0xbe82007e    ; 08460: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08464: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7c80    ; 08468: v_cmpx_ne_u32_e32 0, v62
    dd 0xbfa50010    ; 0846c: s_cbranch_execz 16
    dd 0xd72c003e, 0x02001f6e    ; 08470: v_mul_lo_u32 v62, v110, s15
    dd 0x4a84ba81    ; 08478: v_add_nc_u32_e32 v66, 1, v93
    dd 0xbf8701a2    ; 0847c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647003f, 0x0214313e    ; 08480: v_add_lshl_u32 v63, v62, s24, 5
    dd 0xcf211140, 0x00000083, 0x40005d3e    ; 08488: v_dual_mov_b32 v62, v64 :: v_dual_lshlrev_b32 v64, 3, v93
    dd 0x7eba0342    ; 08494: v_mov_b32_e32 v93, v66
    dd 0xbf870003    ; 08498: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003f, 0x020acd3f    ; 0849c: v_or3_b32 v63, v63, v102, 2
    dd 0xbf880f9f    ; 084a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003e40    ; 084a8: ds_store_b64 v64, v[62:63] offset:48
    dd 0x8c7e027e    ; 084b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 084b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x367cb4ff, 0x08000000    ; 084b8: v_and_b32_e32 v62, 0x8000000, v90
    dd 0xbe82007e    ; 084c0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 084c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7c80    ; 084c8: v_cmpx_ne_u32_e32 0, v62
    dd 0xbfa5000f    ; 084cc: s_cbranch_execz 15
    dd 0xd72c003e, 0x02001f6e    ; 084d0: v_mul_lo_u32 v62, v110, s15
    dd 0x4a80ba81    ; 084d8: v_add_nc_u32_e32 v64, 1, v93
    dd 0xbf8701a2    ; 084dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647003f, 0x0214313e    ; 084e0: v_add_lshl_u32 v63, v62, s24, 5
    dd 0xca220141, 0x3e40ba83    ; 084e8: v_dual_mov_b32 v62, v65 :: v_dual_lshlrev_b32 v65, 3, v93
    dd 0x7eba0340    ; 084f0: v_mov_b32_e32 v93, v64
    dd 0xbf870003    ; 084f4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003f, 0x020ecd3f    ; 084f8: v_or3_b32 v63, v63, v102, 3
    dd 0xbf880f9f    ; 08500: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003e41    ; 08504: ds_store_b64 v65, v[62:63] offset:48
    dd 0x8c7e027e    ; 0850c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08510: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e26    ; 08514: s_and_b32 s2, s38, exec_lo
    dd 0xbfa2fc28    ; 08518: s_cbranch_scc1 64552
    dd 0x8b027e25    ; 0851c: s_and_b32 s2, s37, exec_lo
    dd 0xbfa1fc8a    ; 08520: s_cbranch_scc0 64650
    dd 0xbfc00000    ; 08524: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 08528: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3674b681    ; 0852c: v_and_b32_e32 v58, 1, v91
    dd 0xbe82007e    ; 08530: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08534: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d947481    ; 08538: v_cmpx_eq_u32_e32 1, v58
    dd 0xbfa5000d    ; 0853c: s_cbranch_execz 13
    dd 0xd635003b, 0x00601f6d    ; 08540: v_mad_u32 v59, v109, s15, s24
    dd 0xcf408081, 0x005d0136, 0x3a00003c    ; 08548: v_dual_add_nc_u32 v60, 1, v93 :: v_dual_mov_b32 v58, v54
    dd 0xbf870191    ; 08554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22013c, 0x5d36ba83    ; 08558: v_dual_mov_b32 v93, v60 :: v_dual_lshlrev_b32 v54, 3, v93
    dd 0xd656003b, 0x05990b3b    ; 08560: v_lshl_or_b32 v59, v59, 5, v102
    dd 0xbf880f9f    ; 08568: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003a36    ; 0856c: ds_store_b64 v54, v[58:59] offset:48
    dd 0x8c7e027e    ; 08574: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x366cb682    ; 0857c: v_and_b32_e32 v54, 2, v91
    dd 0xbe82007e    ; 08580: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08584: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6c80    ; 08588: v_cmpx_ne_u32_e32 0, v54
    dd 0xbfa5000f    ; 0858c: s_cbranch_execz 15
    dd 0xd72c0036, 0x02001f6d    ; 08590: v_mul_lo_u32 v54, v109, s15
    dd 0x4a76ba81    ; 08598: v_add_nc_u32_e32 v59, 1, v93
    dd 0xbf870122    ; 0859c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647003a, 0x02143136    ; 085a0: v_add_lshl_u32 v58, v54, s24, 5
    dd 0x7e6c0337    ; 085a8: v_mov_b32_e32 v54, v55
    dd 0xd6580037, 0x0206cd3a    ; 085ac: v_or3_b32 v55, v58, v102, 1
    dd 0xbf870004    ; 085b4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22013b, 0x5d3aba83    ; 085b8: v_dual_mov_b32 v93, v59 :: v_dual_lshlrev_b32 v58, 3, v93
    dd 0xbf880f9f    ; 085c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000363a    ; 085c4: ds_store_b64 v58, v[54:55] offset:48
    dd 0x8c7e027e    ; 085cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 085d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x366cb684    ; 085d4: v_and_b32_e32 v54, 4, v91
    dd 0xbe82007e    ; 085d8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 085dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6c80    ; 085e0: v_cmpx_ne_u32_e32 0, v54
    dd 0xbfa50010    ; 085e4: s_cbranch_execz 16
    dd 0xd72c0036, 0x02001f6d    ; 085e8: v_mul_lo_u32 v54, v109, s15
    dd 0x4a74ba81    ; 085f0: v_add_nc_u32_e32 v58, 1, v93
    dd 0xbf8701a2    ; 085f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470037, 0x02143136    ; 085f8: v_add_lshl_u32 v55, v54, s24, 5
    dd 0xcf211138, 0x00000083, 0x38005d36    ; 08600: v_dual_mov_b32 v54, v56 :: v_dual_lshlrev_b32 v56, 3, v93
    dd 0x7eba033a    ; 0860c: v_mov_b32_e32 v93, v58
    dd 0xbf870003    ; 08610: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580037, 0x020acd37    ; 08614: v_or3_b32 v55, v55, v102, 2
    dd 0xbf880f9f    ; 0861c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003638    ; 08620: ds_store_b64 v56, v[54:55] offset:48
    dd 0x8c7e027e    ; 08628: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0862c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x366cb688    ; 08630: v_and_b32_e32 v54, 8, v91
    dd 0xbe82007e    ; 08634: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08638: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6c80    ; 0863c: v_cmpx_ne_u32_e32 0, v54
    dd 0xbfa5000f    ; 08640: s_cbranch_execz 15
    dd 0xd72c0036, 0x02001f6d    ; 08644: v_mul_lo_u32 v54, v109, s15
    dd 0x4a70ba81    ; 0864c: v_add_nc_u32_e32 v56, 1, v93
    dd 0xbf8701a2    ; 08650: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470037, 0x02143136    ; 08654: v_add_lshl_u32 v55, v54, s24, 5
    dd 0xca220139, 0x3638ba83    ; 0865c: v_dual_mov_b32 v54, v57 :: v_dual_lshlrev_b32 v57, 3, v93
    dd 0x7eba0338    ; 08664: v_mov_b32_e32 v93, v56
    dd 0xbf870003    ; 08668: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580037, 0x020ecd37    ; 0866c: v_or3_b32 v55, v55, v102, 3
    dd 0xbf880f9f    ; 08674: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003639    ; 08678: ds_store_b64 v57, v[54:55] offset:48
    dd 0x8c7e027e    ; 08680: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08684: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e24    ; 08688: s_and_b32 s2, s36, exec_lo
    dd 0xbfa2fc31    ; 0868c: s_cbranch_scc1 64561
    dd 0x8b027e23    ; 08690: s_and_b32 s2, s35, exec_lo
    dd 0xbfa1fc8d    ; 08694: s_cbranch_scc0 64653
    dd 0xbfc00000    ; 08698: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0869c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3664b6ff, 0x00000100    ; 086a0: v_and_b32_e32 v50, 0x100, v91
    dd 0xbe82007e    ; 086a8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 086ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 086b0: v_cmpx_ne_u32_e32 0, v50
    dd 0xbfa5000d    ; 086b4: s_cbranch_execz 13
    dd 0xd6350033, 0x00601f6c    ; 086b8: v_mad_u32 v51, v108, s15, s24
    dd 0xcf408081, 0x005d012e, 0x32000034    ; 086c0: v_dual_add_nc_u32 v52, 1, v93 :: v_dual_mov_b32 v50, v46
    dd 0xbf870191    ; 086cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220134, 0x5d2eba83    ; 086d0: v_dual_mov_b32 v93, v52 :: v_dual_lshlrev_b32 v46, 3, v93
    dd 0xd6560033, 0x05990b33    ; 086d8: v_lshl_or_b32 v51, v51, 5, v102
    dd 0xbf880f9f    ; 086e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000322e    ; 086e4: ds_store_b64 v46, v[50:51] offset:48
    dd 0x8c7e027e    ; 086ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 086f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365cb6ff, 0x00000200    ; 086f4: v_and_b32_e32 v46, 0x200, v91
    dd 0xbe82007e    ; 086fc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08700: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5c80    ; 08704: v_cmpx_ne_u32_e32 0, v46
    dd 0xbfa5000f    ; 08708: s_cbranch_execz 15
    dd 0xd72c002e, 0x02001f6c    ; 0870c: v_mul_lo_u32 v46, v108, s15
    dd 0x4a66ba81    ; 08714: v_add_nc_u32_e32 v51, 1, v93
    dd 0xbf870122    ; 08718: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470032, 0x0214312e    ; 0871c: v_add_lshl_u32 v50, v46, s24, 5
    dd 0x7e5c032f    ; 08724: v_mov_b32_e32 v46, v47
    dd 0xd658002f, 0x0206cd32    ; 08728: v_or3_b32 v47, v50, v102, 1
    dd 0xbf870004    ; 08730: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220133, 0x5d32ba83    ; 08734: v_dual_mov_b32 v93, v51 :: v_dual_lshlrev_b32 v50, 3, v93
    dd 0xbf880f9f    ; 0873c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002e32    ; 08740: ds_store_b64 v50, v[46:47] offset:48
    dd 0x8c7e027e    ; 08748: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0874c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365cb6ff, 0x00000400    ; 08750: v_and_b32_e32 v46, 0x400, v91
    dd 0xbe82007e    ; 08758: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0875c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5c80    ; 08760: v_cmpx_ne_u32_e32 0, v46
    dd 0xbfa50010    ; 08764: s_cbranch_execz 16
    dd 0xd72c002e, 0x02001f6c    ; 08768: v_mul_lo_u32 v46, v108, s15
    dd 0x4a64ba81    ; 08770: v_add_nc_u32_e32 v50, 1, v93
    dd 0xbf8701a2    ; 08774: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002f, 0x0214312e    ; 08778: v_add_lshl_u32 v47, v46, s24, 5
    dd 0xcf211130, 0x00000083, 0x30005d2e    ; 08780: v_dual_mov_b32 v46, v48 :: v_dual_lshlrev_b32 v48, 3, v93
    dd 0x7eba0332    ; 0878c: v_mov_b32_e32 v93, v50
    dd 0xbf870003    ; 08790: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002f, 0x020acd2f    ; 08794: v_or3_b32 v47, v47, v102, 2
    dd 0xbf880f9f    ; 0879c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002e30    ; 087a0: ds_store_b64 v48, v[46:47] offset:48
    dd 0x8c7e027e    ; 087a8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 087ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365cb6ff, 0x00000800    ; 087b0: v_and_b32_e32 v46, 0x800, v91
    dd 0xbe82007e    ; 087b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 087bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5c80    ; 087c0: v_cmpx_ne_u32_e32 0, v46
    dd 0xbfa5000f    ; 087c4: s_cbranch_execz 15
    dd 0xd72c002e, 0x02001f6c    ; 087c8: v_mul_lo_u32 v46, v108, s15
    dd 0x4a60ba81    ; 087d0: v_add_nc_u32_e32 v48, 1, v93
    dd 0xbf8701a2    ; 087d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002f, 0x0214312e    ; 087d8: v_add_lshl_u32 v47, v46, s24, 5
    dd 0xca220131, 0x2e30ba83    ; 087e0: v_dual_mov_b32 v46, v49 :: v_dual_lshlrev_b32 v49, 3, v93
    dd 0x7eba0330    ; 087e8: v_mov_b32_e32 v93, v48
    dd 0xbf870003    ; 087ec: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002f, 0x020ecd2f    ; 087f0: v_or3_b32 v47, v47, v102, 3
    dd 0xbf880f9f    ; 087f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002e31    ; 087fc: ds_store_b64 v49, v[46:47] offset:48
    dd 0x8c7e027e    ; 08804: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08808: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e22    ; 0880c: s_and_b32 s2, s34, exec_lo
    dd 0xbfa2fc30    ; 08810: s_cbranch_scc1 64560
    dd 0x8b027e21    ; 08814: s_and_b32 s2, s33, exec_lo
    dd 0xbfa1fc93    ; 08818: s_cbranch_scc0 64659
    dd 0xbfc00000    ; 0881c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 08820: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3654b6ff, 0x00010000    ; 08824: v_and_b32_e32 v42, 0x10000, v91
    dd 0xbe82007e    ; 0882c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08830: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 08834: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa5000d    ; 08838: s_cbranch_execz 13
    dd 0xd635002b, 0x00601f6b    ; 0883c: v_mad_u32 v43, v107, s15, s24
    dd 0xcf408081, 0x005d0126, 0x2a00002c    ; 08844: v_dual_add_nc_u32 v44, 1, v93 :: v_dual_mov_b32 v42, v38
    dd 0xbf870191    ; 08850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22012c, 0x5d26ba83    ; 08854: v_dual_mov_b32 v93, v44 :: v_dual_lshlrev_b32 v38, 3, v93
    dd 0xd656002b, 0x05990b2b    ; 0885c: v_lshl_or_b32 v43, v43, 5, v102
    dd 0xbf880f9f    ; 08864: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a26    ; 08868: ds_store_b64 v38, v[42:43] offset:48
    dd 0x8c7e027e    ; 08870: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08874: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364cb6ff, 0x00020000    ; 08878: v_and_b32_e32 v38, 0x20000, v91
    dd 0xbe82007e    ; 08880: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08884: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 08888: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000f    ; 0888c: s_cbranch_execz 15
    dd 0xd72c0026, 0x02001f6b    ; 08890: v_mul_lo_u32 v38, v107, s15
    dd 0x4a56ba81    ; 08898: v_add_nc_u32_e32 v43, 1, v93
    dd 0xbf870122    ; 0889c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647002a, 0x02143126    ; 088a0: v_add_lshl_u32 v42, v38, s24, 5
    dd 0x7e4c0327    ; 088a8: v_mov_b32_e32 v38, v39
    dd 0xd6580027, 0x0206cd2a    ; 088ac: v_or3_b32 v39, v42, v102, 1
    dd 0xbf870004    ; 088b4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22012b, 0x5d2aba83    ; 088b8: v_dual_mov_b32 v93, v43 :: v_dual_lshlrev_b32 v42, 3, v93
    dd 0xbf880f9f    ; 088c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000262a    ; 088c4: ds_store_b64 v42, v[38:39] offset:48
    dd 0x8c7e027e    ; 088cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 088d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364cb6ff, 0x00040000    ; 088d4: v_and_b32_e32 v38, 0x40000, v91
    dd 0xbe82007e    ; 088dc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 088e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 088e4: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa50010    ; 088e8: s_cbranch_execz 16
    dd 0xd72c0026, 0x02001f6b    ; 088ec: v_mul_lo_u32 v38, v107, s15
    dd 0x4a54ba81    ; 088f4: v_add_nc_u32_e32 v42, 1, v93
    dd 0xbf8701a2    ; 088f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470027, 0x02143126    ; 088fc: v_add_lshl_u32 v39, v38, s24, 5
    dd 0xcf211128, 0x00000083, 0x28005d26    ; 08904: v_dual_mov_b32 v38, v40 :: v_dual_lshlrev_b32 v40, 3, v93
    dd 0x7eba032a    ; 08910: v_mov_b32_e32 v93, v42
    dd 0xbf870003    ; 08914: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580027, 0x020acd27    ; 08918: v_or3_b32 v39, v39, v102, 2
    dd 0xbf880f9f    ; 08920: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002628    ; 08924: ds_store_b64 v40, v[38:39] offset:48
    dd 0x8c7e027e    ; 0892c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08930: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364cb6ff, 0x00080000    ; 08934: v_and_b32_e32 v38, 0x80000, v91
    dd 0xbe82007e    ; 0893c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08940: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 08944: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000f    ; 08948: s_cbranch_execz 15
    dd 0xd72c0026, 0x02001f6b    ; 0894c: v_mul_lo_u32 v38, v107, s15
    dd 0x4a50ba81    ; 08954: v_add_nc_u32_e32 v40, 1, v93
    dd 0xbf8701a2    ; 08958: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470027, 0x02143126    ; 0895c: v_add_lshl_u32 v39, v38, s24, 5
    dd 0xca220129, 0x2628ba83    ; 08964: v_dual_mov_b32 v38, v41 :: v_dual_lshlrev_b32 v41, 3, v93
    dd 0x7eba0328    ; 0896c: v_mov_b32_e32 v93, v40
    dd 0xbf870003    ; 08970: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580027, 0x020ecd27    ; 08974: v_or3_b32 v39, v39, v102, 3
    dd 0xbf880f9f    ; 0897c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002629    ; 08980: ds_store_b64 v41, v[38:39] offset:48
    dd 0x8c7e027e    ; 08988: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0898c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1f    ; 08990: s_and_b32 s2, s31, exec_lo
    dd 0xbfa2fc36    ; 08994: s_cbranch_scc1 64566
    dd 0xbfc00000    ; 08998: s_wait_loadcnt 0x0
    dd 0xd5010022, 0x0005015c    ; 0899c: v_cndmask_b32_e64 v34, v92, 0, s1
    dd 0x8b027e1e    ; 089a4: s_and_b32 s2, s30, exec_lo
    dd 0xbfa1fc94    ; 089a8: s_cbranch_scc0 64660
    dd 0x3646b6ff, 0x01000000    ; 089ac: v_and_b32_e32 v35, 0x1000000, v91
    dd 0xbe82007e    ; 089b4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 089b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4680    ; 089bc: v_cmpx_ne_u32_e32 0, v35
    dd 0xbfa5000e    ; 089c0: s_cbranch_execz 14
    dd 0xd6350023, 0x00601f6a    ; 089c4: v_mad_u32 v35, v106, s15, s24
    dd 0xbf88ff83    ; 089cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408081, 0x005d011e, 0x24000026    ; 089d0: v_dual_add_nc_u32 v38, 1, v93 :: v_dual_mov_b32 v36, v30
    dd 0xbf870191    ; 089dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220126, 0x5d1eba83    ; 089e0: v_dual_mov_b32 v93, v38 :: v_dual_lshlrev_b32 v30, 3, v93
    dd 0xd6560025, 0x05990b23    ; 089e8: v_lshl_or_b32 v37, v35, 5, v102
    dd 0xbf880f9f    ; 089f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000241e    ; 089f4: ds_store_b64 v30, v[36:37] offset:48
    dd 0x8c7e027e    ; 089fc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08a00: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363cb6ff, 0x02000000    ; 08a04: v_and_b32_e32 v30, 0x2000000, v91
    dd 0xbe82007e    ; 08a0c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 08a14: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa50010    ; 08a18: s_cbranch_execz 16
    dd 0xd72c001e, 0x02001f6a    ; 08a1c: v_mul_lo_u32 v30, v106, s15
    dd 0x4a48ba81    ; 08a24: v_add_nc_u32_e32 v36, 1, v93
    dd 0xbf870122    ; 08a28: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470023, 0x0214311e    ; 08a2c: v_add_lshl_u32 v35, v30, s24, 5
    dd 0x7e3c031f    ; 08a34: v_mov_b32_e32 v30, v31
    dd 0xd658001f, 0x0206cd23    ; 08a38: v_or3_b32 v31, v35, v102, 1
    dd 0xbf870004    ; 08a40: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x005d0124, 0x5d000023    ; 08a44: v_dual_lshlrev_b32 v35, 3, v93 :: v_dual_mov_b32 v93, v36
    dd 0xbf880f9f    ; 08a50: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e23    ; 08a54: ds_store_b64 v35, v[30:31] offset:48
    dd 0x8c7e027e    ; 08a5c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08a60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363cb6ff, 0x04000000    ; 08a64: v_and_b32_e32 v30, 0x4000000, v91
    dd 0xbe82007e    ; 08a6c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08a70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 08a74: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa50010    ; 08a78: s_cbranch_execz 16
    dd 0xd72c001e, 0x02001f6a    ; 08a7c: v_mul_lo_u32 v30, v106, s15
    dd 0x4a46ba81    ; 08a84: v_add_nc_u32_e32 v35, 1, v93
    dd 0xbf8701a2    ; 08a88: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001f, 0x0214311e    ; 08a8c: v_add_lshl_u32 v31, v30, s24, 5
    dd 0xcf211120, 0x00000083, 0x20005d1e    ; 08a94: v_dual_mov_b32 v30, v32 :: v_dual_lshlrev_b32 v32, 3, v93
    dd 0x7eba0323    ; 08aa0: v_mov_b32_e32 v93, v35
    dd 0xbf870003    ; 08aa4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001f, 0x020acd1f    ; 08aa8: v_or3_b32 v31, v31, v102, 2
    dd 0xbf880f9f    ; 08ab0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e20    ; 08ab4: ds_store_b64 v32, v[30:31] offset:48
    dd 0x8c7e027e    ; 08abc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08ac0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363cb6ff, 0x08000000    ; 08ac4: v_and_b32_e32 v30, 0x8000000, v91
    dd 0xbe82007e    ; 08acc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08ad0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 08ad4: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000f    ; 08ad8: s_cbranch_execz 15
    dd 0xd72c001e, 0x02001f6a    ; 08adc: v_mul_lo_u32 v30, v106, s15
    dd 0x4a40ba81    ; 08ae4: v_add_nc_u32_e32 v32, 1, v93
    dd 0xbf8701a2    ; 08ae8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001f, 0x0214311e    ; 08aec: v_add_lshl_u32 v31, v30, s24, 5
    dd 0xca220121, 0x1e20ba83    ; 08af4: v_dual_mov_b32 v30, v33 :: v_dual_lshlrev_b32 v33, 3, v93
    dd 0x7eba0320    ; 08afc: v_mov_b32_e32 v93, v32
    dd 0xbf870003    ; 08b00: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001f, 0x020ecd1f    ; 08b04: v_or3_b32 v31, v31, v102, 3
    dd 0xbf880f9f    ; 08b0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e21    ; 08b10: ds_store_b64 v33, v[30:31] offset:48
    dd 0x8c7e027e    ; 08b18: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08b1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1d    ; 08b20: s_and_b32 s2, s29, exec_lo
    dd 0xbfa2fc37    ; 08b24: s_cbranch_scc1 64567
    dd 0x8b027e1c    ; 08b28: s_and_b32 s2, s28, exec_lo
    dd 0xbfa1fc93    ; 08b2c: s_cbranch_scc0 64659
    dd 0xbf88ff83    ; 08b30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36344481    ; 08b34: v_and_b32_e32 v26, 1, v34
    dd 0xbe82007e    ; 08b38: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08b3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d943481    ; 08b40: v_cmpx_eq_u32_e32 1, v26
    dd 0xbfa5000d    ; 08b44: s_cbranch_execz 13
    dd 0xd635001b, 0x00601f69    ; 08b48: v_mad_u32 v27, v105, s15, s24
    dd 0xcf408081, 0x005d0116, 0x1a00001c    ; 08b50: v_dual_add_nc_u32 v28, 1, v93 :: v_dual_mov_b32 v26, v22
    dd 0xbf870191    ; 08b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22011c, 0x5d16ba83    ; 08b60: v_dual_mov_b32 v93, v28 :: v_dual_lshlrev_b32 v22, 3, v93
    dd 0xd656001b, 0x05990b1b    ; 08b68: v_lshl_or_b32 v27, v27, 5, v102
    dd 0xbf880f9f    ; 08b70: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a16    ; 08b74: ds_store_b64 v22, v[26:27] offset:48
    dd 0x8c7e027e    ; 08b7c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08b80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c4482    ; 08b84: v_and_b32_e32 v22, 2, v34
    dd 0xbe82007e    ; 08b88: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08b8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 08b90: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000f    ; 08b94: s_cbranch_execz 15
    dd 0xd72c0016, 0x02001f69    ; 08b98: v_mul_lo_u32 v22, v105, s15
    dd 0x4a36ba81    ; 08ba0: v_add_nc_u32_e32 v27, 1, v93
    dd 0xbf870122    ; 08ba4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647001a, 0x02143116    ; 08ba8: v_add_lshl_u32 v26, v22, s24, 5
    dd 0x7e2c0317    ; 08bb0: v_mov_b32_e32 v22, v23
    dd 0xd6580017, 0x0206cd1a    ; 08bb4: v_or3_b32 v23, v26, v102, 1
    dd 0xbf870004    ; 08bbc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22011b, 0x5d1aba83    ; 08bc0: v_dual_mov_b32 v93, v27 :: v_dual_lshlrev_b32 v26, 3, v93
    dd 0xbf880f9f    ; 08bc8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000161a    ; 08bcc: ds_store_b64 v26, v[22:23] offset:48
    dd 0x8c7e027e    ; 08bd4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08bd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c4484    ; 08bdc: v_and_b32_e32 v22, 4, v34
    dd 0xbe82007e    ; 08be0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08be4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 08be8: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa50010    ; 08bec: s_cbranch_execz 16
    dd 0xd72c0016, 0x02001f69    ; 08bf0: v_mul_lo_u32 v22, v105, s15
    dd 0x4a34ba81    ; 08bf8: v_add_nc_u32_e32 v26, 1, v93
    dd 0xbf8701a2    ; 08bfc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470017, 0x02143116    ; 08c00: v_add_lshl_u32 v23, v22, s24, 5
    dd 0xcf211118, 0x00000083, 0x18005d16    ; 08c08: v_dual_mov_b32 v22, v24 :: v_dual_lshlrev_b32 v24, 3, v93
    dd 0x7eba031a    ; 08c14: v_mov_b32_e32 v93, v26
    dd 0xbf870003    ; 08c18: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580017, 0x020acd17    ; 08c1c: v_or3_b32 v23, v23, v102, 2
    dd 0xbf880f9f    ; 08c24: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001618    ; 08c28: ds_store_b64 v24, v[22:23] offset:48
    dd 0x8c7e027e    ; 08c30: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08c34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c4488    ; 08c38: v_and_b32_e32 v22, 8, v34
    dd 0xbe82007e    ; 08c3c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08c40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 08c44: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000f    ; 08c48: s_cbranch_execz 15
    dd 0xd72c0016, 0x02001f69    ; 08c4c: v_mul_lo_u32 v22, v105, s15
    dd 0x4a30ba81    ; 08c54: v_add_nc_u32_e32 v24, 1, v93
    dd 0xbf8701a2    ; 08c58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470017, 0x02143116    ; 08c5c: v_add_lshl_u32 v23, v22, s24, 5
    dd 0xca220119, 0x1618ba83    ; 08c64: v_dual_mov_b32 v22, v25 :: v_dual_lshlrev_b32 v25, 3, v93
    dd 0x7eba0318    ; 08c6c: v_mov_b32_e32 v93, v24
    dd 0xbf870003    ; 08c70: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580017, 0x020ecd17    ; 08c74: v_or3_b32 v23, v23, v102, 3
    dd 0xbf880f9f    ; 08c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001619    ; 08c80: ds_store_b64 v25, v[22:23] offset:48
    dd 0x8c7e027e    ; 08c88: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08c8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1b    ; 08c90: s_and_b32 s2, s27, exec_lo
    dd 0xbfa2fc3b    ; 08c94: s_cbranch_scc1 64571
    dd 0x8b027e1a    ; 08c98: s_and_b32 s2, s26, exec_lo
    dd 0xbfa1fc94    ; 08c9c: s_cbranch_scc0 64660
    dd 0xbf88ff83    ; 08ca0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362444ff, 0x00000100    ; 08ca4: v_and_b32_e32 v18, 0x100, v34
    dd 0xbe82007e    ; 08cac: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08cb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 08cb4: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa5000d    ; 08cb8: s_cbranch_execz 13
    dd 0xd6350013, 0x00601f68    ; 08cbc: v_mad_u32 v19, v104, s15, s24
    dd 0xcf408081, 0x005d010e, 0x12000014    ; 08cc4: v_dual_add_nc_u32 v20, 1, v93 :: v_dual_mov_b32 v18, v14
    dd 0xbf870191    ; 08cd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220114, 0x5d0eba83    ; 08cd4: v_dual_mov_b32 v93, v20 :: v_dual_lshlrev_b32 v14, 3, v93
    dd 0xd6560013, 0x05990b13    ; 08cdc: v_lshl_or_b32 v19, v19, 5, v102
    dd 0xbf880f9f    ; 08ce4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000120e    ; 08ce8: ds_store_b64 v14, v[18:19] offset:48
    dd 0x8c7e027e    ; 08cf0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08cf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c44ff, 0x00000200    ; 08cf8: v_and_b32_e32 v14, 0x200, v34
    dd 0xbe82007e    ; 08d00: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08d04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 08d08: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000f    ; 08d0c: s_cbranch_execz 15
    dd 0xd72c000e, 0x02001f68    ; 08d10: v_mul_lo_u32 v14, v104, s15
    dd 0x4a26ba81    ; 08d18: v_add_nc_u32_e32 v19, 1, v93
    dd 0xbf870122    ; 08d1c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470012, 0x0214310e    ; 08d20: v_add_lshl_u32 v18, v14, s24, 5
    dd 0x7e1c030f    ; 08d28: v_mov_b32_e32 v14, v15
    dd 0xd658000f, 0x0206cd12    ; 08d2c: v_or3_b32 v15, v18, v102, 1
    dd 0xbf870004    ; 08d34: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220113, 0x5d12ba83    ; 08d38: v_dual_mov_b32 v93, v19 :: v_dual_lshlrev_b32 v18, 3, v93
    dd 0xbf880f9f    ; 08d40: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e12    ; 08d44: ds_store_b64 v18, v[14:15] offset:48
    dd 0x8c7e027e    ; 08d4c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08d50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c44ff, 0x00000400    ; 08d54: v_and_b32_e32 v14, 0x400, v34
    dd 0xbe82007e    ; 08d5c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08d60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 08d64: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa50010    ; 08d68: s_cbranch_execz 16
    dd 0xd72c000e, 0x02001f68    ; 08d6c: v_mul_lo_u32 v14, v104, s15
    dd 0x4a24ba81    ; 08d74: v_add_nc_u32_e32 v18, 1, v93
    dd 0xbf8701a2    ; 08d78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000f, 0x0214310e    ; 08d7c: v_add_lshl_u32 v15, v14, s24, 5
    dd 0xcf211110, 0x00000083, 0x10005d0e    ; 08d84: v_dual_mov_b32 v14, v16 :: v_dual_lshlrev_b32 v16, 3, v93
    dd 0x7eba0312    ; 08d90: v_mov_b32_e32 v93, v18
    dd 0xbf870003    ; 08d94: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000f, 0x020acd0f    ; 08d98: v_or3_b32 v15, v15, v102, 2
    dd 0xbf880f9f    ; 08da0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e10    ; 08da4: ds_store_b64 v16, v[14:15] offset:48
    dd 0x8c7e027e    ; 08dac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08db0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c44ff, 0x00000800    ; 08db4: v_and_b32_e32 v14, 0x800, v34
    dd 0xbe82007e    ; 08dbc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08dc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 08dc4: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000f    ; 08dc8: s_cbranch_execz 15
    dd 0xd72c000e, 0x02001f68    ; 08dcc: v_mul_lo_u32 v14, v104, s15
    dd 0x4a20ba81    ; 08dd4: v_add_nc_u32_e32 v16, 1, v93
    dd 0xbf8701a2    ; 08dd8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000f, 0x0214310e    ; 08ddc: v_add_lshl_u32 v15, v14, s24, 5
    dd 0xca220111, 0x0e10ba83    ; 08de4: v_dual_mov_b32 v14, v17 :: v_dual_lshlrev_b32 v17, 3, v93
    dd 0x7eba0310    ; 08dec: v_mov_b32_e32 v93, v16
    dd 0xbf870003    ; 08df0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000f, 0x020ecd0f    ; 08df4: v_or3_b32 v15, v15, v102, 3
    dd 0xbf880f9f    ; 08dfc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e11    ; 08e00: ds_store_b64 v17, v[14:15] offset:48
    dd 0x8c7e027e    ; 08e08: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08e0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e19    ; 08e10: s_and_b32 s2, s25, exec_lo
    dd 0xbfa2fc38    ; 08e14: s_cbranch_scc1 64568
    dd 0x8b027e17    ; 08e18: s_and_b32 s2, s23, exec_lo
    dd 0xbfa1fc99    ; 08e1c: s_cbranch_scc0 64665
    dd 0xbf88ff83    ; 08e20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00010000    ; 08e24: v_and_b32_e32 v1, 0x10000, v34
    dd 0xbe82007e    ; 08e2c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08e30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 08e34: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa5000e    ; 08e38: s_cbranch_execz 14
    dd 0xd6350001, 0x00601f67    ; 08e3c: v_mad_u32 v1, v103, s15, s24
    dd 0xcf408081, 0x005d0106, 0x0a00000c    ; 08e44: v_dual_add_nc_u32 v12, 1, v93 :: v_dual_mov_b32 v10, v6
    dd 0xbf870112    ; 08e50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd656000b, 0x05990b01    ; 08e54: v_lshl_or_b32 v11, v1, 5, v102
    dd 0xcf448083, 0x005d010c, 0x5d000001    ; 08e5c: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v12
    dd 0xbf880f9f    ; 08e68: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a01    ; 08e6c: ds_store_b64 v1, v[10:11] offset:48
    dd 0x8c7e027e    ; 08e74: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08e78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00020000    ; 08e7c: v_and_b32_e32 v1, 0x20000, v34
    dd 0xbe82007e    ; 08e84: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08e88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 08e8c: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa50011    ; 08e90: s_cbranch_execz 17
    dd 0xd72c0001, 0x02001f67    ; 08e94: v_mul_lo_u32 v1, v103, s15
    dd 0xcf408081, 0x005d0107, 0x0600000a    ; 08e9c: v_dual_add_nc_u32 v10, 1, v93 :: v_dual_mov_b32 v6, v7
    dd 0xbf870092    ; 08ea8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 08eac: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580007, 0x0206cd01    ; 08eb4: v_or3_b32 v7, v1, v102, 1
    dd 0xbf870003    ; 08ebc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf448083, 0x005d010a, 0x5d000001    ; 08ec0: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v10
    dd 0xbf880f9f    ; 08ecc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000601    ; 08ed0: ds_store_b64 v1, v[6:7] offset:48
    dd 0x8c7e027e    ; 08ed8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08edc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00040000    ; 08ee0: v_and_b32_e32 v1, 0x40000, v34
    dd 0xbe82007e    ; 08ee8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08eec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 08ef0: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa50011    ; 08ef4: s_cbranch_execz 17
    dd 0xd72c0001, 0x02001f67    ; 08ef8: v_mul_lo_u32 v1, v103, s15
    dd 0xcf408081, 0x005d0108, 0x0600000a    ; 08f00: v_dual_add_nc_u32 v10, 1, v93 :: v_dual_mov_b32 v6, v8
    dd 0xbf870092    ; 08f0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 08f10: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580007, 0x020acd01    ; 08f18: v_or3_b32 v7, v1, v102, 2
    dd 0xbf870003    ; 08f20: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf448083, 0x005d010a, 0x5d000001    ; 08f24: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v10
    dd 0xbf880f9f    ; 08f30: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000601    ; 08f34: ds_store_b64 v1, v[6:7] offset:48
    dd 0x8c7e027e    ; 08f3c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 08f40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00080000    ; 08f44: v_and_b32_e32 v1, 0x80000, v34
    dd 0xbe82007e    ; 08f4c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08f50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 08f54: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa50011    ; 08f58: s_cbranch_execz 17
    dd 0xd72c0001, 0x02001f67    ; 08f5c: v_mul_lo_u32 v1, v103, s15
    dd 0xcf408081, 0x005d0109, 0x06000008    ; 08f64: v_dual_add_nc_u32 v8, 1, v93 :: v_dual_mov_b32 v6, v9
    dd 0xbf870092    ; 08f70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 08f74: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580007, 0x020ecd01    ; 08f7c: v_or3_b32 v7, v1, v102, 3
    dd 0xbf870003    ; 08f84: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf448083, 0x005d0108, 0x5d000001    ; 08f88: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v8
    dd 0xbf880f9f    ; 08f94: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000601    ; 08f98: ds_store_b64 v1, v[6:7] offset:48
    dd 0x8c7e027e    ; 08fa0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 08fa4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e16    ; 08fa8: s_and_b32 s2, s22, exec_lo
    dd 0xbfa1005c    ; 08fac: s_cbranch_scc0 92
    dd 0xbf88ff83    ; 08fb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00100000    ; 08fb4: v_and_b32_e32 v1, 0x100000, v34
    dd 0xbe82007e    ; 08fbc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 08fc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 08fc4: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa5000e    ; 08fc8: s_cbranch_execz 14
    dd 0xd6350001, 0x00601f71    ; 08fcc: v_mad_u32 v1, v113, s15, s24
    dd 0xcf408081, 0x005d0102, 0x06000008    ; 08fd4: v_dual_add_nc_u32 v8, 1, v93 :: v_dual_mov_b32 v6, v2
    dd 0xbf870112    ; 08fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560007, 0x05990b01    ; 08fe4: v_lshl_or_b32 v7, v1, 5, v102
    dd 0xcf448083, 0x005d0108, 0x5d000001    ; 08fec: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v8
    dd 0xbf880f9f    ; 08ff8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000601    ; 08ffc: ds_store_b64 v1, v[6:7] offset:48
    dd 0x8c7e027e    ; 09004: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 09008: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00200000    ; 0900c: v_and_b32_e32 v1, 0x200000, v34
    dd 0xbe82007e    ; 09014: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 09018: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 0901c: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa50011    ; 09020: s_cbranch_execz 17
    dd 0xd72c0001, 0x02001f71    ; 09024: v_mul_lo_u32 v1, v113, s15
    dd 0xcf408081, 0x005d0103, 0x02000006    ; 0902c: v_dual_add_nc_u32 v6, 1, v93 :: v_dual_mov_b32 v2, v3
    dd 0xbf870092    ; 09038: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 0903c: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580003, 0x0206cd01    ; 09044: v_or3_b32 v3, v1, v102, 1
    dd 0xbf870003    ; 0904c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf448083, 0x005d0106, 0x5d000001    ; 09050: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v6
    dd 0xbf880f9f    ; 0905c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000201    ; 09060: ds_store_b64 v1, v[2:3] offset:48
    dd 0x8c7e027e    ; 09068: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0906c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00400000    ; 09070: v_and_b32_e32 v1, 0x400000, v34
    dd 0xbe82007e    ; 09078: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0907c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 09080: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa50011    ; 09084: s_cbranch_execz 17
    dd 0xd72c0001, 0x02001f71    ; 09088: v_mul_lo_u32 v1, v113, s15
    dd 0xcf408081, 0x005d0104, 0x02000006    ; 09090: v_dual_add_nc_u32 v6, 1, v93 :: v_dual_mov_b32 v2, v4
    dd 0xbf870092    ; 0909c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 090a0: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580003, 0x020acd01    ; 090a8: v_or3_b32 v3, v1, v102, 2
    dd 0xbf870003    ; 090b0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf448083, 0x005d0106, 0x5d000001    ; 090b4: v_dual_lshlrev_b32 v1, 3, v93 :: v_dual_mov_b32 v93, v6
    dd 0xbf880f9f    ; 090c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000201    ; 090c4: ds_store_b64 v1, v[2:3] offset:48
    dd 0x8c7e027e    ; 090cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 090d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360244ff, 0x00800000    ; 090d4: v_and_b32_e32 v1, 0x800000, v34
    dd 0xbe82007e    ; 090dc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 090e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0280    ; 090e4: v_cmpx_ne_u32_e32 0, v1
    dd 0xbfa5000c    ; 090e8: s_cbranch_execz 12
    dd 0xd72c0001, 0x02001f71    ; 090ec: v_mul_lo_u32 v1, v113, s15
    dd 0x7e040305    ; 090f4: v_mov_b32_e32 v2, v5
    dd 0xbf870092    ; 090f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 090fc: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580003, 0x020ecd01    ; 09104: v_or3_b32 v3, v1, v102, 3
    dd 0x3002ba83    ; 0910c: v_lshlrev_b32_e32 v1, 3, v93
    dd 0xbf880f9f    ; 09110: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000201    ; 09114: ds_store_b64 v1, v[2:3] offset:48
    dd 0x8c7e027e    ; 0911c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 09120: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09124: s_barrier_signal -1
    dd 0x8b6a017e    ; 09128: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbf94ffff    ; 0912c: s_barrier_wait 0xffff
    dd 0xbfa40015    ; 09130: s_cbranch_vccnz 21
    dd 0x30000081    ; 09134: v_lshlrev_b32_e32 v0, 1, v0
    dd 0xbe82007e    ; 09138: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0913c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980031    ; 09140: v_cmpx_gt_u32_e32 s49, v0
    dd 0xbfa5000e    ; 09144: s_cbranch_execz 14
    dd 0x30080083    ; 09148: v_lshlrev_b32_e32 v4, 3, v0
    dd 0xbe990080    ; 0914c: s_mov_b32 s25, 0
    dd 0xbf870499    ; 09150: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84841418    ; 09154: s_lshl_b64 s[4:5], s[24:25], s20
    dd 0x84848304    ; 09158: s_lshl_b64 s[4:5], s[4:5], 3
    dd 0xbf880f83    ; 0915c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0030, 0x00000004    ; 09160: ds_load_b128 v[0:3], v4 offset:48
    dd 0xbfc70000    ; 09168: s_wait_kmcnt 0x0
    dd 0xa9840412    ; 0916c: s_add_nc_u64 s[4:5], s[18:19], s[4:5]
    dd 0xbfc60000    ; 09170: s_wait_dscnt 0x0
    dd 0xee074004, 0x00000000, 0x00000004    ; 09174: global_store_b128 v4, v[0:3], s[4:5]
    dd 0xbfc50000    ; 09180: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 09184: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe822000    ; 09188: s_and_saveexec_b32 s2, s0
    dd 0xbfa50013    ; 0918c: s_cbranch_execz 19
    dd 0x8c00ff31, 0x80000000    ; 09190: s_or_b32 s0, s49, 0x80000000
    dd 0x8b01017e    ; 09198: s_and_b32 s1, exec_lo, s1
    dd 0x980000ff, 0x80000000    ; 0919c: s_cselect_b32 s0, 0x80000000, s0
    dd 0x98010ec1    ; 091a4: s_cselect_b32 s1, -1, s14
    dd 0xbf88ff83    ; 091a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100000, 0x00000001    ; 091ac: v_dual_mov_b32 v0, s0 :: v_dual_mov_b32 v1, s1
    dd 0x81008118    ; 091b4: s_add_co_i32 s0, s24, 1
    dd 0xbe810080    ; 091b8: s_mov_b32 s1, 0
    dd 0x7e040280    ; 091bc: v_mov_b32_e32 v2, 0
    dd 0x84808300    ; 091c0: s_lshl_b64 s[0:1], s[0:1], 3
    dd 0xbfc70000    ; 091c4: s_wait_kmcnt 0x0
    dd 0xa9800010    ; 091c8: s_add_nc_u64 s[0:1], s[16:17], s[0:1]
    dd 0xbf880f9f    ; 091cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c000, 0x00000000, 0x00000002    ; 091d0: global_store_b64 v2, v[0:1], s[0:1]
    dd 0xbfb60003    ; 091dc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 091e0: s_endpgm
    dd 0x8b087e2c    ; 091e4: s_and_b32 s8, s44, exec_lo
    dd 0xbfa1f5bf    ; 091e8: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 091ec: s_wait_loadcnt 0x1
    dd 0x7c989c07    ; 091f0: v_cmp_gt_u32_e32 vcc_lo, s7, v78
    dd 0xd658005b, 0x0202b680    ; 091f4: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00000100    ; 091fc: v_cndmask_b32_e64 v94, 0x100, 0, vcc_lo
    dd 0x7c989e07    ; 09208: v_cmp_gt_u32_e32 vcc_lo, s7, v79
    dd 0xbf870133    ; 0920c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 09210: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00000200    ; 09218: v_cndmask_b32_e64 v95, 0x200, 0, vcc_lo
    dd 0x7c98a007    ; 09224: v_cmp_gt_u32_e32 vcc_lo, s7, v80
    dd 0xd658005a, 0x057eb55e    ; 09228: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00000400    ; 09230: v_cndmask_b32_e64 v94, 0x400, 0, vcc_lo
    dd 0x7c98a207    ; 0923c: v_cmp_gt_u32_e32 vcc_lo, s7, v81
    dd 0xd501005f, 0x01a900ff, 0x00000800    ; 09240: v_cndmask_b32_e64 v95, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 0924c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 09250: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e2b    ; 09258: s_and_b32 s8, s43, exec_lo
    dd 0xbfa2f5a4    ; 0925c: s_cbranch_scc1 62884
    dd 0x8b087e2a    ; 09260: s_and_b32 s8, s42, exec_lo
    dd 0xbfa1f5bf    ; 09264: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 09268: s_wait_loadcnt 0x1
    dd 0x7c988c07    ; 0926c: v_cmp_gt_u32_e32 vcc_lo, s7, v70
    dd 0xd658005b, 0x0202b680    ; 09270: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x00010000    ; 09278: v_cndmask_b32_e64 v94, 0x10000, 0, vcc_lo
    dd 0x7c988e07    ; 09284: v_cmp_gt_u32_e32 vcc_lo, s7, v71
    dd 0xbf870133    ; 09288: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 0928c: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x00020000    ; 09294: v_cndmask_b32_e64 v95, 0x20000, 0, vcc_lo
    dd 0x7c989007    ; 092a0: v_cmp_gt_u32_e32 vcc_lo, s7, v72
    dd 0xd658005a, 0x057eb55e    ; 092a4: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x00040000    ; 092ac: v_cndmask_b32_e64 v94, 0x40000, 0, vcc_lo
    dd 0x7c989207    ; 092b8: v_cmp_gt_u32_e32 vcc_lo, s7, v73
    dd 0xd501005f, 0x01a900ff, 0x00080000    ; 092bc: v_cndmask_b32_e64 v95, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 092c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 092cc: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e29    ; 092d4: s_and_b32 s8, s41, exec_lo
    dd 0xbfa2f5a4    ; 092d8: s_cbranch_scc1 62884
    dd 0x8b087e27    ; 092dc: s_and_b32 s8, s39, exec_lo
    dd 0xbfa1f5bf    ; 092e0: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 092e4: s_wait_loadcnt 0x1
    dd 0x7c987c07    ; 092e8: v_cmp_gt_u32_e32 vcc_lo, s7, v62
    dd 0xd658005b, 0x0202b680    ; 092ec: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005e, 0x01a900ff, 0x01000000    ; 092f4: v_cndmask_b32_e64 v94, 0x1000000, 0, vcc_lo
    dd 0x7c987e07    ; 09300: v_cmp_gt_u32_e32 vcc_lo, s7, v63
    dd 0xbf870133    ; 09304: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005b, 0x0202b680    ; 09308: v_or3_b32 v91, 0, v91, 0
    dd 0xd501005f, 0x01a900ff, 0x02000000    ; 09310: v_cndmask_b32_e64 v95, 0x2000000, 0, vcc_lo
    dd 0x7c988007    ; 0931c: v_cmp_gt_u32_e32 vcc_lo, s7, v64
    dd 0xd658005a, 0x057eb55e    ; 09320: v_or3_b32 v90, v94, v90, v95
    dd 0xd501005e, 0x01a900ff, 0x04000000    ; 09328: v_cndmask_b32_e64 v94, 0x4000000, 0, vcc_lo
    dd 0x7c988207    ; 09334: v_cmp_gt_u32_e32 vcc_lo, s7, v65
    dd 0xd501005f, 0x01a900ff, 0x08000000    ; 09338: v_cndmask_b32_e64 v95, 0x8000000, 0, vcc_lo
    dd 0xbf870001    ; 09344: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005a, 0x057eb55e    ; 09348: v_or3_b32 v90, v94, v90, v95
    dd 0x8b087e26    ; 09350: s_and_b32 s8, s38, exec_lo
    dd 0xbfa2f5a4    ; 09354: s_cbranch_scc1 62884
    dd 0x8b087e25    ; 09358: s_and_b32 s8, s37, exec_lo
    dd 0xbfa1f5be    ; 0935c: s_cbranch_scc0 62910
    dd 0xbfc00001    ; 09360: s_wait_loadcnt 0x1
    dd 0x7c966c07    ; 09364: v_cmp_le_u32_e32 vcc_lo, s7, v54
    dd 0xd658005a, 0x0202b480    ; 09368: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a90280    ; 09370: v_cndmask_b32_e64 v94, 0, 1, vcc_lo
    dd 0x7c986e07    ; 09378: v_cmp_gt_u32_e32 vcc_lo, s7, v55
    dd 0xbf870133    ; 0937c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 09380: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a90082    ; 09388: v_cndmask_b32_e64 v95, 2, 0, vcc_lo
    dd 0x7c987007    ; 09390: v_cmp_gt_u32_e32 vcc_lo, s7, v56
    dd 0xd658005b, 0x057eb75e    ; 09394: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a90084    ; 0939c: v_cndmask_b32_e64 v94, 4, 0, vcc_lo
    dd 0x7c987207    ; 093a4: v_cmp_gt_u32_e32 vcc_lo, s7, v57
    dd 0xd501005f, 0x01a90088    ; 093a8: v_cndmask_b32_e64 v95, 8, 0, vcc_lo
    dd 0xbf870001    ; 093b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 093b4: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e24    ; 093bc: s_and_b32 s8, s36, exec_lo
    dd 0xbfa2f5a7    ; 093c0: s_cbranch_scc1 62887
    dd 0x8b087e23    ; 093c4: s_and_b32 s8, s35, exec_lo
    dd 0xbfa1f5bf    ; 093c8: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 093cc: s_wait_loadcnt 0x1
    dd 0x7c985c07    ; 093d0: v_cmp_gt_u32_e32 vcc_lo, s7, v46
    dd 0xd658005a, 0x0202b480    ; 093d4: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00000100    ; 093dc: v_cndmask_b32_e64 v94, 0x100, 0, vcc_lo
    dd 0x7c985e07    ; 093e8: v_cmp_gt_u32_e32 vcc_lo, s7, v47
    dd 0xbf870133    ; 093ec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 093f0: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00000200    ; 093f8: v_cndmask_b32_e64 v95, 0x200, 0, vcc_lo
    dd 0x7c986007    ; 09404: v_cmp_gt_u32_e32 vcc_lo, s7, v48
    dd 0xd658005b, 0x057eb75e    ; 09408: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00000400    ; 09410: v_cndmask_b32_e64 v94, 0x400, 0, vcc_lo
    dd 0x7c986207    ; 0941c: v_cmp_gt_u32_e32 vcc_lo, s7, v49
    dd 0xd501005f, 0x01a900ff, 0x00000800    ; 09420: v_cndmask_b32_e64 v95, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 0942c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 09430: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e22    ; 09438: s_and_b32 s8, s34, exec_lo
    dd 0xbfa2f5a4    ; 0943c: s_cbranch_scc1 62884
    dd 0x8b087e21    ; 09440: s_and_b32 s8, s33, exec_lo
    dd 0xbfa1f5bf    ; 09444: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 09448: s_wait_loadcnt 0x1
    dd 0x7c984c07    ; 0944c: v_cmp_gt_u32_e32 vcc_lo, s7, v38
    dd 0xd658005a, 0x0202b480    ; 09450: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x00010000    ; 09458: v_cndmask_b32_e64 v94, 0x10000, 0, vcc_lo
    dd 0x7c984e07    ; 09464: v_cmp_gt_u32_e32 vcc_lo, s7, v39
    dd 0xbf870133    ; 09468: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 0946c: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x00020000    ; 09474: v_cndmask_b32_e64 v95, 0x20000, 0, vcc_lo
    dd 0x7c985007    ; 09480: v_cmp_gt_u32_e32 vcc_lo, s7, v40
    dd 0xd658005b, 0x057eb75e    ; 09484: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x00040000    ; 0948c: v_cndmask_b32_e64 v94, 0x40000, 0, vcc_lo
    dd 0x7c985207    ; 09498: v_cmp_gt_u32_e32 vcc_lo, s7, v41
    dd 0xd501005f, 0x01a900ff, 0x00080000    ; 0949c: v_cndmask_b32_e64 v95, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 094a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 094ac: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e1f    ; 094b4: s_and_b32 s8, s31, exec_lo
    dd 0xbfa2f5a4    ; 094b8: s_cbranch_scc1 62884
    dd 0x8b087e1e    ; 094bc: s_and_b32 s8, s30, exec_lo
    dd 0xbfa1f5bf    ; 094c0: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 094c4: s_wait_loadcnt 0x1
    dd 0x7c983c07    ; 094c8: v_cmp_gt_u32_e32 vcc_lo, s7, v30
    dd 0xd658005a, 0x0202b480    ; 094cc: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005e, 0x01a900ff, 0x01000000    ; 094d4: v_cndmask_b32_e64 v94, 0x1000000, 0, vcc_lo
    dd 0x7c983e07    ; 094e0: v_cmp_gt_u32_e32 vcc_lo, s7, v31
    dd 0xbf870133    ; 094e4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005a, 0x0202b480    ; 094e8: v_or3_b32 v90, 0, v90, 0
    dd 0xd501005f, 0x01a900ff, 0x02000000    ; 094f0: v_cndmask_b32_e64 v95, 0x2000000, 0, vcc_lo
    dd 0x7c984007    ; 094fc: v_cmp_gt_u32_e32 vcc_lo, s7, v32
    dd 0xd658005b, 0x057eb75e    ; 09500: v_or3_b32 v91, v94, v91, v95
    dd 0xd501005e, 0x01a900ff, 0x04000000    ; 09508: v_cndmask_b32_e64 v94, 0x4000000, 0, vcc_lo
    dd 0x7c984207    ; 09514: v_cmp_gt_u32_e32 vcc_lo, s7, v33
    dd 0xd501005f, 0x01a900ff, 0x08000000    ; 09518: v_cndmask_b32_e64 v95, 0x8000000, 0, vcc_lo
    dd 0xbf870001    ; 09524: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005b, 0x057eb75e    ; 09528: v_or3_b32 v91, v94, v91, v95
    dd 0x8b087e1d    ; 09530: s_and_b32 s8, s29, exec_lo
    dd 0xbfa2f5a4    ; 09534: s_cbranch_scc1 62884
    dd 0x8b087e1c    ; 09538: s_and_b32 s8, s28, exec_lo
    dd 0xbfa1f5be    ; 0953c: s_cbranch_scc0 62910
    dd 0xbfc00001    ; 09540: s_wait_loadcnt 0x1
    dd 0x7c962c07    ; 09544: v_cmp_le_u32_e32 vcc_lo, s7, v22
    dd 0xd658005d, 0x0201015d    ; 09548: v_or3_b32 v93, v93, 0, 0
    dd 0xd501005e, 0x01a90280    ; 09550: v_cndmask_b32_e64 v94, 0, 1, vcc_lo
    dd 0x7c982e07    ; 09558: v_cmp_gt_u32_e32 vcc_lo, s7, v23
    dd 0xbf870133    ; 0955c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 09560: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a90082    ; 09568: v_cndmask_b32_e64 v95, 2, 0, vcc_lo
    dd 0x7c983007    ; 09570: v_cmp_gt_u32_e32 vcc_lo, s7, v24
    dd 0xd658005c, 0x057ebd5c    ; 09574: v_or3_b32 v92, v92, v94, v95
    dd 0xd501005e, 0x01a90084    ; 0957c: v_cndmask_b32_e64 v94, 4, 0, vcc_lo
    dd 0x7c983207    ; 09584: v_cmp_gt_u32_e32 vcc_lo, s7, v25
    dd 0xd501005f, 0x01a90088    ; 09588: v_cndmask_b32_e64 v95, 8, 0, vcc_lo
    dd 0xbf870001    ; 09590: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 09594: v_or3_b32 v92, v94, v92, v95
    dd 0x8b087e1b    ; 0959c: s_and_b32 s8, s27, exec_lo
    dd 0xbfa2f5a7    ; 095a0: s_cbranch_scc1 62887
    dd 0x8b087e1a    ; 095a4: s_and_b32 s8, s26, exec_lo
    dd 0xbfa1f5bf    ; 095a8: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 095ac: s_wait_loadcnt 0x1
    dd 0x7c981c07    ; 095b0: v_cmp_gt_u32_e32 vcc_lo, s7, v14
    dd 0xd658005d, 0x0202ba80    ; 095b4: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00000100    ; 095bc: v_cndmask_b32_e64 v94, 0x100, 0, vcc_lo
    dd 0x7c981e07    ; 095c8: v_cmp_gt_u32_e32 vcc_lo, s7, v15
    dd 0xbf870133    ; 095cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 095d0: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00000200    ; 095d8: v_cndmask_b32_e64 v95, 0x200, 0, vcc_lo
    dd 0x7c982007    ; 095e4: v_cmp_gt_u32_e32 vcc_lo, s7, v16
    dd 0xd658005c, 0x057eb95e    ; 095e8: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00000400    ; 095f0: v_cndmask_b32_e64 v94, 0x400, 0, vcc_lo
    dd 0x7c982207    ; 095fc: v_cmp_gt_u32_e32 vcc_lo, s7, v17
    dd 0xd501005f, 0x01a900ff, 0x00000800    ; 09600: v_cndmask_b32_e64 v95, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 0960c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 09610: v_or3_b32 v92, v94, v92, v95
    dd 0x8b087e19    ; 09618: s_and_b32 s8, s25, exec_lo
    dd 0xbfa2f5a4    ; 0961c: s_cbranch_scc1 62884
    dd 0x8b087e17    ; 09620: s_and_b32 s8, s23, exec_lo
    dd 0xbfa1f5bf    ; 09624: s_cbranch_scc0 62911
    dd 0xbfc00001    ; 09628: s_wait_loadcnt 0x1
    dd 0x7c980c07    ; 0962c: v_cmp_gt_u32_e32 vcc_lo, s7, v6
    dd 0xd658005d, 0x0202ba80    ; 09630: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005e, 0x01a900ff, 0x00010000    ; 09638: v_cndmask_b32_e64 v94, 0x10000, 0, vcc_lo
    dd 0x7c980e07    ; 09644: v_cmp_gt_u32_e32 vcc_lo, s7, v7
    dd 0xbf870133    ; 09648: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd658005d, 0x0202ba80    ; 0964c: v_or3_b32 v93, 0, v93, 0
    dd 0xd501005f, 0x01a900ff, 0x00020000    ; 09654: v_cndmask_b32_e64 v95, 0x20000, 0, vcc_lo
    dd 0x7c981007    ; 09660: v_cmp_gt_u32_e32 vcc_lo, s7, v8
    dd 0xd658005c, 0x057eb95e    ; 09664: v_or3_b32 v92, v94, v92, v95
    dd 0xd501005e, 0x01a900ff, 0x00040000    ; 0966c: v_cndmask_b32_e64 v94, 0x40000, 0, vcc_lo
    dd 0x7c981207    ; 09678: v_cmp_gt_u32_e32 vcc_lo, s7, v9
    dd 0xd501005f, 0x01a900ff, 0x00080000    ; 0967c: v_cndmask_b32_e64 v95, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 09688: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658005c, 0x057eb95e    ; 0968c: v_or3_b32 v92, v94, v92, v95
    dd 0x8b087e16    ; 09694: s_and_b32 s8, s22, exec_lo
    dd 0xbfa2f5a4    ; 09698: s_cbranch_scc1 62884
    dd 0xbfa0f5be    ; 0969c: s_branch 62910
    dd 0xca100080, 0x5b5a0080    ; 096a0: v_dual_mov_b32 v91, 0 :: v_dual_mov_b32 v90, 0
    dd 0x8b017e17    ; 096a8: s_and_b32 s1, s23, exec_lo
    dd 0xbfa2ddef    ; 096ac: s_cbranch_scc1 56815
    dd 0xbfa0dee1    ; 096b0: s_branch 57057
