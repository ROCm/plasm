; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Index select, first launch, also for short rows.
; LDS 20592 B, kernarg 24 B, code 23092 B.
bits 64

    db 0x70, 0x50, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x50, 0x0b, 0x00, 0x00
    db 0x05, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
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
    dd 0xbfa21619    ; 00188: s_cbranch_scc1 5657
    dd 0xbf850001    ; 0018c: s_clause 0x1
    dd 0xf400a501, 0xf8000048    ; 00190: s_load_b96 s[20:22], s[2:3], 0x48
    dd 0xf4002001, 0xf8000000    ; 00198: s_load_b64 s[0:1], s[2:3], 0x0
    dd 0x8109c10c    ; 001a0: s_add_co_i32 s9, s12, -1
    dd 0xcf552083, 0x00000087, 0x32400001    ; 001a4: v_dual_lshrrev_b32 v1, 3, v0 :: v_dual_bitop2_b32 v50, 7, v0 bitop3:0x40
    dd 0x850b8209    ; 001b0: s_lshr_b32 s11, s9, 2
    dd 0x7e4c0280    ; 001b4: v_mov_b32_e32 v38, 0
    dd 0xbfc70000    ; 001b8: s_wait_kmcnt 0x0
    dd 0xbf068016    ; 001bc: s_cmp_eq_u32 s22, 0
    dd 0x980a80c1    ; 001c0: s_cselect_b32 s10, -1, 0
    dd 0xbf870009    ; 001c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a0a7e    ; 001c8: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xbfa4001e    ; 001cc: s_cbranch_vccnz 30
    dd 0xd6350002, 0x00601f01    ; 001d0: v_mad_u32 v2, v1, s15, s24
    dd 0xbf870121    ; 001d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 001dc: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a0f    ; 001e4: v_lshl_add_u32 v2, s15, 5, v2
    dd 0x2608060b    ; 001ec: v_min_u32_e32 v4, s11, v3
    dd 0xbf870112    ; 001f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 001f4: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 001fc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 00204: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0b    ; 00208: v_min_u32_e32 v6, s11, v5
    dd 0xd6520004, 0x00010502    ; 0020c: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00214: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 00218: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 0021c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00224: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00228: s_clause 0x1
    dd 0xee05c07c, 0x0000002e, 0x00000004    ; 0022c: global_load_b128 v[46:49], v[4:5], off
    dd 0xee05c07c, 0x0000002a, 0x00000002    ; 00238: global_load_b128 v[42:45], v[2:3], off
    dd 0xbfa00008    ; 00244: s_branch 8
    dd 0xca100080, 0x2e2e0080    ; 00248: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x30300080    ; 00250: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 0
    dd 0xca100080, 0x2a2a0080    ; 00258: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 00260: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xcf212080, 0x000000c0, 0x41540127    ; 00268: v_dual_mov_b32 v39, 0 :: v_dual_bitop2_b32 v65, 64, v1 bitop3:0x54
    dd 0xca100080, 0x28280080    ; 00274: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x22220080    ; 0027c: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 00284: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xbf088216    ; 0028c: s_cmp_gt_u32 s22, 2
    dd 0x980880c1    ; 00290: s_cselect_b32 s8, -1, 0
    dd 0xbf0a8316    ; 00294: s_cmp_lt_u32 s22, 3
    dd 0xbfa2001e    ; 00298: s_cbranch_scc1 30
    dd 0xbf88ff83    ; 0029c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x00601f41    ; 002a0: v_mad_u32 v2, v65, s15, s24
    dd 0xbf870121    ; 002a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 002ac: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a0f    ; 002b4: v_lshl_add_u32 v2, s15, 5, v2
    dd 0x2608060b    ; 002bc: v_min_u32_e32 v4, s11, v3
    dd 0xbf870112    ; 002c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 002c4: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 002cc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 002d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0b    ; 002d8: v_min_u32_e32 v6, s11, v5
    dd 0xd6520004, 0x00010502    ; 002dc: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 002e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 002e8: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 002ec: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 002f4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 002f8: s_clause 0x1
    dd 0xee05c07c, 0x00000026, 0x00000004    ; 002fc: global_load_b128 v[38:41], v[4:5], off
    dd 0xee05c07c, 0x00000022, 0x00000002    ; 00308: global_load_b128 v[34:37], v[2:3], off
    dd 0xbe8400ff, 0x00000080    ; 00314: s_mov_b32 s4, 0x80
    dd 0xbf870009    ; 0031c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x40540116    ; 00320: v_dual_mov_b32 v22, 0 :: v_dual_bitop2_b32 v64, s4, v1 bitop3:0x54
    dd 0xbf088416    ; 0032c: s_cmp_gt_u32 s22, 4
    dd 0x980780c1    ; 00330: s_cselect_b32 s7, -1, 0
    dd 0xbf0a8516    ; 00334: s_cmp_lt_u32 s22, 5
    dd 0xbfa2001f    ; 00338: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 0033c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x00601f40    ; 00340: v_mad_u32 v2, v64, s15, s24
    dd 0xbf870121    ; 00348: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 0034c: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a0f    ; 00354: v_lshl_add_u32 v2, s15, 5, v2
    dd 0x2608060b    ; 0035c: v_min_u32_e32 v4, s11, v3
    dd 0xbf870112    ; 00360: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 00364: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 0036c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 00374: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0b    ; 00378: v_min_u32_e32 v6, s11, v5
    dd 0xd6520004, 0x00010502    ; 0037c: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00384: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 00388: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 0038c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00394: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00398: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x00000004    ; 0039c: global_load_b128 v[30:33], v[4:5], off
    dd 0xee05c07c, 0x0000001a, 0x00000002    ; 003a8: global_load_b128 v[26:29], v[2:3], off
    dd 0xbfa00008    ; 003b4: s_branch 8
    dd 0xca100080, 0x1e1e0080    ; 003b8: v_dual_mov_b32 v30, 0 :: v_dual_mov_b32 v31, 0
    dd 0xca100080, 0x20200080    ; 003c0: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xca100080, 0x1a1a0080    ; 003c8: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x1c1c0080    ; 003d0: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xbe8400ff, 0x000000c0    ; 003d8: s_mov_b32 s4, 0xc0
    dd 0xbf870009    ; 003e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x3f540117    ; 003e4: v_dual_mov_b32 v23, 0 :: v_dual_bitop2_b32 v63, s4, v1 bitop3:0x54
    dd 0xca100080, 0x18180080    ; 003f0: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v25, 0
    dd 0xca100080, 0x12120080    ; 003f8: v_dual_mov_b32 v18, 0 :: v_dual_mov_b32 v19, 0
    dd 0xca100080, 0x14140080    ; 00400: v_dual_mov_b32 v20, 0 :: v_dual_mov_b32 v21, 0
    dd 0xbf088616    ; 00408: s_cmp_gt_u32 s22, 6
    dd 0x980680c1    ; 0040c: s_cselect_b32 s6, -1, 0
    dd 0xbf0a8716    ; 00410: s_cmp_lt_u32 s22, 7
    dd 0xbfa2001e    ; 00414: s_cbranch_scc1 30
    dd 0xbf88ff83    ; 00418: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x00601f3f    ; 0041c: v_mad_u32 v2, v63, s15, s24
    dd 0xbf870121    ; 00424: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 00428: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a0f    ; 00430: v_lshl_add_u32 v2, s15, 5, v2
    dd 0x2608060b    ; 00438: v_min_u32_e32 v4, s11, v3
    dd 0xbf870112    ; 0043c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 00440: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 00448: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 00450: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0b    ; 00454: v_min_u32_e32 v6, s11, v5
    dd 0xd6520004, 0x00010502    ; 00458: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00460: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 00464: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 00468: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00470: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00474: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x00000004    ; 00478: global_load_b128 v[22:25], v[4:5], off
    dd 0xee05c07c, 0x00000012, 0x00000002    ; 00484: global_load_b128 v[18:21], v[2:3], off
    dd 0xbe8400ff, 0x00000100    ; 00490: s_mov_b32 s4, 0x100
    dd 0xbf870009    ; 00498: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x3e540106    ; 0049c: v_dual_mov_b32 v6, 0 :: v_dual_bitop2_b32 v62, s4, v1 bitop3:0x54
    dd 0xbf088816    ; 004a8: s_cmp_gt_u32 s22, 8
    dd 0x980580c1    ; 004ac: s_cselect_b32 s5, -1, 0
    dd 0xbf0a8916    ; 004b0: s_cmp_lt_u32 s22, 9
    dd 0xbfa2001f    ; 004b4: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 004b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x00601f3e    ; 004bc: v_mad_u32 v2, v62, s15, s24
    dd 0xbf870121    ; 004c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 004c8: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a0f    ; 004d0: v_lshl_add_u32 v2, s15, 5, v2
    dd 0x2608060b    ; 004d8: v_min_u32_e32 v4, s11, v3
    dd 0xbf870112    ; 004dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 004e0: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 004e8: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 004f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260e0a0b    ; 004f4: v_min_u32_e32 v7, s11, v5
    dd 0xd6520004, 0x00010502    ; 004f8: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00500: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040e82    ; 00504: v_lshlrev_b32_e32 v2, 2, v7
    dd 0xd6520002, 0x00010502    ; 00508: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00510: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00514: s_clause 0x1
    dd 0xee05c07c, 0x0000000e, 0x00000004    ; 00518: global_load_b128 v[14:17], v[4:5], off
    dd 0xee05c07c, 0x0000000a, 0x00000002    ; 00524: global_load_b128 v[10:13], v[2:3], off
    dd 0xbfa00008    ; 00530: s_branch 8
    dd 0xca100080, 0x0e0e0080    ; 00534: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10100080    ; 0053c: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x0a0a0080    ; 00544: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 0054c: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xbe8400ff, 0x00000140    ; 00554: s_mov_b32 s4, 0x140
    dd 0xbf870009    ; 0055c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000004, 0x3d540107    ; 00560: v_dual_mov_b32 v7, 0 :: v_dual_bitop2_b32 v61, s4, v1 bitop3:0x54
    dd 0xca100080, 0x08080080    ; 0056c: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xbf88ff83    ; 00574: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02020080    ; 00578: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xca100080, 0x04040080    ; 00580: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbf088a16    ; 00588: s_cmp_gt_u32 s22, 10
    dd 0x980480c1    ; 0058c: s_cselect_b32 s4, -1, 0
    dd 0xbf0a8b16    ; 00590: s_cmp_lt_u32 s22, 11
    dd 0xbfa2001d    ; 00594: s_cbranch_scc1 29
    dd 0xd6350002, 0x00601f3d    ; 00598: v_mad_u32 v2, v61, s15, s24
    dd 0xbf870121    ; 005a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 005a4: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a0f    ; 005ac: v_lshl_add_u32 v2, s15, 5, v2
    dd 0x2608060b    ; 005b4: v_min_u32_e32 v4, s11, v3
    dd 0xbf870112    ; 005b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 005bc: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 005c4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 005cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080a0b    ; 005d0: v_min_u32_e32 v4, s11, v5
    dd 0xd6520032, 0x00010502    ; 005d4: v_lshl_add_u64 v[50:51], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 005dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040882    ; 005e0: v_lshlrev_b32_e32 v2, 2, v4
    dd 0xd6520034, 0x00010502    ; 005e4: v_lshl_add_u64 v[52:53], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 005ec: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 005f0: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00000032    ; 005f4: global_load_b128 v[6:9], v[50:51], off
    dd 0xee05c07c, 0x00000002, 0x00000034    ; 00600: global_load_b128 v[2:5], v[52:53], off
    dd 0xd44a0000, 0x02020080    ; 0060c: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbfc50000    ; 00614: s_wait_xcnt 0x0
    dd 0xbe812000    ; 00618: s_and_saveexec_b32 s1, s0
    dd 0xbf88ff87    ; 0061c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e640280    ; 00620: v_mov_b32_e32 v50, 0
    dd 0xbf880f9f    ; 00624: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340020, 0x00003232    ; 00628: ds_store_b32 v50, v50 offset:32
    dd 0x8c7e017e    ; 00630: s_or_b32 exec_lo, exec_lo, s1
    dd 0xf4004401, 0xf8000028    ; 00634: s_load_b128 s[16:19], s[2:3], 0x28
    dd 0xbf88ff83    ; 0063c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x34000044    ; 00640: v_dual_lshlrev_b32 v68, 2, v0 :: v_dual_mov_b32 v52, 0
    dd 0xbf0d800e    ; 0064c: s_bitcmp1_b32 s14, 0
    dd 0xbf880f9f    ; 00650: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341030, 0x00003444    ; 00654: ds_store_b32 v68, v52 offset:4144
    dd 0xd8341434, 0x00003444    ; 0065c: ds_store_b32 v68, v52 offset:5172
    dd 0xd8341838, 0x00003444    ; 00664: ds_store_b32 v68, v52 offset:6200
    dd 0xd8341c3c, 0x00003444    ; 0066c: ds_store_b32 v68, v52 offset:7228
    dd 0xd8342040, 0x00003444    ; 00674: ds_store_b32 v68, v52 offset:8256
    dd 0xd8342444, 0x00003444    ; 0067c: ds_store_b32 v68, v52 offset:9284
    dd 0xd8342848, 0x00003444    ; 00684: ds_store_b32 v68, v52 offset:10312
    dd 0xd8342c4c, 0x00003444    ; 0068c: ds_store_b32 v68, v52 offset:11340
    dd 0xd8343050, 0x00003444    ; 00694: ds_store_b32 v68, v52 offset:12368
    dd 0xd8343454, 0x00003444    ; 0069c: ds_store_b32 v68, v52 offset:13396
    dd 0xd8343858, 0x00003444    ; 006a4: ds_store_b32 v68, v52 offset:14424
    dd 0xd8343c5c, 0x00003444    ; 006ac: ds_store_b32 v68, v52 offset:15452
    dd 0xd8344060, 0x00003444    ; 006b4: ds_store_b32 v68, v52 offset:16480
    dd 0xd8344464, 0x00003444    ; 006bc: ds_store_b32 v68, v52 offset:17508
    dd 0xd8344868, 0x00003444    ; 006c4: ds_store_b32 v68, v52 offset:18536
    dd 0xd8344c6c, 0x00003444    ; 006cc: ds_store_b32 v68, v52 offset:19564
    dd 0x3678889c    ; 006d4: v_and_b32_e32 v60, 28, v68
    dd 0xbfc50000    ; 006d8: s_wait_xcnt 0x0
    dd 0x9803c109    ; 006dc: s_cselect_b32 s3, s9, -1
    dd 0x8b6a0a7e    ; 006e0: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xbfc60000    ; 006e4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 006e8: s_barrier_signal -1
    dd 0xbf94ffff    ; 006ec: s_barrier_wait 0xffff
    dd 0xbfa414c1    ; 006f0: s_cbranch_vccnz 5313
    dd 0xbfc00001    ; 006f4: s_wait_loadcnt 0x1
    dd 0x36645cff, 0x7fffffff    ; 006f8: v_and_b32_e32 v50, 0x7fffffff, v46
    dd 0xd6350033, 0x00601f01    ; 00700: v_mad_u32 v51, v1, s15, s24
    dd 0xbfc00000    ; 00708: s_wait_loadcnt 0x0
    dd 0x367456ff, 0x7fffffff    ; 0070c: v_and_b32_e32 v58, 0x7fffffff, v43
    dd 0x36845aff, 0x7fffffff    ; 00714: v_and_b32_e32 v66, 0x7fffffff, v45
    dd 0x7c9a6480    ; 0071c: v_cmp_ne_u32_e32 vcc_lo, 0, v50
    dd 0xbf88ff83    ; 00720: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36685eff, 0x7fffffff    ; 00724: v_and_b32_e32 v52, 0x7fffffff, v47
    dd 0xd6560032, 0x04f10b33    ; 0072c: v_lshl_or_b32 v50, v51, 5, v60
    dd 0x025c5c80    ; 00734: v_cndmask_b32_e32 v46, 0, v46, vcc_lo
    dd 0xbf870223    ; 00738: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c9a6880    ; 0073c: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xd6460033, 0x04cd0a0f    ; 00740: v_lshl_add_u32 v51, s15, 5, v51
    dd 0xcf252080, 0x6a2f0082, 0x3854322f    ; 00748: v_dual_cndmask_b32 v47, 0, v47, vcc_lo :: v_dual_bitop2_b32 v56, 2, v50 bitop3:0x54
    dd 0xbf870194    ; 00754: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c825cc1    ; 00758: v_cmp_lt_i32_e32 vcc_lo, -1, v46
    dd 0xd6560033, 0x04f10b33    ; 0075c: v_lshl_or_b32 v51, v51, 5, v60
    dd 0xd5010034, 0x01a9fec1, 0x80000000    ; 00764: v_cndmask_b32_e64 v52, -1, 0x80000000, vcc_lo
    dd 0xbf870194    ; 00770: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c825ec1    ; 00774: v_cmp_lt_i32_e32 vcc_lo, -1, v47
    dd 0x38866681    ; 00778: v_or_b32_e32 v67, 1, v51
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 0077c: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c946403    ; 00788: v_cmp_eq_u32_e32 vcc_lo, s3, v50
    dd 0xbf8700a2    ; 0078c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a5e5f35    ; 00790: v_xor_b32_e32 v47, v53, v47
    dd 0x366a60ff, 0x7fffffff    ; 00794: v_and_b32_e32 v53, 0x7fffffff, v48
    dd 0xd44d0002, 0x02026a80    ; 0079c: v_cmp_ne_u32_e64 s2, 0, v53
    dd 0x3a5c5d34    ; 007a4: v_xor_b32_e32 v46, v52, v46
    dd 0xbf870112    ; 007a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x02300081, 0x34543230    ; 007ac: v_dual_cndmask_b32 v48, 0, v48, s2 :: v_dual_bitop2_b32 v52, 1, v50 bitop3:0x54
    dd 0xd501002e, 0x01a9ff2e, 0xff800000    ; 007b8: v_cndmask_b32_e64 v46, v46, 0xff800000, vcc_lo
    dd 0xd44c0002, 0x0202640c    ; 007c4: v_cmp_gt_u32_e64 s2, s12, v50
    dd 0xbf8701a3    ; 007cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02026803    ; 007d0: v_cmp_eq_u32_e64 s1, s3, v52
    dd 0x38646483    ; 007d8: v_or_b32_e32 v50, 3, v50
    dd 0xd501002e, 0x000a5c80    ; 007dc: v_cndmask_b32_e64 v46, 0, v46, s2
    dd 0xd44c0002, 0x0202680c    ; 007e4: v_cmp_gt_u32_e64 s2, s12, v52
    dd 0x366862ff, 0x7fffffff    ; 007ec: v_and_b32_e32 v52, 0x7fffffff, v49
    dd 0xd501002f, 0x0005ff2f, 0xff800000    ; 007f4: v_cndmask_b32_e64 v47, v47, 0xff800000, s1
    dd 0xbf870194    ; 00800: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010036, 0x01a9012e    ; 00804: v_cndmask_b32_e64 v54, v46, 0, vcc_lo
    dd 0x7c9a6880    ; 0080c: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xbf8704b3    ; 00810: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd501002f, 0x000a5e80    ; 00814: v_cndmask_b32_e64 v47, 0, v47, s2
    dd 0xd4410002, 0x020260c1    ; 0081c: v_cmp_lt_i32_e64 s2, -1, v48
    dd 0xbe8900ff, 0x7fffffff    ; 00824: s_mov_b32 s9, 0x7fffffff
    dd 0xcf252080, 0x6a310009, 0x34402a31    ; 0082c: v_dual_cndmask_b32 v49, 0, v49, vcc_lo :: v_dual_bitop2_b32 v52, s9, v42 bitop3:0x40
    dd 0xd5010037, 0x0005012f    ; 00838: v_cndmask_b32_e64 v55, v47, 0, s1
    dd 0xd5010035, 0x0009fec1, 0x80000000    ; 00840: v_cndmask_b32_e64 v53, -1, 0x80000000, s2
    dd 0xbf870193    ; 0084c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c8262c1    ; 00850: v_cmp_lt_i32_e32 vcc_lo, -1, v49
    dd 0x28726f36    ; 00854: v_max_u32_e32 v57, v54, v55
    dd 0xbf870133    ; 00858: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a606135    ; 0085c: v_xor_b32_e32 v48, v53, v48
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00860: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a6880    ; 0086c: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xcf252080, 0x6a2a0135, 0x3114312a    ; 00870: v_dual_cndmask_b32 v42, 0, v42, vcc_lo :: v_dual_bitop2_b32 v49, v53, v49 bitop3:0x14
    dd 0x7c947003    ; 0087c: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0xbf870122    ; 00880: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x020254c1    ; 00884: v_cmp_lt_i32_e64 s1, -1, v42
    dd 0xd5010030, 0x01a9ff30, 0xff800000    ; 0088c: v_cndmask_b32_e64 v48, v48, 0xff800000, vcc_lo
    dd 0xd5010034, 0x0005fec1, 0x80000000    ; 00898: v_cndmask_b32_e64 v52, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202700c    ; 008a4: v_cmp_gt_u32_e64 s1, s12, v56
    dd 0xbf870121    ; 008ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x01300134, 0x2a142a30    ; 008b0: v_dual_cndmask_b32 v48, 0, v48, s1 :: v_dual_bitop2_b32 v42, v52, v42 bitop3:0x14
    dd 0xd44a0001, 0x02026403    ; 008bc: v_cmp_eq_u32_e64 s1, s3, v50
    dd 0xd5010034, 0x01a90130    ; 008c4: v_cndmask_b32_e64 v52, v48, 0, vcc_lo
    dd 0xbf870232    ; 008cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010031, 0x0005ff31, 0xff800000    ; 008d0: v_cndmask_b32_e64 v49, v49, 0xff800000, s1
    dd 0x7c98640c    ; 008dc: v_cmp_gt_u32_e32 vcc_lo, s12, v50
    dd 0x26646f36    ; 008e0: v_min_u32_e32 v50, v54, v55
    dd 0x286a6939    ; 008e4: v_max_u32_e32 v53, v57, v52
    dd 0xd6210036, 0x04d26f36    ; 008e8: v_med3_u32 v54, v54, v55, v52
    dd 0x02626280    ; 008f0: v_cndmask_b32_e32 v49, 0, v49, vcc_lo
    dd 0x7c946603    ; 008f4: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf8701b2    ; 008f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010038, 0x00050131    ; 008fc: v_cndmask_b32_e64 v56, v49, 0, s1
    dd 0xd501002a, 0x01a9ff2a, 0xff800000    ; 00904: v_cndmask_b32_e64 v42, v42, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202660c    ; 00910: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x266e7135    ; 00918: v_min_u32_e32 v55, v53, v56
    dd 0x286a7135    ; 0091c: v_max_u32_e32 v53, v53, v56
    dd 0xbf870193    ; 00920: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501002a, 0x00065480    ; 00924: v_cndmask_b32_e64 v42, 0, v42, s1
    dd 0x286c6f36    ; 0092c: v_max_u32_e32 v54, v54, v55
    dd 0xbf8701b2    ; 00930: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010038, 0x01a9012a    ; 00934: v_cndmask_b32_e64 v56, v42, 0, vcc_lo
    dd 0x7c9a7480    ; 0093c: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x367458ff, 0x7fffffff    ; 00940: v_and_b32_e32 v58, 0x7fffffff, v44
    dd 0x28767135    ; 00948: v_max_u32_e32 v59, v53, v56
    dd 0x02565680    ; 0094c: v_cndmask_b32_e32 v43, 0, v43, vcc_lo
    dd 0x266a7135    ; 00950: v_min_u32_e32 v53, v53, v56
    dd 0xbf870232    ; 00954: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c8256c1    ; 00958: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 0095c: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 00968: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746b36    ; 0096c: v_max_u32_e32 v58, v54, v53
    dd 0xbf870093    ; 00970: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a2c0138, 0x2b142b2c    ; 00974: v_dual_cndmask_b32 v44, 0, v44, vcc_lo :: v_dual_bitop2_b32 v43, v56, v43 bitop3:0x14
    dd 0x7c8258c1    ; 00980: v_cmp_lt_i32_e32 vcc_lo, -1, v44
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 00984: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 00990: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846682    ; 00994: v_or_b32_e32 v66, 2, v51
    dd 0x38666683    ; 00998: v_or_b32_e32 v51, 3, v51
    dd 0xbf870124    ; 0099c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a2d0138, 0x2c142c2d    ; 009a0: v_dual_cndmask_b32 v45, 0, v45, vcc_lo :: v_dual_bitop2_b32 v44, v56, v44 bitop3:0x14
    dd 0x7c948603    ; 009ac: v_cmp_eq_u32_e32 vcc_lo, s3, v67
    dd 0xd4410001, 0x02025ac1    ; 009b0: v_cmp_lt_i32_e64 s1, -1, v45
    dd 0xd501002b, 0x01a9ff2b, 0xff800000    ; 009b8: v_cndmask_b32_e64 v43, v43, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 009c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x0005fec1, 0x80000000    ; 009c8: v_cndmask_b32_e64 v56, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202860c    ; 009d4: v_cmp_gt_u32_e64 s1, s12, v67
    dd 0xcf252080, 0x012b0138, 0x2d142d2b    ; 009dc: v_dual_cndmask_b32 v43, 0, v43, s1 :: v_dual_bitop2_b32 v45, v56, v45 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 009e8: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xbf870112    ; 009f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010038, 0x01a9012b    ; 009f4: v_cndmask_b32_e64 v56, v43, 0, vcc_lo
    dd 0xd501002c, 0x0005ff2c, 0xff800000    ; 009fc: v_cndmask_b32_e64 v44, v44, 0xff800000, s1
    dd 0x7c98840c    ; 00a08: v_cmp_gt_u32_e32 vcc_lo, s12, v66
    dd 0xbf870223    ; 00a0c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x2884713b    ; 00a10: v_max_u32_e32 v66, v59, v56
    dd 0x2670713b    ; 00a14: v_min_u32_e32 v56, v59, v56
    dd 0x02585880    ; 00a18: v_cndmask_b32_e32 v44, 0, v44, vcc_lo
    dd 0x7c946603    ; 00a1c: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870002    ; 00a20: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd501003b, 0x0005012c    ; 00a24: v_cndmask_b32_e64 v59, v44, 0, s1
    dd 0xd501002d, 0x01a9ff2d, 0xff800000    ; 00a2c: v_cndmask_b32_e64 v45, v45, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202660c    ; 00a38: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x26666939    ; 00a40: v_min_u32_e32 v51, v57, v52
    dd 0x2868713a    ; 00a44: v_max_u32_e32 v52, v58, v56
    dd 0x28727742    ; 00a48: v_max_u32_e32 v57, v66, v59
    dd 0x26767742    ; 00a4c: v_min_u32_e32 v59, v66, v59
    dd 0xd501002d, 0x00065a80    ; 00a50: v_cndmask_b32_e64 v45, 0, v45, s1
    dd 0xd6210032, 0x04de6732    ; 00a58: v_med3_u32 v50, v50, v51, v55
    dd 0x26666b36    ; 00a60: v_min_u32_e32 v51, v54, v53
    dd 0x266a713a    ; 00a64: v_min_u32_e32 v53, v58, v56
    dd 0x286c7734    ; 00a68: v_max_u32_e32 v54, v52, v59
    dd 0xd5010042, 0x01a9012d    ; 00a6c: v_cndmask_b32_e64 v66, v45, 0, vcc_lo
    dd 0xbf8701a3    ; 00a74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d66732    ; 00a78: v_max3_u32 v50, v50, v51, v53
    dd 0x266a7734    ; 00a80: v_min_u32_e32 v53, v52, v59
    dd 0x266e8539    ; 00a84: v_min_u32_e32 v55, v57, v66
    dd 0x28688539    ; 00a88: v_max_u32_e32 v52, v57, v66
    dd 0xbf870122    ; 00a8c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26706f36    ; 00a90: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 00a94: v_max_u32_e32 v51, v54, v55
    dd 0xd61e0032, 0x04e26b32    ; 00a98: v_max3_u32 v50, v50, v53, v56
    dd 0x8b017e08    ; 00aa0: s_and_b32 s1, s8, exec_lo
    dd 0xbfa100f3    ; 00aa4: s_cbranch_scc0 243
    dd 0xbfc00001    ; 00aa8: s_wait_loadcnt 0x1
    dd 0x366a4cff, 0x7fffffff    ; 00aac: v_and_b32_e32 v53, 0x7fffffff, v38
    dd 0xd6350037, 0x00601f41    ; 00ab4: v_mad_u32 v55, v65, s15, s24
    dd 0xbf8704a2    ; 00abc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 00ac0: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 00ac4: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a260001, 0x36402726    ; 00acc: v_dual_cndmask_b32 v38, 0, v38, vcc_lo :: v_dual_bitop2_b32 v54, s1, v39 bitop3:0x40
    dd 0xbf870211    ; 00ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 00adc: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 00ae0: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x024e4e80    ; 00ae8: v_cndmask_b32_e32 v39, 0, v39, vcc_lo
    dd 0xbf870194    ; 00aec: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c824cc1    ; 00af0: v_cmp_lt_i32_e32 vcc_lo, -1, v38
    dd 0x38746c81    ; 00af4: v_or_b32_e32 v58, 1, v54
    dd 0xd44c0002, 0x02026c0c    ; 00af8: v_cmp_gt_u32_e64 s2, s12, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00b00: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c824ec1    ; 00b0c: v_cmp_lt_i32_e32 vcc_lo, -1, v39
    dd 0xbf870194    ; 00b10: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02027403    ; 00b14: v_cmp_eq_u32_e64 s1, s3, v58
    dd 0x3a4c4d35    ; 00b1c: v_xor_b32_e32 v38, v53, v38
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 00b20: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 00b2c: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf870212    ; 00b30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a4e4f38    ; 00b34: v_xor_b32_e32 v39, v56, v39
    dd 0xd5010026, 0x01a9ff26, 0xff800000    ; 00b38: v_cndmask_b32_e64 v38, v38, 0xff800000, vcc_lo
    dd 0x367250ff, 0x7fffffff    ; 00b44: v_and_b32_e32 v57, 0x7fffffff, v40
    dd 0xbfc00000    ; 00b4c: s_wait_loadcnt 0x0
    dd 0x367044ff, 0x7fffffff    ; 00b50: v_and_b32_e32 v56, 0x7fffffff, v34
    dd 0xd5010027, 0x0005ff27, 0xff800000    ; 00b58: v_cndmask_b32_e64 v39, v39, 0xff800000, s1
    dd 0xd5010026, 0x000a4c80    ; 00b64: v_cndmask_b32_e64 v38, 0, v38, s2
    dd 0xd44d0002, 0x02027280    ; 00b6c: v_cmp_ne_u32_e64 s2, 0, v57
    dd 0xbf870112    ; 00b74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x01a90126    ; 00b78: v_cndmask_b32_e64 v57, v38, 0, vcc_lo
    dd 0xd5010028, 0x000a5080    ; 00b80: v_cndmask_b32_e64 v40, 0, v40, s2
    dd 0xd44c0002, 0x0202740c    ; 00b88: v_cmp_gt_u32_e64 s2, s12, v58
    dd 0x366a52ff, 0x7fffffff    ; 00b90: v_and_b32_e32 v53, 0x7fffffff, v41
    dd 0xbf870004    ; 00b98: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26767334    ; 00b9c: v_min_u32_e32 v59, v52, v57
    dd 0xbf88ff83    ; 00ba0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687334    ; 00ba4: v_max_u32_e32 v52, v52, v57
    dd 0xd5010027, 0x000a4e80    ; 00ba8: v_cndmask_b32_e64 v39, 0, v39, s2
    dd 0x7c9a6a80    ; 00bb0: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28727733    ; 00bb4: v_max_u32_e32 v57, v51, v59
    dd 0x26667733    ; 00bb8: v_min_u32_e32 v51, v51, v59
    dd 0xbf8701b4    ; 00bbc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501003a, 0x00050127    ; 00bc0: v_cndmask_b32_e64 v58, v39, 0, s1
    dd 0x02525280    ; 00bc8: v_cndmask_b32_e32 v41, 0, v41, vcc_lo
    dd 0x7c8250c1    ; 00bcc: v_cmp_lt_i32_e32 vcc_lo, -1, v40
    dd 0x26847534    ; 00bd0: v_min_u32_e32 v66, v52, v58
    dd 0x28687534    ; 00bd4: v_max_u32_e32 v52, v52, v58
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00bd8: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a7080    ; 00be4: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0x38706c82    ; 00be8: v_or_b32_e32 v56, 2, v54
    dd 0x26768539    ; 00bec: v_min_u32_e32 v59, v57, v66
    dd 0x28728539    ; 00bf0: v_max_u32_e32 v57, v57, v66
    dd 0xcf252080, 0x6a220135, 0x28142822    ; 00bf4: v_dual_cndmask_b32 v34, 0, v34, vcc_lo :: v_dual_bitop2_b32 v40, v53, v40 bitop3:0x14
    dd 0x7c8252c1    ; 00c00: v_cmp_lt_i32_e32 vcc_lo, -1, v41
    dd 0xd44c0001, 0x0202700c    ; 00c04: v_cmp_gt_u32_e64 s1, s12, v56
    dd 0xd61e0032, 0x04ee6732    ; 00c0c: v_max3_u32 v50, v50, v51, v59
    dd 0x38666c83    ; 00c14: v_or_b32_e32 v51, 3, v54
    dd 0x367448ff, 0x7fffffff    ; 00c18: v_and_b32_e32 v58, 0x7fffffff, v36
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00c20: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c947003    ; 00c2c: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0x367046ff, 0x7fffffff    ; 00c30: v_and_b32_e32 v56, 0x7fffffff, v35
    dd 0x36844aff, 0x7fffffff    ; 00c38: v_and_b32_e32 v66, 0x7fffffff, v37
    dd 0xbf870134    ; 00c40: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a525335    ; 00c44: v_xor_b32_e32 v41, v53, v41
    dd 0xd5010028, 0x01a9ff28, 0xff800000    ; 00c48: v_cndmask_b32_e64 v40, v40, 0xff800000, vcc_lo
    dd 0xd6460035, 0x04dd0a0f    ; 00c54: v_lshl_add_u32 v53, s15, 5, v55
    dd 0xd5010028, 0x00065080    ; 00c5c: v_cndmask_b32_e64 v40, 0, v40, s1
    dd 0xd4410001, 0x020244c1    ; 00c64: v_cmp_lt_i32_e64 s1, -1, v34
    dd 0xbf870193    ; 00c6c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6560035, 0x04f10b35    ; 00c70: v_lshl_or_b32 v53, v53, 5, v60
    dd 0xd5010037, 0x01a90128    ; 00c78: v_cndmask_b32_e64 v55, v40, 0, vcc_lo
    dd 0x7c946603    ; 00c80: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870004    ; 00c84: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010036, 0x0005fec1, 0x80000000    ; 00c88: v_cndmask_b32_e64 v54, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202660c    ; 00c94: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x38866a81    ; 00c9c: v_or_b32_e32 v67, 1, v53
    dd 0x28666f34    ; 00ca0: v_max_u32_e32 v51, v52, v55
    dd 0xd5010029, 0x01a9ff29, 0xff800000    ; 00ca4: v_cndmask_b32_e64 v41, v41, 0xff800000, vcc_lo
    dd 0x3a444536    ; 00cb0: v_xor_b32_e32 v34, v54, v34
    dd 0x266c6f34    ; 00cb4: v_min_u32_e32 v54, v52, v55
    dd 0xbf8701a3    ; 00cb8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010029, 0x00065280    ; 00cbc: v_cndmask_b32_e64 v41, 0, v41, s1
    dd 0xd44a0001, 0x02026a03    ; 00cc4: v_cmp_eq_u32_e64 s1, s3, v53
    dd 0x28686d39    ; 00ccc: v_max_u32_e32 v52, v57, v54
    dd 0x266c6d39    ; 00cd0: v_min_u32_e32 v54, v57, v54
    dd 0xbf870214    ; 00cd4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90129    ; 00cd8: v_cndmask_b32_e64 v55, v41, 0, vcc_lo
    dd 0xd5010022, 0x0005ff22, 0xff800000    ; 00ce0: v_cndmask_b32_e64 v34, v34, 0xff800000, s1
    dd 0x7c986a0c    ; 00cec: v_cmp_gt_u32_e32 vcc_lo, s12, v53
    dd 0xbf870223    ; 00cf0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26726f33    ; 00cf4: v_min_u32_e32 v57, v51, v55
    dd 0x28666f33    ; 00cf8: v_max_u32_e32 v51, v51, v55
    dd 0x02444480    ; 00cfc: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c9a7080    ; 00d00: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0xbf870224    ; 00d04: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28707334    ; 00d08: v_max_u32_e32 v56, v52, v57
    dd 0x26687334    ; 00d0c: v_min_u32_e32 v52, v52, v57
    dd 0xd5010037, 0x00050122    ; 00d10: v_cndmask_b32_e64 v55, v34, 0, s1
    dd 0x02464680    ; 00d18: v_cndmask_b32_e32 v35, 0, v35, vcc_lo
    dd 0xbf870193    ; 00d1c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26d32    ; 00d20: v_max3_u32 v50, v50, v54, v52
    dd 0x28766f33    ; 00d28: v_max_u32_e32 v59, v51, v55
    dd 0xbf8701c3    ; 00d2c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8246c1    ; 00d30: v_cmp_lt_i32_e32 vcc_lo, -1, v35
    dd 0x26666f33    ; 00d34: v_min_u32_e32 v51, v51, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 00d38: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 00d44: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746738    ; 00d48: v_max_u32_e32 v58, v56, v51
    dd 0x26666738    ; 00d4c: v_min_u32_e32 v51, v56, v51
    dd 0xbf870094    ; 00d50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a240137, 0x23142324    ; 00d54: v_dual_cndmask_b32 v36, 0, v36, vcc_lo :: v_dual_bitop2_b32 v35, v55, v35 bitop3:0x14
    dd 0x7c8248c1    ; 00d60: v_cmp_lt_i32_e32 vcc_lo, -1, v36
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 00d64: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 00d70: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846a82    ; 00d74: v_or_b32_e32 v66, 2, v53
    dd 0x386a6a83    ; 00d78: v_or_b32_e32 v53, 3, v53
    dd 0xbf870124    ; 00d7c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a250137, 0x24142425    ; 00d80: v_dual_cndmask_b32 v37, 0, v37, vcc_lo :: v_dual_bitop2_b32 v36, v55, v36 bitop3:0x14
    dd 0x7c948603    ; 00d8c: v_cmp_eq_u32_e32 vcc_lo, s3, v67
    dd 0xd4410001, 0x02024ac1    ; 00d90: v_cmp_lt_i32_e64 s1, -1, v37
    dd 0xd5010023, 0x01a9ff23, 0xff800000    ; 00d98: v_cndmask_b32_e64 v35, v35, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 00da4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 00da8: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202860c    ; 00db4: v_cmp_gt_u32_e64 s1, s12, v67
    dd 0xcf252080, 0x01230137, 0x25142523    ; 00dbc: v_dual_cndmask_b32 v35, 0, v35, s1 :: v_dual_bitop2_b32 v37, v55, v37 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 00dc8: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xbf870112    ; 00dd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x01a90123    ; 00dd4: v_cndmask_b32_e64 v55, v35, 0, vcc_lo
    dd 0xd5010024, 0x0005ff24, 0xff800000    ; 00ddc: v_cndmask_b32_e64 v36, v36, 0xff800000, s1
    dd 0x7c98840c    ; 00de8: v_cmp_gt_u32_e32 vcc_lo, s12, v66
    dd 0xbf870223    ; 00dec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28846f3b    ; 00df0: v_max_u32_e32 v66, v59, v55
    dd 0x266e6f3b    ; 00df4: v_min_u32_e32 v55, v59, v55
    dd 0x02484880    ; 00df8: v_cndmask_b32_e32 v36, 0, v36, vcc_lo
    dd 0x7c946a03    ; 00dfc: v_cmp_eq_u32_e32 vcc_lo, s3, v53
    dd 0xbf870193    ; 00e00: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26686f3a    ; 00e04: v_min_u32_e32 v52, v58, v55
    dd 0xd501003b, 0x00050124    ; 00e08: v_cndmask_b32_e64 v59, v36, 0, s1
    dd 0xd5010025, 0x01a9ff25, 0xff800000    ; 00e10: v_cndmask_b32_e64 v37, v37, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026a0c    ; 00e1c: v_cmp_gt_u32_e64 s1, s12, v53
    dd 0x286a6f3a    ; 00e24: v_max_u32_e32 v53, v58, v55
    dd 0xd61e0032, 0x04d26732    ; 00e28: v_max3_u32 v50, v50, v51, v52
    dd 0x28727742    ; 00e30: v_max_u32_e32 v57, v66, v59
    dd 0x26767742    ; 00e34: v_min_u32_e32 v59, v66, v59
    dd 0xd5010025, 0x00064a80    ; 00e38: v_cndmask_b32_e64 v37, 0, v37, s1
    dd 0xbf870112    ; 00e40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x286c7735    ; 00e44: v_max_u32_e32 v54, v53, v59
    dd 0xd5010042, 0x01a90125    ; 00e48: v_cndmask_b32_e64 v66, v37, 0, vcc_lo
    dd 0x266a7735    ; 00e50: v_min_u32_e32 v53, v53, v59
    dd 0xbf870122    ; 00e54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x266e8539    ; 00e58: v_min_u32_e32 v55, v57, v66
    dd 0x28688539    ; 00e5c: v_max_u32_e32 v52, v57, v66
    dd 0x26706f36    ; 00e60: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 00e64: v_max_u32_e32 v51, v54, v55
    dd 0xbf870002    ; 00e68: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e0032, 0x04e26b32    ; 00e6c: v_max3_u32 v50, v50, v53, v56
    dd 0x388602ff, 0x000000a0    ; 00e74: v_or_b32_e32 v67, 0xa0, v1
    dd 0x8b017e07    ; 00e7c: s_and_b32 s1, s7, exec_lo
    dd 0xbfa101ed    ; 00e80: s_cbranch_scc0 493
    dd 0xbfc00001    ; 00e84: s_wait_loadcnt 0x1
    dd 0x366a3cff, 0x7fffffff    ; 00e88: v_and_b32_e32 v53, 0x7fffffff, v30
    dd 0xd6350037, 0x00601f40    ; 00e90: v_mad_u32 v55, v64, s15, s24
    dd 0xbfc00000    ; 00e98: s_wait_loadcnt 0x0
    dd 0x36843aff, 0x7fffffff    ; 00e9c: v_and_b32_e32 v66, 0x7fffffff, v29
    dd 0xbf8704a3    ; 00ea4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 00ea8: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 00eac: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a1e0001, 0x36401f1e    ; 00eb4: v_dual_cndmask_b32 v30, 0, v30, vcc_lo :: v_dual_bitop2_b32 v54, s1, v31 bitop3:0x40
    dd 0xbf870231    ; 00ec0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 00ec4: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 00ec8: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x023e3e80    ; 00ed0: v_cndmask_b32_e32 v31, 0, v31, vcc_lo
    dd 0x7c823cc1    ; 00ed4: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xbf870243    ; 00ed8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38726c81    ; 00edc: v_or_b32_e32 v57, 1, v54
    dd 0xd44c0002, 0x02026c0c    ; 00ee0: v_cmp_gt_u32_e64 s2, s12, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00ee8: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c823ec1    ; 00ef4: v_cmp_lt_i32_e32 vcc_lo, -1, v31
    dd 0xd44a0001, 0x02027203    ; 00ef8: v_cmp_eq_u32_e64 s1, s3, v57
    dd 0xbf870133    ; 00f00: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a3c3d35    ; 00f04: v_xor_b32_e32 v30, v53, v30
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 00f08: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 00f14: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0x3a3e3f37    ; 00f18: v_xor_b32_e32 v31, v55, v31
    dd 0xbf870234    ; 00f1c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd501001e, 0x01a9ff1e, 0xff800000    ; 00f20: v_cndmask_b32_e64 v30, v30, 0xff800000, vcc_lo
    dd 0x367040ff, 0x7fffffff    ; 00f2c: v_and_b32_e32 v56, 0x7fffffff, v32
    dd 0x366e34ff, 0x7fffffff    ; 00f34: v_and_b32_e32 v55, 0x7fffffff, v26
    dd 0xd501001f, 0x0005ff1f, 0xff800000    ; 00f3c: v_cndmask_b32_e64 v31, v31, 0xff800000, s1
    dd 0xbf870214    ; 00f48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501001e, 0x000a3c80    ; 00f4c: v_cndmask_b32_e64 v30, 0, v30, s2
    dd 0xd44d0002, 0x02027080    ; 00f54: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xbf870112    ; 00f5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010038, 0x01a9011e    ; 00f60: v_cndmask_b32_e64 v56, v30, 0, vcc_lo
    dd 0xd5010020, 0x000a4080    ; 00f68: v_cndmask_b32_e64 v32, 0, v32, s2
    dd 0xd44c0002, 0x0202720c    ; 00f70: v_cmp_gt_u32_e64 s2, s12, v57
    dd 0x366a42ff, 0x7fffffff    ; 00f78: v_and_b32_e32 v53, 0x7fffffff, v33
    dd 0xbf870004    ; 00f80: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26747134    ; 00f84: v_min_u32_e32 v58, v52, v56
    dd 0xbf88ff83    ; 00f88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687134    ; 00f8c: v_max_u32_e32 v52, v52, v56
    dd 0xd501001f, 0x000a3e80    ; 00f90: v_cndmask_b32_e64 v31, 0, v31, s2
    dd 0x7c9a6a80    ; 00f98: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28707533    ; 00f9c: v_max_u32_e32 v56, v51, v58
    dd 0x26667533    ; 00fa0: v_min_u32_e32 v51, v51, v58
    dd 0xbf8701b4    ; 00fa4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010039, 0x0005011f    ; 00fa8: v_cndmask_b32_e64 v57, v31, 0, s1
    dd 0x02424280    ; 00fb0: v_cndmask_b32_e32 v33, 0, v33, vcc_lo
    dd 0x7c8240c1    ; 00fb4: v_cmp_lt_i32_e32 vcc_lo, -1, v32
    dd 0x26767334    ; 00fb8: v_min_u32_e32 v59, v52, v57
    dd 0x28687334    ; 00fbc: v_max_u32_e32 v52, v52, v57
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00fc0: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a6e80    ; 00fcc: v_cmp_ne_u32_e32 vcc_lo, 0, v55
    dd 0x386e6c82    ; 00fd0: v_or_b32_e32 v55, 2, v54
    dd 0x26747738    ; 00fd4: v_min_u32_e32 v58, v56, v59
    dd 0x386c6c83    ; 00fd8: v_or_b32_e32 v54, 3, v54
    dd 0xcf252080, 0x6a1a0135, 0x2014201a    ; 00fdc: v_dual_cndmask_b32 v26, 0, v26, vcc_lo :: v_dual_bitop2_b32 v32, v53, v32 bitop3:0x14
    dd 0x7c8242c1    ; 00fe8: v_cmp_lt_i32_e32 vcc_lo, -1, v33
    dd 0xd44c0001, 0x02026e0c    ; 00fec: v_cmp_gt_u32_e64 s1, s12, v55
    dd 0xd61e0032, 0x04ea6732    ; 00ff4: v_max3_u32 v50, v50, v51, v58
    dd 0xd6350033, 0x00601f43    ; 00ffc: v_mad_u32 v51, v67, s15, s24
    dd 0x367236ff, 0x7fffffff    ; 01004: v_and_b32_e32 v57, 0x7fffffff, v27
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 0100c: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c946e03    ; 01018: v_cmp_eq_u32_e32 vcc_lo, s3, v55
    dd 0x28707738    ; 0101c: v_max_u32_e32 v56, v56, v59
    dd 0x367438ff, 0x7fffffff    ; 01020: v_and_b32_e32 v58, 0x7fffffff, v28
    dd 0xbf870134    ; 01028: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a424335    ; 0102c: v_xor_b32_e32 v33, v53, v33
    dd 0xd5010020, 0x01a9ff20, 0xff800000    ; 01030: v_cndmask_b32_e64 v32, v32, 0xff800000, vcc_lo
    dd 0xd6560033, 0x04f10b33    ; 0103c: v_lshl_or_b32 v51, v51, 5, v60
    dd 0xd5010020, 0x00064080    ; 01044: v_cndmask_b32_e64 v32, 0, v32, s1
    dd 0xd4410001, 0x020234c1    ; 0104c: v_cmp_lt_i32_e64 s1, -1, v26
    dd 0xbf870193    ; 01054: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x388a6681    ; 01058: v_or_b32_e32 v69, 1, v51
    dd 0xd5010037, 0x01a90120    ; 0105c: v_cndmask_b32_e64 v55, v32, 0, vcc_lo
    dd 0x7c946c03    ; 01064: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf8701b4    ; 01068: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010035, 0x0005fec1, 0x80000000    ; 0106c: v_cndmask_b32_e64 v53, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026c0c    ; 01078: v_cmp_gt_u32_e64 s1, s12, v54
    dd 0xd5010021, 0x01a9ff21, 0xff800000    ; 01080: v_cndmask_b32_e64 v33, v33, 0xff800000, vcc_lo
    dd 0x3a343535    ; 0108c: v_xor_b32_e32 v26, v53, v26
    dd 0x266a6f34    ; 01090: v_min_u32_e32 v53, v52, v55
    dd 0x28686f34    ; 01094: v_max_u32_e32 v52, v52, v55
    dd 0xbf870224    ; 01098: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010021, 0x00064280    ; 0109c: v_cndmask_b32_e64 v33, 0, v33, s1
    dd 0xd44a0001, 0x02026603    ; 010a4: v_cmp_eq_u32_e64 s1, s3, v51
    dd 0x286c6b38    ; 010ac: v_max_u32_e32 v54, v56, v53
    dd 0x266a6b38    ; 010b0: v_min_u32_e32 v53, v56, v53
    dd 0xbf870214    ; 010b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90121    ; 010b8: v_cndmask_b32_e64 v55, v33, 0, vcc_lo
    dd 0xd501001a, 0x0005ff1a, 0xff800000    ; 010c0: v_cndmask_b32_e64 v26, v26, 0xff800000, s1
    dd 0x7c98660c    ; 010cc: v_cmp_gt_u32_e32 vcc_lo, s12, v51
    dd 0xbf870223    ; 010d0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26706f34    ; 010d4: v_min_u32_e32 v56, v52, v55
    dd 0x28686f34    ; 010d8: v_max_u32_e32 v52, v52, v55
    dd 0x02343480    ; 010dc: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c9a7280    ; 010e0: v_cmp_ne_u32_e32 vcc_lo, 0, v57
    dd 0xbf870194    ; 010e4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28727136    ; 010e8: v_max_u32_e32 v57, v54, v56
    dd 0xd5010037, 0x0005011a    ; 010ec: v_cndmask_b32_e64 v55, v26, 0, s1
    dd 0x02363680    ; 010f4: v_cndmask_b32_e32 v27, 0, v27, vcc_lo
    dd 0xbf870112    ; 010f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28766f34    ; 010fc: v_max_u32_e32 v59, v52, v55
    dd 0x7c8236c1    ; 01100: v_cmp_lt_i32_e32 vcc_lo, -1, v27
    dd 0x26686f34    ; 01104: v_min_u32_e32 v52, v52, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01108: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 01114: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0xbf870193    ; 01118: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28746939    ; 0111c: v_max_u32_e32 v58, v57, v52
    dd 0xcf252080, 0x6a1c0137, 0x1b141b1c    ; 01120: v_dual_cndmask_b32 v28, 0, v28, vcc_lo :: v_dual_bitop2_b32 v27, v55, v27 bitop3:0x14
    dd 0xbf870251    ; 0112c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8238c1    ; 01130: v_cmp_lt_i32_e32 vcc_lo, -1, v28
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01134: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 01140: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846682    ; 01144: v_or_b32_e32 v66, 2, v51
    dd 0x38666683    ; 01148: v_or_b32_e32 v51, 3, v51
    dd 0xcf252080, 0x6a1d0137, 0x1c141c1d    ; 0114c: v_dual_cndmask_b32 v29, 0, v29, vcc_lo :: v_dual_bitop2_b32 v28, v55, v28 bitop3:0x14
    dd 0x7c948a03    ; 01158: v_cmp_eq_u32_e32 vcc_lo, s3, v69
    dd 0xbf870122    ; 0115c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02023ac1    ; 01160: v_cmp_lt_i32_e64 s1, -1, v29
    dd 0xd501001b, 0x01a9ff1b, 0xff800000    ; 01168: v_cndmask_b32_e64 v27, v27, 0xff800000, vcc_lo
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 01174: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028a0c    ; 01180: v_cmp_gt_u32_e64 s1, s12, v69
    dd 0xbf870121    ; 01188: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x011b0137, 0x1d141d1b    ; 0118c: v_dual_cndmask_b32 v27, 0, v27, s1 :: v_dual_bitop2_b32 v29, v55, v29 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 01198: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xd5010037, 0x01a9011b    ; 011a0: v_cndmask_b32_e64 v55, v27, 0, vcc_lo
    dd 0xbf8701a2    ; 011a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd501001c, 0x0005ff1c, 0xff800000    ; 011ac: v_cndmask_b32_e64 v28, v28, 0xff800000, s1
    dd 0x7c98840c    ; 011b8: v_cmp_gt_u32_e32 vcc_lo, s12, v66
    dd 0x28846f3b    ; 011bc: v_max_u32_e32 v66, v59, v55
    dd 0x266e6f3b    ; 011c0: v_min_u32_e32 v55, v59, v55
    dd 0xbf870124    ; 011c4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02383880    ; 011c8: v_cndmask_b32_e32 v28, 0, v28, vcc_lo
    dd 0x7c946603    ; 011cc: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xd501003b, 0x0005011c    ; 011d0: v_cndmask_b32_e64 v59, v28, 0, s1
    dd 0xd501001d, 0x01a9ff1d, 0xff800000    ; 011d8: v_cndmask_b32_e64 v29, v29, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202660c    ; 011e4: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x26667136    ; 011ec: v_min_u32_e32 v51, v54, v56
    dd 0x286c6f3a    ; 011f0: v_max_u32_e32 v54, v58, v55
    dd 0x28707742    ; 011f4: v_max_u32_e32 v56, v66, v59
    dd 0x26767742    ; 011f8: v_min_u32_e32 v59, v66, v59
    dd 0xd501001d, 0x00063a80    ; 011fc: v_cndmask_b32_e64 v29, 0, v29, s1
    dd 0xd61e0032, 0x04ce6b32    ; 01204: v_max3_u32 v50, v50, v53, v51
    dd 0x26666939    ; 0120c: v_min_u32_e32 v51, v57, v52
    dd 0x26686f3a    ; 01210: v_min_u32_e32 v52, v58, v55
    dd 0x286a7736    ; 01214: v_max_u32_e32 v53, v54, v59
    dd 0xd5010042, 0x01a9011d    ; 01218: v_cndmask_b32_e64 v66, v29, 0, vcc_lo
    dd 0x266c7736    ; 01220: v_min_u32_e32 v54, v54, v59
    dd 0xbf870194    ; 01224: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26732    ; 01228: v_max3_u32 v50, v50, v51, v52
    dd 0x266e8538    ; 01230: v_min_u32_e32 v55, v56, v66
    dd 0x28688538    ; 01234: v_max_u32_e32 v52, v56, v66
    dd 0xbf870122    ; 01238: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26726f35    ; 0123c: v_min_u32_e32 v57, v53, v55
    dd 0x28666f35    ; 01240: v_max_u32_e32 v51, v53, v55
    dd 0xd61e0032, 0x04e66d32    ; 01244: v_max3_u32 v50, v50, v54, v57
    dd 0x8b017e06    ; 0124c: s_and_b32 s1, s6, exec_lo
    dd 0xbfa200fb    ; 01250: s_cbranch_scc1 251
    dd 0x388402ff, 0x00000120    ; 01254: v_or_b32_e32 v66, 0x120, v1
    dd 0x8b017e05    ; 0125c: s_and_b32 s1, s5, exec_lo
    dd 0xbfa101ee    ; 01260: s_cbranch_scc0 494
    dd 0xbfc00001    ; 01264: s_wait_loadcnt 0x1
    dd 0x366a1cff, 0x7fffffff    ; 01268: v_and_b32_e32 v53, 0x7fffffff, v14
    dd 0xd6350037, 0x00601f3e    ; 01270: v_mad_u32 v55, v62, s15, s24
    dd 0xbfc00000    ; 01278: s_wait_loadcnt 0x0
    dd 0x368a1aff, 0x7fffffff    ; 0127c: v_and_b32_e32 v69, 0x7fffffff, v13
    dd 0xbf8704a3    ; 01284: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 01288: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 0128c: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a0e0001, 0x36400f0e    ; 01294: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_bitop2_b32 v54, s1, v15 bitop3:0x40
    dd 0xbf870231    ; 012a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 012a4: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 012a8: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x021e1e80    ; 012b0: v_cndmask_b32_e32 v15, 0, v15, vcc_lo
    dd 0x7c821cc1    ; 012b4: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xbf870243    ; 012b8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38726c81    ; 012bc: v_or_b32_e32 v57, 1, v54
    dd 0xd44c0002, 0x02026c0c    ; 012c0: v_cmp_gt_u32_e64 s2, s12, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 012c8: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c821ec1    ; 012d4: v_cmp_lt_i32_e32 vcc_lo, -1, v15
    dd 0xd44a0001, 0x02027203    ; 012d8: v_cmp_eq_u32_e64 s1, s3, v57
    dd 0xbf870133    ; 012e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a1c1d35    ; 012e4: v_xor_b32_e32 v14, v53, v14
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 012e8: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 012f4: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0x3a1e1f37    ; 012f8: v_xor_b32_e32 v15, v55, v15
    dd 0xbf870234    ; 012fc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd501000e, 0x01a9ff0e, 0xff800000    ; 01300: v_cndmask_b32_e64 v14, v14, 0xff800000, vcc_lo
    dd 0x367020ff, 0x7fffffff    ; 0130c: v_and_b32_e32 v56, 0x7fffffff, v16
    dd 0x366e14ff, 0x7fffffff    ; 01314: v_and_b32_e32 v55, 0x7fffffff, v10
    dd 0xd501000f, 0x0005ff0f, 0xff800000    ; 0131c: v_cndmask_b32_e64 v15, v15, 0xff800000, s1
    dd 0xbf870214    ; 01328: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501000e, 0x000a1c80    ; 0132c: v_cndmask_b32_e64 v14, 0, v14, s2
    dd 0xd44d0002, 0x02027080    ; 01334: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xbf870112    ; 0133c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010038, 0x01a9010e    ; 01340: v_cndmask_b32_e64 v56, v14, 0, vcc_lo
    dd 0xd5010010, 0x000a2080    ; 01348: v_cndmask_b32_e64 v16, 0, v16, s2
    dd 0xd44c0002, 0x0202720c    ; 01350: v_cmp_gt_u32_e64 s2, s12, v57
    dd 0x366a22ff, 0x7fffffff    ; 01358: v_and_b32_e32 v53, 0x7fffffff, v17
    dd 0xbf870004    ; 01360: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26747134    ; 01364: v_min_u32_e32 v58, v52, v56
    dd 0xbf88ff83    ; 01368: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687134    ; 0136c: v_max_u32_e32 v52, v52, v56
    dd 0xd501000f, 0x000a1e80    ; 01370: v_cndmask_b32_e64 v15, 0, v15, s2
    dd 0x7c9a6a80    ; 01378: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28707533    ; 0137c: v_max_u32_e32 v56, v51, v58
    dd 0x26667533    ; 01380: v_min_u32_e32 v51, v51, v58
    dd 0xbf8701b4    ; 01384: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010039, 0x0005010f    ; 01388: v_cndmask_b32_e64 v57, v15, 0, s1
    dd 0x02222280    ; 01390: v_cndmask_b32_e32 v17, 0, v17, vcc_lo
    dd 0x7c8220c1    ; 01394: v_cmp_lt_i32_e32 vcc_lo, -1, v16
    dd 0x26767334    ; 01398: v_min_u32_e32 v59, v52, v57
    dd 0x28687334    ; 0139c: v_max_u32_e32 v52, v52, v57
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 013a0: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a6e80    ; 013ac: v_cmp_ne_u32_e32 vcc_lo, 0, v55
    dd 0x386e6c82    ; 013b0: v_or_b32_e32 v55, 2, v54
    dd 0x26747738    ; 013b4: v_min_u32_e32 v58, v56, v59
    dd 0x386c6c83    ; 013b8: v_or_b32_e32 v54, 3, v54
    dd 0xcf252080, 0x6a0a0135, 0x1014100a    ; 013bc: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v16, v53, v16 bitop3:0x14
    dd 0x7c8222c1    ; 013c8: v_cmp_lt_i32_e32 vcc_lo, -1, v17
    dd 0xd44c0001, 0x02026e0c    ; 013cc: v_cmp_gt_u32_e64 s1, s12, v55
    dd 0xd61e0032, 0x04ea6732    ; 013d4: v_max3_u32 v50, v50, v51, v58
    dd 0xd6350033, 0x00601f42    ; 013dc: v_mad_u32 v51, v66, s15, s24
    dd 0x367216ff, 0x7fffffff    ; 013e4: v_and_b32_e32 v57, 0x7fffffff, v11
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 013ec: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c946e03    ; 013f8: v_cmp_eq_u32_e32 vcc_lo, s3, v55
    dd 0x28707738    ; 013fc: v_max_u32_e32 v56, v56, v59
    dd 0x367418ff, 0x7fffffff    ; 01400: v_and_b32_e32 v58, 0x7fffffff, v12
    dd 0xbf870134    ; 01408: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a222335    ; 0140c: v_xor_b32_e32 v17, v53, v17
    dd 0xd5010010, 0x01a9ff10, 0xff800000    ; 01410: v_cndmask_b32_e64 v16, v16, 0xff800000, vcc_lo
    dd 0xd6560033, 0x04f10b33    ; 0141c: v_lshl_or_b32 v51, v51, 5, v60
    dd 0xd5010010, 0x00062080    ; 01424: v_cndmask_b32_e64 v16, 0, v16, s1
    dd 0xd4410001, 0x020214c1    ; 0142c: v_cmp_lt_i32_e64 s1, -1, v10
    dd 0xbf870193    ; 01434: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x388c6681    ; 01438: v_or_b32_e32 v70, 1, v51
    dd 0xd5010037, 0x01a90110    ; 0143c: v_cndmask_b32_e64 v55, v16, 0, vcc_lo
    dd 0x7c946c03    ; 01444: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf8701b4    ; 01448: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010035, 0x0005fec1, 0x80000000    ; 0144c: v_cndmask_b32_e64 v53, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026c0c    ; 01458: v_cmp_gt_u32_e64 s1, s12, v54
    dd 0xd5010011, 0x01a9ff11, 0xff800000    ; 01460: v_cndmask_b32_e64 v17, v17, 0xff800000, vcc_lo
    dd 0x3a141535    ; 0146c: v_xor_b32_e32 v10, v53, v10
    dd 0x266a6f34    ; 01470: v_min_u32_e32 v53, v52, v55
    dd 0x28686f34    ; 01474: v_max_u32_e32 v52, v52, v55
    dd 0xbf870224    ; 01478: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010011, 0x00062280    ; 0147c: v_cndmask_b32_e64 v17, 0, v17, s1
    dd 0xd44a0001, 0x02026603    ; 01484: v_cmp_eq_u32_e64 s1, s3, v51
    dd 0x286c6b38    ; 0148c: v_max_u32_e32 v54, v56, v53
    dd 0x266a6b38    ; 01490: v_min_u32_e32 v53, v56, v53
    dd 0xbf870214    ; 01494: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90111    ; 01498: v_cndmask_b32_e64 v55, v17, 0, vcc_lo
    dd 0xd501000a, 0x0005ff0a, 0xff800000    ; 014a0: v_cndmask_b32_e64 v10, v10, 0xff800000, s1
    dd 0x7c98660c    ; 014ac: v_cmp_gt_u32_e32 vcc_lo, s12, v51
    dd 0xbf870223    ; 014b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26706f34    ; 014b4: v_min_u32_e32 v56, v52, v55
    dd 0x28686f34    ; 014b8: v_max_u32_e32 v52, v52, v55
    dd 0x02141480    ; 014bc: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c9a7280    ; 014c0: v_cmp_ne_u32_e32 vcc_lo, 0, v57
    dd 0xbf870194    ; 014c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28727136    ; 014c8: v_max_u32_e32 v57, v54, v56
    dd 0xd5010037, 0x0005010a    ; 014cc: v_cndmask_b32_e64 v55, v10, 0, s1
    dd 0x02161680    ; 014d4: v_cndmask_b32_e32 v11, 0, v11, vcc_lo
    dd 0xbf870112    ; 014d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28766f34    ; 014dc: v_max_u32_e32 v59, v52, v55
    dd 0x7c8216c1    ; 014e0: v_cmp_lt_i32_e32 vcc_lo, -1, v11
    dd 0x26686f34    ; 014e4: v_min_u32_e32 v52, v52, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 014e8: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 014f4: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0xbf870193    ; 014f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28746939    ; 014fc: v_max_u32_e32 v58, v57, v52
    dd 0xcf252080, 0x6a0c0137, 0x0b140b0c    ; 01500: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v11, v55, v11 bitop3:0x14
    dd 0xbf870251    ; 0150c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8218c1    ; 01510: v_cmp_lt_i32_e32 vcc_lo, -1, v12
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01514: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8a80    ; 01520: v_cmp_ne_u32_e32 vcc_lo, 0, v69
    dd 0x388a6682    ; 01524: v_or_b32_e32 v69, 2, v51
    dd 0x38666683    ; 01528: v_or_b32_e32 v51, 3, v51
    dd 0xcf252080, 0x6a0d0137, 0x0c140c0d    ; 0152c: v_dual_cndmask_b32 v13, 0, v13, vcc_lo :: v_dual_bitop2_b32 v12, v55, v12 bitop3:0x14
    dd 0x7c948c03    ; 01538: v_cmp_eq_u32_e32 vcc_lo, s3, v70
    dd 0xbf870122    ; 0153c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02021ac1    ; 01540: v_cmp_lt_i32_e64 s1, -1, v13
    dd 0xd501000b, 0x01a9ff0b, 0xff800000    ; 01548: v_cndmask_b32_e64 v11, v11, 0xff800000, vcc_lo
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 01554: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028c0c    ; 01560: v_cmp_gt_u32_e64 s1, s12, v70
    dd 0xbf870121    ; 01568: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x010b0137, 0x0d140d0b    ; 0156c: v_dual_cndmask_b32 v11, 0, v11, s1 :: v_dual_bitop2_b32 v13, v55, v13 bitop3:0x14
    dd 0xd44a0001, 0x02028a03    ; 01578: v_cmp_eq_u32_e64 s1, s3, v69
    dd 0xd5010037, 0x01a9010b    ; 01580: v_cndmask_b32_e64 v55, v11, 0, vcc_lo
    dd 0xbf8701a2    ; 01588: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd501000c, 0x0005ff0c, 0xff800000    ; 0158c: v_cndmask_b32_e64 v12, v12, 0xff800000, s1
    dd 0x7c988a0c    ; 01598: v_cmp_gt_u32_e32 vcc_lo, s12, v69
    dd 0x288a6f3b    ; 0159c: v_max_u32_e32 v69, v59, v55
    dd 0x266e6f3b    ; 015a0: v_min_u32_e32 v55, v59, v55
    dd 0xbf870124    ; 015a4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02181880    ; 015a8: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0x7c946603    ; 015ac: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xd501003b, 0x0005010c    ; 015b0: v_cndmask_b32_e64 v59, v12, 0, s1
    dd 0xd501000d, 0x01a9ff0d, 0xff800000    ; 015b8: v_cndmask_b32_e64 v13, v13, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x0202660c    ; 015c4: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x26667136    ; 015cc: v_min_u32_e32 v51, v54, v56
    dd 0x286c6f3a    ; 015d0: v_max_u32_e32 v54, v58, v55
    dd 0x28707745    ; 015d4: v_max_u32_e32 v56, v69, v59
    dd 0x26767745    ; 015d8: v_min_u32_e32 v59, v69, v59
    dd 0xd501000d, 0x00061a80    ; 015dc: v_cndmask_b32_e64 v13, 0, v13, s1
    dd 0xd61e0032, 0x04ce6b32    ; 015e4: v_max3_u32 v50, v50, v53, v51
    dd 0x26666939    ; 015ec: v_min_u32_e32 v51, v57, v52
    dd 0x26686f3a    ; 015f0: v_min_u32_e32 v52, v58, v55
    dd 0x286a7736    ; 015f4: v_max_u32_e32 v53, v54, v59
    dd 0xd5010045, 0x01a9010d    ; 015f8: v_cndmask_b32_e64 v69, v13, 0, vcc_lo
    dd 0x266c7736    ; 01600: v_min_u32_e32 v54, v54, v59
    dd 0xbf870194    ; 01604: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26732    ; 01608: v_max3_u32 v50, v50, v51, v52
    dd 0x266e8b38    ; 01610: v_min_u32_e32 v55, v56, v69
    dd 0x28688b38    ; 01614: v_max_u32_e32 v52, v56, v69
    dd 0xbf870122    ; 01618: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26726f35    ; 0161c: v_min_u32_e32 v57, v53, v55
    dd 0x28666f35    ; 01620: v_max_u32_e32 v51, v53, v55
    dd 0xd61e0032, 0x04e66d32    ; 01624: v_max3_u32 v50, v50, v54, v57
    dd 0x8b017e04    ; 0162c: s_and_b32 s1, s4, exec_lo
    dd 0xbfa200fc    ; 01630: s_cbranch_scc1 252
    dd 0xbfa001ee    ; 01634: s_branch 494
    dd 0x8b017e06    ; 01638: s_and_b32 s1, s6, exec_lo
    dd 0xbfa1ff05    ; 0163c: s_cbranch_scc0 65285
    dd 0xbfc00001    ; 01640: s_wait_loadcnt 0x1
    dd 0x366a2cff, 0x7fffffff    ; 01644: v_and_b32_e32 v53, 0x7fffffff, v22
    dd 0xd6350037, 0x00601f3f    ; 0164c: v_mad_u32 v55, v63, s15, s24
    dd 0xbf8704a2    ; 01654: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 01658: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 0165c: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a160001, 0x36401716    ; 01664: v_dual_cndmask_b32 v22, 0, v22, vcc_lo :: v_dual_bitop2_b32 v54, s1, v23 bitop3:0x40
    dd 0xbf870211    ; 01670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 01674: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 01678: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x022e2e80    ; 01680: v_cndmask_b32_e32 v23, 0, v23, vcc_lo
    dd 0xbf870194    ; 01684: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c822cc1    ; 01688: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0x38746c81    ; 0168c: v_or_b32_e32 v58, 1, v54
    dd 0xd44c0002, 0x02026c0c    ; 01690: v_cmp_gt_u32_e64 s2, s12, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01698: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c822ec1    ; 016a4: v_cmp_lt_i32_e32 vcc_lo, -1, v23
    dd 0xbf870194    ; 016a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02027403    ; 016ac: v_cmp_eq_u32_e64 s1, s3, v58
    dd 0x3a2c2d35    ; 016b4: v_xor_b32_e32 v22, v53, v22
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 016b8: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 016c4: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf870212    ; 016c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a2e2f38    ; 016cc: v_xor_b32_e32 v23, v56, v23
    dd 0xd5010016, 0x01a9ff16, 0xff800000    ; 016d0: v_cndmask_b32_e64 v22, v22, 0xff800000, vcc_lo
    dd 0x367230ff, 0x7fffffff    ; 016dc: v_and_b32_e32 v57, 0x7fffffff, v24
    dd 0xbfc00000    ; 016e4: s_wait_loadcnt 0x0
    dd 0x367024ff, 0x7fffffff    ; 016e8: v_and_b32_e32 v56, 0x7fffffff, v18
    dd 0xd5010017, 0x0005ff17, 0xff800000    ; 016f0: v_cndmask_b32_e64 v23, v23, 0xff800000, s1
    dd 0xd5010016, 0x000a2c80    ; 016fc: v_cndmask_b32_e64 v22, 0, v22, s2
    dd 0xd44d0002, 0x02027280    ; 01704: v_cmp_ne_u32_e64 s2, 0, v57
    dd 0xbf870112    ; 0170c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x01a90116    ; 01710: v_cndmask_b32_e64 v57, v22, 0, vcc_lo
    dd 0xd5010018, 0x000a3080    ; 01718: v_cndmask_b32_e64 v24, 0, v24, s2
    dd 0xd44c0002, 0x0202740c    ; 01720: v_cmp_gt_u32_e64 s2, s12, v58
    dd 0x366a32ff, 0x7fffffff    ; 01728: v_and_b32_e32 v53, 0x7fffffff, v25
    dd 0xbf870004    ; 01730: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26767334    ; 01734: v_min_u32_e32 v59, v52, v57
    dd 0xbf88ff83    ; 01738: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687334    ; 0173c: v_max_u32_e32 v52, v52, v57
    dd 0xd5010017, 0x000a2e80    ; 01740: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x7c9a6a80    ; 01748: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28727733    ; 0174c: v_max_u32_e32 v57, v51, v59
    dd 0x26667733    ; 01750: v_min_u32_e32 v51, v51, v59
    dd 0xbf8701b4    ; 01754: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501003a, 0x00050117    ; 01758: v_cndmask_b32_e64 v58, v23, 0, s1
    dd 0x02323280    ; 01760: v_cndmask_b32_e32 v25, 0, v25, vcc_lo
    dd 0x7c8230c1    ; 01764: v_cmp_lt_i32_e32 vcc_lo, -1, v24
    dd 0x26847534    ; 01768: v_min_u32_e32 v66, v52, v58
    dd 0x28687534    ; 0176c: v_max_u32_e32 v52, v52, v58
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01770: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a7080    ; 0177c: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0x38706c82    ; 01780: v_or_b32_e32 v56, 2, v54
    dd 0x26768539    ; 01784: v_min_u32_e32 v59, v57, v66
    dd 0x28728539    ; 01788: v_max_u32_e32 v57, v57, v66
    dd 0xcf252080, 0x6a120135, 0x18141812    ; 0178c: v_dual_cndmask_b32 v18, 0, v18, vcc_lo :: v_dual_bitop2_b32 v24, v53, v24 bitop3:0x14
    dd 0x7c8232c1    ; 01798: v_cmp_lt_i32_e32 vcc_lo, -1, v25
    dd 0xd44c0001, 0x0202700c    ; 0179c: v_cmp_gt_u32_e64 s1, s12, v56
    dd 0xd61e0032, 0x04ee6732    ; 017a4: v_max3_u32 v50, v50, v51, v59
    dd 0x38666c83    ; 017ac: v_or_b32_e32 v51, 3, v54
    dd 0x367428ff, 0x7fffffff    ; 017b0: v_and_b32_e32 v58, 0x7fffffff, v20
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 017b8: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c947003    ; 017c4: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0x367026ff, 0x7fffffff    ; 017c8: v_and_b32_e32 v56, 0x7fffffff, v19
    dd 0x36842aff, 0x7fffffff    ; 017d0: v_and_b32_e32 v66, 0x7fffffff, v21
    dd 0xbf870134    ; 017d8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a323335    ; 017dc: v_xor_b32_e32 v25, v53, v25
    dd 0xd5010018, 0x01a9ff18, 0xff800000    ; 017e0: v_cndmask_b32_e64 v24, v24, 0xff800000, vcc_lo
    dd 0xd6460035, 0x04dd0a0f    ; 017ec: v_lshl_add_u32 v53, s15, 5, v55
    dd 0xd5010018, 0x00063080    ; 017f4: v_cndmask_b32_e64 v24, 0, v24, s1
    dd 0xd4410001, 0x020224c1    ; 017fc: v_cmp_lt_i32_e64 s1, -1, v18
    dd 0xbf870193    ; 01804: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6560035, 0x04f10b35    ; 01808: v_lshl_or_b32 v53, v53, 5, v60
    dd 0xd5010037, 0x01a90118    ; 01810: v_cndmask_b32_e64 v55, v24, 0, vcc_lo
    dd 0x7c946603    ; 01818: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870004    ; 0181c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010036, 0x0005fec1, 0x80000000    ; 01820: v_cndmask_b32_e64 v54, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202660c    ; 0182c: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x388a6a81    ; 01834: v_or_b32_e32 v69, 1, v53
    dd 0x28666f34    ; 01838: v_max_u32_e32 v51, v52, v55
    dd 0xd5010019, 0x01a9ff19, 0xff800000    ; 0183c: v_cndmask_b32_e64 v25, v25, 0xff800000, vcc_lo
    dd 0x3a242536    ; 01848: v_xor_b32_e32 v18, v54, v18
    dd 0x266c6f34    ; 0184c: v_min_u32_e32 v54, v52, v55
    dd 0xbf8701a3    ; 01850: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010019, 0x00063280    ; 01854: v_cndmask_b32_e64 v25, 0, v25, s1
    dd 0xd44a0001, 0x02026a03    ; 0185c: v_cmp_eq_u32_e64 s1, s3, v53
    dd 0x28686d39    ; 01864: v_max_u32_e32 v52, v57, v54
    dd 0x266c6d39    ; 01868: v_min_u32_e32 v54, v57, v54
    dd 0xbf870214    ; 0186c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90119    ; 01870: v_cndmask_b32_e64 v55, v25, 0, vcc_lo
    dd 0xd5010012, 0x0005ff12, 0xff800000    ; 01878: v_cndmask_b32_e64 v18, v18, 0xff800000, s1
    dd 0x7c986a0c    ; 01884: v_cmp_gt_u32_e32 vcc_lo, s12, v53
    dd 0xbf870223    ; 01888: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26726f33    ; 0188c: v_min_u32_e32 v57, v51, v55
    dd 0x28666f33    ; 01890: v_max_u32_e32 v51, v51, v55
    dd 0x02242480    ; 01894: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c9a7080    ; 01898: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0xbf870224    ; 0189c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28707334    ; 018a0: v_max_u32_e32 v56, v52, v57
    dd 0x26687334    ; 018a4: v_min_u32_e32 v52, v52, v57
    dd 0xd5010037, 0x00050112    ; 018a8: v_cndmask_b32_e64 v55, v18, 0, s1
    dd 0x02262680    ; 018b0: v_cndmask_b32_e32 v19, 0, v19, vcc_lo
    dd 0xbf870193    ; 018b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26d32    ; 018b8: v_max3_u32 v50, v50, v54, v52
    dd 0x28766f33    ; 018c0: v_max_u32_e32 v59, v51, v55
    dd 0xbf8701c3    ; 018c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8226c1    ; 018c8: v_cmp_lt_i32_e32 vcc_lo, -1, v19
    dd 0x26666f33    ; 018cc: v_min_u32_e32 v51, v51, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 018d0: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 018dc: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746738    ; 018e0: v_max_u32_e32 v58, v56, v51
    dd 0x26666738    ; 018e4: v_min_u32_e32 v51, v56, v51
    dd 0xbf870094    ; 018e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a140137, 0x13141314    ; 018ec: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_bitop2_b32 v19, v55, v19 bitop3:0x14
    dd 0x7c8228c1    ; 018f8: v_cmp_lt_i32_e32 vcc_lo, -1, v20
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 018fc: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 01908: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846a82    ; 0190c: v_or_b32_e32 v66, 2, v53
    dd 0x386a6a83    ; 01910: v_or_b32_e32 v53, 3, v53
    dd 0xbf870124    ; 01914: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a150137, 0x14141415    ; 01918: v_dual_cndmask_b32 v21, 0, v21, vcc_lo :: v_dual_bitop2_b32 v20, v55, v20 bitop3:0x14
    dd 0x7c948a03    ; 01924: v_cmp_eq_u32_e32 vcc_lo, s3, v69
    dd 0xd4410001, 0x02022ac1    ; 01928: v_cmp_lt_i32_e64 s1, -1, v21
    dd 0xd5010013, 0x01a9ff13, 0xff800000    ; 01930: v_cndmask_b32_e64 v19, v19, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 0193c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 01940: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028a0c    ; 0194c: v_cmp_gt_u32_e64 s1, s12, v69
    dd 0xcf252080, 0x01130137, 0x15141513    ; 01954: v_dual_cndmask_b32 v19, 0, v19, s1 :: v_dual_bitop2_b32 v21, v55, v21 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 01960: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xbf870112    ; 01968: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x01a90113    ; 0196c: v_cndmask_b32_e64 v55, v19, 0, vcc_lo
    dd 0xd5010014, 0x0005ff14, 0xff800000    ; 01974: v_cndmask_b32_e64 v20, v20, 0xff800000, s1
    dd 0x7c98840c    ; 01980: v_cmp_gt_u32_e32 vcc_lo, s12, v66
    dd 0xbf870223    ; 01984: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28846f3b    ; 01988: v_max_u32_e32 v66, v59, v55
    dd 0x266e6f3b    ; 0198c: v_min_u32_e32 v55, v59, v55
    dd 0x02282880    ; 01990: v_cndmask_b32_e32 v20, 0, v20, vcc_lo
    dd 0x7c946a03    ; 01994: v_cmp_eq_u32_e32 vcc_lo, s3, v53
    dd 0xbf870193    ; 01998: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26686f3a    ; 0199c: v_min_u32_e32 v52, v58, v55
    dd 0xd501003b, 0x00050114    ; 019a0: v_cndmask_b32_e64 v59, v20, 0, s1
    dd 0xd5010015, 0x01a9ff15, 0xff800000    ; 019a8: v_cndmask_b32_e64 v21, v21, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026a0c    ; 019b4: v_cmp_gt_u32_e64 s1, s12, v53
    dd 0x286a6f3a    ; 019bc: v_max_u32_e32 v53, v58, v55
    dd 0xd61e0032, 0x04d26732    ; 019c0: v_max3_u32 v50, v50, v51, v52
    dd 0x28727742    ; 019c8: v_max_u32_e32 v57, v66, v59
    dd 0x26767742    ; 019cc: v_min_u32_e32 v59, v66, v59
    dd 0xd5010015, 0x00062a80    ; 019d0: v_cndmask_b32_e64 v21, 0, v21, s1
    dd 0xbf870112    ; 019d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x286c7735    ; 019dc: v_max_u32_e32 v54, v53, v59
    dd 0xd5010042, 0x01a90115    ; 019e0: v_cndmask_b32_e64 v66, v21, 0, vcc_lo
    dd 0x266a7735    ; 019e8: v_min_u32_e32 v53, v53, v59
    dd 0xbf870122    ; 019ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x266e8539    ; 019f0: v_min_u32_e32 v55, v57, v66
    dd 0x28688539    ; 019f4: v_max_u32_e32 v52, v57, v66
    dd 0x26706f36    ; 019f8: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 019fc: v_max_u32_e32 v51, v54, v55
    dd 0xbf870002    ; 01a00: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e0032, 0x04e26b32    ; 01a04: v_max3_u32 v50, v50, v53, v56
    dd 0x388402ff, 0x00000120    ; 01a0c: v_or_b32_e32 v66, 0x120, v1
    dd 0x8b017e05    ; 01a14: s_and_b32 s1, s5, exec_lo
    dd 0xbfa2fe12    ; 01a18: s_cbranch_scc1 65042
    dd 0x8b017e04    ; 01a1c: s_and_b32 s1, s4, exec_lo
    dd 0xbfa100f3    ; 01a20: s_cbranch_scc0 243
    dd 0xbfc00001    ; 01a24: s_wait_loadcnt 0x1
    dd 0x366a0cff, 0x7fffffff    ; 01a28: v_and_b32_e32 v53, 0x7fffffff, v6
    dd 0xd6350037, 0x00601f3d    ; 01a30: v_mad_u32 v55, v61, s15, s24
    dd 0xbf8704a2    ; 01a38: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 01a3c: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 01a40: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a060001, 0x36400706    ; 01a48: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v54, s1, v7 bitop3:0x40
    dd 0xbf870211    ; 01a54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 01a58: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 01a5c: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x020e0e80    ; 01a64: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0xbf870194    ; 01a68: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c820cc1    ; 01a6c: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0x38746c81    ; 01a70: v_or_b32_e32 v58, 1, v54
    dd 0xd44c0002, 0x02026c0c    ; 01a74: v_cmp_gt_u32_e64 s2, s12, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01a7c: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c820ec1    ; 01a88: v_cmp_lt_i32_e32 vcc_lo, -1, v7
    dd 0xbf870194    ; 01a8c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02027403    ; 01a90: v_cmp_eq_u32_e64 s1, s3, v58
    dd 0x3a0c0d35    ; 01a98: v_xor_b32_e32 v6, v53, v6
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 01a9c: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 01aa8: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf870212    ; 01aac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a0e0f38    ; 01ab0: v_xor_b32_e32 v7, v56, v7
    dd 0xd5010006, 0x01a9ff06, 0xff800000    ; 01ab4: v_cndmask_b32_e64 v6, v6, 0xff800000, vcc_lo
    dd 0x367210ff, 0x7fffffff    ; 01ac0: v_and_b32_e32 v57, 0x7fffffff, v8
    dd 0xbfc00000    ; 01ac8: s_wait_loadcnt 0x0
    dd 0x367004ff, 0x7fffffff    ; 01acc: v_and_b32_e32 v56, 0x7fffffff, v2
    dd 0xd5010007, 0x0005ff07, 0xff800000    ; 01ad4: v_cndmask_b32_e64 v7, v7, 0xff800000, s1
    dd 0xd5010006, 0x000a0c80    ; 01ae0: v_cndmask_b32_e64 v6, 0, v6, s2
    dd 0xd44d0002, 0x02027280    ; 01ae8: v_cmp_ne_u32_e64 s2, 0, v57
    dd 0xbf870112    ; 01af0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x01a90106    ; 01af4: v_cndmask_b32_e64 v57, v6, 0, vcc_lo
    dd 0xd5010008, 0x000a1080    ; 01afc: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd44c0002, 0x0202740c    ; 01b04: v_cmp_gt_u32_e64 s2, s12, v58
    dd 0x366a12ff, 0x7fffffff    ; 01b0c: v_and_b32_e32 v53, 0x7fffffff, v9
    dd 0xbf870004    ; 01b14: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26767334    ; 01b18: v_min_u32_e32 v59, v52, v57
    dd 0xbf88ff83    ; 01b1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687334    ; 01b20: v_max_u32_e32 v52, v52, v57
    dd 0xd5010007, 0x000a0e80    ; 01b24: v_cndmask_b32_e64 v7, 0, v7, s2
    dd 0x7c9a6a80    ; 01b2c: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28727733    ; 01b30: v_max_u32_e32 v57, v51, v59
    dd 0x26667733    ; 01b34: v_min_u32_e32 v51, v51, v59
    dd 0xbf8701b4    ; 01b38: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501003a, 0x00050107    ; 01b3c: v_cndmask_b32_e64 v58, v7, 0, s1
    dd 0x02121280    ; 01b44: v_cndmask_b32_e32 v9, 0, v9, vcc_lo
    dd 0x7c8210c1    ; 01b48: v_cmp_lt_i32_e32 vcc_lo, -1, v8
    dd 0x268a7534    ; 01b4c: v_min_u32_e32 v69, v52, v58
    dd 0x28687534    ; 01b50: v_max_u32_e32 v52, v52, v58
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01b54: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a7080    ; 01b60: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0x38706c82    ; 01b64: v_or_b32_e32 v56, 2, v54
    dd 0x26768b39    ; 01b68: v_min_u32_e32 v59, v57, v69
    dd 0x28728b39    ; 01b6c: v_max_u32_e32 v57, v57, v69
    dd 0xcf252080, 0x6a020135, 0x08140802    ; 01b70: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_bitop2_b32 v8, v53, v8 bitop3:0x14
    dd 0x7c8212c1    ; 01b7c: v_cmp_lt_i32_e32 vcc_lo, -1, v9
    dd 0xd44c0001, 0x0202700c    ; 01b80: v_cmp_gt_u32_e64 s1, s12, v56
    dd 0xd61e0032, 0x04ee6732    ; 01b88: v_max3_u32 v50, v50, v51, v59
    dd 0x38666c83    ; 01b90: v_or_b32_e32 v51, 3, v54
    dd 0x367408ff, 0x7fffffff    ; 01b94: v_and_b32_e32 v58, 0x7fffffff, v4
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01b9c: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c947003    ; 01ba8: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0x367006ff, 0x7fffffff    ; 01bac: v_and_b32_e32 v56, 0x7fffffff, v3
    dd 0x368a0aff, 0x7fffffff    ; 01bb4: v_and_b32_e32 v69, 0x7fffffff, v5
    dd 0xbf870134    ; 01bbc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a121335    ; 01bc0: v_xor_b32_e32 v9, v53, v9
    dd 0xd5010008, 0x01a9ff08, 0xff800000    ; 01bc4: v_cndmask_b32_e64 v8, v8, 0xff800000, vcc_lo
    dd 0xd6460035, 0x04dd0a0f    ; 01bd0: v_lshl_add_u32 v53, s15, 5, v55
    dd 0xd5010008, 0x00061080    ; 01bd8: v_cndmask_b32_e64 v8, 0, v8, s1
    dd 0xd4410001, 0x020204c1    ; 01be0: v_cmp_lt_i32_e64 s1, -1, v2
    dd 0xbf870193    ; 01be8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6560035, 0x04f10b35    ; 01bec: v_lshl_or_b32 v53, v53, 5, v60
    dd 0xd5010037, 0x01a90108    ; 01bf4: v_cndmask_b32_e64 v55, v8, 0, vcc_lo
    dd 0x7c946603    ; 01bfc: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870004    ; 01c00: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010036, 0x0005fec1, 0x80000000    ; 01c04: v_cndmask_b32_e64 v54, -1, 0x80000000, s1
    dd 0xd44c0001, 0x0202660c    ; 01c10: v_cmp_gt_u32_e64 s1, s12, v51
    dd 0x388c6a81    ; 01c18: v_or_b32_e32 v70, 1, v53
    dd 0x28666f34    ; 01c1c: v_max_u32_e32 v51, v52, v55
    dd 0xd5010009, 0x01a9ff09, 0xff800000    ; 01c20: v_cndmask_b32_e64 v9, v9, 0xff800000, vcc_lo
    dd 0x3a040536    ; 01c2c: v_xor_b32_e32 v2, v54, v2
    dd 0x266c6f34    ; 01c30: v_min_u32_e32 v54, v52, v55
    dd 0xbf8701a3    ; 01c34: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010009, 0x00061280    ; 01c38: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44a0001, 0x02026a03    ; 01c40: v_cmp_eq_u32_e64 s1, s3, v53
    dd 0x28686d39    ; 01c48: v_max_u32_e32 v52, v57, v54
    dd 0x266c6d39    ; 01c4c: v_min_u32_e32 v54, v57, v54
    dd 0xbf870214    ; 01c50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90109    ; 01c54: v_cndmask_b32_e64 v55, v9, 0, vcc_lo
    dd 0xd5010002, 0x0005ff02, 0xff800000    ; 01c5c: v_cndmask_b32_e64 v2, v2, 0xff800000, s1
    dd 0x7c986a0c    ; 01c68: v_cmp_gt_u32_e32 vcc_lo, s12, v53
    dd 0xbf870223    ; 01c6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26726f33    ; 01c70: v_min_u32_e32 v57, v51, v55
    dd 0x28666f33    ; 01c74: v_max_u32_e32 v51, v51, v55
    dd 0x02040480    ; 01c78: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c9a7080    ; 01c7c: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0xbf870224    ; 01c80: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28707334    ; 01c84: v_max_u32_e32 v56, v52, v57
    dd 0x26687334    ; 01c88: v_min_u32_e32 v52, v52, v57
    dd 0xd5010037, 0x00050102    ; 01c8c: v_cndmask_b32_e64 v55, v2, 0, s1
    dd 0x02060680    ; 01c94: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870193    ; 01c98: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26d32    ; 01c9c: v_max3_u32 v50, v50, v54, v52
    dd 0x28766f33    ; 01ca4: v_max_u32_e32 v59, v51, v55
    dd 0xbf8701c3    ; 01ca8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8206c1    ; 01cac: v_cmp_lt_i32_e32 vcc_lo, -1, v3
    dd 0x26666f33    ; 01cb0: v_min_u32_e32 v51, v51, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01cb4: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 01cc0: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746738    ; 01cc4: v_max_u32_e32 v58, v56, v51
    dd 0x26666738    ; 01cc8: v_min_u32_e32 v51, v56, v51
    dd 0xbf870094    ; 01ccc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a040137, 0x03140304    ; 01cd0: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_bitop2_b32 v3, v55, v3 bitop3:0x14
    dd 0x7c8208c1    ; 01cdc: v_cmp_lt_i32_e32 vcc_lo, -1, v4
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01ce0: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8a80    ; 01cec: v_cmp_ne_u32_e32 vcc_lo, 0, v69
    dd 0x388a6a82    ; 01cf0: v_or_b32_e32 v69, 2, v53
    dd 0x386a6a83    ; 01cf4: v_or_b32_e32 v53, 3, v53
    dd 0xbf870124    ; 01cf8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a050137, 0x04140405    ; 01cfc: v_dual_cndmask_b32 v5, 0, v5, vcc_lo :: v_dual_bitop2_b32 v4, v55, v4 bitop3:0x14
    dd 0x7c948c03    ; 01d08: v_cmp_eq_u32_e32 vcc_lo, s3, v70
    dd 0xd4410001, 0x02020ac1    ; 01d0c: v_cmp_lt_i32_e64 s1, -1, v5
    dd 0xd5010003, 0x01a9ff03, 0xff800000    ; 01d14: v_cndmask_b32_e64 v3, v3, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 01d20: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 01d24: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028c0c    ; 01d30: v_cmp_gt_u32_e64 s1, s12, v70
    dd 0xcf252080, 0x01030137, 0x05140503    ; 01d38: v_dual_cndmask_b32 v3, 0, v3, s1 :: v_dual_bitop2_b32 v5, v55, v5 bitop3:0x14
    dd 0xd44a0001, 0x02028a03    ; 01d44: v_cmp_eq_u32_e64 s1, s3, v69
    dd 0xbf870112    ; 01d4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x01a90103    ; 01d50: v_cndmask_b32_e64 v55, v3, 0, vcc_lo
    dd 0xd5010004, 0x0005ff04, 0xff800000    ; 01d58: v_cndmask_b32_e64 v4, v4, 0xff800000, s1
    dd 0x7c988a0c    ; 01d64: v_cmp_gt_u32_e32 vcc_lo, s12, v69
    dd 0xbf870223    ; 01d68: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x288a6f3b    ; 01d6c: v_max_u32_e32 v69, v59, v55
    dd 0x266e6f3b    ; 01d70: v_min_u32_e32 v55, v59, v55
    dd 0x02080880    ; 01d74: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c946a03    ; 01d78: v_cmp_eq_u32_e32 vcc_lo, s3, v53
    dd 0xbf870193    ; 01d7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26686f3a    ; 01d80: v_min_u32_e32 v52, v58, v55
    dd 0xd501003b, 0x00050104    ; 01d84: v_cndmask_b32_e64 v59, v4, 0, s1
    dd 0xd5010005, 0x01a9ff05, 0xff800000    ; 01d8c: v_cndmask_b32_e64 v5, v5, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026a0c    ; 01d98: v_cmp_gt_u32_e64 s1, s12, v53
    dd 0x286a6f3a    ; 01da0: v_max_u32_e32 v53, v58, v55
    dd 0xd61e0032, 0x04d26732    ; 01da4: v_max3_u32 v50, v50, v51, v52
    dd 0x28727745    ; 01dac: v_max_u32_e32 v57, v69, v59
    dd 0x26767745    ; 01db0: v_min_u32_e32 v59, v69, v59
    dd 0xd5010005, 0x00060a80    ; 01db4: v_cndmask_b32_e64 v5, 0, v5, s1
    dd 0xbf870112    ; 01dbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x286c7735    ; 01dc0: v_max_u32_e32 v54, v53, v59
    dd 0xd5010045, 0x01a90105    ; 01dc4: v_cndmask_b32_e64 v69, v5, 0, vcc_lo
    dd 0x266a7735    ; 01dcc: v_min_u32_e32 v53, v53, v59
    dd 0xbf870122    ; 01dd0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x266e8b39    ; 01dd4: v_min_u32_e32 v55, v57, v69
    dd 0x28688b39    ; 01dd8: v_max_u32_e32 v52, v57, v69
    dd 0x26706f36    ; 01ddc: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 01de0: v_max_u32_e32 v51, v54, v55
    dd 0xbf870002    ; 01de4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e0032, 0x04e26b32    ; 01de8: v_max3_u32 v50, v50, v53, v56
    dd 0x3672009f    ; 01df0: v_and_b32_e32 v57, 31, v0
    dd 0xbe8e0080    ; 01df4: s_mov_b32 s14, 0
    dd 0xbf870121    ; 01df8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x306c7282    ; 01dfc: v_lshlrev_b32_e32 v54, 2, v57
    dd 0xd44a0001, 0x02027280    ; 01e00: v_cmp_eq_u32_e64 s1, 0, v57
    dd 0x3a6a6cc0    ; 01e08: v_xor_b32_e32 v53, 64, v54
    dd 0x3a6e6ca0    ; 01e0c: v_xor_b32_e32 v55, 32, v54
    dd 0x3a706c90    ; 01e10: v_xor_b32_e32 v56, 16, v54
    dd 0xbf882f9f    ; 01e14: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x35003435    ; 01e18: ds_bpermute_b32 v53, v53, v52
    dd 0xbfc60000    ; 01e20: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6b34    ; 01e28: v_max_u32_e32 v53, v52, v53
    dd 0xbf880f9f    ; 01e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003537    ; 01e30: ds_bpermute_b32 v55, v55, v53
    dd 0xbfc60000    ; 01e38: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6f35    ; 01e40: v_max_u32_e32 v53, v53, v55
    dd 0xbf880f9f    ; 01e44: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003538    ; 01e48: ds_bpermute_b32 v55, v56, v53
    dd 0xbf88ff83    ; 01e50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3a706c88    ; 01e54: v_xor_b32_e32 v56, 8, v54
    dd 0x3a6c6c84    ; 01e58: v_xor_b32_e32 v54, 4, v54
    dd 0xbfc60000    ; 01e5c: s_wait_dscnt 0x0
    dd 0x286a6f35    ; 01e60: v_max_u32_e32 v53, v53, v55
    dd 0xbf880f9f    ; 01e64: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003538    ; 01e68: ds_bpermute_b32 v55, v56, v53
    dd 0xbfc60000    ; 01e70: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e74: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6f35    ; 01e78: v_max_u32_e32 v53, v53, v55
    dd 0xbf880f9f    ; 01e7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x36003536    ; 01e80: ds_bpermute_b32 v54, v54, v53
    dd 0xbe822001    ; 01e88: s_and_saveexec_b32 s2, s1
    dd 0xbfa50007    ; 01e8c: s_cbranch_execz 7
    dd 0xbfc60000    ; 01e90: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e94: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6d35    ; 01e98: v_max_u32_e32 v53, v53, v54
    dd 0x7e6c0280    ; 01e9c: v_mov_b32_e32 v54, 0
    dd 0xbf880f9f    ; 01ea0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8200020, 0x00003536    ; 01ea4: ds_max_u32 v54, v53 offset:32
    dd 0x8c7e027e    ; 01eac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 01eb0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01eb4: s_barrier_signal -1
    dd 0xbf88ff83    ; 01eb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf212080, 0x0000008f, 0x3b400035    ; 01ebc: v_dual_mov_b32 v53, 0 :: v_dual_bitop2_b32 v59, 15, v0 bitop3:0x40
    dd 0xbe8200ff, 0x0000007c    ; 01ec8: s_mov_b32 s2, 0x7c
    dd 0xbf870009    ; 01ed0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf4100c1, 0x00320002, 0x47004438    ; 01ed4: v_dual_add_nc_u32 v56, -1, v50 :: v_dual_add_nc_u32 v71, s2, v68
    dd 0x4a9088ff, 0x00000078    ; 01ee0: v_add_nc_u32_e32 v72, 0x78, v68
    dd 0x4a9488ff, 0x00000070    ; 01ee8: v_add_nc_u32_e32 v74, 0x70, v68
    dd 0xca2000c1, 0x3a4a88ff, 0x00000060    ; 01ef0: v_dual_mov_b32 v58, -1 :: v_dual_add_nc_u32 v75, 0x60, v68
    dd 0x841e1481    ; 01efc: s_lshl_b32 s30, 1, s20
    dd 0xcf4100c1, 0x003400c1, 0x37003336    ; 01f00: v_dual_add_nc_u32 v54, -1, v52 :: v_dual_add_nc_u32 v55, -1, v51
    dd 0xd44c0006, 0x02027282    ; 01f0c: v_cmp_gt_u32_e64 s6, 2, v57
    dd 0xd44c0005, 0x02027284    ; 01f14: v_cmp_gt_u32_e64 s5, 4, v57
    dd 0xd44c0004, 0x02027288    ; 01f1c: v_cmp_gt_u32_e64 s4, 8, v57
    dd 0xd6340545, 0x8bfd8144, 0x0000007c    ; 01f24: v_bitop3_b32 v69, v68, 64, 0x7c bitop3:0x6c
    dd 0xbf94ffff    ; 01f30: s_barrier_wait 0xffff
    dd 0xbf889f9f    ; 01f34: s_wait_alu depctr_va_vdst(9)
    dd 0xd8d80020, 0x46000035    ; 01f38: ds_load_b32 v70, v53 offset:32
    dd 0xd44c0003, 0x02027290    ; 01f40: v_cmp_gt_u32_e64 s3, 16, v57
    dd 0xd44a0002, 0x0202729f    ; 01f48: v_cmp_eq_u32_e64 s2, 31, v57
    dd 0xd44a0007, 0x020200ff, 0x000000ff    ; 01f50: v_cmp_eq_u32_e64 s7, 0xff, v0
    dd 0xbe8800ff, 0x0000007c    ; 01f5c: s_mov_b32 s8, 0x7c
    dd 0xbf870009    ; 01f64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212081, 0x00000008, 0x49404739    ; 01f68: v_dual_mov_b32 v57, 1 :: v_dual_bitop2_b32 v73, s8, v71 bitop3:0x40
    dd 0x369090ff, 0x0000007c    ; 01f74: v_and_b32_e32 v72, 0x7c, v72
    dd 0x368e94ff, 0x0000007c    ; 01f7c: v_and_b32_e32 v71, 0x7c, v74
    dd 0x169476ff, 0x00000404    ; 01f84: v_mul_u32_u24_e32 v74, 0x404, v59
    dd 0x81081e15    ; 01f8c: s_add_co_i32 s8, s21, s30
    dd 0xbe8c0091    ; 01f90: s_mov_b32 s12, 17
    dd 0x850a8108    ; 01f94: s_lshr_b32 s10, s8, 1
    dd 0xbe890080    ; 01f98: s_mov_b32 s9, 0
    dd 0xbfc60000    ; 01f9c: s_wait_dscnt 0x0
    dd 0x7e4a0546    ; 01fa0: v_readfirstlane_b32 s37, v70
    dd 0x368c96ff, 0x0000007c    ; 01fa4: v_and_b32_e32 v70, 0x7c, v75
    dd 0xbe8b0025    ; 01fac: s_mov_b32 s11, s37
    dd 0xbfa00007    ; 01fb0: s_branch 7
    dd 0x84080c08    ; 01fb4: s_lshl_b32 s8, s8, s12
    dd 0x810cc80c    ; 01fb8: s_add_co_i32 s12, s12, -8
    dd 0x818b080b    ; 01fbc: s_sub_co_i32 s11, s11, s8
    dd 0xbe8800c1    ; 01fc0: s_mov_b32 s8, -1
    dd 0xbf870009    ; 01fc4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a087e    ; 01fc8: s_and_b32 vcc_lo, exec_lo, s8
    dd 0xbfa30145    ; 01fcc: s_cbranch_vccz 325
    dd 0x4c76680b    ; 01fd0: v_sub_nc_u32_e32 v59, s11, v52
    dd 0xd44c0008, 0x02026c0b    ; 01fd4: v_cmp_gt_u32_e64 s8, s11, v54
    dd 0xbf870092    ; 01fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3276760c    ; 01fe0: v_lshrrev_b32_e32 v59, s12, v59
    dd 0x7c9876ff, 0x00000100    ; 01fe4: v_cmp_gt_u32_e32 vcc_lo, 0x100, v59
    dd 0x8b0d6a08    ; 01fec: s_and_b32 s13, s8, vcc_lo
    dd 0xbf870009    ; 01ff0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200d    ; 01ff4: s_and_saveexec_b32 s8, s13
    dd 0xd646003b, 0x0529053b    ; 01ff8: v_lshl_add_u32 v59, v59, 2, v74
    dd 0xbf880f9f    ; 02000: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x0000393b    ; 02004: ds_add_u32 v59, v57 offset:4144
    dd 0x8c7e087e    ; 0200c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf88ff83    ; 02010: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c76660b    ; 02014: v_sub_nc_u32_e32 v59, s11, v51
    dd 0xd44c0008, 0x02026e0b    ; 02018: v_cmp_gt_u32_e64 s8, s11, v55
    dd 0xbf870092    ; 02020: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3276760c    ; 02024: v_lshrrev_b32_e32 v59, s12, v59
    dd 0x7c9876ff, 0x00000100    ; 02028: v_cmp_gt_u32_e32 vcc_lo, 0x100, v59
    dd 0x8b0d6a08    ; 02030: s_and_b32 s13, s8, vcc_lo
    dd 0xbf870009    ; 02034: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200d    ; 02038: s_and_saveexec_b32 s8, s13
    dd 0xd646003b, 0x0529053b    ; 0203c: v_lshl_add_u32 v59, v59, 2, v74
    dd 0xbf880f9f    ; 02044: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x0000393b    ; 02048: ds_add_u32 v59, v57 offset:4144
    dd 0x8c7e087e    ; 02050: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf88ff83    ; 02054: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c76640b    ; 02058: v_sub_nc_u32_e32 v59, s11, v50
    dd 0xd44c0008, 0x0202700b    ; 0205c: v_cmp_gt_u32_e64 s8, s11, v56
    dd 0xbf870092    ; 02064: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3276760c    ; 02068: v_lshrrev_b32_e32 v59, s12, v59
    dd 0x7c9876ff, 0x00000100    ; 0206c: v_cmp_gt_u32_e32 vcc_lo, 0x100, v59
    dd 0x8b0d6a08    ; 02074: s_and_b32 s13, s8, vcc_lo
    dd 0xbf870009    ; 02078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200d    ; 0207c: s_and_saveexec_b32 s8, s13
    dd 0xd646003b, 0x0529053b    ; 02080: v_lshl_add_u32 v59, v59, 2, v74
    dd 0xbf880f9f    ; 02088: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x0000393b    ; 0208c: ds_add_u32 v59, v57 offset:4144
    dd 0x8c7e087e    ; 02094: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 02098: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0209c: s_barrier_signal -1
    dd 0x7e100500    ; 020a0: v_readfirstlane_b32 s8, v0
    dd 0x850d8508    ; 020a4: s_lshr_b32 s13, s8, 5
    dd 0xbf94ffff    ; 020a8: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 020ac: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81030, 0x3b000044    ; 020b0: ds_load_b32 v59, v68 offset:4144
    dd 0xd8d81434, 0x4b000044    ; 020b8: ds_load_b32 v75, v68 offset:5172
    dd 0xd8d81838, 0x4c000044    ; 020c0: ds_load_b32 v76, v68 offset:6200
    dd 0xd8d81c3c, 0x4d000044    ; 020c8: ds_load_b32 v77, v68 offset:7228
    dd 0xd8d82040, 0x4e000044    ; 020d0: ds_load_b32 v78, v68 offset:8256
    dd 0xd8d82444, 0x4f000044    ; 020d8: ds_load_b32 v79, v68 offset:9284
    dd 0xd8d82848, 0x50000044    ; 020e0: ds_load_b32 v80, v68 offset:10312
    dd 0xd8d82c4c, 0x51000044    ; 020e8: ds_load_b32 v81, v68 offset:11340
    dd 0xbfc60006    ; 020f0: s_wait_dscnt 0x6
    dd 0x4a76774b    ; 020f4: v_add_nc_u32_e32 v59, v75, v59
    dd 0xbf880f9f    ; 020f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83050, 0x4b000044    ; 020fc: ds_load_b32 v75, v68 offset:12368
    dd 0xd8d83454, 0x52000044    ; 02104: ds_load_b32 v82, v68 offset:13396
    dd 0xbfc60006    ; 0210c: s_wait_dscnt 0x6
    dd 0xd655003b, 0x0536774c    ; 02110: v_add3_u32 v59, v76, v59, v77
    dd 0xbf880f9f    ; 02118: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83858, 0x4c000044    ; 0211c: ds_load_b32 v76, v68 offset:14424
    dd 0xd8d83c5c, 0x4d000044    ; 02124: ds_load_b32 v77, v68 offset:15452
    dd 0xbfc60006    ; 0212c: s_wait_dscnt 0x6
    dd 0xd655003b, 0x053e774e    ; 02130: v_add3_u32 v59, v78, v59, v79
    dd 0xbf880f9f    ; 02138: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84060, 0x4e000044    ; 0213c: ds_load_b32 v78, v68 offset:16480
    dd 0xd8d84464, 0x4f000044    ; 02144: ds_load_b32 v79, v68 offset:17508
    dd 0xd8d84868, 0x53000044    ; 0214c: ds_load_b32 v83, v68 offset:18536
    dd 0xd8d84c6c, 0x54000044    ; 02154: ds_load_b32 v84, v68 offset:19564
    dd 0xd8341030, 0x00003544    ; 0215c: ds_store_b32 v68, v53 offset:4144
    dd 0xd8341434, 0x00003544    ; 02164: ds_store_b32 v68, v53 offset:5172
    dd 0xd8341838, 0x00003544    ; 0216c: ds_store_b32 v68, v53 offset:6200
    dd 0xd8341c3c, 0x00003544    ; 02174: ds_store_b32 v68, v53 offset:7228
    dd 0xd8342040, 0x00003544    ; 0217c: ds_store_b32 v68, v53 offset:8256
    dd 0xd8342444, 0x00003544    ; 02184: ds_store_b32 v68, v53 offset:9284
    dd 0xd8342848, 0x00003544    ; 0218c: ds_store_b32 v68, v53 offset:10312
    dd 0xd8342c4c, 0x00003544    ; 02194: ds_store_b32 v68, v53 offset:11340
    dd 0xd8343050, 0x00003544    ; 0219c: ds_store_b32 v68, v53 offset:12368
    dd 0xd8343454, 0x00003544    ; 021a4: ds_store_b32 v68, v53 offset:13396
    dd 0xd8343858, 0x00003544    ; 021ac: ds_store_b32 v68, v53 offset:14424
    dd 0xd8343c5c, 0x00003544    ; 021b4: ds_store_b32 v68, v53 offset:15452
    dd 0xd8344060, 0x00003544    ; 021bc: ds_store_b32 v68, v53 offset:16480
    dd 0xd8344464, 0x00003544    ; 021c4: ds_store_b32 v68, v53 offset:17508
    dd 0xd8344868, 0x00003544    ; 021cc: ds_store_b32 v68, v53 offset:18536
    dd 0xd8344c6c, 0x00003544    ; 021d4: ds_store_b32 v68, v53 offset:19564
    dd 0xbfc60018    ; 021dc: s_wait_dscnt 0x18
    dd 0xd655003b, 0x05467750    ; 021e0: v_add3_u32 v59, v80, v59, v81
    dd 0xbfc60016    ; 021e8: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 021ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655003b, 0x054a774b    ; 021f0: v_add3_u32 v59, v75, v59, v82
    dd 0xbfc60014    ; 021f8: s_wait_dscnt 0x14
    dd 0xd655003b, 0x0536774c    ; 021fc: v_add3_u32 v59, v76, v59, v77
    dd 0xbfc60012    ; 02204: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 02208: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655003b, 0x053e774e    ; 0220c: v_add3_u32 v59, v78, v59, v79
    dd 0xbfc60010    ; 02214: s_wait_dscnt 0x10
    dd 0xd655003b, 0x05527753    ; 02218: v_add3_u32 v59, v83, v59, v84
    dd 0xbf880f9f    ; 02220: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4b003b49    ; 02224: ds_bpermute_b32 v75, v73, v59
    dd 0xbfc60000    ; 0222c: s_wait_dscnt 0x0
    dd 0xd501004b, 0x0005014b    ; 02230: v_cndmask_b32_e64 v75, v75, 0, s1
    dd 0xbf870001    ; 02238: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96774b    ; 0223c: v_add_nc_u32_e32 v75, v75, v59
    dd 0xbf880f9f    ; 02240: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b48    ; 02244: ds_bpermute_b32 v76, v72, v75
    dd 0xbfc60000    ; 0224c: s_wait_dscnt 0x0
    dd 0xd501004c, 0x0019014c    ; 02250: v_cndmask_b32_e64 v76, v76, 0, s6
    dd 0xbf88ff83    ; 02258: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0225c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 02260: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbf880f9f    ; 02264: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b47    ; 02268: ds_bpermute_b32 v76, v71, v75
    dd 0xbfc60000    ; 02270: s_wait_dscnt 0x0
    dd 0xd501004c, 0x0015014c    ; 02274: v_cndmask_b32_e64 v76, v76, 0, s5
    dd 0xbf88ff83    ; 0227c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02280: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 02284: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbf880f9f    ; 02288: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b46    ; 0228c: ds_bpermute_b32 v76, v70, v75
    dd 0xbfc60000    ; 02294: s_wait_dscnt 0x0
    dd 0xd501004c, 0x0011014c    ; 02298: v_cndmask_b32_e64 v76, v76, 0, s4
    dd 0xbf88ff83    ; 022a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 022a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 022a8: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbf880f9f    ; 022ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b45    ; 022b0: ds_bpermute_b32 v76, v69, v75
    dd 0xbfc60000    ; 022b8: s_wait_dscnt 0x0
    dd 0xd501004c, 0x000d014c    ; 022bc: v_cndmask_b32_e64 v76, v76, 0, s3
    dd 0xbf88ff83    ; 022c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 022c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 022cc: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbe972002    ; 022d0: s_and_saveexec_b32 s23, s2
    dd 0x8419820d    ; 022d4: s_lshl_b32 s25, s13, 2
    dd 0xbf870009    ; 022d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e980219    ; 022dc: v_mov_b32_e32 v76, s25
    dd 0xbf880f9f    ; 022e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004b4c    ; 022e4: ds_store_b32 v76, v75
    dd 0x8c7e177e    ; 022ec: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfc60000    ; 022f0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 022f4: s_barrier_signal -1
    dd 0xbf07800d    ; 022f8: s_cmp_lg_u32 s13, 0
    dd 0x986a80c1    ; 022fc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 02300: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 02304: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 02308: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x4c000035    ; 0230c: ds_load_b128 v[76:79], v53
    dd 0xdbf80010, 0x50000035    ; 02314: ds_load_b96 v[80:82], v53 offset:16
    dd 0xbfc60001    ; 0231c: s_wait_dscnt 0x1
    dd 0x02989880    ; 02320: v_cndmask_b32_e32 v76, 0, v76, vcc_lo
    dd 0x986a80c1    ; 02324: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 02328: s_cmp_gt_u32 s8, 0x5f
    dd 0x029a9a80    ; 02330: v_cndmask_b32_e32 v77, 0, v77, vcc_lo
    dd 0x986a80c1    ; 02334: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 02338: s_cmp_gt_u32 s8, 0x7f
    dd 0x029c9c80    ; 02340: v_cndmask_b32_e32 v78, 0, v78, vcc_lo
    dd 0x986a80c1    ; 02344: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca609e80, 0x4d4c994d    ; 02348: v_dual_cndmask_b32 v77, 0, v79 :: v_dual_add_nc_u32 v76, v77, v76
    dd 0xbf08ff08, 0x0000009f    ; 02350: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 02358: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 0235c: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 02360: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf40914c, 0x004e0080, 0x4e6a504c    ; 02364: v_dual_add_nc_u32 v76, v76, v78 :: v_dual_cndmask_b32 v78, 0, v80, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 02370: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 02378: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a989b4c    ; 0237c: v_add_nc_u32_e32 v76, v76, v77
    dd 0x029aa280    ; 02380: v_cndmask_b32_e32 v77, 0, v81, vcc_lo
    dd 0xbf08ff08, 0x000000df    ; 02384: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 0238c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 02390: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a989d4c    ; 02394: v_add_nc_u32_e32 v76, v76, v78
    dd 0xcf250080, 0x6a52014c, 0x4c004d4e    ; 02398: v_dual_cndmask_b32 v78, 0, v82, vcc_lo :: v_dual_add_nc_u32 v76, v76, v77
    dd 0xbf870091    ; 023a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655004b, 0x052e9d4c    ; 023a8: v_add3_u32 v75, v76, v78, v75
    dd 0x4c96774b    ; 023b0: v_sub_nc_u32_e32 v75, v75, v59
    dd 0xbf870091    ; 023b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a969609    ; 023b8: v_add_nc_u32_e32 v75, s9, v75
    dd 0x4a76774b    ; 023bc: v_add_nc_u32_e32 v59, v75, v59
    dd 0x7c989615    ; 023c0: v_cmp_gt_u32_e32 vcc_lo, s21, v75
    dd 0xbf870002    ; 023c4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44b0008, 0x02027615    ; 023c8: v_cmp_le_u32_e64 s8, s21, v59
    dd 0xd44c0009, 0x02027615    ; 023d0: v_cmp_gt_u32_e64 s9, s21, v59
    dd 0x8b0d086a    ; 023d8: s_and_b32 s13, vcc_lo, s8
    dd 0x8c086a09    ; 023dc: s_or_b32 s8, s9, vcc_lo
    dd 0xbe89200d    ; 023e0: s_and_saveexec_b32 s9, s13
    dd 0xbfa5000c    ; 023e4: s_cbranch_execz 12
    dd 0xbf08870c    ; 023e8: s_cmp_gt_u32 s12, 7
    dd 0x980d1e0a    ; 023ec: s_cselect_b32 s13, s10, s30
    dd 0x91087e08    ; 023f0: s_and_not1_b32 s8, s8, exec_lo
    dd 0x7c98760d    ; 023f4: v_cmp_gt_u32_e32 vcc_lo, s13, v59
    dd 0xd5207c3b, 0x01aa0080    ; 023f8: v_add_co_ci_u32_e64 v59, null, 0, v0, vcc_lo
    dd 0xbf886f9f    ; 02400: s_wait_alu depctr_va_vdst(6)
    dd 0xd834002c, 0x00004b35    ; 02404: ds_store_b32 v53, v75 offset:44
    dd 0xbf880f9f    ; 0240c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380a09, 0x00003b35    ; 02410: ds_store_2addr_b32 v53, v59, v0 offset0:9 offset1:10
    dd 0x8c7e097e    ; 02418: s_or_b32 exec_lo, exec_lo, s9
    dd 0x8b090807    ; 0241c: s_and_b32 s9, s7, s8
    dd 0xbf870009    ; 02420: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 02424: s_and_saveexec_b32 s8, s9
    dd 0xd8340024, 0x00003a35    ; 02428: ds_store_b32 v53, v58 offset:36
    dd 0x8c7e087e    ; 02430: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 02434: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02438: s_barrier_signal -1
    dd 0xbf94ffff    ; 0243c: s_barrier_wait 0xffff
    dd 0xbf886f9f    ; 02440: s_wait_alu depctr_va_vdst(6)
    dd 0xd8dc0a09, 0x4c000035    ; 02444: ds_load_2addr_b32 v[76:77], v53 offset0:9 offset1:10
    dd 0xbf880f87    ; 0244c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xd8d8002c, 0x3b000035    ; 02450: ds_load_b32 v59, v53 offset:44
    dd 0xbfc60001    ; 02458: s_wait_dscnt 0x1
    dd 0x7e10054c    ; 0245c: v_readfirstlane_b32 s8, v76
    dd 0x7e1a054d    ; 02460: v_readfirstlane_b32 s13, v77
    dd 0xbfc60000    ; 02464: s_wait_dscnt 0x0
    dd 0x7e12053b    ; 02468: v_readfirstlane_b32 s9, v59
    dd 0xbf07c108    ; 0246c: s_cmp_lg_u32 s8, -1
    dd 0xbfa10011    ; 02470: s_cbranch_scc0 17
    dd 0xbf070d08    ; 02474: s_cmp_lg_u32 s8, s13
    dd 0x980d80c1    ; 02478: s_cselect_b32 s13, -1, 0
    dd 0xbf0a880c    ; 0247c: s_cmp_lt_u32 s12, 8
    dd 0x981780c1    ; 02480: s_cselect_b32 s23, -1, 0
    dd 0xbf870499    ; 02484: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0d170d    ; 02488: s_or_b32 s13, s13, s23
    dd 0x8b6a0d7e    ; 0248c: s_and_b32 vcc_lo, exec_lo, s13
    dd 0xbfa3fec8    ; 02490: s_cbranch_vccz 65224
    dd 0xbf078008    ; 02494: s_cmp_lg_u32 s8, 0
    dd 0xbfa1000f    ; 02498: s_cbranch_scc0 15
    dd 0x84080c08    ; 0249c: s_lshl_b32 s8, s8, s12
    dd 0xbf8704b9    ; 024a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x810dc108    ; 024a4: s_add_co_i32 s13, s8, -1
    dd 0xbe880080    ; 024a8: s_mov_b32 s8, 0
    dd 0x8a8e0d0b    ; 024ac: s_max_u32 s14, s11, s13
    dd 0x818e0d0e    ; 024b0: s_sub_co_i32 s14, s14, s13
    dd 0xbfa0fec3    ; 024b4: s_branch 65219
    dd 0xbf06980c    ; 024b8: s_cmp_eq_u32 s12, 24
    dd 0xbe8c0098    ; 024bc: s_mov_b32 s12, 24
    dd 0xbfa10003    ; 024c0: s_cbranch_scc0 3
    dd 0xbe8e0080    ; 024c4: s_mov_b32 s14, 0
    dd 0xbe880080    ; 024c8: s_mov_b32 s8, 0
    dd 0xbfa0febd    ; 024cc: s_branch 65213
    dd 0xbe890080    ; 024d0: s_mov_b32 s9, 0
    dd 0xbfa0feba    ; 024d4: s_branch 65210
    dd 0x810e810b    ; 024d8: s_add_co_i32 s14, s11, 1
    dd 0xbe880080    ; 024dc: s_mov_b32 s8, 0
    dd 0xbfa0feb8    ; 024e0: s_branch 65208
    dd 0x8aa6810e    ; 024e4: s_max_u32 s38, s14, 1
    dd 0x84088216    ; 024e8: s_lshl_b32 s8, s22, 2
    dd 0x9824c180    ; 024ec: s_cselect_b32 s36, 0, -1
    dd 0xbf870009    ; 024f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a247e    ; 024f4: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa40d44    ; 024f8: s_cbranch_vccnz 3396
    dd 0xbfc00001    ; 024fc: s_wait_loadcnt 0x1
    dd 0x7c965c26    ; 02500: v_cmp_le_u32_e32 vcc_lo, s38, v46
    dd 0xd658003b, 0x02010080    ; 02504: v_or3_b32 v59, 0, 0, 0
    dd 0xd5010032, 0x01a90280    ; 0250c: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c985e26    ; 02514: v_cmp_gt_u32_e32 vcc_lo, s38, v47
    dd 0xd5010033, 0x01a90082    ; 02518: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c986026    ; 02520: v_cmp_gt_u32_e32 vcc_lo, s38, v48
    dd 0xbf8700c2    ; 02524: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x38646533    ; 02528: v_or_b32_e32 v50, v51, v50
    dd 0xd5010033, 0x01a90084    ; 0252c: v_cndmask_b32_e64 v51, 4, 0, vcc_lo
    dd 0x7c986226    ; 02534: v_cmp_gt_u32_e32 vcc_lo, s38, v49
    dd 0xd5010034, 0x01a90088    ; 02538: v_cndmask_b32_e64 v52, 8, 0, vcc_lo
    dd 0xd658003a, 0x04d26533    ; 02540: v_or3_b32 v58, v51, v50, v52
    dd 0xbf088408    ; 02548: s_cmp_gt_u32 s8, 4
    dd 0x982380c1    ; 0254c: s_cselect_b32 s35, -1, 0
    dd 0xbf0a8508    ; 02550: s_cmp_lt_u32 s8, 5
    dd 0xbfa20019    ; 02554: s_cbranch_scc1 25
    dd 0xbfc00000    ; 02558: s_wait_loadcnt 0x0
    dd 0x7c985426    ; 0255c: v_cmp_gt_u32_e32 vcc_lo, s38, v42
    dd 0xbf88ff83    ; 02560: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 02564: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a90090    ; 0256c: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c985626    ; 02574: v_cmp_gt_u32_e32 vcc_lo, s38, v43
    dd 0xbf870153    ; 02578: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 0257c: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900a0    ; 02584: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c985826    ; 0258c: v_cmp_gt_u32_e32 vcc_lo, s38, v44
    dd 0xd5010034, 0x01a900c0    ; 02590: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c985a26    ; 02598: v_cmp_gt_u32_e32 vcc_lo, s38, v45
    dd 0xd6580032, 0x04d26732    ; 0259c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 025a4: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 025b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 025b4: v_or3_b32 v58, v50, v51, v58
    dd 0xbf088808    ; 025bc: s_cmp_gt_u32 s8, 8
    dd 0x982280c1    ; 025c0: s_cselect_b32 s34, -1, 0
    dd 0xbf0a8908    ; 025c4: s_cmp_lt_u32 s8, 9
    dd 0xbfa200ab    ; 025c8: s_cbranch_scc1 171
    dd 0xbfc00001    ; 025cc: s_wait_loadcnt 0x1
    dd 0x7c984c26    ; 025d0: v_cmp_gt_u32_e32 vcc_lo, s38, v38
    dd 0xbf88ff83    ; 025d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 025d8: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 025e0: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c984e26    ; 025ec: v_cmp_gt_u32_e32 vcc_lo, s38, v39
    dd 0xbf870153    ; 025f0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 025f4: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 025fc: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c985026    ; 02608: v_cmp_gt_u32_e32 vcc_lo, s38, v40
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 0260c: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c985226    ; 02618: v_cmp_gt_u32_e32 vcc_lo, s38, v41
    dd 0xd6580032, 0x04d26732    ; 0261c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 02624: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 02630: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 02634: v_or3_b32 v58, v50, v51, v58
    dd 0xbf088c08    ; 0263c: s_cmp_gt_u32 s8, 12
    dd 0x982180c1    ; 02640: s_cselect_b32 s33, -1, 0
    dd 0xbf0a8d08    ; 02644: s_cmp_lt_u32 s8, 13
    dd 0xbfa1008f    ; 02648: s_cbranch_scc0 143
    dd 0xbf089008    ; 0264c: s_cmp_gt_u32 s8, 16
    dd 0x981f80c1    ; 02650: s_cselect_b32 s31, -1, 0
    dd 0xbf0a9108    ; 02654: s_cmp_lt_u32 s8, 17
    dd 0xbfa200ab    ; 02658: s_cbranch_scc1 171
    dd 0xbfc00001    ; 0265c: s_wait_loadcnt 0x1
    dd 0x7c983c26    ; 02660: v_cmp_gt_u32_e32 vcc_lo, s38, v30
    dd 0xbf88ff83    ; 02664: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 02668: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00010000    ; 02670: v_cndmask_b32_e64 v50, 0x10000, 0, vcc_lo
    dd 0x7c983e26    ; 0267c: v_cmp_gt_u32_e32 vcc_lo, s38, v31
    dd 0xbf870153    ; 02680: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 02684: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00020000    ; 0268c: v_cndmask_b32_e64 v51, 0x20000, 0, vcc_lo
    dd 0x7c984026    ; 02698: v_cmp_gt_u32_e32 vcc_lo, s38, v32
    dd 0xd5010034, 0x01a900ff, 0x00040000    ; 0269c: v_cndmask_b32_e64 v52, 0x40000, 0, vcc_lo
    dd 0x7c984226    ; 026a8: v_cmp_gt_u32_e32 vcc_lo, s38, v33
    dd 0xd6580032, 0x04d26732    ; 026ac: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00080000    ; 026b4: v_cndmask_b32_e64 v51, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 026c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 026c4: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089408    ; 026cc: s_cmp_gt_u32 s8, 20
    dd 0x981d80c1    ; 026d0: s_cselect_b32 s29, -1, 0
    dd 0xbf0a9508    ; 026d4: s_cmp_lt_u32 s8, 21
    dd 0xbfa1008f    ; 026d8: s_cbranch_scc0 143
    dd 0xbf089808    ; 026dc: s_cmp_gt_u32 s8, 24
    dd 0x981c80c1    ; 026e0: s_cselect_b32 s28, -1, 0
    dd 0xbf0a9908    ; 026e4: s_cmp_lt_u32 s8, 25
    dd 0xbfa200ab    ; 026e8: s_cbranch_scc1 171
    dd 0xbfc00001    ; 026ec: s_wait_loadcnt 0x1
    dd 0x7c982c26    ; 026f0: v_cmp_gt_u32_e32 vcc_lo, s38, v22
    dd 0xbf88ff83    ; 026f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 026f8: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x01000000    ; 02700: v_cndmask_b32_e64 v50, 0x1000000, 0, vcc_lo
    dd 0x7c982e26    ; 0270c: v_cmp_gt_u32_e32 vcc_lo, s38, v23
    dd 0xbf870153    ; 02710: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 02714: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x02000000    ; 0271c: v_cndmask_b32_e64 v51, 0x2000000, 0, vcc_lo
    dd 0x7c983026    ; 02728: v_cmp_gt_u32_e32 vcc_lo, s38, v24
    dd 0xd5010034, 0x01a900ff, 0x04000000    ; 0272c: v_cndmask_b32_e64 v52, 0x4000000, 0, vcc_lo
    dd 0x7c983226    ; 02738: v_cmp_gt_u32_e32 vcc_lo, s38, v25
    dd 0xd6580032, 0x04d26732    ; 0273c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x08000000    ; 02744: v_cndmask_b32_e64 v51, 0x8000000, 0, vcc_lo
    dd 0xbf870001    ; 02750: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 02754: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089c08    ; 0275c: s_cmp_gt_u32 s8, 28
    dd 0x981b80c1    ; 02760: s_cselect_b32 s27, -1, 0
    dd 0xbf0a9d08    ; 02764: s_cmp_lt_u32 s8, 29
    dd 0xbfa1008f    ; 02768: s_cbranch_scc0 143
    dd 0xbf08a008    ; 0276c: s_cmp_gt_u32 s8, 32
    dd 0x981a80c1    ; 02770: s_cselect_b32 s26, -1, 0
    dd 0xbf0aa108    ; 02774: s_cmp_lt_u32 s8, 33
    dd 0xbfa200aa    ; 02778: s_cbranch_scc1 170
    dd 0xbfc00001    ; 0277c: s_wait_loadcnt 0x1
    dd 0x7c961c26    ; 02780: v_cmp_le_u32_e32 vcc_lo, s38, v14
    dd 0xd5010032, 0x01a90280    ; 02784: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c981e26    ; 0278c: v_cmp_gt_u32_e32 vcc_lo, s38, v15
    dd 0xd5010033, 0x01a90082    ; 02790: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c982026    ; 02798: v_cmp_gt_u32_e32 vcc_lo, s38, v16
    dd 0xd5010034, 0x01a90084    ; 0279c: v_cndmask_b32_e64 v52, 4, 0, vcc_lo
    dd 0x7c982226    ; 027a4: v_cmp_gt_u32_e32 vcc_lo, s38, v17
    dd 0xbf870132    ; 027a8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 027ac: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a90088    ; 027b4: v_cndmask_b32_e64 v51, 8, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 027bc: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 027c4: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 027cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 027d0: v_or3_b32 v58, v52, 0, v58
    dd 0xbf08a408    ; 027d8: s_cmp_gt_u32 s8, 36
    dd 0x981980c1    ; 027dc: s_cselect_b32 s25, -1, 0
    dd 0xbf0aa508    ; 027e0: s_cmp_lt_u32 s8, 37
    dd 0xbfa10093    ; 027e4: s_cbranch_scc0 147
    dd 0xbf08a808    ; 027e8: s_cmp_gt_u32 s8, 40
    dd 0x981780c1    ; 027ec: s_cselect_b32 s23, -1, 0
    dd 0xbf0aa908    ; 027f0: s_cmp_lt_u32 s8, 41
    dd 0xbfa200ab    ; 027f4: s_cbranch_scc1 171
    dd 0xbfc00001    ; 027f8: s_wait_loadcnt 0x1
    dd 0x7c980c26    ; 027fc: v_cmp_gt_u32_e32 vcc_lo, s38, v6
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 02800: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c980e26    ; 0280c: v_cmp_gt_u32_e32 vcc_lo, s38, v7
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 02810: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c981026    ; 0281c: v_cmp_gt_u32_e32 vcc_lo, s38, v8
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 02820: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c981226    ; 0282c: v_cmp_gt_u32_e32 vcc_lo, s38, v9
    dd 0xbf870132    ; 02830: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 02834: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 0283c: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 02848: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 02850: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 02858: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 0285c: v_or3_b32 v58, v52, 0, v58
    dd 0xbf08ac08    ; 02864: s_cmp_gt_u32 s8, 44
    dd 0x981680c1    ; 02868: s_cselect_b32 s22, -1, 0
    dd 0xbf0aad08    ; 0286c: s_cmp_lt_u32 s8, 45
    dd 0xbfa10090    ; 02870: s_cbranch_scc0 144
    dd 0xbfa000aa    ; 02874: s_branch 170
    dd 0xbf088c08    ; 02878: s_cmp_gt_u32 s8, 12
    dd 0x982180c1    ; 0287c: s_cselect_b32 s33, -1, 0
    dd 0xbf0a8d08    ; 02880: s_cmp_lt_u32 s8, 13
    dd 0xbfa2ff71    ; 02884: s_cbranch_scc1 65393
    dd 0xbfc00000    ; 02888: s_wait_loadcnt 0x0
    dd 0x7c984426    ; 0288c: v_cmp_gt_u32_e32 vcc_lo, s38, v34
    dd 0xbf88ff83    ; 02890: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 02894: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 0289c: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c984626    ; 028a8: v_cmp_gt_u32_e32 vcc_lo, s38, v35
    dd 0xbf870153    ; 028ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 028b0: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 028b8: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c984826    ; 028c4: v_cmp_gt_u32_e32 vcc_lo, s38, v36
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 028c8: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c984a26    ; 028d4: v_cmp_gt_u32_e32 vcc_lo, s38, v37
    dd 0xd6580032, 0x04d26732    ; 028d8: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 028e0: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 028ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 028f0: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089008    ; 028f8: s_cmp_gt_u32 s8, 16
    dd 0x981f80c1    ; 028fc: s_cselect_b32 s31, -1, 0
    dd 0xbf0a9108    ; 02900: s_cmp_lt_u32 s8, 17
    dd 0xbfa1ff55    ; 02904: s_cbranch_scc0 65365
    dd 0xbf089408    ; 02908: s_cmp_gt_u32 s8, 20
    dd 0x981d80c1    ; 0290c: s_cselect_b32 s29, -1, 0
    dd 0xbf0a9508    ; 02910: s_cmp_lt_u32 s8, 21
    dd 0xbfa2ff71    ; 02914: s_cbranch_scc1 65393
    dd 0xbfc00000    ; 02918: s_wait_loadcnt 0x0
    dd 0x7c983426    ; 0291c: v_cmp_gt_u32_e32 vcc_lo, s38, v26
    dd 0xbf88ff83    ; 02920: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 02924: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00100000    ; 0292c: v_cndmask_b32_e64 v50, 0x100000, 0, vcc_lo
    dd 0x7c983626    ; 02938: v_cmp_gt_u32_e32 vcc_lo, s38, v27
    dd 0xbf870153    ; 0293c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 02940: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00200000    ; 02948: v_cndmask_b32_e64 v51, 0x200000, 0, vcc_lo
    dd 0x7c983826    ; 02954: v_cmp_gt_u32_e32 vcc_lo, s38, v28
    dd 0xd5010034, 0x01a900ff, 0x00400000    ; 02958: v_cndmask_b32_e64 v52, 0x400000, 0, vcc_lo
    dd 0x7c983a26    ; 02964: v_cmp_gt_u32_e32 vcc_lo, s38, v29
    dd 0xd6580032, 0x04d26732    ; 02968: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00800000    ; 02970: v_cndmask_b32_e64 v51, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 0297c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 02980: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089808    ; 02988: s_cmp_gt_u32 s8, 24
    dd 0x981c80c1    ; 0298c: s_cselect_b32 s28, -1, 0
    dd 0xbf0a9908    ; 02990: s_cmp_lt_u32 s8, 25
    dd 0xbfa1ff55    ; 02994: s_cbranch_scc0 65365
    dd 0xbf089c08    ; 02998: s_cmp_gt_u32 s8, 28
    dd 0x981b80c1    ; 0299c: s_cselect_b32 s27, -1, 0
    dd 0xbf0a9d08    ; 029a0: s_cmp_lt_u32 s8, 29
    dd 0xbfa2ff71    ; 029a4: s_cbranch_scc1 65393
    dd 0xbfc00000    ; 029a8: s_wait_loadcnt 0x0
    dd 0x7c982426    ; 029ac: v_cmp_gt_u32_e32 vcc_lo, s38, v18
    dd 0xbf88ff83    ; 029b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 029b4: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x10000000    ; 029bc: v_cndmask_b32_e64 v50, 0x10000000, 0, vcc_lo
    dd 0x7c982626    ; 029c8: v_cmp_gt_u32_e32 vcc_lo, s38, v19
    dd 0xbf870153    ; 029cc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 029d0: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x20000000    ; 029d8: v_cndmask_b32_e64 v51, 0x20000000, 0, vcc_lo
    dd 0x7c982826    ; 029e4: v_cmp_gt_u32_e32 vcc_lo, s38, v20
    dd 0xd5010034, 0x01a900f4    ; 029e8: v_cndmask_b32_e64 v52, 2.0, 0, vcc_lo
    dd 0x7c982a26    ; 029f0: v_cmp_gt_u32_e32 vcc_lo, s38, v21
    dd 0xd6580032, 0x04d26732    ; 029f4: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x80000000    ; 029fc: v_cndmask_b32_e64 v51, 0x80000000, 0, vcc_lo
    dd 0xbf870001    ; 02a08: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 02a0c: v_or3_b32 v58, v50, v51, v58
    dd 0xbf08a008    ; 02a14: s_cmp_gt_u32 s8, 32
    dd 0x981a80c1    ; 02a18: s_cselect_b32 s26, -1, 0
    dd 0xbf0aa108    ; 02a1c: s_cmp_lt_u32 s8, 33
    dd 0xbfa1ff56    ; 02a20: s_cbranch_scc0 65366
    dd 0xbf08a408    ; 02a24: s_cmp_gt_u32 s8, 36
    dd 0x981980c1    ; 02a28: s_cselect_b32 s25, -1, 0
    dd 0xbf0aa508    ; 02a2c: s_cmp_lt_u32 s8, 37
    dd 0xbfa2ff6d    ; 02a30: s_cbranch_scc1 65389
    dd 0xbfc00000    ; 02a34: s_wait_loadcnt 0x0
    dd 0x7c981426    ; 02a38: v_cmp_gt_u32_e32 vcc_lo, s38, v10
    dd 0xd5010032, 0x01a90090    ; 02a3c: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c981626    ; 02a44: v_cmp_gt_u32_e32 vcc_lo, s38, v11
    dd 0xd5010033, 0x01a900a0    ; 02a48: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c981826    ; 02a50: v_cmp_gt_u32_e32 vcc_lo, s38, v12
    dd 0xd5010034, 0x01a900c0    ; 02a54: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c981a26    ; 02a5c: v_cmp_gt_u32_e32 vcc_lo, s38, v13
    dd 0xbf870132    ; 02a60: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 02a64: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 02a6c: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 02a78: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 02a80: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 02a88: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 02a8c: v_or3_b32 v58, v52, 0, v58
    dd 0xbf08a808    ; 02a94: s_cmp_gt_u32 s8, 40
    dd 0x981780c1    ; 02a98: s_cselect_b32 s23, -1, 0
    dd 0xbf0aa908    ; 02a9c: s_cmp_lt_u32 s8, 41
    dd 0xbfa1ff55    ; 02aa0: s_cbranch_scc0 65365
    dd 0xbf08ac08    ; 02aa4: s_cmp_gt_u32 s8, 44
    dd 0x981680c1    ; 02aa8: s_cselect_b32 s22, -1, 0
    dd 0xbf0aad08    ; 02aac: s_cmp_lt_u32 s8, 45
    dd 0xbfa2001b    ; 02ab0: s_cbranch_scc1 27
    dd 0xbfc00000    ; 02ab4: s_wait_loadcnt 0x0
    dd 0x7c980426    ; 02ab8: v_cmp_gt_u32_e32 vcc_lo, s38, v2
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 02abc: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c980626    ; 02ac8: v_cmp_gt_u32_e32 vcc_lo, s38, v3
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 02acc: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c980826    ; 02ad8: v_cmp_gt_u32_e32 vcc_lo, s38, v4
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 02adc: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c980a26    ; 02ae8: v_cmp_gt_u32_e32 vcc_lo, s38, v5
    dd 0xbf870132    ; 02aec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 02af0: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 02af8: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 02b04: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 02b0c: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 02b14: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 02b18: v_or3_b32 v58, v52, 0, v58
    dd 0xbf870121    ; 02b20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd71e0032, 0x0201013a    ; 02b24: v_bcnt_u32_b32 v50, v58, 0
    dd 0x7e180500    ; 02b2c: v_readfirstlane_b32 s12, v0
    dd 0xd71e004b, 0x0202653b    ; 02b30: v_bcnt_u32_b32 v75, v59, v50
    dd 0x8508850c    ; 02b38: s_lshr_b32 s8, s12, 5
    dd 0xbf880f9f    ; 02b3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x32004b49    ; 02b40: ds_bpermute_b32 v50, v73, v75
    dd 0xbfc60000    ; 02b48: s_wait_dscnt 0x0
    dd 0xd5010032, 0x00050132    ; 02b4c: v_cndmask_b32_e64 v50, v50, 0, s1
    dd 0xbf870001    ; 02b54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a649732    ; 02b58: v_add_nc_u32_e32 v50, v50, v75
    dd 0xbf880f9f    ; 02b5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x33003248    ; 02b60: ds_bpermute_b32 v51, v72, v50
    dd 0xbfc60000    ; 02b68: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00190133    ; 02b6c: v_cndmask_b32_e64 v51, v51, 0, s6
    dd 0xbf88ff83    ; 02b74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02b78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a646533    ; 02b7c: v_add_nc_u32_e32 v50, v51, v50
    dd 0xbf880f9f    ; 02b80: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x33003247    ; 02b84: ds_bpermute_b32 v51, v71, v50
    dd 0xbfc60000    ; 02b8c: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00150133    ; 02b90: v_cndmask_b32_e64 v51, v51, 0, s5
    dd 0xbf88ff83    ; 02b98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700d1    ; 02b9c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a646533    ; 02ba0: v_add_nc_u32_e32 v50, v51, v50
    dd 0xbf880f9f    ; 02ba4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x33003246    ; 02ba8: ds_bpermute_b32 v51, v70, v50
    dd 0xbfc60000    ; 02bb0: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00110133    ; 02bb4: v_cndmask_b32_e64 v51, v51, 0, s4
    dd 0x4a666533    ; 02bbc: v_add_nc_u32_e32 v51, v51, v50
    dd 0xbf880f83    ; 02bc0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x32003345    ; 02bc4: ds_bpermute_b32 v50, v69, v51
    dd 0xbfc60000    ; 02bcc: s_wait_dscnt 0x0
    dd 0xd5010034, 0x000d0132    ; 02bd0: v_cndmask_b32_e64 v52, v50, 0, s3
    dd 0xbf8704a1    ; 02bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf210080, 0x00000134, 0x4c003332    ; 02bdc: v_dual_mov_b32 v50, 0 :: v_dual_add_nc_u32 v76, v52, v51
    dd 0xbe892002    ; 02be8: s_and_saveexec_b32 s9, s2
    dd 0x8d09097e    ; 02bec: s_xor_b32 s9, exec_lo, s9
    dd 0x840a8208    ; 02bf0: s_lshl_b32 s10, s8, 2
    dd 0xbf88ff83    ; 02bf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e66020a    ; 02bf8: v_mov_b32_e32 v51, s10
    dd 0xbf880f9f    ; 02bfc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004c33    ; 02c00: ds_store_b32 v51, v76
    dd 0x8c7e097e    ; 02c08: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbfc60000    ; 02c0c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02c10: s_barrier_signal -1
    dd 0xbf078008    ; 02c14: s_cmp_lg_u32 s8, 0
    dd 0x986a80c1    ; 02c18: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf0c    ; 02c1c: s_cmp_gt_u32 s12, 63
    dd 0x980880c1    ; 02c20: s_cselect_b32 s8, -1, 0
    dd 0xbf08ff0c, 0x0000005f    ; 02c24: s_cmp_gt_u32 s12, 0x5f
    dd 0x980980c1    ; 02c2c: s_cselect_b32 s9, -1, 0
    dd 0xbf08ff0c, 0x0000007f    ; 02c30: s_cmp_gt_u32 s12, 0x7f
    dd 0x980a80c1    ; 02c38: s_cselect_b32 s10, -1, 0
    dd 0xbf08ff0c, 0x0000009f    ; 02c3c: s_cmp_gt_u32 s12, 0x9f
    dd 0x980b80c1    ; 02c44: s_cselect_b32 s11, -1, 0
    dd 0xbf94ffff    ; 02c48: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02c4c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x36000032    ; 02c50: ds_load_b128 v[54:57], v50
    dd 0xbf88ff83    ; 02c58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0010, 0x32000032    ; 02c5c: ds_load_b128 v[50:53], v50 offset:16
    dd 0xbf08ff0c, 0x000000bf    ; 02c64: s_cmp_gt_u32 s12, 0xbf
    dd 0x980d80c1    ; 02c6c: s_cselect_b32 s13, -1, 0
    dd 0xbf08ff0c, 0x000000df    ; 02c70: s_cmp_gt_u32 s12, 0xdf
    dd 0x980c80c1    ; 02c78: s_cselect_b32 s12, -1, 0
    dd 0xbfc60001    ; 02c7c: s_wait_dscnt 0x1
    dd 0x4a9a6d37    ; 02c80: v_add_nc_u32_e32 v77, v55, v54
    dd 0xbf870091    ; 02c84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a9a714d    ; 02c88: v_add_nc_u32_e32 v77, v77, v56
    dd 0x4a9a734d    ; 02c8c: v_add_nc_u32_e32 v77, v77, v57
    dd 0xbfc60000    ; 02c90: s_wait_dscnt 0x0
    dd 0xbf870091    ; 02c94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a9a654d    ; 02c98: v_add_nc_u32_e32 v77, v77, v50
    dd 0x4a9a674d    ; 02c9c: v_add_nc_u32_e32 v77, v77, v51
    dd 0xbf870091    ; 02ca0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a9a694d    ; 02ca4: v_add_nc_u32_e32 v77, v77, v52
    dd 0x4a6a6b4d    ; 02ca8: v_add_nc_u32_e32 v53, v77, v53
    dd 0xbf870001    ; 02cac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e0535    ; 02cb0: v_readfirstlane_b32 s39, v53
    dd 0xbf0b1e27    ; 02cb4: s_cmp_le_u32 s39, s30
    dd 0xbfa20494    ; 02cb8: s_cbranch_scc1 1172
    dd 0xbf88ff83    ; 02cbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100081, 0x32320080    ; 02cc0: v_dual_mov_b32 v50, 1 :: v_dual_mov_b32 v51, 0
    dd 0x7e6802c1    ; 02cc8: v_mov_b32_e32 v52, -1
    dd 0xbe890080    ; 02ccc: s_mov_b32 s9, 0
    dd 0xbfa00003    ; 02cd0: s_branch 3
    dd 0xbe8e0080    ; 02cd4: s_mov_b32 s14, 0
    dd 0x8b087e08    ; 02cd8: s_and_b32 s8, s8, exec_lo
    dd 0xbfa204a4    ; 02cdc: s_cbranch_scc1 1188
    dd 0x81882625    ; 02ce0: s_sub_co_i32 s8, s37, s38
    dd 0xbf870499    ; 02ce4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8a0a08    ; 02ce8: s_clz_i32_u32 s10, s8
    dd 0x818a0a98    ; 02cec: s_sub_co_i32 s10, 24, s10
    dd 0xbf08ff08, 0x000000ff    ; 02cf0: s_cmp_gt_u32 s8, 0xff
    dd 0x980a800a    ; 02cf8: s_cselect_b32 s10, s10, 0
    dd 0x8b6a247e    ; 02cfc: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa40044    ; 02d00: s_cbranch_vccnz 68
    dd 0xbfc00001    ; 02d04: s_wait_loadcnt 0x1
    dd 0x7c965c26    ; 02d08: v_cmp_le_u32_e32 vcc_lo, s38, v46
    dd 0xd44e0008, 0x02025c25    ; 02d0c: v_cmp_ge_u32_e64 s8, s37, v46
    dd 0x8b0b086a    ; 02d14: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02d18: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02d1c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50008    ; 02d20: s_cbranch_execz 8
    dd 0x4c6a5c25    ; 02d24: v_sub_nc_u32_e32 v53, s37, v46
    dd 0xbf870091    ; 02d28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02d2c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02d30: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02d38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02d3c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02d44: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965e26    ; 02d48: v_cmp_le_u32_e32 vcc_lo, s38, v47
    dd 0xd44e0008, 0x02025e25    ; 02d4c: v_cmp_ge_u32_e64 s8, s37, v47
    dd 0x8b0b086a    ; 02d54: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02d58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02d5c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02d60: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02d64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5e25    ; 02d68: v_sub_nc_u32_e32 v53, s37, v47
    dd 0xbf870091    ; 02d6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02d70: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02d74: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02d7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02d80: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02d88: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966026    ; 02d8c: v_cmp_le_u32_e32 vcc_lo, s38, v48
    dd 0xd44e0008, 0x02026025    ; 02d90: v_cmp_ge_u32_e64 s8, s37, v48
    dd 0x8b0b086a    ; 02d98: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02d9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02da0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02da4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02da8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a6025    ; 02dac: v_sub_nc_u32_e32 v53, s37, v48
    dd 0xbf870091    ; 02db0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02db4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02db8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02dc0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02dc4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02dcc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966226    ; 02dd0: v_cmp_le_u32_e32 vcc_lo, s38, v49
    dd 0xd44e0008, 0x02026225    ; 02dd4: v_cmp_ge_u32_e64 s8, s37, v49
    dd 0x8b0b086a    ; 02ddc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02de0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02de4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02de8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02dec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a6225    ; 02df0: v_sub_nc_u32_e32 v53, s37, v49
    dd 0xbf870091    ; 02df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02df8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02dfc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02e04: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02e08: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02e10: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 02e14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e23    ; 02e18: s_and_b32 s8, s35, exec_lo
    dd 0xbfa10173    ; 02e1c: s_cbranch_scc0 371
    dd 0xbfc00000    ; 02e20: s_wait_loadcnt 0x0
    dd 0x7c965426    ; 02e24: v_cmp_le_u32_e32 vcc_lo, s38, v42
    dd 0xd44e0008, 0x02025425    ; 02e28: v_cmp_ge_u32_e64 s8, s37, v42
    dd 0x8b0b086a    ; 02e30: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02e34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02e38: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02e3c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02e40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5425    ; 02e44: v_sub_nc_u32_e32 v53, s37, v42
    dd 0xbf870091    ; 02e48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02e4c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02e50: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02e58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02e5c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02e64: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965626    ; 02e68: v_cmp_le_u32_e32 vcc_lo, s38, v43
    dd 0xd44e0008, 0x02025625    ; 02e6c: v_cmp_ge_u32_e64 s8, s37, v43
    dd 0x8b0b086a    ; 02e74: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02e78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02e7c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02e80: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02e84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5625    ; 02e88: v_sub_nc_u32_e32 v53, s37, v43
    dd 0xbf870091    ; 02e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02e90: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02e94: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02e9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02ea0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02ea8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965826    ; 02eac: v_cmp_le_u32_e32 vcc_lo, s38, v44
    dd 0xd44e0008, 0x02025825    ; 02eb0: v_cmp_ge_u32_e64 s8, s37, v44
    dd 0x8b0b086a    ; 02eb8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02ebc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02ec0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02ec4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02ec8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5825    ; 02ecc: v_sub_nc_u32_e32 v53, s37, v44
    dd 0xbf870091    ; 02ed0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02ed4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02ed8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02ee0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02ee4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02eec: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965a26    ; 02ef0: v_cmp_le_u32_e32 vcc_lo, s38, v45
    dd 0xd44e0008, 0x02025a25    ; 02ef4: v_cmp_ge_u32_e64 s8, s37, v45
    dd 0x8b0b086a    ; 02efc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02f00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02f04: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02f08: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02f0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5a25    ; 02f10: v_sub_nc_u32_e32 v53, s37, v45
    dd 0xbf870091    ; 02f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02f18: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02f1c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02f24: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02f28: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02f30: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 02f34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e22    ; 02f38: s_and_b32 s8, s34, exec_lo
    dd 0xbfa2012d    ; 02f3c: s_cbranch_scc1 301
    dd 0x8b087e21    ; 02f40: s_and_b32 s8, s33, exec_lo
    dd 0xbfa10173    ; 02f44: s_cbranch_scc0 371
    dd 0xbfc00000    ; 02f48: s_wait_loadcnt 0x0
    dd 0x7c964426    ; 02f4c: v_cmp_le_u32_e32 vcc_lo, s38, v34
    dd 0xd44e0008, 0x02024425    ; 02f50: v_cmp_ge_u32_e64 s8, s37, v34
    dd 0x8b0b086a    ; 02f58: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02f5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02f60: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02f64: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02f68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4425    ; 02f6c: v_sub_nc_u32_e32 v53, s37, v34
    dd 0xbf870091    ; 02f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02f74: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02f78: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02f80: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02f84: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02f8c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964626    ; 02f90: v_cmp_le_u32_e32 vcc_lo, s38, v35
    dd 0xd44e0008, 0x02024625    ; 02f94: v_cmp_ge_u32_e64 s8, s37, v35
    dd 0x8b0b086a    ; 02f9c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02fa0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02fa4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02fa8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02fac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4625    ; 02fb0: v_sub_nc_u32_e32 v53, s37, v35
    dd 0xbf870091    ; 02fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02fb8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02fbc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02fc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02fc8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02fd0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964826    ; 02fd4: v_cmp_le_u32_e32 vcc_lo, s38, v36
    dd 0xd44e0008, 0x02024825    ; 02fd8: v_cmp_ge_u32_e64 s8, s37, v36
    dd 0x8b0b086a    ; 02fe0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02fe4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02fe8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02fec: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02ff0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4825    ; 02ff4: v_sub_nc_u32_e32 v53, s37, v36
    dd 0xbf870091    ; 02ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02ffc: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03000: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03008: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0300c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03014: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964a26    ; 03018: v_cmp_le_u32_e32 vcc_lo, s38, v37
    dd 0xd44e0008, 0x02024a25    ; 0301c: v_cmp_ge_u32_e64 s8, s37, v37
    dd 0x8b0b086a    ; 03024: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03028: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0302c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03030: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03034: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4a25    ; 03038: v_sub_nc_u32_e32 v53, s37, v37
    dd 0xbf870091    ; 0303c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03040: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03044: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0304c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03050: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03058: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 0305c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1f    ; 03060: s_and_b32 s8, s31, exec_lo
    dd 0xbfa2012d    ; 03064: s_cbranch_scc1 301
    dd 0x8b087e1d    ; 03068: s_and_b32 s8, s29, exec_lo
    dd 0xbfa10173    ; 0306c: s_cbranch_scc0 371
    dd 0xbfc00000    ; 03070: s_wait_loadcnt 0x0
    dd 0x7c963426    ; 03074: v_cmp_le_u32_e32 vcc_lo, s38, v26
    dd 0xd44e0008, 0x02023425    ; 03078: v_cmp_ge_u32_e64 s8, s37, v26
    dd 0x8b0b086a    ; 03080: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03084: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03088: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0308c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03090: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3425    ; 03094: v_sub_nc_u32_e32 v53, s37, v26
    dd 0xbf870091    ; 03098: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0309c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 030a0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 030a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 030ac: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 030b4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963626    ; 030b8: v_cmp_le_u32_e32 vcc_lo, s38, v27
    dd 0xd44e0008, 0x02023625    ; 030bc: v_cmp_ge_u32_e64 s8, s37, v27
    dd 0x8b0b086a    ; 030c4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 030c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 030cc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 030d0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 030d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3625    ; 030d8: v_sub_nc_u32_e32 v53, s37, v27
    dd 0xbf870091    ; 030dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 030e0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 030e4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 030ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 030f0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 030f8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963826    ; 030fc: v_cmp_le_u32_e32 vcc_lo, s38, v28
    dd 0xd44e0008, 0x02023825    ; 03100: v_cmp_ge_u32_e64 s8, s37, v28
    dd 0x8b0b086a    ; 03108: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0310c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03110: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03114: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03118: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3825    ; 0311c: v_sub_nc_u32_e32 v53, s37, v28
    dd 0xbf870091    ; 03120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03124: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03128: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03130: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03134: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0313c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963a26    ; 03140: v_cmp_le_u32_e32 vcc_lo, s38, v29
    dd 0xd44e0008, 0x02023a25    ; 03144: v_cmp_ge_u32_e64 s8, s37, v29
    dd 0x8b0b086a    ; 0314c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03150: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03154: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03158: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0315c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3a25    ; 03160: v_sub_nc_u32_e32 v53, s37, v29
    dd 0xbf870091    ; 03164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03168: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0316c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03174: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03178: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03180: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03184: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1c    ; 03188: s_and_b32 s8, s28, exec_lo
    dd 0xbfa2012d    ; 0318c: s_cbranch_scc1 301
    dd 0x8b087e1b    ; 03190: s_and_b32 s8, s27, exec_lo
    dd 0xbfa10173    ; 03194: s_cbranch_scc0 371
    dd 0xbfc00000    ; 03198: s_wait_loadcnt 0x0
    dd 0x7c962426    ; 0319c: v_cmp_le_u32_e32 vcc_lo, s38, v18
    dd 0xd44e0008, 0x02022425    ; 031a0: v_cmp_ge_u32_e64 s8, s37, v18
    dd 0x8b0b086a    ; 031a8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 031ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 031b0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 031b4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 031b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2425    ; 031bc: v_sub_nc_u32_e32 v53, s37, v18
    dd 0xbf870091    ; 031c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 031c4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 031c8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 031d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 031d4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 031dc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962626    ; 031e0: v_cmp_le_u32_e32 vcc_lo, s38, v19
    dd 0xd44e0008, 0x02022625    ; 031e4: v_cmp_ge_u32_e64 s8, s37, v19
    dd 0x8b0b086a    ; 031ec: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 031f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 031f4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 031f8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 031fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2625    ; 03200: v_sub_nc_u32_e32 v53, s37, v19
    dd 0xbf870091    ; 03204: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03208: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0320c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03214: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03218: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03220: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962826    ; 03224: v_cmp_le_u32_e32 vcc_lo, s38, v20
    dd 0xd44e0008, 0x02022825    ; 03228: v_cmp_ge_u32_e64 s8, s37, v20
    dd 0x8b0b086a    ; 03230: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03234: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03238: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0323c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03240: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2825    ; 03244: v_sub_nc_u32_e32 v53, s37, v20
    dd 0xbf870091    ; 03248: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0324c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03250: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03258: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0325c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03264: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962a26    ; 03268: v_cmp_le_u32_e32 vcc_lo, s38, v21
    dd 0xd44e0008, 0x02022a25    ; 0326c: v_cmp_ge_u32_e64 s8, s37, v21
    dd 0x8b0b086a    ; 03274: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03278: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0327c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03280: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03284: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2a25    ; 03288: v_sub_nc_u32_e32 v53, s37, v21
    dd 0xbf870091    ; 0328c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03290: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03294: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0329c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 032a0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 032a8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 032ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1a    ; 032b0: s_and_b32 s8, s26, exec_lo
    dd 0xbfa2012d    ; 032b4: s_cbranch_scc1 301
    dd 0x8b087e19    ; 032b8: s_and_b32 s8, s25, exec_lo
    dd 0xbfa10173    ; 032bc: s_cbranch_scc0 371
    dd 0xbfc00000    ; 032c0: s_wait_loadcnt 0x0
    dd 0x7c961426    ; 032c4: v_cmp_le_u32_e32 vcc_lo, s38, v10
    dd 0xd44e0008, 0x02021425    ; 032c8: v_cmp_ge_u32_e64 s8, s37, v10
    dd 0x8b0b086a    ; 032d0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 032d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 032d8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 032dc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 032e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1425    ; 032e4: v_sub_nc_u32_e32 v53, s37, v10
    dd 0xbf870091    ; 032e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 032ec: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 032f0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 032f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 032fc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03304: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961626    ; 03308: v_cmp_le_u32_e32 vcc_lo, s38, v11
    dd 0xd44e0008, 0x02021625    ; 0330c: v_cmp_ge_u32_e64 s8, s37, v11
    dd 0x8b0b086a    ; 03314: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03318: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0331c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03320: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03324: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1625    ; 03328: v_sub_nc_u32_e32 v53, s37, v11
    dd 0xbf870091    ; 0332c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03330: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03334: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0333c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03340: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03348: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961826    ; 0334c: v_cmp_le_u32_e32 vcc_lo, s38, v12
    dd 0xd44e0008, 0x02021825    ; 03350: v_cmp_ge_u32_e64 s8, s37, v12
    dd 0x8b0b086a    ; 03358: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0335c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03360: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03364: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03368: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1825    ; 0336c: v_sub_nc_u32_e32 v53, s37, v12
    dd 0xbf870091    ; 03370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03374: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03378: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03380: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03384: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0338c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961a26    ; 03390: v_cmp_le_u32_e32 vcc_lo, s38, v13
    dd 0xd44e0008, 0x02021a25    ; 03394: v_cmp_ge_u32_e64 s8, s37, v13
    dd 0x8b0b086a    ; 0339c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 033a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 033a4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 033a8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 033ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1a25    ; 033b0: v_sub_nc_u32_e32 v53, s37, v13
    dd 0xbf870091    ; 033b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 033b8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 033bc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 033c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 033c8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 033d0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 033d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e17    ; 033d8: s_and_b32 s8, s23, exec_lo
    dd 0xbfa2012d    ; 033dc: s_cbranch_scc1 301
    dd 0x8b087e16    ; 033e0: s_and_b32 s8, s22, exec_lo
    dd 0xbfa20173    ; 033e4: s_cbranch_scc1 371
    dd 0xbfa001b7    ; 033e8: s_branch 439
    dd 0x8b087e22    ; 033ec: s_and_b32 s8, s34, exec_lo
    dd 0xbfa1fed3    ; 033f0: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 033f4: s_wait_loadcnt 0x1
    dd 0x7c964c26    ; 033f8: v_cmp_le_u32_e32 vcc_lo, s38, v38
    dd 0xd44e0008, 0x02024c25    ; 033fc: v_cmp_ge_u32_e64 s8, s37, v38
    dd 0x8b0b086a    ; 03404: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03408: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0340c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03410: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03414: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4c25    ; 03418: v_sub_nc_u32_e32 v53, s37, v38
    dd 0xbf870091    ; 0341c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03420: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03424: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0342c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03430: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03438: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964e26    ; 0343c: v_cmp_le_u32_e32 vcc_lo, s38, v39
    dd 0xd44e0008, 0x02024e25    ; 03440: v_cmp_ge_u32_e64 s8, s37, v39
    dd 0x8b0b086a    ; 03448: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0344c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03450: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03454: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03458: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4e25    ; 0345c: v_sub_nc_u32_e32 v53, s37, v39
    dd 0xbf870091    ; 03460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03464: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03468: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03470: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03474: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0347c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965026    ; 03480: v_cmp_le_u32_e32 vcc_lo, s38, v40
    dd 0xd44e0008, 0x02025025    ; 03484: v_cmp_ge_u32_e64 s8, s37, v40
    dd 0x8b0b086a    ; 0348c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03490: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03494: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03498: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0349c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5025    ; 034a0: v_sub_nc_u32_e32 v53, s37, v40
    dd 0xbf870091    ; 034a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 034a8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 034ac: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 034b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 034b8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 034c0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965226    ; 034c4: v_cmp_le_u32_e32 vcc_lo, s38, v41
    dd 0xd44e0008, 0x02025225    ; 034c8: v_cmp_ge_u32_e64 s8, s37, v41
    dd 0x8b0b086a    ; 034d0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 034d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 034d8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 034dc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 034e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5225    ; 034e4: v_sub_nc_u32_e32 v53, s37, v41
    dd 0xbf870091    ; 034e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 034ec: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 034f0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 034f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 034fc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03504: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03508: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e21    ; 0350c: s_and_b32 s8, s33, exec_lo
    dd 0xbfa2fe8d    ; 03510: s_cbranch_scc1 65165
    dd 0x8b087e1f    ; 03514: s_and_b32 s8, s31, exec_lo
    dd 0xbfa1fed3    ; 03518: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 0351c: s_wait_loadcnt 0x1
    dd 0x7c963c26    ; 03520: v_cmp_le_u32_e32 vcc_lo, s38, v30
    dd 0xd44e0008, 0x02023c25    ; 03524: v_cmp_ge_u32_e64 s8, s37, v30
    dd 0x8b0b086a    ; 0352c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03530: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03534: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03538: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0353c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3c25    ; 03540: v_sub_nc_u32_e32 v53, s37, v30
    dd 0xbf870091    ; 03544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03548: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0354c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03554: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03558: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03560: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963e26    ; 03564: v_cmp_le_u32_e32 vcc_lo, s38, v31
    dd 0xd44e0008, 0x02023e25    ; 03568: v_cmp_ge_u32_e64 s8, s37, v31
    dd 0x8b0b086a    ; 03570: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03574: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03578: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0357c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03580: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3e25    ; 03584: v_sub_nc_u32_e32 v53, s37, v31
    dd 0xbf870091    ; 03588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0358c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03590: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03598: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0359c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 035a4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964026    ; 035a8: v_cmp_le_u32_e32 vcc_lo, s38, v32
    dd 0xd44e0008, 0x02024025    ; 035ac: v_cmp_ge_u32_e64 s8, s37, v32
    dd 0x8b0b086a    ; 035b4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 035b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 035bc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 035c0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 035c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4025    ; 035c8: v_sub_nc_u32_e32 v53, s37, v32
    dd 0xbf870091    ; 035cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 035d0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 035d4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 035dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 035e0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 035e8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964226    ; 035ec: v_cmp_le_u32_e32 vcc_lo, s38, v33
    dd 0xd44e0008, 0x02024225    ; 035f0: v_cmp_ge_u32_e64 s8, s37, v33
    dd 0x8b0b086a    ; 035f8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 035fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03600: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03604: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03608: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4225    ; 0360c: v_sub_nc_u32_e32 v53, s37, v33
    dd 0xbf870091    ; 03610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03614: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03618: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03620: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03624: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0362c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03630: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1d    ; 03634: s_and_b32 s8, s29, exec_lo
    dd 0xbfa2fe8d    ; 03638: s_cbranch_scc1 65165
    dd 0x8b087e1c    ; 0363c: s_and_b32 s8, s28, exec_lo
    dd 0xbfa1fed3    ; 03640: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 03644: s_wait_loadcnt 0x1
    dd 0x7c962c26    ; 03648: v_cmp_le_u32_e32 vcc_lo, s38, v22
    dd 0xd44e0008, 0x02022c25    ; 0364c: v_cmp_ge_u32_e64 s8, s37, v22
    dd 0x8b0b086a    ; 03654: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03658: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0365c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03660: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03664: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2c25    ; 03668: v_sub_nc_u32_e32 v53, s37, v22
    dd 0xbf870091    ; 0366c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03670: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03674: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0367c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03680: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03688: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962e26    ; 0368c: v_cmp_le_u32_e32 vcc_lo, s38, v23
    dd 0xd44e0008, 0x02022e25    ; 03690: v_cmp_ge_u32_e64 s8, s37, v23
    dd 0x8b0b086a    ; 03698: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0369c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 036a0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 036a4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 036a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2e25    ; 036ac: v_sub_nc_u32_e32 v53, s37, v23
    dd 0xbf870091    ; 036b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 036b4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 036b8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 036c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 036c4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 036cc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963026    ; 036d0: v_cmp_le_u32_e32 vcc_lo, s38, v24
    dd 0xd44e0008, 0x02023025    ; 036d4: v_cmp_ge_u32_e64 s8, s37, v24
    dd 0x8b0b086a    ; 036dc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 036e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 036e4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 036e8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 036ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3025    ; 036f0: v_sub_nc_u32_e32 v53, s37, v24
    dd 0xbf870091    ; 036f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 036f8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 036fc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03704: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03708: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03710: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963226    ; 03714: v_cmp_le_u32_e32 vcc_lo, s38, v25
    dd 0xd44e0008, 0x02023225    ; 03718: v_cmp_ge_u32_e64 s8, s37, v25
    dd 0x8b0b086a    ; 03720: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03724: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03728: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0372c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03730: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3225    ; 03734: v_sub_nc_u32_e32 v53, s37, v25
    dd 0xbf870091    ; 03738: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0373c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03740: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03748: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0374c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03754: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03758: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1b    ; 0375c: s_and_b32 s8, s27, exec_lo
    dd 0xbfa2fe8d    ; 03760: s_cbranch_scc1 65165
    dd 0x8b087e1a    ; 03764: s_and_b32 s8, s26, exec_lo
    dd 0xbfa1fed3    ; 03768: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 0376c: s_wait_loadcnt 0x1
    dd 0x7c961c26    ; 03770: v_cmp_le_u32_e32 vcc_lo, s38, v14
    dd 0xd44e0008, 0x02021c25    ; 03774: v_cmp_ge_u32_e64 s8, s37, v14
    dd 0x8b0b086a    ; 0377c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03780: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03784: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03788: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0378c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1c25    ; 03790: v_sub_nc_u32_e32 v53, s37, v14
    dd 0xbf870091    ; 03794: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03798: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0379c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 037a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 037a8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 037b0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961e26    ; 037b4: v_cmp_le_u32_e32 vcc_lo, s38, v15
    dd 0xd44e0008, 0x02021e25    ; 037b8: v_cmp_ge_u32_e64 s8, s37, v15
    dd 0x8b0b086a    ; 037c0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 037c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 037c8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 037cc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 037d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1e25    ; 037d4: v_sub_nc_u32_e32 v53, s37, v15
    dd 0xbf870091    ; 037d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 037dc: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 037e0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 037e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 037ec: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 037f4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962026    ; 037f8: v_cmp_le_u32_e32 vcc_lo, s38, v16
    dd 0xd44e0008, 0x02022025    ; 037fc: v_cmp_ge_u32_e64 s8, s37, v16
    dd 0x8b0b086a    ; 03804: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03808: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0380c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03810: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03814: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2025    ; 03818: v_sub_nc_u32_e32 v53, s37, v16
    dd 0xbf870091    ; 0381c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03820: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03824: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0382c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03830: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03838: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962226    ; 0383c: v_cmp_le_u32_e32 vcc_lo, s38, v17
    dd 0xd44e0008, 0x02022225    ; 03840: v_cmp_ge_u32_e64 s8, s37, v17
    dd 0x8b0b086a    ; 03848: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0384c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03850: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03854: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03858: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2225    ; 0385c: v_sub_nc_u32_e32 v53, s37, v17
    dd 0xbf870091    ; 03860: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03864: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03868: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03870: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03874: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0387c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03880: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e19    ; 03884: s_and_b32 s8, s25, exec_lo
    dd 0xbfa2fe8d    ; 03888: s_cbranch_scc1 65165
    dd 0x8b087e17    ; 0388c: s_and_b32 s8, s23, exec_lo
    dd 0xbfa1fed3    ; 03890: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 03894: s_wait_loadcnt 0x1
    dd 0x7c960c26    ; 03898: v_cmp_le_u32_e32 vcc_lo, s38, v6
    dd 0xd44e0008, 0x02020c25    ; 0389c: v_cmp_ge_u32_e64 s8, s37, v6
    dd 0x8b0b086a    ; 038a4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 038a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 038ac: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 038b0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 038b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0c25    ; 038b8: v_sub_nc_u32_e32 v53, s37, v6
    dd 0xbf870091    ; 038bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 038c0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 038c4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 038cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 038d0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 038d8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960e26    ; 038dc: v_cmp_le_u32_e32 vcc_lo, s38, v7
    dd 0xd44e0008, 0x02020e25    ; 038e0: v_cmp_ge_u32_e64 s8, s37, v7
    dd 0x8b0b086a    ; 038e8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 038ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 038f0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 038f4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 038f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0e25    ; 038fc: v_sub_nc_u32_e32 v53, s37, v7
    dd 0xbf870091    ; 03900: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03904: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03908: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03910: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03914: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0391c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961026    ; 03920: v_cmp_le_u32_e32 vcc_lo, s38, v8
    dd 0xd44e0008, 0x02021025    ; 03924: v_cmp_ge_u32_e64 s8, s37, v8
    dd 0x8b0b086a    ; 0392c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03930: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03934: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03938: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0393c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1025    ; 03940: v_sub_nc_u32_e32 v53, s37, v8
    dd 0xbf870091    ; 03944: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03948: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0394c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03954: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03958: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03960: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961226    ; 03964: v_cmp_le_u32_e32 vcc_lo, s38, v9
    dd 0xd44e0008, 0x02021225    ; 03968: v_cmp_ge_u32_e64 s8, s37, v9
    dd 0x8b0b086a    ; 03970: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03978: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0397c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03980: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1225    ; 03984: v_sub_nc_u32_e32 v53, s37, v9
    dd 0xbf870091    ; 03988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0398c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03990: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03998: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0399c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 039a4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 039a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e16    ; 039ac: s_and_b32 s8, s22, exec_lo
    dd 0xbfa10045    ; 039b0: s_cbranch_scc0 69
    dd 0xbfc00000    ; 039b4: s_wait_loadcnt 0x0
    dd 0x7c960426    ; 039b8: v_cmp_le_u32_e32 vcc_lo, s38, v2
    dd 0xd44e0008, 0x02020425    ; 039bc: v_cmp_ge_u32_e64 s8, s37, v2
    dd 0x8b0b086a    ; 039c4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 039c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 039cc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 039d0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 039d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0425    ; 039d8: v_sub_nc_u32_e32 v53, s37, v2
    dd 0xbf870091    ; 039dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 039e0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 039e4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 039ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 039f0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 039f8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960626    ; 039fc: v_cmp_le_u32_e32 vcc_lo, s38, v3
    dd 0xd44e0008, 0x02020625    ; 03a00: v_cmp_ge_u32_e64 s8, s37, v3
    dd 0x8b0b086a    ; 03a08: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03a0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03a10: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03a14: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03a18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0625    ; 03a1c: v_sub_nc_u32_e32 v53, s37, v3
    dd 0xbf870091    ; 03a20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03a24: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03a28: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03a30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03a34: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03a3c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960826    ; 03a40: v_cmp_le_u32_e32 vcc_lo, s38, v4
    dd 0xd44e0008, 0x02020825    ; 03a44: v_cmp_ge_u32_e64 s8, s37, v4
    dd 0x8b0b086a    ; 03a4c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03a50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03a54: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03a58: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03a5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0825    ; 03a60: v_sub_nc_u32_e32 v53, s37, v4
    dd 0xbf870091    ; 03a64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03a68: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03a6c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03a74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03a78: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03a80: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960a26    ; 03a84: v_cmp_le_u32_e32 vcc_lo, s38, v5
    dd 0xd44e0008, 0x02020a25    ; 03a88: v_cmp_ge_u32_e64 s8, s37, v5
    dd 0x8b0b086a    ; 03a90: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03a94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03a98: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03a9c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03aa0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0a25    ; 03aa4: v_sub_nc_u32_e32 v53, s37, v5
    dd 0xbf870091    ; 03aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03aac: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03ab0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03ab8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03abc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03ac4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 03ac8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03acc: s_barrier_signal -1
    dd 0x7e100500    ; 03ad0: v_readfirstlane_b32 s8, v0
    dd 0x850b8508    ; 03ad4: s_lshr_b32 s11, s8, 5
    dd 0xbf94ffff    ; 03ad8: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 03adc: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81030, 0x35000044    ; 03ae0: ds_load_b32 v53, v68 offset:4144
    dd 0xd8d81434, 0x36000044    ; 03ae8: ds_load_b32 v54, v68 offset:5172
    dd 0xd8d81838, 0x37000044    ; 03af0: ds_load_b32 v55, v68 offset:6200
    dd 0xd8d81c3c, 0x38000044    ; 03af8: ds_load_b32 v56, v68 offset:7228
    dd 0xd8d82040, 0x39000044    ; 03b00: ds_load_b32 v57, v68 offset:8256
    dd 0xd8d82444, 0x3a000044    ; 03b08: ds_load_b32 v58, v68 offset:9284
    dd 0xd8d82848, 0x3b000044    ; 03b10: ds_load_b32 v59, v68 offset:10312
    dd 0xd8d82c4c, 0x4b000044    ; 03b18: ds_load_b32 v75, v68 offset:11340
    dd 0xbfc60006    ; 03b20: s_wait_dscnt 0x6
    dd 0x4a6a6b36    ; 03b24: v_add_nc_u32_e32 v53, v54, v53
    dd 0xbf880f9f    ; 03b28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83050, 0x36000044    ; 03b2c: ds_load_b32 v54, v68 offset:12368
    dd 0xd8d83454, 0x4c000044    ; 03b34: ds_load_b32 v76, v68 offset:13396
    dd 0xbfc60006    ; 03b3c: s_wait_dscnt 0x6
    dd 0xd6550035, 0x04e26b37    ; 03b40: v_add3_u32 v53, v55, v53, v56
    dd 0xbf880f9f    ; 03b48: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83858, 0x37000044    ; 03b4c: ds_load_b32 v55, v68 offset:14424
    dd 0xd8d83c5c, 0x38000044    ; 03b54: ds_load_b32 v56, v68 offset:15452
    dd 0xbfc60006    ; 03b5c: s_wait_dscnt 0x6
    dd 0xd6550035, 0x04ea6b39    ; 03b60: v_add3_u32 v53, v57, v53, v58
    dd 0xbf880f9f    ; 03b68: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84060, 0x39000044    ; 03b6c: ds_load_b32 v57, v68 offset:16480
    dd 0xd8d84464, 0x3a000044    ; 03b74: ds_load_b32 v58, v68 offset:17508
    dd 0xd8d84868, 0x4d000044    ; 03b7c: ds_load_b32 v77, v68 offset:18536
    dd 0xd8d84c6c, 0x4e000044    ; 03b84: ds_load_b32 v78, v68 offset:19564
    dd 0xd8341030, 0x00003344    ; 03b8c: ds_store_b32 v68, v51 offset:4144
    dd 0xd8341434, 0x00003344    ; 03b94: ds_store_b32 v68, v51 offset:5172
    dd 0xd8341838, 0x00003344    ; 03b9c: ds_store_b32 v68, v51 offset:6200
    dd 0xd8341c3c, 0x00003344    ; 03ba4: ds_store_b32 v68, v51 offset:7228
    dd 0xd8342040, 0x00003344    ; 03bac: ds_store_b32 v68, v51 offset:8256
    dd 0xd8342444, 0x00003344    ; 03bb4: ds_store_b32 v68, v51 offset:9284
    dd 0xd8342848, 0x00003344    ; 03bbc: ds_store_b32 v68, v51 offset:10312
    dd 0xd8342c4c, 0x00003344    ; 03bc4: ds_store_b32 v68, v51 offset:11340
    dd 0xd8343050, 0x00003344    ; 03bcc: ds_store_b32 v68, v51 offset:12368
    dd 0xd8343454, 0x00003344    ; 03bd4: ds_store_b32 v68, v51 offset:13396
    dd 0xd8343858, 0x00003344    ; 03bdc: ds_store_b32 v68, v51 offset:14424
    dd 0xd8343c5c, 0x00003344    ; 03be4: ds_store_b32 v68, v51 offset:15452
    dd 0xd8344060, 0x00003344    ; 03bec: ds_store_b32 v68, v51 offset:16480
    dd 0xd8344464, 0x00003344    ; 03bf4: ds_store_b32 v68, v51 offset:17508
    dd 0xd8344868, 0x00003344    ; 03bfc: ds_store_b32 v68, v51 offset:18536
    dd 0xd8344c6c, 0x00003344    ; 03c04: ds_store_b32 v68, v51 offset:19564
    dd 0xbfc60018    ; 03c0c: s_wait_dscnt 0x18
    dd 0xd6550035, 0x052e6b3b    ; 03c10: v_add3_u32 v53, v59, v53, v75
    dd 0xbfc60016    ; 03c18: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 03c1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550035, 0x05326b36    ; 03c20: v_add3_u32 v53, v54, v53, v76
    dd 0xbfc60014    ; 03c28: s_wait_dscnt 0x14
    dd 0xd6550035, 0x04e26b37    ; 03c2c: v_add3_u32 v53, v55, v53, v56
    dd 0xbfc60012    ; 03c34: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 03c38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550035, 0x04ea6b39    ; 03c3c: v_add3_u32 v53, v57, v53, v58
    dd 0xbfc60010    ; 03c44: s_wait_dscnt 0x10
    dd 0xd6550035, 0x053a6b4d    ; 03c48: v_add3_u32 v53, v77, v53, v78
    dd 0xbf880f9f    ; 03c50: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x36003549    ; 03c54: ds_bpermute_b32 v54, v73, v53
    dd 0xbfc60000    ; 03c5c: s_wait_dscnt 0x0
    dd 0xd5010036, 0x00050136    ; 03c60: v_cndmask_b32_e64 v54, v54, 0, s1
    dd 0xbf870001    ; 03c68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6b36    ; 03c6c: v_add_nc_u32_e32 v54, v54, v53
    dd 0xbf880f9f    ; 03c70: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003648    ; 03c74: ds_bpermute_b32 v55, v72, v54
    dd 0xbfc60000    ; 03c7c: s_wait_dscnt 0x0
    dd 0xd5010037, 0x00190137    ; 03c80: v_cndmask_b32_e64 v55, v55, 0, s6
    dd 0xbf88ff83    ; 03c88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03c8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03c90: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbf880f9f    ; 03c94: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003647    ; 03c98: ds_bpermute_b32 v55, v71, v54
    dd 0xbfc60000    ; 03ca0: s_wait_dscnt 0x0
    dd 0xd5010037, 0x00150137    ; 03ca4: v_cndmask_b32_e64 v55, v55, 0, s5
    dd 0xbf88ff83    ; 03cac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03cb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03cb4: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbf880f9f    ; 03cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003646    ; 03cbc: ds_bpermute_b32 v55, v70, v54
    dd 0xbfc60000    ; 03cc4: s_wait_dscnt 0x0
    dd 0xd5010037, 0x00110137    ; 03cc8: v_cndmask_b32_e64 v55, v55, 0, s4
    dd 0xbf88ff83    ; 03cd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03cd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03cd8: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbf880f9f    ; 03cdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003645    ; 03ce0: ds_bpermute_b32 v55, v69, v54
    dd 0xbfc60000    ; 03ce8: s_wait_dscnt 0x0
    dd 0xd5010037, 0x000d0137    ; 03cec: v_cndmask_b32_e64 v55, v55, 0, s3
    dd 0xbf88ff83    ; 03cf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03cf8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03cfc: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbe8c2002    ; 03d00: s_and_saveexec_b32 s12, s2
    dd 0x840d820b    ; 03d04: s_lshl_b32 s13, s11, 2
    dd 0xbf870009    ; 03d08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e6e020d    ; 03d0c: v_mov_b32_e32 v55, s13
    dd 0xbf880f9f    ; 03d10: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00003637    ; 03d14: ds_store_b32 v55, v54
    dd 0x8c7e0c7e    ; 03d1c: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 03d20: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03d24: s_barrier_signal -1
    dd 0xbf07800b    ; 03d28: s_cmp_lg_u32 s11, 0
    dd 0x986a80c1    ; 03d2c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 03d30: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 03d34: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x38000033    ; 03d38: ds_load_b128 v[56:59], v51
    dd 0xdbf80010, 0x4c000033    ; 03d40: ds_load_b96 v[76:78], v51 offset:16
    dd 0xbfc60001    ; 03d48: s_wait_dscnt 0x1
    dd 0xbf88ff8b    ; 03d4c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x026e7080    ; 03d50: v_cndmask_b32_e32 v55, 0, v56, vcc_lo
    dd 0x986a80c1    ; 03d54: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 03d58: s_cmp_gt_u32 s8, 0x5f
    dd 0x02707280    ; 03d60: v_cndmask_b32_e32 v56, 0, v57, vcc_lo
    dd 0x986a80c1    ; 03d64: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 03d68: s_cmp_gt_u32 s8, 0x7f
    dd 0x02727480    ; 03d70: v_cndmask_b32_e32 v57, 0, v58, vcc_lo
    dd 0x986a80c1    ; 03d74: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a6e6f38    ; 03d78: v_add_nc_u32_e32 v55, v56, v55
    dd 0x02707680    ; 03d7c: v_cndmask_b32_e32 v56, 0, v59, vcc_lo
    dd 0xbf08ff08, 0x0000009f    ; 03d80: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 03d88: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 03d8c: s_wait_dscnt 0x0
    dd 0xcf409137, 0x00390080, 0x396a4c37    ; 03d90: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_cndmask_b32 v57, 0, v76, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 03d9c: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 03da4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 03da8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca609a80, 0x38367137    ; 03dac: v_dual_cndmask_b32 v56, 0, v77 :: v_dual_add_nc_u32 v55, v55, v56
    dd 0xbf08ff08, 0x000000df    ; 03db4: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 03dbc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 03dc0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409137, 0x00390080, 0x396a4e37    ; 03dc4: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_cndmask_b32 v57, 0, v78, vcc_lo
    dd 0xbf870091    ; 03dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a6e7137    ; 03dd4: v_add_nc_u32_e32 v55, v55, v56
    dd 0xd6550036, 0x04da7337    ; 03dd8: v_add3_u32 v54, v55, v57, v54
    dd 0xbf870091    ; 03de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c6c6b36    ; 03de4: v_sub_nc_u32_e32 v54, v54, v53
    dd 0x4a6c6c09    ; 03de8: v_add_nc_u32_e32 v54, s9, v54
    dd 0xbf870121    ; 03dec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a6a6b36    ; 03df0: v_add_nc_u32_e32 v53, v54, v53
    dd 0x7c986c15    ; 03df4: v_cmp_gt_u32_e32 vcc_lo, s21, v54
    dd 0xd44b0008, 0x02026a15    ; 03df8: v_cmp_le_u32_e64 s8, s21, v53
    dd 0xd44c0009, 0x02026a15    ; 03e00: v_cmp_gt_u32_e64 s9, s21, v53
    dd 0x8b0b086a    ; 03e08: s_and_b32 s11, vcc_lo, s8
    dd 0x8c086a09    ; 03e0c: s_or_b32 s8, s9, vcc_lo
    dd 0xbe89200b    ; 03e10: s_and_saveexec_b32 s9, s11
    dd 0xbfa5000a    ; 03e14: s_cbranch_execz 10
    dd 0x7c986a1e    ; 03e18: v_cmp_gt_u32_e32 vcc_lo, s30, v53
    dd 0x91087e08    ; 03e1c: s_and_not1_b32 s8, s8, exec_lo
    dd 0xd5207c35, 0x01aa0080    ; 03e20: v_add_co_ci_u32_e64 v53, null, 0, v0, vcc_lo
    dd 0xbf886f9f    ; 03e28: s_wait_alu depctr_va_vdst(6)
    dd 0xd834002c, 0x00003633    ; 03e2c: ds_store_b32 v51, v54 offset:44
    dd 0xbf880f9f    ; 03e34: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380a09, 0x00003533    ; 03e38: ds_store_2addr_b32 v51, v53, v0 offset0:9 offset1:10
    dd 0x8c7e097e    ; 03e40: s_or_b32 exec_lo, exec_lo, s9
    dd 0x8b090807    ; 03e44: s_and_b32 s9, s7, s8
    dd 0xbf870009    ; 03e48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 03e4c: s_and_saveexec_b32 s8, s9
    dd 0xd8340024, 0x00003433    ; 03e50: ds_store_b32 v51, v52 offset:36
    dd 0x8c7e087e    ; 03e58: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 03e5c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03e60: s_barrier_signal -1
    dd 0xbe8800c1    ; 03e64: s_mov_b32 s8, -1
    dd 0xbf94ffff    ; 03e68: s_barrier_wait 0xffff
    dd 0xbf882f87    ; 03e6c: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(1)
    dd 0xd8dc0a09, 0x36000033    ; 03e70: ds_load_2addr_b32 v[54:55], v51 offset0:9 offset1:10
    dd 0xbf880f87    ; 03e78: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xd8d8002c, 0x35000033    ; 03e7c: ds_load_b32 v53, v51 offset:44
    dd 0xbfc60001    ; 03e84: s_wait_dscnt 0x1
    dd 0x7e160536    ; 03e88: v_readfirstlane_b32 s11, v54
    dd 0x7e180537    ; 03e8c: v_readfirstlane_b32 s12, v55
    dd 0xbfc60000    ; 03e90: s_wait_dscnt 0x0
    dd 0x7e120535    ; 03e94: v_readfirstlane_b32 s9, v53
    dd 0xbf06c10b    ; 03e98: s_cmp_eq_u32 s11, -1
    dd 0xbfa2fb8d    ; 03e9c: s_cbranch_scc1 64397
    dd 0xbf060c0b    ; 03ea0: s_cmp_eq_u32 s11, s12
    dd 0x980c80c1    ; 03ea4: s_cselect_b32 s12, -1, 0
    dd 0xbf07800a    ; 03ea8: s_cmp_lg_u32 s10, 0
    dd 0x980d80c1    ; 03eac: s_cselect_b32 s13, -1, 0
    dd 0xbf870499    ; 03eb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0c0d0c    ; 03eb4: s_and_b32 s12, s12, s13
    dd 0x8b0c7e0c    ; 03eb8: s_and_b32 s12, s12, exec_lo
    dd 0xbfa1000a    ; 03ebc: s_cbranch_scc0 10
    dd 0x84080a0b    ; 03ec0: s_lshl_b32 s8, s11, s10
    dd 0x840a0ac1    ; 03ec4: s_lshl_b32 s10, -1, s10
    dd 0x81a50825    ; 03ec8: s_sub_co_i32 s37, s37, s8
    dd 0xbe881e0a    ; 03ecc: s_not_b32 s8, s10
    dd 0x818a2625    ; 03ed0: s_sub_co_i32 s10, s37, s38
    dd 0x818b0825    ; 03ed4: s_sub_co_i32 s11, s37, s8
    dd 0xbf08080a    ; 03ed8: s_cmp_gt_u32 s10, s8
    dd 0xbe880080    ; 03edc: s_mov_b32 s8, 0
    dd 0x9826260b    ; 03ee0: s_cselect_b32 s38, s11, s38
    dd 0xbfa0fb7c    ; 03ee4: s_branch 64380
    dd 0x840a0a0b    ; 03ee8: s_lshl_b32 s10, s11, s10
    dd 0x810d8125    ; 03eec: s_add_co_i32 s13, s37, 1
    dd 0x810ac10a    ; 03ef0: s_add_co_i32 s10, s10, -1
    dd 0xbf870499    ; 03ef4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8a8c0a25    ; 03ef8: s_max_u32 s12, s37, s10
    dd 0x818a0a0c    ; 03efc: s_sub_co_i32 s10, s12, s10
    dd 0xbf06800b    ; 03f00: s_cmp_eq_u32 s11, 0
    dd 0x980e0a0d    ; 03f04: s_cselect_b32 s14, s13, s10
    dd 0xbfa0fb73    ; 03f08: s_branch 64371
    dd 0xcf249080, 0x6a360080, 0x36083735    ; 03f0c: v_dual_cndmask_b32 v53, 0, v54, vcc_lo :: v_dual_cndmask_b32 v54, 0, v55, s8
    dd 0xbf88ff83    ; 03f18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x09380080, 0x320b3237    ; 03f1c: v_dual_cndmask_b32 v55, 0, v56, s9 :: v_dual_cndmask_b32 v50, 0, v50, s11
    dd 0xcf249080, 0x0d330080, 0x340c3433    ; 03f28: v_dual_cndmask_b32 v51, 0, v51, s13 :: v_dual_cndmask_b32 v52, 0, v52, s12
    dd 0xbf870093    ; 03f34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a6a6b36    ; 03f38: v_add_nc_u32_e32 v53, v54, v53
    dd 0xcf250080, 0x0a390135, 0x35003736    ; 03f3c: v_dual_cndmask_b32 v54, 0, v57, s10 :: v_dual_add_nc_u32 v53, v53, v55
    dd 0xbf870091    ; 03f48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a6a6d35    ; 03f4c: v_add_nc_u32_e32 v53, v53, v54
    dd 0x4a646535    ; 03f50: v_add_nc_u32_e32 v50, v53, v50
    dd 0xbf870091    ; 03f54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a646732    ; 03f58: v_add_nc_u32_e32 v50, v50, v51
    dd 0x4a646932    ; 03f5c: v_add_nc_u32_e32 v50, v50, v52
    dd 0xbf870091    ; 03f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c649732    ; 03f64: v_sub_nc_u32_e32 v50, v50, v75
    dd 0x4a669932    ; 03f68: v_add_nc_u32_e32 v51, v50, v76
    dd 0xbfa001e4    ; 03f6c: s_branch 484
    dd 0x8b6a247e    ; 03f70: s_and_b32 vcc_lo, exec_lo, s36
    dd 0x8a87810e    ; 03f74: s_max_u32 s7, s14, 1
    dd 0xbfa406aa    ; 03f78: s_cbranch_vccnz 1706
    dd 0xbfc00001    ; 03f7c: s_wait_loadcnt 0x1
    dd 0x7c965c07    ; 03f80: v_cmp_le_u32_e32 vcc_lo, s7, v46
    dd 0xd658003b, 0x02010080    ; 03f84: v_or3_b32 v59, 0, 0, 0
    dd 0xd5010032, 0x01a90280    ; 03f8c: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c985e07    ; 03f94: v_cmp_gt_u32_e32 vcc_lo, s7, v47
    dd 0xbf88ff83    ; 03f98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a90082    ; 03f9c: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c986007    ; 03fa4: v_cmp_gt_u32_e32 vcc_lo, s7, v48
    dd 0xbf8700c2    ; 03fa8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x38646533    ; 03fac: v_or_b32_e32 v50, v51, v50
    dd 0xd5010033, 0x01a90084    ; 03fb0: v_cndmask_b32_e64 v51, 4, 0, vcc_lo
    dd 0x7c986207    ; 03fb8: v_cmp_gt_u32_e32 vcc_lo, s7, v49
    dd 0xd5010034, 0x01a90088    ; 03fbc: v_cndmask_b32_e64 v52, 8, 0, vcc_lo
    dd 0xd658003a, 0x04d26533    ; 03fc4: v_or3_b32 v58, v51, v50, v52
    dd 0x8b087e23    ; 03fcc: s_and_b32 s8, s35, exec_lo
    dd 0xbfa10019    ; 03fd0: s_cbranch_scc0 25
    dd 0xbfc00000    ; 03fd4: s_wait_loadcnt 0x0
    dd 0x7c985407    ; 03fd8: v_cmp_gt_u32_e32 vcc_lo, s7, v42
    dd 0xd6580035, 0x02010080    ; 03fdc: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a90090    ; 03fe4: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c985607    ; 03fec: v_cmp_gt_u32_e32 vcc_lo, s7, v43
    dd 0xbf870003    ; 03ff0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 03ff4: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 03ffc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900a0    ; 04000: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c985807    ; 04008: v_cmp_gt_u32_e32 vcc_lo, s7, v44
    dd 0xd5010034, 0x01a900c0    ; 0400c: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c985a07    ; 04014: v_cmp_gt_u32_e32 vcc_lo, s7, v45
    dd 0xbf8700a2    ; 04018: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 0401c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 04024: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04030: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e22    ; 04038: s_and_b32 s8, s34, exec_lo
    dd 0xbfa1009b    ; 0403c: s_cbranch_scc0 155
    dd 0xbfc00001    ; 04040: s_wait_loadcnt 0x1
    dd 0x7c984c07    ; 04044: v_cmp_gt_u32_e32 vcc_lo, s7, v38
    dd 0xd6580035, 0x02010080    ; 04048: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 04050: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c984e07    ; 0405c: v_cmp_gt_u32_e32 vcc_lo, s7, v39
    dd 0xbf870003    ; 04060: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 04064: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 0406c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 04070: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c985007    ; 0407c: v_cmp_gt_u32_e32 vcc_lo, s7, v40
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 04080: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c985207    ; 0408c: v_cmp_gt_u32_e32 vcc_lo, s7, v41
    dd 0xbf8700a2    ; 04090: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04094: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 0409c: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 040a8: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e21    ; 040b0: s_and_b32 s8, s33, exec_lo
    dd 0xbfa2007f    ; 040b4: s_cbranch_scc1 127
    dd 0x8b087e1f    ; 040b8: s_and_b32 s8, s31, exec_lo
    dd 0xbfa1009b    ; 040bc: s_cbranch_scc0 155
    dd 0xbfc00001    ; 040c0: s_wait_loadcnt 0x1
    dd 0x7c983c07    ; 040c4: v_cmp_gt_u32_e32 vcc_lo, s7, v30
    dd 0xd6580035, 0x02010080    ; 040c8: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00010000    ; 040d0: v_cndmask_b32_e64 v50, 0x10000, 0, vcc_lo
    dd 0x7c983e07    ; 040dc: v_cmp_gt_u32_e32 vcc_lo, s7, v31
    dd 0xbf870003    ; 040e0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 040e4: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 040ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00020000    ; 040f0: v_cndmask_b32_e64 v51, 0x20000, 0, vcc_lo
    dd 0x7c984007    ; 040fc: v_cmp_gt_u32_e32 vcc_lo, s7, v32
    dd 0xd5010034, 0x01a900ff, 0x00040000    ; 04100: v_cndmask_b32_e64 v52, 0x40000, 0, vcc_lo
    dd 0x7c984207    ; 0410c: v_cmp_gt_u32_e32 vcc_lo, s7, v33
    dd 0xbf8700a2    ; 04110: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04114: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00080000    ; 0411c: v_cndmask_b32_e64 v51, 0x80000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04128: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1d    ; 04130: s_and_b32 s8, s29, exec_lo
    dd 0xbfa2007f    ; 04134: s_cbranch_scc1 127
    dd 0x8b087e1c    ; 04138: s_and_b32 s8, s28, exec_lo
    dd 0xbfa1009b    ; 0413c: s_cbranch_scc0 155
    dd 0xbfc00001    ; 04140: s_wait_loadcnt 0x1
    dd 0x7c982c07    ; 04144: v_cmp_gt_u32_e32 vcc_lo, s7, v22
    dd 0xd6580035, 0x02010080    ; 04148: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x01000000    ; 04150: v_cndmask_b32_e64 v50, 0x1000000, 0, vcc_lo
    dd 0x7c982e07    ; 0415c: v_cmp_gt_u32_e32 vcc_lo, s7, v23
    dd 0xbf870003    ; 04160: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 04164: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 0416c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x02000000    ; 04170: v_cndmask_b32_e64 v51, 0x2000000, 0, vcc_lo
    dd 0x7c983007    ; 0417c: v_cmp_gt_u32_e32 vcc_lo, s7, v24
    dd 0xd5010034, 0x01a900ff, 0x04000000    ; 04180: v_cndmask_b32_e64 v52, 0x4000000, 0, vcc_lo
    dd 0x7c983207    ; 0418c: v_cmp_gt_u32_e32 vcc_lo, s7, v25
    dd 0xbf8700a2    ; 04190: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04194: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x08000000    ; 0419c: v_cndmask_b32_e64 v51, 0x8000000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 041a8: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1b    ; 041b0: s_and_b32 s8, s27, exec_lo
    dd 0xbfa2007f    ; 041b4: s_cbranch_scc1 127
    dd 0x8b087e1a    ; 041b8: s_and_b32 s8, s26, exec_lo
    dd 0xbfa1009a    ; 041bc: s_cbranch_scc0 154
    dd 0xbfc00001    ; 041c0: s_wait_loadcnt 0x1
    dd 0x7c961c07    ; 041c4: v_cmp_le_u32_e32 vcc_lo, s7, v14
    dd 0xd5010032, 0x01a90280    ; 041c8: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c981e07    ; 041d0: v_cmp_gt_u32_e32 vcc_lo, s7, v15
    dd 0xbf88ff83    ; 041d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a90082    ; 041d8: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c982007    ; 041e0: v_cmp_gt_u32_e32 vcc_lo, s7, v16
    dd 0xd5010034, 0x01a90084    ; 041e4: v_cndmask_b32_e64 v52, 4, 0, vcc_lo
    dd 0x7c982207    ; 041ec: v_cmp_gt_u32_e32 vcc_lo, s7, v17
    dd 0xbf870132    ; 041f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 041f4: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a90088    ; 041fc: v_cndmask_b32_e64 v51, 8, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 04204: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 0420c: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 04214: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 04218: v_or3_b32 v58, v52, 0, v58
    dd 0x8b087e19    ; 04220: s_and_b32 s8, s25, exec_lo
    dd 0xbfa20082    ; 04224: s_cbranch_scc1 130
    dd 0x8b087e17    ; 04228: s_and_b32 s8, s23, exec_lo
    dd 0xbfa1009b    ; 0422c: s_cbranch_scc0 155
    dd 0xbfc00001    ; 04230: s_wait_loadcnt 0x1
    dd 0x7c980c07    ; 04234: v_cmp_gt_u32_e32 vcc_lo, s7, v6
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 04238: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c980e07    ; 04244: v_cmp_gt_u32_e32 vcc_lo, s7, v7
    dd 0xbf88ff83    ; 04248: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 0424c: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c981007    ; 04258: v_cmp_gt_u32_e32 vcc_lo, s7, v8
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 0425c: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c981207    ; 04268: v_cmp_gt_u32_e32 vcc_lo, s7, v9
    dd 0xbf870132    ; 0426c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 04270: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 04278: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 04284: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 0428c: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 04294: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 04298: v_or3_b32 v58, v52, 0, v58
    dd 0x8b087e16    ; 042a0: s_and_b32 s8, s22, exec_lo
    dd 0xbfa2007f    ; 042a4: s_cbranch_scc1 127
    dd 0xbfa0009a    ; 042a8: s_branch 154
    dd 0x8b087e21    ; 042ac: s_and_b32 s8, s33, exec_lo
    dd 0xbfa1ff81    ; 042b0: s_cbranch_scc0 65409
    dd 0xbfc00000    ; 042b4: s_wait_loadcnt 0x0
    dd 0x7c984407    ; 042b8: v_cmp_gt_u32_e32 vcc_lo, s7, v34
    dd 0xd6580035, 0x02010080    ; 042bc: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 042c4: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c984607    ; 042d0: v_cmp_gt_u32_e32 vcc_lo, s7, v35
    dd 0xbf870003    ; 042d4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 042d8: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 042e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 042e4: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c984807    ; 042f0: v_cmp_gt_u32_e32 vcc_lo, s7, v36
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 042f4: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c984a07    ; 04300: v_cmp_gt_u32_e32 vcc_lo, s7, v37
    dd 0xbf8700a2    ; 04304: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04308: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 04310: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 0431c: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1f    ; 04324: s_and_b32 s8, s31, exec_lo
    dd 0xbfa2ff65    ; 04328: s_cbranch_scc1 65381
    dd 0x8b087e1d    ; 0432c: s_and_b32 s8, s29, exec_lo
    dd 0xbfa1ff81    ; 04330: s_cbranch_scc0 65409
    dd 0xbfc00000    ; 04334: s_wait_loadcnt 0x0
    dd 0x7c983407    ; 04338: v_cmp_gt_u32_e32 vcc_lo, s7, v26
    dd 0xd6580035, 0x02010080    ; 0433c: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00100000    ; 04344: v_cndmask_b32_e64 v50, 0x100000, 0, vcc_lo
    dd 0x7c983607    ; 04350: v_cmp_gt_u32_e32 vcc_lo, s7, v27
    dd 0xbf870003    ; 04354: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 04358: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 04360: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00200000    ; 04364: v_cndmask_b32_e64 v51, 0x200000, 0, vcc_lo
    dd 0x7c983807    ; 04370: v_cmp_gt_u32_e32 vcc_lo, s7, v28
    dd 0xd5010034, 0x01a900ff, 0x00400000    ; 04374: v_cndmask_b32_e64 v52, 0x400000, 0, vcc_lo
    dd 0x7c983a07    ; 04380: v_cmp_gt_u32_e32 vcc_lo, s7, v29
    dd 0xbf8700a2    ; 04384: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04388: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00800000    ; 04390: v_cndmask_b32_e64 v51, 0x800000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 0439c: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1c    ; 043a4: s_and_b32 s8, s28, exec_lo
    dd 0xbfa2ff65    ; 043a8: s_cbranch_scc1 65381
    dd 0x8b087e1b    ; 043ac: s_and_b32 s8, s27, exec_lo
    dd 0xbfa1ff81    ; 043b0: s_cbranch_scc0 65409
    dd 0xbfc00000    ; 043b4: s_wait_loadcnt 0x0
    dd 0x7c982407    ; 043b8: v_cmp_gt_u32_e32 vcc_lo, s7, v18
    dd 0xd6580035, 0x02010080    ; 043bc: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x10000000    ; 043c4: v_cndmask_b32_e64 v50, 0x10000000, 0, vcc_lo
    dd 0x7c982607    ; 043d0: v_cmp_gt_u32_e32 vcc_lo, s7, v19
    dd 0xbf870003    ; 043d4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 043d8: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 043e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x20000000    ; 043e4: v_cndmask_b32_e64 v51, 0x20000000, 0, vcc_lo
    dd 0x7c982807    ; 043f0: v_cmp_gt_u32_e32 vcc_lo, s7, v20
    dd 0xd5010034, 0x01a900f4    ; 043f4: v_cndmask_b32_e64 v52, 2.0, 0, vcc_lo
    dd 0x7c982a07    ; 043fc: v_cmp_gt_u32_e32 vcc_lo, s7, v21
    dd 0xbf8700a2    ; 04400: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04404: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x80000000    ; 0440c: v_cndmask_b32_e64 v51, 0x80000000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04418: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1a    ; 04420: s_and_b32 s8, s26, exec_lo
    dd 0xbfa2ff66    ; 04424: s_cbranch_scc1 65382
    dd 0x8b087e19    ; 04428: s_and_b32 s8, s25, exec_lo
    dd 0xbfa1ff7e    ; 0442c: s_cbranch_scc0 65406
    dd 0xbfc00000    ; 04430: s_wait_loadcnt 0x0
    dd 0x7c981407    ; 04434: v_cmp_gt_u32_e32 vcc_lo, s7, v10
    dd 0xd5010032, 0x01a90090    ; 04438: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c981607    ; 04440: v_cmp_gt_u32_e32 vcc_lo, s7, v11
    dd 0xbf88ff83    ; 04444: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900a0    ; 04448: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c981807    ; 04450: v_cmp_gt_u32_e32 vcc_lo, s7, v12
    dd 0xd5010034, 0x01a900c0    ; 04454: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c981a07    ; 0445c: v_cmp_gt_u32_e32 vcc_lo, s7, v13
    dd 0xbf870132    ; 04460: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 04464: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 0446c: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 04478: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 04480: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 04488: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 0448c: v_or3_b32 v58, v52, 0, v58
    dd 0x8b087e17    ; 04494: s_and_b32 s8, s23, exec_lo
    dd 0xbfa2ff65    ; 04498: s_cbranch_scc1 65381
    dd 0x8b087e16    ; 0449c: s_and_b32 s8, s22, exec_lo
    dd 0xbfa1001c    ; 044a0: s_cbranch_scc0 28
    dd 0xbfc00000    ; 044a4: s_wait_loadcnt 0x0
    dd 0x7c980407    ; 044a8: v_cmp_gt_u32_e32 vcc_lo, s7, v2
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 044ac: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c980607    ; 044b8: v_cmp_gt_u32_e32 vcc_lo, s7, v3
    dd 0xbf88ff83    ; 044bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 044c0: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c980807    ; 044cc: v_cmp_gt_u32_e32 vcc_lo, s7, v4
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 044d0: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c980a07    ; 044dc: v_cmp_gt_u32_e32 vcc_lo, s7, v5
    dd 0xbf870132    ; 044e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 044e4: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 044ec: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 044f8: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 04500: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 04508: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 0450c: v_or3_b32 v58, v52, 0, v58
    dd 0xbf870091    ; 04514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71e0032, 0x0201013a    ; 04518: v_bcnt_u32_b32 v50, v58, 0
    dd 0xd71e0032, 0x0202653b    ; 04520: v_bcnt_u32_b32 v50, v59, v50
    dd 0xbf880f83    ; 04528: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x33003249    ; 0452c: ds_bpermute_b32 v51, v73, v50
    dd 0xbfc60000    ; 04534: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00050133    ; 04538: v_cndmask_b32_e64 v51, v51, 0, s1
    dd 0xbf870001    ; 04540: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666533    ; 04544: v_add_nc_u32_e32 v51, v51, v50
    dd 0xbf880f9f    ; 04548: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003348    ; 0454c: ds_bpermute_b32 v52, v72, v51
    dd 0xbfc60000    ; 04554: s_wait_dscnt 0x0
    dd 0xd5010034, 0x00190134    ; 04558: v_cndmask_b32_e64 v52, v52, 0, s6
    dd 0xbf88ff83    ; 04560: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04564: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666734    ; 04568: v_add_nc_u32_e32 v51, v52, v51
    dd 0xbf880f9f    ; 0456c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003347    ; 04570: ds_bpermute_b32 v52, v71, v51
    dd 0xbfc60000    ; 04578: s_wait_dscnt 0x0
    dd 0xd5010034, 0x00150134    ; 0457c: v_cndmask_b32_e64 v52, v52, 0, s5
    dd 0xbf88ff83    ; 04584: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04588: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666734    ; 0458c: v_add_nc_u32_e32 v51, v52, v51
    dd 0xbf880f9f    ; 04590: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003346    ; 04594: ds_bpermute_b32 v52, v70, v51
    dd 0xbfc60000    ; 0459c: s_wait_dscnt 0x0
    dd 0xd5010034, 0x00110134    ; 045a0: v_cndmask_b32_e64 v52, v52, 0, s4
    dd 0xbf88ff83    ; 045a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 045ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666734    ; 045b0: v_add_nc_u32_e32 v51, v52, v51
    dd 0xbf880f9f    ; 045b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003345    ; 045b8: ds_bpermute_b32 v52, v69, v51
    dd 0xbfc60000    ; 045c0: s_wait_dscnt 0x0
    dd 0xd5010035, 0x000d0134    ; 045c4: v_cndmask_b32_e64 v53, v52, 0, s3
    dd 0x7e060500    ; 045cc: v_readfirstlane_b32 s3, v0
    dd 0xbf88ff83    ; 045d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8704b2    ; 045d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xca200080, 0x34326735    ; 045d8: v_dual_mov_b32 v52, 0 :: v_dual_add_nc_u32 v51, v53, v51
    dd 0x85018503    ; 045e0: s_lshr_b32 s1, s3, 5
    dd 0xbe842002    ; 045e4: s_and_saveexec_b32 s4, s2
    dd 0x8d02047e    ; 045e8: s_xor_b32 s2, exec_lo, s4
    dd 0x84048201    ; 045ec: s_lshl_b32 s4, s1, 2
    dd 0xbf870009    ; 045f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e6a0204    ; 045f4: v_mov_b32_e32 v53, s4
    dd 0xbf880f9f    ; 045f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00003335    ; 045fc: ds_store_b32 v53, v51
    dd 0x8c7e027e    ; 04604: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04608: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0460c: s_barrier_signal -1
    dd 0xbf078001    ; 04610: s_cmp_lg_u32 s1, 0
    dd 0x986a80c1    ; 04614: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf03    ; 04618: s_cmp_gt_u32 s3, 63
    dd 0x980180c1    ; 0461c: s_cselect_b32 s1, -1, 0
    dd 0xbf08ff03, 0x0000005f    ; 04620: s_cmp_gt_u32 s3, 0x5f
    dd 0xbf94ffff    ; 04628: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 0462c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x36000034    ; 04630: ds_load_b128 v[54:57], v52
    dd 0xdbfc0010, 0x44000034    ; 04638: ds_load_b128 v[68:71], v52 offset:16
    dd 0xbfc60001    ; 04640: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 04644: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x6a360080, 0x35013734    ; 04648: v_dual_cndmask_b32 v52, 0, v54, vcc_lo :: v_dual_cndmask_b32 v53, 0, v55, s1
    dd 0x986a80c1    ; 04654: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x0000007f    ; 04658: s_cmp_gt_u32 s3, 0x7f
    dd 0xcf250080, 0x6a380137, 0x36003648    ; 04660: v_dual_cndmask_b32 v72, 0, v56, vcc_lo :: v_dual_add_nc_u32 v54, v55, v54
    dd 0x986a80c1    ; 0466c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca607280, 0x35346935    ; 04670: v_dual_cndmask_b32 v53, 0, v57 :: v_dual_add_nc_u32 v52, v53, v52
    dd 0xbf08ff03, 0x0000009f    ; 04678: s_cmp_gt_u32 s3, 0x9f
    dd 0x986a80c1    ; 04680: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 04684: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a689134    ; 04688: v_add_nc_u32_e32 v52, v52, v72
    dd 0x4a6c7136    ; 0468c: v_add_nc_u32_e32 v54, v54, v56
    dd 0xbfc60000    ; 04690: s_wait_dscnt 0x0
    dd 0x026e8880    ; 04694: v_cndmask_b32_e32 v55, 0, v68, vcc_lo
    dd 0xbf08ff03, 0x000000bf    ; 04698: s_cmp_gt_u32 s3, 0xbf
    dd 0x4a686b34    ; 046a0: v_add_nc_u32_e32 v52, v52, v53
    dd 0x4a6c7336    ; 046a4: v_add_nc_u32_e32 v54, v54, v57
    dd 0x986a80c1    ; 046a8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x000000df    ; 046ac: s_cmp_gt_u32 s3, 0xdf
    dd 0xbf870112    ; 046b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca608a80, 0x35346f34    ; 046b8: v_dual_cndmask_b32 v53, 0, v69 :: v_dual_add_nc_u32 v52, v52, v55
    dd 0x4a6c8936    ; 046c0: v_add_nc_u32_e32 v54, v54, v68
    dd 0x986a80c1    ; 046c4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 046c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca608c80, 0x37346b34    ; 046cc: v_dual_cndmask_b32 v55, 0, v70 :: v_dual_add_nc_u32 v52, v52, v53
    dd 0xcf410136, 0x00450134, 0x34003735    ; 046d4: v_dual_add_nc_u32 v53, v54, v69 :: v_dual_add_nc_u32 v52, v52, v55
    dd 0xbf870091    ; 046e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c646534    ; 046e4: v_sub_nc_u32_e32 v50, v52, v50
    dd 0xcf410135, 0x00460132, 0x33003335    ; 046e8: v_dual_add_nc_u32 v53, v53, v70 :: v_dual_add_nc_u32 v51, v50, v51
    dd 0xbf870091    ; 046f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a688f35    ; 046f8: v_add_nc_u32_e32 v52, v53, v71
    dd 0x7e4e0534    ; 046fc: v_readfirstlane_b32 s39, v52
    dd 0xbf870001    ; 04700: s_delay_alu instid0(VALU_DEP_1)
    dd 0xbf081e27    ; 04704: s_cmp_gt_u32 s39, s30
    dd 0x980180c1    ; 04708: s_cselect_b32 s1, -1, 0
    dd 0x8b6a247e    ; 0470c: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xd5010032, 0x0005013b    ; 04710: v_cndmask_b32_e64 v50, v59, 0, s1
    dd 0xd5010034, 0x0005013a    ; 04718: v_cndmask_b32_e64 v52, v58, 0, s1
    dd 0xbfa4004d    ; 04720: s_cbranch_vccnz 77
    dd 0xbf8700a1    ; 04724: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x366a6881    ; 04728: v_and_b32_e32 v53, 1, v52
    dd 0xbe82007e    ; 0472c: s_mov_b32 s2, exec_lo
    dd 0x7d946a81    ; 04730: v_cmpx_eq_u32_e32 1, v53
    dd 0xbfa5000e    ; 04734: s_cbranch_execz 14
    dd 0xd6350035, 0x00601f01    ; 04738: v_mad_u32 v53, v1, s15, s24
    dd 0xbfc00001    ; 04740: s_wait_loadcnt 0x1
    dd 0xcf408081, 0x0033012e, 0x36000038    ; 04744: v_dual_add_nc_u32 v56, 1, v51 :: v_dual_mov_b32 v54, v46
    dd 0xbf870191    ; 04750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220138, 0x332e6683    ; 04754: v_dual_mov_b32 v51, v56 :: v_dual_lshlrev_b32 v46, 3, v51
    dd 0xd6560037, 0x04f10b35    ; 0475c: v_lshl_or_b32 v55, v53, 5, v60
    dd 0xbf880f9f    ; 04764: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000362e    ; 04768: ds_store_b64 v46, v[54:55] offset:48
    dd 0x8c7e027e    ; 04770: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00001    ; 04774: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04778: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c002e, 0x02001f01    ; 0477c: v_mul_lo_u32 v46, v1, s15
    dd 0x366a6882    ; 04784: v_and_b32_e32 v53, 2, v52
    dd 0xbe82007e    ; 04788: s_mov_b32 s2, exec_lo
    dd 0xbf870112    ; 0478c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd647002e, 0x0214312e    ; 04790: v_add_lshl_u32 v46, v46, s24, 5
    dd 0x7d9a6a80    ; 04798: v_cmpx_ne_u32_e32 0, v53
    dd 0xbfa5000b    ; 0479c: s_cbranch_execz 11
    dd 0xca20012f, 0x36346681    ; 047a0: v_dual_mov_b32 v54, v47 :: v_dual_add_nc_u32 v53, 1, v51
    dd 0xbf870113    ; 047a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580037, 0x0206792e    ; 047ac: v_or3_b32 v55, v46, v60, 1
    dd 0xcf448083, 0x00330135, 0x3300002f    ; 047b4: v_dual_lshlrev_b32 v47, 3, v51 :: v_dual_mov_b32 v51, v53
    dd 0xbf880f9f    ; 047c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000362f    ; 047c4: ds_store_b64 v47, v[54:55] offset:48
    dd 0x8c7e027e    ; 047cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 047d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365e6884    ; 047d4: v_and_b32_e32 v47, 4, v52
    dd 0xbe82007e    ; 047d8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 047dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5e80    ; 047e0: v_cmpx_ne_u32_e32 0, v47
    dd 0xbfa5000a    ; 047e4: s_cbranch_execz 10
    dd 0xca200130, 0x362e6681    ; 047e8: v_dual_mov_b32 v54, v48 :: v_dual_add_nc_u32 v47, 1, v51
    dd 0xd6580037, 0x020a792e    ; 047f0: v_or3_b32 v55, v46, v60, 2
    dd 0xbf870002    ; 047f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca22012f, 0x33306683    ; 047fc: v_dual_mov_b32 v51, v47 :: v_dual_lshlrev_b32 v48, 3, v51
    dd 0xbf880f9f    ; 04804: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003630    ; 04808: ds_store_b64 v48, v[54:55] offset:48
    dd 0x8c7e027e    ; 04810: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365e6888    ; 04814: v_and_b32_e32 v47, 8, v52
    dd 0xbe82007e    ; 04818: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0481c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5e80    ; 04820: v_cmpx_ne_u32_e32 0, v47
    dd 0xbfa5000b    ; 04824: s_cbranch_execz 11
    dd 0xbf88ff83    ; 04828: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a606681    ; 0482c: v_add_nc_u32_e32 v48, 1, v51
    dd 0xd658002f, 0x020e792e    ; 04830: v_or3_b32 v47, v46, v60, 3
    dd 0xca220131, 0x2e306683    ; 04838: v_dual_mov_b32 v46, v49 :: v_dual_lshlrev_b32 v49, 3, v51
    dd 0xbf870003    ; 04840: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e660330    ; 04844: v_mov_b32_e32 v51, v48
    dd 0xbf881f9f    ; 04848: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340030, 0x00002e31    ; 0484c: ds_store_b64 v49, v[46:47] offset:48
    dd 0x8c7e027e    ; 04854: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04858: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e23    ; 0485c: s_and_b32 s2, s35, exec_lo
    dd 0xbfa101f3    ; 04860: s_cbranch_scc0 499
    dd 0xbfc00001    ; 04864: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04868: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365c6890    ; 0486c: v_and_b32_e32 v46, 16, v52
    dd 0xbf870001    ; 04870: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a5c80    ; 04874: v_cmp_ne_u32_e32 vcc_lo, 0, v46
    dd 0x385c02a0    ; 04878: v_or_b32_e32 v46, 32, v1
    dd 0xbe82206a    ; 0487c: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000e    ; 04880: s_cbranch_execz 14
    dd 0xbf8700b1    ; 04884: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd635002f, 0x00601f2e    ; 04888: v_mad_u32 v47, v46, s15, s24
    dd 0xbfc00000    ; 04890: s_wait_loadcnt 0x0
    dd 0xca20012a, 0x30346681    ; 04894: v_dual_mov_b32 v48, v42 :: v_dual_add_nc_u32 v53, 1, v51
    dd 0xca220135, 0x332a6683    ; 0489c: v_dual_mov_b32 v51, v53 :: v_dual_lshlrev_b32 v42, 3, v51
    dd 0xbf870003    ; 048a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560031, 0x04f10b2f    ; 048a8: v_lshl_or_b32 v49, v47, 5, v60
    dd 0xbf880f9f    ; 048b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000302a    ; 048b4: ds_store_b64 v42, v[48:49] offset:48
    dd 0x8c7e027e    ; 048bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 048c0: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 048c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468a0    ; 048c8: v_and_b32_e32 v42, 32, v52
    dd 0xbe82007e    ; 048cc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 048d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 048d4: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa50010    ; 048d8: s_cbranch_execz 16
    dd 0xd72c002a, 0x02001f2e    ; 048dc: v_mul_lo_u32 v42, v46, s15
    dd 0x4a606681    ; 048e4: v_add_nc_u32_e32 v48, 1, v51
    dd 0xbf870122    ; 048e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647002f, 0x0214312a    ; 048ec: v_add_lshl_u32 v47, v42, s24, 5
    dd 0x7e54032b    ; 048f4: v_mov_b32_e32 v42, v43
    dd 0xd658002b, 0x0206792f    ; 048f8: v_or3_b32 v43, v47, v60, 1
    dd 0xbf870004    ; 04900: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x00330130, 0x3300002f    ; 04904: v_dual_lshlrev_b32 v47, 3, v51 :: v_dual_mov_b32 v51, v48
    dd 0xbf880f9f    ; 04910: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2f    ; 04914: ds_store_b64 v47, v[42:43] offset:48
    dd 0x8c7e027e    ; 0491c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04920: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468c0    ; 04924: v_and_b32_e32 v42, 64, v52
    dd 0xbe82007e    ; 04928: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0492c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 04930: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa50010    ; 04934: s_cbranch_execz 16
    dd 0xd72c002a, 0x02001f2e    ; 04938: v_mul_lo_u32 v42, v46, s15
    dd 0x4a5e6681    ; 04940: v_add_nc_u32_e32 v47, 1, v51
    dd 0xbf8701a2    ; 04944: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002b, 0x0214312a    ; 04948: v_add_lshl_u32 v43, v42, s24, 5
    dd 0xcf21112c, 0x00000083, 0x2c00332a    ; 04950: v_dual_mov_b32 v42, v44 :: v_dual_lshlrev_b32 v44, 3, v51
    dd 0x7e66032f    ; 0495c: v_mov_b32_e32 v51, v47
    dd 0xbf870003    ; 04960: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002b, 0x020a792b    ; 04964: v_or3_b32 v43, v43, v60, 2
    dd 0xbf880f9f    ; 0496c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2c    ; 04970: ds_store_b64 v44, v[42:43] offset:48
    dd 0x8c7e027e    ; 04978: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0497c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468ff, 0x00000080    ; 04980: v_and_b32_e32 v42, 0x80, v52
    dd 0xbe82007e    ; 04988: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0498c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 04990: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa5000f    ; 04994: s_cbranch_execz 15
    dd 0xd72c002a, 0x02001f2e    ; 04998: v_mul_lo_u32 v42, v46, s15
    dd 0x4a586681    ; 049a0: v_add_nc_u32_e32 v44, 1, v51
    dd 0xbf8701a2    ; 049a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002b, 0x0214312a    ; 049a8: v_add_lshl_u32 v43, v42, s24, 5
    dd 0xca22012d, 0x2a2c6683    ; 049b0: v_dual_mov_b32 v42, v45 :: v_dual_lshlrev_b32 v45, 3, v51
    dd 0x7e66032c    ; 049b8: v_mov_b32_e32 v51, v44
    dd 0xbf870003    ; 049bc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002b, 0x020e792b    ; 049c0: v_or3_b32 v43, v43, v60, 3
    dd 0xbf880f9f    ; 049c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2d    ; 049cc: ds_store_b64 v45, v[42:43] offset:48
    dd 0x8c7e027e    ; 049d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 049d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e22    ; 049dc: s_and_b32 s2, s34, exec_lo
    dd 0xbfa20195    ; 049e0: s_cbranch_scc1 405
    dd 0x8b027e21    ; 049e4: s_and_b32 s2, s33, exec_lo
    dd 0xbfa101f2    ; 049e8: s_cbranch_scc0 498
    dd 0xbfc00001    ; 049ec: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 049f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00001000    ; 049f4: v_and_b32_e32 v38, 0x1000, v52
    dd 0xbf870001    ; 049fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a4c80    ; 04a00: v_cmp_ne_u32_e32 vcc_lo, 0, v38
    dd 0x384c02ff, 0x00000060    ; 04a04: v_or_b32_e32 v38, 0x60, v1
    dd 0xbe82206a    ; 04a0c: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 04a10: s_cbranch_execz 15
    dd 0xbf8700b1    ; 04a14: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350027, 0x00601f26    ; 04a18: v_mad_u32 v39, v38, s15, s24
    dd 0xbfc00000    ; 04a20: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x00330122, 0x2800002a    ; 04a24: v_dual_add_nc_u32 v42, 1, v51 :: v_dual_mov_b32 v40, v34
    dd 0xca22012a, 0x33226683    ; 04a30: v_dual_mov_b32 v51, v42 :: v_dual_lshlrev_b32 v34, 3, v51
    dd 0xbf870003    ; 04a38: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560029, 0x04f10b27    ; 04a3c: v_lshl_or_b32 v41, v39, 5, v60
    dd 0xbf880f9f    ; 04a44: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002822    ; 04a48: ds_store_b64 v34, v[40:41] offset:48
    dd 0x8c7e027e    ; 04a50: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04a54: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00002000    ; 04a5c: v_and_b32_e32 v34, 0x2000, v52
    dd 0xbe82007e    ; 04a64: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04a68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 04a6c: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa50010    ; 04a70: s_cbranch_execz 16
    dd 0xd72c0022, 0x02001f26    ; 04a74: v_mul_lo_u32 v34, v38, s15
    dd 0x4a506681    ; 04a7c: v_add_nc_u32_e32 v40, 1, v51
    dd 0xbf870122    ; 04a80: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470027, 0x02143122    ; 04a84: v_add_lshl_u32 v39, v34, s24, 5
    dd 0x7e440323    ; 04a8c: v_mov_b32_e32 v34, v35
    dd 0xd6580023, 0x02067927    ; 04a90: v_or3_b32 v35, v39, v60, 1
    dd 0xbf870004    ; 04a98: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x00330128, 0x33000027    ; 04a9c: v_dual_lshlrev_b32 v39, 3, v51 :: v_dual_mov_b32 v51, v40
    dd 0xbf880f9f    ; 04aa8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002227    ; 04aac: ds_store_b64 v39, v[34:35] offset:48
    dd 0x8c7e027e    ; 04ab4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04ab8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00004000    ; 04abc: v_and_b32_e32 v34, 0x4000, v52
    dd 0xbe82007e    ; 04ac4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04ac8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 04acc: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa50010    ; 04ad0: s_cbranch_execz 16
    dd 0xd72c0022, 0x02001f26    ; 04ad4: v_mul_lo_u32 v34, v38, s15
    dd 0x4a4e6681    ; 04adc: v_add_nc_u32_e32 v39, 1, v51
    dd 0xbf8701a2    ; 04ae0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470023, 0x02143122    ; 04ae4: v_add_lshl_u32 v35, v34, s24, 5
    dd 0xcf211124, 0x00000083, 0x24003322    ; 04aec: v_dual_mov_b32 v34, v36 :: v_dual_lshlrev_b32 v36, 3, v51
    dd 0x7e660327    ; 04af8: v_mov_b32_e32 v51, v39
    dd 0xbf870003    ; 04afc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580023, 0x020a7923    ; 04b00: v_or3_b32 v35, v35, v60, 2
    dd 0xbf880f9f    ; 04b08: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002224    ; 04b0c: ds_store_b64 v36, v[34:35] offset:48
    dd 0x8c7e027e    ; 04b14: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04b18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00008000    ; 04b1c: v_and_b32_e32 v34, 0x8000, v52
    dd 0xbe82007e    ; 04b24: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04b28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 04b2c: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5000f    ; 04b30: s_cbranch_execz 15
    dd 0xd72c0022, 0x02001f26    ; 04b34: v_mul_lo_u32 v34, v38, s15
    dd 0x4a486681    ; 04b3c: v_add_nc_u32_e32 v36, 1, v51
    dd 0xbf8701a2    ; 04b40: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470023, 0x02143122    ; 04b44: v_add_lshl_u32 v35, v34, s24, 5
    dd 0xca220125, 0x22246683    ; 04b4c: v_dual_mov_b32 v34, v37 :: v_dual_lshlrev_b32 v37, 3, v51
    dd 0x7e660324    ; 04b54: v_mov_b32_e32 v51, v36
    dd 0xbf870003    ; 04b58: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580023, 0x020e7923    ; 04b5c: v_or3_b32 v35, v35, v60, 3
    dd 0xbf880f9f    ; 04b64: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002225    ; 04b68: ds_store_b64 v37, v[34:35] offset:48
    dd 0x8c7e027e    ; 04b70: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04b74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1f    ; 04b78: s_and_b32 s2, s31, exec_lo
    dd 0xbfa2018f    ; 04b7c: s_cbranch_scc1 399
    dd 0x8b027e1d    ; 04b80: s_and_b32 s2, s29, exec_lo
    dd 0xbfa101ec    ; 04b84: s_cbranch_scc0 492
    dd 0xbfc00001    ; 04b88: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04b8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00100000    ; 04b90: v_and_b32_e32 v30, 0x100000, v52
    dd 0xbe82007e    ; 04b98: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04b9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 04ba0: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000e    ; 04ba4: s_cbranch_execz 14
    dd 0xd635001f, 0x00601f43    ; 04ba8: v_mad_u32 v31, v67, s15, s24
    dd 0xbfc00000    ; 04bb0: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x0033011a, 0x1e000020    ; 04bb4: v_dual_add_nc_u32 v32, 1, v51 :: v_dual_mov_b32 v30, v26
    dd 0xbf870191    ; 04bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220120, 0x331a6683    ; 04bc4: v_dual_mov_b32 v51, v32 :: v_dual_lshlrev_b32 v26, 3, v51
    dd 0xd656001f, 0x04f10b1f    ; 04bcc: v_lshl_or_b32 v31, v31, 5, v60
    dd 0xbf880f9f    ; 04bd4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e1a    ; 04bd8: ds_store_b64 v26, v[30:31] offset:48
    dd 0x8c7e027e    ; 04be0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04be4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04be8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x00200000    ; 04bec: v_and_b32_e32 v26, 0x200000, v52
    dd 0xbe82007e    ; 04bf4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04bf8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 04bfc: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa5000f    ; 04c00: s_cbranch_execz 15
    dd 0xd72c001a, 0x02001f43    ; 04c04: v_mul_lo_u32 v26, v67, s15
    dd 0x4a3e6681    ; 04c0c: v_add_nc_u32_e32 v31, 1, v51
    dd 0xbf870122    ; 04c10: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647001e, 0x0214311a    ; 04c14: v_add_lshl_u32 v30, v26, s24, 5
    dd 0x7e34031b    ; 04c1c: v_mov_b32_e32 v26, v27
    dd 0xd658001b, 0x0206791e    ; 04c20: v_or3_b32 v27, v30, v60, 1
    dd 0xbf870004    ; 04c28: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22011f, 0x331e6683    ; 04c2c: v_dual_mov_b32 v51, v31 :: v_dual_lshlrev_b32 v30, 3, v51
    dd 0xbf880f9f    ; 04c34: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1e    ; 04c38: ds_store_b64 v30, v[26:27] offset:48
    dd 0x8c7e027e    ; 04c40: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04c44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x00400000    ; 04c48: v_and_b32_e32 v26, 0x400000, v52
    dd 0xbe82007e    ; 04c50: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04c54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 04c58: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa50010    ; 04c5c: s_cbranch_execz 16
    dd 0xd72c001a, 0x02001f43    ; 04c60: v_mul_lo_u32 v26, v67, s15
    dd 0x4a3c6681    ; 04c68: v_add_nc_u32_e32 v30, 1, v51
    dd 0xbf8701a2    ; 04c6c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001b, 0x0214311a    ; 04c70: v_add_lshl_u32 v27, v26, s24, 5
    dd 0xcf21111c, 0x00000083, 0x1c00331a    ; 04c78: v_dual_mov_b32 v26, v28 :: v_dual_lshlrev_b32 v28, 3, v51
    dd 0x7e66031e    ; 04c84: v_mov_b32_e32 v51, v30
    dd 0xbf870003    ; 04c88: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001b, 0x020a791b    ; 04c8c: v_or3_b32 v27, v27, v60, 2
    dd 0xbf880f9f    ; 04c94: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1c    ; 04c98: ds_store_b64 v28, v[26:27] offset:48
    dd 0x8c7e027e    ; 04ca0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x00800000    ; 04ca8: v_and_b32_e32 v26, 0x800000, v52
    dd 0xbe82007e    ; 04cb0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04cb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 04cb8: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa5000f    ; 04cbc: s_cbranch_execz 15
    dd 0xd72c001a, 0x02001f43    ; 04cc0: v_mul_lo_u32 v26, v67, s15
    dd 0x4a386681    ; 04cc8: v_add_nc_u32_e32 v28, 1, v51
    dd 0xbf8701a2    ; 04ccc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001b, 0x0214311a    ; 04cd0: v_add_lshl_u32 v27, v26, s24, 5
    dd 0xca22011d, 0x1a1c6683    ; 04cd8: v_dual_mov_b32 v26, v29 :: v_dual_lshlrev_b32 v29, 3, v51
    dd 0x7e66031c    ; 04ce0: v_mov_b32_e32 v51, v28
    dd 0xbf870003    ; 04ce4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001b, 0x020e791b    ; 04ce8: v_or3_b32 v27, v27, v60, 3
    dd 0xbf880f9f    ; 04cf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1d    ; 04cf4: ds_store_b64 v29, v[26:27] offset:48
    dd 0x8c7e027e    ; 04cfc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04d00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1c    ; 04d04: s_and_b32 s2, s28, exec_lo
    dd 0xbfa2018d    ; 04d08: s_cbranch_scc1 397
    dd 0x8b027e1b    ; 04d0c: s_and_b32 s2, s27, exec_lo
    dd 0xbfa101ea    ; 04d10: s_cbranch_scc0 490
    dd 0xbfc00001    ; 04d14: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04d18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x10000000    ; 04d1c: v_and_b32_e32 v22, 0x10000000, v52
    dd 0xbf870001    ; 04d24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a2c80    ; 04d28: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x382c02ff, 0x000000e0    ; 04d2c: v_or_b32_e32 v22, 0xe0, v1
    dd 0xbe82206a    ; 04d34: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 04d38: s_cbranch_execz 15
    dd 0xbf8700b1    ; 04d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350017, 0x00601f16    ; 04d40: v_mad_u32 v23, v22, s15, s24
    dd 0xbfc00000    ; 04d48: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x00330112, 0x1800001a    ; 04d4c: v_dual_add_nc_u32 v26, 1, v51 :: v_dual_mov_b32 v24, v18
    dd 0xca22011a, 0x33126683    ; 04d58: v_dual_mov_b32 v51, v26 :: v_dual_lshlrev_b32 v18, 3, v51
    dd 0xbf870003    ; 04d60: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560019, 0x04f10b17    ; 04d64: v_lshl_or_b32 v25, v23, 5, v60
    dd 0xbf880f9f    ; 04d6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001812    ; 04d70: ds_store_b64 v18, v[24:25] offset:48
    dd 0x8c7e027e    ; 04d78: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04d7c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04d80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362468ff, 0x20000000    ; 04d84: v_and_b32_e32 v18, 0x20000000, v52
    dd 0xbe82007e    ; 04d8c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04d90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 04d94: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa50010    ; 04d98: s_cbranch_execz 16
    dd 0xd72c0012, 0x02001f16    ; 04d9c: v_mul_lo_u32 v18, v22, s15
    dd 0x4a306681    ; 04da4: v_add_nc_u32_e32 v24, 1, v51
    dd 0xbf870122    ; 04da8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470017, 0x02143112    ; 04dac: v_add_lshl_u32 v23, v18, s24, 5
    dd 0x7e240313    ; 04db4: v_mov_b32_e32 v18, v19
    dd 0xd6580013, 0x02067917    ; 04db8: v_or3_b32 v19, v23, v60, 1
    dd 0xbf870004    ; 04dc0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x00330118, 0x33000017    ; 04dc4: v_dual_lshlrev_b32 v23, 3, v51 :: v_dual_mov_b32 v51, v24
    dd 0xbf880f9f    ; 04dd0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001217    ; 04dd4: ds_store_b64 v23, v[18:19] offset:48
    dd 0x8c7e027e    ; 04ddc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04de0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362468f4    ; 04de4: v_and_b32_e32 v18, 2.0, v52
    dd 0xbe82007e    ; 04de8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 04df0: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa50010    ; 04df4: s_cbranch_execz 16
    dd 0xd72c0012, 0x02001f16    ; 04df8: v_mul_lo_u32 v18, v22, s15
    dd 0x4a2e6681    ; 04e00: v_add_nc_u32_e32 v23, 1, v51
    dd 0xbf8701a2    ; 04e04: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470013, 0x02143112    ; 04e08: v_add_lshl_u32 v19, v18, s24, 5
    dd 0xcf211114, 0x00000083, 0x14003312    ; 04e10: v_dual_mov_b32 v18, v20 :: v_dual_lshlrev_b32 v20, 3, v51
    dd 0x7e660317    ; 04e1c: v_mov_b32_e32 v51, v23
    dd 0xbf870003    ; 04e20: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580013, 0x020a7913    ; 04e24: v_or3_b32 v19, v19, v60, 2
    dd 0xbf880f9f    ; 04e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001214    ; 04e30: ds_store_b64 v20, v[18:19] offset:48
    dd 0x8c7e027e    ; 04e38: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04e3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362468ff, 0x80000000    ; 04e40: v_and_b32_e32 v18, 0x80000000, v52
    dd 0xbe82007e    ; 04e48: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04e4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 04e50: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa5000f    ; 04e54: s_cbranch_execz 15
    dd 0xd72c0012, 0x02001f16    ; 04e58: v_mul_lo_u32 v18, v22, s15
    dd 0x4a286681    ; 04e60: v_add_nc_u32_e32 v20, 1, v51
    dd 0xbf8701a2    ; 04e64: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470013, 0x02143112    ; 04e68: v_add_lshl_u32 v19, v18, s24, 5
    dd 0xca220115, 0x12146683    ; 04e70: v_dual_mov_b32 v18, v21 :: v_dual_lshlrev_b32 v21, 3, v51
    dd 0x7e660314    ; 04e78: v_mov_b32_e32 v51, v20
    dd 0xbf870003    ; 04e7c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580013, 0x020e7913    ; 04e80: v_or3_b32 v19, v19, v60, 3
    dd 0xbf880f9f    ; 04e88: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001215    ; 04e8c: ds_store_b64 v21, v[18:19] offset:48
    dd 0x8c7e027e    ; 04e94: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04e98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1a    ; 04e9c: s_and_b32 s2, s26, exec_lo
    dd 0xbfa20188    ; 04ea0: s_cbranch_scc1 392
    dd 0x8b027e19    ; 04ea4: s_and_b32 s2, s25, exec_lo
    dd 0xbfa101e1    ; 04ea8: s_cbranch_scc0 481
    dd 0xbfc00001    ; 04eac: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04eb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6490    ; 04eb4: v_and_b32_e32 v14, 16, v50
    dd 0xbe82007e    ; 04eb8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04ebc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 04ec0: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000e    ; 04ec4: s_cbranch_execz 14
    dd 0xd635000f, 0x00601f42    ; 04ec8: v_mad_u32 v15, v66, s15, s24
    dd 0xbfc00000    ; 04ed0: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x0033010a, 0x0e000010    ; 04ed4: v_dual_add_nc_u32 v16, 1, v51 :: v_dual_mov_b32 v14, v10
    dd 0xbf870191    ; 04ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220110, 0x330a6683    ; 04ee4: v_dual_mov_b32 v51, v16 :: v_dual_lshlrev_b32 v10, 3, v51
    dd 0xd656000f, 0x04f10b0f    ; 04eec: v_lshl_or_b32 v15, v15, 5, v60
    dd 0xbf880f9f    ; 04ef4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e0a    ; 04ef8: ds_store_b64 v10, v[14:15] offset:48
    dd 0x8c7e027e    ; 04f00: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04f04: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04f08: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464a0    ; 04f0c: v_and_b32_e32 v10, 32, v50
    dd 0xbe82007e    ; 04f10: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 04f18: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000f    ; 04f1c: s_cbranch_execz 15
    dd 0xd72c000a, 0x02001f42    ; 04f20: v_mul_lo_u32 v10, v66, s15
    dd 0x4a1e6681    ; 04f28: v_add_nc_u32_e32 v15, 1, v51
    dd 0xbf870122    ; 04f2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647000e, 0x0214310a    ; 04f30: v_add_lshl_u32 v14, v10, s24, 5
    dd 0x7e14030b    ; 04f38: v_mov_b32_e32 v10, v11
    dd 0xd658000b, 0x0206790e    ; 04f3c: v_or3_b32 v11, v14, v60, 1
    dd 0xbf870004    ; 04f44: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22010f, 0x330e6683    ; 04f48: v_dual_mov_b32 v51, v15 :: v_dual_lshlrev_b32 v14, 3, v51
    dd 0xbf880f9f    ; 04f50: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0e    ; 04f54: ds_store_b64 v14, v[10:11] offset:48
    dd 0x8c7e027e    ; 04f5c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04f60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464c0    ; 04f64: v_and_b32_e32 v10, 64, v50
    dd 0xbe82007e    ; 04f68: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 04f70: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa50010    ; 04f74: s_cbranch_execz 16
    dd 0xd72c000a, 0x02001f42    ; 04f78: v_mul_lo_u32 v10, v66, s15
    dd 0x4a1c6681    ; 04f80: v_add_nc_u32_e32 v14, 1, v51
    dd 0xbf8701a2    ; 04f84: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000b, 0x0214310a    ; 04f88: v_add_lshl_u32 v11, v10, s24, 5
    dd 0xcf21110c, 0x00000083, 0x0c00330a    ; 04f90: v_dual_mov_b32 v10, v12 :: v_dual_lshlrev_b32 v12, 3, v51
    dd 0x7e66030e    ; 04f9c: v_mov_b32_e32 v51, v14
    dd 0xbf870003    ; 04fa0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000b, 0x020a790b    ; 04fa4: v_or3_b32 v11, v11, v60, 2
    dd 0xbf880f9f    ; 04fac: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0c    ; 04fb0: ds_store_b64 v12, v[10:11] offset:48
    dd 0x8c7e027e    ; 04fb8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04fbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464ff, 0x00000080    ; 04fc0: v_and_b32_e32 v10, 0x80, v50
    dd 0xbe82007e    ; 04fc8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04fcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 04fd0: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000f    ; 04fd4: s_cbranch_execz 15
    dd 0xd72c000a, 0x02001f42    ; 04fd8: v_mul_lo_u32 v10, v66, s15
    dd 0x4a186681    ; 04fe0: v_add_nc_u32_e32 v12, 1, v51
    dd 0xbf8701a2    ; 04fe4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000b, 0x0214310a    ; 04fe8: v_add_lshl_u32 v11, v10, s24, 5
    dd 0xca22010d, 0x0a0c6683    ; 04ff0: v_dual_mov_b32 v10, v13 :: v_dual_lshlrev_b32 v13, 3, v51
    dd 0x7e66030c    ; 04ff8: v_mov_b32_e32 v51, v12
    dd 0xbf870003    ; 04ffc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000b, 0x020e790b    ; 05000: v_or3_b32 v11, v11, v60, 3
    dd 0xbf880f9f    ; 05008: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0d    ; 0500c: ds_store_b64 v13, v[10:11] offset:48
    dd 0x8c7e027e    ; 05014: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05018: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e17    ; 0501c: s_and_b32 s2, s23, exec_lo
    dd 0xbfa20185    ; 05020: s_cbranch_scc1 389
    dd 0x8b027e16    ; 05024: s_and_b32 s2, s22, exec_lo
    dd 0xbfa201e2    ; 05028: s_cbranch_scc1 482
    dd 0xbfa0023f    ; 0502c: s_branch 575
    dd 0x8b027e22    ; 05030: s_and_b32 s2, s34, exec_lo
    dd 0xbfa1fe6b    ; 05034: s_cbranch_scc0 65131
    dd 0xbfc00000    ; 05038: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0503c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468ff, 0x00000100    ; 05040: v_and_b32_e32 v42, 0x100, v52
    dd 0xbe82007e    ; 05048: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0504c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 05050: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa5000d    ; 05054: s_cbranch_execz 13
    dd 0xd635002b, 0x00601f41    ; 05058: v_mad_u32 v43, v65, s15, s24
    dd 0xcf408081, 0x00330126, 0x2a00002c    ; 05060: v_dual_add_nc_u32 v44, 1, v51 :: v_dual_mov_b32 v42, v38
    dd 0xbf870191    ; 0506c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22012c, 0x33266683    ; 05070: v_dual_mov_b32 v51, v44 :: v_dual_lshlrev_b32 v38, 3, v51
    dd 0xd656002b, 0x04f10b2b    ; 05078: v_lshl_or_b32 v43, v43, 5, v60
    dd 0xbf880f9f    ; 05080: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a26    ; 05084: ds_store_b64 v38, v[42:43] offset:48
    dd 0x8c7e027e    ; 0508c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05090: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00000200    ; 05094: v_and_b32_e32 v38, 0x200, v52
    dd 0xbe82007e    ; 0509c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 050a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 050a4: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000f    ; 050a8: s_cbranch_execz 15
    dd 0xd72c0026, 0x02001f41    ; 050ac: v_mul_lo_u32 v38, v65, s15
    dd 0x4a566681    ; 050b4: v_add_nc_u32_e32 v43, 1, v51
    dd 0xbf870122    ; 050b8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647002a, 0x02143126    ; 050bc: v_add_lshl_u32 v42, v38, s24, 5
    dd 0x7e4c0327    ; 050c4: v_mov_b32_e32 v38, v39
    dd 0xd6580027, 0x0206792a    ; 050c8: v_or3_b32 v39, v42, v60, 1
    dd 0xbf870004    ; 050d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22012b, 0x332a6683    ; 050d4: v_dual_mov_b32 v51, v43 :: v_dual_lshlrev_b32 v42, 3, v51
    dd 0xbf880f9f    ; 050dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000262a    ; 050e0: ds_store_b64 v42, v[38:39] offset:48
    dd 0x8c7e027e    ; 050e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 050ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00000400    ; 050f0: v_and_b32_e32 v38, 0x400, v52
    dd 0xbe82007e    ; 050f8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 050fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 05100: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa50010    ; 05104: s_cbranch_execz 16
    dd 0xd72c0026, 0x02001f41    ; 05108: v_mul_lo_u32 v38, v65, s15
    dd 0x4a546681    ; 05110: v_add_nc_u32_e32 v42, 1, v51
    dd 0xbf8701a2    ; 05114: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470027, 0x02143126    ; 05118: v_add_lshl_u32 v39, v38, s24, 5
    dd 0xcf211128, 0x00000083, 0x28003326    ; 05120: v_dual_mov_b32 v38, v40 :: v_dual_lshlrev_b32 v40, 3, v51
    dd 0x7e66032a    ; 0512c: v_mov_b32_e32 v51, v42
    dd 0xbf870003    ; 05130: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580027, 0x020a7927    ; 05134: v_or3_b32 v39, v39, v60, 2
    dd 0xbf880f9f    ; 0513c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002628    ; 05140: ds_store_b64 v40, v[38:39] offset:48
    dd 0x8c7e027e    ; 05148: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0514c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00000800    ; 05150: v_and_b32_e32 v38, 0x800, v52
    dd 0xbe82007e    ; 05158: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0515c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 05160: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000f    ; 05164: s_cbranch_execz 15
    dd 0xd72c0026, 0x02001f41    ; 05168: v_mul_lo_u32 v38, v65, s15
    dd 0x4a506681    ; 05170: v_add_nc_u32_e32 v40, 1, v51
    dd 0xbf8701a2    ; 05174: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470027, 0x02143126    ; 05178: v_add_lshl_u32 v39, v38, s24, 5
    dd 0xca220129, 0x26286683    ; 05180: v_dual_mov_b32 v38, v41 :: v_dual_lshlrev_b32 v41, 3, v51
    dd 0x7e660328    ; 05188: v_mov_b32_e32 v51, v40
    dd 0xbf870003    ; 0518c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580027, 0x020e7927    ; 05190: v_or3_b32 v39, v39, v60, 3
    dd 0xbf880f9f    ; 05198: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002629    ; 0519c: ds_store_b64 v41, v[38:39] offset:48
    dd 0x8c7e027e    ; 051a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 051a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e21    ; 051ac: s_and_b32 s2, s33, exec_lo
    dd 0xbfa2fe0e    ; 051b0: s_cbranch_scc1 65038
    dd 0x8b027e1f    ; 051b4: s_and_b32 s2, s31, exec_lo
    dd 0xbfa1fe71    ; 051b8: s_cbranch_scc0 65137
    dd 0xbfc00000    ; 051bc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 051c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00010000    ; 051c4: v_and_b32_e32 v34, 0x10000, v52
    dd 0xbe82007e    ; 051cc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 051d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 051d4: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5000d    ; 051d8: s_cbranch_execz 13
    dd 0xd6350023, 0x00601f40    ; 051dc: v_mad_u32 v35, v64, s15, s24
    dd 0xcf408081, 0x0033011e, 0x22000024    ; 051e4: v_dual_add_nc_u32 v36, 1, v51 :: v_dual_mov_b32 v34, v30
    dd 0xbf870191    ; 051f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220124, 0x331e6683    ; 051f4: v_dual_mov_b32 v51, v36 :: v_dual_lshlrev_b32 v30, 3, v51
    dd 0xd6560023, 0x04f10b23    ; 051fc: v_lshl_or_b32 v35, v35, 5, v60
    dd 0xbf880f9f    ; 05204: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000221e    ; 05208: ds_store_b64 v30, v[34:35] offset:48
    dd 0x8c7e027e    ; 05210: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05214: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00020000    ; 05218: v_and_b32_e32 v30, 0x20000, v52
    dd 0xbe82007e    ; 05220: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05224: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 05228: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000f    ; 0522c: s_cbranch_execz 15
    dd 0xd72c001e, 0x02001f40    ; 05230: v_mul_lo_u32 v30, v64, s15
    dd 0x4a466681    ; 05238: v_add_nc_u32_e32 v35, 1, v51
    dd 0xbf870122    ; 0523c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470022, 0x0214311e    ; 05240: v_add_lshl_u32 v34, v30, s24, 5
    dd 0x7e3c031f    ; 05248: v_mov_b32_e32 v30, v31
    dd 0xd658001f, 0x02067922    ; 0524c: v_or3_b32 v31, v34, v60, 1
    dd 0xbf870004    ; 05254: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220123, 0x33226683    ; 05258: v_dual_mov_b32 v51, v35 :: v_dual_lshlrev_b32 v34, 3, v51
    dd 0xbf880f9f    ; 05260: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e22    ; 05264: ds_store_b64 v34, v[30:31] offset:48
    dd 0x8c7e027e    ; 0526c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05270: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00040000    ; 05274: v_and_b32_e32 v30, 0x40000, v52
    dd 0xbe82007e    ; 0527c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05280: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 05284: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa50010    ; 05288: s_cbranch_execz 16
    dd 0xd72c001e, 0x02001f40    ; 0528c: v_mul_lo_u32 v30, v64, s15
    dd 0x4a446681    ; 05294: v_add_nc_u32_e32 v34, 1, v51
    dd 0xbf8701a2    ; 05298: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001f, 0x0214311e    ; 0529c: v_add_lshl_u32 v31, v30, s24, 5
    dd 0xcf211120, 0x00000083, 0x2000331e    ; 052a4: v_dual_mov_b32 v30, v32 :: v_dual_lshlrev_b32 v32, 3, v51
    dd 0x7e660322    ; 052b0: v_mov_b32_e32 v51, v34
    dd 0xbf870003    ; 052b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001f, 0x020a791f    ; 052b8: v_or3_b32 v31, v31, v60, 2
    dd 0xbf880f9f    ; 052c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e20    ; 052c4: ds_store_b64 v32, v[30:31] offset:48
    dd 0x8c7e027e    ; 052cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 052d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00080000    ; 052d4: v_and_b32_e32 v30, 0x80000, v52
    dd 0xbe82007e    ; 052dc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 052e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 052e4: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000f    ; 052e8: s_cbranch_execz 15
    dd 0xd72c001e, 0x02001f40    ; 052ec: v_mul_lo_u32 v30, v64, s15
    dd 0x4a406681    ; 052f4: v_add_nc_u32_e32 v32, 1, v51
    dd 0xbf8701a2    ; 052f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001f, 0x0214311e    ; 052fc: v_add_lshl_u32 v31, v30, s24, 5
    dd 0xca220121, 0x1e206683    ; 05304: v_dual_mov_b32 v30, v33 :: v_dual_lshlrev_b32 v33, 3, v51
    dd 0x7e660320    ; 0530c: v_mov_b32_e32 v51, v32
    dd 0xbf870003    ; 05310: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001f, 0x020e791f    ; 05314: v_or3_b32 v31, v31, v60, 3
    dd 0xbf880f9f    ; 0531c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e21    ; 05320: ds_store_b64 v33, v[30:31] offset:48
    dd 0x8c7e027e    ; 05328: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0532c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1d    ; 05330: s_and_b32 s2, s29, exec_lo
    dd 0xbfa2fe14    ; 05334: s_cbranch_scc1 65044
    dd 0x8b027e1c    ; 05338: s_and_b32 s2, s28, exec_lo
    dd 0xbfa1fe73    ; 0533c: s_cbranch_scc0 65139
    dd 0xbfc00000    ; 05340: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05344: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x01000000    ; 05348: v_and_b32_e32 v26, 0x1000000, v52
    dd 0xbe82007e    ; 05350: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05354: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 05358: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa5000d    ; 0535c: s_cbranch_execz 13
    dd 0xd635001b, 0x00601f3f    ; 05360: v_mad_u32 v27, v63, s15, s24
    dd 0xcf408081, 0x00330116, 0x1a00001c    ; 05368: v_dual_add_nc_u32 v28, 1, v51 :: v_dual_mov_b32 v26, v22
    dd 0xbf870191    ; 05374: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22011c, 0x33166683    ; 05378: v_dual_mov_b32 v51, v28 :: v_dual_lshlrev_b32 v22, 3, v51
    dd 0xd656001b, 0x04f10b1b    ; 05380: v_lshl_or_b32 v27, v27, 5, v60
    dd 0xbf880f9f    ; 05388: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a16    ; 0538c: ds_store_b64 v22, v[26:27] offset:48
    dd 0x8c7e027e    ; 05394: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05398: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x02000000    ; 0539c: v_and_b32_e32 v22, 0x2000000, v52
    dd 0xbe82007e    ; 053a4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 053a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 053ac: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000f    ; 053b0: s_cbranch_execz 15
    dd 0xd72c0016, 0x02001f3f    ; 053b4: v_mul_lo_u32 v22, v63, s15
    dd 0x4a366681    ; 053bc: v_add_nc_u32_e32 v27, 1, v51
    dd 0xbf870122    ; 053c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647001a, 0x02143116    ; 053c4: v_add_lshl_u32 v26, v22, s24, 5
    dd 0x7e2c0317    ; 053cc: v_mov_b32_e32 v22, v23
    dd 0xd6580017, 0x0206791a    ; 053d0: v_or3_b32 v23, v26, v60, 1
    dd 0xbf870004    ; 053d8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22011b, 0x331a6683    ; 053dc: v_dual_mov_b32 v51, v27 :: v_dual_lshlrev_b32 v26, 3, v51
    dd 0xbf880f9f    ; 053e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000161a    ; 053e8: ds_store_b64 v26, v[22:23] offset:48
    dd 0x8c7e027e    ; 053f0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 053f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x04000000    ; 053f8: v_and_b32_e32 v22, 0x4000000, v52
    dd 0xbe82007e    ; 05400: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05404: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 05408: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa50010    ; 0540c: s_cbranch_execz 16
    dd 0xd72c0016, 0x02001f3f    ; 05410: v_mul_lo_u32 v22, v63, s15
    dd 0x4a346681    ; 05418: v_add_nc_u32_e32 v26, 1, v51
    dd 0xbf8701a2    ; 0541c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470017, 0x02143116    ; 05420: v_add_lshl_u32 v23, v22, s24, 5
    dd 0xcf211118, 0x00000083, 0x18003316    ; 05428: v_dual_mov_b32 v22, v24 :: v_dual_lshlrev_b32 v24, 3, v51
    dd 0x7e66031a    ; 05434: v_mov_b32_e32 v51, v26
    dd 0xbf870003    ; 05438: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580017, 0x020a7917    ; 0543c: v_or3_b32 v23, v23, v60, 2
    dd 0xbf880f9f    ; 05444: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001618    ; 05448: ds_store_b64 v24, v[22:23] offset:48
    dd 0x8c7e027e    ; 05450: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05454: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x08000000    ; 05458: v_and_b32_e32 v22, 0x8000000, v52
    dd 0xbe82007e    ; 05460: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05464: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 05468: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000f    ; 0546c: s_cbranch_execz 15
    dd 0xd72c0016, 0x02001f3f    ; 05470: v_mul_lo_u32 v22, v63, s15
    dd 0x4a306681    ; 05478: v_add_nc_u32_e32 v24, 1, v51
    dd 0xbf8701a2    ; 0547c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470017, 0x02143116    ; 05480: v_add_lshl_u32 v23, v22, s24, 5
    dd 0xca220119, 0x16186683    ; 05488: v_dual_mov_b32 v22, v25 :: v_dual_lshlrev_b32 v25, 3, v51
    dd 0x7e660318    ; 05490: v_mov_b32_e32 v51, v24
    dd 0xbf870003    ; 05494: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580017, 0x020e7917    ; 05498: v_or3_b32 v23, v23, v60, 3
    dd 0xbf880f9f    ; 054a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001619    ; 054a4: ds_store_b64 v25, v[22:23] offset:48
    dd 0x8c7e027e    ; 054ac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 054b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1b    ; 054b4: s_and_b32 s2, s27, exec_lo
    dd 0xbfa2fe16    ; 054b8: s_cbranch_scc1 65046
    dd 0x8b027e1a    ; 054bc: s_and_b32 s2, s26, exec_lo
    dd 0xbfa1fe78    ; 054c0: s_cbranch_scc0 65144
    dd 0xbfc00000    ; 054c4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 054c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36246481    ; 054cc: v_and_b32_e32 v18, 1, v50
    dd 0xbe82007e    ; 054d0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 054d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d942481    ; 054d8: v_cmpx_eq_u32_e32 1, v18
    dd 0xbfa5000d    ; 054dc: s_cbranch_execz 13
    dd 0xd6350013, 0x00601f3e    ; 054e0: v_mad_u32 v19, v62, s15, s24
    dd 0xcf408081, 0x0033010e, 0x12000014    ; 054e8: v_dual_add_nc_u32 v20, 1, v51 :: v_dual_mov_b32 v18, v14
    dd 0xbf870191    ; 054f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220114, 0x330e6683    ; 054f8: v_dual_mov_b32 v51, v20 :: v_dual_lshlrev_b32 v14, 3, v51
    dd 0xd6560013, 0x04f10b13    ; 05500: v_lshl_or_b32 v19, v19, 5, v60
    dd 0xbf880f9f    ; 05508: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000120e    ; 0550c: ds_store_b64 v14, v[18:19] offset:48
    dd 0x8c7e027e    ; 05514: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05518: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6482    ; 0551c: v_and_b32_e32 v14, 2, v50
    dd 0xbe82007e    ; 05520: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05524: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 05528: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000f    ; 0552c: s_cbranch_execz 15
    dd 0xd72c000e, 0x02001f3e    ; 05530: v_mul_lo_u32 v14, v62, s15
    dd 0x4a266681    ; 05538: v_add_nc_u32_e32 v19, 1, v51
    dd 0xbf870122    ; 0553c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470012, 0x0214310e    ; 05540: v_add_lshl_u32 v18, v14, s24, 5
    dd 0x7e1c030f    ; 05548: v_mov_b32_e32 v14, v15
    dd 0xd658000f, 0x02067912    ; 0554c: v_or3_b32 v15, v18, v60, 1
    dd 0xbf870004    ; 05554: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220113, 0x33126683    ; 05558: v_dual_mov_b32 v51, v19 :: v_dual_lshlrev_b32 v18, 3, v51
    dd 0xbf880f9f    ; 05560: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e12    ; 05564: ds_store_b64 v18, v[14:15] offset:48
    dd 0x8c7e027e    ; 0556c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05570: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6484    ; 05574: v_and_b32_e32 v14, 4, v50
    dd 0xbe82007e    ; 05578: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0557c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 05580: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa50010    ; 05584: s_cbranch_execz 16
    dd 0xd72c000e, 0x02001f3e    ; 05588: v_mul_lo_u32 v14, v62, s15
    dd 0x4a246681    ; 05590: v_add_nc_u32_e32 v18, 1, v51
    dd 0xbf8701a2    ; 05594: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000f, 0x0214310e    ; 05598: v_add_lshl_u32 v15, v14, s24, 5
    dd 0xcf211110, 0x00000083, 0x1000330e    ; 055a0: v_dual_mov_b32 v14, v16 :: v_dual_lshlrev_b32 v16, 3, v51
    dd 0x7e660312    ; 055ac: v_mov_b32_e32 v51, v18
    dd 0xbf870003    ; 055b0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000f, 0x020a790f    ; 055b4: v_or3_b32 v15, v15, v60, 2
    dd 0xbf880f9f    ; 055bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e10    ; 055c0: ds_store_b64 v16, v[14:15] offset:48
    dd 0x8c7e027e    ; 055c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 055cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6488    ; 055d0: v_and_b32_e32 v14, 8, v50
    dd 0xbe82007e    ; 055d4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 055d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 055dc: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000f    ; 055e0: s_cbranch_execz 15
    dd 0xd72c000e, 0x02001f3e    ; 055e4: v_mul_lo_u32 v14, v62, s15
    dd 0x4a206681    ; 055ec: v_add_nc_u32_e32 v16, 1, v51
    dd 0xbf8701a2    ; 055f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000f, 0x0214310e    ; 055f4: v_add_lshl_u32 v15, v14, s24, 5
    dd 0xca220111, 0x0e106683    ; 055fc: v_dual_mov_b32 v14, v17 :: v_dual_lshlrev_b32 v17, 3, v51
    dd 0x7e660310    ; 05604: v_mov_b32_e32 v51, v16
    dd 0xbf870003    ; 05608: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000f, 0x020e790f    ; 0560c: v_or3_b32 v15, v15, v60, 3
    dd 0xbf880f9f    ; 05614: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e11    ; 05618: ds_store_b64 v17, v[14:15] offset:48
    dd 0x8c7e027e    ; 05620: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05624: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e19    ; 05628: s_and_b32 s2, s25, exec_lo
    dd 0xbfa2fe1f    ; 0562c: s_cbranch_scc1 65055
    dd 0x8b027e17    ; 05630: s_and_b32 s2, s23, exec_lo
    dd 0xbfa1fe7b    ; 05634: s_cbranch_scc0 65147
    dd 0xbfc00000    ; 05638: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0563c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464ff, 0x00000100    ; 05640: v_and_b32_e32 v10, 0x100, v50
    dd 0xbe82007e    ; 05648: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0564c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 05650: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000d    ; 05654: s_cbranch_execz 13
    dd 0xd635000b, 0x00601f3d    ; 05658: v_mad_u32 v11, v61, s15, s24
    dd 0xcf408081, 0x00330106, 0x0a00000c    ; 05660: v_dual_add_nc_u32 v12, 1, v51 :: v_dual_mov_b32 v10, v6
    dd 0xbf870191    ; 0566c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22010c, 0x33066683    ; 05670: v_dual_mov_b32 v51, v12 :: v_dual_lshlrev_b32 v6, 3, v51
    dd 0xd656000b, 0x04f10b0b    ; 05678: v_lshl_or_b32 v11, v11, 5, v60
    dd 0xbf880f9f    ; 05680: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a06    ; 05684: ds_store_b64 v6, v[10:11] offset:48
    dd 0x8c7e027e    ; 0568c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05690: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00000200    ; 05694: v_and_b32_e32 v6, 0x200, v50
    dd 0xbe82007e    ; 0569c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 056a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 056a4: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa5000f    ; 056a8: s_cbranch_execz 15
    dd 0xd72c0006, 0x02001f3d    ; 056ac: v_mul_lo_u32 v6, v61, s15
    dd 0x4a166681    ; 056b4: v_add_nc_u32_e32 v11, 1, v51
    dd 0xbf870122    ; 056b8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647000a, 0x02143106    ; 056bc: v_add_lshl_u32 v10, v6, s24, 5
    dd 0x7e0c0307    ; 056c4: v_mov_b32_e32 v6, v7
    dd 0xd6580007, 0x0206790a    ; 056c8: v_or3_b32 v7, v10, v60, 1
    dd 0xbf870004    ; 056d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22010b, 0x330a6683    ; 056d4: v_dual_mov_b32 v51, v11 :: v_dual_lshlrev_b32 v10, 3, v51
    dd 0xbf880f9f    ; 056dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000060a    ; 056e0: ds_store_b64 v10, v[6:7] offset:48
    dd 0x8c7e027e    ; 056e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 056ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00000400    ; 056f0: v_and_b32_e32 v6, 0x400, v50
    dd 0xbe82007e    ; 056f8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 056fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 05700: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa50010    ; 05704: s_cbranch_execz 16
    dd 0xd72c0006, 0x02001f3d    ; 05708: v_mul_lo_u32 v6, v61, s15
    dd 0x4a146681    ; 05710: v_add_nc_u32_e32 v10, 1, v51
    dd 0xbf8701a2    ; 05714: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470007, 0x02143106    ; 05718: v_add_lshl_u32 v7, v6, s24, 5
    dd 0xcf211108, 0x00000083, 0x08003306    ; 05720: v_dual_mov_b32 v6, v8 :: v_dual_lshlrev_b32 v8, 3, v51
    dd 0x7e66030a    ; 0572c: v_mov_b32_e32 v51, v10
    dd 0xbf870003    ; 05730: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580007, 0x020a7907    ; 05734: v_or3_b32 v7, v7, v60, 2
    dd 0xbf880f9f    ; 0573c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000608    ; 05740: ds_store_b64 v8, v[6:7] offset:48
    dd 0x8c7e027e    ; 05748: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0574c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00000800    ; 05750: v_and_b32_e32 v6, 0x800, v50
    dd 0xbe82007e    ; 05758: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0575c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 05760: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa5000f    ; 05764: s_cbranch_execz 15
    dd 0xd72c0006, 0x02001f3d    ; 05768: v_mul_lo_u32 v6, v61, s15
    dd 0x4a106681    ; 05770: v_add_nc_u32_e32 v8, 1, v51
    dd 0xbf8701a2    ; 05774: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470007, 0x02143106    ; 05778: v_add_lshl_u32 v7, v6, s24, 5
    dd 0xca220109, 0x06086683    ; 05780: v_dual_mov_b32 v6, v9 :: v_dual_lshlrev_b32 v9, 3, v51
    dd 0x7e660308    ; 05788: v_mov_b32_e32 v51, v8
    dd 0xbf870003    ; 0578c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580007, 0x020e7907    ; 05790: v_or3_b32 v7, v7, v60, 3
    dd 0xbf880f9f    ; 05798: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000609    ; 0579c: ds_store_b64 v9, v[6:7] offset:48
    dd 0x8c7e027e    ; 057a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 057a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e16    ; 057ac: s_and_b32 s2, s22, exec_lo
    dd 0xbfa1005e    ; 057b0: s_cbranch_scc0 94
    dd 0xbfc00001    ; 057b4: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 057b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00001000    ; 057bc: v_and_b32_e32 v6, 0x1000, v50
    dd 0x380202ff, 0x00000160    ; 057c4: v_or_b32_e32 v1, 0x160, v1
    dd 0xbe82007e    ; 057cc: s_mov_b32 s2, exec_lo
    dd 0xbf870002    ; 057d0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7d9a0c80    ; 057d4: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa5000f    ; 057d8: s_cbranch_execz 15
    dd 0xbf8700b2    ; 057dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350007, 0x00601f01    ; 057e0: v_mad_u32 v7, v1, s15, s24
    dd 0xbfc00000    ; 057e8: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x00330102, 0x06000008    ; 057ec: v_dual_add_nc_u32 v8, 1, v51 :: v_dual_mov_b32 v6, v2
    dd 0xca220108, 0x33026683    ; 057f8: v_dual_mov_b32 v51, v8 :: v_dual_lshlrev_b32 v2, 3, v51
    dd 0xbf870003    ; 05800: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560007, 0x04f10b07    ; 05804: v_lshl_or_b32 v7, v7, 5, v60
    dd 0xbf880f9f    ; 0580c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000602    ; 05810: ds_store_b64 v2, v[6:7] offset:48
    dd 0x8c7e027e    ; 05818: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 0581c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05820: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360464ff, 0x00002000    ; 05824: v_and_b32_e32 v2, 0x2000, v50
    dd 0xbe82007e    ; 0582c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05830: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 05834: v_cmpx_ne_u32_e32 0, v2
    dd 0xbfa5000f    ; 05838: s_cbranch_execz 15
    dd 0xd72c0002, 0x02001f01    ; 0583c: v_mul_lo_u32 v2, v1, s15
    dd 0x4a0e6681    ; 05844: v_add_nc_u32_e32 v7, 1, v51
    dd 0xbf870122    ; 05848: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470006, 0x02143102    ; 0584c: v_add_lshl_u32 v6, v2, s24, 5
    dd 0x7e040303    ; 05854: v_mov_b32_e32 v2, v3
    dd 0xd6580003, 0x02067906    ; 05858: v_or3_b32 v3, v6, v60, 1
    dd 0xbf870004    ; 05860: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220107, 0x33066683    ; 05864: v_dual_mov_b32 v51, v7 :: v_dual_lshlrev_b32 v6, 3, v51
    dd 0xbf880f9f    ; 0586c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000206    ; 05870: ds_store_b64 v6, v[2:3] offset:48
    dd 0x8c7e027e    ; 05878: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0587c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360464ff, 0x00004000    ; 05880: v_and_b32_e32 v2, 0x4000, v50
    dd 0xbe82007e    ; 05888: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0588c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 05890: v_cmpx_ne_u32_e32 0, v2
    dd 0xbfa50010    ; 05894: s_cbranch_execz 16
    dd 0xd72c0002, 0x02001f01    ; 05898: v_mul_lo_u32 v2, v1, s15
    dd 0x4a0c6681    ; 058a0: v_add_nc_u32_e32 v6, 1, v51
    dd 0xbf8701a2    ; 058a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470003, 0x02143102    ; 058a8: v_add_lshl_u32 v3, v2, s24, 5
    dd 0xcf211104, 0x00000083, 0x04003302    ; 058b0: v_dual_mov_b32 v2, v4 :: v_dual_lshlrev_b32 v4, 3, v51
    dd 0x7e660306    ; 058bc: v_mov_b32_e32 v51, v6
    dd 0xbf870003    ; 058c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580003, 0x020a7903    ; 058c4: v_or3_b32 v3, v3, v60, 2
    dd 0xbf880f9f    ; 058cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000204    ; 058d0: ds_store_b64 v4, v[2:3] offset:48
    dd 0x8c7e027e    ; 058d8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 058dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360464ff, 0x00008000    ; 058e0: v_and_b32_e32 v2, 0x8000, v50
    dd 0xbe82007e    ; 058e8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 058ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 058f0: v_cmpx_ne_u32_e32 0, v2
    dd 0xbfa5000c    ; 058f4: s_cbranch_execz 12
    dd 0xd72c0001, 0x02001f01    ; 058f8: v_mul_lo_u32 v1, v1, s15
    dd 0x7e040305    ; 05900: v_mov_b32_e32 v2, v5
    dd 0xbf870092    ; 05904: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02143101    ; 05908: v_add_lshl_u32 v1, v1, s24, 5
    dd 0xd6580003, 0x020e7901    ; 05910: v_or3_b32 v3, v1, v60, 3
    dd 0x30026683    ; 05918: v_lshlrev_b32_e32 v1, 3, v51
    dd 0xbf880f9f    ; 0591c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000201    ; 05920: ds_store_b64 v1, v[2:3] offset:48
    dd 0x8c7e027e    ; 05928: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0592c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05930: s_barrier_signal -1
    dd 0x8b6a017e    ; 05934: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbf94ffff    ; 05938: s_barrier_wait 0xffff
    dd 0xbfa40016    ; 0593c: s_cbranch_vccnz 22
    dd 0x30000081    ; 05940: v_lshlrev_b32_e32 v0, 1, v0
    dd 0xbe82007e    ; 05944: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05948: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980027    ; 0594c: v_cmpx_gt_u32_e32 s39, v0
    dd 0xbfa5000f    ; 05950: s_cbranch_execz 15
    dd 0xbfc00000    ; 05954: s_wait_loadcnt 0x0
    dd 0x30080083    ; 05958: v_lshlrev_b32_e32 v4, 3, v0
    dd 0xbe990080    ; 0595c: s_mov_b32 s25, 0
    dd 0xbf870499    ; 05960: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84841418    ; 05964: s_lshl_b64 s[4:5], s[24:25], s20
    dd 0x84848304    ; 05968: s_lshl_b64 s[4:5], s[4:5], 3
    dd 0xbf880f83    ; 0596c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0030, 0x00000004    ; 05970: ds_load_b128 v[0:3], v4 offset:48
    dd 0xbfc70000    ; 05978: s_wait_kmcnt 0x0
    dd 0xa9840412    ; 0597c: s_add_nc_u64 s[4:5], s[18:19], s[4:5]
    dd 0xbfc60000    ; 05980: s_wait_dscnt 0x0
    dd 0xee074004, 0x00000000, 0x00000004    ; 05984: global_store_b128 v4, v[0:3], s[4:5]
    dd 0xbfc50000    ; 05990: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 05994: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe822000    ; 05998: s_and_saveexec_b32 s2, s0
    dd 0xbfa50014    ; 0599c: s_cbranch_execz 20
    dd 0x8c00ff27, 0x80000000    ; 059a0: s_or_b32 s0, s39, 0x80000000
    dd 0x8b01017e    ; 059a8: s_and_b32 s1, exec_lo, s1
    dd 0x980000ff, 0x80000000    ; 059ac: s_cselect_b32 s0, 0x80000000, s0
    dd 0x98010ec1    ; 059b4: s_cselect_b32 s1, -1, s14
    dd 0xbf88ff83    ; 059b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100000, 0x00000001    ; 059bc: v_dual_mov_b32 v0, s0 :: v_dual_mov_b32 v1, s1
    dd 0x81008118    ; 059c4: s_add_co_i32 s0, s24, 1
    dd 0xbe810080    ; 059c8: s_mov_b32 s1, 0
    dd 0xbfc00000    ; 059cc: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 059d0: v_mov_b32_e32 v2, 0
    dd 0x84808300    ; 059d4: s_lshl_b64 s[0:1], s[0:1], 3
    dd 0xbfc70000    ; 059d8: s_wait_kmcnt 0x0
    dd 0xa9800010    ; 059dc: s_add_nc_u64 s[0:1], s[16:17], s[0:1]
    dd 0xbf880f9f    ; 059e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c000, 0x00000000, 0x00000002    ; 059e4: global_store_b64 v2, v[0:1], s[0:1]
    dd 0xbfb60003    ; 059f0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 059f4: s_endpgm
    dd 0xca100080, 0x33320080    ; 059f8: v_dual_mov_b32 v51, 0 :: v_dual_mov_b32 v50, 0
    dd 0x8b017e08    ; 05a00: s_and_b32 s1, s8, exec_lo
    dd 0xbfa2ec28    ; 05a04: s_cbranch_scc1 60456
    dd 0xbfa0ed1a    ; 05a08: s_branch 60698
    dd 0x7e743a80    ; 05a0c: v_mov_b64_e32 v[58:59], 0
    dd 0xbf088408    ; 05a10: s_cmp_gt_u32 s8, 4
    dd 0x982380c1    ; 05a14: s_cselect_b32 s35, -1, 0
    dd 0xbf0a8508    ; 05a18: s_cmp_lt_u32 s8, 5
    dd 0xbfa1f2ce    ; 05a1c: s_cbranch_scc0 62158
    dd 0xbfa0f2e6    ; 05a20: s_branch 62182
    dd 0x7e743a80    ; 05a24: v_mov_b64_e32 v[58:59], 0
    dd 0x8b087e23    ; 05a28: s_and_b32 s8, s35, exec_lo
    dd 0xbfa2f969    ; 05a2c: s_cbranch_scc1 63849
    dd 0xbfa0f981    ; 05a30: s_branch 63873
