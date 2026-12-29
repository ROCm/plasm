; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Index select, first launch: group winners, 12 loads a thread.
; LDS 20592 B, kernarg 24 B, code 23100 B.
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
    dd 0x818e0403    ; 000d4: s_sub_co_i32 s14, s3, s4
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
    dd 0x818e0503    ; 00158: s_sub_co_i32 s14, s3, s5
    dd 0xf4102000, 0xf8000000    ; 0015c: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0xbe830080    ; 00164: s_mov_b32 s3, 0
    dd 0xcf552083, 0x00000087, 0x32400001    ; 00168: v_dual_lshrrev_b32 v1, 3, v0 :: v_dual_bitop2_b32 v50, 7, v0 bitop3:0x40
    dd 0x84828702    ; 00174: s_lshl_b64 s[2:3], s[2:3], 7
    dd 0x7e4c0280    ; 00178: v_mov_b32_e32 v38, 0
    dd 0xbfc70000    ; 0017c: s_wait_kmcnt 0x0
    dd 0xa9820200    ; 00180: s_add_nc_u64 s[2:3], s[0:1], s[2:3]
    dd 0xbf850003    ; 00184: s_clause 0x3
    dd 0xf4000101, 0xf8000038    ; 00188: s_load_b32 s4, s[2:3], 0x38
    dd 0xf4000281, 0xf8000050    ; 00190: s_load_b32 s10, s[2:3], 0x50
    dd 0xf4002001, 0xf8000000    ; 00198: s_load_b64 s[0:1], s[2:3], 0x0
    dd 0xf4004401, 0xf8000040    ; 001a0: s_load_b128 s[16:19], s[2:3], 0x40
    dd 0xbfc70000    ; 001a8: s_wait_kmcnt 0x0
    dd 0x810bc104    ; 001ac: s_add_co_i32 s11, s4, -1
    dd 0xbf8704b9    ; 001b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x850d820b    ; 001b4: s_lshr_b32 s13, s11, 2
    dd 0xbf06800a    ; 001b8: s_cmp_eq_u32 s10, 0
    dd 0x980c80c1    ; 001bc: s_cselect_b32 s12, -1, 0
    dd 0x8b6a0c7e    ; 001c0: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbfa4001e    ; 001c4: s_cbranch_vccnz 30
    dd 0xd6350002, 0x00382301    ; 001c8: v_mad_u32 v2, v1, s17, s14
    dd 0xbf870121    ; 001d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 001d4: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a11    ; 001dc: v_lshl_add_u32 v2, s17, 5, v2
    dd 0x2608060d    ; 001e4: v_min_u32_e32 v4, s13, v3
    dd 0xbf870112    ; 001e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 001ec: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 001f4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 001fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0d    ; 00200: v_min_u32_e32 v6, s13, v5
    dd 0xd6520004, 0x00010502    ; 00204: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 0020c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 00210: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 00214: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 0021c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00220: s_clause 0x1
    dd 0xee05c07c, 0x0000002e, 0x00000004    ; 00224: global_load_b128 v[46:49], v[4:5], off
    dd 0xee05c07c, 0x0000002a, 0x00000002    ; 00230: global_load_b128 v[42:45], v[2:3], off
    dd 0xbfa00008    ; 0023c: s_branch 8
    dd 0xca100080, 0x2e2e0080    ; 00240: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x30300080    ; 00248: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 0
    dd 0xca100080, 0x2a2a0080    ; 00250: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 00258: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xcf212080, 0x000000c0, 0x41540127    ; 00260: v_dual_mov_b32 v39, 0 :: v_dual_bitop2_b32 v65, 64, v1 bitop3:0x54
    dd 0xca100080, 0x28280080    ; 0026c: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x22220080    ; 00274: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 0027c: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xbf08820a    ; 00284: s_cmp_gt_u32 s10, 2
    dd 0x980980c1    ; 00288: s_cselect_b32 s9, -1, 0
    dd 0xbf0a830a    ; 0028c: s_cmp_lt_u32 s10, 3
    dd 0xbfa2001e    ; 00290: s_cbranch_scc1 30
    dd 0xbf88ff83    ; 00294: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x00382341    ; 00298: v_mad_u32 v2, v65, s17, s14
    dd 0xbf870121    ; 002a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 002a4: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a11    ; 002ac: v_lshl_add_u32 v2, s17, 5, v2
    dd 0x2608060d    ; 002b4: v_min_u32_e32 v4, s13, v3
    dd 0xbf870112    ; 002b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 002bc: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 002c4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 002cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0d    ; 002d0: v_min_u32_e32 v6, s13, v5
    dd 0xd6520004, 0x00010502    ; 002d4: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 002dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 002e0: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 002e4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 002ec: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 002f0: s_clause 0x1
    dd 0xee05c07c, 0x00000026, 0x00000004    ; 002f4: global_load_b128 v[38:41], v[4:5], off
    dd 0xee05c07c, 0x00000022, 0x00000002    ; 00300: global_load_b128 v[34:37], v[2:3], off
    dd 0xbe8500ff, 0x00000080    ; 0030c: s_mov_b32 s5, 0x80
    dd 0xbf870009    ; 00314: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x40540116    ; 00318: v_dual_mov_b32 v22, 0 :: v_dual_bitop2_b32 v64, s5, v1 bitop3:0x54
    dd 0xbf08840a    ; 00324: s_cmp_gt_u32 s10, 4
    dd 0x980880c1    ; 00328: s_cselect_b32 s8, -1, 0
    dd 0xbf0a850a    ; 0032c: s_cmp_lt_u32 s10, 5
    dd 0xbfa2001f    ; 00330: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 00334: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x00382340    ; 00338: v_mad_u32 v2, v64, s17, s14
    dd 0xbf870121    ; 00340: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 00344: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a11    ; 0034c: v_lshl_add_u32 v2, s17, 5, v2
    dd 0x2608060d    ; 00354: v_min_u32_e32 v4, s13, v3
    dd 0xbf870112    ; 00358: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 0035c: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 00364: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 0036c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0d    ; 00370: v_min_u32_e32 v6, s13, v5
    dd 0xd6520004, 0x00010502    ; 00374: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 0037c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 00380: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 00384: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 0038c: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 00390: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x00000004    ; 00394: global_load_b128 v[30:33], v[4:5], off
    dd 0xee05c07c, 0x0000001a, 0x00000002    ; 003a0: global_load_b128 v[26:29], v[2:3], off
    dd 0xbfa00008    ; 003ac: s_branch 8
    dd 0xca100080, 0x1e1e0080    ; 003b0: v_dual_mov_b32 v30, 0 :: v_dual_mov_b32 v31, 0
    dd 0xca100080, 0x20200080    ; 003b8: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xca100080, 0x1a1a0080    ; 003c0: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x1c1c0080    ; 003c8: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xbe8500ff, 0x000000c0    ; 003d0: s_mov_b32 s5, 0xc0
    dd 0xbf870009    ; 003d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x3f540117    ; 003dc: v_dual_mov_b32 v23, 0 :: v_dual_bitop2_b32 v63, s5, v1 bitop3:0x54
    dd 0xca100080, 0x18180080    ; 003e8: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v25, 0
    dd 0xca100080, 0x12120080    ; 003f0: v_dual_mov_b32 v18, 0 :: v_dual_mov_b32 v19, 0
    dd 0xca100080, 0x14140080    ; 003f8: v_dual_mov_b32 v20, 0 :: v_dual_mov_b32 v21, 0
    dd 0xbf08860a    ; 00400: s_cmp_gt_u32 s10, 6
    dd 0x980780c1    ; 00404: s_cselect_b32 s7, -1, 0
    dd 0xbf0a870a    ; 00408: s_cmp_lt_u32 s10, 7
    dd 0xbfa2001e    ; 0040c: s_cbranch_scc1 30
    dd 0xbf88ff83    ; 00410: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x0038233f    ; 00414: v_mad_u32 v2, v63, s17, s14
    dd 0xbf870121    ; 0041c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 00420: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a11    ; 00428: v_lshl_add_u32 v2, s17, 5, v2
    dd 0x2608060d    ; 00430: v_min_u32_e32 v4, s13, v3
    dd 0xbf870112    ; 00434: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 00438: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 00440: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 00448: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0a0d    ; 0044c: v_min_u32_e32 v6, s13, v5
    dd 0xd6520004, 0x00010502    ; 00450: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00458: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 0045c: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 00460: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00468: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0046c: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x00000004    ; 00470: global_load_b128 v[22:25], v[4:5], off
    dd 0xee05c07c, 0x00000012, 0x00000002    ; 0047c: global_load_b128 v[18:21], v[2:3], off
    dd 0xbe8500ff, 0x00000100    ; 00488: s_mov_b32 s5, 0x100
    dd 0xbf870009    ; 00490: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x3e540106    ; 00494: v_dual_mov_b32 v6, 0 :: v_dual_bitop2_b32 v62, s5, v1 bitop3:0x54
    dd 0xbf08880a    ; 004a0: s_cmp_gt_u32 s10, 8
    dd 0x980680c1    ; 004a4: s_cselect_b32 s6, -1, 0
    dd 0xbf0a890a    ; 004a8: s_cmp_lt_u32 s10, 9
    dd 0xbfa2001f    ; 004ac: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 004b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6350002, 0x0038233e    ; 004b4: v_mad_u32 v2, v62, s17, s14
    dd 0xbf870121    ; 004bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 004c0: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a11    ; 004c8: v_lshl_add_u32 v2, s17, 5, v2
    dd 0x2608060d    ; 004d0: v_min_u32_e32 v4, s13, v3
    dd 0xbf870112    ; 004d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 004d8: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 004e0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 004e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260e0a0d    ; 004ec: v_min_u32_e32 v7, s13, v5
    dd 0xd6520004, 0x00010502    ; 004f0: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 004f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040e82    ; 004fc: v_lshlrev_b32_e32 v2, 2, v7
    dd 0xd6520002, 0x00010502    ; 00500: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 00508: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0050c: s_clause 0x1
    dd 0xee05c07c, 0x0000000e, 0x00000004    ; 00510: global_load_b128 v[14:17], v[4:5], off
    dd 0xee05c07c, 0x0000000a, 0x00000002    ; 0051c: global_load_b128 v[10:13], v[2:3], off
    dd 0xbfa00008    ; 00528: s_branch 8
    dd 0xca100080, 0x0e0e0080    ; 0052c: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10100080    ; 00534: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x0a0a0080    ; 0053c: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 00544: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xbe8500ff, 0x00000140    ; 0054c: s_mov_b32 s5, 0x140
    dd 0xbf870009    ; 00554: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x3d540107    ; 00558: v_dual_mov_b32 v7, 0 :: v_dual_bitop2_b32 v61, s5, v1 bitop3:0x54
    dd 0xca100080, 0x08080080    ; 00564: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xbf88ff83    ; 0056c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02020080    ; 00570: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xca100080, 0x04040080    ; 00578: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xbf088a0a    ; 00580: s_cmp_gt_u32 s10, 10
    dd 0x980580c1    ; 00584: s_cselect_b32 s5, -1, 0
    dd 0xbf0a8b0a    ; 00588: s_cmp_lt_u32 s10, 11
    dd 0xbfa2001d    ; 0058c: s_cbranch_scc1 29
    dd 0xd6350002, 0x0038233d    ; 00590: v_mad_u32 v2, v61, s17, s14
    dd 0xbf870121    ; 00598: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560003, 0x04c90702    ; 0059c: v_lshl_or_b32 v3, v2, 3, v50
    dd 0xd6460002, 0x04090a11    ; 005a4: v_lshl_add_u32 v2, s17, 5, v2
    dd 0x2608060d    ; 005ac: v_min_u32_e32 v4, s13, v3
    dd 0xbf870112    ; 005b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560005, 0x04c90702    ; 005b4: v_lshl_or_b32 v5, v2, 3, v50
    dd 0xca220080, 0x03020882    ; 005bc: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0xbf870112    ; 005c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080a0d    ; 005c8: v_min_u32_e32 v4, s13, v5
    dd 0xd6520032, 0x00010502    ; 005cc: v_lshl_add_u64 v[50:51], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 005d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040882    ; 005d8: v_lshlrev_b32_e32 v2, 2, v4
    dd 0xd6520034, 0x00010502    ; 005dc: v_lshl_add_u64 v[52:53], v[2:3], 2, s[0:1]
    dd 0xbf880f9f    ; 005e4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 005e8: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00000032    ; 005ec: global_load_b128 v[6:9], v[50:51], off
    dd 0xee05c07c, 0x00000002, 0x00000034    ; 005f8: global_load_b128 v[2:5], v[52:53], off
    dd 0xd44a0000, 0x02020080    ; 00604: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbfc50000    ; 0060c: s_wait_xcnt 0x0
    dd 0xbe812000    ; 00610: s_and_saveexec_b32 s1, s0
    dd 0xbf88ff87    ; 00614: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e640280    ; 00618: v_mov_b32_e32 v50, 0
    dd 0xbf880f9f    ; 0061c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340020, 0x00003232    ; 00620: ds_store_b32 v50, v50 offset:32
    dd 0x8c7e017e    ; 00628: s_or_b32 exec_lo, exec_lo, s1
    dd 0xf4004501, 0xf8000028    ; 0062c: s_load_b128 s[20:23], s[2:3], 0x28
    dd 0xbf88ff83    ; 00634: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448082, 0x00000080, 0x34000044    ; 00638: v_dual_lshlrev_b32 v68, 2, v0 :: v_dual_mov_b32 v52, 0
    dd 0xbf0d8010    ; 00644: s_bitcmp1_b32 s16, 0
    dd 0xbf880f9f    ; 00648: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341030, 0x00003444    ; 0064c: ds_store_b32 v68, v52 offset:4144
    dd 0xd8341434, 0x00003444    ; 00654: ds_store_b32 v68, v52 offset:5172
    dd 0xd8341838, 0x00003444    ; 0065c: ds_store_b32 v68, v52 offset:6200
    dd 0xd8341c3c, 0x00003444    ; 00664: ds_store_b32 v68, v52 offset:7228
    dd 0xd8342040, 0x00003444    ; 0066c: ds_store_b32 v68, v52 offset:8256
    dd 0xd8342444, 0x00003444    ; 00674: ds_store_b32 v68, v52 offset:9284
    dd 0xd8342848, 0x00003444    ; 0067c: ds_store_b32 v68, v52 offset:10312
    dd 0xd8342c4c, 0x00003444    ; 00684: ds_store_b32 v68, v52 offset:11340
    dd 0xd8343050, 0x00003444    ; 0068c: ds_store_b32 v68, v52 offset:12368
    dd 0xd8343454, 0x00003444    ; 00694: ds_store_b32 v68, v52 offset:13396
    dd 0xd8343858, 0x00003444    ; 0069c: ds_store_b32 v68, v52 offset:14424
    dd 0xd8343c5c, 0x00003444    ; 006a4: ds_store_b32 v68, v52 offset:15452
    dd 0xd8344060, 0x00003444    ; 006ac: ds_store_b32 v68, v52 offset:16480
    dd 0xd8344464, 0x00003444    ; 006b4: ds_store_b32 v68, v52 offset:17508
    dd 0xd8344868, 0x00003444    ; 006bc: ds_store_b32 v68, v52 offset:18536
    dd 0xd8344c6c, 0x00003444    ; 006c4: ds_store_b32 v68, v52 offset:19564
    dd 0x3678889c    ; 006cc: v_and_b32_e32 v60, 28, v68
    dd 0xbfc50000    ; 006d0: s_wait_xcnt 0x0
    dd 0x9803c10b    ; 006d4: s_cselect_b32 s3, s11, -1
    dd 0x8b6a0c7e    ; 006d8: s_and_b32 vcc_lo, exec_lo, s12
    dd 0xbfc60000    ; 006dc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 006e0: s_barrier_signal -1
    dd 0xbf94ffff    ; 006e4: s_barrier_wait 0xffff
    dd 0xbfa414c5    ; 006e8: s_cbranch_vccnz 5317
    dd 0xbfc00001    ; 006ec: s_wait_loadcnt 0x1
    dd 0x36645cff, 0x7fffffff    ; 006f0: v_and_b32_e32 v50, 0x7fffffff, v46
    dd 0xd6350033, 0x00382301    ; 006f8: v_mad_u32 v51, v1, s17, s14
    dd 0xbfc00000    ; 00700: s_wait_loadcnt 0x0
    dd 0x367456ff, 0x7fffffff    ; 00704: v_and_b32_e32 v58, 0x7fffffff, v43
    dd 0x36845aff, 0x7fffffff    ; 0070c: v_and_b32_e32 v66, 0x7fffffff, v45
    dd 0x7c9a6480    ; 00714: v_cmp_ne_u32_e32 vcc_lo, 0, v50
    dd 0xbf88ff83    ; 00718: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36685eff, 0x7fffffff    ; 0071c: v_and_b32_e32 v52, 0x7fffffff, v47
    dd 0xd6560032, 0x04f10b33    ; 00724: v_lshl_or_b32 v50, v51, 5, v60
    dd 0x025c5c80    ; 0072c: v_cndmask_b32_e32 v46, 0, v46, vcc_lo
    dd 0xbf870223    ; 00730: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x7c9a6880    ; 00734: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xd6460033, 0x04cd0a11    ; 00738: v_lshl_add_u32 v51, s17, 5, v51
    dd 0xcf252080, 0x6a2f0082, 0x3854322f    ; 00740: v_dual_cndmask_b32 v47, 0, v47, vcc_lo :: v_dual_bitop2_b32 v56, 2, v50 bitop3:0x54
    dd 0xbf870194    ; 0074c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c825cc1    ; 00750: v_cmp_lt_i32_e32 vcc_lo, -1, v46
    dd 0xd6560033, 0x04f10b33    ; 00754: v_lshl_or_b32 v51, v51, 5, v60
    dd 0xd5010034, 0x01a9fec1, 0x80000000    ; 0075c: v_cndmask_b32_e64 v52, -1, 0x80000000, vcc_lo
    dd 0xbf870194    ; 00768: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c825ec1    ; 0076c: v_cmp_lt_i32_e32 vcc_lo, -1, v47
    dd 0x38866681    ; 00770: v_or_b32_e32 v67, 1, v51
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00774: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c946403    ; 00780: v_cmp_eq_u32_e32 vcc_lo, s3, v50
    dd 0xbf8700a2    ; 00784: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a5e5f35    ; 00788: v_xor_b32_e32 v47, v53, v47
    dd 0x366a60ff, 0x7fffffff    ; 0078c: v_and_b32_e32 v53, 0x7fffffff, v48
    dd 0xd44d0002, 0x02026a80    ; 00794: v_cmp_ne_u32_e64 s2, 0, v53
    dd 0x3a5c5d34    ; 0079c: v_xor_b32_e32 v46, v52, v46
    dd 0xbf870112    ; 007a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x02300081, 0x34543230    ; 007a4: v_dual_cndmask_b32 v48, 0, v48, s2 :: v_dual_bitop2_b32 v52, 1, v50 bitop3:0x54
    dd 0xd501002e, 0x01a9ff2e, 0xff800000    ; 007b0: v_cndmask_b32_e64 v46, v46, 0xff800000, vcc_lo
    dd 0xd44c0002, 0x02026404    ; 007bc: v_cmp_gt_u32_e64 s2, s4, v50
    dd 0xbf8701a3    ; 007c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02026803    ; 007c8: v_cmp_eq_u32_e64 s1, s3, v52
    dd 0x38646483    ; 007d0: v_or_b32_e32 v50, 3, v50
    dd 0xd501002e, 0x000a5c80    ; 007d4: v_cndmask_b32_e64 v46, 0, v46, s2
    dd 0xd44c0002, 0x02026804    ; 007dc: v_cmp_gt_u32_e64 s2, s4, v52
    dd 0x366862ff, 0x7fffffff    ; 007e4: v_and_b32_e32 v52, 0x7fffffff, v49
    dd 0xd501002f, 0x0005ff2f, 0xff800000    ; 007ec: v_cndmask_b32_e64 v47, v47, 0xff800000, s1
    dd 0xbf870194    ; 007f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010036, 0x01a9012e    ; 007fc: v_cndmask_b32_e64 v54, v46, 0, vcc_lo
    dd 0x7c9a6880    ; 00804: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xbf8704b3    ; 00808: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd501002f, 0x000a5e80    ; 0080c: v_cndmask_b32_e64 v47, 0, v47, s2
    dd 0xd4410002, 0x020260c1    ; 00814: v_cmp_lt_i32_e64 s2, -1, v48
    dd 0xbe8b00ff, 0x7fffffff    ; 0081c: s_mov_b32 s11, 0x7fffffff
    dd 0xcf252080, 0x6a31000b, 0x34402a31    ; 00824: v_dual_cndmask_b32 v49, 0, v49, vcc_lo :: v_dual_bitop2_b32 v52, s11, v42 bitop3:0x40
    dd 0xd5010037, 0x0005012f    ; 00830: v_cndmask_b32_e64 v55, v47, 0, s1
    dd 0xd5010035, 0x0009fec1, 0x80000000    ; 00838: v_cndmask_b32_e64 v53, -1, 0x80000000, s2
    dd 0xbf870193    ; 00844: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c8262c1    ; 00848: v_cmp_lt_i32_e32 vcc_lo, -1, v49
    dd 0x28726f36    ; 0084c: v_max_u32_e32 v57, v54, v55
    dd 0xbf870133    ; 00850: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a606135    ; 00854: v_xor_b32_e32 v48, v53, v48
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00858: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a6880    ; 00864: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xcf252080, 0x6a2a0135, 0x3114312a    ; 00868: v_dual_cndmask_b32 v42, 0, v42, vcc_lo :: v_dual_bitop2_b32 v49, v53, v49 bitop3:0x14
    dd 0x7c947003    ; 00874: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0xbf870122    ; 00878: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x020254c1    ; 0087c: v_cmp_lt_i32_e64 s1, -1, v42
    dd 0xd5010030, 0x01a9ff30, 0xff800000    ; 00884: v_cndmask_b32_e64 v48, v48, 0xff800000, vcc_lo
    dd 0xd5010034, 0x0005fec1, 0x80000000    ; 00890: v_cndmask_b32_e64 v52, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02027004    ; 0089c: v_cmp_gt_u32_e64 s1, s4, v56
    dd 0xbf870121    ; 008a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x01300134, 0x2a142a30    ; 008a8: v_dual_cndmask_b32 v48, 0, v48, s1 :: v_dual_bitop2_b32 v42, v52, v42 bitop3:0x14
    dd 0xd44a0001, 0x02026403    ; 008b4: v_cmp_eq_u32_e64 s1, s3, v50
    dd 0xd5010034, 0x01a90130    ; 008bc: v_cndmask_b32_e64 v52, v48, 0, vcc_lo
    dd 0xbf870232    ; 008c4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd5010031, 0x0005ff31, 0xff800000    ; 008c8: v_cndmask_b32_e64 v49, v49, 0xff800000, s1
    dd 0x7c986404    ; 008d4: v_cmp_gt_u32_e32 vcc_lo, s4, v50
    dd 0x26646f36    ; 008d8: v_min_u32_e32 v50, v54, v55
    dd 0x286a6939    ; 008dc: v_max_u32_e32 v53, v57, v52
    dd 0xd6210036, 0x04d26f36    ; 008e0: v_med3_u32 v54, v54, v55, v52
    dd 0x02626280    ; 008e8: v_cndmask_b32_e32 v49, 0, v49, vcc_lo
    dd 0x7c946603    ; 008ec: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf8701b2    ; 008f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010038, 0x00050131    ; 008f4: v_cndmask_b32_e64 v56, v49, 0, s1
    dd 0xd501002a, 0x01a9ff2a, 0xff800000    ; 008fc: v_cndmask_b32_e64 v42, v42, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026604    ; 00908: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x266e7135    ; 00910: v_min_u32_e32 v55, v53, v56
    dd 0x286a7135    ; 00914: v_max_u32_e32 v53, v53, v56
    dd 0xbf870193    ; 00918: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501002a, 0x00065480    ; 0091c: v_cndmask_b32_e64 v42, 0, v42, s1
    dd 0x286c6f36    ; 00924: v_max_u32_e32 v54, v54, v55
    dd 0xbf8701b2    ; 00928: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010038, 0x01a9012a    ; 0092c: v_cndmask_b32_e64 v56, v42, 0, vcc_lo
    dd 0x7c9a7480    ; 00934: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x367458ff, 0x7fffffff    ; 00938: v_and_b32_e32 v58, 0x7fffffff, v44
    dd 0x28767135    ; 00940: v_max_u32_e32 v59, v53, v56
    dd 0x02565680    ; 00944: v_cndmask_b32_e32 v43, 0, v43, vcc_lo
    dd 0x266a7135    ; 00948: v_min_u32_e32 v53, v53, v56
    dd 0xbf870232    ; 0094c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c8256c1    ; 00950: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 00954: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 00960: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746b36    ; 00964: v_max_u32_e32 v58, v54, v53
    dd 0xbf870093    ; 00968: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a2c0138, 0x2b142b2c    ; 0096c: v_dual_cndmask_b32 v44, 0, v44, vcc_lo :: v_dual_bitop2_b32 v43, v56, v43 bitop3:0x14
    dd 0x7c8258c1    ; 00978: v_cmp_lt_i32_e32 vcc_lo, -1, v44
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 0097c: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 00988: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846682    ; 0098c: v_or_b32_e32 v66, 2, v51
    dd 0x38666683    ; 00990: v_or_b32_e32 v51, 3, v51
    dd 0xbf870124    ; 00994: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a2d0138, 0x2c142c2d    ; 00998: v_dual_cndmask_b32 v45, 0, v45, vcc_lo :: v_dual_bitop2_b32 v44, v56, v44 bitop3:0x14
    dd 0x7c948603    ; 009a4: v_cmp_eq_u32_e32 vcc_lo, s3, v67
    dd 0xd4410001, 0x02025ac1    ; 009a8: v_cmp_lt_i32_e64 s1, -1, v45
    dd 0xd501002b, 0x01a9ff2b, 0xff800000    ; 009b0: v_cndmask_b32_e64 v43, v43, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 009bc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010038, 0x0005fec1, 0x80000000    ; 009c0: v_cndmask_b32_e64 v56, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028604    ; 009cc: v_cmp_gt_u32_e64 s1, s4, v67
    dd 0xcf252080, 0x012b0138, 0x2d142d2b    ; 009d4: v_dual_cndmask_b32 v43, 0, v43, s1 :: v_dual_bitop2_b32 v45, v56, v45 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 009e0: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xbf870112    ; 009e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010038, 0x01a9012b    ; 009ec: v_cndmask_b32_e64 v56, v43, 0, vcc_lo
    dd 0xd501002c, 0x0005ff2c, 0xff800000    ; 009f4: v_cndmask_b32_e64 v44, v44, 0xff800000, s1
    dd 0x7c988404    ; 00a00: v_cmp_gt_u32_e32 vcc_lo, s4, v66
    dd 0xbf870223    ; 00a04: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x2884713b    ; 00a08: v_max_u32_e32 v66, v59, v56
    dd 0x2670713b    ; 00a0c: v_min_u32_e32 v56, v59, v56
    dd 0x02585880    ; 00a10: v_cndmask_b32_e32 v44, 0, v44, vcc_lo
    dd 0x7c946603    ; 00a14: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870002    ; 00a18: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd501003b, 0x0005012c    ; 00a1c: v_cndmask_b32_e64 v59, v44, 0, s1
    dd 0xd501002d, 0x01a9ff2d, 0xff800000    ; 00a24: v_cndmask_b32_e64 v45, v45, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026604    ; 00a30: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x26666939    ; 00a38: v_min_u32_e32 v51, v57, v52
    dd 0x2868713a    ; 00a3c: v_max_u32_e32 v52, v58, v56
    dd 0x28727742    ; 00a40: v_max_u32_e32 v57, v66, v59
    dd 0x26767742    ; 00a44: v_min_u32_e32 v59, v66, v59
    dd 0xd501002d, 0x00065a80    ; 00a48: v_cndmask_b32_e64 v45, 0, v45, s1
    dd 0xd6210032, 0x04de6732    ; 00a50: v_med3_u32 v50, v50, v51, v55
    dd 0x26666b36    ; 00a58: v_min_u32_e32 v51, v54, v53
    dd 0x266a713a    ; 00a5c: v_min_u32_e32 v53, v58, v56
    dd 0x286c7734    ; 00a60: v_max_u32_e32 v54, v52, v59
    dd 0xd5010042, 0x01a9012d    ; 00a64: v_cndmask_b32_e64 v66, v45, 0, vcc_lo
    dd 0xbf8701a3    ; 00a6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d66732    ; 00a70: v_max3_u32 v50, v50, v51, v53
    dd 0x266a7734    ; 00a78: v_min_u32_e32 v53, v52, v59
    dd 0x266e8539    ; 00a7c: v_min_u32_e32 v55, v57, v66
    dd 0x28688539    ; 00a80: v_max_u32_e32 v52, v57, v66
    dd 0xbf870122    ; 00a84: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26706f36    ; 00a88: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 00a8c: v_max_u32_e32 v51, v54, v55
    dd 0xd61e0032, 0x04e26b32    ; 00a90: v_max3_u32 v50, v50, v53, v56
    dd 0x8b017e09    ; 00a98: s_and_b32 s1, s9, exec_lo
    dd 0xbfa100f3    ; 00a9c: s_cbranch_scc0 243
    dd 0xbfc00001    ; 00aa0: s_wait_loadcnt 0x1
    dd 0x366a4cff, 0x7fffffff    ; 00aa4: v_and_b32_e32 v53, 0x7fffffff, v38
    dd 0xd6350037, 0x00382341    ; 00aac: v_mad_u32 v55, v65, s17, s14
    dd 0xbf8704a2    ; 00ab4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 00ab8: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 00abc: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a260001, 0x36402726    ; 00ac4: v_dual_cndmask_b32 v38, 0, v38, vcc_lo :: v_dual_bitop2_b32 v54, s1, v39 bitop3:0x40
    dd 0xbf870211    ; 00ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 00ad4: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 00ad8: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x024e4e80    ; 00ae0: v_cndmask_b32_e32 v39, 0, v39, vcc_lo
    dd 0xbf870194    ; 00ae4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c824cc1    ; 00ae8: v_cmp_lt_i32_e32 vcc_lo, -1, v38
    dd 0x38746c81    ; 00aec: v_or_b32_e32 v58, 1, v54
    dd 0xd44c0002, 0x02026c04    ; 00af0: v_cmp_gt_u32_e64 s2, s4, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00af8: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c824ec1    ; 00b04: v_cmp_lt_i32_e32 vcc_lo, -1, v39
    dd 0xbf870194    ; 00b08: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02027403    ; 00b0c: v_cmp_eq_u32_e64 s1, s3, v58
    dd 0x3a4c4d35    ; 00b14: v_xor_b32_e32 v38, v53, v38
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 00b18: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 00b24: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf870212    ; 00b28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a4e4f38    ; 00b2c: v_xor_b32_e32 v39, v56, v39
    dd 0xd5010026, 0x01a9ff26, 0xff800000    ; 00b30: v_cndmask_b32_e64 v38, v38, 0xff800000, vcc_lo
    dd 0x367250ff, 0x7fffffff    ; 00b3c: v_and_b32_e32 v57, 0x7fffffff, v40
    dd 0xbfc00000    ; 00b44: s_wait_loadcnt 0x0
    dd 0x367044ff, 0x7fffffff    ; 00b48: v_and_b32_e32 v56, 0x7fffffff, v34
    dd 0xd5010027, 0x0005ff27, 0xff800000    ; 00b50: v_cndmask_b32_e64 v39, v39, 0xff800000, s1
    dd 0xd5010026, 0x000a4c80    ; 00b5c: v_cndmask_b32_e64 v38, 0, v38, s2
    dd 0xd44d0002, 0x02027280    ; 00b64: v_cmp_ne_u32_e64 s2, 0, v57
    dd 0xbf870112    ; 00b6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x01a90126    ; 00b70: v_cndmask_b32_e64 v57, v38, 0, vcc_lo
    dd 0xd5010028, 0x000a5080    ; 00b78: v_cndmask_b32_e64 v40, 0, v40, s2
    dd 0xd44c0002, 0x02027404    ; 00b80: v_cmp_gt_u32_e64 s2, s4, v58
    dd 0x366a52ff, 0x7fffffff    ; 00b88: v_and_b32_e32 v53, 0x7fffffff, v41
    dd 0xbf870004    ; 00b90: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26767334    ; 00b94: v_min_u32_e32 v59, v52, v57
    dd 0xbf88ff83    ; 00b98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687334    ; 00b9c: v_max_u32_e32 v52, v52, v57
    dd 0xd5010027, 0x000a4e80    ; 00ba0: v_cndmask_b32_e64 v39, 0, v39, s2
    dd 0x7c9a6a80    ; 00ba8: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28727733    ; 00bac: v_max_u32_e32 v57, v51, v59
    dd 0x26667733    ; 00bb0: v_min_u32_e32 v51, v51, v59
    dd 0xbf8701b4    ; 00bb4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501003a, 0x00050127    ; 00bb8: v_cndmask_b32_e64 v58, v39, 0, s1
    dd 0x02525280    ; 00bc0: v_cndmask_b32_e32 v41, 0, v41, vcc_lo
    dd 0x7c8250c1    ; 00bc4: v_cmp_lt_i32_e32 vcc_lo, -1, v40
    dd 0x26847534    ; 00bc8: v_min_u32_e32 v66, v52, v58
    dd 0x28687534    ; 00bcc: v_max_u32_e32 v52, v52, v58
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00bd0: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a7080    ; 00bdc: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0x38706c82    ; 00be0: v_or_b32_e32 v56, 2, v54
    dd 0x26768539    ; 00be4: v_min_u32_e32 v59, v57, v66
    dd 0x28728539    ; 00be8: v_max_u32_e32 v57, v57, v66
    dd 0xcf252080, 0x6a220135, 0x28142822    ; 00bec: v_dual_cndmask_b32 v34, 0, v34, vcc_lo :: v_dual_bitop2_b32 v40, v53, v40 bitop3:0x14
    dd 0x7c8252c1    ; 00bf8: v_cmp_lt_i32_e32 vcc_lo, -1, v41
    dd 0xd44c0001, 0x02027004    ; 00bfc: v_cmp_gt_u32_e64 s1, s4, v56
    dd 0xd61e0032, 0x04ee6732    ; 00c04: v_max3_u32 v50, v50, v51, v59
    dd 0x38666c83    ; 00c0c: v_or_b32_e32 v51, 3, v54
    dd 0x367448ff, 0x7fffffff    ; 00c10: v_and_b32_e32 v58, 0x7fffffff, v36
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00c18: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c947003    ; 00c24: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0x367046ff, 0x7fffffff    ; 00c28: v_and_b32_e32 v56, 0x7fffffff, v35
    dd 0x36844aff, 0x7fffffff    ; 00c30: v_and_b32_e32 v66, 0x7fffffff, v37
    dd 0xbf870134    ; 00c38: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a525335    ; 00c3c: v_xor_b32_e32 v41, v53, v41
    dd 0xd5010028, 0x01a9ff28, 0xff800000    ; 00c40: v_cndmask_b32_e64 v40, v40, 0xff800000, vcc_lo
    dd 0xd6460035, 0x04dd0a11    ; 00c4c: v_lshl_add_u32 v53, s17, 5, v55
    dd 0xd5010028, 0x00065080    ; 00c54: v_cndmask_b32_e64 v40, 0, v40, s1
    dd 0xd4410001, 0x020244c1    ; 00c5c: v_cmp_lt_i32_e64 s1, -1, v34
    dd 0xbf870193    ; 00c64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6560035, 0x04f10b35    ; 00c68: v_lshl_or_b32 v53, v53, 5, v60
    dd 0xd5010037, 0x01a90128    ; 00c70: v_cndmask_b32_e64 v55, v40, 0, vcc_lo
    dd 0x7c946603    ; 00c78: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870004    ; 00c7c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010036, 0x0005fec1, 0x80000000    ; 00c80: v_cndmask_b32_e64 v54, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026604    ; 00c8c: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x38866a81    ; 00c94: v_or_b32_e32 v67, 1, v53
    dd 0x28666f34    ; 00c98: v_max_u32_e32 v51, v52, v55
    dd 0xd5010029, 0x01a9ff29, 0xff800000    ; 00c9c: v_cndmask_b32_e64 v41, v41, 0xff800000, vcc_lo
    dd 0x3a444536    ; 00ca8: v_xor_b32_e32 v34, v54, v34
    dd 0x266c6f34    ; 00cac: v_min_u32_e32 v54, v52, v55
    dd 0xbf8701a3    ; 00cb0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010029, 0x00065280    ; 00cb4: v_cndmask_b32_e64 v41, 0, v41, s1
    dd 0xd44a0001, 0x02026a03    ; 00cbc: v_cmp_eq_u32_e64 s1, s3, v53
    dd 0x28686d39    ; 00cc4: v_max_u32_e32 v52, v57, v54
    dd 0x266c6d39    ; 00cc8: v_min_u32_e32 v54, v57, v54
    dd 0xbf870214    ; 00ccc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90129    ; 00cd0: v_cndmask_b32_e64 v55, v41, 0, vcc_lo
    dd 0xd5010022, 0x0005ff22, 0xff800000    ; 00cd8: v_cndmask_b32_e64 v34, v34, 0xff800000, s1
    dd 0x7c986a04    ; 00ce4: v_cmp_gt_u32_e32 vcc_lo, s4, v53
    dd 0xbf870223    ; 00ce8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26726f33    ; 00cec: v_min_u32_e32 v57, v51, v55
    dd 0x28666f33    ; 00cf0: v_max_u32_e32 v51, v51, v55
    dd 0x02444480    ; 00cf4: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c9a7080    ; 00cf8: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0xbf870224    ; 00cfc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28707334    ; 00d00: v_max_u32_e32 v56, v52, v57
    dd 0x26687334    ; 00d04: v_min_u32_e32 v52, v52, v57
    dd 0xd5010037, 0x00050122    ; 00d08: v_cndmask_b32_e64 v55, v34, 0, s1
    dd 0x02464680    ; 00d10: v_cndmask_b32_e32 v35, 0, v35, vcc_lo
    dd 0xbf870193    ; 00d14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26d32    ; 00d18: v_max3_u32 v50, v50, v54, v52
    dd 0x28766f33    ; 00d20: v_max_u32_e32 v59, v51, v55
    dd 0xbf8701c3    ; 00d24: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8246c1    ; 00d28: v_cmp_lt_i32_e32 vcc_lo, -1, v35
    dd 0x26666f33    ; 00d2c: v_min_u32_e32 v51, v51, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 00d30: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 00d3c: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746738    ; 00d40: v_max_u32_e32 v58, v56, v51
    dd 0x26666738    ; 00d44: v_min_u32_e32 v51, v56, v51
    dd 0xbf870094    ; 00d48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a240137, 0x23142324    ; 00d4c: v_dual_cndmask_b32 v36, 0, v36, vcc_lo :: v_dual_bitop2_b32 v35, v55, v35 bitop3:0x14
    dd 0x7c8248c1    ; 00d58: v_cmp_lt_i32_e32 vcc_lo, -1, v36
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 00d5c: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 00d68: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846a82    ; 00d6c: v_or_b32_e32 v66, 2, v53
    dd 0x386a6a83    ; 00d70: v_or_b32_e32 v53, 3, v53
    dd 0xbf870124    ; 00d74: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a250137, 0x24142425    ; 00d78: v_dual_cndmask_b32 v37, 0, v37, vcc_lo :: v_dual_bitop2_b32 v36, v55, v36 bitop3:0x14
    dd 0x7c948603    ; 00d84: v_cmp_eq_u32_e32 vcc_lo, s3, v67
    dd 0xd4410001, 0x02024ac1    ; 00d88: v_cmp_lt_i32_e64 s1, -1, v37
    dd 0xd5010023, 0x01a9ff23, 0xff800000    ; 00d90: v_cndmask_b32_e64 v35, v35, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 00d9c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 00da0: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028604    ; 00dac: v_cmp_gt_u32_e64 s1, s4, v67
    dd 0xcf252080, 0x01230137, 0x25142523    ; 00db4: v_dual_cndmask_b32 v35, 0, v35, s1 :: v_dual_bitop2_b32 v37, v55, v37 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 00dc0: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xbf870112    ; 00dc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x01a90123    ; 00dcc: v_cndmask_b32_e64 v55, v35, 0, vcc_lo
    dd 0xd5010024, 0x0005ff24, 0xff800000    ; 00dd4: v_cndmask_b32_e64 v36, v36, 0xff800000, s1
    dd 0x7c988404    ; 00de0: v_cmp_gt_u32_e32 vcc_lo, s4, v66
    dd 0xbf870223    ; 00de4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28846f3b    ; 00de8: v_max_u32_e32 v66, v59, v55
    dd 0x266e6f3b    ; 00dec: v_min_u32_e32 v55, v59, v55
    dd 0x02484880    ; 00df0: v_cndmask_b32_e32 v36, 0, v36, vcc_lo
    dd 0x7c946a03    ; 00df4: v_cmp_eq_u32_e32 vcc_lo, s3, v53
    dd 0xbf870193    ; 00df8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26686f3a    ; 00dfc: v_min_u32_e32 v52, v58, v55
    dd 0xd501003b, 0x00050124    ; 00e00: v_cndmask_b32_e64 v59, v36, 0, s1
    dd 0xd5010025, 0x01a9ff25, 0xff800000    ; 00e08: v_cndmask_b32_e64 v37, v37, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026a04    ; 00e14: v_cmp_gt_u32_e64 s1, s4, v53
    dd 0x286a6f3a    ; 00e1c: v_max_u32_e32 v53, v58, v55
    dd 0xd61e0032, 0x04d26732    ; 00e20: v_max3_u32 v50, v50, v51, v52
    dd 0x28727742    ; 00e28: v_max_u32_e32 v57, v66, v59
    dd 0x26767742    ; 00e2c: v_min_u32_e32 v59, v66, v59
    dd 0xd5010025, 0x00064a80    ; 00e30: v_cndmask_b32_e64 v37, 0, v37, s1
    dd 0xbf870112    ; 00e38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x286c7735    ; 00e3c: v_max_u32_e32 v54, v53, v59
    dd 0xd5010042, 0x01a90125    ; 00e40: v_cndmask_b32_e64 v66, v37, 0, vcc_lo
    dd 0x266a7735    ; 00e48: v_min_u32_e32 v53, v53, v59
    dd 0xbf870122    ; 00e4c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x266e8539    ; 00e50: v_min_u32_e32 v55, v57, v66
    dd 0x28688539    ; 00e54: v_max_u32_e32 v52, v57, v66
    dd 0x26706f36    ; 00e58: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 00e5c: v_max_u32_e32 v51, v54, v55
    dd 0xbf870002    ; 00e60: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e0032, 0x04e26b32    ; 00e64: v_max3_u32 v50, v50, v53, v56
    dd 0x388602ff, 0x000000a0    ; 00e6c: v_or_b32_e32 v67, 0xa0, v1
    dd 0x8b017e08    ; 00e74: s_and_b32 s1, s8, exec_lo
    dd 0xbfa101ed    ; 00e78: s_cbranch_scc0 493
    dd 0xbfc00001    ; 00e7c: s_wait_loadcnt 0x1
    dd 0x366a3cff, 0x7fffffff    ; 00e80: v_and_b32_e32 v53, 0x7fffffff, v30
    dd 0xd6350037, 0x00382340    ; 00e88: v_mad_u32 v55, v64, s17, s14
    dd 0xbfc00000    ; 00e90: s_wait_loadcnt 0x0
    dd 0x36843aff, 0x7fffffff    ; 00e94: v_and_b32_e32 v66, 0x7fffffff, v29
    dd 0xbf8704a3    ; 00e9c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 00ea0: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 00ea4: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a1e0001, 0x36401f1e    ; 00eac: v_dual_cndmask_b32 v30, 0, v30, vcc_lo :: v_dual_bitop2_b32 v54, s1, v31 bitop3:0x40
    dd 0xbf870231    ; 00eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 00ebc: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 00ec0: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x023e3e80    ; 00ec8: v_cndmask_b32_e32 v31, 0, v31, vcc_lo
    dd 0x7c823cc1    ; 00ecc: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xbf870243    ; 00ed0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38726c81    ; 00ed4: v_or_b32_e32 v57, 1, v54
    dd 0xd44c0002, 0x02026c04    ; 00ed8: v_cmp_gt_u32_e64 s2, s4, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00ee0: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c823ec1    ; 00eec: v_cmp_lt_i32_e32 vcc_lo, -1, v31
    dd 0xd44a0001, 0x02027203    ; 00ef0: v_cmp_eq_u32_e64 s1, s3, v57
    dd 0xbf870133    ; 00ef8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a3c3d35    ; 00efc: v_xor_b32_e32 v30, v53, v30
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 00f00: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 00f0c: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0x3a3e3f37    ; 00f10: v_xor_b32_e32 v31, v55, v31
    dd 0xbf870234    ; 00f14: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd501001e, 0x01a9ff1e, 0xff800000    ; 00f18: v_cndmask_b32_e64 v30, v30, 0xff800000, vcc_lo
    dd 0x367040ff, 0x7fffffff    ; 00f24: v_and_b32_e32 v56, 0x7fffffff, v32
    dd 0x366e34ff, 0x7fffffff    ; 00f2c: v_and_b32_e32 v55, 0x7fffffff, v26
    dd 0xd501001f, 0x0005ff1f, 0xff800000    ; 00f34: v_cndmask_b32_e64 v31, v31, 0xff800000, s1
    dd 0xbf870214    ; 00f40: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501001e, 0x000a3c80    ; 00f44: v_cndmask_b32_e64 v30, 0, v30, s2
    dd 0xd44d0002, 0x02027080    ; 00f4c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xbf870112    ; 00f54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010038, 0x01a9011e    ; 00f58: v_cndmask_b32_e64 v56, v30, 0, vcc_lo
    dd 0xd5010020, 0x000a4080    ; 00f60: v_cndmask_b32_e64 v32, 0, v32, s2
    dd 0xd44c0002, 0x02027204    ; 00f68: v_cmp_gt_u32_e64 s2, s4, v57
    dd 0x366a42ff, 0x7fffffff    ; 00f70: v_and_b32_e32 v53, 0x7fffffff, v33
    dd 0xbf870004    ; 00f78: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26747134    ; 00f7c: v_min_u32_e32 v58, v52, v56
    dd 0xbf88ff83    ; 00f80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687134    ; 00f84: v_max_u32_e32 v52, v52, v56
    dd 0xd501001f, 0x000a3e80    ; 00f88: v_cndmask_b32_e64 v31, 0, v31, s2
    dd 0x7c9a6a80    ; 00f90: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28707533    ; 00f94: v_max_u32_e32 v56, v51, v58
    dd 0x26667533    ; 00f98: v_min_u32_e32 v51, v51, v58
    dd 0xbf8701b4    ; 00f9c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010039, 0x0005011f    ; 00fa0: v_cndmask_b32_e64 v57, v31, 0, s1
    dd 0x02424280    ; 00fa8: v_cndmask_b32_e32 v33, 0, v33, vcc_lo
    dd 0x7c8240c1    ; 00fac: v_cmp_lt_i32_e32 vcc_lo, -1, v32
    dd 0x26767334    ; 00fb0: v_min_u32_e32 v59, v52, v57
    dd 0x28687334    ; 00fb4: v_max_u32_e32 v52, v52, v57
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 00fb8: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a6e80    ; 00fc4: v_cmp_ne_u32_e32 vcc_lo, 0, v55
    dd 0x386e6c82    ; 00fc8: v_or_b32_e32 v55, 2, v54
    dd 0x26747738    ; 00fcc: v_min_u32_e32 v58, v56, v59
    dd 0x386c6c83    ; 00fd0: v_or_b32_e32 v54, 3, v54
    dd 0xcf252080, 0x6a1a0135, 0x2014201a    ; 00fd4: v_dual_cndmask_b32 v26, 0, v26, vcc_lo :: v_dual_bitop2_b32 v32, v53, v32 bitop3:0x14
    dd 0x7c8242c1    ; 00fe0: v_cmp_lt_i32_e32 vcc_lo, -1, v33
    dd 0xd44c0001, 0x02026e04    ; 00fe4: v_cmp_gt_u32_e64 s1, s4, v55
    dd 0xd61e0032, 0x04ea6732    ; 00fec: v_max3_u32 v50, v50, v51, v58
    dd 0xd6350033, 0x00382343    ; 00ff4: v_mad_u32 v51, v67, s17, s14
    dd 0x367236ff, 0x7fffffff    ; 00ffc: v_and_b32_e32 v57, 0x7fffffff, v27
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01004: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c946e03    ; 01010: v_cmp_eq_u32_e32 vcc_lo, s3, v55
    dd 0x28707738    ; 01014: v_max_u32_e32 v56, v56, v59
    dd 0x367438ff, 0x7fffffff    ; 01018: v_and_b32_e32 v58, 0x7fffffff, v28
    dd 0xbf870134    ; 01020: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a424335    ; 01024: v_xor_b32_e32 v33, v53, v33
    dd 0xd5010020, 0x01a9ff20, 0xff800000    ; 01028: v_cndmask_b32_e64 v32, v32, 0xff800000, vcc_lo
    dd 0xd6560033, 0x04f10b33    ; 01034: v_lshl_or_b32 v51, v51, 5, v60
    dd 0xd5010020, 0x00064080    ; 0103c: v_cndmask_b32_e64 v32, 0, v32, s1
    dd 0xd4410001, 0x020234c1    ; 01044: v_cmp_lt_i32_e64 s1, -1, v26
    dd 0xbf870193    ; 0104c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x388a6681    ; 01050: v_or_b32_e32 v69, 1, v51
    dd 0xd5010037, 0x01a90120    ; 01054: v_cndmask_b32_e64 v55, v32, 0, vcc_lo
    dd 0x7c946c03    ; 0105c: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf8701b4    ; 01060: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010035, 0x0005fec1, 0x80000000    ; 01064: v_cndmask_b32_e64 v53, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026c04    ; 01070: v_cmp_gt_u32_e64 s1, s4, v54
    dd 0xd5010021, 0x01a9ff21, 0xff800000    ; 01078: v_cndmask_b32_e64 v33, v33, 0xff800000, vcc_lo
    dd 0x3a343535    ; 01084: v_xor_b32_e32 v26, v53, v26
    dd 0x266a6f34    ; 01088: v_min_u32_e32 v53, v52, v55
    dd 0x28686f34    ; 0108c: v_max_u32_e32 v52, v52, v55
    dd 0xbf870224    ; 01090: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010021, 0x00064280    ; 01094: v_cndmask_b32_e64 v33, 0, v33, s1
    dd 0xd44a0001, 0x02026603    ; 0109c: v_cmp_eq_u32_e64 s1, s3, v51
    dd 0x286c6b38    ; 010a4: v_max_u32_e32 v54, v56, v53
    dd 0x266a6b38    ; 010a8: v_min_u32_e32 v53, v56, v53
    dd 0xbf870214    ; 010ac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90121    ; 010b0: v_cndmask_b32_e64 v55, v33, 0, vcc_lo
    dd 0xd501001a, 0x0005ff1a, 0xff800000    ; 010b8: v_cndmask_b32_e64 v26, v26, 0xff800000, s1
    dd 0x7c986604    ; 010c4: v_cmp_gt_u32_e32 vcc_lo, s4, v51
    dd 0xbf870223    ; 010c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26706f34    ; 010cc: v_min_u32_e32 v56, v52, v55
    dd 0x28686f34    ; 010d0: v_max_u32_e32 v52, v52, v55
    dd 0x02343480    ; 010d4: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c9a7280    ; 010d8: v_cmp_ne_u32_e32 vcc_lo, 0, v57
    dd 0xbf870194    ; 010dc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28727136    ; 010e0: v_max_u32_e32 v57, v54, v56
    dd 0xd5010037, 0x0005011a    ; 010e4: v_cndmask_b32_e64 v55, v26, 0, s1
    dd 0x02363680    ; 010ec: v_cndmask_b32_e32 v27, 0, v27, vcc_lo
    dd 0xbf870112    ; 010f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28766f34    ; 010f4: v_max_u32_e32 v59, v52, v55
    dd 0x7c8236c1    ; 010f8: v_cmp_lt_i32_e32 vcc_lo, -1, v27
    dd 0x26686f34    ; 010fc: v_min_u32_e32 v52, v52, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01100: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 0110c: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0xbf870193    ; 01110: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28746939    ; 01114: v_max_u32_e32 v58, v57, v52
    dd 0xcf252080, 0x6a1c0137, 0x1b141b1c    ; 01118: v_dual_cndmask_b32 v28, 0, v28, vcc_lo :: v_dual_bitop2_b32 v27, v55, v27 bitop3:0x14
    dd 0xbf870251    ; 01124: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8238c1    ; 01128: v_cmp_lt_i32_e32 vcc_lo, -1, v28
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 0112c: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 01138: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846682    ; 0113c: v_or_b32_e32 v66, 2, v51
    dd 0x38666683    ; 01140: v_or_b32_e32 v51, 3, v51
    dd 0xcf252080, 0x6a1d0137, 0x1c141c1d    ; 01144: v_dual_cndmask_b32 v29, 0, v29, vcc_lo :: v_dual_bitop2_b32 v28, v55, v28 bitop3:0x14
    dd 0x7c948a03    ; 01150: v_cmp_eq_u32_e32 vcc_lo, s3, v69
    dd 0xbf870122    ; 01154: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02023ac1    ; 01158: v_cmp_lt_i32_e64 s1, -1, v29
    dd 0xd501001b, 0x01a9ff1b, 0xff800000    ; 01160: v_cndmask_b32_e64 v27, v27, 0xff800000, vcc_lo
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 0116c: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028a04    ; 01178: v_cmp_gt_u32_e64 s1, s4, v69
    dd 0xbf870121    ; 01180: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x011b0137, 0x1d141d1b    ; 01184: v_dual_cndmask_b32 v27, 0, v27, s1 :: v_dual_bitop2_b32 v29, v55, v29 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 01190: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xd5010037, 0x01a9011b    ; 01198: v_cndmask_b32_e64 v55, v27, 0, vcc_lo
    dd 0xbf8701a2    ; 011a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd501001c, 0x0005ff1c, 0xff800000    ; 011a4: v_cndmask_b32_e64 v28, v28, 0xff800000, s1
    dd 0x7c988404    ; 011b0: v_cmp_gt_u32_e32 vcc_lo, s4, v66
    dd 0x28846f3b    ; 011b4: v_max_u32_e32 v66, v59, v55
    dd 0x266e6f3b    ; 011b8: v_min_u32_e32 v55, v59, v55
    dd 0xbf870124    ; 011bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02383880    ; 011c0: v_cndmask_b32_e32 v28, 0, v28, vcc_lo
    dd 0x7c946603    ; 011c4: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xd501003b, 0x0005011c    ; 011c8: v_cndmask_b32_e64 v59, v28, 0, s1
    dd 0xd501001d, 0x01a9ff1d, 0xff800000    ; 011d0: v_cndmask_b32_e64 v29, v29, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026604    ; 011dc: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x26667136    ; 011e4: v_min_u32_e32 v51, v54, v56
    dd 0x286c6f3a    ; 011e8: v_max_u32_e32 v54, v58, v55
    dd 0x28707742    ; 011ec: v_max_u32_e32 v56, v66, v59
    dd 0x26767742    ; 011f0: v_min_u32_e32 v59, v66, v59
    dd 0xd501001d, 0x00063a80    ; 011f4: v_cndmask_b32_e64 v29, 0, v29, s1
    dd 0xd61e0032, 0x04ce6b32    ; 011fc: v_max3_u32 v50, v50, v53, v51
    dd 0x26666939    ; 01204: v_min_u32_e32 v51, v57, v52
    dd 0x26686f3a    ; 01208: v_min_u32_e32 v52, v58, v55
    dd 0x286a7736    ; 0120c: v_max_u32_e32 v53, v54, v59
    dd 0xd5010042, 0x01a9011d    ; 01210: v_cndmask_b32_e64 v66, v29, 0, vcc_lo
    dd 0x266c7736    ; 01218: v_min_u32_e32 v54, v54, v59
    dd 0xbf870194    ; 0121c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26732    ; 01220: v_max3_u32 v50, v50, v51, v52
    dd 0x266e8538    ; 01228: v_min_u32_e32 v55, v56, v66
    dd 0x28688538    ; 0122c: v_max_u32_e32 v52, v56, v66
    dd 0xbf870122    ; 01230: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26726f35    ; 01234: v_min_u32_e32 v57, v53, v55
    dd 0x28666f35    ; 01238: v_max_u32_e32 v51, v53, v55
    dd 0xd61e0032, 0x04e66d32    ; 0123c: v_max3_u32 v50, v50, v54, v57
    dd 0x8b017e07    ; 01244: s_and_b32 s1, s7, exec_lo
    dd 0xbfa200fb    ; 01248: s_cbranch_scc1 251
    dd 0x388402ff, 0x00000120    ; 0124c: v_or_b32_e32 v66, 0x120, v1
    dd 0x8b017e06    ; 01254: s_and_b32 s1, s6, exec_lo
    dd 0xbfa101ee    ; 01258: s_cbranch_scc0 494
    dd 0xbfc00001    ; 0125c: s_wait_loadcnt 0x1
    dd 0x366a1cff, 0x7fffffff    ; 01260: v_and_b32_e32 v53, 0x7fffffff, v14
    dd 0xd6350037, 0x0038233e    ; 01268: v_mad_u32 v55, v62, s17, s14
    dd 0xbfc00000    ; 01270: s_wait_loadcnt 0x0
    dd 0x368a1aff, 0x7fffffff    ; 01274: v_and_b32_e32 v69, 0x7fffffff, v13
    dd 0xbf8704a3    ; 0127c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 01280: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 01284: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a0e0001, 0x36400f0e    ; 0128c: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_bitop2_b32 v54, s1, v15 bitop3:0x40
    dd 0xbf870231    ; 01298: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 0129c: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 012a0: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x021e1e80    ; 012a8: v_cndmask_b32_e32 v15, 0, v15, vcc_lo
    dd 0x7c821cc1    ; 012ac: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xbf870243    ; 012b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x38726c81    ; 012b4: v_or_b32_e32 v57, 1, v54
    dd 0xd44c0002, 0x02026c04    ; 012b8: v_cmp_gt_u32_e64 s2, s4, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 012c0: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c821ec1    ; 012cc: v_cmp_lt_i32_e32 vcc_lo, -1, v15
    dd 0xd44a0001, 0x02027203    ; 012d0: v_cmp_eq_u32_e64 s1, s3, v57
    dd 0xbf870133    ; 012d8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a1c1d35    ; 012dc: v_xor_b32_e32 v14, v53, v14
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 012e0: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 012ec: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0x3a1e1f37    ; 012f0: v_xor_b32_e32 v15, v55, v15
    dd 0xbf870234    ; 012f4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd501000e, 0x01a9ff0e, 0xff800000    ; 012f8: v_cndmask_b32_e64 v14, v14, 0xff800000, vcc_lo
    dd 0x367020ff, 0x7fffffff    ; 01304: v_and_b32_e32 v56, 0x7fffffff, v16
    dd 0x366e14ff, 0x7fffffff    ; 0130c: v_and_b32_e32 v55, 0x7fffffff, v10
    dd 0xd501000f, 0x0005ff0f, 0xff800000    ; 01314: v_cndmask_b32_e64 v15, v15, 0xff800000, s1
    dd 0xbf870214    ; 01320: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd501000e, 0x000a1c80    ; 01324: v_cndmask_b32_e64 v14, 0, v14, s2
    dd 0xd44d0002, 0x02027080    ; 0132c: v_cmp_ne_u32_e64 s2, 0, v56
    dd 0xbf870112    ; 01334: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010038, 0x01a9010e    ; 01338: v_cndmask_b32_e64 v56, v14, 0, vcc_lo
    dd 0xd5010010, 0x000a2080    ; 01340: v_cndmask_b32_e64 v16, 0, v16, s2
    dd 0xd44c0002, 0x02027204    ; 01348: v_cmp_gt_u32_e64 s2, s4, v57
    dd 0x366a22ff, 0x7fffffff    ; 01350: v_and_b32_e32 v53, 0x7fffffff, v17
    dd 0xbf870004    ; 01358: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26747134    ; 0135c: v_min_u32_e32 v58, v52, v56
    dd 0xbf88ff83    ; 01360: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687134    ; 01364: v_max_u32_e32 v52, v52, v56
    dd 0xd501000f, 0x000a1e80    ; 01368: v_cndmask_b32_e64 v15, 0, v15, s2
    dd 0x7c9a6a80    ; 01370: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28707533    ; 01374: v_max_u32_e32 v56, v51, v58
    dd 0x26667533    ; 01378: v_min_u32_e32 v51, v51, v58
    dd 0xbf8701b4    ; 0137c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010039, 0x0005010f    ; 01380: v_cndmask_b32_e64 v57, v15, 0, s1
    dd 0x02222280    ; 01388: v_cndmask_b32_e32 v17, 0, v17, vcc_lo
    dd 0x7c8220c1    ; 0138c: v_cmp_lt_i32_e32 vcc_lo, -1, v16
    dd 0x26767334    ; 01390: v_min_u32_e32 v59, v52, v57
    dd 0x28687334    ; 01394: v_max_u32_e32 v52, v52, v57
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01398: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a6e80    ; 013a4: v_cmp_ne_u32_e32 vcc_lo, 0, v55
    dd 0x386e6c82    ; 013a8: v_or_b32_e32 v55, 2, v54
    dd 0x26747738    ; 013ac: v_min_u32_e32 v58, v56, v59
    dd 0x386c6c83    ; 013b0: v_or_b32_e32 v54, 3, v54
    dd 0xcf252080, 0x6a0a0135, 0x1014100a    ; 013b4: v_dual_cndmask_b32 v10, 0, v10, vcc_lo :: v_dual_bitop2_b32 v16, v53, v16 bitop3:0x14
    dd 0x7c8222c1    ; 013c0: v_cmp_lt_i32_e32 vcc_lo, -1, v17
    dd 0xd44c0001, 0x02026e04    ; 013c4: v_cmp_gt_u32_e64 s1, s4, v55
    dd 0xd61e0032, 0x04ea6732    ; 013cc: v_max3_u32 v50, v50, v51, v58
    dd 0xd6350033, 0x00382342    ; 013d4: v_mad_u32 v51, v66, s17, s14
    dd 0x367216ff, 0x7fffffff    ; 013dc: v_and_b32_e32 v57, 0x7fffffff, v11
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 013e4: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c946e03    ; 013f0: v_cmp_eq_u32_e32 vcc_lo, s3, v55
    dd 0x28707738    ; 013f4: v_max_u32_e32 v56, v56, v59
    dd 0x367418ff, 0x7fffffff    ; 013f8: v_and_b32_e32 v58, 0x7fffffff, v12
    dd 0xbf870134    ; 01400: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a222335    ; 01404: v_xor_b32_e32 v17, v53, v17
    dd 0xd5010010, 0x01a9ff10, 0xff800000    ; 01408: v_cndmask_b32_e64 v16, v16, 0xff800000, vcc_lo
    dd 0xd6560033, 0x04f10b33    ; 01414: v_lshl_or_b32 v51, v51, 5, v60
    dd 0xd5010010, 0x00062080    ; 0141c: v_cndmask_b32_e64 v16, 0, v16, s1
    dd 0xd4410001, 0x020214c1    ; 01424: v_cmp_lt_i32_e64 s1, -1, v10
    dd 0xbf870193    ; 0142c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x388c6681    ; 01430: v_or_b32_e32 v70, 1, v51
    dd 0xd5010037, 0x01a90110    ; 01434: v_cndmask_b32_e64 v55, v16, 0, vcc_lo
    dd 0x7c946c03    ; 0143c: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf8701b4    ; 01440: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd5010035, 0x0005fec1, 0x80000000    ; 01444: v_cndmask_b32_e64 v53, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026c04    ; 01450: v_cmp_gt_u32_e64 s1, s4, v54
    dd 0xd5010011, 0x01a9ff11, 0xff800000    ; 01458: v_cndmask_b32_e64 v17, v17, 0xff800000, vcc_lo
    dd 0x3a141535    ; 01464: v_xor_b32_e32 v10, v53, v10
    dd 0x266a6f34    ; 01468: v_min_u32_e32 v53, v52, v55
    dd 0x28686f34    ; 0146c: v_max_u32_e32 v52, v52, v55
    dd 0xbf870224    ; 01470: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xd5010011, 0x00062280    ; 01474: v_cndmask_b32_e64 v17, 0, v17, s1
    dd 0xd44a0001, 0x02026603    ; 0147c: v_cmp_eq_u32_e64 s1, s3, v51
    dd 0x286c6b38    ; 01484: v_max_u32_e32 v54, v56, v53
    dd 0x266a6b38    ; 01488: v_min_u32_e32 v53, v56, v53
    dd 0xbf870214    ; 0148c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90111    ; 01490: v_cndmask_b32_e64 v55, v17, 0, vcc_lo
    dd 0xd501000a, 0x0005ff0a, 0xff800000    ; 01498: v_cndmask_b32_e64 v10, v10, 0xff800000, s1
    dd 0x7c986604    ; 014a4: v_cmp_gt_u32_e32 vcc_lo, s4, v51
    dd 0xbf870223    ; 014a8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26706f34    ; 014ac: v_min_u32_e32 v56, v52, v55
    dd 0x28686f34    ; 014b0: v_max_u32_e32 v52, v52, v55
    dd 0x02141480    ; 014b4: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c9a7280    ; 014b8: v_cmp_ne_u32_e32 vcc_lo, 0, v57
    dd 0xbf870194    ; 014bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28727136    ; 014c0: v_max_u32_e32 v57, v54, v56
    dd 0xd5010037, 0x0005010a    ; 014c4: v_cndmask_b32_e64 v55, v10, 0, s1
    dd 0x02161680    ; 014cc: v_cndmask_b32_e32 v11, 0, v11, vcc_lo
    dd 0xbf870112    ; 014d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28766f34    ; 014d4: v_max_u32_e32 v59, v52, v55
    dd 0x7c8216c1    ; 014d8: v_cmp_lt_i32_e32 vcc_lo, -1, v11
    dd 0x26686f34    ; 014dc: v_min_u32_e32 v52, v52, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 014e0: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 014ec: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0xbf870193    ; 014f0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x28746939    ; 014f4: v_max_u32_e32 v58, v57, v52
    dd 0xcf252080, 0x6a0c0137, 0x0b140b0c    ; 014f8: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_bitop2_b32 v11, v55, v11 bitop3:0x14
    dd 0xbf870251    ; 01504: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x7c8218c1    ; 01508: v_cmp_lt_i32_e32 vcc_lo, -1, v12
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 0150c: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8a80    ; 01518: v_cmp_ne_u32_e32 vcc_lo, 0, v69
    dd 0x388a6682    ; 0151c: v_or_b32_e32 v69, 2, v51
    dd 0x38666683    ; 01520: v_or_b32_e32 v51, 3, v51
    dd 0xcf252080, 0x6a0d0137, 0x0c140c0d    ; 01524: v_dual_cndmask_b32 v13, 0, v13, vcc_lo :: v_dual_bitop2_b32 v12, v55, v12 bitop3:0x14
    dd 0x7c948c03    ; 01530: v_cmp_eq_u32_e32 vcc_lo, s3, v70
    dd 0xbf870122    ; 01534: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd4410001, 0x02021ac1    ; 01538: v_cmp_lt_i32_e64 s1, -1, v13
    dd 0xd501000b, 0x01a9ff0b, 0xff800000    ; 01540: v_cndmask_b32_e64 v11, v11, 0xff800000, vcc_lo
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 0154c: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028c04    ; 01558: v_cmp_gt_u32_e64 s1, s4, v70
    dd 0xbf870121    ; 01560: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x010b0137, 0x0d140d0b    ; 01564: v_dual_cndmask_b32 v11, 0, v11, s1 :: v_dual_bitop2_b32 v13, v55, v13 bitop3:0x14
    dd 0xd44a0001, 0x02028a03    ; 01570: v_cmp_eq_u32_e64 s1, s3, v69
    dd 0xd5010037, 0x01a9010b    ; 01578: v_cndmask_b32_e64 v55, v11, 0, vcc_lo
    dd 0xbf8701a2    ; 01580: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd501000c, 0x0005ff0c, 0xff800000    ; 01584: v_cndmask_b32_e64 v12, v12, 0xff800000, s1
    dd 0x7c988a04    ; 01590: v_cmp_gt_u32_e32 vcc_lo, s4, v69
    dd 0x288a6f3b    ; 01594: v_max_u32_e32 v69, v59, v55
    dd 0x266e6f3b    ; 01598: v_min_u32_e32 v55, v59, v55
    dd 0xbf870124    ; 0159c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02181880    ; 015a0: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0x7c946603    ; 015a4: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xd501003b, 0x0005010c    ; 015a8: v_cndmask_b32_e64 v59, v12, 0, s1
    dd 0xd501000d, 0x01a9ff0d, 0xff800000    ; 015b0: v_cndmask_b32_e64 v13, v13, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026604    ; 015bc: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x26667136    ; 015c4: v_min_u32_e32 v51, v54, v56
    dd 0x286c6f3a    ; 015c8: v_max_u32_e32 v54, v58, v55
    dd 0x28707745    ; 015cc: v_max_u32_e32 v56, v69, v59
    dd 0x26767745    ; 015d0: v_min_u32_e32 v59, v69, v59
    dd 0xd501000d, 0x00061a80    ; 015d4: v_cndmask_b32_e64 v13, 0, v13, s1
    dd 0xd61e0032, 0x04ce6b32    ; 015dc: v_max3_u32 v50, v50, v53, v51
    dd 0x26666939    ; 015e4: v_min_u32_e32 v51, v57, v52
    dd 0x26686f3a    ; 015e8: v_min_u32_e32 v52, v58, v55
    dd 0x286a7736    ; 015ec: v_max_u32_e32 v53, v54, v59
    dd 0xd5010045, 0x01a9010d    ; 015f0: v_cndmask_b32_e64 v69, v13, 0, vcc_lo
    dd 0x266c7736    ; 015f8: v_min_u32_e32 v54, v54, v59
    dd 0xbf870194    ; 015fc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26732    ; 01600: v_max3_u32 v50, v50, v51, v52
    dd 0x266e8b38    ; 01608: v_min_u32_e32 v55, v56, v69
    dd 0x28688b38    ; 0160c: v_max_u32_e32 v52, v56, v69
    dd 0xbf870122    ; 01610: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x26726f35    ; 01614: v_min_u32_e32 v57, v53, v55
    dd 0x28666f35    ; 01618: v_max_u32_e32 v51, v53, v55
    dd 0xd61e0032, 0x04e66d32    ; 0161c: v_max3_u32 v50, v50, v54, v57
    dd 0x8b017e05    ; 01624: s_and_b32 s1, s5, exec_lo
    dd 0xbfa200fc    ; 01628: s_cbranch_scc1 252
    dd 0xbfa001ee    ; 0162c: s_branch 494
    dd 0x8b017e07    ; 01630: s_and_b32 s1, s7, exec_lo
    dd 0xbfa1ff05    ; 01634: s_cbranch_scc0 65285
    dd 0xbfc00001    ; 01638: s_wait_loadcnt 0x1
    dd 0x366a2cff, 0x7fffffff    ; 0163c: v_and_b32_e32 v53, 0x7fffffff, v22
    dd 0xd6350037, 0x0038233f    ; 01644: v_mad_u32 v55, v63, s17, s14
    dd 0xbf8704a2    ; 0164c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 01650: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 01654: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a160001, 0x36401716    ; 0165c: v_dual_cndmask_b32 v22, 0, v22, vcc_lo :: v_dual_bitop2_b32 v54, s1, v23 bitop3:0x40
    dd 0xbf870211    ; 01668: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 0166c: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 01670: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x022e2e80    ; 01678: v_cndmask_b32_e32 v23, 0, v23, vcc_lo
    dd 0xbf870194    ; 0167c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c822cc1    ; 01680: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0x38746c81    ; 01684: v_or_b32_e32 v58, 1, v54
    dd 0xd44c0002, 0x02026c04    ; 01688: v_cmp_gt_u32_e64 s2, s4, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01690: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c822ec1    ; 0169c: v_cmp_lt_i32_e32 vcc_lo, -1, v23
    dd 0xbf870194    ; 016a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02027403    ; 016a4: v_cmp_eq_u32_e64 s1, s3, v58
    dd 0x3a2c2d35    ; 016ac: v_xor_b32_e32 v22, v53, v22
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 016b0: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 016bc: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf870212    ; 016c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a2e2f38    ; 016c4: v_xor_b32_e32 v23, v56, v23
    dd 0xd5010016, 0x01a9ff16, 0xff800000    ; 016c8: v_cndmask_b32_e64 v22, v22, 0xff800000, vcc_lo
    dd 0x367230ff, 0x7fffffff    ; 016d4: v_and_b32_e32 v57, 0x7fffffff, v24
    dd 0xbfc00000    ; 016dc: s_wait_loadcnt 0x0
    dd 0x367024ff, 0x7fffffff    ; 016e0: v_and_b32_e32 v56, 0x7fffffff, v18
    dd 0xd5010017, 0x0005ff17, 0xff800000    ; 016e8: v_cndmask_b32_e64 v23, v23, 0xff800000, s1
    dd 0xd5010016, 0x000a2c80    ; 016f4: v_cndmask_b32_e64 v22, 0, v22, s2
    dd 0xd44d0002, 0x02027280    ; 016fc: v_cmp_ne_u32_e64 s2, 0, v57
    dd 0xbf870112    ; 01704: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x01a90116    ; 01708: v_cndmask_b32_e64 v57, v22, 0, vcc_lo
    dd 0xd5010018, 0x000a3080    ; 01710: v_cndmask_b32_e64 v24, 0, v24, s2
    dd 0xd44c0002, 0x02027404    ; 01718: v_cmp_gt_u32_e64 s2, s4, v58
    dd 0x366a32ff, 0x7fffffff    ; 01720: v_and_b32_e32 v53, 0x7fffffff, v25
    dd 0xbf870004    ; 01728: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26767334    ; 0172c: v_min_u32_e32 v59, v52, v57
    dd 0xbf88ff83    ; 01730: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687334    ; 01734: v_max_u32_e32 v52, v52, v57
    dd 0xd5010017, 0x000a2e80    ; 01738: v_cndmask_b32_e64 v23, 0, v23, s2
    dd 0x7c9a6a80    ; 01740: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28727733    ; 01744: v_max_u32_e32 v57, v51, v59
    dd 0x26667733    ; 01748: v_min_u32_e32 v51, v51, v59
    dd 0xbf8701b4    ; 0174c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501003a, 0x00050117    ; 01750: v_cndmask_b32_e64 v58, v23, 0, s1
    dd 0x02323280    ; 01758: v_cndmask_b32_e32 v25, 0, v25, vcc_lo
    dd 0x7c8230c1    ; 0175c: v_cmp_lt_i32_e32 vcc_lo, -1, v24
    dd 0x26847534    ; 01760: v_min_u32_e32 v66, v52, v58
    dd 0x28687534    ; 01764: v_max_u32_e32 v52, v52, v58
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01768: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a7080    ; 01774: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0x38706c82    ; 01778: v_or_b32_e32 v56, 2, v54
    dd 0x26768539    ; 0177c: v_min_u32_e32 v59, v57, v66
    dd 0x28728539    ; 01780: v_max_u32_e32 v57, v57, v66
    dd 0xcf252080, 0x6a120135, 0x18141812    ; 01784: v_dual_cndmask_b32 v18, 0, v18, vcc_lo :: v_dual_bitop2_b32 v24, v53, v24 bitop3:0x14
    dd 0x7c8232c1    ; 01790: v_cmp_lt_i32_e32 vcc_lo, -1, v25
    dd 0xd44c0001, 0x02027004    ; 01794: v_cmp_gt_u32_e64 s1, s4, v56
    dd 0xd61e0032, 0x04ee6732    ; 0179c: v_max3_u32 v50, v50, v51, v59
    dd 0x38666c83    ; 017a4: v_or_b32_e32 v51, 3, v54
    dd 0x367428ff, 0x7fffffff    ; 017a8: v_and_b32_e32 v58, 0x7fffffff, v20
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 017b0: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c947003    ; 017bc: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0x367026ff, 0x7fffffff    ; 017c0: v_and_b32_e32 v56, 0x7fffffff, v19
    dd 0x36842aff, 0x7fffffff    ; 017c8: v_and_b32_e32 v66, 0x7fffffff, v21
    dd 0xbf870134    ; 017d0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a323335    ; 017d4: v_xor_b32_e32 v25, v53, v25
    dd 0xd5010018, 0x01a9ff18, 0xff800000    ; 017d8: v_cndmask_b32_e64 v24, v24, 0xff800000, vcc_lo
    dd 0xd6460035, 0x04dd0a11    ; 017e4: v_lshl_add_u32 v53, s17, 5, v55
    dd 0xd5010018, 0x00063080    ; 017ec: v_cndmask_b32_e64 v24, 0, v24, s1
    dd 0xd4410001, 0x020224c1    ; 017f4: v_cmp_lt_i32_e64 s1, -1, v18
    dd 0xbf870193    ; 017fc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6560035, 0x04f10b35    ; 01800: v_lshl_or_b32 v53, v53, 5, v60
    dd 0xd5010037, 0x01a90118    ; 01808: v_cndmask_b32_e64 v55, v24, 0, vcc_lo
    dd 0x7c946603    ; 01810: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870004    ; 01814: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010036, 0x0005fec1, 0x80000000    ; 01818: v_cndmask_b32_e64 v54, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026604    ; 01824: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x388a6a81    ; 0182c: v_or_b32_e32 v69, 1, v53
    dd 0x28666f34    ; 01830: v_max_u32_e32 v51, v52, v55
    dd 0xd5010019, 0x01a9ff19, 0xff800000    ; 01834: v_cndmask_b32_e64 v25, v25, 0xff800000, vcc_lo
    dd 0x3a242536    ; 01840: v_xor_b32_e32 v18, v54, v18
    dd 0x266c6f34    ; 01844: v_min_u32_e32 v54, v52, v55
    dd 0xbf8701a3    ; 01848: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010019, 0x00063280    ; 0184c: v_cndmask_b32_e64 v25, 0, v25, s1
    dd 0xd44a0001, 0x02026a03    ; 01854: v_cmp_eq_u32_e64 s1, s3, v53
    dd 0x28686d39    ; 0185c: v_max_u32_e32 v52, v57, v54
    dd 0x266c6d39    ; 01860: v_min_u32_e32 v54, v57, v54
    dd 0xbf870214    ; 01864: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90119    ; 01868: v_cndmask_b32_e64 v55, v25, 0, vcc_lo
    dd 0xd5010012, 0x0005ff12, 0xff800000    ; 01870: v_cndmask_b32_e64 v18, v18, 0xff800000, s1
    dd 0x7c986a04    ; 0187c: v_cmp_gt_u32_e32 vcc_lo, s4, v53
    dd 0xbf870223    ; 01880: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26726f33    ; 01884: v_min_u32_e32 v57, v51, v55
    dd 0x28666f33    ; 01888: v_max_u32_e32 v51, v51, v55
    dd 0x02242480    ; 0188c: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c9a7080    ; 01890: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0xbf870224    ; 01894: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28707334    ; 01898: v_max_u32_e32 v56, v52, v57
    dd 0x26687334    ; 0189c: v_min_u32_e32 v52, v52, v57
    dd 0xd5010037, 0x00050112    ; 018a0: v_cndmask_b32_e64 v55, v18, 0, s1
    dd 0x02262680    ; 018a8: v_cndmask_b32_e32 v19, 0, v19, vcc_lo
    dd 0xbf870193    ; 018ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26d32    ; 018b0: v_max3_u32 v50, v50, v54, v52
    dd 0x28766f33    ; 018b8: v_max_u32_e32 v59, v51, v55
    dd 0xbf8701c3    ; 018bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8226c1    ; 018c0: v_cmp_lt_i32_e32 vcc_lo, -1, v19
    dd 0x26666f33    ; 018c4: v_min_u32_e32 v51, v51, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 018c8: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 018d4: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746738    ; 018d8: v_max_u32_e32 v58, v56, v51
    dd 0x26666738    ; 018dc: v_min_u32_e32 v51, v56, v51
    dd 0xbf870094    ; 018e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a140137, 0x13141314    ; 018e4: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_bitop2_b32 v19, v55, v19 bitop3:0x14
    dd 0x7c8228c1    ; 018f0: v_cmp_lt_i32_e32 vcc_lo, -1, v20
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 018f4: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8480    ; 01900: v_cmp_ne_u32_e32 vcc_lo, 0, v66
    dd 0x38846a82    ; 01904: v_or_b32_e32 v66, 2, v53
    dd 0x386a6a83    ; 01908: v_or_b32_e32 v53, 3, v53
    dd 0xbf870124    ; 0190c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a150137, 0x14141415    ; 01910: v_dual_cndmask_b32 v21, 0, v21, vcc_lo :: v_dual_bitop2_b32 v20, v55, v20 bitop3:0x14
    dd 0x7c948a03    ; 0191c: v_cmp_eq_u32_e32 vcc_lo, s3, v69
    dd 0xd4410001, 0x02022ac1    ; 01920: v_cmp_lt_i32_e64 s1, -1, v21
    dd 0xd5010013, 0x01a9ff13, 0xff800000    ; 01928: v_cndmask_b32_e64 v19, v19, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 01934: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 01938: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028a04    ; 01944: v_cmp_gt_u32_e64 s1, s4, v69
    dd 0xcf252080, 0x01130137, 0x15141513    ; 0194c: v_dual_cndmask_b32 v19, 0, v19, s1 :: v_dual_bitop2_b32 v21, v55, v21 bitop3:0x14
    dd 0xd44a0001, 0x02028403    ; 01958: v_cmp_eq_u32_e64 s1, s3, v66
    dd 0xbf870112    ; 01960: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x01a90113    ; 01964: v_cndmask_b32_e64 v55, v19, 0, vcc_lo
    dd 0xd5010014, 0x0005ff14, 0xff800000    ; 0196c: v_cndmask_b32_e64 v20, v20, 0xff800000, s1
    dd 0x7c988404    ; 01978: v_cmp_gt_u32_e32 vcc_lo, s4, v66
    dd 0xbf870223    ; 0197c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28846f3b    ; 01980: v_max_u32_e32 v66, v59, v55
    dd 0x266e6f3b    ; 01984: v_min_u32_e32 v55, v59, v55
    dd 0x02282880    ; 01988: v_cndmask_b32_e32 v20, 0, v20, vcc_lo
    dd 0x7c946a03    ; 0198c: v_cmp_eq_u32_e32 vcc_lo, s3, v53
    dd 0xbf870193    ; 01990: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26686f3a    ; 01994: v_min_u32_e32 v52, v58, v55
    dd 0xd501003b, 0x00050114    ; 01998: v_cndmask_b32_e64 v59, v20, 0, s1
    dd 0xd5010015, 0x01a9ff15, 0xff800000    ; 019a0: v_cndmask_b32_e64 v21, v21, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026a04    ; 019ac: v_cmp_gt_u32_e64 s1, s4, v53
    dd 0x286a6f3a    ; 019b4: v_max_u32_e32 v53, v58, v55
    dd 0xd61e0032, 0x04d26732    ; 019b8: v_max3_u32 v50, v50, v51, v52
    dd 0x28727742    ; 019c0: v_max_u32_e32 v57, v66, v59
    dd 0x26767742    ; 019c4: v_min_u32_e32 v59, v66, v59
    dd 0xd5010015, 0x00062a80    ; 019c8: v_cndmask_b32_e64 v21, 0, v21, s1
    dd 0xbf870112    ; 019d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x286c7735    ; 019d4: v_max_u32_e32 v54, v53, v59
    dd 0xd5010042, 0x01a90115    ; 019d8: v_cndmask_b32_e64 v66, v21, 0, vcc_lo
    dd 0x266a7735    ; 019e0: v_min_u32_e32 v53, v53, v59
    dd 0xbf870122    ; 019e4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x266e8539    ; 019e8: v_min_u32_e32 v55, v57, v66
    dd 0x28688539    ; 019ec: v_max_u32_e32 v52, v57, v66
    dd 0x26706f36    ; 019f0: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 019f4: v_max_u32_e32 v51, v54, v55
    dd 0xbf870002    ; 019f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e0032, 0x04e26b32    ; 019fc: v_max3_u32 v50, v50, v53, v56
    dd 0x388402ff, 0x00000120    ; 01a04: v_or_b32_e32 v66, 0x120, v1
    dd 0x8b017e06    ; 01a0c: s_and_b32 s1, s6, exec_lo
    dd 0xbfa2fe12    ; 01a10: s_cbranch_scc1 65042
    dd 0x8b017e05    ; 01a14: s_and_b32 s1, s5, exec_lo
    dd 0xbfa100f3    ; 01a18: s_cbranch_scc0 243
    dd 0xbfc00001    ; 01a1c: s_wait_loadcnt 0x1
    dd 0x366a0cff, 0x7fffffff    ; 01a20: v_and_b32_e32 v53, 0x7fffffff, v6
    dd 0xd6350037, 0x0038233d    ; 01a28: v_mad_u32 v55, v61, s17, s14
    dd 0xbf8704a2    ; 01a30: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a6a80    ; 01a34: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0xbe8100ff, 0x7fffffff    ; 01a38: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x6a060001, 0x36400706    ; 01a40: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v54, s1, v7 bitop3:0x40
    dd 0xbf870211    ; 01a4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a6c80    ; 01a50: v_cmp_ne_u32_e32 vcc_lo, 0, v54
    dd 0xd6560036, 0x04f10b37    ; 01a54: v_lshl_or_b32 v54, v55, 5, v60
    dd 0x020e0e80    ; 01a5c: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0xbf870194    ; 01a60: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c820cc1    ; 01a64: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0x38746c81    ; 01a68: v_or_b32_e32 v58, 1, v54
    dd 0xd44c0002, 0x02026c04    ; 01a6c: v_cmp_gt_u32_e64 s2, s4, v54
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01a74: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c820ec1    ; 01a80: v_cmp_lt_i32_e32 vcc_lo, -1, v7
    dd 0xbf870194    ; 01a84: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0001, 0x02027403    ; 01a88: v_cmp_eq_u32_e64 s1, s3, v58
    dd 0x3a0c0d35    ; 01a90: v_xor_b32_e32 v6, v53, v6
    dd 0xd5010038, 0x01a9fec1, 0x80000000    ; 01a94: v_cndmask_b32_e64 v56, -1, 0x80000000, vcc_lo
    dd 0x7c946c03    ; 01aa0: v_cmp_eq_u32_e32 vcc_lo, s3, v54
    dd 0xbf870212    ; 01aa4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3a0e0f38    ; 01aa8: v_xor_b32_e32 v7, v56, v7
    dd 0xd5010006, 0x01a9ff06, 0xff800000    ; 01aac: v_cndmask_b32_e64 v6, v6, 0xff800000, vcc_lo
    dd 0x367210ff, 0x7fffffff    ; 01ab8: v_and_b32_e32 v57, 0x7fffffff, v8
    dd 0xbfc00000    ; 01ac0: s_wait_loadcnt 0x0
    dd 0x367004ff, 0x7fffffff    ; 01ac4: v_and_b32_e32 v56, 0x7fffffff, v2
    dd 0xd5010007, 0x0005ff07, 0xff800000    ; 01acc: v_cndmask_b32_e64 v7, v7, 0xff800000, s1
    dd 0xd5010006, 0x000a0c80    ; 01ad8: v_cndmask_b32_e64 v6, 0, v6, s2
    dd 0xd44d0002, 0x02027280    ; 01ae0: v_cmp_ne_u32_e64 s2, 0, v57
    dd 0xbf870112    ; 01ae8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010039, 0x01a90106    ; 01aec: v_cndmask_b32_e64 v57, v6, 0, vcc_lo
    dd 0xd5010008, 0x000a1080    ; 01af4: v_cndmask_b32_e64 v8, 0, v8, s2
    dd 0xd44c0002, 0x02027404    ; 01afc: v_cmp_gt_u32_e64 s2, s4, v58
    dd 0x366a12ff, 0x7fffffff    ; 01b04: v_and_b32_e32 v53, 0x7fffffff, v9
    dd 0xbf870004    ; 01b0c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x26767334    ; 01b10: v_min_u32_e32 v59, v52, v57
    dd 0xbf88ff83    ; 01b14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28687334    ; 01b18: v_max_u32_e32 v52, v52, v57
    dd 0xd5010007, 0x000a0e80    ; 01b1c: v_cndmask_b32_e64 v7, 0, v7, s2
    dd 0x7c9a6a80    ; 01b24: v_cmp_ne_u32_e32 vcc_lo, 0, v53
    dd 0x28727733    ; 01b28: v_max_u32_e32 v57, v51, v59
    dd 0x26667733    ; 01b2c: v_min_u32_e32 v51, v51, v59
    dd 0xbf8701b4    ; 01b30: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd501003a, 0x00050107    ; 01b34: v_cndmask_b32_e64 v58, v7, 0, s1
    dd 0x02121280    ; 01b3c: v_cndmask_b32_e32 v9, 0, v9, vcc_lo
    dd 0x7c8210c1    ; 01b40: v_cmp_lt_i32_e32 vcc_lo, -1, v8
    dd 0x268a7534    ; 01b44: v_min_u32_e32 v69, v52, v58
    dd 0x28687534    ; 01b48: v_max_u32_e32 v52, v52, v58
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01b4c: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c9a7080    ; 01b58: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0x38706c82    ; 01b5c: v_or_b32_e32 v56, 2, v54
    dd 0x26768b39    ; 01b60: v_min_u32_e32 v59, v57, v69
    dd 0x28728b39    ; 01b64: v_max_u32_e32 v57, v57, v69
    dd 0xcf252080, 0x6a020135, 0x08140802    ; 01b68: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_bitop2_b32 v8, v53, v8 bitop3:0x14
    dd 0x7c8212c1    ; 01b74: v_cmp_lt_i32_e32 vcc_lo, -1, v9
    dd 0xd44c0001, 0x02027004    ; 01b78: v_cmp_gt_u32_e64 s1, s4, v56
    dd 0xd61e0032, 0x04ee6732    ; 01b80: v_max3_u32 v50, v50, v51, v59
    dd 0x38666c83    ; 01b88: v_or_b32_e32 v51, 3, v54
    dd 0x367408ff, 0x7fffffff    ; 01b8c: v_and_b32_e32 v58, 0x7fffffff, v4
    dd 0xd5010035, 0x01a9fec1, 0x80000000    ; 01b94: v_cndmask_b32_e64 v53, -1, 0x80000000, vcc_lo
    dd 0x7c947003    ; 01ba0: v_cmp_eq_u32_e32 vcc_lo, s3, v56
    dd 0x367006ff, 0x7fffffff    ; 01ba4: v_and_b32_e32 v56, 0x7fffffff, v3
    dd 0x368a0aff, 0x7fffffff    ; 01bac: v_and_b32_e32 v69, 0x7fffffff, v5
    dd 0xbf870134    ; 01bb4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x3a121335    ; 01bb8: v_xor_b32_e32 v9, v53, v9
    dd 0xd5010008, 0x01a9ff08, 0xff800000    ; 01bbc: v_cndmask_b32_e64 v8, v8, 0xff800000, vcc_lo
    dd 0xd6460035, 0x04dd0a11    ; 01bc8: v_lshl_add_u32 v53, s17, 5, v55
    dd 0xd5010008, 0x00061080    ; 01bd0: v_cndmask_b32_e64 v8, 0, v8, s1
    dd 0xd4410001, 0x020204c1    ; 01bd8: v_cmp_lt_i32_e64 s1, -1, v2
    dd 0xbf870193    ; 01be0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6560035, 0x04f10b35    ; 01be4: v_lshl_or_b32 v53, v53, 5, v60
    dd 0xd5010037, 0x01a90108    ; 01bec: v_cndmask_b32_e64 v55, v8, 0, vcc_lo
    dd 0x7c946603    ; 01bf4: v_cmp_eq_u32_e32 vcc_lo, s3, v51
    dd 0xbf870004    ; 01bf8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010036, 0x0005fec1, 0x80000000    ; 01bfc: v_cndmask_b32_e64 v54, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02026604    ; 01c08: v_cmp_gt_u32_e64 s1, s4, v51
    dd 0x388c6a81    ; 01c10: v_or_b32_e32 v70, 1, v53
    dd 0x28666f34    ; 01c14: v_max_u32_e32 v51, v52, v55
    dd 0xd5010009, 0x01a9ff09, 0xff800000    ; 01c18: v_cndmask_b32_e64 v9, v9, 0xff800000, vcc_lo
    dd 0x3a040536    ; 01c24: v_xor_b32_e32 v2, v54, v2
    dd 0x266c6f34    ; 01c28: v_min_u32_e32 v54, v52, v55
    dd 0xbf8701a3    ; 01c2c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd5010009, 0x00061280    ; 01c30: v_cndmask_b32_e64 v9, 0, v9, s1
    dd 0xd44a0001, 0x02026a03    ; 01c38: v_cmp_eq_u32_e64 s1, s3, v53
    dd 0x28686d39    ; 01c40: v_max_u32_e32 v52, v57, v54
    dd 0x266c6d39    ; 01c44: v_min_u32_e32 v54, v57, v54
    dd 0xbf870214    ; 01c48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd5010037, 0x01a90109    ; 01c4c: v_cndmask_b32_e64 v55, v9, 0, vcc_lo
    dd 0xd5010002, 0x0005ff02, 0xff800000    ; 01c54: v_cndmask_b32_e64 v2, v2, 0xff800000, s1
    dd 0x7c986a04    ; 01c60: v_cmp_gt_u32_e32 vcc_lo, s4, v53
    dd 0xbf870223    ; 01c64: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x26726f33    ; 01c68: v_min_u32_e32 v57, v51, v55
    dd 0x28666f33    ; 01c6c: v_max_u32_e32 v51, v51, v55
    dd 0x02040480    ; 01c70: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c9a7080    ; 01c74: v_cmp_ne_u32_e32 vcc_lo, 0, v56
    dd 0xbf870224    ; 01c78: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x28707334    ; 01c7c: v_max_u32_e32 v56, v52, v57
    dd 0x26687334    ; 01c80: v_min_u32_e32 v52, v52, v57
    dd 0xd5010037, 0x00050102    ; 01c84: v_cndmask_b32_e64 v55, v2, 0, s1
    dd 0x02060680    ; 01c8c: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xbf870193    ; 01c90: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd61e0032, 0x04d26d32    ; 01c94: v_max3_u32 v50, v50, v54, v52
    dd 0x28766f33    ; 01c9c: v_max_u32_e32 v59, v51, v55
    dd 0xbf8701c3    ; 01ca0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c8206c1    ; 01ca4: v_cmp_lt_i32_e32 vcc_lo, -1, v3
    dd 0x26666f33    ; 01ca8: v_min_u32_e32 v51, v51, v55
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01cac: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a7480    ; 01cb8: v_cmp_ne_u32_e32 vcc_lo, 0, v58
    dd 0x28746738    ; 01cbc: v_max_u32_e32 v58, v56, v51
    dd 0x26666738    ; 01cc0: v_min_u32_e32 v51, v56, v51
    dd 0xbf870094    ; 01cc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf252080, 0x6a040137, 0x03140304    ; 01cc8: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_bitop2_b32 v3, v55, v3 bitop3:0x14
    dd 0x7c8208c1    ; 01cd4: v_cmp_lt_i32_e32 vcc_lo, -1, v4
    dd 0xd5010037, 0x01a9fec1, 0x80000000    ; 01cd8: v_cndmask_b32_e64 v55, -1, 0x80000000, vcc_lo
    dd 0x7c9a8a80    ; 01ce4: v_cmp_ne_u32_e32 vcc_lo, 0, v69
    dd 0x388a6a82    ; 01ce8: v_or_b32_e32 v69, 2, v53
    dd 0x386a6a83    ; 01cec: v_or_b32_e32 v53, 3, v53
    dd 0xbf870124    ; 01cf0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a050137, 0x04140405    ; 01cf4: v_dual_cndmask_b32 v5, 0, v5, vcc_lo :: v_dual_bitop2_b32 v4, v55, v4 bitop3:0x14
    dd 0x7c948c03    ; 01d00: v_cmp_eq_u32_e32 vcc_lo, s3, v70
    dd 0xd4410001, 0x02020ac1    ; 01d04: v_cmp_lt_i32_e64 s1, -1, v5
    dd 0xd5010003, 0x01a9ff03, 0xff800000    ; 01d0c: v_cndmask_b32_e64 v3, v3, 0xff800000, vcc_lo
    dd 0xbf8700a2    ; 01d18: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010037, 0x0005fec1, 0x80000000    ; 01d1c: v_cndmask_b32_e64 v55, -1, 0x80000000, s1
    dd 0xd44c0001, 0x02028c04    ; 01d28: v_cmp_gt_u32_e64 s1, s4, v70
    dd 0xcf252080, 0x01030137, 0x05140503    ; 01d30: v_dual_cndmask_b32 v3, 0, v3, s1 :: v_dual_bitop2_b32 v5, v55, v5 bitop3:0x14
    dd 0xd44a0001, 0x02028a03    ; 01d3c: v_cmp_eq_u32_e64 s1, s3, v69
    dd 0xbf870112    ; 01d44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010037, 0x01a90103    ; 01d48: v_cndmask_b32_e64 v55, v3, 0, vcc_lo
    dd 0xd5010004, 0x0005ff04, 0xff800000    ; 01d50: v_cndmask_b32_e64 v4, v4, 0xff800000, s1
    dd 0x7c988a04    ; 01d5c: v_cmp_gt_u32_e32 vcc_lo, s4, v69
    dd 0xbf870223    ; 01d60: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x288a6f3b    ; 01d64: v_max_u32_e32 v69, v59, v55
    dd 0x266e6f3b    ; 01d68: v_min_u32_e32 v55, v59, v55
    dd 0x02080880    ; 01d6c: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c946a03    ; 01d70: v_cmp_eq_u32_e32 vcc_lo, s3, v53
    dd 0xbf870193    ; 01d74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x26686f3a    ; 01d78: v_min_u32_e32 v52, v58, v55
    dd 0xd501003b, 0x00050104    ; 01d7c: v_cndmask_b32_e64 v59, v4, 0, s1
    dd 0xd5010005, 0x01a9ff05, 0xff800000    ; 01d84: v_cndmask_b32_e64 v5, v5, 0xff800000, vcc_lo
    dd 0xd44c0001, 0x02026a04    ; 01d90: v_cmp_gt_u32_e64 s1, s4, v53
    dd 0x286a6f3a    ; 01d98: v_max_u32_e32 v53, v58, v55
    dd 0xd61e0032, 0x04d26732    ; 01d9c: v_max3_u32 v50, v50, v51, v52
    dd 0x28727745    ; 01da4: v_max_u32_e32 v57, v69, v59
    dd 0x26767745    ; 01da8: v_min_u32_e32 v59, v69, v59
    dd 0xd5010005, 0x00060a80    ; 01dac: v_cndmask_b32_e64 v5, 0, v5, s1
    dd 0xbf870112    ; 01db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x286c7735    ; 01db8: v_max_u32_e32 v54, v53, v59
    dd 0xd5010045, 0x01a90105    ; 01dbc: v_cndmask_b32_e64 v69, v5, 0, vcc_lo
    dd 0x266a7735    ; 01dc4: v_min_u32_e32 v53, v53, v59
    dd 0xbf870122    ; 01dc8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x266e8b39    ; 01dcc: v_min_u32_e32 v55, v57, v69
    dd 0x28688b39    ; 01dd0: v_max_u32_e32 v52, v57, v69
    dd 0x26706f36    ; 01dd4: v_min_u32_e32 v56, v54, v55
    dd 0x28666f36    ; 01dd8: v_max_u32_e32 v51, v54, v55
    dd 0xbf870002    ; 01ddc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd61e0032, 0x04e26b32    ; 01de0: v_max3_u32 v50, v50, v53, v56
    dd 0x3672009f    ; 01de8: v_and_b32_e32 v57, 31, v0
    dd 0xbe900080    ; 01dec: s_mov_b32 s16, 0
    dd 0xbf870121    ; 01df0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x306c7282    ; 01df4: v_lshlrev_b32_e32 v54, 2, v57
    dd 0xd44a0001, 0x02027280    ; 01df8: v_cmp_eq_u32_e64 s1, 0, v57
    dd 0x3a6a6cc0    ; 01e00: v_xor_b32_e32 v53, 64, v54
    dd 0x3a6e6ca0    ; 01e04: v_xor_b32_e32 v55, 32, v54
    dd 0x3a706c90    ; 01e08: v_xor_b32_e32 v56, 16, v54
    dd 0xbf882f9f    ; 01e0c: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x35003435    ; 01e10: ds_bpermute_b32 v53, v53, v52
    dd 0xbfc60000    ; 01e18: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6b34    ; 01e20: v_max_u32_e32 v53, v52, v53
    dd 0xbf880f9f    ; 01e24: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003537    ; 01e28: ds_bpermute_b32 v55, v55, v53
    dd 0xbfc60000    ; 01e30: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6f35    ; 01e38: v_max_u32_e32 v53, v53, v55
    dd 0xbf880f9f    ; 01e3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003538    ; 01e40: ds_bpermute_b32 v55, v56, v53
    dd 0xbf88ff83    ; 01e48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3a706c88    ; 01e4c: v_xor_b32_e32 v56, 8, v54
    dd 0x3a6c6c84    ; 01e50: v_xor_b32_e32 v54, 4, v54
    dd 0xbfc60000    ; 01e54: s_wait_dscnt 0x0
    dd 0x286a6f35    ; 01e58: v_max_u32_e32 v53, v53, v55
    dd 0xbf880f9f    ; 01e5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003538    ; 01e60: ds_bpermute_b32 v55, v56, v53
    dd 0xbfc60000    ; 01e68: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6f35    ; 01e70: v_max_u32_e32 v53, v53, v55
    dd 0xbf880f9f    ; 01e74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x36003536    ; 01e78: ds_bpermute_b32 v54, v54, v53
    dd 0xbe822001    ; 01e80: s_and_saveexec_b32 s2, s1
    dd 0xbfa50007    ; 01e84: s_cbranch_execz 7
    dd 0xbfc60000    ; 01e88: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 01e8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x286a6d35    ; 01e90: v_max_u32_e32 v53, v53, v54
    dd 0x7e6c0280    ; 01e94: v_mov_b32_e32 v54, 0
    dd 0xbf880f9f    ; 01e98: s_wait_alu depctr_va_vdst(0)
    dd 0xd8200020, 0x00003536    ; 01e9c: ds_max_u32 v54, v53 offset:32
    dd 0x8c7e027e    ; 01ea4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 01ea8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01eac: s_barrier_signal -1
    dd 0xbf88ff83    ; 01eb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf212080, 0x0000008f, 0x3b400035    ; 01eb4: v_dual_mov_b32 v53, 0 :: v_dual_bitop2_b32 v59, 15, v0 bitop3:0x40
    dd 0xbe8200ff, 0x0000007c    ; 01ec0: s_mov_b32 s2, 0x7c
    dd 0xbf870009    ; 01ec8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf4100c1, 0x00320002, 0x47004438    ; 01ecc: v_dual_add_nc_u32 v56, -1, v50 :: v_dual_add_nc_u32 v71, s2, v68
    dd 0x4a9088ff, 0x00000078    ; 01ed8: v_add_nc_u32_e32 v72, 0x78, v68
    dd 0x4a9488ff, 0x00000070    ; 01ee0: v_add_nc_u32_e32 v74, 0x70, v68
    dd 0xca2000c1, 0x3a4a88ff, 0x00000060    ; 01ee8: v_dual_mov_b32 v58, -1 :: v_dual_add_nc_u32 v75, 0x60, v68
    dd 0x841e1281    ; 01ef4: s_lshl_b32 s30, 1, s18
    dd 0xcf4100c1, 0x003400c1, 0x37003336    ; 01ef8: v_dual_add_nc_u32 v54, -1, v52 :: v_dual_add_nc_u32 v55, -1, v51
    dd 0xd44c0006, 0x02027282    ; 01f04: v_cmp_gt_u32_e64 s6, 2, v57
    dd 0xd44c0005, 0x02027284    ; 01f0c: v_cmp_gt_u32_e64 s5, 4, v57
    dd 0xd44c0004, 0x02027288    ; 01f14: v_cmp_gt_u32_e64 s4, 8, v57
    dd 0xd6340545, 0x8bfd8144, 0x0000007c    ; 01f1c: v_bitop3_b32 v69, v68, 64, 0x7c bitop3:0x6c
    dd 0xbf94ffff    ; 01f28: s_barrier_wait 0xffff
    dd 0xbf889f9f    ; 01f2c: s_wait_alu depctr_va_vdst(9)
    dd 0xd8d80020, 0x46000035    ; 01f30: ds_load_b32 v70, v53 offset:32
    dd 0xd44c0003, 0x02027290    ; 01f38: v_cmp_gt_u32_e64 s3, 16, v57
    dd 0xd44a0002, 0x0202729f    ; 01f40: v_cmp_eq_u32_e64 s2, 31, v57
    dd 0xd44a0007, 0x020200ff, 0x000000ff    ; 01f48: v_cmp_eq_u32_e64 s7, 0xff, v0
    dd 0xbe8800ff, 0x0000007c    ; 01f54: s_mov_b32 s8, 0x7c
    dd 0xbf870009    ; 01f5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212081, 0x00000008, 0x49404739    ; 01f60: v_dual_mov_b32 v57, 1 :: v_dual_bitop2_b32 v73, s8, v71 bitop3:0x40
    dd 0x369090ff, 0x0000007c    ; 01f6c: v_and_b32_e32 v72, 0x7c, v72
    dd 0x368e94ff, 0x0000007c    ; 01f74: v_and_b32_e32 v71, 0x7c, v74
    dd 0x169476ff, 0x00000404    ; 01f7c: v_mul_u32_u24_e32 v74, 0x404, v59
    dd 0x81081e13    ; 01f84: s_add_co_i32 s8, s19, s30
    dd 0xbe8d0091    ; 01f88: s_mov_b32 s13, 17
    dd 0x850b8108    ; 01f8c: s_lshr_b32 s11, s8, 1
    dd 0xbe890080    ; 01f90: s_mov_b32 s9, 0
    dd 0xbfc60000    ; 01f94: s_wait_dscnt 0x0
    dd 0x7e4a0546    ; 01f98: v_readfirstlane_b32 s37, v70
    dd 0x368c96ff, 0x0000007c    ; 01f9c: v_and_b32_e32 v70, 0x7c, v75
    dd 0xbe8c0025    ; 01fa4: s_mov_b32 s12, s37
    dd 0xbfa00007    ; 01fa8: s_branch 7
    dd 0x84080d08    ; 01fac: s_lshl_b32 s8, s8, s13
    dd 0x810dc80d    ; 01fb0: s_add_co_i32 s13, s13, -8
    dd 0x818c080c    ; 01fb4: s_sub_co_i32 s12, s12, s8
    dd 0xbe8800c1    ; 01fb8: s_mov_b32 s8, -1
    dd 0xbf870009    ; 01fbc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a087e    ; 01fc0: s_and_b32 vcc_lo, exec_lo, s8
    dd 0xbfa30145    ; 01fc4: s_cbranch_vccz 325
    dd 0x4c76680c    ; 01fc8: v_sub_nc_u32_e32 v59, s12, v52
    dd 0xd44c0008, 0x02026c0c    ; 01fcc: v_cmp_gt_u32_e64 s8, s12, v54
    dd 0xbf870092    ; 01fd4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3276760d    ; 01fd8: v_lshrrev_b32_e32 v59, s13, v59
    dd 0x7c9876ff, 0x00000100    ; 01fdc: v_cmp_gt_u32_e32 vcc_lo, 0x100, v59
    dd 0x8b0f6a08    ; 01fe4: s_and_b32 s15, s8, vcc_lo
    dd 0xbf870009    ; 01fe8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200f    ; 01fec: s_and_saveexec_b32 s8, s15
    dd 0xd646003b, 0x0529053b    ; 01ff0: v_lshl_add_u32 v59, v59, 2, v74
    dd 0xbf880f9f    ; 01ff8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x0000393b    ; 01ffc: ds_add_u32 v59, v57 offset:4144
    dd 0x8c7e087e    ; 02004: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf88ff83    ; 02008: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c76660c    ; 0200c: v_sub_nc_u32_e32 v59, s12, v51
    dd 0xd44c0008, 0x02026e0c    ; 02010: v_cmp_gt_u32_e64 s8, s12, v55
    dd 0xbf870092    ; 02018: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3276760d    ; 0201c: v_lshrrev_b32_e32 v59, s13, v59
    dd 0x7c9876ff, 0x00000100    ; 02020: v_cmp_gt_u32_e32 vcc_lo, 0x100, v59
    dd 0x8b0f6a08    ; 02028: s_and_b32 s15, s8, vcc_lo
    dd 0xbf870009    ; 0202c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200f    ; 02030: s_and_saveexec_b32 s8, s15
    dd 0xd646003b, 0x0529053b    ; 02034: v_lshl_add_u32 v59, v59, 2, v74
    dd 0xbf880f9f    ; 0203c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x0000393b    ; 02040: ds_add_u32 v59, v57 offset:4144
    dd 0x8c7e087e    ; 02048: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf88ff83    ; 0204c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c76640c    ; 02050: v_sub_nc_u32_e32 v59, s12, v50
    dd 0xd44c0008, 0x0202700c    ; 02054: v_cmp_gt_u32_e64 s8, s12, v56
    dd 0xbf870092    ; 0205c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3276760d    ; 02060: v_lshrrev_b32_e32 v59, s13, v59
    dd 0x7c9876ff, 0x00000100    ; 02064: v_cmp_gt_u32_e32 vcc_lo, 0x100, v59
    dd 0x8b0f6a08    ; 0206c: s_and_b32 s15, s8, vcc_lo
    dd 0xbf870009    ; 02070: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200f    ; 02074: s_and_saveexec_b32 s8, s15
    dd 0xd646003b, 0x0529053b    ; 02078: v_lshl_add_u32 v59, v59, 2, v74
    dd 0xbf880f9f    ; 02080: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x0000393b    ; 02084: ds_add_u32 v59, v57 offset:4144
    dd 0x8c7e087e    ; 0208c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 02090: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02094: s_barrier_signal -1
    dd 0x7e100500    ; 02098: v_readfirstlane_b32 s8, v0
    dd 0x850f8508    ; 0209c: s_lshr_b32 s15, s8, 5
    dd 0xbf94ffff    ; 020a0: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 020a4: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81030, 0x3b000044    ; 020a8: ds_load_b32 v59, v68 offset:4144
    dd 0xd8d81434, 0x4b000044    ; 020b0: ds_load_b32 v75, v68 offset:5172
    dd 0xd8d81838, 0x4c000044    ; 020b8: ds_load_b32 v76, v68 offset:6200
    dd 0xd8d81c3c, 0x4d000044    ; 020c0: ds_load_b32 v77, v68 offset:7228
    dd 0xd8d82040, 0x4e000044    ; 020c8: ds_load_b32 v78, v68 offset:8256
    dd 0xd8d82444, 0x4f000044    ; 020d0: ds_load_b32 v79, v68 offset:9284
    dd 0xd8d82848, 0x50000044    ; 020d8: ds_load_b32 v80, v68 offset:10312
    dd 0xd8d82c4c, 0x51000044    ; 020e0: ds_load_b32 v81, v68 offset:11340
    dd 0xbfc60006    ; 020e8: s_wait_dscnt 0x6
    dd 0x4a76774b    ; 020ec: v_add_nc_u32_e32 v59, v75, v59
    dd 0xbf880f9f    ; 020f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83050, 0x4b000044    ; 020f4: ds_load_b32 v75, v68 offset:12368
    dd 0xd8d83454, 0x52000044    ; 020fc: ds_load_b32 v82, v68 offset:13396
    dd 0xbfc60006    ; 02104: s_wait_dscnt 0x6
    dd 0xd655003b, 0x0536774c    ; 02108: v_add3_u32 v59, v76, v59, v77
    dd 0xbf880f9f    ; 02110: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83858, 0x4c000044    ; 02114: ds_load_b32 v76, v68 offset:14424
    dd 0xd8d83c5c, 0x4d000044    ; 0211c: ds_load_b32 v77, v68 offset:15452
    dd 0xbfc60006    ; 02124: s_wait_dscnt 0x6
    dd 0xd655003b, 0x053e774e    ; 02128: v_add3_u32 v59, v78, v59, v79
    dd 0xbf880f9f    ; 02130: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84060, 0x4e000044    ; 02134: ds_load_b32 v78, v68 offset:16480
    dd 0xd8d84464, 0x4f000044    ; 0213c: ds_load_b32 v79, v68 offset:17508
    dd 0xd8d84868, 0x53000044    ; 02144: ds_load_b32 v83, v68 offset:18536
    dd 0xd8d84c6c, 0x54000044    ; 0214c: ds_load_b32 v84, v68 offset:19564
    dd 0xd8341030, 0x00003544    ; 02154: ds_store_b32 v68, v53 offset:4144
    dd 0xd8341434, 0x00003544    ; 0215c: ds_store_b32 v68, v53 offset:5172
    dd 0xd8341838, 0x00003544    ; 02164: ds_store_b32 v68, v53 offset:6200
    dd 0xd8341c3c, 0x00003544    ; 0216c: ds_store_b32 v68, v53 offset:7228
    dd 0xd8342040, 0x00003544    ; 02174: ds_store_b32 v68, v53 offset:8256
    dd 0xd8342444, 0x00003544    ; 0217c: ds_store_b32 v68, v53 offset:9284
    dd 0xd8342848, 0x00003544    ; 02184: ds_store_b32 v68, v53 offset:10312
    dd 0xd8342c4c, 0x00003544    ; 0218c: ds_store_b32 v68, v53 offset:11340
    dd 0xd8343050, 0x00003544    ; 02194: ds_store_b32 v68, v53 offset:12368
    dd 0xd8343454, 0x00003544    ; 0219c: ds_store_b32 v68, v53 offset:13396
    dd 0xd8343858, 0x00003544    ; 021a4: ds_store_b32 v68, v53 offset:14424
    dd 0xd8343c5c, 0x00003544    ; 021ac: ds_store_b32 v68, v53 offset:15452
    dd 0xd8344060, 0x00003544    ; 021b4: ds_store_b32 v68, v53 offset:16480
    dd 0xd8344464, 0x00003544    ; 021bc: ds_store_b32 v68, v53 offset:17508
    dd 0xd8344868, 0x00003544    ; 021c4: ds_store_b32 v68, v53 offset:18536
    dd 0xd8344c6c, 0x00003544    ; 021cc: ds_store_b32 v68, v53 offset:19564
    dd 0xbfc60018    ; 021d4: s_wait_dscnt 0x18
    dd 0xd655003b, 0x05467750    ; 021d8: v_add3_u32 v59, v80, v59, v81
    dd 0xbfc60016    ; 021e0: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 021e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655003b, 0x054a774b    ; 021e8: v_add3_u32 v59, v75, v59, v82
    dd 0xbfc60014    ; 021f0: s_wait_dscnt 0x14
    dd 0xd655003b, 0x0536774c    ; 021f4: v_add3_u32 v59, v76, v59, v77
    dd 0xbfc60012    ; 021fc: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 02200: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655003b, 0x053e774e    ; 02204: v_add3_u32 v59, v78, v59, v79
    dd 0xbfc60010    ; 0220c: s_wait_dscnt 0x10
    dd 0xd655003b, 0x05527753    ; 02210: v_add3_u32 v59, v83, v59, v84
    dd 0xbf880f9f    ; 02218: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4b003b49    ; 0221c: ds_bpermute_b32 v75, v73, v59
    dd 0xbfc60000    ; 02224: s_wait_dscnt 0x0
    dd 0xd501004b, 0x0005014b    ; 02228: v_cndmask_b32_e64 v75, v75, 0, s1
    dd 0xbf870001    ; 02230: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96774b    ; 02234: v_add_nc_u32_e32 v75, v75, v59
    dd 0xbf880f9f    ; 02238: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b48    ; 0223c: ds_bpermute_b32 v76, v72, v75
    dd 0xbfc60000    ; 02244: s_wait_dscnt 0x0
    dd 0xd501004c, 0x0019014c    ; 02248: v_cndmask_b32_e64 v76, v76, 0, s6
    dd 0xbf88ff83    ; 02250: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02254: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 02258: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbf880f9f    ; 0225c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b47    ; 02260: ds_bpermute_b32 v76, v71, v75
    dd 0xbfc60000    ; 02268: s_wait_dscnt 0x0
    dd 0xd501004c, 0x0015014c    ; 0226c: v_cndmask_b32_e64 v76, v76, 0, s5
    dd 0xbf88ff83    ; 02274: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02278: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 0227c: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbf880f9f    ; 02280: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b46    ; 02284: ds_bpermute_b32 v76, v70, v75
    dd 0xbfc60000    ; 0228c: s_wait_dscnt 0x0
    dd 0xd501004c, 0x0011014c    ; 02290: v_cndmask_b32_e64 v76, v76, 0, s4
    dd 0xbf88ff83    ; 02298: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0229c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 022a0: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbf880f9f    ; 022a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x4c004b45    ; 022a8: ds_bpermute_b32 v76, v69, v75
    dd 0xbfc60000    ; 022b0: s_wait_dscnt 0x0
    dd 0xd501004c, 0x000d014c    ; 022b4: v_cndmask_b32_e64 v76, v76, 0, s3
    dd 0xbf88ff83    ; 022bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 022c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a96974c    ; 022c4: v_add_nc_u32_e32 v75, v76, v75
    dd 0xbe982002    ; 022c8: s_and_saveexec_b32 s24, s2
    dd 0x8419820f    ; 022cc: s_lshl_b32 s25, s15, 2
    dd 0xbf870009    ; 022d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e980219    ; 022d4: v_mov_b32_e32 v76, s25
    dd 0xbf880f9f    ; 022d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004b4c    ; 022dc: ds_store_b32 v76, v75
    dd 0x8c7e187e    ; 022e4: s_or_b32 exec_lo, exec_lo, s24
    dd 0xbfc60000    ; 022e8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 022ec: s_barrier_signal -1
    dd 0xbf07800f    ; 022f0: s_cmp_lg_u32 s15, 0
    dd 0x986a80c1    ; 022f4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 022f8: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 022fc: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 02300: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x4c000035    ; 02304: ds_load_b128 v[76:79], v53
    dd 0xdbf80010, 0x50000035    ; 0230c: ds_load_b96 v[80:82], v53 offset:16
    dd 0xbfc60001    ; 02314: s_wait_dscnt 0x1
    dd 0x02989880    ; 02318: v_cndmask_b32_e32 v76, 0, v76, vcc_lo
    dd 0x986a80c1    ; 0231c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 02320: s_cmp_gt_u32 s8, 0x5f
    dd 0x029a9a80    ; 02328: v_cndmask_b32_e32 v77, 0, v77, vcc_lo
    dd 0x986a80c1    ; 0232c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 02330: s_cmp_gt_u32 s8, 0x7f
    dd 0x029c9c80    ; 02338: v_cndmask_b32_e32 v78, 0, v78, vcc_lo
    dd 0x986a80c1    ; 0233c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca609e80, 0x4d4c994d    ; 02340: v_dual_cndmask_b32 v77, 0, v79 :: v_dual_add_nc_u32 v76, v77, v76
    dd 0xbf08ff08, 0x0000009f    ; 02348: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 02350: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 02354: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 02358: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf40914c, 0x004e0080, 0x4e6a504c    ; 0235c: v_dual_add_nc_u32 v76, v76, v78 :: v_dual_cndmask_b32 v78, 0, v80, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 02368: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 02370: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a989b4c    ; 02374: v_add_nc_u32_e32 v76, v76, v77
    dd 0x029aa280    ; 02378: v_cndmask_b32_e32 v77, 0, v81, vcc_lo
    dd 0xbf08ff08, 0x000000df    ; 0237c: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 02384: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 02388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a989d4c    ; 0238c: v_add_nc_u32_e32 v76, v76, v78
    dd 0xcf250080, 0x6a52014c, 0x4c004d4e    ; 02390: v_dual_cndmask_b32 v78, 0, v82, vcc_lo :: v_dual_add_nc_u32 v76, v76, v77
    dd 0xbf870091    ; 0239c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655004b, 0x052e9d4c    ; 023a0: v_add3_u32 v75, v76, v78, v75
    dd 0x4c96774b    ; 023a8: v_sub_nc_u32_e32 v75, v75, v59
    dd 0xbf870091    ; 023ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a969609    ; 023b0: v_add_nc_u32_e32 v75, s9, v75
    dd 0x4a76774b    ; 023b4: v_add_nc_u32_e32 v59, v75, v59
    dd 0x7c989613    ; 023b8: v_cmp_gt_u32_e32 vcc_lo, s19, v75
    dd 0xbf870002    ; 023bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44b0008, 0x02027613    ; 023c0: v_cmp_le_u32_e64 s8, s19, v59
    dd 0xd44c0009, 0x02027613    ; 023c8: v_cmp_gt_u32_e64 s9, s19, v59
    dd 0x8b0f086a    ; 023d0: s_and_b32 s15, vcc_lo, s8
    dd 0x8c086a09    ; 023d4: s_or_b32 s8, s9, vcc_lo
    dd 0xbe89200f    ; 023d8: s_and_saveexec_b32 s9, s15
    dd 0xbfa5000c    ; 023dc: s_cbranch_execz 12
    dd 0xbf08870d    ; 023e0: s_cmp_gt_u32 s13, 7
    dd 0x980f1e0b    ; 023e4: s_cselect_b32 s15, s11, s30
    dd 0x91087e08    ; 023e8: s_and_not1_b32 s8, s8, exec_lo
    dd 0x7c98760f    ; 023ec: v_cmp_gt_u32_e32 vcc_lo, s15, v59
    dd 0xd5207c3b, 0x01aa0080    ; 023f0: v_add_co_ci_u32_e64 v59, null, 0, v0, vcc_lo
    dd 0xbf886f9f    ; 023f8: s_wait_alu depctr_va_vdst(6)
    dd 0xd834002c, 0x00004b35    ; 023fc: ds_store_b32 v53, v75 offset:44
    dd 0xbf880f9f    ; 02404: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380a09, 0x00003b35    ; 02408: ds_store_2addr_b32 v53, v59, v0 offset0:9 offset1:10
    dd 0x8c7e097e    ; 02410: s_or_b32 exec_lo, exec_lo, s9
    dd 0x8b090807    ; 02414: s_and_b32 s9, s7, s8
    dd 0xbf870009    ; 02418: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0241c: s_and_saveexec_b32 s8, s9
    dd 0xd8340024, 0x00003a35    ; 02420: ds_store_b32 v53, v58 offset:36
    dd 0x8c7e087e    ; 02428: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 0242c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02430: s_barrier_signal -1
    dd 0xbf94ffff    ; 02434: s_barrier_wait 0xffff
    dd 0xbf886f9f    ; 02438: s_wait_alu depctr_va_vdst(6)
    dd 0xd8dc0a09, 0x4c000035    ; 0243c: ds_load_2addr_b32 v[76:77], v53 offset0:9 offset1:10
    dd 0xbf880f87    ; 02444: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xd8d8002c, 0x3b000035    ; 02448: ds_load_b32 v59, v53 offset:44
    dd 0xbfc60001    ; 02450: s_wait_dscnt 0x1
    dd 0x7e10054c    ; 02454: v_readfirstlane_b32 s8, v76
    dd 0x7e1e054d    ; 02458: v_readfirstlane_b32 s15, v77
    dd 0xbfc60000    ; 0245c: s_wait_dscnt 0x0
    dd 0x7e12053b    ; 02460: v_readfirstlane_b32 s9, v59
    dd 0xbf07c108    ; 02464: s_cmp_lg_u32 s8, -1
    dd 0xbfa10011    ; 02468: s_cbranch_scc0 17
    dd 0xbf070f08    ; 0246c: s_cmp_lg_u32 s8, s15
    dd 0x980f80c1    ; 02470: s_cselect_b32 s15, -1, 0
    dd 0xbf0a880d    ; 02474: s_cmp_lt_u32 s13, 8
    dd 0x981880c1    ; 02478: s_cselect_b32 s24, -1, 0
    dd 0xbf870499    ; 0247c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0f180f    ; 02480: s_or_b32 s15, s15, s24
    dd 0x8b6a0f7e    ; 02484: s_and_b32 vcc_lo, exec_lo, s15
    dd 0xbfa3fec8    ; 02488: s_cbranch_vccz 65224
    dd 0xbf078008    ; 0248c: s_cmp_lg_u32 s8, 0
    dd 0xbfa1000f    ; 02490: s_cbranch_scc0 15
    dd 0x84080d08    ; 02494: s_lshl_b32 s8, s8, s13
    dd 0xbf8704b9    ; 02498: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x810fc108    ; 0249c: s_add_co_i32 s15, s8, -1
    dd 0xbe880080    ; 024a0: s_mov_b32 s8, 0
    dd 0x8a900f0c    ; 024a4: s_max_u32 s16, s12, s15
    dd 0x81900f10    ; 024a8: s_sub_co_i32 s16, s16, s15
    dd 0xbfa0fec3    ; 024ac: s_branch 65219
    dd 0xbf06980d    ; 024b0: s_cmp_eq_u32 s13, 24
    dd 0xbe8d0098    ; 024b4: s_mov_b32 s13, 24
    dd 0xbfa10003    ; 024b8: s_cbranch_scc0 3
    dd 0xbe900080    ; 024bc: s_mov_b32 s16, 0
    dd 0xbe880080    ; 024c0: s_mov_b32 s8, 0
    dd 0xbfa0febd    ; 024c4: s_branch 65213
    dd 0xbe890080    ; 024c8: s_mov_b32 s9, 0
    dd 0xbfa0feba    ; 024cc: s_branch 65210
    dd 0x8110810c    ; 024d0: s_add_co_i32 s16, s12, 1
    dd 0xbe880080    ; 024d4: s_mov_b32 s8, 0
    dd 0xbfa0feb8    ; 024d8: s_branch 65208
    dd 0x8aa68110    ; 024dc: s_max_u32 s38, s16, 1
    dd 0x8408820a    ; 024e0: s_lshl_b32 s8, s10, 2
    dd 0x9824c180    ; 024e4: s_cselect_b32 s36, 0, -1
    dd 0xbf870009    ; 024e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a247e    ; 024ec: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa40d48    ; 024f0: s_cbranch_vccnz 3400
    dd 0xbfc00001    ; 024f4: s_wait_loadcnt 0x1
    dd 0x7c965c26    ; 024f8: v_cmp_le_u32_e32 vcc_lo, s38, v46
    dd 0xd658003b, 0x02010080    ; 024fc: v_or3_b32 v59, 0, 0, 0
    dd 0xd5010032, 0x01a90280    ; 02504: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c985e26    ; 0250c: v_cmp_gt_u32_e32 vcc_lo, s38, v47
    dd 0xd5010033, 0x01a90082    ; 02510: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c986026    ; 02518: v_cmp_gt_u32_e32 vcc_lo, s38, v48
    dd 0xbf8700c2    ; 0251c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x38646533    ; 02520: v_or_b32_e32 v50, v51, v50
    dd 0xd5010033, 0x01a90084    ; 02524: v_cndmask_b32_e64 v51, 4, 0, vcc_lo
    dd 0x7c986226    ; 0252c: v_cmp_gt_u32_e32 vcc_lo, s38, v49
    dd 0xd5010034, 0x01a90088    ; 02530: v_cndmask_b32_e64 v52, 8, 0, vcc_lo
    dd 0xd658003a, 0x04d26533    ; 02538: v_or3_b32 v58, v51, v50, v52
    dd 0xbf088408    ; 02540: s_cmp_gt_u32 s8, 4
    dd 0x982380c1    ; 02544: s_cselect_b32 s35, -1, 0
    dd 0xbf0a8508    ; 02548: s_cmp_lt_u32 s8, 5
    dd 0xbfa20019    ; 0254c: s_cbranch_scc1 25
    dd 0xbfc00000    ; 02550: s_wait_loadcnt 0x0
    dd 0x7c985426    ; 02554: v_cmp_gt_u32_e32 vcc_lo, s38, v42
    dd 0xbf88ff83    ; 02558: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 0255c: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a90090    ; 02564: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c985626    ; 0256c: v_cmp_gt_u32_e32 vcc_lo, s38, v43
    dd 0xbf870153    ; 02570: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 02574: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900a0    ; 0257c: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c985826    ; 02584: v_cmp_gt_u32_e32 vcc_lo, s38, v44
    dd 0xd5010034, 0x01a900c0    ; 02588: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c985a26    ; 02590: v_cmp_gt_u32_e32 vcc_lo, s38, v45
    dd 0xd6580032, 0x04d26732    ; 02594: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 0259c: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xbf870001    ; 025a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 025ac: v_or3_b32 v58, v50, v51, v58
    dd 0xbf088808    ; 025b4: s_cmp_gt_u32 s8, 8
    dd 0x982280c1    ; 025b8: s_cselect_b32 s34, -1, 0
    dd 0xbf0a8908    ; 025bc: s_cmp_lt_u32 s8, 9
    dd 0xbfa200ab    ; 025c0: s_cbranch_scc1 171
    dd 0xbfc00001    ; 025c4: s_wait_loadcnt 0x1
    dd 0x7c984c26    ; 025c8: v_cmp_gt_u32_e32 vcc_lo, s38, v38
    dd 0xbf88ff83    ; 025cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 025d0: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 025d8: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c984e26    ; 025e4: v_cmp_gt_u32_e32 vcc_lo, s38, v39
    dd 0xbf870153    ; 025e8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 025ec: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 025f4: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c985026    ; 02600: v_cmp_gt_u32_e32 vcc_lo, s38, v40
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 02604: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c985226    ; 02610: v_cmp_gt_u32_e32 vcc_lo, s38, v41
    dd 0xd6580032, 0x04d26732    ; 02614: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 0261c: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xbf870001    ; 02628: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 0262c: v_or3_b32 v58, v50, v51, v58
    dd 0xbf088c08    ; 02634: s_cmp_gt_u32 s8, 12
    dd 0x982180c1    ; 02638: s_cselect_b32 s33, -1, 0
    dd 0xbf0a8d08    ; 0263c: s_cmp_lt_u32 s8, 13
    dd 0xbfa1008f    ; 02640: s_cbranch_scc0 143
    dd 0xbf089008    ; 02644: s_cmp_gt_u32 s8, 16
    dd 0x981f80c1    ; 02648: s_cselect_b32 s31, -1, 0
    dd 0xbf0a9108    ; 0264c: s_cmp_lt_u32 s8, 17
    dd 0xbfa200ab    ; 02650: s_cbranch_scc1 171
    dd 0xbfc00001    ; 02654: s_wait_loadcnt 0x1
    dd 0x7c983c26    ; 02658: v_cmp_gt_u32_e32 vcc_lo, s38, v30
    dd 0xbf88ff83    ; 0265c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 02660: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00010000    ; 02668: v_cndmask_b32_e64 v50, 0x10000, 0, vcc_lo
    dd 0x7c983e26    ; 02674: v_cmp_gt_u32_e32 vcc_lo, s38, v31
    dd 0xbf870153    ; 02678: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 0267c: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00020000    ; 02684: v_cndmask_b32_e64 v51, 0x20000, 0, vcc_lo
    dd 0x7c984026    ; 02690: v_cmp_gt_u32_e32 vcc_lo, s38, v32
    dd 0xd5010034, 0x01a900ff, 0x00040000    ; 02694: v_cndmask_b32_e64 v52, 0x40000, 0, vcc_lo
    dd 0x7c984226    ; 026a0: v_cmp_gt_u32_e32 vcc_lo, s38, v33
    dd 0xd6580032, 0x04d26732    ; 026a4: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00080000    ; 026ac: v_cndmask_b32_e64 v51, 0x80000, 0, vcc_lo
    dd 0xbf870001    ; 026b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 026bc: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089408    ; 026c4: s_cmp_gt_u32 s8, 20
    dd 0x981d80c1    ; 026c8: s_cselect_b32 s29, -1, 0
    dd 0xbf0a9508    ; 026cc: s_cmp_lt_u32 s8, 21
    dd 0xbfa1008f    ; 026d0: s_cbranch_scc0 143
    dd 0xbf089808    ; 026d4: s_cmp_gt_u32 s8, 24
    dd 0x981c80c1    ; 026d8: s_cselect_b32 s28, -1, 0
    dd 0xbf0a9908    ; 026dc: s_cmp_lt_u32 s8, 25
    dd 0xbfa200ab    ; 026e0: s_cbranch_scc1 171
    dd 0xbfc00001    ; 026e4: s_wait_loadcnt 0x1
    dd 0x7c982c26    ; 026e8: v_cmp_gt_u32_e32 vcc_lo, s38, v22
    dd 0xbf88ff83    ; 026ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 026f0: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x01000000    ; 026f8: v_cndmask_b32_e64 v50, 0x1000000, 0, vcc_lo
    dd 0x7c982e26    ; 02704: v_cmp_gt_u32_e32 vcc_lo, s38, v23
    dd 0xbf870153    ; 02708: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 0270c: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x02000000    ; 02714: v_cndmask_b32_e64 v51, 0x2000000, 0, vcc_lo
    dd 0x7c983026    ; 02720: v_cmp_gt_u32_e32 vcc_lo, s38, v24
    dd 0xd5010034, 0x01a900ff, 0x04000000    ; 02724: v_cndmask_b32_e64 v52, 0x4000000, 0, vcc_lo
    dd 0x7c983226    ; 02730: v_cmp_gt_u32_e32 vcc_lo, s38, v25
    dd 0xd6580032, 0x04d26732    ; 02734: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x08000000    ; 0273c: v_cndmask_b32_e64 v51, 0x8000000, 0, vcc_lo
    dd 0xbf870001    ; 02748: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 0274c: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089c08    ; 02754: s_cmp_gt_u32 s8, 28
    dd 0x981b80c1    ; 02758: s_cselect_b32 s27, -1, 0
    dd 0xbf0a9d08    ; 0275c: s_cmp_lt_u32 s8, 29
    dd 0xbfa1008f    ; 02760: s_cbranch_scc0 143
    dd 0xbf08a008    ; 02764: s_cmp_gt_u32 s8, 32
    dd 0x981a80c1    ; 02768: s_cselect_b32 s26, -1, 0
    dd 0xbf0aa108    ; 0276c: s_cmp_lt_u32 s8, 33
    dd 0xbfa200aa    ; 02770: s_cbranch_scc1 170
    dd 0xbfc00001    ; 02774: s_wait_loadcnt 0x1
    dd 0x7c961c26    ; 02778: v_cmp_le_u32_e32 vcc_lo, s38, v14
    dd 0xd5010032, 0x01a90280    ; 0277c: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c981e26    ; 02784: v_cmp_gt_u32_e32 vcc_lo, s38, v15
    dd 0xd5010033, 0x01a90082    ; 02788: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c982026    ; 02790: v_cmp_gt_u32_e32 vcc_lo, s38, v16
    dd 0xd5010034, 0x01a90084    ; 02794: v_cndmask_b32_e64 v52, 4, 0, vcc_lo
    dd 0x7c982226    ; 0279c: v_cmp_gt_u32_e32 vcc_lo, s38, v17
    dd 0xbf870132    ; 027a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 027a4: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a90088    ; 027ac: v_cndmask_b32_e64 v51, 8, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 027b4: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 027bc: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 027c4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 027c8: v_or3_b32 v58, v52, 0, v58
    dd 0xbf08a408    ; 027d0: s_cmp_gt_u32 s8, 36
    dd 0x981980c1    ; 027d4: s_cselect_b32 s25, -1, 0
    dd 0xbf0aa508    ; 027d8: s_cmp_lt_u32 s8, 37
    dd 0xbfa10093    ; 027dc: s_cbranch_scc0 147
    dd 0xbf08a808    ; 027e0: s_cmp_gt_u32 s8, 40
    dd 0x981880c1    ; 027e4: s_cselect_b32 s24, -1, 0
    dd 0xbf0aa908    ; 027e8: s_cmp_lt_u32 s8, 41
    dd 0xbfa200ab    ; 027ec: s_cbranch_scc1 171
    dd 0xbfc00001    ; 027f0: s_wait_loadcnt 0x1
    dd 0x7c980c26    ; 027f4: v_cmp_gt_u32_e32 vcc_lo, s38, v6
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 027f8: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c980e26    ; 02804: v_cmp_gt_u32_e32 vcc_lo, s38, v7
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 02808: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c981026    ; 02814: v_cmp_gt_u32_e32 vcc_lo, s38, v8
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 02818: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c981226    ; 02824: v_cmp_gt_u32_e32 vcc_lo, s38, v9
    dd 0xbf870132    ; 02828: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 0282c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 02834: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 02840: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 02848: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 02850: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 02854: v_or3_b32 v58, v52, 0, v58
    dd 0xbf08ac08    ; 0285c: s_cmp_gt_u32 s8, 44
    dd 0x980f80c1    ; 02860: s_cselect_b32 s15, -1, 0
    dd 0xbf0aad08    ; 02864: s_cmp_lt_u32 s8, 45
    dd 0xbfa10090    ; 02868: s_cbranch_scc0 144
    dd 0xbfa000aa    ; 0286c: s_branch 170
    dd 0xbf088c08    ; 02870: s_cmp_gt_u32 s8, 12
    dd 0x982180c1    ; 02874: s_cselect_b32 s33, -1, 0
    dd 0xbf0a8d08    ; 02878: s_cmp_lt_u32 s8, 13
    dd 0xbfa2ff71    ; 0287c: s_cbranch_scc1 65393
    dd 0xbfc00000    ; 02880: s_wait_loadcnt 0x0
    dd 0x7c984426    ; 02884: v_cmp_gt_u32_e32 vcc_lo, s38, v34
    dd 0xbf88ff83    ; 02888: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 0288c: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 02894: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c984626    ; 028a0: v_cmp_gt_u32_e32 vcc_lo, s38, v35
    dd 0xbf870153    ; 028a4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 028a8: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 028b0: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c984826    ; 028bc: v_cmp_gt_u32_e32 vcc_lo, s38, v36
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 028c0: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c984a26    ; 028cc: v_cmp_gt_u32_e32 vcc_lo, s38, v37
    dd 0xd6580032, 0x04d26732    ; 028d0: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 028d8: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xbf870001    ; 028e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 028e8: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089008    ; 028f0: s_cmp_gt_u32 s8, 16
    dd 0x981f80c1    ; 028f4: s_cselect_b32 s31, -1, 0
    dd 0xbf0a9108    ; 028f8: s_cmp_lt_u32 s8, 17
    dd 0xbfa1ff55    ; 028fc: s_cbranch_scc0 65365
    dd 0xbf089408    ; 02900: s_cmp_gt_u32 s8, 20
    dd 0x981d80c1    ; 02904: s_cselect_b32 s29, -1, 0
    dd 0xbf0a9508    ; 02908: s_cmp_lt_u32 s8, 21
    dd 0xbfa2ff71    ; 0290c: s_cbranch_scc1 65393
    dd 0xbfc00000    ; 02910: s_wait_loadcnt 0x0
    dd 0x7c983426    ; 02914: v_cmp_gt_u32_e32 vcc_lo, s38, v26
    dd 0xbf88ff83    ; 02918: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 0291c: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00100000    ; 02924: v_cndmask_b32_e64 v50, 0x100000, 0, vcc_lo
    dd 0x7c983626    ; 02930: v_cmp_gt_u32_e32 vcc_lo, s38, v27
    dd 0xbf870153    ; 02934: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 02938: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x00200000    ; 02940: v_cndmask_b32_e64 v51, 0x200000, 0, vcc_lo
    dd 0x7c983826    ; 0294c: v_cmp_gt_u32_e32 vcc_lo, s38, v28
    dd 0xd5010034, 0x01a900ff, 0x00400000    ; 02950: v_cndmask_b32_e64 v52, 0x400000, 0, vcc_lo
    dd 0x7c983a26    ; 0295c: v_cmp_gt_u32_e32 vcc_lo, s38, v29
    dd 0xd6580032, 0x04d26732    ; 02960: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00800000    ; 02968: v_cndmask_b32_e64 v51, 0x800000, 0, vcc_lo
    dd 0xbf870001    ; 02974: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 02978: v_or3_b32 v58, v50, v51, v58
    dd 0xbf089808    ; 02980: s_cmp_gt_u32 s8, 24
    dd 0x981c80c1    ; 02984: s_cselect_b32 s28, -1, 0
    dd 0xbf0a9908    ; 02988: s_cmp_lt_u32 s8, 25
    dd 0xbfa1ff55    ; 0298c: s_cbranch_scc0 65365
    dd 0xbf089c08    ; 02990: s_cmp_gt_u32 s8, 28
    dd 0x981b80c1    ; 02994: s_cselect_b32 s27, -1, 0
    dd 0xbf0a9d08    ; 02998: s_cmp_lt_u32 s8, 29
    dd 0xbfa2ff71    ; 0299c: s_cbranch_scc1 65393
    dd 0xbfc00000    ; 029a0: s_wait_loadcnt 0x0
    dd 0x7c982426    ; 029a4: v_cmp_gt_u32_e32 vcc_lo, s38, v18
    dd 0xbf88ff83    ; 029a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6580035, 0x02010080    ; 029ac: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x10000000    ; 029b4: v_cndmask_b32_e64 v50, 0x10000000, 0, vcc_lo
    dd 0x7c982626    ; 029c0: v_cmp_gt_u32_e32 vcc_lo, s38, v19
    dd 0xbf870153    ; 029c4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd658003b, 0x04ed0135    ; 029c8: v_or3_b32 v59, v53, 0, v59
    dd 0xd5010033, 0x01a900ff, 0x20000000    ; 029d0: v_cndmask_b32_e64 v51, 0x20000000, 0, vcc_lo
    dd 0x7c982826    ; 029dc: v_cmp_gt_u32_e32 vcc_lo, s38, v20
    dd 0xd5010034, 0x01a900f4    ; 029e0: v_cndmask_b32_e64 v52, 2.0, 0, vcc_lo
    dd 0x7c982a26    ; 029e8: v_cmp_gt_u32_e32 vcc_lo, s38, v21
    dd 0xd6580032, 0x04d26732    ; 029ec: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x80000000    ; 029f4: v_cndmask_b32_e64 v51, 0x80000000, 0, vcc_lo
    dd 0xbf870001    ; 02a00: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd658003a, 0x04ea6732    ; 02a04: v_or3_b32 v58, v50, v51, v58
    dd 0xbf08a008    ; 02a0c: s_cmp_gt_u32 s8, 32
    dd 0x981a80c1    ; 02a10: s_cselect_b32 s26, -1, 0
    dd 0xbf0aa108    ; 02a14: s_cmp_lt_u32 s8, 33
    dd 0xbfa1ff56    ; 02a18: s_cbranch_scc0 65366
    dd 0xbf08a408    ; 02a1c: s_cmp_gt_u32 s8, 36
    dd 0x981980c1    ; 02a20: s_cselect_b32 s25, -1, 0
    dd 0xbf0aa508    ; 02a24: s_cmp_lt_u32 s8, 37
    dd 0xbfa2ff6d    ; 02a28: s_cbranch_scc1 65389
    dd 0xbfc00000    ; 02a2c: s_wait_loadcnt 0x0
    dd 0x7c981426    ; 02a30: v_cmp_gt_u32_e32 vcc_lo, s38, v10
    dd 0xd5010032, 0x01a90090    ; 02a34: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c981626    ; 02a3c: v_cmp_gt_u32_e32 vcc_lo, s38, v11
    dd 0xd5010033, 0x01a900a0    ; 02a40: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c981826    ; 02a48: v_cmp_gt_u32_e32 vcc_lo, s38, v12
    dd 0xd5010034, 0x01a900c0    ; 02a4c: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c981a26    ; 02a54: v_cmp_gt_u32_e32 vcc_lo, s38, v13
    dd 0xbf870132    ; 02a58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 02a5c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 02a64: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 02a70: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 02a78: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 02a80: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 02a84: v_or3_b32 v58, v52, 0, v58
    dd 0xbf08a808    ; 02a8c: s_cmp_gt_u32 s8, 40
    dd 0x981880c1    ; 02a90: s_cselect_b32 s24, -1, 0
    dd 0xbf0aa908    ; 02a94: s_cmp_lt_u32 s8, 41
    dd 0xbfa1ff55    ; 02a98: s_cbranch_scc0 65365
    dd 0xbf08ac08    ; 02a9c: s_cmp_gt_u32 s8, 44
    dd 0x980f80c1    ; 02aa0: s_cselect_b32 s15, -1, 0
    dd 0xbf0aad08    ; 02aa4: s_cmp_lt_u32 s8, 45
    dd 0xbfa2001b    ; 02aa8: s_cbranch_scc1 27
    dd 0xbfc00000    ; 02aac: s_wait_loadcnt 0x0
    dd 0x7c980426    ; 02ab0: v_cmp_gt_u32_e32 vcc_lo, s38, v2
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 02ab4: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c980626    ; 02ac0: v_cmp_gt_u32_e32 vcc_lo, s38, v3
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 02ac4: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c980826    ; 02ad0: v_cmp_gt_u32_e32 vcc_lo, s38, v4
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 02ad4: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c980a26    ; 02ae0: v_cmp_gt_u32_e32 vcc_lo, s38, v5
    dd 0xbf870132    ; 02ae4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 02ae8: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 02af0: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 02afc: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 02b04: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 02b0c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 02b10: v_or3_b32 v58, v52, 0, v58
    dd 0xbf870121    ; 02b18: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd71e0032, 0x0201013a    ; 02b1c: v_bcnt_u32_b32 v50, v58, 0
    dd 0x7e180500    ; 02b24: v_readfirstlane_b32 s12, v0
    dd 0xd71e004b, 0x0202653b    ; 02b28: v_bcnt_u32_b32 v75, v59, v50
    dd 0x8508850c    ; 02b30: s_lshr_b32 s8, s12, 5
    dd 0xbf880f9f    ; 02b34: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x32004b49    ; 02b38: ds_bpermute_b32 v50, v73, v75
    dd 0xbfc60000    ; 02b40: s_wait_dscnt 0x0
    dd 0xd5010032, 0x00050132    ; 02b44: v_cndmask_b32_e64 v50, v50, 0, s1
    dd 0xbf870001    ; 02b4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a649732    ; 02b50: v_add_nc_u32_e32 v50, v50, v75
    dd 0xbf880f9f    ; 02b54: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x33003248    ; 02b58: ds_bpermute_b32 v51, v72, v50
    dd 0xbfc60000    ; 02b60: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00190133    ; 02b64: v_cndmask_b32_e64 v51, v51, 0, s6
    dd 0xbf88ff83    ; 02b6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 02b70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a646533    ; 02b74: v_add_nc_u32_e32 v50, v51, v50
    dd 0xbf880f9f    ; 02b78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x33003247    ; 02b7c: ds_bpermute_b32 v51, v71, v50
    dd 0xbfc60000    ; 02b84: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00150133    ; 02b88: v_cndmask_b32_e64 v51, v51, 0, s5
    dd 0xbf88ff83    ; 02b90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700d1    ; 02b94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a646533    ; 02b98: v_add_nc_u32_e32 v50, v51, v50
    dd 0xbf880f9f    ; 02b9c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x33003246    ; 02ba0: ds_bpermute_b32 v51, v70, v50
    dd 0xbfc60000    ; 02ba8: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00110133    ; 02bac: v_cndmask_b32_e64 v51, v51, 0, s4
    dd 0x4a666533    ; 02bb4: v_add_nc_u32_e32 v51, v51, v50
    dd 0xbf880f83    ; 02bb8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x32003345    ; 02bbc: ds_bpermute_b32 v50, v69, v51
    dd 0xbfc60000    ; 02bc4: s_wait_dscnt 0x0
    dd 0xd5010034, 0x000d0132    ; 02bc8: v_cndmask_b32_e64 v52, v50, 0, s3
    dd 0xbf8704a1    ; 02bd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf210080, 0x00000134, 0x4c003332    ; 02bd4: v_dual_mov_b32 v50, 0 :: v_dual_add_nc_u32 v76, v52, v51
    dd 0xbe892002    ; 02be0: s_and_saveexec_b32 s9, s2
    dd 0x8d09097e    ; 02be4: s_xor_b32 s9, exec_lo, s9
    dd 0x840a8208    ; 02be8: s_lshl_b32 s10, s8, 2
    dd 0xbf88ff83    ; 02bec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e66020a    ; 02bf0: v_mov_b32_e32 v51, s10
    dd 0xbf880f9f    ; 02bf4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004c33    ; 02bf8: ds_store_b32 v51, v76
    dd 0x8c7e097e    ; 02c00: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbfc60000    ; 02c04: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02c08: s_barrier_signal -1
    dd 0xbf078008    ; 02c0c: s_cmp_lg_u32 s8, 0
    dd 0x986a80c1    ; 02c10: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf0c    ; 02c14: s_cmp_gt_u32 s12, 63
    dd 0x980880c1    ; 02c18: s_cselect_b32 s8, -1, 0
    dd 0xbf08ff0c, 0x0000005f    ; 02c1c: s_cmp_gt_u32 s12, 0x5f
    dd 0x980980c1    ; 02c24: s_cselect_b32 s9, -1, 0
    dd 0xbf08ff0c, 0x0000007f    ; 02c28: s_cmp_gt_u32 s12, 0x7f
    dd 0x980a80c1    ; 02c30: s_cselect_b32 s10, -1, 0
    dd 0xbf08ff0c, 0x0000009f    ; 02c34: s_cmp_gt_u32 s12, 0x9f
    dd 0x980b80c1    ; 02c3c: s_cselect_b32 s11, -1, 0
    dd 0xbf94ffff    ; 02c40: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 02c44: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x36000032    ; 02c48: ds_load_b128 v[54:57], v50
    dd 0xbf88ff83    ; 02c50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0010, 0x32000032    ; 02c54: ds_load_b128 v[50:53], v50 offset:16
    dd 0xbf08ff0c, 0x000000bf    ; 02c5c: s_cmp_gt_u32 s12, 0xbf
    dd 0x980d80c1    ; 02c64: s_cselect_b32 s13, -1, 0
    dd 0xbf08ff0c, 0x000000df    ; 02c68: s_cmp_gt_u32 s12, 0xdf
    dd 0x980c80c1    ; 02c70: s_cselect_b32 s12, -1, 0
    dd 0xbfc60001    ; 02c74: s_wait_dscnt 0x1
    dd 0x4a9a6d37    ; 02c78: v_add_nc_u32_e32 v77, v55, v54
    dd 0xbf870091    ; 02c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a9a714d    ; 02c80: v_add_nc_u32_e32 v77, v77, v56
    dd 0x4a9a734d    ; 02c84: v_add_nc_u32_e32 v77, v77, v57
    dd 0xbfc60000    ; 02c88: s_wait_dscnt 0x0
    dd 0xbf870091    ; 02c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a9a654d    ; 02c90: v_add_nc_u32_e32 v77, v77, v50
    dd 0x4a9a674d    ; 02c94: v_add_nc_u32_e32 v77, v77, v51
    dd 0xbf870091    ; 02c98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a9a694d    ; 02c9c: v_add_nc_u32_e32 v77, v77, v52
    dd 0x4a6a6b4d    ; 02ca0: v_add_nc_u32_e32 v53, v77, v53
    dd 0xbf870001    ; 02ca4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e4e0535    ; 02ca8: v_readfirstlane_b32 s39, v53
    dd 0xbf0b1e27    ; 02cac: s_cmp_le_u32 s39, s30
    dd 0xbfa20494    ; 02cb0: s_cbranch_scc1 1172
    dd 0xbf88ff83    ; 02cb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100081, 0x32320080    ; 02cb8: v_dual_mov_b32 v50, 1 :: v_dual_mov_b32 v51, 0
    dd 0x7e6802c1    ; 02cc0: v_mov_b32_e32 v52, -1
    dd 0xbe890080    ; 02cc4: s_mov_b32 s9, 0
    dd 0xbfa00003    ; 02cc8: s_branch 3
    dd 0xbe900080    ; 02ccc: s_mov_b32 s16, 0
    dd 0x8b087e08    ; 02cd0: s_and_b32 s8, s8, exec_lo
    dd 0xbfa204a4    ; 02cd4: s_cbranch_scc1 1188
    dd 0x81882625    ; 02cd8: s_sub_co_i32 s8, s37, s38
    dd 0xbf870499    ; 02cdc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8a0a08    ; 02ce0: s_clz_i32_u32 s10, s8
    dd 0x818a0a98    ; 02ce4: s_sub_co_i32 s10, 24, s10
    dd 0xbf08ff08, 0x000000ff    ; 02ce8: s_cmp_gt_u32 s8, 0xff
    dd 0x980a800a    ; 02cf0: s_cselect_b32 s10, s10, 0
    dd 0x8b6a247e    ; 02cf4: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xbfa40044    ; 02cf8: s_cbranch_vccnz 68
    dd 0xbfc00001    ; 02cfc: s_wait_loadcnt 0x1
    dd 0x7c965c26    ; 02d00: v_cmp_le_u32_e32 vcc_lo, s38, v46
    dd 0xd44e0008, 0x02025c25    ; 02d04: v_cmp_ge_u32_e64 s8, s37, v46
    dd 0x8b0b086a    ; 02d0c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02d10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02d14: s_and_saveexec_b32 s8, s11
    dd 0xbfa50008    ; 02d18: s_cbranch_execz 8
    dd 0x4c6a5c25    ; 02d1c: v_sub_nc_u32_e32 v53, s37, v46
    dd 0xbf870091    ; 02d20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02d24: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02d28: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02d30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02d34: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02d3c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965e26    ; 02d40: v_cmp_le_u32_e32 vcc_lo, s38, v47
    dd 0xd44e0008, 0x02025e25    ; 02d44: v_cmp_ge_u32_e64 s8, s37, v47
    dd 0x8b0b086a    ; 02d4c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02d50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02d54: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02d58: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02d5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5e25    ; 02d60: v_sub_nc_u32_e32 v53, s37, v47
    dd 0xbf870091    ; 02d64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02d68: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02d6c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02d74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02d78: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02d80: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966026    ; 02d84: v_cmp_le_u32_e32 vcc_lo, s38, v48
    dd 0xd44e0008, 0x02026025    ; 02d88: v_cmp_ge_u32_e64 s8, s37, v48
    dd 0x8b0b086a    ; 02d90: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02d94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02d98: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02d9c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02da0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a6025    ; 02da4: v_sub_nc_u32_e32 v53, s37, v48
    dd 0xbf870091    ; 02da8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02dac: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02db0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02db8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02dbc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02dc4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966226    ; 02dc8: v_cmp_le_u32_e32 vcc_lo, s38, v49
    dd 0xd44e0008, 0x02026225    ; 02dcc: v_cmp_ge_u32_e64 s8, s37, v49
    dd 0x8b0b086a    ; 02dd4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02dd8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02ddc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02de0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02de4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a6225    ; 02de8: v_sub_nc_u32_e32 v53, s37, v49
    dd 0xbf870091    ; 02dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02df0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02df4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02dfc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02e00: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02e08: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 02e0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e23    ; 02e10: s_and_b32 s8, s35, exec_lo
    dd 0xbfa10173    ; 02e14: s_cbranch_scc0 371
    dd 0xbfc00000    ; 02e18: s_wait_loadcnt 0x0
    dd 0x7c965426    ; 02e1c: v_cmp_le_u32_e32 vcc_lo, s38, v42
    dd 0xd44e0008, 0x02025425    ; 02e20: v_cmp_ge_u32_e64 s8, s37, v42
    dd 0x8b0b086a    ; 02e28: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02e2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02e30: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02e34: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02e38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5425    ; 02e3c: v_sub_nc_u32_e32 v53, s37, v42
    dd 0xbf870091    ; 02e40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02e44: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02e48: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02e50: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02e54: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02e5c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965626    ; 02e60: v_cmp_le_u32_e32 vcc_lo, s38, v43
    dd 0xd44e0008, 0x02025625    ; 02e64: v_cmp_ge_u32_e64 s8, s37, v43
    dd 0x8b0b086a    ; 02e6c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02e70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02e74: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02e78: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02e7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5625    ; 02e80: v_sub_nc_u32_e32 v53, s37, v43
    dd 0xbf870091    ; 02e84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02e88: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02e8c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02e94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02e98: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02ea0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965826    ; 02ea4: v_cmp_le_u32_e32 vcc_lo, s38, v44
    dd 0xd44e0008, 0x02025825    ; 02ea8: v_cmp_ge_u32_e64 s8, s37, v44
    dd 0x8b0b086a    ; 02eb0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02eb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02eb8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02ebc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02ec0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5825    ; 02ec4: v_sub_nc_u32_e32 v53, s37, v44
    dd 0xbf870091    ; 02ec8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02ecc: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02ed0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02ed8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02edc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02ee4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965a26    ; 02ee8: v_cmp_le_u32_e32 vcc_lo, s38, v45
    dd 0xd44e0008, 0x02025a25    ; 02eec: v_cmp_ge_u32_e64 s8, s37, v45
    dd 0x8b0b086a    ; 02ef4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02ef8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02efc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02f00: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02f04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5a25    ; 02f08: v_sub_nc_u32_e32 v53, s37, v45
    dd 0xbf870091    ; 02f0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02f10: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02f14: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02f1c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02f20: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02f28: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 02f2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e22    ; 02f30: s_and_b32 s8, s34, exec_lo
    dd 0xbfa2012d    ; 02f34: s_cbranch_scc1 301
    dd 0x8b087e21    ; 02f38: s_and_b32 s8, s33, exec_lo
    dd 0xbfa10173    ; 02f3c: s_cbranch_scc0 371
    dd 0xbfc00000    ; 02f40: s_wait_loadcnt 0x0
    dd 0x7c964426    ; 02f44: v_cmp_le_u32_e32 vcc_lo, s38, v34
    dd 0xd44e0008, 0x02024425    ; 02f48: v_cmp_ge_u32_e64 s8, s37, v34
    dd 0x8b0b086a    ; 02f50: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02f54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02f58: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02f5c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02f60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4425    ; 02f64: v_sub_nc_u32_e32 v53, s37, v34
    dd 0xbf870091    ; 02f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02f6c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02f70: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02f78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02f7c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02f84: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964626    ; 02f88: v_cmp_le_u32_e32 vcc_lo, s38, v35
    dd 0xd44e0008, 0x02024625    ; 02f8c: v_cmp_ge_u32_e64 s8, s37, v35
    dd 0x8b0b086a    ; 02f94: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02f98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02f9c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02fa0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02fa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4625    ; 02fa8: v_sub_nc_u32_e32 v53, s37, v35
    dd 0xbf870091    ; 02fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02fb0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02fb4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 02fbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 02fc0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 02fc8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964826    ; 02fcc: v_cmp_le_u32_e32 vcc_lo, s38, v36
    dd 0xd44e0008, 0x02024825    ; 02fd0: v_cmp_ge_u32_e64 s8, s37, v36
    dd 0x8b0b086a    ; 02fd8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 02fdc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 02fe0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 02fe4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 02fe8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4825    ; 02fec: v_sub_nc_u32_e32 v53, s37, v36
    dd 0xbf870091    ; 02ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 02ff4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 02ff8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03000: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03004: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0300c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964a26    ; 03010: v_cmp_le_u32_e32 vcc_lo, s38, v37
    dd 0xd44e0008, 0x02024a25    ; 03014: v_cmp_ge_u32_e64 s8, s37, v37
    dd 0x8b0b086a    ; 0301c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03020: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03024: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03028: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0302c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4a25    ; 03030: v_sub_nc_u32_e32 v53, s37, v37
    dd 0xbf870091    ; 03034: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03038: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0303c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03044: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03048: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03050: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03054: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1f    ; 03058: s_and_b32 s8, s31, exec_lo
    dd 0xbfa2012d    ; 0305c: s_cbranch_scc1 301
    dd 0x8b087e1d    ; 03060: s_and_b32 s8, s29, exec_lo
    dd 0xbfa10173    ; 03064: s_cbranch_scc0 371
    dd 0xbfc00000    ; 03068: s_wait_loadcnt 0x0
    dd 0x7c963426    ; 0306c: v_cmp_le_u32_e32 vcc_lo, s38, v26
    dd 0xd44e0008, 0x02023425    ; 03070: v_cmp_ge_u32_e64 s8, s37, v26
    dd 0x8b0b086a    ; 03078: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0307c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03080: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03084: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03088: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3425    ; 0308c: v_sub_nc_u32_e32 v53, s37, v26
    dd 0xbf870091    ; 03090: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03094: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03098: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 030a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 030a4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 030ac: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963626    ; 030b0: v_cmp_le_u32_e32 vcc_lo, s38, v27
    dd 0xd44e0008, 0x02023625    ; 030b4: v_cmp_ge_u32_e64 s8, s37, v27
    dd 0x8b0b086a    ; 030bc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 030c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 030c4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 030c8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 030cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3625    ; 030d0: v_sub_nc_u32_e32 v53, s37, v27
    dd 0xbf870091    ; 030d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 030d8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 030dc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 030e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 030e8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 030f0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963826    ; 030f4: v_cmp_le_u32_e32 vcc_lo, s38, v28
    dd 0xd44e0008, 0x02023825    ; 030f8: v_cmp_ge_u32_e64 s8, s37, v28
    dd 0x8b0b086a    ; 03100: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03104: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03108: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0310c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03110: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3825    ; 03114: v_sub_nc_u32_e32 v53, s37, v28
    dd 0xbf870091    ; 03118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0311c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03120: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03128: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0312c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03134: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963a26    ; 03138: v_cmp_le_u32_e32 vcc_lo, s38, v29
    dd 0xd44e0008, 0x02023a25    ; 0313c: v_cmp_ge_u32_e64 s8, s37, v29
    dd 0x8b0b086a    ; 03144: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03148: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0314c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03150: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03154: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3a25    ; 03158: v_sub_nc_u32_e32 v53, s37, v29
    dd 0xbf870091    ; 0315c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03160: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03164: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0316c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03170: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03178: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 0317c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1c    ; 03180: s_and_b32 s8, s28, exec_lo
    dd 0xbfa2012d    ; 03184: s_cbranch_scc1 301
    dd 0x8b087e1b    ; 03188: s_and_b32 s8, s27, exec_lo
    dd 0xbfa10173    ; 0318c: s_cbranch_scc0 371
    dd 0xbfc00000    ; 03190: s_wait_loadcnt 0x0
    dd 0x7c962426    ; 03194: v_cmp_le_u32_e32 vcc_lo, s38, v18
    dd 0xd44e0008, 0x02022425    ; 03198: v_cmp_ge_u32_e64 s8, s37, v18
    dd 0x8b0b086a    ; 031a0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 031a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 031a8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 031ac: s_cbranch_execz 9
    dd 0xbf88ff83    ; 031b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2425    ; 031b4: v_sub_nc_u32_e32 v53, s37, v18
    dd 0xbf870091    ; 031b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 031bc: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 031c0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 031c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 031cc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 031d4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962626    ; 031d8: v_cmp_le_u32_e32 vcc_lo, s38, v19
    dd 0xd44e0008, 0x02022625    ; 031dc: v_cmp_ge_u32_e64 s8, s37, v19
    dd 0x8b0b086a    ; 031e4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 031e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 031ec: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 031f0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 031f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2625    ; 031f8: v_sub_nc_u32_e32 v53, s37, v19
    dd 0xbf870091    ; 031fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03200: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03204: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0320c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03210: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03218: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962826    ; 0321c: v_cmp_le_u32_e32 vcc_lo, s38, v20
    dd 0xd44e0008, 0x02022825    ; 03220: v_cmp_ge_u32_e64 s8, s37, v20
    dd 0x8b0b086a    ; 03228: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0322c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03230: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03234: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03238: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2825    ; 0323c: v_sub_nc_u32_e32 v53, s37, v20
    dd 0xbf870091    ; 03240: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03244: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03248: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03250: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03254: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0325c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962a26    ; 03260: v_cmp_le_u32_e32 vcc_lo, s38, v21
    dd 0xd44e0008, 0x02022a25    ; 03264: v_cmp_ge_u32_e64 s8, s37, v21
    dd 0x8b0b086a    ; 0326c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03270: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03274: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03278: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0327c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2a25    ; 03280: v_sub_nc_u32_e32 v53, s37, v21
    dd 0xbf870091    ; 03284: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03288: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0328c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03294: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03298: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 032a0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 032a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1a    ; 032a8: s_and_b32 s8, s26, exec_lo
    dd 0xbfa2012d    ; 032ac: s_cbranch_scc1 301
    dd 0x8b087e19    ; 032b0: s_and_b32 s8, s25, exec_lo
    dd 0xbfa10173    ; 032b4: s_cbranch_scc0 371
    dd 0xbfc00000    ; 032b8: s_wait_loadcnt 0x0
    dd 0x7c961426    ; 032bc: v_cmp_le_u32_e32 vcc_lo, s38, v10
    dd 0xd44e0008, 0x02021425    ; 032c0: v_cmp_ge_u32_e64 s8, s37, v10
    dd 0x8b0b086a    ; 032c8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 032cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 032d0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 032d4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 032d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1425    ; 032dc: v_sub_nc_u32_e32 v53, s37, v10
    dd 0xbf870091    ; 032e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 032e4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 032e8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 032f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 032f4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 032fc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961626    ; 03300: v_cmp_le_u32_e32 vcc_lo, s38, v11
    dd 0xd44e0008, 0x02021625    ; 03304: v_cmp_ge_u32_e64 s8, s37, v11
    dd 0x8b0b086a    ; 0330c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03310: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03314: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03318: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0331c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1625    ; 03320: v_sub_nc_u32_e32 v53, s37, v11
    dd 0xbf870091    ; 03324: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03328: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0332c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03334: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03338: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03340: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961826    ; 03344: v_cmp_le_u32_e32 vcc_lo, s38, v12
    dd 0xd44e0008, 0x02021825    ; 03348: v_cmp_ge_u32_e64 s8, s37, v12
    dd 0x8b0b086a    ; 03350: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03354: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03358: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0335c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03360: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1825    ; 03364: v_sub_nc_u32_e32 v53, s37, v12
    dd 0xbf870091    ; 03368: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0336c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03370: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03378: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0337c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03384: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961a26    ; 03388: v_cmp_le_u32_e32 vcc_lo, s38, v13
    dd 0xd44e0008, 0x02021a25    ; 0338c: v_cmp_ge_u32_e64 s8, s37, v13
    dd 0x8b0b086a    ; 03394: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03398: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0339c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 033a0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 033a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1a25    ; 033a8: v_sub_nc_u32_e32 v53, s37, v13
    dd 0xbf870091    ; 033ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 033b0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 033b4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 033bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 033c0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 033c8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 033cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e18    ; 033d0: s_and_b32 s8, s24, exec_lo
    dd 0xbfa2012d    ; 033d4: s_cbranch_scc1 301
    dd 0x8b087e0f    ; 033d8: s_and_b32 s8, s15, exec_lo
    dd 0xbfa20173    ; 033dc: s_cbranch_scc1 371
    dd 0xbfa001b7    ; 033e0: s_branch 439
    dd 0x8b087e22    ; 033e4: s_and_b32 s8, s34, exec_lo
    dd 0xbfa1fed3    ; 033e8: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 033ec: s_wait_loadcnt 0x1
    dd 0x7c964c26    ; 033f0: v_cmp_le_u32_e32 vcc_lo, s38, v38
    dd 0xd44e0008, 0x02024c25    ; 033f4: v_cmp_ge_u32_e64 s8, s37, v38
    dd 0x8b0b086a    ; 033fc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03400: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03404: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03408: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0340c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4c25    ; 03410: v_sub_nc_u32_e32 v53, s37, v38
    dd 0xbf870091    ; 03414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03418: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0341c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03424: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03428: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03430: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964e26    ; 03434: v_cmp_le_u32_e32 vcc_lo, s38, v39
    dd 0xd44e0008, 0x02024e25    ; 03438: v_cmp_ge_u32_e64 s8, s37, v39
    dd 0x8b0b086a    ; 03440: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03444: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03448: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0344c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03450: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4e25    ; 03454: v_sub_nc_u32_e32 v53, s37, v39
    dd 0xbf870091    ; 03458: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0345c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03460: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03468: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0346c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03474: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965026    ; 03478: v_cmp_le_u32_e32 vcc_lo, s38, v40
    dd 0xd44e0008, 0x02025025    ; 0347c: v_cmp_ge_u32_e64 s8, s37, v40
    dd 0x8b0b086a    ; 03484: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03488: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0348c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03490: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5025    ; 03498: v_sub_nc_u32_e32 v53, s37, v40
    dd 0xbf870091    ; 0349c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 034a0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 034a4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 034ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 034b0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 034b8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965226    ; 034bc: v_cmp_le_u32_e32 vcc_lo, s38, v41
    dd 0xd44e0008, 0x02025225    ; 034c0: v_cmp_ge_u32_e64 s8, s37, v41
    dd 0x8b0b086a    ; 034c8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 034cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 034d0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 034d4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 034d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a5225    ; 034dc: v_sub_nc_u32_e32 v53, s37, v41
    dd 0xbf870091    ; 034e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 034e4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 034e8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 034f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 034f4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 034fc: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03500: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e21    ; 03504: s_and_b32 s8, s33, exec_lo
    dd 0xbfa2fe8d    ; 03508: s_cbranch_scc1 65165
    dd 0x8b087e1f    ; 0350c: s_and_b32 s8, s31, exec_lo
    dd 0xbfa1fed3    ; 03510: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 03514: s_wait_loadcnt 0x1
    dd 0x7c963c26    ; 03518: v_cmp_le_u32_e32 vcc_lo, s38, v30
    dd 0xd44e0008, 0x02023c25    ; 0351c: v_cmp_ge_u32_e64 s8, s37, v30
    dd 0x8b0b086a    ; 03524: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03528: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0352c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03530: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03534: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3c25    ; 03538: v_sub_nc_u32_e32 v53, s37, v30
    dd 0xbf870091    ; 0353c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03540: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03544: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0354c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03550: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03558: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963e26    ; 0355c: v_cmp_le_u32_e32 vcc_lo, s38, v31
    dd 0xd44e0008, 0x02023e25    ; 03560: v_cmp_ge_u32_e64 s8, s37, v31
    dd 0x8b0b086a    ; 03568: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0356c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03570: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03574: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3e25    ; 0357c: v_sub_nc_u32_e32 v53, s37, v31
    dd 0xbf870091    ; 03580: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03584: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03588: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03590: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03594: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0359c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964026    ; 035a0: v_cmp_le_u32_e32 vcc_lo, s38, v32
    dd 0xd44e0008, 0x02024025    ; 035a4: v_cmp_ge_u32_e64 s8, s37, v32
    dd 0x8b0b086a    ; 035ac: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 035b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 035b4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 035b8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 035bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4025    ; 035c0: v_sub_nc_u32_e32 v53, s37, v32
    dd 0xbf870091    ; 035c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 035c8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 035cc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 035d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 035d8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 035e0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964226    ; 035e4: v_cmp_le_u32_e32 vcc_lo, s38, v33
    dd 0xd44e0008, 0x02024225    ; 035e8: v_cmp_ge_u32_e64 s8, s37, v33
    dd 0x8b0b086a    ; 035f0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 035f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 035f8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 035fc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03600: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a4225    ; 03604: v_sub_nc_u32_e32 v53, s37, v33
    dd 0xbf870091    ; 03608: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0360c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03610: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03618: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0361c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03624: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03628: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1d    ; 0362c: s_and_b32 s8, s29, exec_lo
    dd 0xbfa2fe8d    ; 03630: s_cbranch_scc1 65165
    dd 0x8b087e1c    ; 03634: s_and_b32 s8, s28, exec_lo
    dd 0xbfa1fed3    ; 03638: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 0363c: s_wait_loadcnt 0x1
    dd 0x7c962c26    ; 03640: v_cmp_le_u32_e32 vcc_lo, s38, v22
    dd 0xd44e0008, 0x02022c25    ; 03644: v_cmp_ge_u32_e64 s8, s37, v22
    dd 0x8b0b086a    ; 0364c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03650: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03654: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03658: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0365c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2c25    ; 03660: v_sub_nc_u32_e32 v53, s37, v22
    dd 0xbf870091    ; 03664: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03668: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0366c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03674: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03678: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03680: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962e26    ; 03684: v_cmp_le_u32_e32 vcc_lo, s38, v23
    dd 0xd44e0008, 0x02022e25    ; 03688: v_cmp_ge_u32_e64 s8, s37, v23
    dd 0x8b0b086a    ; 03690: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03694: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03698: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0369c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 036a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2e25    ; 036a4: v_sub_nc_u32_e32 v53, s37, v23
    dd 0xbf870091    ; 036a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 036ac: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 036b0: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 036b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 036bc: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 036c4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963026    ; 036c8: v_cmp_le_u32_e32 vcc_lo, s38, v24
    dd 0xd44e0008, 0x02023025    ; 036cc: v_cmp_ge_u32_e64 s8, s37, v24
    dd 0x8b0b086a    ; 036d4: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 036d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 036dc: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 036e0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 036e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3025    ; 036e8: v_sub_nc_u32_e32 v53, s37, v24
    dd 0xbf870091    ; 036ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 036f0: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 036f4: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 036fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03700: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03708: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963226    ; 0370c: v_cmp_le_u32_e32 vcc_lo, s38, v25
    dd 0xd44e0008, 0x02023225    ; 03710: v_cmp_ge_u32_e64 s8, s37, v25
    dd 0x8b0b086a    ; 03718: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0371c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03720: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03724: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03728: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a3225    ; 0372c: v_sub_nc_u32_e32 v53, s37, v25
    dd 0xbf870091    ; 03730: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03734: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03738: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03740: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03744: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0374c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03750: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e1b    ; 03754: s_and_b32 s8, s27, exec_lo
    dd 0xbfa2fe8d    ; 03758: s_cbranch_scc1 65165
    dd 0x8b087e1a    ; 0375c: s_and_b32 s8, s26, exec_lo
    dd 0xbfa1fed3    ; 03760: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 03764: s_wait_loadcnt 0x1
    dd 0x7c961c26    ; 03768: v_cmp_le_u32_e32 vcc_lo, s38, v14
    dd 0xd44e0008, 0x02021c25    ; 0376c: v_cmp_ge_u32_e64 s8, s37, v14
    dd 0x8b0b086a    ; 03774: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03778: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0377c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03780: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03784: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1c25    ; 03788: v_sub_nc_u32_e32 v53, s37, v14
    dd 0xbf870091    ; 0378c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03790: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03794: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0379c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 037a0: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 037a8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961e26    ; 037ac: v_cmp_le_u32_e32 vcc_lo, s38, v15
    dd 0xd44e0008, 0x02021e25    ; 037b0: v_cmp_ge_u32_e64 s8, s37, v15
    dd 0x8b0b086a    ; 037b8: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 037bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 037c0: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 037c4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 037c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1e25    ; 037cc: v_sub_nc_u32_e32 v53, s37, v15
    dd 0xbf870091    ; 037d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 037d4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 037d8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 037e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 037e4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 037ec: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962026    ; 037f0: v_cmp_le_u32_e32 vcc_lo, s38, v16
    dd 0xd44e0008, 0x02022025    ; 037f4: v_cmp_ge_u32_e64 s8, s37, v16
    dd 0x8b0b086a    ; 037fc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03800: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03804: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03808: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0380c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2025    ; 03810: v_sub_nc_u32_e32 v53, s37, v16
    dd 0xbf870091    ; 03814: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03818: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 0381c: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03824: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03828: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03830: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962226    ; 03834: v_cmp_le_u32_e32 vcc_lo, s38, v17
    dd 0xd44e0008, 0x02022225    ; 03838: v_cmp_ge_u32_e64 s8, s37, v17
    dd 0x8b0b086a    ; 03840: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03844: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03848: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 0384c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03850: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a2225    ; 03854: v_sub_nc_u32_e32 v53, s37, v17
    dd 0xbf870091    ; 03858: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 0385c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03860: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03868: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0386c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03874: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 03878: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e19    ; 0387c: s_and_b32 s8, s25, exec_lo
    dd 0xbfa2fe8d    ; 03880: s_cbranch_scc1 65165
    dd 0x8b087e18    ; 03884: s_and_b32 s8, s24, exec_lo
    dd 0xbfa1fed3    ; 03888: s_cbranch_scc0 65235
    dd 0xbfc00001    ; 0388c: s_wait_loadcnt 0x1
    dd 0x7c960c26    ; 03890: v_cmp_le_u32_e32 vcc_lo, s38, v6
    dd 0xd44e0008, 0x02020c25    ; 03894: v_cmp_ge_u32_e64 s8, s37, v6
    dd 0x8b0b086a    ; 0389c: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 038a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 038a4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 038a8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 038ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0c25    ; 038b0: v_sub_nc_u32_e32 v53, s37, v6
    dd 0xbf870091    ; 038b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 038b8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 038bc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 038c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 038c8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 038d0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960e26    ; 038d4: v_cmp_le_u32_e32 vcc_lo, s38, v7
    dd 0xd44e0008, 0x02020e25    ; 038d8: v_cmp_ge_u32_e64 s8, s37, v7
    dd 0x8b0b086a    ; 038e0: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 038e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 038e8: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 038ec: s_cbranch_execz 9
    dd 0xbf88ff83    ; 038f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0e25    ; 038f4: v_sub_nc_u32_e32 v53, s37, v7
    dd 0xbf870091    ; 038f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 038fc: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03900: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03908: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 0390c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03914: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961026    ; 03918: v_cmp_le_u32_e32 vcc_lo, s38, v8
    dd 0xd44e0008, 0x02021025    ; 0391c: v_cmp_ge_u32_e64 s8, s37, v8
    dd 0x8b0b086a    ; 03924: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03928: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 0392c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03930: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03934: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1025    ; 03938: v_sub_nc_u32_e32 v53, s37, v8
    dd 0xbf870091    ; 0393c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03940: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03944: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 0394c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03950: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03958: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961226    ; 0395c: v_cmp_le_u32_e32 vcc_lo, s38, v9
    dd 0xd44e0008, 0x02021225    ; 03960: v_cmp_ge_u32_e64 s8, s37, v9
    dd 0x8b0b086a    ; 03968: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 0396c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03970: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03974: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03978: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a1225    ; 0397c: v_sub_nc_u32_e32 v53, s37, v9
    dd 0xbf870091    ; 03980: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03984: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03988: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03990: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03994: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 0399c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 039a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e0f    ; 039a4: s_and_b32 s8, s15, exec_lo
    dd 0xbfa10045    ; 039a8: s_cbranch_scc0 69
    dd 0xbfc00000    ; 039ac: s_wait_loadcnt 0x0
    dd 0x7c960426    ; 039b0: v_cmp_le_u32_e32 vcc_lo, s38, v2
    dd 0xd44e0008, 0x02020425    ; 039b4: v_cmp_ge_u32_e64 s8, s37, v2
    dd 0x8b0b086a    ; 039bc: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 039c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 039c4: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 039c8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 039cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0425    ; 039d0: v_sub_nc_u32_e32 v53, s37, v2
    dd 0xbf870091    ; 039d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 039d8: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 039dc: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 039e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 039e8: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 039f0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960626    ; 039f4: v_cmp_le_u32_e32 vcc_lo, s38, v3
    dd 0xd44e0008, 0x02020625    ; 039f8: v_cmp_ge_u32_e64 s8, s37, v3
    dd 0x8b0b086a    ; 03a00: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03a04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03a08: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03a0c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03a10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0625    ; 03a14: v_sub_nc_u32_e32 v53, s37, v3
    dd 0xbf870091    ; 03a18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03a1c: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03a20: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03a28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03a2c: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03a34: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960826    ; 03a38: v_cmp_le_u32_e32 vcc_lo, s38, v4
    dd 0xd44e0008, 0x02020825    ; 03a3c: v_cmp_ge_u32_e64 s8, s37, v4
    dd 0x8b0b086a    ; 03a44: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03a48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03a4c: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03a50: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03a54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0825    ; 03a58: v_sub_nc_u32_e32 v53, s37, v4
    dd 0xbf870091    ; 03a5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03a60: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03a64: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03a6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03a70: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03a78: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960a26    ; 03a7c: v_cmp_le_u32_e32 vcc_lo, s38, v5
    dd 0xd44e0008, 0x02020a25    ; 03a80: v_cmp_ge_u32_e64 s8, s37, v5
    dd 0x8b0b086a    ; 03a88: s_and_b32 s11, vcc_lo, s8
    dd 0xbf870009    ; 03a8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe88200b    ; 03a90: s_and_saveexec_b32 s8, s11
    dd 0xbfa50009    ; 03a94: s_cbranch_execz 9
    dd 0xbf88ff83    ; 03a98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c6a0a25    ; 03a9c: v_sub_nc_u32_e32 v53, s37, v5
    dd 0xbf870091    ; 03aa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x326a6a0a    ; 03aa4: v_lshrrev_b32_e32 v53, s10, v53
    dd 0xd6460035, 0x05290535    ; 03aa8: v_lshl_add_u32 v53, v53, 2, v74
    dd 0xbf880f9f    ; 03ab0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001030, 0x00003235    ; 03ab4: ds_add_u32 v53, v50 offset:4144
    dd 0x8c7e087e    ; 03abc: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 03ac0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03ac4: s_barrier_signal -1
    dd 0x7e100500    ; 03ac8: v_readfirstlane_b32 s8, v0
    dd 0x850b8508    ; 03acc: s_lshr_b32 s11, s8, 5
    dd 0xbf94ffff    ; 03ad0: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 03ad4: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81030, 0x35000044    ; 03ad8: ds_load_b32 v53, v68 offset:4144
    dd 0xd8d81434, 0x36000044    ; 03ae0: ds_load_b32 v54, v68 offset:5172
    dd 0xd8d81838, 0x37000044    ; 03ae8: ds_load_b32 v55, v68 offset:6200
    dd 0xd8d81c3c, 0x38000044    ; 03af0: ds_load_b32 v56, v68 offset:7228
    dd 0xd8d82040, 0x39000044    ; 03af8: ds_load_b32 v57, v68 offset:8256
    dd 0xd8d82444, 0x3a000044    ; 03b00: ds_load_b32 v58, v68 offset:9284
    dd 0xd8d82848, 0x3b000044    ; 03b08: ds_load_b32 v59, v68 offset:10312
    dd 0xd8d82c4c, 0x4b000044    ; 03b10: ds_load_b32 v75, v68 offset:11340
    dd 0xbfc60006    ; 03b18: s_wait_dscnt 0x6
    dd 0x4a6a6b36    ; 03b1c: v_add_nc_u32_e32 v53, v54, v53
    dd 0xbf880f9f    ; 03b20: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83050, 0x36000044    ; 03b24: ds_load_b32 v54, v68 offset:12368
    dd 0xd8d83454, 0x4c000044    ; 03b2c: ds_load_b32 v76, v68 offset:13396
    dd 0xbfc60006    ; 03b34: s_wait_dscnt 0x6
    dd 0xd6550035, 0x04e26b37    ; 03b38: v_add3_u32 v53, v55, v53, v56
    dd 0xbf880f9f    ; 03b40: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83858, 0x37000044    ; 03b44: ds_load_b32 v55, v68 offset:14424
    dd 0xd8d83c5c, 0x38000044    ; 03b4c: ds_load_b32 v56, v68 offset:15452
    dd 0xbfc60006    ; 03b54: s_wait_dscnt 0x6
    dd 0xd6550035, 0x04ea6b39    ; 03b58: v_add3_u32 v53, v57, v53, v58
    dd 0xbf880f9f    ; 03b60: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84060, 0x39000044    ; 03b64: ds_load_b32 v57, v68 offset:16480
    dd 0xd8d84464, 0x3a000044    ; 03b6c: ds_load_b32 v58, v68 offset:17508
    dd 0xd8d84868, 0x4d000044    ; 03b74: ds_load_b32 v77, v68 offset:18536
    dd 0xd8d84c6c, 0x4e000044    ; 03b7c: ds_load_b32 v78, v68 offset:19564
    dd 0xd8341030, 0x00003344    ; 03b84: ds_store_b32 v68, v51 offset:4144
    dd 0xd8341434, 0x00003344    ; 03b8c: ds_store_b32 v68, v51 offset:5172
    dd 0xd8341838, 0x00003344    ; 03b94: ds_store_b32 v68, v51 offset:6200
    dd 0xd8341c3c, 0x00003344    ; 03b9c: ds_store_b32 v68, v51 offset:7228
    dd 0xd8342040, 0x00003344    ; 03ba4: ds_store_b32 v68, v51 offset:8256
    dd 0xd8342444, 0x00003344    ; 03bac: ds_store_b32 v68, v51 offset:9284
    dd 0xd8342848, 0x00003344    ; 03bb4: ds_store_b32 v68, v51 offset:10312
    dd 0xd8342c4c, 0x00003344    ; 03bbc: ds_store_b32 v68, v51 offset:11340
    dd 0xd8343050, 0x00003344    ; 03bc4: ds_store_b32 v68, v51 offset:12368
    dd 0xd8343454, 0x00003344    ; 03bcc: ds_store_b32 v68, v51 offset:13396
    dd 0xd8343858, 0x00003344    ; 03bd4: ds_store_b32 v68, v51 offset:14424
    dd 0xd8343c5c, 0x00003344    ; 03bdc: ds_store_b32 v68, v51 offset:15452
    dd 0xd8344060, 0x00003344    ; 03be4: ds_store_b32 v68, v51 offset:16480
    dd 0xd8344464, 0x00003344    ; 03bec: ds_store_b32 v68, v51 offset:17508
    dd 0xd8344868, 0x00003344    ; 03bf4: ds_store_b32 v68, v51 offset:18536
    dd 0xd8344c6c, 0x00003344    ; 03bfc: ds_store_b32 v68, v51 offset:19564
    dd 0xbfc60018    ; 03c04: s_wait_dscnt 0x18
    dd 0xd6550035, 0x052e6b3b    ; 03c08: v_add3_u32 v53, v59, v53, v75
    dd 0xbfc60016    ; 03c10: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 03c14: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550035, 0x05326b36    ; 03c18: v_add3_u32 v53, v54, v53, v76
    dd 0xbfc60014    ; 03c20: s_wait_dscnt 0x14
    dd 0xd6550035, 0x04e26b37    ; 03c24: v_add3_u32 v53, v55, v53, v56
    dd 0xbfc60012    ; 03c2c: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 03c30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550035, 0x04ea6b39    ; 03c34: v_add3_u32 v53, v57, v53, v58
    dd 0xbfc60010    ; 03c3c: s_wait_dscnt 0x10
    dd 0xd6550035, 0x053a6b4d    ; 03c40: v_add3_u32 v53, v77, v53, v78
    dd 0xbf880f9f    ; 03c48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x36003549    ; 03c4c: ds_bpermute_b32 v54, v73, v53
    dd 0xbfc60000    ; 03c54: s_wait_dscnt 0x0
    dd 0xd5010036, 0x00050136    ; 03c58: v_cndmask_b32_e64 v54, v54, 0, s1
    dd 0xbf870001    ; 03c60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6b36    ; 03c64: v_add_nc_u32_e32 v54, v54, v53
    dd 0xbf880f9f    ; 03c68: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003648    ; 03c6c: ds_bpermute_b32 v55, v72, v54
    dd 0xbfc60000    ; 03c74: s_wait_dscnt 0x0
    dd 0xd5010037, 0x00190137    ; 03c78: v_cndmask_b32_e64 v55, v55, 0, s6
    dd 0xbf88ff83    ; 03c80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03c84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03c88: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbf880f9f    ; 03c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003647    ; 03c90: ds_bpermute_b32 v55, v71, v54
    dd 0xbfc60000    ; 03c98: s_wait_dscnt 0x0
    dd 0xd5010037, 0x00150137    ; 03c9c: v_cndmask_b32_e64 v55, v55, 0, s5
    dd 0xbf88ff83    ; 03ca4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03ca8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03cac: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbf880f9f    ; 03cb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003646    ; 03cb4: ds_bpermute_b32 v55, v70, v54
    dd 0xbfc60000    ; 03cbc: s_wait_dscnt 0x0
    dd 0xd5010037, 0x00110137    ; 03cc0: v_cndmask_b32_e64 v55, v55, 0, s4
    dd 0xbf88ff83    ; 03cc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03ccc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03cd0: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbf880f9f    ; 03cd4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x37003645    ; 03cd8: ds_bpermute_b32 v55, v69, v54
    dd 0xbfc60000    ; 03ce0: s_wait_dscnt 0x0
    dd 0xd5010037, 0x000d0137    ; 03ce4: v_cndmask_b32_e64 v55, v55, 0, s3
    dd 0xbf88ff83    ; 03cec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03cf0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a6c6d37    ; 03cf4: v_add_nc_u32_e32 v54, v55, v54
    dd 0xbe8c2002    ; 03cf8: s_and_saveexec_b32 s12, s2
    dd 0x840d820b    ; 03cfc: s_lshl_b32 s13, s11, 2
    dd 0xbf870009    ; 03d00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e6e020d    ; 03d04: v_mov_b32_e32 v55, s13
    dd 0xbf880f9f    ; 03d08: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00003637    ; 03d0c: ds_store_b32 v55, v54
    dd 0x8c7e0c7e    ; 03d14: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbfc60000    ; 03d18: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03d1c: s_barrier_signal -1
    dd 0xbf07800b    ; 03d20: s_cmp_lg_u32 s11, 0
    dd 0x986a80c1    ; 03d24: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 03d28: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 03d2c: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x38000033    ; 03d30: ds_load_b128 v[56:59], v51
    dd 0xdbf80010, 0x4c000033    ; 03d38: ds_load_b96 v[76:78], v51 offset:16
    dd 0xbfc60001    ; 03d40: s_wait_dscnt 0x1
    dd 0xbf88ff8b    ; 03d44: s_wait_alu depctr_vm_vsrc(2)
    dd 0x026e7080    ; 03d48: v_cndmask_b32_e32 v55, 0, v56, vcc_lo
    dd 0x986a80c1    ; 03d4c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 03d50: s_cmp_gt_u32 s8, 0x5f
    dd 0x02707280    ; 03d58: v_cndmask_b32_e32 v56, 0, v57, vcc_lo
    dd 0x986a80c1    ; 03d5c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 03d60: s_cmp_gt_u32 s8, 0x7f
    dd 0x02727480    ; 03d68: v_cndmask_b32_e32 v57, 0, v58, vcc_lo
    dd 0x986a80c1    ; 03d6c: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a6e6f38    ; 03d70: v_add_nc_u32_e32 v55, v56, v55
    dd 0x02707680    ; 03d74: v_cndmask_b32_e32 v56, 0, v59, vcc_lo
    dd 0xbf08ff08, 0x0000009f    ; 03d78: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 03d80: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 03d84: s_wait_dscnt 0x0
    dd 0xcf409137, 0x00390080, 0x396a4c37    ; 03d88: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_cndmask_b32 v57, 0, v76, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 03d94: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 03d9c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 03da0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca609a80, 0x38367137    ; 03da4: v_dual_cndmask_b32 v56, 0, v77 :: v_dual_add_nc_u32 v55, v55, v56
    dd 0xbf08ff08, 0x000000df    ; 03dac: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 03db4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 03db8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf409137, 0x00390080, 0x396a4e37    ; 03dbc: v_dual_add_nc_u32 v55, v55, v57 :: v_dual_cndmask_b32 v57, 0, v78, vcc_lo
    dd 0xbf870091    ; 03dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a6e7137    ; 03dcc: v_add_nc_u32_e32 v55, v55, v56
    dd 0xd6550036, 0x04da7337    ; 03dd0: v_add3_u32 v54, v55, v57, v54
    dd 0xbf870091    ; 03dd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c6c6b36    ; 03ddc: v_sub_nc_u32_e32 v54, v54, v53
    dd 0x4a6c6c09    ; 03de0: v_add_nc_u32_e32 v54, s9, v54
    dd 0xbf870121    ; 03de4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4a6a6b36    ; 03de8: v_add_nc_u32_e32 v53, v54, v53
    dd 0x7c986c13    ; 03dec: v_cmp_gt_u32_e32 vcc_lo, s19, v54
    dd 0xd44b0008, 0x02026a13    ; 03df0: v_cmp_le_u32_e64 s8, s19, v53
    dd 0xd44c0009, 0x02026a13    ; 03df8: v_cmp_gt_u32_e64 s9, s19, v53
    dd 0x8b0b086a    ; 03e00: s_and_b32 s11, vcc_lo, s8
    dd 0x8c086a09    ; 03e04: s_or_b32 s8, s9, vcc_lo
    dd 0xbe89200b    ; 03e08: s_and_saveexec_b32 s9, s11
    dd 0xbfa5000a    ; 03e0c: s_cbranch_execz 10
    dd 0x7c986a1e    ; 03e10: v_cmp_gt_u32_e32 vcc_lo, s30, v53
    dd 0x91087e08    ; 03e14: s_and_not1_b32 s8, s8, exec_lo
    dd 0xd5207c35, 0x01aa0080    ; 03e18: v_add_co_ci_u32_e64 v53, null, 0, v0, vcc_lo
    dd 0xbf886f9f    ; 03e20: s_wait_alu depctr_va_vdst(6)
    dd 0xd834002c, 0x00003633    ; 03e24: ds_store_b32 v51, v54 offset:44
    dd 0xbf880f9f    ; 03e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380a09, 0x00003533    ; 03e30: ds_store_2addr_b32 v51, v53, v0 offset0:9 offset1:10
    dd 0x8c7e097e    ; 03e38: s_or_b32 exec_lo, exec_lo, s9
    dd 0x8b090807    ; 03e3c: s_and_b32 s9, s7, s8
    dd 0xbf870009    ; 03e40: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 03e44: s_and_saveexec_b32 s8, s9
    dd 0xd8340024, 0x00003433    ; 03e48: ds_store_b32 v51, v52 offset:36
    dd 0x8c7e087e    ; 03e50: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 03e54: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03e58: s_barrier_signal -1
    dd 0xbe8800c1    ; 03e5c: s_mov_b32 s8, -1
    dd 0xbf94ffff    ; 03e60: s_barrier_wait 0xffff
    dd 0xbf882f87    ; 03e64: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(1)
    dd 0xd8dc0a09, 0x36000033    ; 03e68: ds_load_2addr_b32 v[54:55], v51 offset0:9 offset1:10
    dd 0xbf880f87    ; 03e70: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xd8d8002c, 0x35000033    ; 03e74: ds_load_b32 v53, v51 offset:44
    dd 0xbfc60001    ; 03e7c: s_wait_dscnt 0x1
    dd 0x7e160536    ; 03e80: v_readfirstlane_b32 s11, v54
    dd 0x7e180537    ; 03e84: v_readfirstlane_b32 s12, v55
    dd 0xbfc60000    ; 03e88: s_wait_dscnt 0x0
    dd 0x7e120535    ; 03e8c: v_readfirstlane_b32 s9, v53
    dd 0xbf06c10b    ; 03e90: s_cmp_eq_u32 s11, -1
    dd 0xbfa2fb8d    ; 03e94: s_cbranch_scc1 64397
    dd 0xbf060c0b    ; 03e98: s_cmp_eq_u32 s11, s12
    dd 0x980c80c1    ; 03e9c: s_cselect_b32 s12, -1, 0
    dd 0xbf07800a    ; 03ea0: s_cmp_lg_u32 s10, 0
    dd 0x980d80c1    ; 03ea4: s_cselect_b32 s13, -1, 0
    dd 0xbf870499    ; 03ea8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0c0d0c    ; 03eac: s_and_b32 s12, s12, s13
    dd 0x8b0c7e0c    ; 03eb0: s_and_b32 s12, s12, exec_lo
    dd 0xbfa1000a    ; 03eb4: s_cbranch_scc0 10
    dd 0x84080a0b    ; 03eb8: s_lshl_b32 s8, s11, s10
    dd 0x840a0ac1    ; 03ebc: s_lshl_b32 s10, -1, s10
    dd 0x81a50825    ; 03ec0: s_sub_co_i32 s37, s37, s8
    dd 0xbe881e0a    ; 03ec4: s_not_b32 s8, s10
    dd 0x818a2625    ; 03ec8: s_sub_co_i32 s10, s37, s38
    dd 0x818b0825    ; 03ecc: s_sub_co_i32 s11, s37, s8
    dd 0xbf08080a    ; 03ed0: s_cmp_gt_u32 s10, s8
    dd 0xbe880080    ; 03ed4: s_mov_b32 s8, 0
    dd 0x9826260b    ; 03ed8: s_cselect_b32 s38, s11, s38
    dd 0xbfa0fb7c    ; 03edc: s_branch 64380
    dd 0x840a0a0b    ; 03ee0: s_lshl_b32 s10, s11, s10
    dd 0x810d8125    ; 03ee4: s_add_co_i32 s13, s37, 1
    dd 0x810ac10a    ; 03ee8: s_add_co_i32 s10, s10, -1
    dd 0xbf870499    ; 03eec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8a8c0a25    ; 03ef0: s_max_u32 s12, s37, s10
    dd 0x818a0a0c    ; 03ef4: s_sub_co_i32 s10, s12, s10
    dd 0xbf06800b    ; 03ef8: s_cmp_eq_u32 s11, 0
    dd 0x98100a0d    ; 03efc: s_cselect_b32 s16, s13, s10
    dd 0xbfa0fb73    ; 03f00: s_branch 64371
    dd 0xcf249080, 0x6a360080, 0x36083735    ; 03f04: v_dual_cndmask_b32 v53, 0, v54, vcc_lo :: v_dual_cndmask_b32 v54, 0, v55, s8
    dd 0xbf88ff83    ; 03f10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x09380080, 0x320b3237    ; 03f14: v_dual_cndmask_b32 v55, 0, v56, s9 :: v_dual_cndmask_b32 v50, 0, v50, s11
    dd 0xcf249080, 0x0d330080, 0x340c3433    ; 03f20: v_dual_cndmask_b32 v51, 0, v51, s13 :: v_dual_cndmask_b32 v52, 0, v52, s12
    dd 0xbf870093    ; 03f2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a6a6b36    ; 03f30: v_add_nc_u32_e32 v53, v54, v53
    dd 0xcf250080, 0x0a390135, 0x35003736    ; 03f34: v_dual_cndmask_b32 v54, 0, v57, s10 :: v_dual_add_nc_u32 v53, v53, v55
    dd 0xbf870091    ; 03f40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a6a6d35    ; 03f44: v_add_nc_u32_e32 v53, v53, v54
    dd 0x4a646535    ; 03f48: v_add_nc_u32_e32 v50, v53, v50
    dd 0xbf870091    ; 03f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a646732    ; 03f50: v_add_nc_u32_e32 v50, v50, v51
    dd 0x4a646932    ; 03f54: v_add_nc_u32_e32 v50, v50, v52
    dd 0xbf870091    ; 03f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c649732    ; 03f5c: v_sub_nc_u32_e32 v50, v50, v75
    dd 0x4a669932    ; 03f60: v_add_nc_u32_e32 v51, v50, v76
    dd 0xbfa001e4    ; 03f64: s_branch 484
    dd 0x8b6a247e    ; 03f68: s_and_b32 vcc_lo, exec_lo, s36
    dd 0x8a878110    ; 03f6c: s_max_u32 s7, s16, 1
    dd 0xbfa406ae    ; 03f70: s_cbranch_vccnz 1710
    dd 0xbfc00001    ; 03f74: s_wait_loadcnt 0x1
    dd 0x7c965c07    ; 03f78: v_cmp_le_u32_e32 vcc_lo, s7, v46
    dd 0xd658003b, 0x02010080    ; 03f7c: v_or3_b32 v59, 0, 0, 0
    dd 0xd5010032, 0x01a90280    ; 03f84: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c985e07    ; 03f8c: v_cmp_gt_u32_e32 vcc_lo, s7, v47
    dd 0xbf88ff83    ; 03f90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a90082    ; 03f94: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c986007    ; 03f9c: v_cmp_gt_u32_e32 vcc_lo, s7, v48
    dd 0xbf8700c2    ; 03fa0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x38646533    ; 03fa4: v_or_b32_e32 v50, v51, v50
    dd 0xd5010033, 0x01a90084    ; 03fa8: v_cndmask_b32_e64 v51, 4, 0, vcc_lo
    dd 0x7c986207    ; 03fb0: v_cmp_gt_u32_e32 vcc_lo, s7, v49
    dd 0xd5010034, 0x01a90088    ; 03fb4: v_cndmask_b32_e64 v52, 8, 0, vcc_lo
    dd 0xd658003a, 0x04d26533    ; 03fbc: v_or3_b32 v58, v51, v50, v52
    dd 0x8b087e23    ; 03fc4: s_and_b32 s8, s35, exec_lo
    dd 0xbfa10019    ; 03fc8: s_cbranch_scc0 25
    dd 0xbfc00000    ; 03fcc: s_wait_loadcnt 0x0
    dd 0x7c985407    ; 03fd0: v_cmp_gt_u32_e32 vcc_lo, s7, v42
    dd 0xd6580035, 0x02010080    ; 03fd4: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a90090    ; 03fdc: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c985607    ; 03fe4: v_cmp_gt_u32_e32 vcc_lo, s7, v43
    dd 0xbf870003    ; 03fe8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 03fec: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 03ff4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900a0    ; 03ff8: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c985807    ; 04000: v_cmp_gt_u32_e32 vcc_lo, s7, v44
    dd 0xd5010034, 0x01a900c0    ; 04004: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c985a07    ; 0400c: v_cmp_gt_u32_e32 vcc_lo, s7, v45
    dd 0xbf8700a2    ; 04010: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04014: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 0401c: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04028: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e22    ; 04030: s_and_b32 s8, s34, exec_lo
    dd 0xbfa1009b    ; 04034: s_cbranch_scc0 155
    dd 0xbfc00001    ; 04038: s_wait_loadcnt 0x1
    dd 0x7c984c07    ; 0403c: v_cmp_gt_u32_e32 vcc_lo, s7, v38
    dd 0xd6580035, 0x02010080    ; 04040: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 04048: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c984e07    ; 04054: v_cmp_gt_u32_e32 vcc_lo, s7, v39
    dd 0xbf870003    ; 04058: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 0405c: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 04064: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 04068: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c985007    ; 04074: v_cmp_gt_u32_e32 vcc_lo, s7, v40
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 04078: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c985207    ; 04084: v_cmp_gt_u32_e32 vcc_lo, s7, v41
    dd 0xbf8700a2    ; 04088: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 0408c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 04094: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 040a0: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e21    ; 040a8: s_and_b32 s8, s33, exec_lo
    dd 0xbfa2007f    ; 040ac: s_cbranch_scc1 127
    dd 0x8b087e1f    ; 040b0: s_and_b32 s8, s31, exec_lo
    dd 0xbfa1009b    ; 040b4: s_cbranch_scc0 155
    dd 0xbfc00001    ; 040b8: s_wait_loadcnt 0x1
    dd 0x7c983c07    ; 040bc: v_cmp_gt_u32_e32 vcc_lo, s7, v30
    dd 0xd6580035, 0x02010080    ; 040c0: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00010000    ; 040c8: v_cndmask_b32_e64 v50, 0x10000, 0, vcc_lo
    dd 0x7c983e07    ; 040d4: v_cmp_gt_u32_e32 vcc_lo, s7, v31
    dd 0xbf870003    ; 040d8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 040dc: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 040e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00020000    ; 040e8: v_cndmask_b32_e64 v51, 0x20000, 0, vcc_lo
    dd 0x7c984007    ; 040f4: v_cmp_gt_u32_e32 vcc_lo, s7, v32
    dd 0xd5010034, 0x01a900ff, 0x00040000    ; 040f8: v_cndmask_b32_e64 v52, 0x40000, 0, vcc_lo
    dd 0x7c984207    ; 04104: v_cmp_gt_u32_e32 vcc_lo, s7, v33
    dd 0xbf8700a2    ; 04108: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 0410c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00080000    ; 04114: v_cndmask_b32_e64 v51, 0x80000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04120: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1d    ; 04128: s_and_b32 s8, s29, exec_lo
    dd 0xbfa2007f    ; 0412c: s_cbranch_scc1 127
    dd 0x8b087e1c    ; 04130: s_and_b32 s8, s28, exec_lo
    dd 0xbfa1009b    ; 04134: s_cbranch_scc0 155
    dd 0xbfc00001    ; 04138: s_wait_loadcnt 0x1
    dd 0x7c982c07    ; 0413c: v_cmp_gt_u32_e32 vcc_lo, s7, v22
    dd 0xd6580035, 0x02010080    ; 04140: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x01000000    ; 04148: v_cndmask_b32_e64 v50, 0x1000000, 0, vcc_lo
    dd 0x7c982e07    ; 04154: v_cmp_gt_u32_e32 vcc_lo, s7, v23
    dd 0xbf870003    ; 04158: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 0415c: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 04164: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x02000000    ; 04168: v_cndmask_b32_e64 v51, 0x2000000, 0, vcc_lo
    dd 0x7c983007    ; 04174: v_cmp_gt_u32_e32 vcc_lo, s7, v24
    dd 0xd5010034, 0x01a900ff, 0x04000000    ; 04178: v_cndmask_b32_e64 v52, 0x4000000, 0, vcc_lo
    dd 0x7c983207    ; 04184: v_cmp_gt_u32_e32 vcc_lo, s7, v25
    dd 0xbf8700a2    ; 04188: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 0418c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x08000000    ; 04194: v_cndmask_b32_e64 v51, 0x8000000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 041a0: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1b    ; 041a8: s_and_b32 s8, s27, exec_lo
    dd 0xbfa2007f    ; 041ac: s_cbranch_scc1 127
    dd 0x8b087e1a    ; 041b0: s_and_b32 s8, s26, exec_lo
    dd 0xbfa1009a    ; 041b4: s_cbranch_scc0 154
    dd 0xbfc00001    ; 041b8: s_wait_loadcnt 0x1
    dd 0x7c961c07    ; 041bc: v_cmp_le_u32_e32 vcc_lo, s7, v14
    dd 0xd5010032, 0x01a90280    ; 041c0: v_cndmask_b32_e64 v50, 0, 1, vcc_lo
    dd 0x7c981e07    ; 041c8: v_cmp_gt_u32_e32 vcc_lo, s7, v15
    dd 0xbf88ff83    ; 041cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a90082    ; 041d0: v_cndmask_b32_e64 v51, 2, 0, vcc_lo
    dd 0x7c982007    ; 041d8: v_cmp_gt_u32_e32 vcc_lo, s7, v16
    dd 0xd5010034, 0x01a90084    ; 041dc: v_cndmask_b32_e64 v52, 4, 0, vcc_lo
    dd 0x7c982207    ; 041e4: v_cmp_gt_u32_e32 vcc_lo, s7, v17
    dd 0xbf870132    ; 041e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 041ec: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a90088    ; 041f4: v_cndmask_b32_e64 v51, 8, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 041fc: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 04204: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 0420c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 04210: v_or3_b32 v58, v52, 0, v58
    dd 0x8b087e19    ; 04218: s_and_b32 s8, s25, exec_lo
    dd 0xbfa20082    ; 0421c: s_cbranch_scc1 130
    dd 0x8b087e18    ; 04220: s_and_b32 s8, s24, exec_lo
    dd 0xbfa1009b    ; 04224: s_cbranch_scc0 155
    dd 0xbfc00001    ; 04228: s_wait_loadcnt 0x1
    dd 0x7c980c07    ; 0422c: v_cmp_gt_u32_e32 vcc_lo, s7, v6
    dd 0xd5010032, 0x01a900ff, 0x00000100    ; 04230: v_cndmask_b32_e64 v50, 0x100, 0, vcc_lo
    dd 0x7c980e07    ; 0423c: v_cmp_gt_u32_e32 vcc_lo, s7, v7
    dd 0xbf88ff83    ; 04240: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00000200    ; 04244: v_cndmask_b32_e64 v51, 0x200, 0, vcc_lo
    dd 0x7c981007    ; 04250: v_cmp_gt_u32_e32 vcc_lo, s7, v8
    dd 0xd5010034, 0x01a900ff, 0x00000400    ; 04254: v_cndmask_b32_e64 v52, 0x400, 0, vcc_lo
    dd 0x7c981207    ; 04260: v_cmp_gt_u32_e32 vcc_lo, s7, v9
    dd 0xbf870132    ; 04264: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 04268: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000800    ; 04270: v_cndmask_b32_e64 v51, 0x800, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 0427c: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 04284: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 0428c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 04290: v_or3_b32 v58, v52, 0, v58
    dd 0x8b087e0f    ; 04298: s_and_b32 s8, s15, exec_lo
    dd 0xbfa2007f    ; 0429c: s_cbranch_scc1 127
    dd 0xbfa0009a    ; 042a0: s_branch 154
    dd 0x8b087e21    ; 042a4: s_and_b32 s8, s33, exec_lo
    dd 0xbfa1ff81    ; 042a8: s_cbranch_scc0 65409
    dd 0xbfc00000    ; 042ac: s_wait_loadcnt 0x0
    dd 0x7c984407    ; 042b0: v_cmp_gt_u32_e32 vcc_lo, s7, v34
    dd 0xd6580035, 0x02010080    ; 042b4: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 042bc: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c984607    ; 042c8: v_cmp_gt_u32_e32 vcc_lo, s7, v35
    dd 0xbf870003    ; 042cc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 042d0: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 042d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 042dc: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c984807    ; 042e8: v_cmp_gt_u32_e32 vcc_lo, s7, v36
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 042ec: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c984a07    ; 042f8: v_cmp_gt_u32_e32 vcc_lo, s7, v37
    dd 0xbf8700a2    ; 042fc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04300: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 04308: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04314: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1f    ; 0431c: s_and_b32 s8, s31, exec_lo
    dd 0xbfa2ff65    ; 04320: s_cbranch_scc1 65381
    dd 0x8b087e1d    ; 04324: s_and_b32 s8, s29, exec_lo
    dd 0xbfa1ff81    ; 04328: s_cbranch_scc0 65409
    dd 0xbfc00000    ; 0432c: s_wait_loadcnt 0x0
    dd 0x7c983407    ; 04330: v_cmp_gt_u32_e32 vcc_lo, s7, v26
    dd 0xd6580035, 0x02010080    ; 04334: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x00100000    ; 0433c: v_cndmask_b32_e64 v50, 0x100000, 0, vcc_lo
    dd 0x7c983607    ; 04348: v_cmp_gt_u32_e32 vcc_lo, s7, v27
    dd 0xbf870003    ; 0434c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 04350: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 04358: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00200000    ; 0435c: v_cndmask_b32_e64 v51, 0x200000, 0, vcc_lo
    dd 0x7c983807    ; 04368: v_cmp_gt_u32_e32 vcc_lo, s7, v28
    dd 0xd5010034, 0x01a900ff, 0x00400000    ; 0436c: v_cndmask_b32_e64 v52, 0x400000, 0, vcc_lo
    dd 0x7c983a07    ; 04378: v_cmp_gt_u32_e32 vcc_lo, s7, v29
    dd 0xbf8700a2    ; 0437c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 04380: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00800000    ; 04388: v_cndmask_b32_e64 v51, 0x800000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04394: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1c    ; 0439c: s_and_b32 s8, s28, exec_lo
    dd 0xbfa2ff65    ; 043a0: s_cbranch_scc1 65381
    dd 0x8b087e1b    ; 043a4: s_and_b32 s8, s27, exec_lo
    dd 0xbfa1ff81    ; 043a8: s_cbranch_scc0 65409
    dd 0xbfc00000    ; 043ac: s_wait_loadcnt 0x0
    dd 0x7c982407    ; 043b0: v_cmp_gt_u32_e32 vcc_lo, s7, v18
    dd 0xd6580035, 0x02010080    ; 043b4: v_or3_b32 v53, 0, 0, 0
    dd 0xd5010032, 0x01a900ff, 0x10000000    ; 043bc: v_cndmask_b32_e64 v50, 0x10000000, 0, vcc_lo
    dd 0x7c982607    ; 043c8: v_cmp_gt_u32_e32 vcc_lo, s7, v19
    dd 0xbf870003    ; 043cc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658003b, 0x04ed0135    ; 043d0: v_or3_b32 v59, v53, 0, v59
    dd 0xbf88ff83    ; 043d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x20000000    ; 043dc: v_cndmask_b32_e64 v51, 0x20000000, 0, vcc_lo
    dd 0x7c982807    ; 043e8: v_cmp_gt_u32_e32 vcc_lo, s7, v20
    dd 0xd5010034, 0x01a900f4    ; 043ec: v_cndmask_b32_e64 v52, 2.0, 0, vcc_lo
    dd 0x7c982a07    ; 043f4: v_cmp_gt_u32_e32 vcc_lo, s7, v21
    dd 0xbf8700a2    ; 043f8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580032, 0x04d26732    ; 043fc: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x80000000    ; 04404: v_cndmask_b32_e64 v51, 0x80000000, 0, vcc_lo
    dd 0xd658003a, 0x04ea6732    ; 04410: v_or3_b32 v58, v50, v51, v58
    dd 0x8b087e1a    ; 04418: s_and_b32 s8, s26, exec_lo
    dd 0xbfa2ff66    ; 0441c: s_cbranch_scc1 65382
    dd 0x8b087e19    ; 04420: s_and_b32 s8, s25, exec_lo
    dd 0xbfa1ff7e    ; 04424: s_cbranch_scc0 65406
    dd 0xbfc00000    ; 04428: s_wait_loadcnt 0x0
    dd 0x7c981407    ; 0442c: v_cmp_gt_u32_e32 vcc_lo, s7, v10
    dd 0xd5010032, 0x01a90090    ; 04430: v_cndmask_b32_e64 v50, 16, 0, vcc_lo
    dd 0x7c981607    ; 04438: v_cmp_gt_u32_e32 vcc_lo, s7, v11
    dd 0xbf88ff83    ; 0443c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900a0    ; 04440: v_cndmask_b32_e64 v51, 32, 0, vcc_lo
    dd 0x7c981807    ; 04448: v_cmp_gt_u32_e32 vcc_lo, s7, v12
    dd 0xd5010034, 0x01a900c0    ; 0444c: v_cndmask_b32_e64 v52, 64, 0, vcc_lo
    dd 0x7c981a07    ; 04454: v_cmp_gt_u32_e32 vcc_lo, s7, v13
    dd 0xbf870132    ; 04458: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 0445c: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00000080    ; 04464: v_cndmask_b32_e64 v51, 0x80, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 04470: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 04478: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 04480: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 04484: v_or3_b32 v58, v52, 0, v58
    dd 0x8b087e18    ; 0448c: s_and_b32 s8, s24, exec_lo
    dd 0xbfa2ff65    ; 04490: s_cbranch_scc1 65381
    dd 0x8b087e0f    ; 04494: s_and_b32 s8, s15, exec_lo
    dd 0xbfa1001c    ; 04498: s_cbranch_scc0 28
    dd 0xbfc00000    ; 0449c: s_wait_loadcnt 0x0
    dd 0x7c980407    ; 044a0: v_cmp_gt_u32_e32 vcc_lo, s7, v2
    dd 0xd5010032, 0x01a900ff, 0x00001000    ; 044a4: v_cndmask_b32_e64 v50, 0x1000, 0, vcc_lo
    dd 0x7c980607    ; 044b0: v_cmp_gt_u32_e32 vcc_lo, s7, v3
    dd 0xbf88ff83    ; 044b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010033, 0x01a900ff, 0x00002000    ; 044b8: v_cndmask_b32_e64 v51, 0x2000, 0, vcc_lo
    dd 0x7c980807    ; 044c4: v_cmp_gt_u32_e32 vcc_lo, s7, v4
    dd 0xd5010034, 0x01a900ff, 0x00004000    ; 044c8: v_cndmask_b32_e64 v52, 0x4000, 0, vcc_lo
    dd 0x7c980a07    ; 044d4: v_cmp_gt_u32_e32 vcc_lo, s7, v5
    dd 0xbf870132    ; 044d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6580032, 0x04d26732    ; 044dc: v_or3_b32 v50, v50, v51, v52
    dd 0xd5010033, 0x01a900ff, 0x00008000    ; 044e4: v_cndmask_b32_e64 v51, 0x8000, 0, vcc_lo
    dd 0xd6580034, 0x02010080    ; 044f0: v_or3_b32 v52, 0, 0, 0
    dd 0xd658003b, 0x04ee6732    ; 044f8: v_or3_b32 v59, v50, v51, v59
    dd 0xbf870002    ; 04500: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd658003a, 0x04e90134    ; 04504: v_or3_b32 v58, v52, 0, v58
    dd 0xbf870091    ; 0450c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71e0032, 0x0201013a    ; 04510: v_bcnt_u32_b32 v50, v58, 0
    dd 0xd71e0032, 0x0202653b    ; 04518: v_bcnt_u32_b32 v50, v59, v50
    dd 0xbf880f83    ; 04520: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x33003249    ; 04524: ds_bpermute_b32 v51, v73, v50
    dd 0xbfc60000    ; 0452c: s_wait_dscnt 0x0
    dd 0xd5010033, 0x00050133    ; 04530: v_cndmask_b32_e64 v51, v51, 0, s1
    dd 0xbf870001    ; 04538: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666533    ; 0453c: v_add_nc_u32_e32 v51, v51, v50
    dd 0xbf880f9f    ; 04540: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003348    ; 04544: ds_bpermute_b32 v52, v72, v51
    dd 0xbfc60000    ; 0454c: s_wait_dscnt 0x0
    dd 0xd5010034, 0x00190134    ; 04550: v_cndmask_b32_e64 v52, v52, 0, s6
    dd 0xbf88ff83    ; 04558: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0455c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666734    ; 04560: v_add_nc_u32_e32 v51, v52, v51
    dd 0xbf880f9f    ; 04564: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003347    ; 04568: ds_bpermute_b32 v52, v71, v51
    dd 0xbfc60000    ; 04570: s_wait_dscnt 0x0
    dd 0xd5010034, 0x00150134    ; 04574: v_cndmask_b32_e64 v52, v52, 0, s5
    dd 0xbf88ff83    ; 0457c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666734    ; 04584: v_add_nc_u32_e32 v51, v52, v51
    dd 0xbf880f9f    ; 04588: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003346    ; 0458c: ds_bpermute_b32 v52, v70, v51
    dd 0xbfc60000    ; 04594: s_wait_dscnt 0x0
    dd 0xd5010034, 0x00110134    ; 04598: v_cndmask_b32_e64 v52, v52, 0, s4
    dd 0xbf88ff83    ; 045a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 045a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a666734    ; 045a8: v_add_nc_u32_e32 v51, v52, v51
    dd 0xbf880f9f    ; 045ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x34003345    ; 045b0: ds_bpermute_b32 v52, v69, v51
    dd 0xbfc60000    ; 045b8: s_wait_dscnt 0x0
    dd 0xd5010035, 0x000d0134    ; 045bc: v_cndmask_b32_e64 v53, v52, 0, s3
    dd 0x7e060500    ; 045c4: v_readfirstlane_b32 s3, v0
    dd 0xbf88ff83    ; 045c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8704b2    ; 045cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xca200080, 0x34326735    ; 045d0: v_dual_mov_b32 v52, 0 :: v_dual_add_nc_u32 v51, v53, v51
    dd 0x85018503    ; 045d8: s_lshr_b32 s1, s3, 5
    dd 0xbe842002    ; 045dc: s_and_saveexec_b32 s4, s2
    dd 0x8d02047e    ; 045e0: s_xor_b32 s2, exec_lo, s4
    dd 0x84048201    ; 045e4: s_lshl_b32 s4, s1, 2
    dd 0xbf870009    ; 045e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e6a0204    ; 045ec: v_mov_b32_e32 v53, s4
    dd 0xbf880f9f    ; 045f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00003335    ; 045f4: ds_store_b32 v53, v51
    dd 0x8c7e027e    ; 045fc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04600: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04604: s_barrier_signal -1
    dd 0xbf078001    ; 04608: s_cmp_lg_u32 s1, 0
    dd 0x986a80c1    ; 0460c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf03    ; 04610: s_cmp_gt_u32 s3, 63
    dd 0x980180c1    ; 04614: s_cselect_b32 s1, -1, 0
    dd 0xbf08ff03, 0x0000005f    ; 04618: s_cmp_gt_u32 s3, 0x5f
    dd 0xbf94ffff    ; 04620: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 04624: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x36000034    ; 04628: ds_load_b128 v[54:57], v52
    dd 0xdbfc0010, 0x44000034    ; 04630: ds_load_b128 v[68:71], v52 offset:16
    dd 0xbfc60001    ; 04638: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0463c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x6a360080, 0x35013734    ; 04640: v_dual_cndmask_b32 v52, 0, v54, vcc_lo :: v_dual_cndmask_b32 v53, 0, v55, s1
    dd 0x986a80c1    ; 0464c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x0000007f    ; 04650: s_cmp_gt_u32 s3, 0x7f
    dd 0xcf250080, 0x6a380137, 0x36003648    ; 04658: v_dual_cndmask_b32 v72, 0, v56, vcc_lo :: v_dual_add_nc_u32 v54, v55, v54
    dd 0x986a80c1    ; 04664: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca607280, 0x35346935    ; 04668: v_dual_cndmask_b32 v53, 0, v57 :: v_dual_add_nc_u32 v52, v53, v52
    dd 0xbf08ff03, 0x0000009f    ; 04670: s_cmp_gt_u32 s3, 0x9f
    dd 0x986a80c1    ; 04678: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 0467c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a689134    ; 04680: v_add_nc_u32_e32 v52, v52, v72
    dd 0x4a6c7136    ; 04684: v_add_nc_u32_e32 v54, v54, v56
    dd 0xbfc60000    ; 04688: s_wait_dscnt 0x0
    dd 0x026e8880    ; 0468c: v_cndmask_b32_e32 v55, 0, v68, vcc_lo
    dd 0xbf08ff03, 0x000000bf    ; 04690: s_cmp_gt_u32 s3, 0xbf
    dd 0x4a686b34    ; 04698: v_add_nc_u32_e32 v52, v52, v53
    dd 0x4a6c7336    ; 0469c: v_add_nc_u32_e32 v54, v54, v57
    dd 0x986a80c1    ; 046a0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff03, 0x000000df    ; 046a4: s_cmp_gt_u32 s3, 0xdf
    dd 0xbf870112    ; 046ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca608a80, 0x35346f34    ; 046b0: v_dual_cndmask_b32 v53, 0, v69 :: v_dual_add_nc_u32 v52, v52, v55
    dd 0x4a6c8936    ; 046b8: v_add_nc_u32_e32 v54, v54, v68
    dd 0x986a80c1    ; 046bc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 046c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xca608c80, 0x37346b34    ; 046c4: v_dual_cndmask_b32 v55, 0, v70 :: v_dual_add_nc_u32 v52, v52, v53
    dd 0xcf410136, 0x00450134, 0x34003735    ; 046cc: v_dual_add_nc_u32 v53, v54, v69 :: v_dual_add_nc_u32 v52, v52, v55
    dd 0xbf870091    ; 046d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c646534    ; 046dc: v_sub_nc_u32_e32 v50, v52, v50
    dd 0xcf410135, 0x00460132, 0x33003335    ; 046e0: v_dual_add_nc_u32 v53, v53, v70 :: v_dual_add_nc_u32 v51, v50, v51
    dd 0xbf870091    ; 046ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a688f35    ; 046f0: v_add_nc_u32_e32 v52, v53, v71
    dd 0x7e4e0534    ; 046f4: v_readfirstlane_b32 s39, v52
    dd 0xbf870001    ; 046f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xbf081e27    ; 046fc: s_cmp_gt_u32 s39, s30
    dd 0x980180c1    ; 04700: s_cselect_b32 s1, -1, 0
    dd 0x8b6a247e    ; 04704: s_and_b32 vcc_lo, exec_lo, s36
    dd 0xd5010032, 0x0005013b    ; 04708: v_cndmask_b32_e64 v50, v59, 0, s1
    dd 0xd5010034, 0x0005013a    ; 04710: v_cndmask_b32_e64 v52, v58, 0, s1
    dd 0xbfa4004d    ; 04718: s_cbranch_vccnz 77
    dd 0xbf8700a1    ; 0471c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x366a6881    ; 04720: v_and_b32_e32 v53, 1, v52
    dd 0xbe82007e    ; 04724: s_mov_b32 s2, exec_lo
    dd 0x7d946a81    ; 04728: v_cmpx_eq_u32_e32 1, v53
    dd 0xbfa5000e    ; 0472c: s_cbranch_execz 14
    dd 0xd6350035, 0x00382301    ; 04730: v_mad_u32 v53, v1, s17, s14
    dd 0xbfc00001    ; 04738: s_wait_loadcnt 0x1
    dd 0xcf408081, 0x0033012e, 0x36000038    ; 0473c: v_dual_add_nc_u32 v56, 1, v51 :: v_dual_mov_b32 v54, v46
    dd 0xbf870191    ; 04748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220138, 0x332e6683    ; 0474c: v_dual_mov_b32 v51, v56 :: v_dual_lshlrev_b32 v46, 3, v51
    dd 0xd6560037, 0x04f10b35    ; 04754: v_lshl_or_b32 v55, v53, 5, v60
    dd 0xbf880f9f    ; 0475c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000362e    ; 04760: ds_store_b64 v46, v[54:55] offset:48
    dd 0x8c7e027e    ; 04768: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00001    ; 0476c: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04770: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd72c002e, 0x02002301    ; 04774: v_mul_lo_u32 v46, v1, s17
    dd 0x366a6882    ; 0477c: v_and_b32_e32 v53, 2, v52
    dd 0xbe82007e    ; 04780: s_mov_b32 s2, exec_lo
    dd 0xbf870112    ; 04784: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd647002e, 0x02141d2e    ; 04788: v_add_lshl_u32 v46, v46, s14, 5
    dd 0x7d9a6a80    ; 04790: v_cmpx_ne_u32_e32 0, v53
    dd 0xbfa5000b    ; 04794: s_cbranch_execz 11
    dd 0xca20012f, 0x36346681    ; 04798: v_dual_mov_b32 v54, v47 :: v_dual_add_nc_u32 v53, 1, v51
    dd 0xbf870113    ; 047a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580037, 0x0206792e    ; 047a4: v_or3_b32 v55, v46, v60, 1
    dd 0xcf448083, 0x00330135, 0x3300002f    ; 047ac: v_dual_lshlrev_b32 v47, 3, v51 :: v_dual_mov_b32 v51, v53
    dd 0xbf880f9f    ; 047b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000362f    ; 047bc: ds_store_b64 v47, v[54:55] offset:48
    dd 0x8c7e027e    ; 047c4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 047c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365e6884    ; 047cc: v_and_b32_e32 v47, 4, v52
    dd 0xbe82007e    ; 047d0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 047d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5e80    ; 047d8: v_cmpx_ne_u32_e32 0, v47
    dd 0xbfa5000a    ; 047dc: s_cbranch_execz 10
    dd 0xca200130, 0x362e6681    ; 047e0: v_dual_mov_b32 v54, v48 :: v_dual_add_nc_u32 v47, 1, v51
    dd 0xd6580037, 0x020a792e    ; 047e8: v_or3_b32 v55, v46, v60, 2
    dd 0xbf870002    ; 047f0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca22012f, 0x33306683    ; 047f4: v_dual_mov_b32 v51, v47 :: v_dual_lshlrev_b32 v48, 3, v51
    dd 0xbf880f9f    ; 047fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00003630    ; 04800: ds_store_b64 v48, v[54:55] offset:48
    dd 0x8c7e027e    ; 04808: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365e6888    ; 0480c: v_and_b32_e32 v47, 8, v52
    dd 0xbe82007e    ; 04810: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04814: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5e80    ; 04818: v_cmpx_ne_u32_e32 0, v47
    dd 0xbfa5000b    ; 0481c: s_cbranch_execz 11
    dd 0xbf88ff83    ; 04820: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a606681    ; 04824: v_add_nc_u32_e32 v48, 1, v51
    dd 0xd658002f, 0x020e792e    ; 04828: v_or3_b32 v47, v46, v60, 3
    dd 0xca220131, 0x2e306683    ; 04830: v_dual_mov_b32 v46, v49 :: v_dual_lshlrev_b32 v49, 3, v51
    dd 0xbf870003    ; 04838: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e660330    ; 0483c: v_mov_b32_e32 v51, v48
    dd 0xbf881f9f    ; 04840: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340030, 0x00002e31    ; 04844: ds_store_b64 v49, v[46:47] offset:48
    dd 0x8c7e027e    ; 0484c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04850: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e23    ; 04854: s_and_b32 s2, s35, exec_lo
    dd 0xbfa101f3    ; 04858: s_cbranch_scc0 499
    dd 0xbfc00001    ; 0485c: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04860: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365c6890    ; 04864: v_and_b32_e32 v46, 16, v52
    dd 0xbf870001    ; 04868: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a5c80    ; 0486c: v_cmp_ne_u32_e32 vcc_lo, 0, v46
    dd 0x385c02a0    ; 04870: v_or_b32_e32 v46, 32, v1
    dd 0xbe82206a    ; 04874: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000e    ; 04878: s_cbranch_execz 14
    dd 0xbf8700b1    ; 0487c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd635002f, 0x0038232e    ; 04880: v_mad_u32 v47, v46, s17, s14
    dd 0xbfc00000    ; 04888: s_wait_loadcnt 0x0
    dd 0xca20012a, 0x30346681    ; 0488c: v_dual_mov_b32 v48, v42 :: v_dual_add_nc_u32 v53, 1, v51
    dd 0xca220135, 0x332a6683    ; 04894: v_dual_mov_b32 v51, v53 :: v_dual_lshlrev_b32 v42, 3, v51
    dd 0xbf870003    ; 0489c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560031, 0x04f10b2f    ; 048a0: v_lshl_or_b32 v49, v47, 5, v60
    dd 0xbf880f9f    ; 048a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000302a    ; 048ac: ds_store_b64 v42, v[48:49] offset:48
    dd 0x8c7e027e    ; 048b4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 048b8: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 048bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468a0    ; 048c0: v_and_b32_e32 v42, 32, v52
    dd 0xbe82007e    ; 048c4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 048c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 048cc: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa50010    ; 048d0: s_cbranch_execz 16
    dd 0xd72c002a, 0x0200232e    ; 048d4: v_mul_lo_u32 v42, v46, s17
    dd 0x4a606681    ; 048dc: v_add_nc_u32_e32 v48, 1, v51
    dd 0xbf870122    ; 048e0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647002f, 0x02141d2a    ; 048e4: v_add_lshl_u32 v47, v42, s14, 5
    dd 0x7e54032b    ; 048ec: v_mov_b32_e32 v42, v43
    dd 0xd658002b, 0x0206792f    ; 048f0: v_or3_b32 v43, v47, v60, 1
    dd 0xbf870004    ; 048f8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x00330130, 0x3300002f    ; 048fc: v_dual_lshlrev_b32 v47, 3, v51 :: v_dual_mov_b32 v51, v48
    dd 0xbf880f9f    ; 04908: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2f    ; 0490c: ds_store_b64 v47, v[42:43] offset:48
    dd 0x8c7e027e    ; 04914: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04918: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468c0    ; 0491c: v_and_b32_e32 v42, 64, v52
    dd 0xbe82007e    ; 04920: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04924: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 04928: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa50010    ; 0492c: s_cbranch_execz 16
    dd 0xd72c002a, 0x0200232e    ; 04930: v_mul_lo_u32 v42, v46, s17
    dd 0x4a5e6681    ; 04938: v_add_nc_u32_e32 v47, 1, v51
    dd 0xbf8701a2    ; 0493c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002b, 0x02141d2a    ; 04940: v_add_lshl_u32 v43, v42, s14, 5
    dd 0xcf21112c, 0x00000083, 0x2c00332a    ; 04948: v_dual_mov_b32 v42, v44 :: v_dual_lshlrev_b32 v44, 3, v51
    dd 0x7e66032f    ; 04954: v_mov_b32_e32 v51, v47
    dd 0xbf870003    ; 04958: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002b, 0x020a792b    ; 0495c: v_or3_b32 v43, v43, v60, 2
    dd 0xbf880f9f    ; 04964: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2c    ; 04968: ds_store_b64 v44, v[42:43] offset:48
    dd 0x8c7e027e    ; 04970: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04974: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468ff, 0x00000080    ; 04978: v_and_b32_e32 v42, 0x80, v52
    dd 0xbe82007e    ; 04980: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04984: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 04988: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa5000f    ; 0498c: s_cbranch_execz 15
    dd 0xd72c002a, 0x0200232e    ; 04990: v_mul_lo_u32 v42, v46, s17
    dd 0x4a586681    ; 04998: v_add_nc_u32_e32 v44, 1, v51
    dd 0xbf8701a2    ; 0499c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647002b, 0x02141d2a    ; 049a0: v_add_lshl_u32 v43, v42, s14, 5
    dd 0xca22012d, 0x2a2c6683    ; 049a8: v_dual_mov_b32 v42, v45 :: v_dual_lshlrev_b32 v45, 3, v51
    dd 0x7e66032c    ; 049b0: v_mov_b32_e32 v51, v44
    dd 0xbf870003    ; 049b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658002b, 0x020e792b    ; 049b8: v_or3_b32 v43, v43, v60, 3
    dd 0xbf880f9f    ; 049c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a2d    ; 049c4: ds_store_b64 v45, v[42:43] offset:48
    dd 0x8c7e027e    ; 049cc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 049d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e22    ; 049d4: s_and_b32 s2, s34, exec_lo
    dd 0xbfa20195    ; 049d8: s_cbranch_scc1 405
    dd 0x8b027e21    ; 049dc: s_and_b32 s2, s33, exec_lo
    dd 0xbfa101f2    ; 049e0: s_cbranch_scc0 498
    dd 0xbfc00001    ; 049e4: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 049e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00001000    ; 049ec: v_and_b32_e32 v38, 0x1000, v52
    dd 0xbf870001    ; 049f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a4c80    ; 049f8: v_cmp_ne_u32_e32 vcc_lo, 0, v38
    dd 0x384c02ff, 0x00000060    ; 049fc: v_or_b32_e32 v38, 0x60, v1
    dd 0xbe82206a    ; 04a04: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 04a08: s_cbranch_execz 15
    dd 0xbf8700b1    ; 04a0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350027, 0x00382326    ; 04a10: v_mad_u32 v39, v38, s17, s14
    dd 0xbfc00000    ; 04a18: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x00330122, 0x2800002a    ; 04a1c: v_dual_add_nc_u32 v42, 1, v51 :: v_dual_mov_b32 v40, v34
    dd 0xca22012a, 0x33226683    ; 04a28: v_dual_mov_b32 v51, v42 :: v_dual_lshlrev_b32 v34, 3, v51
    dd 0xbf870003    ; 04a30: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560029, 0x04f10b27    ; 04a34: v_lshl_or_b32 v41, v39, 5, v60
    dd 0xbf880f9f    ; 04a3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002822    ; 04a40: ds_store_b64 v34, v[40:41] offset:48
    dd 0x8c7e027e    ; 04a48: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04a4c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04a50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00002000    ; 04a54: v_and_b32_e32 v34, 0x2000, v52
    dd 0xbe82007e    ; 04a5c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04a60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 04a64: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa50010    ; 04a68: s_cbranch_execz 16
    dd 0xd72c0022, 0x02002326    ; 04a6c: v_mul_lo_u32 v34, v38, s17
    dd 0x4a506681    ; 04a74: v_add_nc_u32_e32 v40, 1, v51
    dd 0xbf870122    ; 04a78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470027, 0x02141d22    ; 04a7c: v_add_lshl_u32 v39, v34, s14, 5
    dd 0x7e440323    ; 04a84: v_mov_b32_e32 v34, v35
    dd 0xd6580023, 0x02067927    ; 04a88: v_or3_b32 v35, v39, v60, 1
    dd 0xbf870004    ; 04a90: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x00330128, 0x33000027    ; 04a94: v_dual_lshlrev_b32 v39, 3, v51 :: v_dual_mov_b32 v51, v40
    dd 0xbf880f9f    ; 04aa0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002227    ; 04aa4: ds_store_b64 v39, v[34:35] offset:48
    dd 0x8c7e027e    ; 04aac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04ab0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00004000    ; 04ab4: v_and_b32_e32 v34, 0x4000, v52
    dd 0xbe82007e    ; 04abc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04ac0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 04ac4: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa50010    ; 04ac8: s_cbranch_execz 16
    dd 0xd72c0022, 0x02002326    ; 04acc: v_mul_lo_u32 v34, v38, s17
    dd 0x4a4e6681    ; 04ad4: v_add_nc_u32_e32 v39, 1, v51
    dd 0xbf8701a2    ; 04ad8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470023, 0x02141d22    ; 04adc: v_add_lshl_u32 v35, v34, s14, 5
    dd 0xcf211124, 0x00000083, 0x24003322    ; 04ae4: v_dual_mov_b32 v34, v36 :: v_dual_lshlrev_b32 v36, 3, v51
    dd 0x7e660327    ; 04af0: v_mov_b32_e32 v51, v39
    dd 0xbf870003    ; 04af4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580023, 0x020a7923    ; 04af8: v_or3_b32 v35, v35, v60, 2
    dd 0xbf880f9f    ; 04b00: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002224    ; 04b04: ds_store_b64 v36, v[34:35] offset:48
    dd 0x8c7e027e    ; 04b0c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04b10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00008000    ; 04b14: v_and_b32_e32 v34, 0x8000, v52
    dd 0xbe82007e    ; 04b1c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04b20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 04b24: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5000f    ; 04b28: s_cbranch_execz 15
    dd 0xd72c0022, 0x02002326    ; 04b2c: v_mul_lo_u32 v34, v38, s17
    dd 0x4a486681    ; 04b34: v_add_nc_u32_e32 v36, 1, v51
    dd 0xbf8701a2    ; 04b38: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470023, 0x02141d22    ; 04b3c: v_add_lshl_u32 v35, v34, s14, 5
    dd 0xca220125, 0x22246683    ; 04b44: v_dual_mov_b32 v34, v37 :: v_dual_lshlrev_b32 v37, 3, v51
    dd 0x7e660324    ; 04b4c: v_mov_b32_e32 v51, v36
    dd 0xbf870003    ; 04b50: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580023, 0x020e7923    ; 04b54: v_or3_b32 v35, v35, v60, 3
    dd 0xbf880f9f    ; 04b5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002225    ; 04b60: ds_store_b64 v37, v[34:35] offset:48
    dd 0x8c7e027e    ; 04b68: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04b6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1f    ; 04b70: s_and_b32 s2, s31, exec_lo
    dd 0xbfa2018f    ; 04b74: s_cbranch_scc1 399
    dd 0x8b027e1d    ; 04b78: s_and_b32 s2, s29, exec_lo
    dd 0xbfa101ec    ; 04b7c: s_cbranch_scc0 492
    dd 0xbfc00001    ; 04b80: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04b84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00100000    ; 04b88: v_and_b32_e32 v30, 0x100000, v52
    dd 0xbe82007e    ; 04b90: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04b94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 04b98: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000e    ; 04b9c: s_cbranch_execz 14
    dd 0xd635001f, 0x00382343    ; 04ba0: v_mad_u32 v31, v67, s17, s14
    dd 0xbfc00000    ; 04ba8: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x0033011a, 0x1e000020    ; 04bac: v_dual_add_nc_u32 v32, 1, v51 :: v_dual_mov_b32 v30, v26
    dd 0xbf870191    ; 04bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220120, 0x331a6683    ; 04bbc: v_dual_mov_b32 v51, v32 :: v_dual_lshlrev_b32 v26, 3, v51
    dd 0xd656001f, 0x04f10b1f    ; 04bc4: v_lshl_or_b32 v31, v31, 5, v60
    dd 0xbf880f9f    ; 04bcc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e1a    ; 04bd0: ds_store_b64 v26, v[30:31] offset:48
    dd 0x8c7e027e    ; 04bd8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04bdc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04be0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x00200000    ; 04be4: v_and_b32_e32 v26, 0x200000, v52
    dd 0xbe82007e    ; 04bec: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04bf0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 04bf4: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa5000f    ; 04bf8: s_cbranch_execz 15
    dd 0xd72c001a, 0x02002343    ; 04bfc: v_mul_lo_u32 v26, v67, s17
    dd 0x4a3e6681    ; 04c04: v_add_nc_u32_e32 v31, 1, v51
    dd 0xbf870122    ; 04c08: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647001e, 0x02141d1a    ; 04c0c: v_add_lshl_u32 v30, v26, s14, 5
    dd 0x7e34031b    ; 04c14: v_mov_b32_e32 v26, v27
    dd 0xd658001b, 0x0206791e    ; 04c18: v_or3_b32 v27, v30, v60, 1
    dd 0xbf870004    ; 04c20: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22011f, 0x331e6683    ; 04c24: v_dual_mov_b32 v51, v31 :: v_dual_lshlrev_b32 v30, 3, v51
    dd 0xbf880f9f    ; 04c2c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1e    ; 04c30: ds_store_b64 v30, v[26:27] offset:48
    dd 0x8c7e027e    ; 04c38: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04c3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x00400000    ; 04c40: v_and_b32_e32 v26, 0x400000, v52
    dd 0xbe82007e    ; 04c48: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04c4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 04c50: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa50010    ; 04c54: s_cbranch_execz 16
    dd 0xd72c001a, 0x02002343    ; 04c58: v_mul_lo_u32 v26, v67, s17
    dd 0x4a3c6681    ; 04c60: v_add_nc_u32_e32 v30, 1, v51
    dd 0xbf8701a2    ; 04c64: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001b, 0x02141d1a    ; 04c68: v_add_lshl_u32 v27, v26, s14, 5
    dd 0xcf21111c, 0x00000083, 0x1c00331a    ; 04c70: v_dual_mov_b32 v26, v28 :: v_dual_lshlrev_b32 v28, 3, v51
    dd 0x7e66031e    ; 04c7c: v_mov_b32_e32 v51, v30
    dd 0xbf870003    ; 04c80: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001b, 0x020a791b    ; 04c84: v_or3_b32 v27, v27, v60, 2
    dd 0xbf880f9f    ; 04c8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1c    ; 04c90: ds_store_b64 v28, v[26:27] offset:48
    dd 0x8c7e027e    ; 04c98: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04c9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x00800000    ; 04ca0: v_and_b32_e32 v26, 0x800000, v52
    dd 0xbe82007e    ; 04ca8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04cac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 04cb0: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa5000f    ; 04cb4: s_cbranch_execz 15
    dd 0xd72c001a, 0x02002343    ; 04cb8: v_mul_lo_u32 v26, v67, s17
    dd 0x4a386681    ; 04cc0: v_add_nc_u32_e32 v28, 1, v51
    dd 0xbf8701a2    ; 04cc4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001b, 0x02141d1a    ; 04cc8: v_add_lshl_u32 v27, v26, s14, 5
    dd 0xca22011d, 0x1a1c6683    ; 04cd0: v_dual_mov_b32 v26, v29 :: v_dual_lshlrev_b32 v29, 3, v51
    dd 0x7e66031c    ; 04cd8: v_mov_b32_e32 v51, v28
    dd 0xbf870003    ; 04cdc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001b, 0x020e791b    ; 04ce0: v_or3_b32 v27, v27, v60, 3
    dd 0xbf880f9f    ; 04ce8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a1d    ; 04cec: ds_store_b64 v29, v[26:27] offset:48
    dd 0x8c7e027e    ; 04cf4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04cf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1c    ; 04cfc: s_and_b32 s2, s28, exec_lo
    dd 0xbfa2018d    ; 04d00: s_cbranch_scc1 397
    dd 0x8b027e1b    ; 04d04: s_and_b32 s2, s27, exec_lo
    dd 0xbfa101ea    ; 04d08: s_cbranch_scc0 490
    dd 0xbfc00001    ; 04d0c: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04d10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x10000000    ; 04d14: v_and_b32_e32 v22, 0x10000000, v52
    dd 0xbf870001    ; 04d1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c9a2c80    ; 04d20: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x382c02ff, 0x000000e0    ; 04d24: v_or_b32_e32 v22, 0xe0, v1
    dd 0xbe82206a    ; 04d2c: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5000f    ; 04d30: s_cbranch_execz 15
    dd 0xbf8700b1    ; 04d34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350017, 0x00382316    ; 04d38: v_mad_u32 v23, v22, s17, s14
    dd 0xbfc00000    ; 04d40: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x00330112, 0x1800001a    ; 04d44: v_dual_add_nc_u32 v26, 1, v51 :: v_dual_mov_b32 v24, v18
    dd 0xca22011a, 0x33126683    ; 04d50: v_dual_mov_b32 v51, v26 :: v_dual_lshlrev_b32 v18, 3, v51
    dd 0xbf870003    ; 04d58: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560019, 0x04f10b17    ; 04d5c: v_lshl_or_b32 v25, v23, 5, v60
    dd 0xbf880f9f    ; 04d64: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001812    ; 04d68: ds_store_b64 v18, v[24:25] offset:48
    dd 0x8c7e027e    ; 04d70: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04d74: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04d78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362468ff, 0x20000000    ; 04d7c: v_and_b32_e32 v18, 0x20000000, v52
    dd 0xbe82007e    ; 04d84: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04d88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 04d8c: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa50010    ; 04d90: s_cbranch_execz 16
    dd 0xd72c0012, 0x02002316    ; 04d94: v_mul_lo_u32 v18, v22, s17
    dd 0x4a306681    ; 04d9c: v_add_nc_u32_e32 v24, 1, v51
    dd 0xbf870122    ; 04da0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470017, 0x02141d12    ; 04da4: v_add_lshl_u32 v23, v18, s14, 5
    dd 0x7e240313    ; 04dac: v_mov_b32_e32 v18, v19
    dd 0xd6580013, 0x02067917    ; 04db0: v_or3_b32 v19, v23, v60, 1
    dd 0xbf870004    ; 04db8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf448083, 0x00330118, 0x33000017    ; 04dbc: v_dual_lshlrev_b32 v23, 3, v51 :: v_dual_mov_b32 v51, v24
    dd 0xbf880f9f    ; 04dc8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001217    ; 04dcc: ds_store_b64 v23, v[18:19] offset:48
    dd 0x8c7e027e    ; 04dd4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04dd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362468f4    ; 04ddc: v_and_b32_e32 v18, 2.0, v52
    dd 0xbe82007e    ; 04de0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04de4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 04de8: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa50010    ; 04dec: s_cbranch_execz 16
    dd 0xd72c0012, 0x02002316    ; 04df0: v_mul_lo_u32 v18, v22, s17
    dd 0x4a2e6681    ; 04df8: v_add_nc_u32_e32 v23, 1, v51
    dd 0xbf8701a2    ; 04dfc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470013, 0x02141d12    ; 04e00: v_add_lshl_u32 v19, v18, s14, 5
    dd 0xcf211114, 0x00000083, 0x14003312    ; 04e08: v_dual_mov_b32 v18, v20 :: v_dual_lshlrev_b32 v20, 3, v51
    dd 0x7e660317    ; 04e14: v_mov_b32_e32 v51, v23
    dd 0xbf870003    ; 04e18: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580013, 0x020a7913    ; 04e1c: v_or3_b32 v19, v19, v60, 2
    dd 0xbf880f9f    ; 04e24: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001214    ; 04e28: ds_store_b64 v20, v[18:19] offset:48
    dd 0x8c7e027e    ; 04e30: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04e34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362468ff, 0x80000000    ; 04e38: v_and_b32_e32 v18, 0x80000000, v52
    dd 0xbe82007e    ; 04e40: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04e44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 04e48: v_cmpx_ne_u32_e32 0, v18
    dd 0xbfa5000f    ; 04e4c: s_cbranch_execz 15
    dd 0xd72c0012, 0x02002316    ; 04e50: v_mul_lo_u32 v18, v22, s17
    dd 0x4a286681    ; 04e58: v_add_nc_u32_e32 v20, 1, v51
    dd 0xbf8701a2    ; 04e5c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470013, 0x02141d12    ; 04e60: v_add_lshl_u32 v19, v18, s14, 5
    dd 0xca220115, 0x12146683    ; 04e68: v_dual_mov_b32 v18, v21 :: v_dual_lshlrev_b32 v21, 3, v51
    dd 0x7e660314    ; 04e70: v_mov_b32_e32 v51, v20
    dd 0xbf870003    ; 04e74: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580013, 0x020e7913    ; 04e78: v_or3_b32 v19, v19, v60, 3
    dd 0xbf880f9f    ; 04e80: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001215    ; 04e84: ds_store_b64 v21, v[18:19] offset:48
    dd 0x8c7e027e    ; 04e8c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04e90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1a    ; 04e94: s_and_b32 s2, s26, exec_lo
    dd 0xbfa20188    ; 04e98: s_cbranch_scc1 392
    dd 0x8b027e19    ; 04e9c: s_and_b32 s2, s25, exec_lo
    dd 0xbfa101e1    ; 04ea0: s_cbranch_scc0 481
    dd 0xbfc00001    ; 04ea4: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 04ea8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6490    ; 04eac: v_and_b32_e32 v14, 16, v50
    dd 0xbe82007e    ; 04eb0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04eb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 04eb8: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000e    ; 04ebc: s_cbranch_execz 14
    dd 0xd635000f, 0x00382342    ; 04ec0: v_mad_u32 v15, v66, s17, s14
    dd 0xbfc00000    ; 04ec8: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x0033010a, 0x0e000010    ; 04ecc: v_dual_add_nc_u32 v16, 1, v51 :: v_dual_mov_b32 v14, v10
    dd 0xbf870191    ; 04ed8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220110, 0x330a6683    ; 04edc: v_dual_mov_b32 v51, v16 :: v_dual_lshlrev_b32 v10, 3, v51
    dd 0xd656000f, 0x04f10b0f    ; 04ee4: v_lshl_or_b32 v15, v15, 5, v60
    dd 0xbf880f9f    ; 04eec: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e0a    ; 04ef0: ds_store_b64 v10, v[14:15] offset:48
    dd 0x8c7e027e    ; 04ef8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 04efc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 04f00: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464a0    ; 04f04: v_and_b32_e32 v10, 32, v50
    dd 0xbe82007e    ; 04f08: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 04f10: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000f    ; 04f14: s_cbranch_execz 15
    dd 0xd72c000a, 0x02002342    ; 04f18: v_mul_lo_u32 v10, v66, s17
    dd 0x4a1e6681    ; 04f20: v_add_nc_u32_e32 v15, 1, v51
    dd 0xbf870122    ; 04f24: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647000e, 0x02141d0a    ; 04f28: v_add_lshl_u32 v14, v10, s14, 5
    dd 0x7e14030b    ; 04f30: v_mov_b32_e32 v10, v11
    dd 0xd658000b, 0x0206790e    ; 04f34: v_or3_b32 v11, v14, v60, 1
    dd 0xbf870004    ; 04f3c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22010f, 0x330e6683    ; 04f40: v_dual_mov_b32 v51, v15 :: v_dual_lshlrev_b32 v14, 3, v51
    dd 0xbf880f9f    ; 04f48: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0e    ; 04f4c: ds_store_b64 v14, v[10:11] offset:48
    dd 0x8c7e027e    ; 04f54: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04f58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464c0    ; 04f5c: v_and_b32_e32 v10, 64, v50
    dd 0xbe82007e    ; 04f60: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 04f68: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa50010    ; 04f6c: s_cbranch_execz 16
    dd 0xd72c000a, 0x02002342    ; 04f70: v_mul_lo_u32 v10, v66, s17
    dd 0x4a1c6681    ; 04f78: v_add_nc_u32_e32 v14, 1, v51
    dd 0xbf8701a2    ; 04f7c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000b, 0x02141d0a    ; 04f80: v_add_lshl_u32 v11, v10, s14, 5
    dd 0xcf21110c, 0x00000083, 0x0c00330a    ; 04f88: v_dual_mov_b32 v10, v12 :: v_dual_lshlrev_b32 v12, 3, v51
    dd 0x7e66030e    ; 04f94: v_mov_b32_e32 v51, v14
    dd 0xbf870003    ; 04f98: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000b, 0x020a790b    ; 04f9c: v_or3_b32 v11, v11, v60, 2
    dd 0xbf880f9f    ; 04fa4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0c    ; 04fa8: ds_store_b64 v12, v[10:11] offset:48
    dd 0x8c7e027e    ; 04fb0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04fb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464ff, 0x00000080    ; 04fb8: v_and_b32_e32 v10, 0x80, v50
    dd 0xbe82007e    ; 04fc0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04fc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 04fc8: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000f    ; 04fcc: s_cbranch_execz 15
    dd 0xd72c000a, 0x02002342    ; 04fd0: v_mul_lo_u32 v10, v66, s17
    dd 0x4a186681    ; 04fd8: v_add_nc_u32_e32 v12, 1, v51
    dd 0xbf8701a2    ; 04fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000b, 0x02141d0a    ; 04fe0: v_add_lshl_u32 v11, v10, s14, 5
    dd 0xca22010d, 0x0a0c6683    ; 04fe8: v_dual_mov_b32 v10, v13 :: v_dual_lshlrev_b32 v13, 3, v51
    dd 0x7e66030c    ; 04ff0: v_mov_b32_e32 v51, v12
    dd 0xbf870003    ; 04ff4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000b, 0x020e790b    ; 04ff8: v_or3_b32 v11, v11, v60, 3
    dd 0xbf880f9f    ; 05000: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a0d    ; 05004: ds_store_b64 v13, v[10:11] offset:48
    dd 0x8c7e027e    ; 0500c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05010: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e18    ; 05014: s_and_b32 s2, s24, exec_lo
    dd 0xbfa20185    ; 05018: s_cbranch_scc1 389
    dd 0x8b027e0f    ; 0501c: s_and_b32 s2, s15, exec_lo
    dd 0xbfa201e2    ; 05020: s_cbranch_scc1 482
    dd 0xbfa0023f    ; 05024: s_branch 575
    dd 0x8b027e22    ; 05028: s_and_b32 s2, s34, exec_lo
    dd 0xbfa1fe6b    ; 0502c: s_cbranch_scc0 65131
    dd 0xbfc00000    ; 05030: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05034: s_wait_alu depctr_vm_vsrc(0)
    dd 0x365468ff, 0x00000100    ; 05038: v_and_b32_e32 v42, 0x100, v52
    dd 0xbe82007e    ; 05040: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05044: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 05048: v_cmpx_ne_u32_e32 0, v42
    dd 0xbfa5000d    ; 0504c: s_cbranch_execz 13
    dd 0xd635002b, 0x00382341    ; 05050: v_mad_u32 v43, v65, s17, s14
    dd 0xcf408081, 0x00330126, 0x2a00002c    ; 05058: v_dual_add_nc_u32 v44, 1, v51 :: v_dual_mov_b32 v42, v38
    dd 0xbf870191    ; 05064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22012c, 0x33266683    ; 05068: v_dual_mov_b32 v51, v44 :: v_dual_lshlrev_b32 v38, 3, v51
    dd 0xd656002b, 0x04f10b2b    ; 05070: v_lshl_or_b32 v43, v43, 5, v60
    dd 0xbf880f9f    ; 05078: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002a26    ; 0507c: ds_store_b64 v38, v[42:43] offset:48
    dd 0x8c7e027e    ; 05084: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05088: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00000200    ; 0508c: v_and_b32_e32 v38, 0x200, v52
    dd 0xbe82007e    ; 05094: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05098: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 0509c: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000f    ; 050a0: s_cbranch_execz 15
    dd 0xd72c0026, 0x02002341    ; 050a4: v_mul_lo_u32 v38, v65, s17
    dd 0x4a566681    ; 050ac: v_add_nc_u32_e32 v43, 1, v51
    dd 0xbf870122    ; 050b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647002a, 0x02141d26    ; 050b4: v_add_lshl_u32 v42, v38, s14, 5
    dd 0x7e4c0327    ; 050bc: v_mov_b32_e32 v38, v39
    dd 0xd6580027, 0x0206792a    ; 050c0: v_or3_b32 v39, v42, v60, 1
    dd 0xbf870004    ; 050c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22012b, 0x332a6683    ; 050cc: v_dual_mov_b32 v51, v43 :: v_dual_lshlrev_b32 v42, 3, v51
    dd 0xbf880f9f    ; 050d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000262a    ; 050d8: ds_store_b64 v42, v[38:39] offset:48
    dd 0x8c7e027e    ; 050e0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 050e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00000400    ; 050e8: v_and_b32_e32 v38, 0x400, v52
    dd 0xbe82007e    ; 050f0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 050f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 050f8: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa50010    ; 050fc: s_cbranch_execz 16
    dd 0xd72c0026, 0x02002341    ; 05100: v_mul_lo_u32 v38, v65, s17
    dd 0x4a546681    ; 05108: v_add_nc_u32_e32 v42, 1, v51
    dd 0xbf8701a2    ; 0510c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470027, 0x02141d26    ; 05110: v_add_lshl_u32 v39, v38, s14, 5
    dd 0xcf211128, 0x00000083, 0x28003326    ; 05118: v_dual_mov_b32 v38, v40 :: v_dual_lshlrev_b32 v40, 3, v51
    dd 0x7e66032a    ; 05124: v_mov_b32_e32 v51, v42
    dd 0xbf870003    ; 05128: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580027, 0x020a7927    ; 0512c: v_or3_b32 v39, v39, v60, 2
    dd 0xbf880f9f    ; 05134: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002628    ; 05138: ds_store_b64 v40, v[38:39] offset:48
    dd 0x8c7e027e    ; 05140: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05144: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364c68ff, 0x00000800    ; 05148: v_and_b32_e32 v38, 0x800, v52
    dd 0xbe82007e    ; 05150: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05154: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4c80    ; 05158: v_cmpx_ne_u32_e32 0, v38
    dd 0xbfa5000f    ; 0515c: s_cbranch_execz 15
    dd 0xd72c0026, 0x02002341    ; 05160: v_mul_lo_u32 v38, v65, s17
    dd 0x4a506681    ; 05168: v_add_nc_u32_e32 v40, 1, v51
    dd 0xbf8701a2    ; 0516c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470027, 0x02141d26    ; 05170: v_add_lshl_u32 v39, v38, s14, 5
    dd 0xca220129, 0x26286683    ; 05178: v_dual_mov_b32 v38, v41 :: v_dual_lshlrev_b32 v41, 3, v51
    dd 0x7e660328    ; 05180: v_mov_b32_e32 v51, v40
    dd 0xbf870003    ; 05184: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580027, 0x020e7927    ; 05188: v_or3_b32 v39, v39, v60, 3
    dd 0xbf880f9f    ; 05190: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00002629    ; 05194: ds_store_b64 v41, v[38:39] offset:48
    dd 0x8c7e027e    ; 0519c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 051a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e21    ; 051a4: s_and_b32 s2, s33, exec_lo
    dd 0xbfa2fe0e    ; 051a8: s_cbranch_scc1 65038
    dd 0x8b027e1f    ; 051ac: s_and_b32 s2, s31, exec_lo
    dd 0xbfa1fe71    ; 051b0: s_cbranch_scc0 65137
    dd 0xbfc00000    ; 051b4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 051b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364468ff, 0x00010000    ; 051bc: v_and_b32_e32 v34, 0x10000, v52
    dd 0xbe82007e    ; 051c4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 051c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 051cc: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5000d    ; 051d0: s_cbranch_execz 13
    dd 0xd6350023, 0x00382340    ; 051d4: v_mad_u32 v35, v64, s17, s14
    dd 0xcf408081, 0x0033011e, 0x22000024    ; 051dc: v_dual_add_nc_u32 v36, 1, v51 :: v_dual_mov_b32 v34, v30
    dd 0xbf870191    ; 051e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220124, 0x331e6683    ; 051ec: v_dual_mov_b32 v51, v36 :: v_dual_lshlrev_b32 v30, 3, v51
    dd 0xd6560023, 0x04f10b23    ; 051f4: v_lshl_or_b32 v35, v35, 5, v60
    dd 0xbf880f9f    ; 051fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000221e    ; 05200: ds_store_b64 v30, v[34:35] offset:48
    dd 0x8c7e027e    ; 05208: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0520c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00020000    ; 05210: v_and_b32_e32 v30, 0x20000, v52
    dd 0xbe82007e    ; 05218: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0521c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 05220: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000f    ; 05224: s_cbranch_execz 15
    dd 0xd72c001e, 0x02002340    ; 05228: v_mul_lo_u32 v30, v64, s17
    dd 0x4a466681    ; 05230: v_add_nc_u32_e32 v35, 1, v51
    dd 0xbf870122    ; 05234: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470022, 0x02141d1e    ; 05238: v_add_lshl_u32 v34, v30, s14, 5
    dd 0x7e3c031f    ; 05240: v_mov_b32_e32 v30, v31
    dd 0xd658001f, 0x02067922    ; 05244: v_or3_b32 v31, v34, v60, 1
    dd 0xbf870004    ; 0524c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220123, 0x33226683    ; 05250: v_dual_mov_b32 v51, v35 :: v_dual_lshlrev_b32 v34, 3, v51
    dd 0xbf880f9f    ; 05258: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e22    ; 0525c: ds_store_b64 v34, v[30:31] offset:48
    dd 0x8c7e027e    ; 05264: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05268: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00040000    ; 0526c: v_and_b32_e32 v30, 0x40000, v52
    dd 0xbe82007e    ; 05274: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05278: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 0527c: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa50010    ; 05280: s_cbranch_execz 16
    dd 0xd72c001e, 0x02002340    ; 05284: v_mul_lo_u32 v30, v64, s17
    dd 0x4a446681    ; 0528c: v_add_nc_u32_e32 v34, 1, v51
    dd 0xbf8701a2    ; 05290: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001f, 0x02141d1e    ; 05294: v_add_lshl_u32 v31, v30, s14, 5
    dd 0xcf211120, 0x00000083, 0x2000331e    ; 0529c: v_dual_mov_b32 v30, v32 :: v_dual_lshlrev_b32 v32, 3, v51
    dd 0x7e660322    ; 052a8: v_mov_b32_e32 v51, v34
    dd 0xbf870003    ; 052ac: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001f, 0x020a791f    ; 052b0: v_or3_b32 v31, v31, v60, 2
    dd 0xbf880f9f    ; 052b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e20    ; 052bc: ds_store_b64 v32, v[30:31] offset:48
    dd 0x8c7e027e    ; 052c4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 052c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c68ff, 0x00080000    ; 052cc: v_and_b32_e32 v30, 0x80000, v52
    dd 0xbe82007e    ; 052d4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 052d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3c80    ; 052dc: v_cmpx_ne_u32_e32 0, v30
    dd 0xbfa5000f    ; 052e0: s_cbranch_execz 15
    dd 0xd72c001e, 0x02002340    ; 052e4: v_mul_lo_u32 v30, v64, s17
    dd 0x4a406681    ; 052ec: v_add_nc_u32_e32 v32, 1, v51
    dd 0xbf8701a2    ; 052f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647001f, 0x02141d1e    ; 052f4: v_add_lshl_u32 v31, v30, s14, 5
    dd 0xca220121, 0x1e206683    ; 052fc: v_dual_mov_b32 v30, v33 :: v_dual_lshlrev_b32 v33, 3, v51
    dd 0x7e660320    ; 05304: v_mov_b32_e32 v51, v32
    dd 0xbf870003    ; 05308: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658001f, 0x020e791f    ; 0530c: v_or3_b32 v31, v31, v60, 3
    dd 0xbf880f9f    ; 05314: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001e21    ; 05318: ds_store_b64 v33, v[30:31] offset:48
    dd 0x8c7e027e    ; 05320: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05324: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1d    ; 05328: s_and_b32 s2, s29, exec_lo
    dd 0xbfa2fe14    ; 0532c: s_cbranch_scc1 65044
    dd 0x8b027e1c    ; 05330: s_and_b32 s2, s28, exec_lo
    dd 0xbfa1fe73    ; 05334: s_cbranch_scc0 65139
    dd 0xbfc00000    ; 05338: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0533c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363468ff, 0x01000000    ; 05340: v_and_b32_e32 v26, 0x1000000, v52
    dd 0xbe82007e    ; 05348: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0534c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 05350: v_cmpx_ne_u32_e32 0, v26
    dd 0xbfa5000d    ; 05354: s_cbranch_execz 13
    dd 0xd635001b, 0x0038233f    ; 05358: v_mad_u32 v27, v63, s17, s14
    dd 0xcf408081, 0x00330116, 0x1a00001c    ; 05360: v_dual_add_nc_u32 v28, 1, v51 :: v_dual_mov_b32 v26, v22
    dd 0xbf870191    ; 0536c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22011c, 0x33166683    ; 05370: v_dual_mov_b32 v51, v28 :: v_dual_lshlrev_b32 v22, 3, v51
    dd 0xd656001b, 0x04f10b1b    ; 05378: v_lshl_or_b32 v27, v27, 5, v60
    dd 0xbf880f9f    ; 05380: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001a16    ; 05384: ds_store_b64 v22, v[26:27] offset:48
    dd 0x8c7e027e    ; 0538c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05390: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x02000000    ; 05394: v_and_b32_e32 v22, 0x2000000, v52
    dd 0xbe82007e    ; 0539c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 053a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 053a4: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000f    ; 053a8: s_cbranch_execz 15
    dd 0xd72c0016, 0x0200233f    ; 053ac: v_mul_lo_u32 v22, v63, s17
    dd 0x4a366681    ; 053b4: v_add_nc_u32_e32 v27, 1, v51
    dd 0xbf870122    ; 053b8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647001a, 0x02141d16    ; 053bc: v_add_lshl_u32 v26, v22, s14, 5
    dd 0x7e2c0317    ; 053c4: v_mov_b32_e32 v22, v23
    dd 0xd6580017, 0x0206791a    ; 053c8: v_or3_b32 v23, v26, v60, 1
    dd 0xbf870004    ; 053d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22011b, 0x331a6683    ; 053d4: v_dual_mov_b32 v51, v27 :: v_dual_lshlrev_b32 v26, 3, v51
    dd 0xbf880f9f    ; 053dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000161a    ; 053e0: ds_store_b64 v26, v[22:23] offset:48
    dd 0x8c7e027e    ; 053e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 053ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x04000000    ; 053f0: v_and_b32_e32 v22, 0x4000000, v52
    dd 0xbe82007e    ; 053f8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 053fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 05400: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa50010    ; 05404: s_cbranch_execz 16
    dd 0xd72c0016, 0x0200233f    ; 05408: v_mul_lo_u32 v22, v63, s17
    dd 0x4a346681    ; 05410: v_add_nc_u32_e32 v26, 1, v51
    dd 0xbf8701a2    ; 05414: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470017, 0x02141d16    ; 05418: v_add_lshl_u32 v23, v22, s14, 5
    dd 0xcf211118, 0x00000083, 0x18003316    ; 05420: v_dual_mov_b32 v22, v24 :: v_dual_lshlrev_b32 v24, 3, v51
    dd 0x7e66031a    ; 0542c: v_mov_b32_e32 v51, v26
    dd 0xbf870003    ; 05430: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580017, 0x020a7917    ; 05434: v_or3_b32 v23, v23, v60, 2
    dd 0xbf880f9f    ; 0543c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001618    ; 05440: ds_store_b64 v24, v[22:23] offset:48
    dd 0x8c7e027e    ; 05448: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0544c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c68ff, 0x08000000    ; 05450: v_and_b32_e32 v22, 0x8000000, v52
    dd 0xbe82007e    ; 05458: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0545c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2c80    ; 05460: v_cmpx_ne_u32_e32 0, v22
    dd 0xbfa5000f    ; 05464: s_cbranch_execz 15
    dd 0xd72c0016, 0x0200233f    ; 05468: v_mul_lo_u32 v22, v63, s17
    dd 0x4a306681    ; 05470: v_add_nc_u32_e32 v24, 1, v51
    dd 0xbf8701a2    ; 05474: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470017, 0x02141d16    ; 05478: v_add_lshl_u32 v23, v22, s14, 5
    dd 0xca220119, 0x16186683    ; 05480: v_dual_mov_b32 v22, v25 :: v_dual_lshlrev_b32 v25, 3, v51
    dd 0x7e660318    ; 05488: v_mov_b32_e32 v51, v24
    dd 0xbf870003    ; 0548c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580017, 0x020e7917    ; 05490: v_or3_b32 v23, v23, v60, 3
    dd 0xbf880f9f    ; 05498: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00001619    ; 0549c: ds_store_b64 v25, v[22:23] offset:48
    dd 0x8c7e027e    ; 054a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 054a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e1b    ; 054ac: s_and_b32 s2, s27, exec_lo
    dd 0xbfa2fe16    ; 054b0: s_cbranch_scc1 65046
    dd 0x8b027e1a    ; 054b4: s_and_b32 s2, s26, exec_lo
    dd 0xbfa1fe78    ; 054b8: s_cbranch_scc0 65144
    dd 0xbfc00000    ; 054bc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 054c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36246481    ; 054c4: v_and_b32_e32 v18, 1, v50
    dd 0xbe82007e    ; 054c8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 054cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d942481    ; 054d0: v_cmpx_eq_u32_e32 1, v18
    dd 0xbfa5000d    ; 054d4: s_cbranch_execz 13
    dd 0xd6350013, 0x0038233e    ; 054d8: v_mad_u32 v19, v62, s17, s14
    dd 0xcf408081, 0x0033010e, 0x12000014    ; 054e0: v_dual_add_nc_u32 v20, 1, v51 :: v_dual_mov_b32 v18, v14
    dd 0xbf870191    ; 054ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca220114, 0x330e6683    ; 054f0: v_dual_mov_b32 v51, v20 :: v_dual_lshlrev_b32 v14, 3, v51
    dd 0xd6560013, 0x04f10b13    ; 054f8: v_lshl_or_b32 v19, v19, 5, v60
    dd 0xbf880f9f    ; 05500: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000120e    ; 05504: ds_store_b64 v14, v[18:19] offset:48
    dd 0x8c7e027e    ; 0550c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05510: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6482    ; 05514: v_and_b32_e32 v14, 2, v50
    dd 0xbe82007e    ; 05518: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0551c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 05520: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000f    ; 05524: s_cbranch_execz 15
    dd 0xd72c000e, 0x0200233e    ; 05528: v_mul_lo_u32 v14, v62, s17
    dd 0x4a266681    ; 05530: v_add_nc_u32_e32 v19, 1, v51
    dd 0xbf870122    ; 05534: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470012, 0x02141d0e    ; 05538: v_add_lshl_u32 v18, v14, s14, 5
    dd 0x7e1c030f    ; 05540: v_mov_b32_e32 v14, v15
    dd 0xd658000f, 0x02067912    ; 05544: v_or3_b32 v15, v18, v60, 1
    dd 0xbf870004    ; 0554c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220113, 0x33126683    ; 05550: v_dual_mov_b32 v51, v19 :: v_dual_lshlrev_b32 v18, 3, v51
    dd 0xbf880f9f    ; 05558: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e12    ; 0555c: ds_store_b64 v18, v[14:15] offset:48
    dd 0x8c7e027e    ; 05564: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05568: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6484    ; 0556c: v_and_b32_e32 v14, 4, v50
    dd 0xbe82007e    ; 05570: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05574: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 05578: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa50010    ; 0557c: s_cbranch_execz 16
    dd 0xd72c000e, 0x0200233e    ; 05580: v_mul_lo_u32 v14, v62, s17
    dd 0x4a246681    ; 05588: v_add_nc_u32_e32 v18, 1, v51
    dd 0xbf8701a2    ; 0558c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000f, 0x02141d0e    ; 05590: v_add_lshl_u32 v15, v14, s14, 5
    dd 0xcf211110, 0x00000083, 0x1000330e    ; 05598: v_dual_mov_b32 v14, v16 :: v_dual_lshlrev_b32 v16, 3, v51
    dd 0x7e660312    ; 055a4: v_mov_b32_e32 v51, v18
    dd 0xbf870003    ; 055a8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000f, 0x020a790f    ; 055ac: v_or3_b32 v15, v15, v60, 2
    dd 0xbf880f9f    ; 055b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e10    ; 055b8: ds_store_b64 v16, v[14:15] offset:48
    dd 0x8c7e027e    ; 055c0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 055c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c6488    ; 055c8: v_and_b32_e32 v14, 8, v50
    dd 0xbe82007e    ; 055cc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 055d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1c80    ; 055d4: v_cmpx_ne_u32_e32 0, v14
    dd 0xbfa5000f    ; 055d8: s_cbranch_execz 15
    dd 0xd72c000e, 0x0200233e    ; 055dc: v_mul_lo_u32 v14, v62, s17
    dd 0x4a206681    ; 055e4: v_add_nc_u32_e32 v16, 1, v51
    dd 0xbf8701a2    ; 055e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd647000f, 0x02141d0e    ; 055ec: v_add_lshl_u32 v15, v14, s14, 5
    dd 0xca220111, 0x0e106683    ; 055f4: v_dual_mov_b32 v14, v17 :: v_dual_lshlrev_b32 v17, 3, v51
    dd 0x7e660310    ; 055fc: v_mov_b32_e32 v51, v16
    dd 0xbf870003    ; 05600: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd658000f, 0x020e790f    ; 05604: v_or3_b32 v15, v15, v60, 3
    dd 0xbf880f9f    ; 0560c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000e11    ; 05610: ds_store_b64 v17, v[14:15] offset:48
    dd 0x8c7e027e    ; 05618: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0561c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e19    ; 05620: s_and_b32 s2, s25, exec_lo
    dd 0xbfa2fe1f    ; 05624: s_cbranch_scc1 65055
    dd 0x8b027e18    ; 05628: s_and_b32 s2, s24, exec_lo
    dd 0xbfa1fe7b    ; 0562c: s_cbranch_scc0 65147
    dd 0xbfc00000    ; 05630: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05634: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361464ff, 0x00000100    ; 05638: v_and_b32_e32 v10, 0x100, v50
    dd 0xbe82007e    ; 05640: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05644: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 05648: v_cmpx_ne_u32_e32 0, v10
    dd 0xbfa5000d    ; 0564c: s_cbranch_execz 13
    dd 0xd635000b, 0x0038233d    ; 05650: v_mad_u32 v11, v61, s17, s14
    dd 0xcf408081, 0x00330106, 0x0a00000c    ; 05658: v_dual_add_nc_u32 v12, 1, v51 :: v_dual_mov_b32 v10, v6
    dd 0xbf870191    ; 05664: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca22010c, 0x33066683    ; 05668: v_dual_mov_b32 v51, v12 :: v_dual_lshlrev_b32 v6, 3, v51
    dd 0xd656000b, 0x04f10b0b    ; 05670: v_lshl_or_b32 v11, v11, 5, v60
    dd 0xbf880f9f    ; 05678: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000a06    ; 0567c: ds_store_b64 v6, v[10:11] offset:48
    dd 0x8c7e027e    ; 05684: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05688: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00000200    ; 0568c: v_and_b32_e32 v6, 0x200, v50
    dd 0xbe82007e    ; 05694: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05698: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 0569c: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa5000f    ; 056a0: s_cbranch_execz 15
    dd 0xd72c0006, 0x0200233d    ; 056a4: v_mul_lo_u32 v6, v61, s17
    dd 0x4a166681    ; 056ac: v_add_nc_u32_e32 v11, 1, v51
    dd 0xbf870122    ; 056b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd647000a, 0x02141d06    ; 056b4: v_add_lshl_u32 v10, v6, s14, 5
    dd 0x7e0c0307    ; 056bc: v_mov_b32_e32 v6, v7
    dd 0xd6580007, 0x0206790a    ; 056c0: v_or3_b32 v7, v10, v60, 1
    dd 0xbf870004    ; 056c8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca22010b, 0x330a6683    ; 056cc: v_dual_mov_b32 v51, v11 :: v_dual_lshlrev_b32 v10, 3, v51
    dd 0xbf880f9f    ; 056d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x0000060a    ; 056d8: ds_store_b64 v10, v[6:7] offset:48
    dd 0x8c7e027e    ; 056e0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 056e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00000400    ; 056e8: v_and_b32_e32 v6, 0x400, v50
    dd 0xbe82007e    ; 056f0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 056f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 056f8: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa50010    ; 056fc: s_cbranch_execz 16
    dd 0xd72c0006, 0x0200233d    ; 05700: v_mul_lo_u32 v6, v61, s17
    dd 0x4a146681    ; 05708: v_add_nc_u32_e32 v10, 1, v51
    dd 0xbf8701a2    ; 0570c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470007, 0x02141d06    ; 05710: v_add_lshl_u32 v7, v6, s14, 5
    dd 0xcf211108, 0x00000083, 0x08003306    ; 05718: v_dual_mov_b32 v6, v8 :: v_dual_lshlrev_b32 v8, 3, v51
    dd 0x7e66030a    ; 05724: v_mov_b32_e32 v51, v10
    dd 0xbf870003    ; 05728: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580007, 0x020a7907    ; 0572c: v_or3_b32 v7, v7, v60, 2
    dd 0xbf880f9f    ; 05734: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000608    ; 05738: ds_store_b64 v8, v[6:7] offset:48
    dd 0x8c7e027e    ; 05740: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05744: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00000800    ; 05748: v_and_b32_e32 v6, 0x800, v50
    dd 0xbe82007e    ; 05750: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05754: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 05758: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa5000f    ; 0575c: s_cbranch_execz 15
    dd 0xd72c0006, 0x0200233d    ; 05760: v_mul_lo_u32 v6, v61, s17
    dd 0x4a106681    ; 05768: v_add_nc_u32_e32 v8, 1, v51
    dd 0xbf8701a2    ; 0576c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470007, 0x02141d06    ; 05770: v_add_lshl_u32 v7, v6, s14, 5
    dd 0xca220109, 0x06086683    ; 05778: v_dual_mov_b32 v6, v9 :: v_dual_lshlrev_b32 v9, 3, v51
    dd 0x7e660308    ; 05780: v_mov_b32_e32 v51, v8
    dd 0xbf870003    ; 05784: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580007, 0x020e7907    ; 05788: v_or3_b32 v7, v7, v60, 3
    dd 0xbf880f9f    ; 05790: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000609    ; 05794: ds_store_b64 v9, v[6:7] offset:48
    dd 0x8c7e027e    ; 0579c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 057a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e0f    ; 057a4: s_and_b32 s2, s15, exec_lo
    dd 0xbfa1005e    ; 057a8: s_cbranch_scc0 94
    dd 0xbfc00001    ; 057ac: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 057b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c64ff, 0x00001000    ; 057b4: v_and_b32_e32 v6, 0x1000, v50
    dd 0x380202ff, 0x00000160    ; 057bc: v_or_b32_e32 v1, 0x160, v1
    dd 0xbe82007e    ; 057c4: s_mov_b32 s2, exec_lo
    dd 0xbf870002    ; 057c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7d9a0c80    ; 057cc: v_cmpx_ne_u32_e32 0, v6
    dd 0xbfa5000f    ; 057d0: s_cbranch_execz 15
    dd 0xbf8700b2    ; 057d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd6350007, 0x00382301    ; 057d8: v_mad_u32 v7, v1, s17, s14
    dd 0xbfc00000    ; 057e0: s_wait_loadcnt 0x0
    dd 0xcf408081, 0x00330102, 0x06000008    ; 057e4: v_dual_add_nc_u32 v8, 1, v51 :: v_dual_mov_b32 v6, v2
    dd 0xca220108, 0x33026683    ; 057f0: v_dual_mov_b32 v51, v8 :: v_dual_lshlrev_b32 v2, 3, v51
    dd 0xbf870003    ; 057f8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6560007, 0x04f10b07    ; 057fc: v_lshl_or_b32 v7, v7, 5, v60
    dd 0xbf880f9f    ; 05804: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000602    ; 05808: ds_store_b64 v2, v[6:7] offset:48
    dd 0x8c7e027e    ; 05810: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc00000    ; 05814: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05818: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360464ff, 0x00002000    ; 0581c: v_and_b32_e32 v2, 0x2000, v50
    dd 0xbe82007e    ; 05824: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05828: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 0582c: v_cmpx_ne_u32_e32 0, v2
    dd 0xbfa5000f    ; 05830: s_cbranch_execz 15
    dd 0xd72c0002, 0x02002301    ; 05834: v_mul_lo_u32 v2, v1, s17
    dd 0x4a0e6681    ; 0583c: v_add_nc_u32_e32 v7, 1, v51
    dd 0xbf870122    ; 05840: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6470006, 0x02141d02    ; 05844: v_add_lshl_u32 v6, v2, s14, 5
    dd 0x7e040303    ; 0584c: v_mov_b32_e32 v2, v3
    dd 0xd6580003, 0x02067906    ; 05850: v_or3_b32 v3, v6, v60, 1
    dd 0xbf870004    ; 05858: s_delay_alu instid0(VALU_DEP_4)
    dd 0xca220107, 0x33066683    ; 0585c: v_dual_mov_b32 v51, v7 :: v_dual_lshlrev_b32 v6, 3, v51
    dd 0xbf880f9f    ; 05864: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000206    ; 05868: ds_store_b64 v6, v[2:3] offset:48
    dd 0x8c7e027e    ; 05870: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05874: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360464ff, 0x00004000    ; 05878: v_and_b32_e32 v2, 0x4000, v50
    dd 0xbe82007e    ; 05880: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05884: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 05888: v_cmpx_ne_u32_e32 0, v2
    dd 0xbfa50010    ; 0588c: s_cbranch_execz 16
    dd 0xd72c0002, 0x02002301    ; 05890: v_mul_lo_u32 v2, v1, s17
    dd 0x4a0c6681    ; 05898: v_add_nc_u32_e32 v6, 1, v51
    dd 0xbf8701a2    ; 0589c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6470003, 0x02141d02    ; 058a0: v_add_lshl_u32 v3, v2, s14, 5
    dd 0xcf211104, 0x00000083, 0x04003302    ; 058a8: v_dual_mov_b32 v2, v4 :: v_dual_lshlrev_b32 v4, 3, v51
    dd 0x7e660306    ; 058b4: v_mov_b32_e32 v51, v6
    dd 0xbf870003    ; 058b8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6580003, 0x020a7903    ; 058bc: v_or3_b32 v3, v3, v60, 2
    dd 0xbf880f9f    ; 058c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000204    ; 058c8: ds_store_b64 v4, v[2:3] offset:48
    dd 0x8c7e027e    ; 058d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 058d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360464ff, 0x00008000    ; 058d8: v_and_b32_e32 v2, 0x8000, v50
    dd 0xbe82007e    ; 058e0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 058e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 058e8: v_cmpx_ne_u32_e32 0, v2
    dd 0xbfa5000c    ; 058ec: s_cbranch_execz 12
    dd 0xd72c0001, 0x02002301    ; 058f0: v_mul_lo_u32 v1, v1, s17
    dd 0x7e040305    ; 058f8: v_mov_b32_e32 v2, v5
    dd 0xbf870092    ; 058fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6470001, 0x02141d01    ; 05900: v_add_lshl_u32 v1, v1, s14, 5
    dd 0xd6580003, 0x020e7901    ; 05908: v_or3_b32 v3, v1, v60, 3
    dd 0x30026683    ; 05910: v_lshlrev_b32_e32 v1, 3, v51
    dd 0xbf880f9f    ; 05914: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340030, 0x00000201    ; 05918: ds_store_b64 v1, v[2:3] offset:48
    dd 0x8c7e027e    ; 05920: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05924: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05928: s_barrier_signal -1
    dd 0x8b6a017e    ; 0592c: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbf94ffff    ; 05930: s_barrier_wait 0xffff
    dd 0xbfa30018    ; 05934: s_cbranch_vccz 24
    dd 0xbe822000    ; 05938: s_and_saveexec_b32 s2, s0
    dd 0xbfa5002e    ; 0593c: s_cbranch_execz 46
    dd 0x8c00ff27, 0x80000000    ; 05940: s_or_b32 s0, s39, 0x80000000
    dd 0x8b01017e    ; 05948: s_and_b32 s1, exec_lo, s1
    dd 0x980000ff, 0x80000000    ; 0594c: s_cselect_b32 s0, 0x80000000, s0
    dd 0x980110c1    ; 05954: s_cselect_b32 s1, -1, s16
    dd 0xbf88ff83    ; 05958: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100000, 0x00000001    ; 0595c: v_dual_mov_b32 v0, s0 :: v_dual_mov_b32 v1, s1
    dd 0x8100810e    ; 05964: s_add_co_i32 s0, s14, 1
    dd 0xbe810080    ; 05968: s_mov_b32 s1, 0
    dd 0xbfc00000    ; 0596c: s_wait_loadcnt 0x0
    dd 0x7e040280    ; 05970: v_mov_b32_e32 v2, 0
    dd 0x84808300    ; 05974: s_lshl_b64 s[0:1], s[0:1], 3
    dd 0xbfc70000    ; 05978: s_wait_kmcnt 0x0
    dd 0xa9800014    ; 0597c: s_add_nc_u64 s[0:1], s[20:21], s[0:1]
    dd 0xbf880f9f    ; 05980: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c000, 0x00000000, 0x00000002    ; 05984: global_store_b64 v2, v[0:1], s[0:1]
    dd 0xbfb60003    ; 05990: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05994: s_endpgm
    dd 0x30000081    ; 05998: v_lshlrev_b32_e32 v0, 1, v0
    dd 0xbe82007e    ; 0599c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 059a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980027    ; 059a4: v_cmpx_gt_u32_e32 s39, v0
    dd 0xbfa5000f    ; 059a8: s_cbranch_execz 15
    dd 0xbfc00000    ; 059ac: s_wait_loadcnt 0x0
    dd 0x30080083    ; 059b0: v_lshlrev_b32_e32 v4, 3, v0
    dd 0xbe8f0080    ; 059b4: s_mov_b32 s15, 0
    dd 0xbf870499    ; 059b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8484120e    ; 059bc: s_lshl_b64 s[4:5], s[14:15], s18
    dd 0x84848304    ; 059c0: s_lshl_b64 s[4:5], s[4:5], 3
    dd 0xbf880f83    ; 059c4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0030, 0x00000004    ; 059c8: ds_load_b128 v[0:3], v4 offset:48
    dd 0xbfc70000    ; 059d0: s_wait_kmcnt 0x0
    dd 0xa9840416    ; 059d4: s_add_nc_u64 s[4:5], s[22:23], s[4:5]
    dd 0xbfc60000    ; 059d8: s_wait_dscnt 0x0
    dd 0xee074004, 0x00000000, 0x00000004    ; 059dc: global_store_b128 v4, v[0:3], s[4:5]
    dd 0xbfc50000    ; 059e8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 059ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe822000    ; 059f0: s_and_saveexec_b32 s2, s0
    dd 0xbfa6ffd2    ; 059f4: s_cbranch_execnz 65490
    dd 0xbfb60003    ; 059f8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 059fc: s_endpgm
    dd 0xca100080, 0x33320080    ; 05a00: v_dual_mov_b32 v51, 0 :: v_dual_mov_b32 v50, 0
    dd 0x8b017e09    ; 05a08: s_and_b32 s1, s9, exec_lo
    dd 0xbfa2ec24    ; 05a0c: s_cbranch_scc1 60452
    dd 0xbfa0ed16    ; 05a10: s_branch 60694
    dd 0x7e743a80    ; 05a14: v_mov_b64_e32 v[58:59], 0
    dd 0xbf088408    ; 05a18: s_cmp_gt_u32 s8, 4
    dd 0x982380c1    ; 05a1c: s_cselect_b32 s35, -1, 0
    dd 0xbf0a8508    ; 05a20: s_cmp_lt_u32 s8, 5
    dd 0xbfa1f2ca    ; 05a24: s_cbranch_scc0 62154
    dd 0xbfa0f2e2    ; 05a28: s_branch 62178
    dd 0x7e743a80    ; 05a2c: v_mov_b64_e32 v[58:59], 0
    dd 0x8b087e23    ; 05a30: s_and_b32 s8, s35, exec_lo
    dd 0xbfa2f965    ; 05a34: s_cbranch_scc1 63845
    dd 0xbfa0f97d    ; 05a38: s_branch 63869
