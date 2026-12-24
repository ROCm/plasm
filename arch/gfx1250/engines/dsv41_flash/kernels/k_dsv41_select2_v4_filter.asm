; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Index selection, launch 1 of 2: every workgroup keeps the best scores of its part of a task. Records: dsv41_select2.h.
; LDS 12336 B, kernarg 24 B, code 15976 B.
bits 64

    db 0x30, 0x30, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd0, 0x07, 0x00, 0x00
    db 0x07, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xf410a100, 0xf8000008    ; 0001c: s_load_b96 s[4:6], s[0:1], 0x8 nv
    dd 0x9302ff72, 0x0004000c    ; 00024: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x8b038f72    ; 0002c: s_and_b32 s3, ttmp6, 15
    dd 0x81028102    ; 00030: s_add_co_i32 s2, s2, 1
    dd 0xb887199c    ; 00034: s_getreg_b32 s7, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96020275    ; 00038: s_mul_i32 s2, ttmp9, s2
    dd 0x7e100500    ; 0003c: v_readfirstlane_b32 s8, v0
    dd 0x81030203    ; 00040: s_add_co_i32 s3, s3, s2
    dd 0xbf068007    ; 00044: s_cmp_eq_u32 s7, 0
    dd 0x98030375    ; 00048: s_cselect_b32 s3, ttmp9, s3
    dd 0xbfc70000    ; 0004c: s_wait_kmcnt 0x0
    dd 0x96020405    ; 00050: s_mul_i32 s2, s5, s4
    dd 0xbf870009    ; 00054: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf090203    ; 00058: s_cmp_ge_u32 s3, s2
    dd 0xbfa2001e    ; 0005c: s_cbranch_scc1 30
    dd 0xbe826505    ; 00060: s_cvt_f32_u32 s2, s5
    dd 0x81840580    ; 00064: s_sub_co_i32 s4, 0, s5
    dd 0xbf87029a    ; 00068: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840002, 0x02010002    ; 0006c: v_s_rcp_f32 s2, s2
    dd 0xa202ff02, 0x4f7ffffe    ; 00074: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbf87059b    ; 0007c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe826702    ; 00080: s_cvt_u32_f32 s2, s2
    dd 0x96040204    ; 00084: s_mul_i32 s4, s4, s2
    dd 0xbf870499    ; 00088: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96840402    ; 0008c: s_mul_hi_u32 s4, s2, s4
    dd 0x81020402    ; 00090: s_add_co_i32 s2, s2, s4
    dd 0xbf870499    ; 00094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96820203    ; 00098: s_mul_hi_u32 s2, s3, s2
    dd 0x96040502    ; 0009c: s_mul_i32 s4, s2, s5
    dd 0x81068102    ; 000a0: s_add_co_i32 s6, s2, 1
    dd 0x81840403    ; 000a4: s_sub_co_i32 s4, s3, s4
    dd 0xbf870009    ; 000a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81870504    ; 000ac: s_sub_co_i32 s7, s4, s5
    dd 0xbf090504    ; 000b0: s_cmp_ge_u32 s4, s5
    dd 0x98020206    ; 000b4: s_cselect_b32 s2, s6, s2
    dd 0x98040407    ; 000b8: s_cselect_b32 s4, s7, s4
    dd 0x81068102    ; 000bc: s_add_co_i32 s6, s2, 1
    dd 0xbf090504    ; 000c0: s_cmp_ge_u32 s4, s5
    dd 0x98020206    ; 000c4: s_cselect_b32 s2, s6, s2
    dd 0xbf870499    ; 000c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96040502    ; 000cc: s_mul_i32 s4, s2, s5
    dd 0x81c40403    ; 000d0: s_sub_co_i32 s68, s3, s4
    dd 0xbfa00020    ; 000d4: s_branch 32
    dd 0x8a858106    ; 000d8: s_max_u32 s5, s6, 1
    dd 0x81830203    ; 000dc: s_sub_co_i32 s3, s3, s2
    dd 0xbe866505    ; 000e0: s_cvt_f32_u32 s6, s5
    dd 0x81870580    ; 000e4: s_sub_co_i32 s7, 0, s5
    dd 0xbf87029a    ; 000e8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(TRANS32_DEP_1)
    dd 0xd6840006, 0x02010006    ; 000ec: v_s_rcp_f32 s6, s6
    dd 0xa206ff06, 0x4f7ffffe    ; 000f4: s_mul_f32 s6, s6, 0x4f7ffffe
    dd 0xbf87059b    ; 000fc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xbe866706    ; 00100: s_cvt_u32_f32 s6, s6
    dd 0x96070607    ; 00104: s_mul_i32 s7, s7, s6
    dd 0xbf870499    ; 00108: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96870706    ; 0010c: s_mul_hi_u32 s7, s6, s7
    dd 0x81060706    ; 00110: s_add_co_i32 s6, s6, s7
    dd 0xbf870499    ; 00114: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96820603    ; 00118: s_mul_hi_u32 s2, s3, s6
    dd 0x96060502    ; 0011c: s_mul_i32 s6, s2, s5
    dd 0x81078102    ; 00120: s_add_co_i32 s7, s2, 1
    dd 0x81860603    ; 00124: s_sub_co_i32 s6, s3, s6
    dd 0xbf870009    ; 00128: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81890506    ; 0012c: s_sub_co_i32 s9, s6, s5
    dd 0xbf090506    ; 00130: s_cmp_ge_u32 s6, s5
    dd 0x98020207    ; 00134: s_cselect_b32 s2, s7, s2
    dd 0x98060609    ; 00138: s_cselect_b32 s6, s9, s6
    dd 0x81078102    ; 0013c: s_add_co_i32 s7, s2, 1
    dd 0xbf090506    ; 00140: s_cmp_ge_u32 s6, s5
    dd 0x98020207    ; 00144: s_cselect_b32 s2, s7, s2
    dd 0xbf870009    ; 00148: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x96050502    ; 0014c: s_mul_i32 s5, s2, s5
    dd 0x81020402    ; 00150: s_add_co_i32 s2, s2, s4
    dd 0x81c40503    ; 00154: s_sub_co_i32 s68, s3, s5
    dd 0xf4102000, 0xf8000000    ; 00158: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0xbe830080    ; 00160: s_mov_b32 s3, 0
    dd 0xcf552083, 0x00000087, 0x01400033    ; 00164: v_dual_lshrrev_b32 v51, 3, v0 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0x84828702    ; 00170: s_lshl_b64 s[2:3], s[2:3], 7
    dd 0x7e4c0280    ; 00174: v_mov_b32_e32 v38, 0
    dd 0xbfc70000    ; 00178: s_wait_kmcnt 0x0
    dd 0xa9860200    ; 0017c: s_add_nc_u64 s[6:7], s[0:1], s[2:3]
    dd 0xbf850003    ; 00180: s_clause 0x3
    dd 0xf4000143, 0xf8000038    ; 00184: s_load_b32 s5, s[6:7], 0x38
    dd 0xf4004f03, 0xf8000040    ; 0018c: s_load_b128 s[60:63], s[6:7], 0x40
    dd 0xf4000243, 0xf8000050    ; 00194: s_load_b32 s9, s[6:7], 0x50
    dd 0xf4002003, 0xf8000000    ; 0019c: s_load_b64 s[0:1], s[6:7], 0x0
    dd 0xbfc70000    ; 001a4: s_wait_kmcnt 0x0
    dd 0x8102c105    ; 001a8: s_add_co_i32 s2, s5, -1
    dd 0xd6350032, 0x01107b33    ; 001ac: v_mad_u32 v50, v51, s61, s68
    dd 0x85038202    ; 001b4: s_lshr_b32 s3, s2, 2
    dd 0xbf078009    ; 001b8: s_cmp_lg_u32 s9, 0
    dd 0x981080c1    ; 001bc: s_cselect_b32 s16, -1, 0
    dd 0xbf068009    ; 001c0: s_cmp_eq_u32 s9, 0
    dd 0xbfa2001b    ; 001c4: s_cbranch_scc1 27
    dd 0xbf870121    ; 001c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04050732    ; 001cc: v_lshl_or_b32 v2, v50, 3, v1
    dd 0xd6460003, 0x04c90a3d    ; 001d4: v_lshl_add_u32 v3, s61, 5, v50
    dd 0x26040403    ; 001dc: v_min_u32_e32 v2, s3, v2
    dd 0xbf870112    ; 001e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04050703    ; 001e4: v_lshl_or_b32 v4, v3, 3, v1
    dd 0xca220080, 0x03020482    ; 001ec: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v2
    dd 0xbf870112    ; 001f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x260c0803    ; 001f8: v_min_u32_e32 v6, s3, v4
    dd 0xd6520004, 0x00010502    ; 001fc: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0xbf870092    ; 00204: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040c82    ; 00208: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xd6520002, 0x00010502    ; 0020c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf850001    ; 00214: s_clause 0x1
    dd 0xee05c07c, 0x0000002e, 0x00000004    ; 00218: global_load_b128 v[46:49], v[4:5], off
    dd 0xee05c07c, 0x0000002a, 0x00000002    ; 00224: global_load_b128 v[42:45], v[2:3], off
    dd 0xbfa00008    ; 00230: s_branch 8
    dd 0xca100080, 0x2e2e0080    ; 00234: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x30300080    ; 0023c: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 0
    dd 0xca100080, 0x2a2a0080    ; 00244: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 0024c: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xca100080, 0x27280080    ; 00254: v_dual_mov_b32 v39, 0 :: v_dual_mov_b32 v40, 0
    dd 0xca100080, 0x29220080    ; 0025c: v_dual_mov_b32 v41, 0 :: v_dual_mov_b32 v34, 0
    dd 0xca100080, 0x23240080    ; 00264: v_dual_mov_b32 v35, 0 :: v_dual_mov_b32 v36, 0
    dd 0x7e4a0280    ; 0026c: v_mov_b32_e32 v37, 0
    dd 0xbf088209    ; 00270: s_cmp_gt_u32 s9, 2
    dd 0x980f80c1    ; 00274: s_cselect_b32 s15, -1, 0
    dd 0xbf0a8309    ; 00278: s_cmp_lt_u32 s9, 3
    dd 0xbfa2001e    ; 0027c: s_cbranch_scc1 30
    dd 0x380466c0    ; 00280: v_or_b32_e32 v2, 64, v51
    dd 0xbf870091    ; 00284: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350002, 0x01107b02    ; 00288: v_mad_u32 v2, v2, s61, s68
    dd 0xd6560003, 0x04050702    ; 00290: v_lshl_or_b32 v3, v2, 3, v1
    dd 0xd6460002, 0x04090a3d    ; 00298: v_lshl_add_u32 v2, s61, 5, v2
    dd 0xbf870112    ; 002a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080603    ; 002a4: v_min_u32_e32 v4, s3, v3
    dd 0xd6560005, 0x04050702    ; 002a8: v_lshl_or_b32 v5, v2, 3, v1
    dd 0xbf870112    ; 002b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca220080, 0x03020882    ; 002b4: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0x260c0a03    ; 002bc: v_min_u32_e32 v6, s3, v5
    dd 0xbf870112    ; 002c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520004, 0x00010502    ; 002c4: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0x30040c82    ; 002cc: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xbf870001    ; 002d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 002d4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf850001    ; 002dc: s_clause 0x1
    dd 0xee05c07c, 0x00000026, 0x00000004    ; 002e0: global_load_b128 v[38:41], v[4:5], off
    dd 0xee05c07c, 0x00000022, 0x00000002    ; 002ec: global_load_b128 v[34:37], v[2:3], off
    dd 0x7e2c0280    ; 002f8: v_mov_b32_e32 v22, 0
    dd 0xbf088409    ; 002fc: s_cmp_gt_u32 s9, 4
    dd 0x980e80c1    ; 00300: s_cselect_b32 s14, -1, 0
    dd 0xbf0a8509    ; 00304: s_cmp_lt_u32 s9, 5
    dd 0xbfa20020    ; 00308: s_cbranch_scc1 32
    dd 0x380466ff, 0x00000080    ; 0030c: v_or_b32_e32 v2, 0x80, v51
    dd 0xbf870091    ; 00314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350002, 0x01107b02    ; 00318: v_mad_u32 v2, v2, s61, s68
    dd 0xd6560003, 0x04050702    ; 00320: v_lshl_or_b32 v3, v2, 3, v1
    dd 0xd6460002, 0x04090a3d    ; 00328: v_lshl_add_u32 v2, s61, 5, v2
    dd 0xbf870112    ; 00330: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080603    ; 00334: v_min_u32_e32 v4, s3, v3
    dd 0xd6560005, 0x04050702    ; 00338: v_lshl_or_b32 v5, v2, 3, v1
    dd 0xbf870112    ; 00340: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca220080, 0x03020882    ; 00344: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0x260c0a03    ; 0034c: v_min_u32_e32 v6, s3, v5
    dd 0xbf870112    ; 00350: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520004, 0x00010502    ; 00354: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0x30040c82    ; 0035c: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xbf870001    ; 00360: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 00364: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf850001    ; 0036c: s_clause 0x1
    dd 0xee05c07c, 0x0000001e, 0x00000004    ; 00370: global_load_b128 v[30:33], v[4:5], off
    dd 0xee05c07c, 0x0000001a, 0x00000002    ; 0037c: global_load_b128 v[26:29], v[2:3], off
    dd 0xbfa00008    ; 00388: s_branch 8
    dd 0xca100080, 0x1e1e0080    ; 0038c: v_dual_mov_b32 v30, 0 :: v_dual_mov_b32 v31, 0
    dd 0xca100080, 0x20200080    ; 00394: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xca100080, 0x1a1a0080    ; 0039c: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x1c1c0080    ; 003a4: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xca100080, 0x17180080    ; 003ac: v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v24, 0
    dd 0xca100080, 0x19120080    ; 003b4: v_dual_mov_b32 v25, 0 :: v_dual_mov_b32 v18, 0
    dd 0xca100080, 0x13140080    ; 003bc: v_dual_mov_b32 v19, 0 :: v_dual_mov_b32 v20, 0
    dd 0x7e2a0280    ; 003c4: v_mov_b32_e32 v21, 0
    dd 0xbf088609    ; 003c8: s_cmp_gt_u32 s9, 6
    dd 0x980d80c1    ; 003cc: s_cselect_b32 s13, -1, 0
    dd 0xbf0a8709    ; 003d0: s_cmp_lt_u32 s9, 7
    dd 0xbfa2001f    ; 003d4: s_cbranch_scc1 31
    dd 0x380466ff, 0x000000c0    ; 003d8: v_or_b32_e32 v2, 0xc0, v51
    dd 0xbf870091    ; 003e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350002, 0x01107b02    ; 003e4: v_mad_u32 v2, v2, s61, s68
    dd 0xd6560003, 0x04050702    ; 003ec: v_lshl_or_b32 v3, v2, 3, v1
    dd 0xd6460002, 0x04090a3d    ; 003f4: v_lshl_add_u32 v2, s61, 5, v2
    dd 0xbf870112    ; 003fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080603    ; 00400: v_min_u32_e32 v4, s3, v3
    dd 0xd6560005, 0x04050702    ; 00404: v_lshl_or_b32 v5, v2, 3, v1
    dd 0xbf870112    ; 0040c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca220080, 0x03020882    ; 00410: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0x260c0a03    ; 00418: v_min_u32_e32 v6, s3, v5
    dd 0xbf870112    ; 0041c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520004, 0x00010502    ; 00420: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0x30040c82    ; 00428: v_lshlrev_b32_e32 v2, 2, v6
    dd 0xbf870001    ; 0042c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 00430: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf850001    ; 00438: s_clause 0x1
    dd 0xee05c07c, 0x00000016, 0x00000004    ; 0043c: global_load_b128 v[22:25], v[4:5], off
    dd 0xee05c07c, 0x00000012, 0x00000002    ; 00448: global_load_b128 v[18:21], v[2:3], off
    dd 0x7e0c0280    ; 00454: v_mov_b32_e32 v6, 0
    dd 0xbf088809    ; 00458: s_cmp_gt_u32 s9, 8
    dd 0x980c80c1    ; 0045c: s_cselect_b32 s12, -1, 0
    dd 0xbf0a8909    ; 00460: s_cmp_lt_u32 s9, 9
    dd 0xbfa20020    ; 00464: s_cbranch_scc1 32
    dd 0x380466ff, 0x00000100    ; 00468: v_or_b32_e32 v2, 0x100, v51
    dd 0xbf870091    ; 00470: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350002, 0x01107b02    ; 00474: v_mad_u32 v2, v2, s61, s68
    dd 0xd6560003, 0x04050702    ; 0047c: v_lshl_or_b32 v3, v2, 3, v1
    dd 0xd6460002, 0x04090a3d    ; 00484: v_lshl_add_u32 v2, s61, 5, v2
    dd 0xbf870112    ; 0048c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080603    ; 00490: v_min_u32_e32 v4, s3, v3
    dd 0xd6560005, 0x04050702    ; 00494: v_lshl_or_b32 v5, v2, 3, v1
    dd 0xbf870112    ; 0049c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca220080, 0x03020882    ; 004a0: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0x260e0a03    ; 004a8: v_min_u32_e32 v7, s3, v5
    dd 0xbf870112    ; 004ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520004, 0x00010502    ; 004b0: v_lshl_add_u64 v[4:5], v[2:3], 2, s[0:1]
    dd 0x30040e82    ; 004b8: v_lshlrev_b32_e32 v2, 2, v7
    dd 0xbf870001    ; 004bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00010502    ; 004c0: v_lshl_add_u64 v[2:3], v[2:3], 2, s[0:1]
    dd 0xbf850001    ; 004c8: s_clause 0x1
    dd 0xee05c07c, 0x0000000e, 0x00000004    ; 004cc: global_load_b128 v[14:17], v[4:5], off
    dd 0xee05c07c, 0x0000000a, 0x00000002    ; 004d8: global_load_b128 v[10:13], v[2:3], off
    dd 0xbfa00008    ; 004e4: s_branch 8
    dd 0xca100080, 0x0e0e0080    ; 004e8: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10100080    ; 004f0: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x0a0a0080    ; 004f8: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 00500: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x07080080    ; 00508: v_dual_mov_b32 v7, 0 :: v_dual_mov_b32 v8, 0
    dd 0xca100080, 0x09020080    ; 00510: v_dual_mov_b32 v9, 0 :: v_dual_mov_b32 v2, 0
    dd 0xca100080, 0x03040080    ; 00518: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
    dd 0x7e0a0280    ; 00520: v_mov_b32_e32 v5, 0
    dd 0xbf088a09    ; 00524: s_cmp_gt_u32 s9, 10
    dd 0x980b80c1    ; 00528: s_cselect_b32 s11, -1, 0
    dd 0xbf0a8b09    ; 0052c: s_cmp_lt_u32 s9, 11
    dd 0xbfa2001f    ; 00530: s_cbranch_scc1 31
    dd 0x380466ff, 0x00000140    ; 00534: v_or_b32_e32 v2, 0x140, v51
    dd 0xbf870091    ; 0053c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6350002, 0x01107b02    ; 00540: v_mad_u32 v2, v2, s61, s68
    dd 0xd6560003, 0x04050702    ; 00548: v_lshl_or_b32 v3, v2, 3, v1
    dd 0xd6460002, 0x04090a3d    ; 00550: v_lshl_add_u32 v2, s61, 5, v2
    dd 0xbf870112    ; 00558: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x26080603    ; 0055c: v_min_u32_e32 v4, s3, v3
    dd 0xd6560001, 0x04050702    ; 00560: v_lshl_or_b32 v1, v2, 3, v1
    dd 0xbf870112    ; 00568: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca220080, 0x03020882    ; 0056c: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v2, 2, v4
    dd 0x26020203    ; 00574: v_min_u32_e32 v1, s3, v1
    dd 0xbf870112    ; 00578: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520034, 0x00010502    ; 0057c: v_lshl_add_u64 v[52:53], v[2:3], 2, s[0:1]
    dd 0x30040282    ; 00584: v_lshlrev_b32_e32 v2, 2, v1
    dd 0xbf870001    ; 00588: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520036, 0x00010502    ; 0058c: v_lshl_add_u64 v[54:55], v[2:3], 2, s[0:1]
    dd 0xbf850001    ; 00594: s_clause 0x1
    dd 0xee05c07c, 0x00000006, 0x00000034    ; 00598: global_load_b128 v[6:9], v[52:53], off
    dd 0xee05c07c, 0x00000002, 0x00000036    ; 005a4: global_load_b128 v[2:5], v[54:55], off
    dd 0xd44a0000, 0x02020080    ; 005b0: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbebb0080    ; 005b8: s_mov_b32 s59, 0
    dd 0xbfc50000    ; 005bc: s_wait_xcnt 0x0
    dd 0xbe812000    ; 005c0: s_and_saveexec_b32 s1, s0
    dd 0x7e020280    ; 005c4: v_mov_b32_e32 v1, 0
    dd 0xd8340020, 0x00000101    ; 005c8: ds_store_b32 v1, v1 offset:32
    dd 0x8c7e017e    ; 005d0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe8100ff, 0x7fffffff    ; 005d4: s_mov_b32 s1, 0x7fffffff
    dd 0xbfc00001    ; 005dc: s_wait_loadcnt 0x1
    dd 0xcf452082, 0x00000001, 0x33402f01    ; 005e0: v_dual_lshlrev_b32 v1, 2, v0 :: v_dual_bitop2_b32 v51, s1, v47 bitop3:0x40
    dd 0x366a60ff, 0x7fffffff    ; 005ec: v_and_b32_e32 v53, 0x7fffffff, v48
    dd 0xbf0d803c    ; 005f4: s_bitcmp1_b32 s60, 0
    dd 0xf4005003, 0xf8000028    ; 005f8: s_load_b128 s[64:67], s[6:7], 0x28
    dd 0x980ac102    ; 00600: s_cselect_b32 s10, s2, -1
    dd 0x7c9a6680    ; 00604: v_cmp_ne_u32_e32 vcc_lo, 0, v51
    dd 0x36685cff, 0x7fffffff    ; 00608: v_and_b32_e32 v52, 0x7fffffff, v46
    dd 0xd44d0004, 0x02026a80    ; 00610: v_cmp_ne_u32_e64 s4, 0, v53
    dd 0x843c3e81    ; 00618: s_lshl_b32 s60, 1, s62
    dd 0x4acc02ff, 0x00000070    ; 0061c: v_add_nc_u32_e32 v102, 0x70, v1
    dd 0xca1200c1, 0x6a2e5e80    ; 00624: v_dual_mov_b32 v106, -1 :: v_dual_cndmask_b32 v47, 0, v47
    dd 0x7c9a6880    ; 0062c: v_cmp_ne_u32_e32 vcc_lo, 0, v52
    dd 0xbe8100ff, 0x00000060    ; 00630: s_mov_b32 s1, 0x60
    dd 0xbf870009    ; 00638: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412001, 0x0001009c, 0x62400169    ; 0063c: v_dual_add_nc_u32 v105, s1, v1 :: v_dual_bitop2_b32 v98, 28, v1 bitop3:0x40
    dd 0xbed20091    ; 00648: s_mov_b32 s82, 17
    dd 0xbeb90080    ; 0064c: s_mov_b32 s57, 0
    dd 0x025c5c80    ; 00650: v_cndmask_b32_e32 v46, 0, v46, vcc_lo
    dd 0x7c825ec1    ; 00654: v_cmp_lt_i32_e32 vcc_lo, -1, v47
    dd 0xd6560061, 0x05890b32    ; 00658: v_lshl_or_b32 v97, v50, 5, v98
    dd 0xd5010030, 0x00126080    ; 00660: v_cndmask_b32_e64 v48, 0, v48, s4
    dd 0x8404853d    ; 00668: s_lshl_b32 s4, s61, 5
    dd 0x7ece0280    ; 0066c: v_mov_b32_e32 v103, 0
    dd 0xd5010033, 0x01a9fec1, 0x80000000    ; 00670: v_cndmask_b32_e64 v51, -1, 0x80000000, vcc_lo
    dd 0x7c825cc1    ; 0067c: v_cmp_lt_i32_e32 vcc_lo, -1, v46
    dd 0x3896c281    ; 00680: v_or_b32_e32 v75, 1, v97
    dd 0xd44a0003, 0x0202c20a    ; 00684: v_cmp_eq_u32_e64 s3, s10, v97
    dd 0xd44c0002, 0x0202c205    ; 0068c: v_cmp_gt_u32_e64 s2, s5, v97
    dd 0x38bec283    ; 00694: v_or_b32_e32 v95, 3, v97
    dd 0xd5010034, 0x01a9fec1, 0x80000000    ; 00698: v_cndmask_b32_e64 v52, -1, 0x80000000, vcc_lo
    dd 0xd44a0001, 0x0202960a    ; 006a4: v_cmp_eq_u32_e64 s1, s10, v75
    dd 0x7c989605    ; 006ac: v_cmp_gt_u32_e32 vcc_lo, s5, v75
    dd 0xbf8700a3    ; 006b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a5c5d34    ; 006b4: v_xor_b32_e32 v46, v52, v46
    dd 0x8b6a6a10    ; 006b8: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0xd501002e, 0x000dff2e, 0xff800000    ; 006bc: v_cndmask_b32_e64 v46, v46, 0xff800000, s3
    dd 0x3a5e5f33    ; 006c8: v_xor_b32_e32 v47, v51, v47
    dd 0xbf870091    ; 006cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501002f, 0x0005ff2f, 0xff800000    ; 006d0: v_cndmask_b32_e64 v47, v47, 0xff800000, s1
    dd 0x02945e80    ; 006dc: v_cndmask_b32_e32 v74, 0, v47, vcc_lo
    dd 0x8b6a0210    ; 006e0: s_and_b32 vcc_lo, s16, s2
    dd 0x02c05c80    ; 006e4: v_cndmask_b32_e32 v96, 0, v46, vcc_lo
    dd 0x7c8260c1    ; 006e8: v_cmp_lt_i32_e32 vcc_lo, -1, v48
    dd 0xbf8700a3    ; 006ec: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd501002f, 0x0005014a    ; 006f0: v_cndmask_b32_e64 v47, v74, 0, s1
    dd 0xd501002e, 0x01a9fec1, 0x80000000    ; 006f8: v_cndmask_b32_e64 v46, -1, 0x80000000, vcc_lo
    dd 0x3a5c612e    ; 00704: v_xor_b32_e32 v46, v46, v48
    dd 0xbf870093    ; 00708: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28605f60    ; 0070c: v_max_u32_e32 v48, v96, v47
    dd 0xcf252130, 0x032f0082, 0x5954612f    ; 00710: v_dual_cndmask_b32 v47, v48, v47, s3 :: v_dual_bitop2_b32 v89, 2, v97 bitop3:0x54
    dd 0xbf870001    ; 0071c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c98b205    ; 00720: v_cmp_gt_u32_e32 vcc_lo, s5, v89
    dd 0xd44a0001, 0x0202b20a    ; 00724: v_cmp_eq_u32_e64 s1, s10, v89
    dd 0x8b6a6a10    ; 0072c: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0xd501002e, 0x0005ff2e, 0xff800000    ; 00730: v_cndmask_b32_e64 v46, v46, 0xff800000, s1
    dd 0xbe8200ff, 0x7fffffff    ; 0073c: s_mov_b32 s2, 0x7fffffff
    dd 0xbf870481    ; 00744: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a2e0002, 0x33403158    ; 00748: v_dual_cndmask_b32 v88, 0, v46, vcc_lo :: v_dual_bitop2_b32 v51, s2, v49 bitop3:0x40
    dd 0xbf870111    ; 00754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44d0002, 0x02026680    ; 00758: v_cmp_ne_u32_e64 s2, 0, v51
    dd 0x2866b12f    ; 00760: v_max_u32_e32 v51, v47, v88
    dd 0xbe8300ff, 0x7fffffff    ; 00764: s_mov_b32 s3, 0x7fffffff
    dd 0xbfc00000    ; 0076c: s_wait_loadcnt 0x0
    dd 0xcf252080, 0x02310003, 0x2e402a30    ; 00770: v_dual_cndmask_b32 v48, 0, v49, s2 :: v_dual_bitop2_b32 v46, s3, v42 bitop3:0x40
    dd 0xbf870112    ; 0077c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd501002f, 0x00065f33    ; 00780: v_cndmask_b32_e64 v47, v51, v47, s1
    dd 0x7c8260c1    ; 00788: v_cmp_lt_i32_e32 vcc_lo, -1, v48
    dd 0xd5010031, 0x01a9fec1, 0x80000000    ; 0078c: v_cndmask_b32_e64 v49, -1, 0x80000000, vcc_lo
    dd 0xbf870114    ; 00798: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a5c80    ; 0079c: v_cmp_ne_u32_e32 vcc_lo, 0, v46
    dd 0xcf252080, 0x6a2a0131, 0x2e14302a    ; 007a0: v_dual_cndmask_b32 v42, 0, v42, vcc_lo :: v_dual_bitop2_b32 v46, v49, v48 bitop3:0x14
    dd 0x4a606404    ; 007ac: v_add_nc_u32_e32 v48, s4, v50
    dd 0xd44a0001, 0x0202be0a    ; 007b0: v_cmp_eq_u32_e64 s1, s10, v95
    dd 0x7c98be05    ; 007b8: v_cmp_gt_u32_e32 vcc_lo, s5, v95
    dd 0xbf870214    ; 007bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020254c1    ; 007c0: v_cmp_lt_i32_e64 s2, -1, v42
    dd 0xd6560055, 0x05890b30    ; 007c8: v_lshl_or_b32 v85, v48, 5, v98
    dd 0xbf870004    ; 007d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd501002e, 0x0005ff2e, 0xff800000    ; 007d4: v_cndmask_b32_e64 v46, v46, 0xff800000, s1
    dd 0x8b6a6a10    ; 007e0: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0xbf088109    ; 007e4: s_cmp_gt_u32 s9, 1
    dd 0xd5010031, 0x0009fec1, 0x80000000    ; 007e8: v_cndmask_b32_e64 v49, -1, 0x80000000, s2
    dd 0xd44a0002, 0x0202aa0a    ; 007f4: v_cmp_eq_u32_e64 s2, s10, v85
    dd 0xbe8300ff, 0x7fffffff    ; 007fc: s_mov_b32 s3, 0x7fffffff
    dd 0xbf8701c9    ; 00804: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a2e0003, 0x2e402b5e    ; 00808: v_dual_cndmask_b32 v94, 0, v46, vcc_lo :: v_dual_bitop2_b32 v46, s3, v43 bitop3:0x40
    dd 0x7c98aa05    ; 00814: v_cmp_gt_u32_e32 vcc_lo, s5, v85
    dd 0x3a545531    ; 00818: v_xor_b32_e32 v42, v49, v42
    dd 0x981080c1    ; 0081c: s_cselect_b32 s16, -1, 0
    dd 0x2862bd2f    ; 00820: v_max_u32_e32 v49, v47, v94
    dd 0xd44d0003, 0x02025c80    ; 00824: v_cmp_ne_u32_e64 s3, 0, v46
    dd 0x8b6a6a10    ; 0082c: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0x38aeaa82    ; 00830: v_or_b32_e32 v87, 2, v85
    dd 0xcf252131, 0x012f0083, 0x5d54552e    ; 00834: v_dual_cndmask_b32 v46, v49, v47, s1 :: v_dual_bitop2_b32 v93, 3, v85 bitop3:0x54
    dd 0xd501002a, 0x0009ff2a, 0xff800000    ; 00840: v_cndmask_b32_e64 v42, v42, 0xff800000, s2
    dd 0xbe8100ff, 0x7fffffff    ; 0084c: s_mov_b32 s1, 0x7fffffff
    dd 0xbf870119    ; 00854: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x032b0001, 0x2f402c2b    ; 00858: v_dual_cndmask_b32 v43, 0, v43, s3 :: v_dual_bitop2_b32 v47, s1, v44 bitop3:0x40
    dd 0x02a85480    ; 00864: v_cndmask_b32_e32 v84, 0, v42, vcc_lo
    dd 0xbf870112    ; 00868: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c8256c1    ; 0086c: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0x2862a92e    ; 00870: v_max_u32_e32 v49, v46, v84
    dd 0xd501002a, 0x01a9fec1, 0x80000000    ; 00874: v_cndmask_b32_e64 v42, -1, 0x80000000, vcc_lo
    dd 0x7c9a5e80    ; 00880: v_cmp_ne_u32_e32 vcc_lo, 0, v47
    dd 0x38b6aa81    ; 00884: v_or_b32_e32 v91, 1, v85
    dd 0xbf870113    ; 00888: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a2c012a, 0x2a142b2b    ; 0088c: v_dual_cndmask_b32 v43, 0, v44, vcc_lo :: v_dual_bitop2_b32 v42, v42, v43 bitop3:0x14
    dd 0xd44a0001, 0x0202b60a    ; 00898: v_cmp_eq_u32_e64 s1, s10, v91
    dd 0x7c98b605    ; 008a0: v_cmp_gt_u32_e32 vcc_lo, s5, v91
    dd 0xd501002c, 0x000a5d31    ; 008a4: v_cndmask_b32_e64 v44, v49, v46, s2
    dd 0xbf870214    ; 008ac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020256c1    ; 008b0: v_cmp_lt_i32_e64 s2, -1, v43
    dd 0xd501002a, 0x0005ff2a, 0xff800000    ; 008b8: v_cndmask_b32_e64 v42, v42, 0xff800000, s1
    dd 0x8b6a6a10    ; 008c4: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0xd501002e, 0x0009fec1, 0x80000000    ; 008c8: v_cndmask_b32_e64 v46, -1, 0x80000000, s2
    dd 0xbf870232    ; 008d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x02b45480    ; 008d8: v_cndmask_b32_e32 v90, 0, v42, vcc_lo
    dd 0xd44a0002, 0x0202ae0a    ; 008dc: v_cmp_eq_u32_e64 s2, s10, v87
    dd 0x7c98ae05    ; 008e4: v_cmp_gt_u32_e32 vcc_lo, s5, v87
    dd 0x3a54572e    ; 008e8: v_xor_b32_e32 v42, v46, v43
    dd 0xbf870134    ; 008ec: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x285cb52c    ; 008f0: v_max_u32_e32 v46, v44, v90
    dd 0x36565aff, 0x7fffffff    ; 008f4: v_and_b32_e32 v43, 0x7fffffff, v45
    dd 0x8b6a6a10    ; 008fc: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0xd501002c, 0x0006592e    ; 00900: v_cndmask_b32_e64 v44, v46, v44, s1
    dd 0xbf870122    ; 00908: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02025680    ; 0090c: v_cmp_ne_u32_e64 s3, 0, v43
    dd 0xd44a0001, 0x0202ba0a    ; 00914: v_cmp_eq_u32_e64 s1, s10, v93
    dd 0xd501002b, 0x000e5a80    ; 0091c: v_cndmask_b32_e64 v43, 0, v45, s3
    dd 0xd501002a, 0x0009ff2a, 0xff800000    ; 00924: v_cndmask_b32_e64 v42, v42, 0xff800000, s2
    dd 0xbf870191    ; 00930: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02ac5480    ; 00934: v_cndmask_b32_e32 v86, 0, v42, vcc_lo
    dd 0x7c8256c1    ; 00938: v_cmp_lt_i32_e32 vcc_lo, -1, v43
    dd 0xbf870132    ; 0093c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x285cad2c    ; 00940: v_max_u32_e32 v46, v44, v86
    dd 0xd501002a, 0x01a9fec1, 0x80000000    ; 00944: v_cndmask_b32_e64 v42, -1, 0x80000000, vcc_lo
    dd 0x365a4cff, 0x7fffffff    ; 00950: v_and_b32_e32 v45, 0x7fffffff, v38
    dd 0x3a54572a    ; 00958: v_xor_b32_e32 v42, v42, v43
    dd 0xbf870194    ; 0095c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501002b, 0x000a592e    ; 00960: v_cndmask_b32_e64 v43, v46, v44, s2
    dd 0x7c9a5a80    ; 00968: v_cmp_ne_u32_e32 vcc_lo, 0, v45
    dd 0x024c4c80    ; 0096c: v_cndmask_b32_e32 v38, 0, v38, vcc_lo
    dd 0x7c98ba05    ; 00970: v_cmp_gt_u32_e32 vcc_lo, s5, v93
    dd 0xd501002a, 0x0005ff2a, 0xff800000    ; 00974: v_cndmask_b32_e64 v42, v42, 0xff800000, s1
    dd 0xbf8704a3    ; 00980: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4410002, 0x02024cc1    ; 00984: v_cmp_lt_i32_e64 s2, -1, v38
    dd 0x8b6a6a10    ; 0098c: s_and_b32 vcc_lo, s16, vcc_lo
    dd 0xcf409004, 0x00300080, 0x5c6a2a2c    ; 00990: v_dual_add_nc_u32 v44, s4, v48 :: v_dual_cndmask_b32 v92, 0, v42, vcc_lo
    dd 0xd501002d, 0x0009fec1, 0x80000000    ; 0099c: v_cndmask_b32_e64 v45, -1, 0x80000000, s2
    dd 0xbf870092    ; 009a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd656004d, 0x05890b2c    ; 009ac: v_lshl_or_b32 v77, v44, 5, v98
    dd 0x7c989a05    ; 009b4: v_cmp_gt_u32_e32 vcc_lo, s5, v77
    dd 0xd44a0002, 0x02029a0a    ; 009b8: v_cmp_eq_u32_e64 s2, s10, v77
    dd 0x389e9a82    ; 009c0: v_or_b32_e32 v79, 2, v77
    dd 0x38a69a83    ; 009c4: v_or_b32_e32 v83, 3, v77
    dd 0x8b6a6a0f    ; 009c8: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0x36544eff, 0x7fffffff    ; 009cc: v_and_b32_e32 v42, 0x7fffffff, v39
    dd 0xbf8701b1    ; 009d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd44d0003, 0x02025480    ; 009d8: v_cmp_ne_u32_e64 s3, 0, v42
    dd 0x3a4c4d2d    ; 009e0: v_xor_b32_e32 v38, v45, v38
    dd 0x285ab92b    ; 009e4: v_max_u32_e32 v45, v43, v92
    dd 0xd5010027, 0x000e4e80    ; 009e8: v_cndmask_b32_e64 v39, 0, v39, s3
    dd 0xbf870003    ; 009f0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010026, 0x0009ff26, 0xff800000    ; 009f4: v_cndmask_b32_e64 v38, v38, 0xff800000, s2
    dd 0xbe8300ff, 0x7fffffff    ; 00a00: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870483    ; 00a08: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf25212d, 0x012b0003, 0x2b40282a    ; 00a0c: v_dual_cndmask_b32 v42, v45, v43, s1 :: v_dual_bitop2_b32 v43, s3, v40 bitop3:0x40
    dd 0xbf870122    ; 00a18: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02984c80    ; 00a1c: v_cndmask_b32_e32 v76, 0, v38, vcc_lo
    dd 0x7c824ec1    ; 00a20: v_cmp_lt_i32_e32 vcc_lo, -1, v39
    dd 0x285a992a    ; 00a24: v_max_u32_e32 v45, v42, v76
    dd 0xd5010026, 0x01a9fec1, 0x80000000    ; 00a28: v_cndmask_b32_e64 v38, -1, 0x80000000, vcc_lo
    dd 0x7c9a5680    ; 00a34: v_cmp_ne_u32_e32 vcc_lo, 0, v43
    dd 0x38a29a81    ; 00a38: v_or_b32_e32 v81, 1, v77
    dd 0xd44a0010, 0x02029880    ; 00a3c: v_cmp_eq_u32_e64 s16, 0, v76
    dd 0xbf870194    ; 00a44: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a280126, 0x26142727    ; 00a48: v_dual_cndmask_b32 v39, 0, v40, vcc_lo :: v_dual_bitop2_b32 v38, v38, v39 bitop3:0x14
    dd 0xd44a0001, 0x0202a20a    ; 00a54: v_cmp_eq_u32_e64 s1, s10, v81
    dd 0x7c98a205    ; 00a5c: v_cmp_gt_u32_e32 vcc_lo, s5, v81
    dd 0xd5010028, 0x000a552d    ; 00a60: v_cndmask_b32_e64 v40, v45, v42, s2
    dd 0xbf870214    ; 00a68: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x02024ec1    ; 00a6c: v_cmp_lt_i32_e64 s2, -1, v39
    dd 0xd5010026, 0x0005ff26, 0xff800000    ; 00a74: v_cndmask_b32_e64 v38, v38, 0xff800000, s1
    dd 0x8b6a6a0f    ; 00a80: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xd501002a, 0x0009fec1, 0x80000000    ; 00a84: v_cndmask_b32_e64 v42, -1, 0x80000000, s2
    dd 0xbf870232    ; 00a90: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x02a04c80    ; 00a94: v_cndmask_b32_e32 v80, 0, v38, vcc_lo
    dd 0xd44a0002, 0x02029e0a    ; 00a98: v_cmp_eq_u32_e64 s2, s10, v79
    dd 0x7c989e05    ; 00aa0: v_cmp_gt_u32_e32 vcc_lo, s5, v79
    dd 0x3a4c4f2a    ; 00aa4: v_xor_b32_e32 v38, v42, v39
    dd 0xbf8701c4    ; 00aa8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x2854a128    ; 00aac: v_max_u32_e32 v42, v40, v80
    dd 0x364e52ff, 0x7fffffff    ; 00ab0: v_and_b32_e32 v39, 0x7fffffff, v41
    dd 0x8b6a6a0f    ; 00ab8: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xd44a0011, 0x0202a080    ; 00abc: v_cmp_eq_u32_e64 s17, 0, v80
    dd 0xd5010028, 0x0006512a    ; 00ac4: v_cndmask_b32_e64 v40, v42, v40, s1
    dd 0xbf870123    ; 00acc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02024e80    ; 00ad0: v_cmp_ne_u32_e64 s3, 0, v39
    dd 0xd44a0001, 0x0202a60a    ; 00ad8: v_cmp_eq_u32_e64 s1, s10, v83
    dd 0xd5010027, 0x000e5280    ; 00ae0: v_cndmask_b32_e64 v39, 0, v41, s3
    dd 0xd5010026, 0x0009ff26, 0xff800000    ; 00ae8: v_cndmask_b32_e64 v38, v38, 0xff800000, s2
    dd 0xbf870191    ; 00af4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x029c4c80    ; 00af8: v_cndmask_b32_e32 v78, 0, v38, vcc_lo
    dd 0x7c824ec1    ; 00afc: v_cmp_lt_i32_e32 vcc_lo, -1, v39
    dd 0xbf8701c2    ; 00b00: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28549d28    ; 00b04: v_max_u32_e32 v42, v40, v78
    dd 0xd5010026, 0x01a9fec1, 0x80000000    ; 00b08: v_cndmask_b32_e64 v38, -1, 0x80000000, vcc_lo
    dd 0x365244ff, 0x7fffffff    ; 00b14: v_and_b32_e32 v41, 0x7fffffff, v34
    dd 0xd44a0012, 0x02029c80    ; 00b1c: v_cmp_eq_u32_e64 s18, 0, v78
    dd 0x3a4c4f26    ; 00b24: v_xor_b32_e32 v38, v38, v39
    dd 0xd5010027, 0x000a512a    ; 00b28: v_cndmask_b32_e64 v39, v42, v40, s2
    dd 0xbf8701c4    ; 00b30: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c9a5280    ; 00b34: v_cmp_ne_u32_e32 vcc_lo, 0, v41
    dd 0x02444480    ; 00b38: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c98a605    ; 00b3c: v_cmp_gt_u32_e32 vcc_lo, s5, v83
    dd 0xd5010026, 0x0005ff26, 0xff800000    ; 00b40: v_cndmask_b32_e64 v38, v38, 0xff800000, s1
    dd 0xd4410002, 0x020244c1    ; 00b4c: v_cmp_lt_i32_e64 s2, -1, v34
    dd 0x8b6a6a0f    ; 00b54: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xbf870149    ; 00b58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf409004, 0x002c0080, 0x526a2628    ; 00b5c: v_dual_add_nc_u32 v40, s4, v44 :: v_dual_cndmask_b32 v82, 0, v38, vcc_lo
    dd 0xbf088309    ; 00b68: s_cmp_gt_u32 s9, 3
    dd 0xd5010029, 0x0009fec1, 0x80000000    ; 00b6c: v_cndmask_b32_e64 v41, -1, 0x80000000, s2
    dd 0x980f80c1    ; 00b78: s_cselect_b32 s15, -1, 0
    dd 0xd6560043, 0x05890b28    ; 00b7c: v_lshl_or_b32 v67, v40, 5, v98
    dd 0xd44a0013, 0x0202a480    ; 00b84: v_cmp_eq_u32_e64 s19, 0, v82
    dd 0xbf870223    ; 00b8c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x3a444529    ; 00b90: v_xor_b32_e32 v34, v41, v34
    dd 0x2852a527    ; 00b94: v_max_u32_e32 v41, v39, v82
    dd 0x7c988605    ; 00b98: v_cmp_gt_u32_e32 vcc_lo, s5, v67
    dd 0xd44a0002, 0x0202860a    ; 00b9c: v_cmp_eq_u32_e64 s2, s10, v67
    dd 0x388a8682    ; 00ba4: v_or_b32_e32 v69, 2, v67
    dd 0x38928683    ; 00ba8: v_or_b32_e32 v73, 3, v67
    dd 0x8b6a6a0f    ; 00bac: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xd5010022, 0x0009ff22, 0xff800000    ; 00bb0: v_cndmask_b32_e64 v34, v34, 0xff800000, s2
    dd 0xbe8300ff, 0x7fffffff    ; 00bbc: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870481    ; 00bc4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a220003, 0x26402342    ; 00bc8: v_dual_cndmask_b32 v66, 0, v34, vcc_lo :: v_dual_bitop2_b32 v38, s3, v35 bitop3:0x40
    dd 0xbf8704b1    ; 00bd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02024c80    ; 00bd8: v_cmp_ne_u32_e64 s3, 0, v38
    dd 0xbfc50000    ; 00be0: s_wait_xcnt 0x0
    dd 0xbe8600ff, 0x7fffffff    ; 00be4: s_mov_b32 s6, 0x7fffffff
    dd 0xcf252129, 0x01270006, 0x27402426    ; 00bec: v_dual_cndmask_b32 v38, v41, v39, s1 :: v_dual_bitop2_b32 v39, s6, v36 bitop3:0x40
    dd 0xd44a0014, 0x02028480    ; 00bf8: v_cmp_eq_u32_e64 s20, 0, v66
    dd 0xd5010023, 0x000e4680    ; 00c00: v_cndmask_b32_e64 v35, 0, v35, s3
    dd 0xbf870113    ; 00c08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28528526    ; 00c0c: v_max_u32_e32 v41, v38, v66
    dd 0x7c8246c1    ; 00c10: v_cmp_lt_i32_e32 vcc_lo, -1, v35
    dd 0xd5010022, 0x01a9fec1, 0x80000000    ; 00c14: v_cndmask_b32_e64 v34, -1, 0x80000000, vcc_lo
    dd 0x7c9a4e80    ; 00c20: v_cmp_ne_u32_e32 vcc_lo, 0, v39
    dd 0x388e8681    ; 00c24: v_or_b32_e32 v71, 1, v67
    dd 0xbf870113    ; 00c28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a240122, 0x22142323    ; 00c2c: v_dual_cndmask_b32 v35, 0, v36, vcc_lo :: v_dual_bitop2_b32 v34, v34, v35 bitop3:0x14
    dd 0xd44a0001, 0x02028e0a    ; 00c38: v_cmp_eq_u32_e64 s1, s10, v71
    dd 0x7c988e05    ; 00c40: v_cmp_gt_u32_e32 vcc_lo, s5, v71
    dd 0xd5010024, 0x000a4d29    ; 00c44: v_cndmask_b32_e64 v36, v41, v38, s2
    dd 0xbf870214    ; 00c4c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020246c1    ; 00c50: v_cmp_lt_i32_e64 s2, -1, v35
    dd 0xd5010022, 0x0005ff22, 0xff800000    ; 00c58: v_cndmask_b32_e64 v34, v34, 0xff800000, s1
    dd 0x8b6a6a0f    ; 00c64: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xd5010026, 0x0009fec1, 0x80000000    ; 00c68: v_cndmask_b32_e64 v38, -1, 0x80000000, s2
    dd 0xbf870232    ; 00c74: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x028c4480    ; 00c78: v_cndmask_b32_e32 v70, 0, v34, vcc_lo
    dd 0xd44a0002, 0x02028a0a    ; 00c7c: v_cmp_eq_u32_e64 s2, s10, v69
    dd 0x7c988a05    ; 00c84: v_cmp_gt_u32_e32 vcc_lo, s5, v69
    dd 0x3a444726    ; 00c88: v_xor_b32_e32 v34, v38, v35
    dd 0xbf8701c4    ; 00c8c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x284c8d24    ; 00c90: v_max_u32_e32 v38, v36, v70
    dd 0x36464aff, 0x7fffffff    ; 00c94: v_and_b32_e32 v35, 0x7fffffff, v37
    dd 0x8b6a6a0f    ; 00c9c: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xd44a0015, 0x02028c80    ; 00ca0: v_cmp_eq_u32_e64 s21, 0, v70
    dd 0xd5010024, 0x00064926    ; 00ca8: v_cndmask_b32_e64 v36, v38, v36, s1
    dd 0xbf870123    ; 00cb0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02024680    ; 00cb4: v_cmp_ne_u32_e64 s3, 0, v35
    dd 0xd44a0001, 0x0202920a    ; 00cbc: v_cmp_eq_u32_e64 s1, s10, v73
    dd 0xd5010023, 0x000e4a80    ; 00cc4: v_cndmask_b32_e64 v35, 0, v37, s3
    dd 0xd5010022, 0x0009ff22, 0xff800000    ; 00ccc: v_cndmask_b32_e64 v34, v34, 0xff800000, s2
    dd 0xbf870191    ; 00cd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02884480    ; 00cdc: v_cndmask_b32_e32 v68, 0, v34, vcc_lo
    dd 0x7c8246c1    ; 00ce0: v_cmp_lt_i32_e32 vcc_lo, -1, v35
    dd 0xbf8701c2    ; 00ce4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x284c8924    ; 00ce8: v_max_u32_e32 v38, v36, v68
    dd 0xd5010022, 0x01a9fec1, 0x80000000    ; 00cec: v_cndmask_b32_e64 v34, -1, 0x80000000, vcc_lo
    dd 0x364a3cff, 0x7fffffff    ; 00cf8: v_and_b32_e32 v37, 0x7fffffff, v30
    dd 0xd44a0016, 0x02028880    ; 00d00: v_cmp_eq_u32_e64 s22, 0, v68
    dd 0x3a444722    ; 00d08: v_xor_b32_e32 v34, v34, v35
    dd 0xd5010023, 0x000a4926    ; 00d0c: v_cndmask_b32_e64 v35, v38, v36, s2
    dd 0xbf8701c4    ; 00d14: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c9a4a80    ; 00d18: v_cmp_ne_u32_e32 vcc_lo, 0, v37
    dd 0x023c3c80    ; 00d1c: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0x7c989205    ; 00d20: v_cmp_gt_u32_e32 vcc_lo, s5, v73
    dd 0xd5010022, 0x0005ff22, 0xff800000    ; 00d24: v_cndmask_b32_e64 v34, v34, 0xff800000, s1
    dd 0xd4410002, 0x02023cc1    ; 00d30: v_cmp_lt_i32_e64 s2, -1, v30
    dd 0x8b6a6a0f    ; 00d38: s_and_b32 vcc_lo, s15, vcc_lo
    dd 0xbf870139    ; 00d3c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf409004, 0x00280080, 0x486a2224    ; 00d40: v_dual_add_nc_u32 v36, s4, v40 :: v_dual_cndmask_b32 v72, 0, v34, vcc_lo
    dd 0x840f863d    ; 00d4c: s_lshl_b32 s15, s61, 6
    dd 0xd5010025, 0x0009fec1, 0x80000000    ; 00d50: v_cndmask_b32_e64 v37, -1, 0x80000000, s2
    dd 0xd6560039, 0x05890b24    ; 00d5c: v_lshl_or_b32 v57, v36, 5, v98
    dd 0xbf8701a3    ; 00d64: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x28489123    ; 00d68: v_max_u32_e32 v36, v35, v72
    dd 0xd44a0017, 0x02029080    ; 00d6c: v_cmp_eq_u32_e64 s23, 0, v72
    dd 0x7c987205    ; 00d74: v_cmp_gt_u32_e32 vcc_lo, s5, v57
    dd 0xd44a0002, 0x0202720a    ; 00d78: v_cmp_eq_u32_e64 s2, s10, v57
    dd 0x38767282    ; 00d80: v_or_b32_e32 v59, 2, v57
    dd 0x38827283    ; 00d84: v_or_b32_e32 v65, 3, v57
    dd 0x8b6a6a0e    ; 00d88: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0x36443eff, 0x7fffffff    ; 00d8c: v_and_b32_e32 v34, 0x7fffffff, v31
    dd 0xbf8704b1    ; 00d94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02024480    ; 00d98: v_cmp_ne_u32_e64 s3, 0, v34
    dd 0xcf252124, 0x01230125, 0x1e141e22    ; 00da0: v_dual_cndmask_b32 v34, v36, v35, s1 :: v_dual_bitop2_b32 v30, v37, v30 bitop3:0x14
    dd 0xbe8100ff, 0x7fffffff    ; 00dac: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x031f0001, 0x2340201f    ; 00db4: v_dual_cndmask_b32 v31, 0, v31, s3 :: v_dual_bitop2_b32 v35, s1, v32 bitop3:0x40
    dd 0xbf870092    ; 00dc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001e, 0x0009ff1e, 0xff800000    ; 00dc4: v_cndmask_b32_e64 v30, v30, 0xff800000, s2
    dd 0x02703c80    ; 00dd0: v_cndmask_b32_e32 v56, 0, v30, vcc_lo
    dd 0xbf870113    ; 00dd4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c823ec1    ; 00dd8: v_cmp_lt_i32_e32 vcc_lo, -1, v31
    dd 0x28487122    ; 00ddc: v_max_u32_e32 v36, v34, v56
    dd 0xd501001e, 0x01a9fec1, 0x80000000    ; 00de0: v_cndmask_b32_e64 v30, -1, 0x80000000, vcc_lo
    dd 0x7c9a4680    ; 00dec: v_cmp_ne_u32_e32 vcc_lo, 0, v35
    dd 0x387e7281    ; 00df0: v_or_b32_e32 v63, 1, v57
    dd 0xd44a0018, 0x02027080    ; 00df4: v_cmp_eq_u32_e64 s24, 0, v56
    dd 0xbf870194    ; 00dfc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a20011e, 0x1e141f1f    ; 00e00: v_dual_cndmask_b32 v31, 0, v32, vcc_lo :: v_dual_bitop2_b32 v30, v30, v31 bitop3:0x14
    dd 0xd44a0001, 0x02027e0a    ; 00e0c: v_cmp_eq_u32_e64 s1, s10, v63
    dd 0x7c987e05    ; 00e14: v_cmp_gt_u32_e32 vcc_lo, s5, v63
    dd 0xd5010020, 0x000a4524    ; 00e18: v_cndmask_b32_e64 v32, v36, v34, s2
    dd 0xbf870214    ; 00e20: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x02023ec1    ; 00e24: v_cmp_lt_i32_e64 s2, -1, v31
    dd 0xd501001e, 0x0005ff1e, 0xff800000    ; 00e2c: v_cndmask_b32_e64 v30, v30, 0xff800000, s1
    dd 0x8b6a6a0e    ; 00e38: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xd5010022, 0x0009fec1, 0x80000000    ; 00e3c: v_cndmask_b32_e64 v34, -1, 0x80000000, s2
    dd 0xbf870232    ; 00e48: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x027c3c80    ; 00e4c: v_cndmask_b32_e32 v62, 0, v30, vcc_lo
    dd 0xd44a0002, 0x0202760a    ; 00e50: v_cmp_eq_u32_e64 s2, s10, v59
    dd 0x7c987605    ; 00e58: v_cmp_gt_u32_e32 vcc_lo, s5, v59
    dd 0x3a3c3f22    ; 00e5c: v_xor_b32_e32 v30, v34, v31
    dd 0xbf8701c4    ; 00e60: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28447d20    ; 00e64: v_max_u32_e32 v34, v32, v62
    dd 0x363e42ff, 0x7fffffff    ; 00e68: v_and_b32_e32 v31, 0x7fffffff, v33
    dd 0x8b6a6a0e    ; 00e70: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xd44a0019, 0x02027c80    ; 00e74: v_cmp_eq_u32_e64 s25, 0, v62
    dd 0xd5010020, 0x00064122    ; 00e7c: v_cndmask_b32_e64 v32, v34, v32, s1
    dd 0xbf870123    ; 00e84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02023e80    ; 00e88: v_cmp_ne_u32_e64 s3, 0, v31
    dd 0xd44a0001, 0x0202820a    ; 00e90: v_cmp_eq_u32_e64 s1, s10, v65
    dd 0xd501001f, 0x000e4280    ; 00e98: v_cndmask_b32_e64 v31, 0, v33, s3
    dd 0xd501001e, 0x0009ff1e, 0xff800000    ; 00ea0: v_cndmask_b32_e64 v30, v30, 0xff800000, s2
    dd 0xbf870191    ; 00eac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02743c80    ; 00eb0: v_cndmask_b32_e32 v58, 0, v30, vcc_lo
    dd 0x7c823ec1    ; 00eb4: v_cmp_lt_i32_e32 vcc_lo, -1, v31
    dd 0xbf8701c2    ; 00eb8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28447520    ; 00ebc: v_max_u32_e32 v34, v32, v58
    dd 0x363c34ff, 0x7fffffff    ; 00ec0: v_and_b32_e32 v30, 0x7fffffff, v26
    dd 0xd5010021, 0x01a9fec1, 0x80000000    ; 00ec8: v_cndmask_b32_e64 v33, -1, 0x80000000, vcc_lo
    dd 0xd44a001a, 0x02027480    ; 00ed4: v_cmp_eq_u32_e64 s26, 0, v58
    dd 0x7c9a3c80    ; 00edc: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xbf8701b3    ; 00ee0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf252122, 0x02200121, 0x1e141f1f    ; 00ee4: v_dual_cndmask_b32 v31, v34, v32, s2 :: v_dual_bitop2_b32 v30, v33, v31 bitop3:0x14
    dd 0x02343480    ; 00ef0: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c988205    ; 00ef4: v_cmp_gt_u32_e32 vcc_lo, s5, v65
    dd 0xd501001e, 0x0005ff1e, 0xff800000    ; 00ef8: v_cndmask_b32_e64 v30, v30, 0xff800000, s1
    dd 0xbf8704a3    ; 00f04: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4410002, 0x020234c1    ; 00f08: v_cmp_lt_i32_e64 s2, -1, v26
    dd 0x8b6a6a0e    ; 00f10: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xcf40900f, 0x00280080, 0x406a1e20    ; 00f14: v_dual_add_nc_u32 v32, s15, v40 :: v_dual_cndmask_b32 v64, 0, v30, vcc_lo
    dd 0xbf088509    ; 00f20: s_cmp_gt_u32 s9, 5
    dd 0xd5010021, 0x0009fec1, 0x80000000    ; 00f24: v_cndmask_b32_e64 v33, -1, 0x80000000, s2
    dd 0x980e80c1    ; 00f30: s_cselect_b32 s14, -1, 0
    dd 0xbf8701a2    ; 00f34: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd6560033, 0x05890b20    ; 00f38: v_lshl_or_b32 v51, v32, 5, v98
    dd 0xd44a001b, 0x02028080    ; 00f40: v_cmp_eq_u32_e64 s27, 0, v64
    dd 0x3a343521    ; 00f48: v_xor_b32_e32 v26, v33, v26
    dd 0x2842811f    ; 00f4c: v_max_u32_e32 v33, v31, v64
    dd 0xbf870004    ; 00f50: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7c986605    ; 00f54: v_cmp_gt_u32_e32 vcc_lo, s5, v51
    dd 0xd44a0002, 0x0202660a    ; 00f58: v_cmp_eq_u32_e64 s2, s10, v51
    dd 0x386a6682    ; 00f60: v_or_b32_e32 v53, 2, v51
    dd 0x387a6683    ; 00f64: v_or_b32_e32 v61, 3, v51
    dd 0x8b6a6a0e    ; 00f68: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xd501001a, 0x0009ff1a, 0xff800000    ; 00f6c: v_cndmask_b32_e64 v26, v26, 0xff800000, s2
    dd 0xbe8300ff, 0x7fffffff    ; 00f78: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870481    ; 00f80: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a1a0003, 0x1e401b32    ; 00f84: v_dual_cndmask_b32 v50, 0, v26, vcc_lo :: v_dual_bitop2_b32 v30, s3, v27 bitop3:0x40
    dd 0xbf8704a1    ; 00f90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02023c80    ; 00f94: v_cmp_ne_u32_e64 s3, 0, v30
    dd 0xbe8600ff, 0x7fffffff    ; 00f9c: s_mov_b32 s6, 0x7fffffff
    dd 0xcf252121, 0x011f0006, 0x1f401c1e    ; 00fa4: v_dual_cndmask_b32 v30, v33, v31, s1 :: v_dual_bitop2_b32 v31, s6, v28 bitop3:0x40
    dd 0xd44a001c, 0x02026480    ; 00fb0: v_cmp_eq_u32_e64 s28, 0, v50
    dd 0xd501001b, 0x000e3680    ; 00fb8: v_cndmask_b32_e64 v27, 0, v27, s3
    dd 0xbf870113    ; 00fc0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2842651e    ; 00fc4: v_max_u32_e32 v33, v30, v50
    dd 0x7c8236c1    ; 00fc8: v_cmp_lt_i32_e32 vcc_lo, -1, v27
    dd 0xd501001a, 0x01a9fec1, 0x80000000    ; 00fcc: v_cndmask_b32_e64 v26, -1, 0x80000000, vcc_lo
    dd 0x7c9a3e80    ; 00fd8: v_cmp_ne_u32_e32 vcc_lo, 0, v31
    dd 0x386e6681    ; 00fdc: v_or_b32_e32 v55, 1, v51
    dd 0xbf870113    ; 00fe0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a1c011a, 0x1a141b1b    ; 00fe4: v_dual_cndmask_b32 v27, 0, v28, vcc_lo :: v_dual_bitop2_b32 v26, v26, v27 bitop3:0x14
    dd 0xd44a0001, 0x02026e0a    ; 00ff0: v_cmp_eq_u32_e64 s1, s10, v55
    dd 0x7c986e05    ; 00ff8: v_cmp_gt_u32_e32 vcc_lo, s5, v55
    dd 0xd501001c, 0x000a3d21    ; 00ffc: v_cndmask_b32_e64 v28, v33, v30, s2
    dd 0xbf870214    ; 01004: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020236c1    ; 01008: v_cmp_lt_i32_e64 s2, -1, v27
    dd 0xd501001a, 0x0005ff1a, 0xff800000    ; 01010: v_cndmask_b32_e64 v26, v26, 0xff800000, s1
    dd 0x8b6a6a0e    ; 0101c: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xd501001e, 0x0009fec1, 0x80000000    ; 01020: v_cndmask_b32_e64 v30, -1, 0x80000000, s2
    dd 0xbf870232    ; 0102c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x026c3480    ; 01030: v_cndmask_b32_e32 v54, 0, v26, vcc_lo
    dd 0xd44a0002, 0x02026a0a    ; 01034: v_cmp_eq_u32_e64 s2, s10, v53
    dd 0x7c986a05    ; 0103c: v_cmp_gt_u32_e32 vcc_lo, s5, v53
    dd 0x3a34371e    ; 01040: v_xor_b32_e32 v26, v30, v27
    dd 0xbf8701c4    ; 01044: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x283c6d1c    ; 01048: v_max_u32_e32 v30, v28, v54
    dd 0x36363aff, 0x7fffffff    ; 0104c: v_and_b32_e32 v27, 0x7fffffff, v29
    dd 0x8b6a6a0e    ; 01054: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xd44a001d, 0x02026c80    ; 01058: v_cmp_eq_u32_e64 s29, 0, v54
    dd 0xd501001c, 0x0006391e    ; 01060: v_cndmask_b32_e64 v28, v30, v28, s1
    dd 0xbf870123    ; 01068: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02023680    ; 0106c: v_cmp_ne_u32_e64 s3, 0, v27
    dd 0xd44a0001, 0x02027a0a    ; 01074: v_cmp_eq_u32_e64 s1, s10, v61
    dd 0xd501001b, 0x000e3a80    ; 0107c: v_cndmask_b32_e64 v27, 0, v29, s3
    dd 0xd501001a, 0x0009ff1a, 0xff800000    ; 01084: v_cndmask_b32_e64 v26, v26, 0xff800000, s2
    dd 0xbf870191    ; 01090: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02683480    ; 01094: v_cndmask_b32_e32 v52, 0, v26, vcc_lo
    dd 0x7c8236c1    ; 01098: v_cmp_lt_i32_e32 vcc_lo, -1, v27
    dd 0xbf8701c2    ; 0109c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x283c691c    ; 010a0: v_max_u32_e32 v30, v28, v52
    dd 0xd501001a, 0x01a9fec1, 0x80000000    ; 010a4: v_cndmask_b32_e64 v26, -1, 0x80000000, vcc_lo
    dd 0x363a2cff, 0x7fffffff    ; 010b0: v_and_b32_e32 v29, 0x7fffffff, v22
    dd 0xd44a001e, 0x02026880    ; 010b8: v_cmp_eq_u32_e64 s30, 0, v52
    dd 0x3a34371a    ; 010c0: v_xor_b32_e32 v26, v26, v27
    dd 0xd501001b, 0x000a391e    ; 010c4: v_cndmask_b32_e64 v27, v30, v28, s2
    dd 0xbf8701c4    ; 010cc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c9a3a80    ; 010d0: v_cmp_ne_u32_e32 vcc_lo, 0, v29
    dd 0x022c2c80    ; 010d4: v_cndmask_b32_e32 v22, 0, v22, vcc_lo
    dd 0x7c987a05    ; 010d8: v_cmp_gt_u32_e32 vcc_lo, s5, v61
    dd 0xd501001a, 0x0005ff1a, 0xff800000    ; 010dc: v_cndmask_b32_e64 v26, v26, 0xff800000, s1
    dd 0xd4410002, 0x02022cc1    ; 010e8: v_cmp_lt_i32_e64 s2, -1, v22
    dd 0x8b6a6a0e    ; 010f0: s_and_b32 vcc_lo, s14, vcc_lo
    dd 0xbf8701b9    ; 010f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf409004, 0x00200080, 0x3c6a1a1c    ; 010f8: v_dual_add_nc_u32 v28, s4, v32 :: v_dual_cndmask_b32 v60, 0, v26, vcc_lo
    dd 0xd44a000e, 0x0202ac80    ; 01104: v_cmp_eq_u32_e64 s14, 0, v86
    dd 0xd501001d, 0x0009fec1, 0x80000000    ; 0110c: v_cndmask_b32_e64 v29, -1, 0x80000000, s2
    dd 0xd656002b, 0x05890b1c    ; 01118: v_lshl_or_b32 v43, v28, 5, v98
    dd 0xbf870114    ; 01120: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a001f, 0x02027880    ; 01124: v_cmp_eq_u32_e64 s31, 0, v60
    dd 0x7c985605    ; 0112c: v_cmp_gt_u32_e32 vcc_lo, s5, v43
    dd 0xd44a0002, 0x0202560a    ; 01130: v_cmp_eq_u32_e64 s2, s10, v43
    dd 0x385a5682    ; 01138: v_or_b32_e32 v45, 2, v43
    dd 0x38625683    ; 0113c: v_or_b32_e32 v49, 3, v43
    dd 0x8b6a6a0d    ; 01140: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0x36342eff, 0x7fffffff    ; 01144: v_and_b32_e32 v26, 0x7fffffff, v23
    dd 0xbf8701b1    ; 0114c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd44d0003, 0x02023480    ; 01150: v_cmp_ne_u32_e64 s3, 0, v26
    dd 0x3a2c2d1d    ; 01158: v_xor_b32_e32 v22, v29, v22
    dd 0x283a791b    ; 0115c: v_max_u32_e32 v29, v27, v60
    dd 0xd5010017, 0x000e2e80    ; 01160: v_cndmask_b32_e64 v23, 0, v23, s3
    dd 0xbf870003    ; 01168: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010016, 0x0009ff16, 0xff800000    ; 0116c: v_cndmask_b32_e64 v22, v22, 0xff800000, s2
    dd 0xbe8300ff, 0x7fffffff    ; 01178: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870483    ; 01180: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf25211d, 0x011b0003, 0x1b40181a    ; 01184: v_dual_cndmask_b32 v26, v29, v27, s1 :: v_dual_bitop2_b32 v27, s3, v24 bitop3:0x40
    dd 0xbf870122    ; 01190: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02542c80    ; 01194: v_cndmask_b32_e32 v42, 0, v22, vcc_lo
    dd 0x7c822ec1    ; 01198: v_cmp_lt_i32_e32 vcc_lo, -1, v23
    dd 0x283a551a    ; 0119c: v_max_u32_e32 v29, v26, v42
    dd 0xd5010016, 0x01a9fec1, 0x80000000    ; 011a0: v_cndmask_b32_e64 v22, -1, 0x80000000, vcc_lo
    dd 0x7c9a3680    ; 011ac: v_cmp_ne_u32_e32 vcc_lo, 0, v27
    dd 0x385e5681    ; 011b0: v_or_b32_e32 v47, 1, v43
    dd 0xd44a0021, 0x02025480    ; 011b4: v_cmp_eq_u32_e64 s33, 0, v42
    dd 0xbf870194    ; 011bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a180116, 0x16141717    ; 011c0: v_dual_cndmask_b32 v23, 0, v24, vcc_lo :: v_dual_bitop2_b32 v22, v22, v23 bitop3:0x14
    dd 0xd44a0001, 0x02025e0a    ; 011cc: v_cmp_eq_u32_e64 s1, s10, v47
    dd 0x7c985e05    ; 011d4: v_cmp_gt_u32_e32 vcc_lo, s5, v47
    dd 0xd5010018, 0x000a351d    ; 011d8: v_cndmask_b32_e64 v24, v29, v26, s2
    dd 0xbf870214    ; 011e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x02022ec1    ; 011e4: v_cmp_lt_i32_e64 s2, -1, v23
    dd 0xd5010016, 0x0005ff16, 0xff800000    ; 011ec: v_cndmask_b32_e64 v22, v22, 0xff800000, s1
    dd 0x8b6a6a0d    ; 011f8: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xd501001a, 0x0009fec1, 0x80000000    ; 011fc: v_cndmask_b32_e64 v26, -1, 0x80000000, s2
    dd 0xbf870232    ; 01208: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x025c2c80    ; 0120c: v_cndmask_b32_e32 v46, 0, v22, vcc_lo
    dd 0xd44a0002, 0x02025a0a    ; 01210: v_cmp_eq_u32_e64 s2, s10, v45
    dd 0x7c985a05    ; 01218: v_cmp_gt_u32_e32 vcc_lo, s5, v45
    dd 0x3a2c2f1a    ; 0121c: v_xor_b32_e32 v22, v26, v23
    dd 0xbf8701c4    ; 01220: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28345d18    ; 01224: v_max_u32_e32 v26, v24, v46
    dd 0x362e32ff, 0x7fffffff    ; 01228: v_and_b32_e32 v23, 0x7fffffff, v25
    dd 0x8b6a6a0d    ; 01230: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xd44a0022, 0x02025c80    ; 01234: v_cmp_eq_u32_e64 s34, 0, v46
    dd 0xd5010018, 0x0006311a    ; 0123c: v_cndmask_b32_e64 v24, v26, v24, s1
    dd 0xbf870123    ; 01244: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02022e80    ; 01248: v_cmp_ne_u32_e64 s3, 0, v23
    dd 0xd44a0001, 0x0202620a    ; 01250: v_cmp_eq_u32_e64 s1, s10, v49
    dd 0xd5010017, 0x000e3280    ; 01258: v_cndmask_b32_e64 v23, 0, v25, s3
    dd 0xd5010016, 0x0009ff16, 0xff800000    ; 01260: v_cndmask_b32_e64 v22, v22, 0xff800000, s2
    dd 0xbf870191    ; 0126c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02582c80    ; 01270: v_cndmask_b32_e32 v44, 0, v22, vcc_lo
    dd 0x7c822ec1    ; 01274: v_cmp_lt_i32_e32 vcc_lo, -1, v23
    dd 0xbf8701c2    ; 01278: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28345918    ; 0127c: v_max_u32_e32 v26, v24, v44
    dd 0xd5010016, 0x01a9fec1, 0x80000000    ; 01280: v_cndmask_b32_e64 v22, -1, 0x80000000, vcc_lo
    dd 0x363224ff, 0x7fffffff    ; 0128c: v_and_b32_e32 v25, 0x7fffffff, v18
    dd 0xd44a0023, 0x02025880    ; 01294: v_cmp_eq_u32_e64 s35, 0, v44
    dd 0x3a2c2f16    ; 0129c: v_xor_b32_e32 v22, v22, v23
    dd 0xd5010017, 0x000a311a    ; 012a0: v_cndmask_b32_e64 v23, v26, v24, s2
    dd 0xbf8701c4    ; 012a8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c9a3280    ; 012ac: v_cmp_ne_u32_e32 vcc_lo, 0, v25
    dd 0x02242480    ; 012b0: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c986205    ; 012b4: v_cmp_gt_u32_e32 vcc_lo, s5, v49
    dd 0xd5010016, 0x0005ff16, 0xff800000    ; 012b8: v_cndmask_b32_e64 v22, v22, 0xff800000, s1
    dd 0xd4410002, 0x020224c1    ; 012c4: v_cmp_lt_i32_e64 s2, -1, v18
    dd 0x8b6a6a0d    ; 012cc: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xbf870149    ; 012d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf409004, 0x001c0080, 0x306a1618    ; 012d4: v_dual_add_nc_u32 v24, s4, v28 :: v_dual_cndmask_b32 v48, 0, v22, vcc_lo
    dd 0xbf088709    ; 012e0: s_cmp_gt_u32 s9, 7
    dd 0xd5010019, 0x0009fec1, 0x80000000    ; 012e4: v_cndmask_b32_e64 v25, -1, 0x80000000, s2
    dd 0x980d80c1    ; 012f0: s_cselect_b32 s13, -1, 0
    dd 0xd6560023, 0x05890b18    ; 012f4: v_lshl_or_b32 v35, v24, 5, v98
    dd 0xd44a0024, 0x02026080    ; 012fc: v_cmp_eq_u32_e64 s36, 0, v48
    dd 0xbf870223    ; 01304: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x3a242519    ; 01308: v_xor_b32_e32 v18, v25, v18
    dd 0x28326117    ; 0130c: v_max_u32_e32 v25, v23, v48
    dd 0x7c984605    ; 01310: v_cmp_gt_u32_e32 vcc_lo, s5, v35
    dd 0xd44a0002, 0x0202460a    ; 01314: v_cmp_eq_u32_e64 s2, s10, v35
    dd 0x384a4682    ; 0131c: v_or_b32_e32 v37, 2, v35
    dd 0x38524683    ; 01320: v_or_b32_e32 v41, 3, v35
    dd 0x8b6a6a0d    ; 01324: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xd5010012, 0x0009ff12, 0xff800000    ; 01328: v_cndmask_b32_e64 v18, v18, 0xff800000, s2
    dd 0xbe8300ff, 0x7fffffff    ; 01334: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870481    ; 0133c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a120003, 0x16401322    ; 01340: v_dual_cndmask_b32 v34, 0, v18, vcc_lo :: v_dual_bitop2_b32 v22, s3, v19 bitop3:0x40
    dd 0xbf8704a1    ; 0134c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02022c80    ; 01350: v_cmp_ne_u32_e64 s3, 0, v22
    dd 0xbe8600ff, 0x7fffffff    ; 01358: s_mov_b32 s6, 0x7fffffff
    dd 0xcf252119, 0x01170006, 0x17401416    ; 01360: v_dual_cndmask_b32 v22, v25, v23, s1 :: v_dual_bitop2_b32 v23, s6, v20 bitop3:0x40
    dd 0xd44a0025, 0x02024480    ; 0136c: v_cmp_eq_u32_e64 s37, 0, v34
    dd 0xd5010013, 0x000e2680    ; 01374: v_cndmask_b32_e64 v19, 0, v19, s3
    dd 0xbf870113    ; 0137c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x28324516    ; 01380: v_max_u32_e32 v25, v22, v34
    dd 0x7c8226c1    ; 01384: v_cmp_lt_i32_e32 vcc_lo, -1, v19
    dd 0xd5010012, 0x01a9fec1, 0x80000000    ; 01388: v_cndmask_b32_e64 v18, -1, 0x80000000, vcc_lo
    dd 0x7c9a2e80    ; 01394: v_cmp_ne_u32_e32 vcc_lo, 0, v23
    dd 0x384e4681    ; 01398: v_or_b32_e32 v39, 1, v35
    dd 0xbf870113    ; 0139c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a140112, 0x12141313    ; 013a0: v_dual_cndmask_b32 v19, 0, v20, vcc_lo :: v_dual_bitop2_b32 v18, v18, v19 bitop3:0x14
    dd 0xd44a0001, 0x02024e0a    ; 013ac: v_cmp_eq_u32_e64 s1, s10, v39
    dd 0x7c984e05    ; 013b4: v_cmp_gt_u32_e32 vcc_lo, s5, v39
    dd 0xd5010014, 0x000a2d19    ; 013b8: v_cndmask_b32_e64 v20, v25, v22, s2
    dd 0xbf870214    ; 013c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020226c1    ; 013c4: v_cmp_lt_i32_e64 s2, -1, v19
    dd 0xd5010012, 0x0005ff12, 0xff800000    ; 013cc: v_cndmask_b32_e64 v18, v18, 0xff800000, s1
    dd 0x8b6a6a0d    ; 013d8: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xd5010016, 0x0009fec1, 0x80000000    ; 013dc: v_cndmask_b32_e64 v22, -1, 0x80000000, s2
    dd 0xbf870232    ; 013e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x024c2480    ; 013ec: v_cndmask_b32_e32 v38, 0, v18, vcc_lo
    dd 0xd44a0002, 0x02024a0a    ; 013f0: v_cmp_eq_u32_e64 s2, s10, v37
    dd 0x7c984a05    ; 013f8: v_cmp_gt_u32_e32 vcc_lo, s5, v37
    dd 0x3a242716    ; 013fc: v_xor_b32_e32 v18, v22, v19
    dd 0xbf8701c4    ; 01400: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x282c4d14    ; 01404: v_max_u32_e32 v22, v20, v38
    dd 0x36262aff, 0x7fffffff    ; 01408: v_and_b32_e32 v19, 0x7fffffff, v21
    dd 0x8b6a6a0d    ; 01410: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xd44a0026, 0x02024c80    ; 01414: v_cmp_eq_u32_e64 s38, 0, v38
    dd 0xd5010014, 0x00062916    ; 0141c: v_cndmask_b32_e64 v20, v22, v20, s1
    dd 0xbf870123    ; 01424: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02022680    ; 01428: v_cmp_ne_u32_e64 s3, 0, v19
    dd 0xd44a0001, 0x0202520a    ; 01430: v_cmp_eq_u32_e64 s1, s10, v41
    dd 0xd5010013, 0x000e2a80    ; 01438: v_cndmask_b32_e64 v19, 0, v21, s3
    dd 0xd5010012, 0x0009ff12, 0xff800000    ; 01440: v_cndmask_b32_e64 v18, v18, 0xff800000, s2
    dd 0xbf870191    ; 0144c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02482480    ; 01450: v_cndmask_b32_e32 v36, 0, v18, vcc_lo
    dd 0x7c8226c1    ; 01454: v_cmp_lt_i32_e32 vcc_lo, -1, v19
    dd 0xbf8701c2    ; 01458: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x282c4914    ; 0145c: v_max_u32_e32 v22, v20, v36
    dd 0xd5010012, 0x01a9fec1, 0x80000000    ; 01460: v_cndmask_b32_e64 v18, -1, 0x80000000, vcc_lo
    dd 0x362a1cff, 0x7fffffff    ; 0146c: v_and_b32_e32 v21, 0x7fffffff, v14
    dd 0xd44a0027, 0x02024880    ; 01474: v_cmp_eq_u32_e64 s39, 0, v36
    dd 0x3a242712    ; 0147c: v_xor_b32_e32 v18, v18, v19
    dd 0xd5010013, 0x000a2916    ; 01480: v_cndmask_b32_e64 v19, v22, v20, s2
    dd 0xbf8701c4    ; 01488: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c9a2a80    ; 0148c: v_cmp_ne_u32_e32 vcc_lo, 0, v21
    dd 0x021c1c80    ; 01490: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0x7c985205    ; 01494: v_cmp_gt_u32_e32 vcc_lo, s5, v41
    dd 0xd5010012, 0x0005ff12, 0xff800000    ; 01498: v_cndmask_b32_e64 v18, v18, 0xff800000, s1
    dd 0xd4410002, 0x02021cc1    ; 014a4: v_cmp_lt_i32_e64 s2, -1, v14
    dd 0x8b6a6a0d    ; 014ac: s_and_b32 vcc_lo, s13, vcc_lo
    dd 0xbf8701b9    ; 014b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf409004, 0x00180080, 0x286a1214    ; 014b4: v_dual_add_nc_u32 v20, s4, v24 :: v_dual_cndmask_b32 v40, 0, v18, vcc_lo
    dd 0xd44a000d, 0x0202b480    ; 014c0: v_cmp_eq_u32_e64 s13, 0, v90
    dd 0xd5010015, 0x0009fec1, 0x80000000    ; 014c8: v_cndmask_b32_e64 v21, -1, 0x80000000, s2
    dd 0xd656001b, 0x05890b14    ; 014d4: v_lshl_or_b32 v27, v20, 5, v98
    dd 0xbf8701a4    ; 014dc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x28285113    ; 014e0: v_max_u32_e32 v20, v19, v40
    dd 0xd44a0028, 0x02025080    ; 014e4: v_cmp_eq_u32_e64 s40, 0, v40
    dd 0x7c983605    ; 014ec: v_cmp_gt_u32_e32 vcc_lo, s5, v27
    dd 0xd44a0002, 0x0202360a    ; 014f0: v_cmp_eq_u32_e64 s2, s10, v27
    dd 0x383a3682    ; 014f8: v_or_b32_e32 v29, 2, v27
    dd 0x38423683    ; 014fc: v_or_b32_e32 v33, 3, v27
    dd 0x8b6a6a0c    ; 01500: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0x36241eff, 0x7fffffff    ; 01504: v_and_b32_e32 v18, 0x7fffffff, v15
    dd 0xbf8704b1    ; 0150c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02022480    ; 01510: v_cmp_ne_u32_e64 s3, 0, v18
    dd 0xcf252114, 0x01130115, 0x0e140e12    ; 01518: v_dual_cndmask_b32 v18, v20, v19, s1 :: v_dual_bitop2_b32 v14, v21, v14 bitop3:0x14
    dd 0xbe8100ff, 0x7fffffff    ; 01524: s_mov_b32 s1, 0x7fffffff
    dd 0xcf252080, 0x030f0001, 0x1340100f    ; 0152c: v_dual_cndmask_b32 v15, 0, v15, s3 :: v_dual_bitop2_b32 v19, s1, v16 bitop3:0x40
    dd 0xbf870092    ; 01538: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501000e, 0x0009ff0e, 0xff800000    ; 0153c: v_cndmask_b32_e64 v14, v14, 0xff800000, s2
    dd 0x02341c80    ; 01548: v_cndmask_b32_e32 v26, 0, v14, vcc_lo
    dd 0xbf870113    ; 0154c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c821ec1    ; 01550: v_cmp_lt_i32_e32 vcc_lo, -1, v15
    dd 0x28283512    ; 01554: v_max_u32_e32 v20, v18, v26
    dd 0xd501000e, 0x01a9fec1, 0x80000000    ; 01558: v_cndmask_b32_e64 v14, -1, 0x80000000, vcc_lo
    dd 0x7c9a2680    ; 01564: v_cmp_ne_u32_e32 vcc_lo, 0, v19
    dd 0x383e3681    ; 01568: v_or_b32_e32 v31, 1, v27
    dd 0xd44a0029, 0x02023480    ; 0156c: v_cmp_eq_u32_e64 s41, 0, v26
    dd 0xbf870194    ; 01574: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a10010e, 0x0e140f0f    ; 01578: v_dual_cndmask_b32 v15, 0, v16, vcc_lo :: v_dual_bitop2_b32 v14, v14, v15 bitop3:0x14
    dd 0xd44a0001, 0x02023e0a    ; 01584: v_cmp_eq_u32_e64 s1, s10, v31
    dd 0x7c983e05    ; 0158c: v_cmp_gt_u32_e32 vcc_lo, s5, v31
    dd 0xd5010010, 0x000a2514    ; 01590: v_cndmask_b32_e64 v16, v20, v18, s2
    dd 0xbf870214    ; 01598: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x02021ec1    ; 0159c: v_cmp_lt_i32_e64 s2, -1, v15
    dd 0xd501000e, 0x0005ff0e, 0xff800000    ; 015a4: v_cndmask_b32_e64 v14, v14, 0xff800000, s1
    dd 0x8b6a6a0c    ; 015b0: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xd5010012, 0x0009fec1, 0x80000000    ; 015b4: v_cndmask_b32_e64 v18, -1, 0x80000000, s2
    dd 0xbf870232    ; 015c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x023c1c80    ; 015c4: v_cndmask_b32_e32 v30, 0, v14, vcc_lo
    dd 0xd44a0002, 0x02023a0a    ; 015c8: v_cmp_eq_u32_e64 s2, s10, v29
    dd 0x7c983a05    ; 015d0: v_cmp_gt_u32_e32 vcc_lo, s5, v29
    dd 0x3a1c1f12    ; 015d4: v_xor_b32_e32 v14, v18, v15
    dd 0xbf8701c4    ; 015d8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28243d10    ; 015dc: v_max_u32_e32 v18, v16, v30
    dd 0x361e22ff, 0x7fffffff    ; 015e0: v_and_b32_e32 v15, 0x7fffffff, v17
    dd 0x8b6a6a0c    ; 015e8: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xd44a002a, 0x02023c80    ; 015ec: v_cmp_eq_u32_e64 s42, 0, v30
    dd 0xd5010010, 0x00062112    ; 015f4: v_cndmask_b32_e64 v16, v18, v16, s1
    dd 0xbf870123    ; 015fc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02021e80    ; 01600: v_cmp_ne_u32_e64 s3, 0, v15
    dd 0xd44a0001, 0x0202420a    ; 01608: v_cmp_eq_u32_e64 s1, s10, v33
    dd 0xd501000f, 0x000e2280    ; 01610: v_cndmask_b32_e64 v15, 0, v17, s3
    dd 0xd501000e, 0x0009ff0e, 0xff800000    ; 01618: v_cndmask_b32_e64 v14, v14, 0xff800000, s2
    dd 0xbf870191    ; 01624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02381c80    ; 01628: v_cndmask_b32_e32 v28, 0, v14, vcc_lo
    dd 0x7c821ec1    ; 0162c: v_cmp_lt_i32_e32 vcc_lo, -1, v15
    dd 0xbf8701c2    ; 01630: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28243910    ; 01634: v_max_u32_e32 v18, v16, v28
    dd 0xd501000e, 0x01a9fec1, 0x80000000    ; 01638: v_cndmask_b32_e64 v14, -1, 0x80000000, vcc_lo
    dd 0x362214ff, 0x7fffffff    ; 01644: v_and_b32_e32 v17, 0x7fffffff, v10
    dd 0xd44a002b, 0x02023880    ; 0164c: v_cmp_eq_u32_e64 s43, 0, v28
    dd 0x3a1c1f0e    ; 01654: v_xor_b32_e32 v14, v14, v15
    dd 0xd501000f, 0x000a2112    ; 01658: v_cndmask_b32_e64 v15, v18, v16, s2
    dd 0xbf8701c4    ; 01660: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7c9a2280    ; 01664: v_cmp_ne_u32_e32 vcc_lo, 0, v17
    dd 0x02141480    ; 01668: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c984205    ; 0166c: v_cmp_gt_u32_e32 vcc_lo, s5, v33
    dd 0xd501000e, 0x0005ff0e, 0xff800000    ; 01670: v_cndmask_b32_e64 v14, v14, 0xff800000, s1
    dd 0xd4410002, 0x020214c1    ; 0167c: v_cmp_lt_i32_e64 s2, -1, v10
    dd 0x8b6a6a0c    ; 01684: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xbf870149    ; 01688: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf40900f, 0x00180080, 0x206a0e10    ; 0168c: v_dual_add_nc_u32 v16, s15, v24 :: v_dual_cndmask_b32 v32, 0, v14, vcc_lo
    dd 0xbf088909    ; 01698: s_cmp_gt_u32 s9, 9
    dd 0xd5010011, 0x0009fec1, 0x80000000    ; 0169c: v_cndmask_b32_e64 v17, -1, 0x80000000, s2
    dd 0x980c80c1    ; 016a8: s_cselect_b32 s12, -1, 0
    dd 0xd6560013, 0x05890b10    ; 016ac: v_lshl_or_b32 v19, v16, 5, v98
    dd 0xd44a000f, 0x0202b880    ; 016b4: v_cmp_eq_u32_e64 s15, 0, v92
    dd 0xd44a002c, 0x02024080    ; 016bc: v_cmp_eq_u32_e64 s44, 0, v32
    dd 0x3a141511    ; 016c4: v_xor_b32_e32 v10, v17, v10
    dd 0x2822410f    ; 016c8: v_max_u32_e32 v17, v15, v32
    dd 0x7c982605    ; 016cc: v_cmp_gt_u32_e32 vcc_lo, s5, v19
    dd 0xd44a0002, 0x0202260a    ; 016d0: v_cmp_eq_u32_e64 s2, s10, v19
    dd 0x382a2682    ; 016d8: v_or_b32_e32 v21, 2, v19
    dd 0x38322683    ; 016dc: v_or_b32_e32 v25, 3, v19
    dd 0x8b6a6a0c    ; 016e0: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xd501000a, 0x0009ff0a, 0xff800000    ; 016e4: v_cndmask_b32_e64 v10, v10, 0xff800000, s2
    dd 0xbe8300ff, 0x7fffffff    ; 016f0: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870481    ; 016f8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a0a0003, 0x0e400b12    ; 016fc: v_dual_cndmask_b32 v18, 0, v10, vcc_lo :: v_dual_bitop2_b32 v14, s3, v11 bitop3:0x40
    dd 0xbf8704a1    ; 01708: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44d0003, 0x02021c80    ; 0170c: v_cmp_ne_u32_e64 s3, 0, v14
    dd 0xbe8600ff, 0x7fffffff    ; 01714: s_mov_b32 s6, 0x7fffffff
    dd 0xcf252111, 0x010f0006, 0x0f400c0e    ; 0171c: v_dual_cndmask_b32 v14, v17, v15, s1 :: v_dual_bitop2_b32 v15, s6, v12 bitop3:0x40
    dd 0xd44a002d, 0x02022480    ; 01728: v_cmp_eq_u32_e64 s45, 0, v18
    dd 0xd501000b, 0x000e1680    ; 01730: v_cndmask_b32_e64 v11, 0, v11, s3
    dd 0xbf870113    ; 01738: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x2822250e    ; 0173c: v_max_u32_e32 v17, v14, v18
    dd 0x7c8216c1    ; 01740: v_cmp_lt_i32_e32 vcc_lo, -1, v11
    dd 0xd501000a, 0x01a9fec1, 0x80000000    ; 01744: v_cndmask_b32_e64 v10, -1, 0x80000000, vcc_lo
    dd 0x7c9a1e80    ; 01750: v_cmp_ne_u32_e32 vcc_lo, 0, v15
    dd 0x382e2681    ; 01754: v_or_b32_e32 v23, 1, v19
    dd 0xbf870113    ; 01758: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf252080, 0x6a0c010a, 0x0a140b0b    ; 0175c: v_dual_cndmask_b32 v11, 0, v12, vcc_lo :: v_dual_bitop2_b32 v10, v10, v11 bitop3:0x14
    dd 0xd44a0001, 0x02022e0a    ; 01768: v_cmp_eq_u32_e64 s1, s10, v23
    dd 0x7c982e05    ; 01770: v_cmp_gt_u32_e32 vcc_lo, s5, v23
    dd 0xd501000c, 0x000a1d11    ; 01774: v_cndmask_b32_e64 v12, v17, v14, s2
    dd 0xbf870214    ; 0177c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020216c1    ; 01780: v_cmp_lt_i32_e64 s2, -1, v11
    dd 0xd501000a, 0x0005ff0a, 0xff800000    ; 01788: v_cndmask_b32_e64 v10, v10, 0xff800000, s1
    dd 0x8b6a6a0c    ; 01794: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xd501000e, 0x0009fec1, 0x80000000    ; 01798: v_cndmask_b32_e64 v14, -1, 0x80000000, s2
    dd 0xbf870232    ; 017a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0x022c1480    ; 017a8: v_cndmask_b32_e32 v22, 0, v10, vcc_lo
    dd 0xd44a0002, 0x02022a0a    ; 017ac: v_cmp_eq_u32_e64 s2, s10, v21
    dd 0x7c982a05    ; 017b4: v_cmp_gt_u32_e32 vcc_lo, s5, v21
    dd 0x3a14170e    ; 017b8: v_xor_b32_e32 v10, v14, v11
    dd 0xbf8701c4    ; 017bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x281c2d0c    ; 017c0: v_max_u32_e32 v14, v12, v22
    dd 0x36161aff, 0x7fffffff    ; 017c4: v_and_b32_e32 v11, 0x7fffffff, v13
    dd 0x8b6a6a0c    ; 017cc: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xd44a002e, 0x02022c80    ; 017d0: v_cmp_eq_u32_e64 s46, 0, v22
    dd 0xd501000c, 0x0006190e    ; 017d8: v_cndmask_b32_e64 v12, v14, v12, s1
    dd 0xbf870123    ; 017e0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02021680    ; 017e4: v_cmp_ne_u32_e64 s3, 0, v11
    dd 0xd44a0001, 0x0202320a    ; 017ec: v_cmp_eq_u32_e64 s1, s10, v25
    dd 0xd501000b, 0x000e1a80    ; 017f4: v_cndmask_b32_e64 v11, 0, v13, s3
    dd 0xd501000a, 0x0009ff0a, 0xff800000    ; 017fc: v_cndmask_b32_e64 v10, v10, 0xff800000, s2
    dd 0xbf870191    ; 01808: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x02281480    ; 0180c: v_cndmask_b32_e32 v20, 0, v10, vcc_lo
    dd 0x7c8216c1    ; 01810: v_cmp_lt_i32_e32 vcc_lo, -1, v11
    dd 0xbf870242    ; 01814: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x281c290c    ; 01818: v_max_u32_e32 v14, v12, v20
    dd 0x361a0cff, 0x7fffffff    ; 0181c: v_and_b32_e32 v13, 0x7fffffff, v6
    dd 0xd501000a, 0x01a9fec1, 0x80000000    ; 01824: v_cndmask_b32_e64 v10, -1, 0x80000000, vcc_lo
    dd 0xd44a002f, 0x02022880    ; 01830: v_cmp_eq_u32_e64 s47, 0, v20
    dd 0xd501000c, 0x000a190e    ; 01838: v_cndmask_b32_e64 v12, v14, v12, s2
    dd 0xbf870214    ; 01840: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x7c9a1a80    ; 01844: v_cmp_ne_u32_e32 vcc_lo, 0, v13
    dd 0xcf252080, 0x6a06010a, 0x0a140b06    ; 01848: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_bitop2_b32 v10, v10, v11 bitop3:0x14
    dd 0x7c983205    ; 01854: v_cmp_gt_u32_e32 vcc_lo, s5, v25
    dd 0xbf870192    ; 01858: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd501000a, 0x0005ff0a, 0xff800000    ; 0185c: v_cndmask_b32_e64 v10, v10, 0xff800000, s1
    dd 0xd4410002, 0x02020cc1    ; 01868: v_cmp_lt_i32_e64 s2, -1, v6
    dd 0x8b6a6a0c    ; 01870: s_and_b32 vcc_lo, s12, vcc_lo
    dd 0xbf870249    ; 01874: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf409004, 0x00100080, 0x186a0a10    ; 01878: v_dual_add_nc_u32 v16, s4, v16 :: v_dual_cndmask_b32 v24, 0, v10, vcc_lo
    dd 0x36140eff, 0x7fffffff    ; 01884: v_and_b32_e32 v10, 0x7fffffff, v7
    dd 0xd501000d, 0x0009fec1, 0x80000000    ; 0188c: v_cndmask_b32_e64 v13, -1, 0x80000000, s2
    dd 0xd44a000c, 0x0202a880    ; 01898: v_cmp_eq_u32_e64 s12, 0, v84
    dd 0xd656000b, 0x05890b10    ; 018a0: v_lshl_or_b32 v11, v16, 5, v98
    dd 0xd44a0030, 0x02023080    ; 018a8: v_cmp_eq_u32_e64 s48, 0, v24
    dd 0xd44d0003, 0x02021480    ; 018b0: v_cmp_ne_u32_e64 s3, 0, v10
    dd 0x3a0c0d0d    ; 018b8: v_xor_b32_e32 v6, v13, v6
    dd 0x281a310c    ; 018bc: v_max_u32_e32 v13, v12, v24
    dd 0xd44a0002, 0x0202160a    ; 018c0: v_cmp_eq_u32_e64 s2, s10, v11
    dd 0x7c981605    ; 018c8: v_cmp_gt_u32_e32 vcc_lo, s5, v11
    dd 0xd5010007, 0x000e0e80    ; 018cc: v_cndmask_b32_e64 v7, 0, v7, s3
    dd 0xbf870214    ; 018d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf25210d, 0x010c0083, 0x11540b0c    ; 018d8: v_dual_cndmask_b32 v12, v13, v12, s1 :: v_dual_bitop2_b32 v17, 3, v11 bitop3:0x54
    dd 0xd5010006, 0x0009ff06, 0xff800000    ; 018e4: v_cndmask_b32_e64 v6, v6, 0xff800000, s2
    dd 0x8b6a6a0b    ; 018f0: s_and_b32 vcc_lo, s11, vcc_lo
    dd 0xbe8100ff, 0x7fffffff    ; 018f4: s_mov_b32 s1, 0x7fffffff
    dd 0xbf870481    ; 018fc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a060001, 0x0d40080a    ; 01900: v_dual_cndmask_b32 v10, 0, v6, vcc_lo :: v_dual_bitop2_b32 v13, s1, v8 bitop3:0x40
    dd 0x7c820ec1    ; 0190c: v_cmp_lt_i32_e32 vcc_lo, -1, v7
    dd 0xbf870222    ; 01910: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0x281c150c    ; 01914: v_max_u32_e32 v14, v12, v10
    dd 0xd5010006, 0x01a9fec1, 0x80000000    ; 01918: v_cndmask_b32_e64 v6, -1, 0x80000000, vcc_lo
    dd 0x7c9a1a80    ; 01924: v_cmp_ne_u32_e32 vcc_lo, 0, v13
    dd 0x381e1681    ; 01928: v_or_b32_e32 v15, 1, v11
    dd 0xd44a0031, 0x02021480    ; 0192c: v_cmp_eq_u32_e64 s49, 0, v10
    dd 0xbf870194    ; 01934: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x6a080106, 0x06140707    ; 01938: v_dual_cndmask_b32 v7, 0, v8, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x14
    dd 0x7c981e05    ; 01944: v_cmp_gt_u32_e32 vcc_lo, s5, v15
    dd 0xd44a0001, 0x02021e0a    ; 01948: v_cmp_eq_u32_e64 s1, s10, v15
    dd 0x8b6a6a0b    ; 01950: s_and_b32 vcc_lo, s11, vcc_lo
    dd 0xd5010006, 0x0005ff06, 0xff800000    ; 01954: v_cndmask_b32_e64 v6, v6, 0xff800000, s1
    dd 0xd5010008, 0x000a190e    ; 01960: v_cndmask_b32_e64 v8, v14, v12, s2
    dd 0xd4410002, 0x02020ec1    ; 01968: v_cmp_lt_i32_e64 s2, -1, v7
    dd 0xbf870113    ; 01970: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x021c0c80    ; 01974: v_cndmask_b32_e32 v14, 0, v6, vcc_lo
    dd 0xd501000c, 0x0009fec1, 0x80000000    ; 01978: v_cndmask_b32_e64 v12, -1, 0x80000000, s2
    dd 0xbf870112    ; 01984: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44a0032, 0x02021c80    ; 01988: v_cmp_eq_u32_e64 s50, 0, v14
    dd 0x3a0c0f0c    ; 01990: v_xor_b32_e32 v6, v12, v7
    dd 0x28181d08    ; 01994: v_max_u32_e32 v12, v8, v14
    dd 0xbf870091    ; 01998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf25210c, 0x01080082, 0x0d540b08    ; 0199c: v_dual_cndmask_b32 v8, v12, v8, s1 :: v_dual_bitop2_b32 v13, 2, v11 bitop3:0x54
    dd 0x7c981a05    ; 019a8: v_cmp_gt_u32_e32 vcc_lo, s5, v13
    dd 0xd44a0002, 0x02021a0a    ; 019ac: v_cmp_eq_u32_e64 s2, s10, v13
    dd 0x8b6a6a0b    ; 019b4: s_and_b32 vcc_lo, s11, vcc_lo
    dd 0xd5010006, 0x0009ff06, 0xff800000    ; 019b8: v_cndmask_b32_e64 v6, v6, 0xff800000, s2
    dd 0xbe8100ff, 0x7fffffff    ; 019c4: s_mov_b32 s1, 0x7fffffff
    dd 0xbf870481    ; 019cc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a060001, 0x0740090c    ; 019d0: v_dual_cndmask_b32 v12, 0, v6, vcc_lo :: v_dual_bitop2_b32 v7, s1, v9 bitop3:0x40
    dd 0xbf870111    ; 019dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44d0003, 0x02020e80    ; 019e0: v_cmp_ne_u32_e64 s3, 0, v7
    dd 0x28c61908    ; 019e8: v_max_u32_e32 v99, v8, v12
    dd 0xbe8100ff, 0x7fffffff    ; 019ec: s_mov_b32 s1, 0x7fffffff
    dd 0xbf8701a9    ; 019f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf252080, 0x03090001, 0x09400207    ; 019f8: v_dual_cndmask_b32 v7, 0, v9, s3 :: v_dual_bitop2_b32 v9, s1, v2 bitop3:0x40
    dd 0xd44a0033, 0x02021880    ; 01a04: v_cmp_eq_u32_e64 s51, 0, v12
    dd 0xd5010008, 0x000a1163    ; 01a0c: v_cndmask_b32_e64 v8, v99, v8, s2
    dd 0xbf870133    ; 01a14: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c820ec1    ; 01a18: v_cmp_lt_i32_e32 vcc_lo, -1, v7
    dd 0xd5010006, 0x01a9fec1, 0x80000000    ; 01a1c: v_cndmask_b32_e64 v6, -1, 0x80000000, vcc_lo
    dd 0x7c9a1280    ; 01a28: v_cmp_ne_u32_e32 vcc_lo, 0, v9
    dd 0xcf252080, 0x6a020106, 0x06140702    ; 01a2c: v_dual_cndmask_b32 v2, 0, v2, vcc_lo :: v_dual_bitop2_b32 v6, v6, v7 bitop3:0x14
    dd 0x4a0e2004    ; 01a38: v_add_nc_u32_e32 v7, s4, v16
    dd 0xd44a0001, 0x0202220a    ; 01a3c: v_cmp_eq_u32_e64 s1, s10, v17
    dd 0x7c982205    ; 01a44: v_cmp_gt_u32_e32 vcc_lo, s5, v17
    dd 0xbf870214    ; 01a48: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd4410002, 0x020204c1    ; 01a4c: v_cmp_lt_i32_e64 s2, -1, v2
    dd 0xd6560007, 0x05890b07    ; 01a54: v_lshl_or_b32 v7, v7, 5, v98
    dd 0xbf870004    ; 01a5c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd5010006, 0x0005ff06, 0xff800000    ; 01a60: v_cndmask_b32_e64 v6, v6, 0xff800000, s1
    dd 0x8b6a6a0b    ; 01a6c: s_and_b32 vcc_lo, s11, vcc_lo
    dd 0xbf088b09    ; 01a70: s_cmp_gt_u32 s9, 11
    dd 0xd5010009, 0x0009fec1, 0x80000000    ; 01a74: v_cndmask_b32_e64 v9, -1, 0x80000000, s2
    dd 0xd44a0002, 0x02020e0a    ; 01a80: v_cmp_eq_u32_e64 s2, s10, v7
    dd 0xbe8300ff, 0x7fffffff    ; 01a88: s_mov_b32 s3, 0x7fffffff
    dd 0xbf870009    ; 01a90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf252080, 0x6a060003, 0x06400310    ; 01a94: v_dual_cndmask_b32 v16, 0, v6, vcc_lo :: v_dual_bitop2_b32 v6, s3, v3 bitop3:0x40
    dd 0x7c980e05    ; 01aa0: v_cmp_gt_u32_e32 vcc_lo, s5, v7
    dd 0x980480c1    ; 01aa4: s_cselect_b32 s4, -1, 0
    dd 0x36c408ff, 0x7fffffff    ; 01aa8: v_and_b32_e32 v98, 0x7fffffff, v4
    dd 0x84078508    ; 01ab0: s_lshl_b32 s7, s8, 5
    dd 0xd44d0003, 0x02020c80    ; 01ab4: v_cmp_ne_u32_e64 s3, 0, v6
    dd 0x3a040509    ; 01abc: v_xor_b32_e32 v2, v9, v2
    dd 0x28122108    ; 01ac0: v_max_u32_e32 v9, v8, v16
    dd 0x8b6a6a04    ; 01ac4: s_and_b32 vcc_lo, s4, vcc_lo
    dd 0x84348209    ; 01ac8: s_lshl_b32 s52, s9, 2
    dd 0xd5010003, 0x000e0680    ; 01acc: v_cndmask_b32_e64 v3, 0, v3, s3
    dd 0xd5010002, 0x0009ff02, 0xff800000    ; 01ad4: v_cndmask_b32_e64 v2, v2, 0xff800000, s2
    dd 0xd5010008, 0x00061109    ; 01ae0: v_cndmask_b32_e64 v8, v9, v8, s1
    dd 0x8b51ff07, 0x00001c00    ; 01ae8: s_and_b32 s81, s7, 0x1c00
    dd 0xd44a0007, 0x020200ff, 0x000000ff    ; 01af0: v_cmp_eq_u32_e64 s7, 0xff, v0
    dd 0xd44a0008, 0x0202c080    ; 01afc: v_cmp_eq_u32_e64 s8, 0, v96
    dd 0x020c0480    ; 01b04: v_cndmask_b32_e32 v6, 0, v2, vcc_lo
    dd 0x7c8206c1    ; 01b08: v_cmp_lt_i32_e32 vcc_lo, -1, v3
    dd 0xd44a0009, 0x02029480    ; 01b0c: v_cmp_eq_u32_e64 s9, 0, v74
    dd 0xd44a000b, 0x0202bc80    ; 01b14: v_cmp_eq_u32_e64 s11, 0, v94
    dd 0xbf870254    ; 01b1c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0x28c80d08    ; 01b20: v_max_u32_e32 v100, v8, v6
    dd 0xd5010002, 0x01a9fec1, 0x80000000    ; 01b24: v_cndmask_b32_e64 v2, -1, 0x80000000, vcc_lo
    dd 0x38120e81    ; 01b30: v_or_b32_e32 v9, 1, v7
    dd 0x7c9ac480    ; 01b34: v_cmp_ne_u32_e32 vcc_lo, 0, v98
    dd 0x36c60aff, 0x7fffffff    ; 01b38: v_and_b32_e32 v99, 0x7fffffff, v5
    dd 0xcf252164, 0x02080102, 0x02140362    ; 01b40: v_dual_cndmask_b32 v98, v100, v8, s2 :: v_dual_bitop2_b32 v2, v2, v3 bitop3:0x14
    dd 0xbf870004    ; 01b4c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd44a0001, 0x0202120a    ; 01b50: v_cmp_eq_u32_e64 s1, s10, v9
    dd 0x02080880    ; 01b58: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c981205    ; 01b5c: v_cmp_gt_u32_e32 vcc_lo, s5, v9
    dd 0x38060e82    ; 01b60: v_or_b32_e32 v3, 2, v7
    dd 0xd44a0035, 0x02020c80    ; 01b64: v_cmp_eq_u32_e64 s53, 0, v6
    dd 0xd5010002, 0x0005ff02, 0xff800000    ; 01b6c: v_cndmask_b32_e64 v2, v2, 0xff800000, s1
    dd 0xd4410002, 0x020208c1    ; 01b78: v_cmp_lt_i32_e64 s2, -1, v4
    dd 0x8b6a6a04    ; 01b80: s_and_b32 vcc_lo, s4, vcc_lo
    dd 0x02100480    ; 01b84: v_cndmask_b32_e32 v8, 0, v2, vcc_lo
    dd 0x7c9ac680    ; 01b88: v_cmp_ne_u32_e32 vcc_lo, 0, v99
    dd 0xd5010064, 0x0009fec1, 0x80000000    ; 01b8c: v_cndmask_b32_e64 v100, -1, 0x80000000, s2
    dd 0xd44a0002, 0x0202060a    ; 01b98: v_cmp_eq_u32_e64 s2, s10, v3
    dd 0xbf870194    ; 01ba0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd44a0036, 0x02021080    ; 01ba4: v_cmp_eq_u32_e64 s54, 0, v8
    dd 0xcf252080, 0x6a050164, 0x02140463    ; 01bac: v_dual_cndmask_b32 v99, 0, v5, vcc_lo :: v_dual_bitop2_b32 v2, v100, v4 bitop3:0x14
    dd 0x28081162    ; 01bb8: v_max_u32_e32 v4, v98, v8
    dd 0x7c980605    ; 01bbc: v_cmp_gt_u32_e32 vcc_lo, s5, v3
    dd 0x380a0e83    ; 01bc0: v_or_b32_e32 v5, 3, v7
    dd 0xbf870004    ; 01bc4: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd4410003, 0x0202c6c1    ; 01bc8: v_cmp_lt_i32_e64 s3, -1, v99
    dd 0xd5010002, 0x0009ff02, 0xff800000    ; 01bd0: v_cndmask_b32_e64 v2, v2, 0xff800000, s2
    dd 0xd5010004, 0x0006c504    ; 01bdc: v_cndmask_b32_e64 v4, v4, v98, s1
    dd 0x8b6a6a04    ; 01be4: s_and_b32 vcc_lo, s4, vcc_lo
    dd 0xd44a0001, 0x02020a0a    ; 01be8: v_cmp_eq_u32_e64 s1, s10, v5
    dd 0xd5010064, 0x000dfec1, 0x80000000    ; 01bf0: v_cndmask_b32_e64 v100, -1, 0x80000000, s3
    dd 0x02040480    ; 01bfc: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c980a05    ; 01c00: v_cmp_gt_u32_e32 vcc_lo, s5, v5
    dd 0xd44a000a, 0x0202b080    ; 01c04: v_cmp_eq_u32_e64 s10, 0, v88
    dd 0xbf870214    ; 01c0c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x3ac4c764    ; 01c10: v_xor_b32_e32 v98, v100, v99
    dd 0x28c60504    ; 01c14: v_max_u32_e32 v99, v4, v2
    dd 0x4ad002b0    ; 01c18: v_add_nc_u32_e32 v104, 48, v1
    dd 0x8b6a6a04    ; 01c1c: s_and_b32 vcc_lo, s4, vcc_lo
    dd 0xbf068034    ; 01c20: s_cmp_eq_u32 s52, 0
    dd 0xd5010062, 0x0005ff62, 0xff800000    ; 01c24: v_cndmask_b32_e64 v98, v98, 0xff800000, s1
    dd 0xd5010063, 0x000a0963    ; 01c30: v_cndmask_b32_e64 v99, v99, v4, s2
    dd 0xd83c1410, 0x00676768    ; 01c38: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:16 offset1:20
    dd 0xd83c1c18, 0x00676768    ; 01c40: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:24 offset1:28
    dd 0xd83c2420, 0x00676768    ; 01c48: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:32 offset1:36
    dd 0xd83c2c28, 0x00676768    ; 01c50: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:40 offset1:44
    dd 0xbfc60000    ; 01c58: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01c5c: s_barrier_signal -1
    dd 0x0208c480    ; 01c60: v_cndmask_b32_e32 v4, 0, v98, vcc_lo
    dd 0x984f80c1    ; 01c64: s_cselect_b32 s79, -1, 0
    dd 0xbf088434    ; 01c68: s_cmp_gt_u32 s52, 4
    dd 0xd44a0037, 0x02020480    ; 01c6c: v_cmp_eq_u32_e64 s55, 0, v2
    dd 0x984e80c1    ; 01c74: s_cselect_b32 s78, -1, 0
    dd 0x28c40963    ; 01c78: v_max_u32_e32 v98, v99, v4
    dd 0xbf088834    ; 01c7c: s_cmp_gt_u32 s52, 8
    dd 0x984d80c1    ; 01c80: s_cselect_b32 s77, -1, 0
    dd 0xbf088c34    ; 01c84: s_cmp_gt_u32 s52, 12
    dd 0xbf870001    ; 01c88: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010062, 0x0006c762    ; 01c8c: v_cndmask_b32_e64 v98, v98, v99, s1
    dd 0x984c80c1    ; 01c94: s_cselect_b32 s76, -1, 0
    dd 0xbf089034    ; 01c98: s_cmp_gt_u32 s52, 16
    dd 0x36c6009f    ; 01c9c: v_and_b32_e32 v99, 31, v0
    dd 0x984b80c1    ; 01ca0: s_cselect_b32 s75, -1, 0
    dd 0xbf94ffff    ; 01ca4: s_barrier_wait 0xffff
    dd 0xd8200020, 0x00006267    ; 01ca8: ds_max_u32 v103, v98 offset:32
    dd 0xbfc60000    ; 01cb0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01cb4: s_barrier_signal -1
    dd 0xbf089434    ; 01cb8: s_cmp_gt_u32 s52, 20
    dd 0xd44a0038, 0x02020880    ; 01cbc: v_cmp_eq_u32_e64 s56, 0, v4
    dd 0x984a80c1    ; 01cc4: s_cselect_b32 s74, -1, 0
    dd 0xbf089834    ; 01cc8: s_cmp_gt_u32 s52, 24
    dd 0x984980c1    ; 01ccc: s_cselect_b32 s73, -1, 0
    dd 0xbf089c34    ; 01cd0: s_cmp_gt_u32 s52, 28
    dd 0x984880c1    ; 01cd4: s_cselect_b32 s72, -1, 0
    dd 0xbf08a034    ; 01cd8: s_cmp_gt_u32 s52, 32
    dd 0x984780c1    ; 01cdc: s_cselect_b32 s71, -1, 0
    dd 0xbf08a434    ; 01ce0: s_cmp_gt_u32 s52, 36
    dd 0x984680c1    ; 01ce4: s_cselect_b32 s70, -1, 0
    dd 0xbf94ffff    ; 01ce8: s_barrier_wait 0xffff
    dd 0xd8d80020, 0x62000067    ; 01cec: ds_load_b32 v98, v103 offset:32
    dd 0xbf08a834    ; 01cf4: s_cmp_gt_u32 s52, 40
    dd 0x984580c1    ; 01cf8: s_cselect_b32 s69, -1, 0
    dd 0xbf08ac34    ; 01cfc: s_cmp_gt_u32 s52, 44
    dd 0xd44a0034, 0x02022080    ; 01d00: v_cmp_eq_u32_e64 s52, 0, v16
    dd 0x983d80c1    ; 01d08: s_cselect_b32 s61, -1, 0
    dd 0xbfc60000    ; 01d0c: s_wait_dscnt 0x0
    dd 0x7ea00562    ; 01d10: v_readfirstlane_b32 s80, v98
    dd 0x4ac402ff, 0x0000007c    ; 01d14: v_add_nc_u32_e32 v98, 0x7c, v1
    dd 0xd44a0006, 0x0202c680    ; 01d1c: v_cmp_eq_u32_e64 s6, 0, v99
    dd 0xd44c0005, 0x0202c682    ; 01d24: v_cmp_gt_u32_e64 s5, 2, v99
    dd 0xd44c0004, 0x0202c684    ; 01d2c: v_cmp_gt_u32_e64 s4, 4, v99
    dd 0xd44c0003, 0x0202c688    ; 01d34: v_cmp_gt_u32_e64 s3, 8, v99
    dd 0xd44c0002, 0x0202c690    ; 01d3c: v_cmp_gt_u32_e64 s2, 16, v99
    dd 0xd44a0001, 0x0202c69f    ; 01d44: v_cmp_eq_u32_e64 s1, 31, v99
    dd 0x4ac602ff, 0x00000078    ; 01d4c: v_add_nc_u32_e32 v99, 0x78, v1
    dd 0x36cac4ff, 0x0000007c    ; 01d54: v_and_b32_e32 v101, 0x7c, v98
    dd 0xbeba00ff, 0x0000007c    ; 01d5c: s_mov_b32 s58, 0x7c
    dd 0xbf870199    ; 01d64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf212081, 0x0000003a, 0x62406969    ; 01d68: v_dual_mov_b32 v105, 1 :: v_dual_bitop2_b32 v98, s58, v105 bitop3:0x40
    dd 0x36c8c6ff, 0x0000007c    ; 01d74: v_and_b32_e32 v100, 0x7c, v99
    dd 0x36c6ccff, 0x0000007c    ; 01d7c: v_and_b32_e32 v99, 0x7c, v102
    dd 0xd6340566, 0x8bfd8101, 0x0000007c    ; 01d84: v_bitop3_b32 v102, v1, 64, 0x7c bitop3:0x6c
    dd 0xbfa00008    ; 01d90: s_branch 8
    dd 0xbf079852    ; 01d94: s_cmp_lg_u32 s82, 24
    dd 0x983a80c1    ; 01d98: s_cselect_b32 s58, -1, 0
    dd 0xbf870009    ; 01d9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b527e3a    ; 01da0: s_and_b32 s82, s58, exec_lo
    dd 0x98393980    ; 01da4: s_cselect_b32 s57, 0, s57
    dd 0xbed20098    ; 01da8: s_mov_b32 s82, 24
    dd 0x8b6a3a7e    ; 01dac: s_and_b32 vcc_lo, exec_lo, s58
    dd 0xbfa303c4    ; 01db0: s_cbranch_vccz 964
    dd 0x8b6a4f7e    ; 01db4: s_and_b32 vcc_lo, exec_lo, s79
    dd 0xbfa4003c    ; 01db8: s_cbranch_vccnz 60
    dd 0xd7013a6b, 0x0202c050    ; 01dbc: v_sub_co_u32 v107, s58, s80, v96
    dd 0xbf870091    ; 01dc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01dc8: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01dcc: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a08    ; 01dd4: s_or_b32 s83, s8, vcc_lo
    dd 0xbf870499    ; 01dd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01ddc: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01de0: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01de4: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01dec: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01df4: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02029450    ; 01df8: v_sub_co_u32 v107, s58, s80, v74
    dd 0xbf870091    ; 01e00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01e04: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01e08: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a09    ; 01e10: s_or_b32 s83, s9, vcc_lo
    dd 0xbf870499    ; 01e14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01e18: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01e1c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01e20: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01e28: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01e30: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202b050    ; 01e34: v_sub_co_u32 v107, s58, s80, v88
    dd 0xbf870091    ; 01e3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01e40: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01e44: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a0a    ; 01e4c: s_or_b32 s83, s10, vcc_lo
    dd 0xbf870499    ; 01e50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01e54: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01e58: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01e5c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01e64: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01e6c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202bc50    ; 01e70: v_sub_co_u32 v107, s58, s80, v94
    dd 0xbf870091    ; 01e78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01e7c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01e80: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a0b    ; 01e88: s_or_b32 s83, s11, vcc_lo
    dd 0xbf870499    ; 01e8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01e90: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01e94: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01e98: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01ea0: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01ea8: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 01eac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e4e    ; 01eb0: s_and_b32 s58, s78, exec_lo
    dd 0xbfa20015    ; 01eb4: s_cbranch_scc1 21
    dd 0x8b3a7e4d    ; 01eb8: s_and_b32 s58, s77, exec_lo
    dd 0xbfa20052    ; 01ebc: s_cbranch_scc1 82
    dd 0x8b3a7e4c    ; 01ec0: s_and_b32 s58, s76, exec_lo
    dd 0xbfa2008f    ; 01ec4: s_cbranch_scc1 143
    dd 0x8b3a7e4b    ; 01ec8: s_and_b32 s58, s75, exec_lo
    dd 0xbfa200cc    ; 01ecc: s_cbranch_scc1 204
    dd 0x8b3a7e4a    ; 01ed0: s_and_b32 s58, s74, exec_lo
    dd 0xbfa20109    ; 01ed4: s_cbranch_scc1 265
    dd 0x8b3a7e49    ; 01ed8: s_and_b32 s58, s73, exec_lo
    dd 0xbfa20146    ; 01edc: s_cbranch_scc1 326
    dd 0x8b3a7e48    ; 01ee0: s_and_b32 s58, s72, exec_lo
    dd 0xbfa20183    ; 01ee4: s_cbranch_scc1 387
    dd 0x8b3a7e47    ; 01ee8: s_and_b32 s58, s71, exec_lo
    dd 0xbfa201c0    ; 01eec: s_cbranch_scc1 448
    dd 0x8b3a7e46    ; 01ef0: s_and_b32 s58, s70, exec_lo
    dd 0xbfa201fd    ; 01ef4: s_cbranch_scc1 509
    dd 0x8b3a7e45    ; 01ef8: s_and_b32 s58, s69, exec_lo
    dd 0xbfa2023a    ; 01efc: s_cbranch_scc1 570
    dd 0x8b3a7e3d    ; 01f00: s_and_b32 s58, s61, exec_lo
    dd 0xbfa20277    ; 01f04: s_cbranch_scc1 631
    dd 0xbfa002b2    ; 01f08: s_branch 690
    dd 0xd7013a6b, 0x0202a850    ; 01f0c: v_sub_co_u32 v107, s58, s80, v84
    dd 0xbf870091    ; 01f14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01f18: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01f1c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a0c    ; 01f24: s_or_b32 s83, s12, vcc_lo
    dd 0xbf870499    ; 01f28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01f2c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01f30: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01f34: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01f3c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01f44: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202b450    ; 01f48: v_sub_co_u32 v107, s58, s80, v90
    dd 0xbf870091    ; 01f50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01f54: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01f58: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a0d    ; 01f60: s_or_b32 s83, s13, vcc_lo
    dd 0xbf870499    ; 01f64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01f68: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01f6c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01f70: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01f78: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01f80: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202ac50    ; 01f84: v_sub_co_u32 v107, s58, s80, v86
    dd 0xbf870091    ; 01f8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01f90: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01f94: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a0e    ; 01f9c: s_or_b32 s83, s14, vcc_lo
    dd 0xbf870499    ; 01fa0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01fa4: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01fa8: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01fac: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01fb4: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01fbc: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202b850    ; 01fc0: v_sub_co_u32 v107, s58, s80, v92
    dd 0xbf870091    ; 01fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 01fcc: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 01fd0: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a0f    ; 01fd8: s_or_b32 s83, s15, vcc_lo
    dd 0xbf870499    ; 01fdc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 01fe0: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 01fe4: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 01fe8: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 01ff0: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 01ff8: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 01ffc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e4d    ; 02000: s_and_b32 s58, s77, exec_lo
    dd 0xbfa1ffae    ; 02004: s_cbranch_scc0 65454
    dd 0xd7013a6b, 0x02029850    ; 02008: v_sub_co_u32 v107, s58, s80, v76
    dd 0xbf870091    ; 02010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02014: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02018: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a10    ; 02020: s_or_b32 s83, s16, vcc_lo
    dd 0xbf870499    ; 02024: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02028: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0202c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02030: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02038: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02040: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202a050    ; 02044: v_sub_co_u32 v107, s58, s80, v80
    dd 0xbf870091    ; 0204c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02050: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02054: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a11    ; 0205c: s_or_b32 s83, s17, vcc_lo
    dd 0xbf870499    ; 02060: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02064: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02068: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0206c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02074: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0207c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02029c50    ; 02080: v_sub_co_u32 v107, s58, s80, v78
    dd 0xbf870091    ; 02088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0208c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02090: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a12    ; 02098: s_or_b32 s83, s18, vcc_lo
    dd 0xbf870499    ; 0209c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 020a0: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 020a4: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 020a8: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 020b0: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 020b8: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x0202a450    ; 020bc: v_sub_co_u32 v107, s58, s80, v82
    dd 0xbf870091    ; 020c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 020c8: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 020cc: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a13    ; 020d4: s_or_b32 s83, s19, vcc_lo
    dd 0xbf870499    ; 020d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 020dc: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 020e0: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 020e4: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 020ec: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 020f4: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 020f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e4c    ; 020fc: s_and_b32 s58, s76, exec_lo
    dd 0xbfa1ff71    ; 02100: s_cbranch_scc0 65393
    dd 0xd7013a6b, 0x02028450    ; 02104: v_sub_co_u32 v107, s58, s80, v66
    dd 0xbf870091    ; 0210c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02110: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02114: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a14    ; 0211c: s_or_b32 s83, s20, vcc_lo
    dd 0xbf870499    ; 02120: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02124: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02128: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0212c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02134: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0213c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02028c50    ; 02140: v_sub_co_u32 v107, s58, s80, v70
    dd 0xbf870091    ; 02148: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0214c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02150: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a15    ; 02158: s_or_b32 s83, s21, vcc_lo
    dd 0xbf870499    ; 0215c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02160: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02164: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02168: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02170: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02178: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02028850    ; 0217c: v_sub_co_u32 v107, s58, s80, v68
    dd 0xbf870091    ; 02184: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02188: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 0218c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a16    ; 02194: s_or_b32 s83, s22, vcc_lo
    dd 0xbf870499    ; 02198: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0219c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 021a0: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 021a4: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 021ac: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 021b4: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02029050    ; 021b8: v_sub_co_u32 v107, s58, s80, v72
    dd 0xbf870091    ; 021c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 021c4: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 021c8: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a17    ; 021d0: s_or_b32 s83, s23, vcc_lo
    dd 0xbf870499    ; 021d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 021d8: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 021dc: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 021e0: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 021e8: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 021f0: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 021f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e4b    ; 021f8: s_and_b32 s58, s75, exec_lo
    dd 0xbfa1ff34    ; 021fc: s_cbranch_scc0 65332
    dd 0xd7013a6b, 0x02027050    ; 02200: v_sub_co_u32 v107, s58, s80, v56
    dd 0xbf870091    ; 02208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0220c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02210: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a18    ; 02218: s_or_b32 s83, s24, vcc_lo
    dd 0xbf870499    ; 0221c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02220: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02224: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02228: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02230: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02238: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02027c50    ; 0223c: v_sub_co_u32 v107, s58, s80, v62
    dd 0xbf870091    ; 02244: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02248: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 0224c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a19    ; 02254: s_or_b32 s83, s25, vcc_lo
    dd 0xbf870499    ; 02258: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0225c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02260: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02264: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 0226c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02274: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02027450    ; 02278: v_sub_co_u32 v107, s58, s80, v58
    dd 0xbf870091    ; 02280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02284: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02288: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a1a    ; 02290: s_or_b32 s83, s26, vcc_lo
    dd 0xbf870499    ; 02294: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02298: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0229c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 022a0: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 022a8: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 022b0: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02028050    ; 022b4: v_sub_co_u32 v107, s58, s80, v64
    dd 0xbf870091    ; 022bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 022c0: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 022c4: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a1b    ; 022cc: s_or_b32 s83, s27, vcc_lo
    dd 0xbf870499    ; 022d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 022d4: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 022d8: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 022dc: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 022e4: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 022ec: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 022f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e4a    ; 022f4: s_and_b32 s58, s74, exec_lo
    dd 0xbfa1fef7    ; 022f8: s_cbranch_scc0 65271
    dd 0xd7013a6b, 0x02026450    ; 022fc: v_sub_co_u32 v107, s58, s80, v50
    dd 0xbf870091    ; 02304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02308: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 0230c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a1c    ; 02314: s_or_b32 s83, s28, vcc_lo
    dd 0xbf870499    ; 02318: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0231c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02320: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02324: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 0232c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02334: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02026c50    ; 02338: v_sub_co_u32 v107, s58, s80, v54
    dd 0xbf870091    ; 02340: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02344: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02348: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a1d    ; 02350: s_or_b32 s83, s29, vcc_lo
    dd 0xbf870499    ; 02354: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02358: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0235c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02360: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02368: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02370: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02026850    ; 02374: v_sub_co_u32 v107, s58, s80, v52
    dd 0xbf870091    ; 0237c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02380: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02384: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a1e    ; 0238c: s_or_b32 s83, s30, vcc_lo
    dd 0xbf870499    ; 02390: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02394: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02398: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0239c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 023a4: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 023ac: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02027850    ; 023b0: v_sub_co_u32 v107, s58, s80, v60
    dd 0xbf870091    ; 023b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 023bc: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 023c0: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a1f    ; 023c8: s_or_b32 s83, s31, vcc_lo
    dd 0xbf870499    ; 023cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 023d0: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 023d4: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 023d8: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 023e0: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 023e8: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 023ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e49    ; 023f0: s_and_b32 s58, s73, exec_lo
    dd 0xbfa1feba    ; 023f4: s_cbranch_scc0 65210
    dd 0xd7013a6b, 0x02025450    ; 023f8: v_sub_co_u32 v107, s58, s80, v42
    dd 0xbf870091    ; 02400: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02404: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02408: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a21    ; 02410: s_or_b32 s83, s33, vcc_lo
    dd 0xbf870499    ; 02414: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02418: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0241c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02420: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02428: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02430: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02025c50    ; 02434: v_sub_co_u32 v107, s58, s80, v46
    dd 0xbf870091    ; 0243c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02440: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02444: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a22    ; 0244c: s_or_b32 s83, s34, vcc_lo
    dd 0xbf870499    ; 02450: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02454: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02458: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0245c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02464: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0246c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02025850    ; 02470: v_sub_co_u32 v107, s58, s80, v44
    dd 0xbf870091    ; 02478: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0247c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02480: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a23    ; 02488: s_or_b32 s83, s35, vcc_lo
    dd 0xbf870499    ; 0248c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02490: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02494: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02498: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 024a0: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 024a8: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02026050    ; 024ac: v_sub_co_u32 v107, s58, s80, v48
    dd 0xbf870091    ; 024b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 024b8: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 024bc: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a24    ; 024c4: s_or_b32 s83, s36, vcc_lo
    dd 0xbf870499    ; 024c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 024cc: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 024d0: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 024d4: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 024dc: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 024e4: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 024e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e48    ; 024ec: s_and_b32 s58, s72, exec_lo
    dd 0xbfa1fe7d    ; 024f0: s_cbranch_scc0 65149
    dd 0xd7013a6b, 0x02024450    ; 024f4: v_sub_co_u32 v107, s58, s80, v34
    dd 0xbf870091    ; 024fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02500: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02504: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a25    ; 0250c: s_or_b32 s83, s37, vcc_lo
    dd 0xbf870499    ; 02510: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02514: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02518: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0251c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02524: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0252c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02024c50    ; 02530: v_sub_co_u32 v107, s58, s80, v38
    dd 0xbf870091    ; 02538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0253c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02540: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a26    ; 02548: s_or_b32 s83, s38, vcc_lo
    dd 0xbf870499    ; 0254c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02550: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02554: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02558: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02560: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02568: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02024850    ; 0256c: v_sub_co_u32 v107, s58, s80, v36
    dd 0xbf870091    ; 02574: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02578: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 0257c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a27    ; 02584: s_or_b32 s83, s39, vcc_lo
    dd 0xbf870499    ; 02588: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0258c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02590: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02594: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 0259c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 025a4: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02025050    ; 025a8: v_sub_co_u32 v107, s58, s80, v40
    dd 0xbf870091    ; 025b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 025b4: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 025b8: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a28    ; 025c0: s_or_b32 s83, s40, vcc_lo
    dd 0xbf870499    ; 025c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 025c8: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 025cc: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 025d0: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 025d8: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 025e0: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 025e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e47    ; 025e8: s_and_b32 s58, s71, exec_lo
    dd 0xbfa1fe40    ; 025ec: s_cbranch_scc0 65088
    dd 0xd7013a6b, 0x02023450    ; 025f0: v_sub_co_u32 v107, s58, s80, v26
    dd 0xbf870091    ; 025f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 025fc: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02600: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a29    ; 02608: s_or_b32 s83, s41, vcc_lo
    dd 0xbf870499    ; 0260c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02610: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02614: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02618: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02620: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02628: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02023c50    ; 0262c: v_sub_co_u32 v107, s58, s80, v30
    dd 0xbf870091    ; 02634: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02638: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 0263c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a2a    ; 02644: s_or_b32 s83, s42, vcc_lo
    dd 0xbf870499    ; 02648: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0264c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02650: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02654: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 0265c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02664: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02023850    ; 02668: v_sub_co_u32 v107, s58, s80, v28
    dd 0xbf870091    ; 02670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02674: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02678: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a2b    ; 02680: s_or_b32 s83, s43, vcc_lo
    dd 0xbf870499    ; 02684: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02688: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0268c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02690: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02698: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 026a0: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02024050    ; 026a4: v_sub_co_u32 v107, s58, s80, v32
    dd 0xbf870091    ; 026ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 026b0: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 026b4: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a2c    ; 026bc: s_or_b32 s83, s44, vcc_lo
    dd 0xbf870499    ; 026c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 026c4: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 026c8: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 026cc: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 026d4: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 026dc: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 026e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e46    ; 026e4: s_and_b32 s58, s70, exec_lo
    dd 0xbfa1fe03    ; 026e8: s_cbranch_scc0 65027
    dd 0xd7013a6b, 0x02022450    ; 026ec: v_sub_co_u32 v107, s58, s80, v18
    dd 0xbf870091    ; 026f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 026f8: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 026fc: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a2d    ; 02704: s_or_b32 s83, s45, vcc_lo
    dd 0xbf870499    ; 02708: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0270c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02710: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02714: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 0271c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02724: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02022c50    ; 02728: v_sub_co_u32 v107, s58, s80, v22
    dd 0xbf870091    ; 02730: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02734: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02738: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a2e    ; 02740: s_or_b32 s83, s46, vcc_lo
    dd 0xbf870499    ; 02744: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02748: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0274c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02750: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02758: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02760: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02022850    ; 02764: v_sub_co_u32 v107, s58, s80, v20
    dd 0xbf870091    ; 0276c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02770: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02774: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a2f    ; 0277c: s_or_b32 s83, s47, vcc_lo
    dd 0xbf870499    ; 02780: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02784: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02788: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0278c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02794: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0279c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02023050    ; 027a0: v_sub_co_u32 v107, s58, s80, v24
    dd 0xbf870091    ; 027a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 027ac: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 027b0: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a30    ; 027b8: s_or_b32 s83, s48, vcc_lo
    dd 0xbf870499    ; 027bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 027c0: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 027c4: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 027c8: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 027d0: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 027d8: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 027dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e45    ; 027e0: s_and_b32 s58, s69, exec_lo
    dd 0xbfa1fdc6    ; 027e4: s_cbranch_scc0 64966
    dd 0xd7013a6b, 0x02021450    ; 027e8: v_sub_co_u32 v107, s58, s80, v10
    dd 0xbf870091    ; 027f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 027f4: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 027f8: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a31    ; 02800: s_or_b32 s83, s49, vcc_lo
    dd 0xbf870499    ; 02804: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02808: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 0280c: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02810: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02818: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02820: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02021c50    ; 02824: v_sub_co_u32 v107, s58, s80, v14
    dd 0xbf870091    ; 0282c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02830: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02834: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a32    ; 0283c: s_or_b32 s83, s50, vcc_lo
    dd 0xbf870499    ; 02840: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02844: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02848: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0284c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02854: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0285c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02021850    ; 02860: v_sub_co_u32 v107, s58, s80, v12
    dd 0xbf870091    ; 02868: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0286c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02870: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a33    ; 02878: s_or_b32 s83, s51, vcc_lo
    dd 0xbf870499    ; 0287c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02880: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02884: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02888: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02890: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02898: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02022050    ; 0289c: v_sub_co_u32 v107, s58, s80, v16
    dd 0xbf870091    ; 028a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 028a8: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 028ac: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a34    ; 028b4: s_or_b32 s83, s52, vcc_lo
    dd 0xbf870499    ; 028b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 028bc: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 028c0: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 028c4: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 028cc: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 028d4: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbf870009    ; 028d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b3a7e3d    ; 028dc: s_and_b32 s58, s61, exec_lo
    dd 0xbfa1003c    ; 028e0: s_cbranch_scc0 60
    dd 0xd7013a6b, 0x02020c50    ; 028e4: v_sub_co_u32 v107, s58, s80, v6
    dd 0xbf870091    ; 028ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 028f0: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 028f4: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a35    ; 028fc: s_or_b32 s83, s53, vcc_lo
    dd 0xbf870499    ; 02900: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02904: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02908: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 0290c: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02914: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 0291c: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02021050    ; 02920: v_sub_co_u32 v107, s58, s80, v8
    dd 0xbf870091    ; 02928: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 0292c: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 02930: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a36    ; 02938: s_or_b32 s83, s54, vcc_lo
    dd 0xbf870499    ; 0293c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 02940: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02944: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02948: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 02950: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02958: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02020450    ; 0295c: v_sub_co_u32 v107, s58, s80, v2
    dd 0xbf870091    ; 02964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 02968: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 0296c: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a37    ; 02974: s_or_b32 s83, s55, vcc_lo
    dd 0xbf870499    ; 02978: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 0297c: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 02980: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 02984: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 0298c: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 02994: s_or_b32 exec_lo, exec_lo, s58
    dd 0xd7013a6b, 0x02020850    ; 02998: v_sub_co_u32 v107, s58, s80, v4
    dd 0xbf870091    ; 029a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32d6d652    ; 029a4: v_lshrrev_b32_e32 v107, s82, v107
    dd 0x7c92d6ff, 0x000000ff    ; 029a8: v_cmp_lt_u32_e32 vcc_lo, 0xff, v107
    dd 0x8c536a38    ; 029b0: s_or_b32 s83, s56, vcc_lo
    dd 0xbf870499    ; 029b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f533a53    ; 029b8: s_nor_b32 s83, s83, s58
    dd 0xbeba2053    ; 029bc: s_and_saveexec_b32 s58, s83
    dd 0xd646006b, 0x0145056b    ; 029c0: v_lshl_add_u32 v107, v107, 2, s81
    dd 0xd8001030, 0x0000696b    ; 029c8: ds_add_u32 v107, v105 offset:4144
    dd 0x8c7e3a7e    ; 029d0: s_or_b32 exec_lo, exec_lo, s58
    dd 0xbfc60000    ; 029d4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 029d8: s_barrier_signal -1
    dd 0x7e740500    ; 029dc: v_readfirstlane_b32 s58, v0
    dd 0x8553853a    ; 029e0: s_lshr_b32 s83, s58, 5
    dd 0xbf94ffff    ; 029e4: s_barrier_wait 0xffff
    dd 0xd8e01410, 0x6c000068    ; 029e8: ds_load_2addr_stride64_b32 v[108:109], v104 offset0:16 offset1:20
    dd 0xd8e01c18, 0x6e000068    ; 029f0: ds_load_2addr_stride64_b32 v[110:111], v104 offset0:24 offset1:28
    dd 0xd8e02420, 0x70000068    ; 029f8: ds_load_2addr_stride64_b32 v[112:113], v104 offset0:32 offset1:36
    dd 0xd8e02c28, 0x72000068    ; 02a00: ds_load_2addr_stride64_b32 v[114:115], v104 offset0:40 offset1:44
    dd 0xd83c1410, 0x00676768    ; 02a08: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:16 offset1:20
    dd 0xd83c1c18, 0x00676768    ; 02a10: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:24 offset1:28
    dd 0xd83c2420, 0x00676768    ; 02a18: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:32 offset1:36
    dd 0xd83c2c28, 0x00676768    ; 02a20: ds_store_2addr_stride64_b32 v104, v103, v103 offset0:40 offset1:44
    dd 0xbfc60007    ; 02a28: s_wait_dscnt 0x7
    dd 0x4ad6d96d    ; 02a2c: v_add_nc_u32_e32 v107, v109, v108
    dd 0xbfc60006    ; 02a30: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 02a34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd655006b, 0x05bed76e    ; 02a38: v_add3_u32 v107, v110, v107, v111
    dd 0xbfc60005    ; 02a40: s_wait_dscnt 0x5
    dd 0xd655006b, 0x05c6d770    ; 02a44: v_add3_u32 v107, v112, v107, v113
    dd 0xbfc60004    ; 02a4c: s_wait_dscnt 0x4
    dd 0xbf8700c1    ; 02a50: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd655006b, 0x05ced772    ; 02a54: v_add3_u32 v107, v114, v107, v115
    dd 0xdacc0000, 0x6c006b65    ; 02a5c: ds_bpermute_b32 v108, v101, v107
    dd 0xbfc60000    ; 02a64: s_wait_dscnt 0x0
    dd 0xd501006c, 0x0019016c    ; 02a68: v_cndmask_b32_e64 v108, v108, 0, s6
    dd 0x4ad8d76c    ; 02a70: v_add_nc_u32_e32 v108, v108, v107
    dd 0xdacc0000, 0x6d006c64    ; 02a74: ds_bpermute_b32 v109, v100, v108
    dd 0xbfc60000    ; 02a7c: s_wait_dscnt 0x0
    dd 0xd501006d, 0x0015016d    ; 02a80: v_cndmask_b32_e64 v109, v109, 0, s5
    dd 0xbf8700c1    ; 02a88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4ad8d96d    ; 02a8c: v_add_nc_u32_e32 v108, v109, v108
    dd 0xdacc0000, 0x6d006c63    ; 02a90: ds_bpermute_b32 v109, v99, v108
    dd 0xbfc60000    ; 02a98: s_wait_dscnt 0x0
    dd 0xd501006d, 0x0011016d    ; 02a9c: v_cndmask_b32_e64 v109, v109, 0, s4
    dd 0x4ad8d96d    ; 02aa4: v_add_nc_u32_e32 v108, v109, v108
    dd 0xdacc0000, 0x6d006c62    ; 02aa8: ds_bpermute_b32 v109, v98, v108
    dd 0xbfc60000    ; 02ab0: s_wait_dscnt 0x0
    dd 0xd501006d, 0x000d016d    ; 02ab4: v_cndmask_b32_e64 v109, v109, 0, s3
    dd 0xbf8700c1    ; 02abc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4ad8d96d    ; 02ac0: v_add_nc_u32_e32 v108, v109, v108
    dd 0xdacc0000, 0x6d006c66    ; 02ac4: ds_bpermute_b32 v109, v102, v108
    dd 0xbfc60000    ; 02acc: s_wait_dscnt 0x0
    dd 0xd501006d, 0x0009016d    ; 02ad0: v_cndmask_b32_e64 v109, v109, 0, s2
    dd 0x4ad8d96d    ; 02ad8: v_add_nc_u32_e32 v108, v109, v108
    dd 0xbed42001    ; 02adc: s_and_saveexec_b32 s84, s1
    dd 0x84558253    ; 02ae0: s_lshl_b32 s85, s83, 2
    dd 0xbf870009    ; 02ae4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7eda0255    ; 02ae8: v_mov_b32_e32 v109, s85
    dd 0xd8340000, 0x00006c6d    ; 02aec: ds_store_b32 v109, v108
    dd 0x8c7e547e    ; 02af4: s_or_b32 exec_lo, exec_lo, s84
    dd 0xbfc60000    ; 02af8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02afc: s_barrier_signal -1
    dd 0xbf078053    ; 02b00: s_cmp_lg_u32 s83, 0
    dd 0x986a80c1    ; 02b04: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf3a    ; 02b08: s_cmp_gt_u32 s58, 63
    dd 0xbf94ffff    ; 02b0c: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x6e000067    ; 02b10: ds_load_b128 v[110:113], v103
    dd 0xdbf80010, 0x72000067    ; 02b18: ds_load_b96 v[114:116], v103 offset:16
    dd 0xbfc60001    ; 02b20: s_wait_dscnt 0x1
    dd 0x02dadc80    ; 02b24: v_cndmask_b32_e32 v109, 0, v110, vcc_lo
    dd 0x986a80c1    ; 02b28: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff3a, 0x0000005f    ; 02b2c: s_cmp_gt_u32 s58, 0x5f
    dd 0x02dcde80    ; 02b34: v_cndmask_b32_e32 v110, 0, v111, vcc_lo
    dd 0x986a80c1    ; 02b38: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff3a, 0x0000007f    ; 02b3c: s_cmp_gt_u32 s58, 0x7f
    dd 0x02dee080    ; 02b44: v_cndmask_b32_e32 v111, 0, v112, vcc_lo
    dd 0x986a80c1    ; 02b48: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4adadb6e    ; 02b4c: v_add_nc_u32_e32 v109, v110, v109
    dd 0x02dce280    ; 02b50: v_cndmask_b32_e32 v110, 0, v113, vcc_lo
    dd 0xbf08ff3a, 0x0000009f    ; 02b54: s_cmp_gt_u32 s58, 0x9f
    dd 0x986a80c1    ; 02b5c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 02b60: s_wait_dscnt 0x0
    dd 0xcf40916d, 0x006f0080, 0x6f6a726d    ; 02b64: v_dual_add_nc_u32 v109, v109, v111 :: v_dual_cndmask_b32 v111, 0, v114, vcc_lo
    dd 0xbf08ff3a, 0x000000bf    ; 02b70: s_cmp_gt_u32 s58, 0xbf
    dd 0x986a80c1    ; 02b78: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 02b7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca60e680, 0x6e6cdd6d    ; 02b80: v_dual_cndmask_b32 v110, 0, v115 :: v_dual_add_nc_u32 v109, v109, v110
    dd 0xbf08ff3a, 0x000000df    ; 02b88: s_cmp_gt_u32 s58, 0xdf
    dd 0x986a80c1    ; 02b90: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 02b94: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf40916d, 0x006f0080, 0x6f6a746d    ; 02b98: v_dual_add_nc_u32 v109, v109, v111 :: v_dual_cndmask_b32 v111, 0, v116, vcc_lo
    dd 0xbf870091    ; 02ba4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4adadd6d    ; 02ba8: v_add_nc_u32_e32 v109, v109, v110
    dd 0xd655006c, 0x05b2df6d    ; 02bac: v_add3_u32 v108, v109, v111, v108
    dd 0xbf870091    ; 02bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4cd8d76c    ; 02bb8: v_sub_nc_u32_e32 v108, v108, v107
    dd 0x4ad8d839    ; 02bbc: v_add_nc_u32_e32 v108, s57, v108
    dd 0xbf870121    ; 02bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4ad6d76c    ; 02bc4: v_add_nc_u32_e32 v107, v108, v107
    dd 0x7c98d83f    ; 02bc8: v_cmp_gt_u32_e32 vcc_lo, s63, v108
    dd 0xd44b0039, 0x0202d63f    ; 02bcc: v_cmp_le_u32_e64 s57, s63, v107
    dd 0xd44c003a, 0x0202d63f    ; 02bd4: v_cmp_gt_u32_e64 s58, s63, v107
    dd 0x8b53396a    ; 02bdc: s_and_b32 s83, vcc_lo, s57
    dd 0x8c396a3a    ; 02be0: s_or_b32 s57, s58, vcc_lo
    dd 0xbeba2053    ; 02be4: s_and_saveexec_b32 s58, s83
    dd 0xbfa50008    ; 02be8: s_cbranch_execz 8
    dd 0x7c98d63c    ; 02bec: v_cmp_gt_u32_e32 vcc_lo, s60, v107
    dd 0x91397e39    ; 02bf0: s_and_not1_b32 s57, s57, exec_lo
    dd 0xd5207c6b, 0x01aa0080    ; 02bf4: v_add_co_ci_u32_e64 v107, null, 0, v0, vcc_lo
    dd 0xd834002c, 0x00006c67    ; 02bfc: ds_store_b32 v103, v108 offset:44
    dd 0xd8380a09, 0x00006b67    ; 02c04: ds_store_2addr_b32 v103, v107, v0 offset0:9 offset1:10
    dd 0x8c7e3a7e    ; 02c0c: s_or_b32 exec_lo, exec_lo, s58
    dd 0x8b3a3907    ; 02c10: s_and_b32 s58, s7, s57
    dd 0xbf870009    ; 02c14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbeb9203a    ; 02c18: s_and_saveexec_b32 s57, s58
    dd 0xd8340024, 0x00006a67    ; 02c1c: ds_store_b32 v103, v106 offset:36
    dd 0x8c7e397e    ; 02c24: s_or_b32 exec_lo, exec_lo, s57
    dd 0xbfc60000    ; 02c28: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02c2c: s_barrier_signal -1
    dd 0xbf94ffff    ; 02c30: s_barrier_wait 0xffff
    dd 0xd8dc0a09, 0x6c000067    ; 02c34: ds_load_2addr_b32 v[108:109], v103 offset0:9 offset1:10
    dd 0xd8d8002c, 0x6b000067    ; 02c3c: ds_load_b32 v107, v103 offset:44
    dd 0xbfc60001    ; 02c44: s_wait_dscnt 0x1
    dd 0x7e74056c    ; 02c48: v_readfirstlane_b32 s58, v108
    dd 0x7ea6056d    ; 02c4c: v_readfirstlane_b32 s83, v109
    dd 0xbfc60000    ; 02c50: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02c54: s_barrier_signal -1
    dd 0x7e72056b    ; 02c58: v_readfirstlane_b32 s57, v107
    dd 0xbf07c13a    ; 02c5c: s_cmp_lg_u32 s58, -1
    dd 0xbf94ffff    ; 02c60: s_barrier_wait 0xffff
    dd 0xbfa1fc4b    ; 02c64: s_cbranch_scc0 64587
    dd 0xbf06533a    ; 02c68: s_cmp_eq_u32 s58, s83
    dd 0x985380c1    ; 02c6c: s_cselect_b32 s83, -1, 0
    dd 0xbf088752    ; 02c70: s_cmp_gt_u32 s82, 7
    dd 0x985480c1    ; 02c74: s_cselect_b32 s84, -1, 0
    dd 0xbf870499    ; 02c78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b535453    ; 02c7c: s_and_b32 s83, s83, s84
    dd 0x8b537e53    ; 02c80: s_and_b32 s83, s83, exec_lo
    dd 0xbfa10005    ; 02c84: s_cbranch_scc0 5
    dd 0x843a523a    ; 02c88: s_lshl_b32 s58, s58, s82
    dd 0x8152c852    ; 02c8c: s_add_co_i32 s82, s82, -8
    dd 0x81d03a50    ; 02c90: s_sub_co_i32 s80, s80, s58
    dd 0xbeba00c1    ; 02c94: s_mov_b32 s58, -1
    dd 0xbfa0fc44    ; 02c98: s_branch 64580
    dd 0x843b523a    ; 02c9c: s_lshl_b32 s59, s58, s82
    dd 0x81548150    ; 02ca0: s_add_co_i32 s84, s80, 1
    dd 0x813bc13b    ; 02ca4: s_add_co_i32 s59, s59, -1
    dd 0xbf870499    ; 02ca8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8ad33b50    ; 02cac: s_max_u32 s83, s80, s59
    dd 0x81bb3b53    ; 02cb0: s_sub_co_i32 s59, s83, s59
    dd 0xbf06803a    ; 02cb4: s_cmp_eq_u32 s58, 0
    dd 0xbeba0080    ; 02cb8: s_mov_b32 s58, 0
    dd 0x983b3b54    ; 02cbc: s_cselect_b32 s59, s84, s59
    dd 0xbfa0fc3a    ; 02cc0: s_branch 64570
    dd 0x8a87813b    ; 02cc4: s_max_u32 s7, s59, 1
    dd 0xd658006a, 0x02010080    ; 02cc8: v_or3_b32 v106, 0, 0, 0
    dd 0x7c96c007    ; 02cd0: v_cmp_le_u32_e32 vcc_lo, s7, v96
    dd 0xd5010067, 0x01a90280    ; 02cd4: v_cndmask_b32_e64 v103, 0, 1, vcc_lo
    dd 0x7c989407    ; 02cdc: v_cmp_gt_u32_e32 vcc_lo, s7, v74
    dd 0xd5010068, 0x01a90082    ; 02ce0: v_cndmask_b32_e64 v104, 2, 0, vcc_lo
    dd 0x7c98b007    ; 02ce8: v_cmp_gt_u32_e32 vcc_lo, s7, v88
    dd 0xbf870152    ; 02cec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0x38cecf68    ; 02cf0: v_or_b32_e32 v103, v104, v103
    dd 0xd5010069, 0x01a90084    ; 02cf4: v_cndmask_b32_e64 v105, 4, 0, vcc_lo
    dd 0x7c98bc07    ; 02cfc: v_cmp_gt_u32_e32 vcc_lo, s7, v94
    dd 0xd5010068, 0x01a90088    ; 02d00: v_cndmask_b32_e64 v104, 8, 0, vcc_lo
    dd 0x7c98a807    ; 02d08: v_cmp_gt_u32_e32 vcc_lo, s7, v84
    dd 0xd6580067, 0x05a2cf69    ; 02d0c: v_or3_b32 v103, v105, v103, v104
    dd 0xd501006b, 0x01a90090    ; 02d14: v_cndmask_b32_e64 v107, 16, 0, vcc_lo
    dd 0x7c98b407    ; 02d1c: v_cmp_gt_u32_e32 vcc_lo, s7, v90
    dd 0xd6580068, 0x0202d480    ; 02d20: v_or3_b32 v104, 0, v106, 0
    dd 0xd501006c, 0x01a900a0    ; 02d28: v_cndmask_b32_e64 v108, 32, 0, vcc_lo
    dd 0x7c98ac07    ; 02d30: v_cmp_gt_u32_e32 vcc_lo, s7, v86
    dd 0xbf870193    ; 02d34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02d38: v_or3_b32 v104, 0, v104, 0
    dd 0xd6580067, 0x05b2cf6b    ; 02d40: v_or3_b32 v103, v107, v103, v108
    dd 0xd5010069, 0x01a900c0    ; 02d48: v_cndmask_b32_e64 v105, 64, 0, vcc_lo
    dd 0x7c98b807    ; 02d50: v_cmp_gt_u32_e32 vcc_lo, s7, v92
    dd 0xbf8701b4    ; 02d54: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02d58: v_or3_b32 v104, 0, v104, 0
    dd 0xd501006a, 0x01a900ff, 0x00000080    ; 02d60: v_cndmask_b32_e64 v106, 0x80, 0, vcc_lo
    dd 0x7c989807    ; 02d6c: v_cmp_gt_u32_e32 vcc_lo, s7, v76
    dd 0xd6580068, 0x0202d080    ; 02d70: v_or3_b32 v104, 0, v104, 0
    dd 0xbf870233    ; 02d78: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd6580067, 0x05aacf69    ; 02d7c: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00000100    ; 02d84: v_cndmask_b32_e64 v105, 0x100, 0, vcc_lo
    dd 0x7c98a007    ; 02d90: v_cmp_gt_u32_e32 vcc_lo, s7, v80
    dd 0xd6580068, 0x0202d080    ; 02d94: v_or3_b32 v104, 0, v104, 0
    dd 0xd501006a, 0x01a900ff, 0x00000200    ; 02d9c: v_cndmask_b32_e64 v106, 0x200, 0, vcc_lo
    dd 0x7c989c07    ; 02da8: v_cmp_gt_u32_e32 vcc_lo, s7, v78
    dd 0xbf870193    ; 02dac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02db0: v_or3_b32 v104, 0, v104, 0
    dd 0xd6580067, 0x05aacf69    ; 02db8: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00000400    ; 02dc0: v_cndmask_b32_e64 v105, 0x400, 0, vcc_lo
    dd 0x7c98a407    ; 02dcc: v_cmp_gt_u32_e32 vcc_lo, s7, v82
    dd 0xbf8701b4    ; 02dd0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02dd4: v_or3_b32 v104, 0, v104, 0
    dd 0xd501006a, 0x01a900ff, 0x00000800    ; 02ddc: v_cndmask_b32_e64 v106, 0x800, 0, vcc_lo
    dd 0x7c988407    ; 02de8: v_cmp_gt_u32_e32 vcc_lo, s7, v66
    dd 0xd6580068, 0x0202d080    ; 02dec: v_or3_b32 v104, 0, v104, 0
    dd 0xbf870233    ; 02df4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd6580067, 0x05aacf69    ; 02df8: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00001000    ; 02e00: v_cndmask_b32_e64 v105, 0x1000, 0, vcc_lo
    dd 0x7c988c07    ; 02e0c: v_cmp_gt_u32_e32 vcc_lo, s7, v70
    dd 0xd6580068, 0x0202d080    ; 02e10: v_or3_b32 v104, 0, v104, 0
    dd 0xd501006a, 0x01a900ff, 0x00002000    ; 02e18: v_cndmask_b32_e64 v106, 0x2000, 0, vcc_lo
    dd 0x7c988807    ; 02e24: v_cmp_gt_u32_e32 vcc_lo, s7, v68
    dd 0xbf870193    ; 02e28: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02e2c: v_or3_b32 v104, 0, v104, 0
    dd 0xd6580067, 0x05aacf69    ; 02e34: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00004000    ; 02e3c: v_cndmask_b32_e64 v105, 0x4000, 0, vcc_lo
    dd 0x7c989007    ; 02e48: v_cmp_gt_u32_e32 vcc_lo, s7, v72
    dd 0xbf8701b4    ; 02e4c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02e50: v_or3_b32 v104, 0, v104, 0
    dd 0xd501006a, 0x01a900ff, 0x00008000    ; 02e58: v_cndmask_b32_e64 v106, 0x8000, 0, vcc_lo
    dd 0x7c987007    ; 02e64: v_cmp_gt_u32_e32 vcc_lo, s7, v56
    dd 0xd6580068, 0x0202d080    ; 02e68: v_or3_b32 v104, 0, v104, 0
    dd 0xbf870233    ; 02e70: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd6580067, 0x05aacf69    ; 02e74: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00010000    ; 02e7c: v_cndmask_b32_e64 v105, 0x10000, 0, vcc_lo
    dd 0x7c987c07    ; 02e88: v_cmp_gt_u32_e32 vcc_lo, s7, v62
    dd 0xd6580068, 0x0202d080    ; 02e8c: v_or3_b32 v104, 0, v104, 0
    dd 0xd501006a, 0x01a900ff, 0x00020000    ; 02e94: v_cndmask_b32_e64 v106, 0x20000, 0, vcc_lo
    dd 0x7c987407    ; 02ea0: v_cmp_gt_u32_e32 vcc_lo, s7, v58
    dd 0xbf870193    ; 02ea4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580068, 0x0202d080    ; 02ea8: v_or3_b32 v104, 0, v104, 0
    dd 0xd6580067, 0x05aacf69    ; 02eb0: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00040000    ; 02eb8: v_cndmask_b32_e64 v105, 0x40000, 0, vcc_lo
    dd 0x7c988007    ; 02ec4: v_cmp_gt_u32_e32 vcc_lo, s7, v64
    dd 0xd501006a, 0x01a900ff, 0x00080000    ; 02ec8: v_cndmask_b32_e64 v106, 0x80000, 0, vcc_lo
    dd 0x7c986407    ; 02ed4: v_cmp_gt_u32_e32 vcc_lo, s7, v50
    dd 0xbf870152    ; 02ed8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd6580067, 0x05aacf69    ; 02edc: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00100000    ; 02ee4: v_cndmask_b32_e64 v105, 0x100000, 0, vcc_lo
    dd 0x7c986c07    ; 02ef0: v_cmp_gt_u32_e32 vcc_lo, s7, v54
    dd 0xd501006a, 0x01a900ff, 0x00200000    ; 02ef4: v_cndmask_b32_e64 v106, 0x200000, 0, vcc_lo
    dd 0x7c986807    ; 02f00: v_cmp_gt_u32_e32 vcc_lo, s7, v52
    dd 0xd6580067, 0x05aacf69    ; 02f04: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x00400000    ; 02f0c: v_cndmask_b32_e64 v105, 0x400000, 0, vcc_lo
    dd 0x7c987807    ; 02f18: v_cmp_gt_u32_e32 vcc_lo, s7, v60
    dd 0xd501006a, 0x01a900ff, 0x00800000    ; 02f1c: v_cndmask_b32_e64 v106, 0x800000, 0, vcc_lo
    dd 0x7c985407    ; 02f28: v_cmp_gt_u32_e32 vcc_lo, s7, v42
    dd 0xbf870152    ; 02f2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd6580067, 0x05aacf69    ; 02f30: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x01000000    ; 02f38: v_cndmask_b32_e64 v105, 0x1000000, 0, vcc_lo
    dd 0x7c985c07    ; 02f44: v_cmp_gt_u32_e32 vcc_lo, s7, v46
    dd 0xd501006a, 0x01a900ff, 0x02000000    ; 02f48: v_cndmask_b32_e64 v106, 0x2000000, 0, vcc_lo
    dd 0x7c985807    ; 02f54: v_cmp_gt_u32_e32 vcc_lo, s7, v44
    dd 0xd6580067, 0x05aacf69    ; 02f58: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x04000000    ; 02f60: v_cndmask_b32_e64 v105, 0x4000000, 0, vcc_lo
    dd 0x7c986007    ; 02f6c: v_cmp_gt_u32_e32 vcc_lo, s7, v48
    dd 0xd501006a, 0x01a900ff, 0x08000000    ; 02f70: v_cndmask_b32_e64 v106, 0x8000000, 0, vcc_lo
    dd 0x7c984407    ; 02f7c: v_cmp_gt_u32_e32 vcc_lo, s7, v34
    dd 0xbf870152    ; 02f80: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd6580067, 0x05aacf69    ; 02f84: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900ff, 0x10000000    ; 02f8c: v_cndmask_b32_e64 v105, 0x10000000, 0, vcc_lo
    dd 0x7c984c07    ; 02f98: v_cmp_gt_u32_e32 vcc_lo, s7, v38
    dd 0xd501006a, 0x01a900ff, 0x20000000    ; 02f9c: v_cndmask_b32_e64 v106, 0x20000000, 0, vcc_lo
    dd 0x7c984807    ; 02fa8: v_cmp_gt_u32_e32 vcc_lo, s7, v36
    dd 0xd6580067, 0x05aacf69    ; 02fac: v_or3_b32 v103, v105, v103, v106
    dd 0xd5010069, 0x01a900f4    ; 02fb4: v_cndmask_b32_e64 v105, 2.0, 0, vcc_lo
    dd 0x7c985007    ; 02fbc: v_cmp_gt_u32_e32 vcc_lo, s7, v40
    dd 0xd501006a, 0x01a900ff, 0x80000000    ; 02fc0: v_cndmask_b32_e64 v106, 0x80000000, 0, vcc_lo
    dd 0x7c963407    ; 02fcc: v_cmp_le_u32_e32 vcc_lo, s7, v26
    dd 0xbf8701b2    ; 02fd0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6580067, 0x05aacf69    ; 02fd4: v_or3_b32 v103, v105, v103, v106
    dd 0xd501006b, 0x01a90280    ; 02fdc: v_cndmask_b32_e64 v107, 0, 1, vcc_lo
    dd 0x7c983c07    ; 02fe4: v_cmp_gt_u32_e32 vcc_lo, s7, v30
    dd 0xd6580067, 0x0202ce80    ; 02fe8: v_or3_b32 v103, 0, v103, 0
    dd 0xd501006c, 0x01a90082    ; 02ff0: v_cndmask_b32_e64 v108, 2, 0, vcc_lo
    dd 0x7c983807    ; 02ff8: v_cmp_gt_u32_e32 vcc_lo, s7, v28
    dd 0xbf870193    ; 02ffc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580067, 0x0202ce80    ; 03000: v_or3_b32 v103, 0, v103, 0
    dd 0xd6580068, 0x05b2d16b    ; 03008: v_or3_b32 v104, v107, v104, v108
    dd 0xd5010069, 0x01a90084    ; 03010: v_cndmask_b32_e64 v105, 4, 0, vcc_lo
    dd 0x7c984007    ; 03018: v_cmp_gt_u32_e32 vcc_lo, s7, v32
    dd 0xbf8701b4    ; 0301c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6580067, 0x0202ce80    ; 03020: v_or3_b32 v103, 0, v103, 0
    dd 0xd501006a, 0x01a90088    ; 03028: v_cndmask_b32_e64 v106, 8, 0, vcc_lo
    dd 0x7c982407    ; 03030: v_cmp_gt_u32_e32 vcc_lo, s7, v18
    dd 0xd6580067, 0x0202ce80    ; 03034: v_or3_b32 v103, 0, v103, 0
    dd 0xbf870233    ; 0303c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xd6580068, 0x05aad169    ; 03040: v_or3_b32 v104, v105, v104, v106
    dd 0xd5010069, 0x01a90090    ; 03048: v_cndmask_b32_e64 v105, 16, 0, vcc_lo
    dd 0x7c982c07    ; 03050: v_cmp_gt_u32_e32 vcc_lo, s7, v22
    dd 0xd6580067, 0x0202ce80    ; 03054: v_or3_b32 v103, 0, v103, 0
    dd 0xd501006a, 0x01a900a0    ; 0305c: v_cndmask_b32_e64 v106, 32, 0, vcc_lo
    dd 0x7c982807    ; 03064: v_cmp_gt_u32_e32 vcc_lo, s7, v20
    dd 0xbf870193    ; 03068: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6580067, 0x0202ce80    ; 0306c: v_or3_b32 v103, 0, v103, 0
    dd 0xd6580068, 0x05aad169    ; 03074: v_or3_b32 v104, v105, v104, v106
    dd 0xd5010069, 0x01a900c0    ; 0307c: v_cndmask_b32_e64 v105, 64, 0, vcc_lo
    dd 0x7c983007    ; 03084: v_cmp_gt_u32_e32 vcc_lo, s7, v24
    dd 0xbf8701b4    ; 03088: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6580067, 0x0202ce80    ; 0308c: v_or3_b32 v103, 0, v103, 0
    dd 0xd501006a, 0x01a900ff, 0x00000080    ; 03094: v_cndmask_b32_e64 v106, 0x80, 0, vcc_lo
    dd 0x7c981407    ; 030a0: v_cmp_gt_u32_e32 vcc_lo, s7, v10
    dd 0xd6580067, 0x0202ce80    ; 030a4: v_or3_b32 v103, 0, v103, 0
    dd 0xbf870153    ; 030ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd6580068, 0x05aad169    ; 030b0: v_or3_b32 v104, v105, v104, v106
    dd 0xd5010069, 0x01a900ff, 0x00000100    ; 030b8: v_cndmask_b32_e64 v105, 0x100, 0, vcc_lo
    dd 0x7c981c07    ; 030c4: v_cmp_gt_u32_e32 vcc_lo, s7, v14
    dd 0xd501006a, 0x01a900ff, 0x00000200    ; 030c8: v_cndmask_b32_e64 v106, 0x200, 0, vcc_lo
    dd 0x7c981807    ; 030d4: v_cmp_gt_u32_e32 vcc_lo, s7, v12
    dd 0xd6580068, 0x05aad169    ; 030d8: v_or3_b32 v104, v105, v104, v106
    dd 0xd5010069, 0x01a900ff, 0x00000400    ; 030e0: v_cndmask_b32_e64 v105, 0x400, 0, vcc_lo
    dd 0x7c982007    ; 030ec: v_cmp_gt_u32_e32 vcc_lo, s7, v16
    dd 0xd501006a, 0x01a900ff, 0x00000800    ; 030f0: v_cndmask_b32_e64 v106, 0x800, 0, vcc_lo
    dd 0x7c980c07    ; 030fc: v_cmp_gt_u32_e32 vcc_lo, s7, v6
    dd 0xbf870152    ; 03100: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xd6580068, 0x05aad169    ; 03104: v_or3_b32 v104, v105, v104, v106
    dd 0xd5010069, 0x01a900ff, 0x00001000    ; 0310c: v_cndmask_b32_e64 v105, 0x1000, 0, vcc_lo
    dd 0x7c981007    ; 03118: v_cmp_gt_u32_e32 vcc_lo, s7, v8
    dd 0xd501006a, 0x01a900ff, 0x00002000    ; 0311c: v_cndmask_b32_e64 v106, 0x2000, 0, vcc_lo
    dd 0x7c980407    ; 03128: v_cmp_gt_u32_e32 vcc_lo, s7, v2
    dd 0xd6580068, 0x05aad169    ; 0312c: v_or3_b32 v104, v105, v104, v106
    dd 0xd5010069, 0x01a900ff, 0x00004000    ; 03134: v_cndmask_b32_e64 v105, 0x4000, 0, vcc_lo
    dd 0x7c980807    ; 03140: v_cmp_gt_u32_e32 vcc_lo, s7, v4
    dd 0xd501006a, 0x01a900ff, 0x00008000    ; 03144: v_cndmask_b32_e64 v106, 0x8000, 0, vcc_lo
    dd 0xbf8700a1    ; 03150: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580068, 0x05aad169    ; 03154: v_or3_b32 v104, v105, v104, v106
    dd 0xd71e0069, 0x02010167    ; 0315c: v_bcnt_u32_b32 v105, v103, 0
    dd 0xd71e0069, 0x0202d368    ; 03164: v_bcnt_u32_b32 v105, v104, v105
    dd 0xdacc0000, 0x65006965    ; 0316c: ds_bpermute_b32 v101, v101, v105
    dd 0xbfc60000    ; 03174: s_wait_dscnt 0x0
    dd 0xd5010065, 0x00190165    ; 03178: v_cndmask_b32_e64 v101, v101, 0, s6
    dd 0xbf8700c1    ; 03180: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4acad365    ; 03184: v_add_nc_u32_e32 v101, v101, v105
    dd 0xdacc0000, 0x64006564    ; 03188: ds_bpermute_b32 v100, v100, v101
    dd 0xbfc60000    ; 03190: s_wait_dscnt 0x0
    dd 0xd5010064, 0x00150164    ; 03194: v_cndmask_b32_e64 v100, v100, 0, s5
    dd 0x4ac8cb64    ; 0319c: v_add_nc_u32_e32 v100, v100, v101
    dd 0xdacc0000, 0x63006463    ; 031a0: ds_bpermute_b32 v99, v99, v100
    dd 0xbfc60000    ; 031a8: s_wait_dscnt 0x0
    dd 0xd5010063, 0x00110163    ; 031ac: v_cndmask_b32_e64 v99, v99, 0, s4
    dd 0xbf8700c1    ; 031b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4ac6c963    ; 031b8: v_add_nc_u32_e32 v99, v99, v100
    dd 0xdacc0000, 0x62006362    ; 031bc: ds_bpermute_b32 v98, v98, v99
    dd 0xbfc60000    ; 031c4: s_wait_dscnt 0x0
    dd 0xd5010062, 0x000d0162    ; 031c8: v_cndmask_b32_e64 v98, v98, 0, s3
    dd 0x4ac4c762    ; 031d0: v_add_nc_u32_e32 v98, v98, v99
    dd 0xdacc0000, 0x63006266    ; 031d4: ds_bpermute_b32 v99, v102, v98
    dd 0xbfc60000    ; 031dc: s_wait_dscnt 0x0
    dd 0xd5010064, 0x00090163    ; 031e0: v_cndmask_b32_e64 v100, v99, 0, s2
    dd 0x7e040500    ; 031e8: v_readfirstlane_b32 s2, v0
    dd 0xbf870002    ; 031ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca200080, 0x6362c564    ; 031f0: v_dual_mov_b32 v99, 0 :: v_dual_add_nc_u32 v98, v100, v98
    dd 0x85038502    ; 031f8: s_lshr_b32 s3, s2, 5
    dd 0xbe842001    ; 031fc: s_and_saveexec_b32 s4, s1
    dd 0x84018203    ; 03200: s_lshl_b32 s1, s3, 2
    dd 0xbf870009    ; 03204: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7ec80201    ; 03208: v_mov_b32_e32 v100, s1
    dd 0xd8340000, 0x00006264    ; 0320c: ds_store_b32 v100, v98
    dd 0x8c7e047e    ; 03214: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 03218: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0321c: s_barrier_signal -1
    dd 0xbf078003    ; 03220: s_cmp_lg_u32 s3, 0
    dd 0x986a80c1    ; 03224: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf02    ; 03228: s_cmp_gt_u32 s2, 63
    dd 0x980180c1    ; 0322c: s_cselect_b32 s1, -1, 0
    dd 0xbf08ff02, 0x0000005f    ; 03230: s_cmp_gt_u32 s2, 0x5f
    dd 0xbf94ffff    ; 03238: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x6a000063    ; 0323c: ds_load_b128 v[106:109], v99
    dd 0xdbfc0010, 0x6e000063    ; 03244: ds_load_b128 v[110:113], v99 offset:16
    dd 0xbfc60001    ; 0324c: s_wait_dscnt 0x1
    dd 0xca60d480, 0x6364d56b    ; 03250: v_dual_cndmask_b32 v99, 0, v106 :: v_dual_add_nc_u32 v100, v107, v106
    dd 0x986a80c1    ; 03258: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870129    ; 0325c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249080, 0x016b0080, 0x666a6c65    ; 03260: v_dual_cndmask_b32 v101, 0, v107, s1 :: v_dual_cndmask_b32 v102, 0, v108, vcc_lo
    dd 0xbf08ff02, 0x0000007f    ; 0326c: s_cmp_gt_u32 s2, 0x7f
    dd 0x4ac8d964    ; 03274: v_add_nc_u32_e32 v100, v100, v108
    dd 0x986a80c1    ; 03278: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870482    ; 0327c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf409165, 0x00630080, 0x656a6d63    ; 03280: v_dual_add_nc_u32 v99, v101, v99 :: v_dual_cndmask_b32 v101, 0, v109, vcc_lo
    dd 0xbf08ff02, 0x0000009f    ; 0328c: s_cmp_gt_u32 s2, 0x9f
    dd 0xbf870122    ; 03294: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x4ac8db64    ; 03298: v_add_nc_u32_e32 v100, v100, v109
    dd 0x986a80c1    ; 0329c: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4ac6cd63    ; 032a0: v_add_nc_u32_e32 v99, v99, v102
    dd 0xbfc60000    ; 032a4: s_wait_dscnt 0x0
    dd 0x02ccdc80    ; 032a8: v_cndmask_b32_e32 v102, 0, v110, vcc_lo
    dd 0xbf08ff02, 0x000000bf    ; 032ac: s_cmp_gt_u32 s2, 0xbf
    dd 0x4ac8dd64    ; 032b4: v_add_nc_u32_e32 v100, v100, v110
    dd 0x986a80c1    ; 032b8: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4ac6cb63    ; 032bc: v_add_nc_u32_e32 v99, v99, v101
    dd 0xbf08ff02, 0x000000df    ; 032c0: s_cmp_gt_u32 s2, 0xdf
    dd 0xbf870122    ; 032c8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xca60de80, 0x6564df64    ; 032cc: v_dual_cndmask_b32 v101, 0, v111 :: v_dual_add_nc_u32 v100, v100, v111
    dd 0x986a80c1    ; 032d4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca60e080, 0x6662cd63    ; 032d8: v_dual_cndmask_b32 v102, 0, v112 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0xbf870091    ; 032e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410164, 0x00700163, 0x63006564    ; 032e4: v_dual_add_nc_u32 v100, v100, v112 :: v_dual_add_nc_u32 v99, v99, v101
    dd 0xcf410164, 0x00710163, 0x63006664    ; 032f0: v_dual_add_nc_u32 v100, v100, v113 :: v_dual_add_nc_u32 v99, v99, v102
    dd 0xbf8704b1    ; 032fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7e080564    ; 03300: v_readfirstlane_b32 s4, v100
    dd 0xbf0b3c04    ; 03304: s_cmp_le_u32 s4, s60
    dd 0x980180c1    ; 03308: s_cselect_b32 s1, -1, 0
    dd 0xcf509163, 0x00690080, 0x64016763    ; 0330c: v_dual_sub_nc_u32 v99, v99, v105 :: v_dual_cndmask_b32 v100, 0, v103, s1
    dd 0x8b6a4f7e    ; 03318: s_and_b32 vcc_lo, exec_lo, s79
    dd 0xbf870001    ; 0331c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf409163, 0x00620080, 0x62016863    ; 03320: v_dual_add_nc_u32 v99, v99, v98 :: v_dual_cndmask_b32 v98, 0, v104, s1
    dd 0xbfa40030    ; 0332c: s_cbranch_vccnz 48
    dd 0xbf8700a2    ; 03330: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36cac881    ; 03334: v_and_b32_e32 v101, 1, v100
    dd 0xbe82007e    ; 03338: s_mov_b32 s2, exec_lo
    dd 0x7d94ca81    ; 0333c: v_cmpx_eq_u32_e32 1, v101
    dd 0xcf411081, 0x00630083, 0x66006365    ; 03340: v_dual_add_nc_u32 v101, 1, v99 :: v_dual_lshlrev_b32 v102, 3, v99
    dd 0xbf870001    ; 0334c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60365    ; 03350: v_mov_b32_e32 v99, v101
    dd 0xd9340030, 0x00006066    ; 03354: ds_store_b64 v102, v[96:97] offset:48
    dd 0x8c7e027e    ; 0335c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x36c0c882    ; 03360: v_and_b32_e32 v96, 2, v100
    dd 0xbe82007e    ; 03364: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03368: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9ac080    ; 0336c: v_cmpx_ne_u32_e32 0, v96
    dd 0xcf411081, 0x00630083, 0x61006360    ; 03370: v_dual_add_nc_u32 v96, 1, v99 :: v_dual_lshlrev_b32 v97, 3, v99
    dd 0xbf870001    ; 0337c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60360    ; 03380: v_mov_b32_e32 v99, v96
    dd 0xd9340030, 0x00004a61    ; 03384: ds_store_b64 v97, v[74:75] offset:48
    dd 0x8c7e027e    ; 0338c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c884    ; 03390: v_and_b32_e32 v74, 4, v100
    dd 0xbe82007e    ; 03394: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03398: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 0339c: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 033a0: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 033ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 033b0: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x0000584b    ; 033b4: ds_store_b64 v75, v[88:89] offset:48
    dd 0x8c7e027e    ; 033bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c888    ; 033c0: v_and_b32_e32 v74, 8, v100
    dd 0xbe82007e    ; 033c4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 033c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 033cc: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 033d0: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 033dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 033e0: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x00005e4b    ; 033e4: ds_store_b64 v75, v[94:95] offset:48
    dd 0x8c7e027e    ; 033ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 033f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e4e    ; 033f4: s_and_b32 s2, s78, exec_lo
    dd 0xbfa20015    ; 033f8: s_cbranch_scc1 21
    dd 0x8b027e4d    ; 033fc: s_and_b32 s2, s77, exec_lo
    dd 0xbfa20047    ; 03400: s_cbranch_scc1 71
    dd 0x8b027e4c    ; 03404: s_and_b32 s2, s76, exec_lo
    dd 0xbfa2007c    ; 03408: s_cbranch_scc1 124
    dd 0x8b027e4b    ; 0340c: s_and_b32 s2, s75, exec_lo
    dd 0xbfa200b1    ; 03410: s_cbranch_scc1 177
    dd 0x8b027e4a    ; 03414: s_and_b32 s2, s74, exec_lo
    dd 0xbfa200e6    ; 03418: s_cbranch_scc1 230
    dd 0x8b027e49    ; 0341c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa2011b    ; 03420: s_cbranch_scc1 283
    dd 0x8b027e48    ; 03424: s_and_b32 s2, s72, exec_lo
    dd 0xbfa20150    ; 03428: s_cbranch_scc1 336
    dd 0x8b027e47    ; 0342c: s_and_b32 s2, s71, exec_lo
    dd 0xbfa20184    ; 03430: s_cbranch_scc1 388
    dd 0x8b027e46    ; 03434: s_and_b32 s2, s70, exec_lo
    dd 0xbfa201b5    ; 03438: s_cbranch_scc1 437
    dd 0x8b027e45    ; 0343c: s_and_b32 s2, s69, exec_lo
    dd 0xbfa201e7    ; 03440: s_cbranch_scc1 487
    dd 0x8b027e3d    ; 03444: s_and_b32 s2, s61, exec_lo
    dd 0xbfa2021c    ; 03448: s_cbranch_scc1 540
    dd 0xbfa0024b    ; 0344c: s_branch 587
    dd 0x3694c890    ; 03450: v_and_b32_e32 v74, 16, v100
    dd 0xbe82007e    ; 03454: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03458: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 0345c: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 03460: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 0346c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 03470: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x0000544b    ; 03474: ds_store_b64 v75, v[84:85] offset:48
    dd 0x8c7e027e    ; 0347c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c8a0    ; 03480: v_and_b32_e32 v74, 32, v100
    dd 0xbe82007e    ; 03484: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03488: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 0348c: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 03490: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 0349c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 034a0: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x00005a4b    ; 034a4: ds_store_b64 v75, v[90:91] offset:48
    dd 0x8c7e027e    ; 034ac: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c8c0    ; 034b0: v_and_b32_e32 v74, 64, v100
    dd 0xbe82007e    ; 034b4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 034b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 034bc: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 034c0: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 034cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 034d0: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x0000564b    ; 034d4: ds_store_b64 v75, v[86:87] offset:48
    dd 0x8c7e027e    ; 034dc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c8ff, 0x00000080    ; 034e0: v_and_b32_e32 v74, 0x80, v100
    dd 0xbe82007e    ; 034e8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 034ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 034f0: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 034f4: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 03500: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 03504: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x00005c4b    ; 03508: ds_store_b64 v75, v[92:93] offset:48
    dd 0x8c7e027e    ; 03510: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03514: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e4d    ; 03518: s_and_b32 s2, s77, exec_lo
    dd 0xbfa1ffb9    ; 0351c: s_cbranch_scc0 65465
    dd 0x3694c8ff, 0x00000100    ; 03520: v_and_b32_e32 v74, 0x100, v100
    dd 0xbe82007e    ; 03528: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0352c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 03530: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 03534: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 03540: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 03544: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x00004c4b    ; 03548: ds_store_b64 v75, v[76:77] offset:48
    dd 0x8c7e027e    ; 03550: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c8ff, 0x00000200    ; 03554: v_and_b32_e32 v74, 0x200, v100
    dd 0xbe82007e    ; 0355c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03560: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 03564: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 03568: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 03574: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 03578: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x0000504b    ; 0357c: ds_store_b64 v75, v[80:81] offset:48
    dd 0x8c7e027e    ; 03584: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c8ff, 0x00000400    ; 03588: v_and_b32_e32 v74, 0x400, v100
    dd 0xbe82007e    ; 03590: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03594: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 03598: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 0359c: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 035a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 035ac: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x00004e4b    ; 035b0: ds_store_b64 v75, v[78:79] offset:48
    dd 0x8c7e027e    ; 035b8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3694c8ff, 0x00000800    ; 035bc: v_and_b32_e32 v74, 0x800, v100
    dd 0xbe82007e    ; 035c4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 035c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 035cc: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 035d0: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 035dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 035e0: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x0000524b    ; 035e4: ds_store_b64 v75, v[82:83] offset:48
    dd 0x8c7e027e    ; 035ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 035f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e4c    ; 035f4: s_and_b32 s2, s76, exec_lo
    dd 0xbfa1ff84    ; 035f8: s_cbranch_scc0 65412
    dd 0x3694c8ff, 0x00001000    ; 035fc: v_and_b32_e32 v74, 0x1000, v100
    dd 0xbe82007e    ; 03604: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03608: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a9480    ; 0360c: v_cmpx_ne_u32_e32 0, v74
    dd 0xcf411081, 0x00630083, 0x4b00634a    ; 03610: v_dual_add_nc_u32 v74, 1, v99 :: v_dual_lshlrev_b32 v75, 3, v99
    dd 0xbf870001    ; 0361c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6034a    ; 03620: v_mov_b32_e32 v99, v74
    dd 0xd9340030, 0x0000424b    ; 03624: ds_store_b64 v75, v[66:67] offset:48
    dd 0x8c7e027e    ; 0362c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3684c8ff, 0x00002000    ; 03630: v_and_b32_e32 v66, 0x2000, v100
    dd 0xbe82007e    ; 03638: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0363c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 03640: v_cmpx_ne_u32_e32 0, v66
    dd 0xcf411081, 0x00630083, 0x43006342    ; 03644: v_dual_add_nc_u32 v66, 1, v99 :: v_dual_lshlrev_b32 v67, 3, v99
    dd 0xbf870001    ; 03650: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60342    ; 03654: v_mov_b32_e32 v99, v66
    dd 0xd9340030, 0x00004643    ; 03658: ds_store_b64 v67, v[70:71] offset:48
    dd 0x8c7e027e    ; 03660: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3684c8ff, 0x00004000    ; 03664: v_and_b32_e32 v66, 0x4000, v100
    dd 0xbe82007e    ; 0366c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03670: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 03674: v_cmpx_ne_u32_e32 0, v66
    dd 0xcf411081, 0x00630083, 0x43006342    ; 03678: v_dual_add_nc_u32 v66, 1, v99 :: v_dual_lshlrev_b32 v67, 3, v99
    dd 0xbf870001    ; 03684: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60342    ; 03688: v_mov_b32_e32 v99, v66
    dd 0xd9340030, 0x00004443    ; 0368c: ds_store_b64 v67, v[68:69] offset:48
    dd 0x8c7e027e    ; 03694: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3684c8ff, 0x00008000    ; 03698: v_and_b32_e32 v66, 0x8000, v100
    dd 0xbe82007e    ; 036a0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 036a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 036a8: v_cmpx_ne_u32_e32 0, v66
    dd 0xcf411081, 0x00630083, 0x43006342    ; 036ac: v_dual_add_nc_u32 v66, 1, v99 :: v_dual_lshlrev_b32 v67, 3, v99
    dd 0xbf870001    ; 036b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60342    ; 036bc: v_mov_b32_e32 v99, v66
    dd 0xd9340030, 0x00004843    ; 036c0: ds_store_b64 v67, v[72:73] offset:48
    dd 0x8c7e027e    ; 036c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 036cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e4b    ; 036d0: s_and_b32 s2, s75, exec_lo
    dd 0xbfa1ff4f    ; 036d4: s_cbranch_scc0 65359
    dd 0x3684c8ff, 0x00010000    ; 036d8: v_and_b32_e32 v66, 0x10000, v100
    dd 0xbe82007e    ; 036e0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 036e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a8480    ; 036e8: v_cmpx_ne_u32_e32 0, v66
    dd 0xcf411081, 0x00630083, 0x43006342    ; 036ec: v_dual_add_nc_u32 v66, 1, v99 :: v_dual_lshlrev_b32 v67, 3, v99
    dd 0xbf870001    ; 036f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60342    ; 036fc: v_mov_b32_e32 v99, v66
    dd 0xd9340030, 0x00003843    ; 03700: ds_store_b64 v67, v[56:57] offset:48
    dd 0x8c7e027e    ; 03708: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3670c8ff, 0x00020000    ; 0370c: v_and_b32_e32 v56, 0x20000, v100
    dd 0xbe82007e    ; 03714: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03718: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7080    ; 0371c: v_cmpx_ne_u32_e32 0, v56
    dd 0xcf411081, 0x00630083, 0x39006338    ; 03720: v_dual_add_nc_u32 v56, 1, v99 :: v_dual_lshlrev_b32 v57, 3, v99
    dd 0xbf870001    ; 0372c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60338    ; 03730: v_mov_b32_e32 v99, v56
    dd 0xd9340030, 0x00003e39    ; 03734: ds_store_b64 v57, v[62:63] offset:48
    dd 0x8c7e027e    ; 0373c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3670c8ff, 0x00040000    ; 03740: v_and_b32_e32 v56, 0x40000, v100
    dd 0xbe82007e    ; 03748: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0374c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7080    ; 03750: v_cmpx_ne_u32_e32 0, v56
    dd 0xcf411081, 0x00630083, 0x39006338    ; 03754: v_dual_add_nc_u32 v56, 1, v99 :: v_dual_lshlrev_b32 v57, 3, v99
    dd 0xbf870001    ; 03760: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60338    ; 03764: v_mov_b32_e32 v99, v56
    dd 0xd9340030, 0x00003a39    ; 03768: ds_store_b64 v57, v[58:59] offset:48
    dd 0x8c7e027e    ; 03770: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3670c8ff, 0x00080000    ; 03774: v_and_b32_e32 v56, 0x80000, v100
    dd 0xbe82007e    ; 0377c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03780: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7080    ; 03784: v_cmpx_ne_u32_e32 0, v56
    dd 0xcf411081, 0x00630083, 0x39006338    ; 03788: v_dual_add_nc_u32 v56, 1, v99 :: v_dual_lshlrev_b32 v57, 3, v99
    dd 0xbf870001    ; 03794: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60338    ; 03798: v_mov_b32_e32 v99, v56
    dd 0xd9340030, 0x00004039    ; 0379c: ds_store_b64 v57, v[64:65] offset:48
    dd 0x8c7e027e    ; 037a4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 037a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e4a    ; 037ac: s_and_b32 s2, s74, exec_lo
    dd 0xbfa1ff1a    ; 037b0: s_cbranch_scc0 65306
    dd 0x3670c8ff, 0x00100000    ; 037b4: v_and_b32_e32 v56, 0x100000, v100
    dd 0xbe82007e    ; 037bc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 037c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a7080    ; 037c4: v_cmpx_ne_u32_e32 0, v56
    dd 0xcf411081, 0x00630083, 0x39006338    ; 037c8: v_dual_add_nc_u32 v56, 1, v99 :: v_dual_lshlrev_b32 v57, 3, v99
    dd 0xbf870001    ; 037d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60338    ; 037d8: v_mov_b32_e32 v99, v56
    dd 0xd9340030, 0x00003239    ; 037dc: ds_store_b64 v57, v[50:51] offset:48
    dd 0x8c7e027e    ; 037e4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3664c8ff, 0x00200000    ; 037e8: v_and_b32_e32 v50, 0x200000, v100
    dd 0xbe82007e    ; 037f0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 037f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 037f8: v_cmpx_ne_u32_e32 0, v50
    dd 0xcf411081, 0x00630083, 0x33006332    ; 037fc: v_dual_add_nc_u32 v50, 1, v99 :: v_dual_lshlrev_b32 v51, 3, v99
    dd 0xbf870001    ; 03808: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60332    ; 0380c: v_mov_b32_e32 v99, v50
    dd 0xd9340030, 0x00003633    ; 03810: ds_store_b64 v51, v[54:55] offset:48
    dd 0x8c7e027e    ; 03818: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3664c8ff, 0x00400000    ; 0381c: v_and_b32_e32 v50, 0x400000, v100
    dd 0xbe82007e    ; 03824: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03828: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 0382c: v_cmpx_ne_u32_e32 0, v50
    dd 0xcf411081, 0x00630083, 0x33006332    ; 03830: v_dual_add_nc_u32 v50, 1, v99 :: v_dual_lshlrev_b32 v51, 3, v99
    dd 0xbf870001    ; 0383c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60332    ; 03840: v_mov_b32_e32 v99, v50
    dd 0xd9340030, 0x00003433    ; 03844: ds_store_b64 v51, v[52:53] offset:48
    dd 0x8c7e027e    ; 0384c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3664c8ff, 0x00800000    ; 03850: v_and_b32_e32 v50, 0x800000, v100
    dd 0xbe82007e    ; 03858: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0385c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 03860: v_cmpx_ne_u32_e32 0, v50
    dd 0xcf411081, 0x00630083, 0x33006332    ; 03864: v_dual_add_nc_u32 v50, 1, v99 :: v_dual_lshlrev_b32 v51, 3, v99
    dd 0xbf870001    ; 03870: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60332    ; 03874: v_mov_b32_e32 v99, v50
    dd 0xd9340030, 0x00003c33    ; 03878: ds_store_b64 v51, v[60:61] offset:48
    dd 0x8c7e027e    ; 03880: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03884: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e49    ; 03888: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1fee5    ; 0388c: s_cbranch_scc0 65253
    dd 0x3664c8ff, 0x01000000    ; 03890: v_and_b32_e32 v50, 0x1000000, v100
    dd 0xbe82007e    ; 03898: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0389c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a6480    ; 038a0: v_cmpx_ne_u32_e32 0, v50
    dd 0xcf411081, 0x00630083, 0x33006332    ; 038a4: v_dual_add_nc_u32 v50, 1, v99 :: v_dual_lshlrev_b32 v51, 3, v99
    dd 0xbf870001    ; 038b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60332    ; 038b4: v_mov_b32_e32 v99, v50
    dd 0xd9340030, 0x00002a33    ; 038b8: ds_store_b64 v51, v[42:43] offset:48
    dd 0x8c7e027e    ; 038c0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3654c8ff, 0x02000000    ; 038c4: v_and_b32_e32 v42, 0x2000000, v100
    dd 0xbe82007e    ; 038cc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 038d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 038d4: v_cmpx_ne_u32_e32 0, v42
    dd 0xcf411081, 0x00630083, 0x2b00632a    ; 038d8: v_dual_add_nc_u32 v42, 1, v99 :: v_dual_lshlrev_b32 v43, 3, v99
    dd 0xbf870001    ; 038e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6032a    ; 038e8: v_mov_b32_e32 v99, v42
    dd 0xd9340030, 0x00002e2b    ; 038ec: ds_store_b64 v43, v[46:47] offset:48
    dd 0x8c7e027e    ; 038f4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3654c8ff, 0x04000000    ; 038f8: v_and_b32_e32 v42, 0x4000000, v100
    dd 0xbe82007e    ; 03900: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03904: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 03908: v_cmpx_ne_u32_e32 0, v42
    dd 0xcf411081, 0x00630083, 0x2b00632a    ; 0390c: v_dual_add_nc_u32 v42, 1, v99 :: v_dual_lshlrev_b32 v43, 3, v99
    dd 0xbf870001    ; 03918: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6032a    ; 0391c: v_mov_b32_e32 v99, v42
    dd 0xd9340030, 0x00002c2b    ; 03920: ds_store_b64 v43, v[44:45] offset:48
    dd 0x8c7e027e    ; 03928: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3654c8ff, 0x08000000    ; 0392c: v_and_b32_e32 v42, 0x8000000, v100
    dd 0xbe82007e    ; 03934: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03938: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 0393c: v_cmpx_ne_u32_e32 0, v42
    dd 0xcf411081, 0x00630083, 0x2b00632a    ; 03940: v_dual_add_nc_u32 v42, 1, v99 :: v_dual_lshlrev_b32 v43, 3, v99
    dd 0xbf870001    ; 0394c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6032a    ; 03950: v_mov_b32_e32 v99, v42
    dd 0xd9340030, 0x0000302b    ; 03954: ds_store_b64 v43, v[48:49] offset:48
    dd 0x8c7e027e    ; 0395c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03960: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e48    ; 03964: s_and_b32 s2, s72, exec_lo
    dd 0xbfa1feb0    ; 03968: s_cbranch_scc0 65200
    dd 0x3654c8ff, 0x10000000    ; 0396c: v_and_b32_e32 v42, 0x10000000, v100
    dd 0xbe82007e    ; 03974: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03978: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a5480    ; 0397c: v_cmpx_ne_u32_e32 0, v42
    dd 0xcf411081, 0x00630083, 0x2b00632a    ; 03980: v_dual_add_nc_u32 v42, 1, v99 :: v_dual_lshlrev_b32 v43, 3, v99
    dd 0xbf870001    ; 0398c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6032a    ; 03990: v_mov_b32_e32 v99, v42
    dd 0xd9340030, 0x0000222b    ; 03994: ds_store_b64 v43, v[34:35] offset:48
    dd 0x8c7e027e    ; 0399c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3644c8ff, 0x20000000    ; 039a0: v_and_b32_e32 v34, 0x20000000, v100
    dd 0xbe82007e    ; 039a8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 039ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 039b0: v_cmpx_ne_u32_e32 0, v34
    dd 0xcf411081, 0x00630083, 0x23006322    ; 039b4: v_dual_add_nc_u32 v34, 1, v99 :: v_dual_lshlrev_b32 v35, 3, v99
    dd 0xbf870001    ; 039c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60322    ; 039c4: v_mov_b32_e32 v99, v34
    dd 0xd9340030, 0x00002623    ; 039c8: ds_store_b64 v35, v[38:39] offset:48
    dd 0x8c7e027e    ; 039d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3644c8f4    ; 039d4: v_and_b32_e32 v34, 2.0, v100
    dd 0xbe82007e    ; 039d8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 039dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 039e0: v_cmpx_ne_u32_e32 0, v34
    dd 0xcf411081, 0x00630083, 0x23006322    ; 039e4: v_dual_add_nc_u32 v34, 1, v99 :: v_dual_lshlrev_b32 v35, 3, v99
    dd 0xbf870001    ; 039f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60322    ; 039f4: v_mov_b32_e32 v99, v34
    dd 0xd9340030, 0x00002423    ; 039f8: ds_store_b64 v35, v[36:37] offset:48
    dd 0x8c7e027e    ; 03a00: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3644c8ff, 0x80000000    ; 03a04: v_and_b32_e32 v34, 0x80000000, v100
    dd 0xbe82007e    ; 03a0c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a4480    ; 03a14: v_cmpx_ne_u32_e32 0, v34
    dd 0xcf411081, 0x00630083, 0x23006322    ; 03a18: v_dual_add_nc_u32 v34, 1, v99 :: v_dual_lshlrev_b32 v35, 3, v99
    dd 0xbf870001    ; 03a24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60322    ; 03a28: v_mov_b32_e32 v99, v34
    dd 0xd9340030, 0x00002823    ; 03a2c: ds_store_b64 v35, v[40:41] offset:48
    dd 0x8c7e027e    ; 03a34: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03a38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e47    ; 03a3c: s_and_b32 s2, s71, exec_lo
    dd 0xbfa1fe7c    ; 03a40: s_cbranch_scc0 65148
    dd 0x3644c481    ; 03a44: v_and_b32_e32 v34, 1, v98
    dd 0xbe82007e    ; 03a48: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03a4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d944481    ; 03a50: v_cmpx_eq_u32_e32 1, v34
    dd 0xcf411081, 0x00630083, 0x23006322    ; 03a54: v_dual_add_nc_u32 v34, 1, v99 :: v_dual_lshlrev_b32 v35, 3, v99
    dd 0xbf870001    ; 03a60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60322    ; 03a64: v_mov_b32_e32 v99, v34
    dd 0xd9340030, 0x00001a23    ; 03a68: ds_store_b64 v35, v[26:27] offset:48
    dd 0x8c7e027e    ; 03a70: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3634c482    ; 03a74: v_and_b32_e32 v26, 2, v98
    dd 0xbe82007e    ; 03a78: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03a7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 03a80: v_cmpx_ne_u32_e32 0, v26
    dd 0xcf411081, 0x00630083, 0x1b00631a    ; 03a84: v_dual_add_nc_u32 v26, 1, v99 :: v_dual_lshlrev_b32 v27, 3, v99
    dd 0xbf870001    ; 03a90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6031a    ; 03a94: v_mov_b32_e32 v99, v26
    dd 0xd9340030, 0x00001e1b    ; 03a98: ds_store_b64 v27, v[30:31] offset:48
    dd 0x8c7e027e    ; 03aa0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3634c484    ; 03aa4: v_and_b32_e32 v26, 4, v98
    dd 0xbe82007e    ; 03aa8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03aac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 03ab0: v_cmpx_ne_u32_e32 0, v26
    dd 0xcf411081, 0x00630083, 0x1b00631a    ; 03ab4: v_dual_add_nc_u32 v26, 1, v99 :: v_dual_lshlrev_b32 v27, 3, v99
    dd 0xbf870001    ; 03ac0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6031a    ; 03ac4: v_mov_b32_e32 v99, v26
    dd 0xd9340030, 0x00001c1b    ; 03ac8: ds_store_b64 v27, v[28:29] offset:48
    dd 0x8c7e027e    ; 03ad0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3634c488    ; 03ad4: v_and_b32_e32 v26, 8, v98
    dd 0xbe82007e    ; 03ad8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03adc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 03ae0: v_cmpx_ne_u32_e32 0, v26
    dd 0xcf411081, 0x00630083, 0x1b00631a    ; 03ae4: v_dual_add_nc_u32 v26, 1, v99 :: v_dual_lshlrev_b32 v27, 3, v99
    dd 0xbf870001    ; 03af0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6031a    ; 03af4: v_mov_b32_e32 v99, v26
    dd 0xd9340030, 0x0000201b    ; 03af8: ds_store_b64 v27, v[32:33] offset:48
    dd 0x8c7e027e    ; 03b00: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03b04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e46    ; 03b08: s_and_b32 s2, s70, exec_lo
    dd 0xbfa1fe4b    ; 03b0c: s_cbranch_scc0 65099
    dd 0x3634c490    ; 03b10: v_and_b32_e32 v26, 16, v98
    dd 0xbe82007e    ; 03b14: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03b18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a3480    ; 03b1c: v_cmpx_ne_u32_e32 0, v26
    dd 0xcf411081, 0x00630083, 0x1b00631a    ; 03b20: v_dual_add_nc_u32 v26, 1, v99 :: v_dual_lshlrev_b32 v27, 3, v99
    dd 0xbf870001    ; 03b2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6031a    ; 03b30: v_mov_b32_e32 v99, v26
    dd 0xd9340030, 0x0000121b    ; 03b34: ds_store_b64 v27, v[18:19] offset:48
    dd 0x8c7e027e    ; 03b3c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3624c4a0    ; 03b40: v_and_b32_e32 v18, 32, v98
    dd 0xbe82007e    ; 03b44: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03b48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 03b4c: v_cmpx_ne_u32_e32 0, v18
    dd 0xcf411081, 0x00630083, 0x13006312    ; 03b50: v_dual_add_nc_u32 v18, 1, v99 :: v_dual_lshlrev_b32 v19, 3, v99
    dd 0xbf870001    ; 03b5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60312    ; 03b60: v_mov_b32_e32 v99, v18
    dd 0xd9340030, 0x00001613    ; 03b64: ds_store_b64 v19, v[22:23] offset:48
    dd 0x8c7e027e    ; 03b6c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3624c4c0    ; 03b70: v_and_b32_e32 v18, 64, v98
    dd 0xbe82007e    ; 03b74: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03b78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 03b7c: v_cmpx_ne_u32_e32 0, v18
    dd 0xcf411081, 0x00630083, 0x13006312    ; 03b80: v_dual_add_nc_u32 v18, 1, v99 :: v_dual_lshlrev_b32 v19, 3, v99
    dd 0xbf870001    ; 03b8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60312    ; 03b90: v_mov_b32_e32 v99, v18
    dd 0xd9340030, 0x00001413    ; 03b94: ds_store_b64 v19, v[20:21] offset:48
    dd 0x8c7e027e    ; 03b9c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3624c4ff, 0x00000080    ; 03ba0: v_and_b32_e32 v18, 0x80, v98
    dd 0xbe82007e    ; 03ba8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03bac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 03bb0: v_cmpx_ne_u32_e32 0, v18
    dd 0xcf411081, 0x00630083, 0x13006312    ; 03bb4: v_dual_add_nc_u32 v18, 1, v99 :: v_dual_lshlrev_b32 v19, 3, v99
    dd 0xbf870001    ; 03bc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60312    ; 03bc4: v_mov_b32_e32 v99, v18
    dd 0xd9340030, 0x00001813    ; 03bc8: ds_store_b64 v19, v[24:25] offset:48
    dd 0x8c7e027e    ; 03bd0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03bd4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e45    ; 03bd8: s_and_b32 s2, s69, exec_lo
    dd 0xbfa1fe19    ; 03bdc: s_cbranch_scc0 65049
    dd 0x3624c4ff, 0x00000100    ; 03be0: v_and_b32_e32 v18, 0x100, v98
    dd 0xbe82007e    ; 03be8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03bec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a2480    ; 03bf0: v_cmpx_ne_u32_e32 0, v18
    dd 0xcf411081, 0x00630083, 0x13006312    ; 03bf4: v_dual_add_nc_u32 v18, 1, v99 :: v_dual_lshlrev_b32 v19, 3, v99
    dd 0xbf870001    ; 03c00: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60312    ; 03c04: v_mov_b32_e32 v99, v18
    dd 0xd9340030, 0x00000a13    ; 03c08: ds_store_b64 v19, v[10:11] offset:48
    dd 0x8c7e027e    ; 03c10: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3614c4ff, 0x00000200    ; 03c14: v_and_b32_e32 v10, 0x200, v98
    dd 0xbe82007e    ; 03c1c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03c20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 03c24: v_cmpx_ne_u32_e32 0, v10
    dd 0xcf411081, 0x00630083, 0x0b00630a    ; 03c28: v_dual_add_nc_u32 v10, 1, v99 :: v_dual_lshlrev_b32 v11, 3, v99
    dd 0xbf870001    ; 03c34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6030a    ; 03c38: v_mov_b32_e32 v99, v10
    dd 0xd9340030, 0x00000e0b    ; 03c3c: ds_store_b64 v11, v[14:15] offset:48
    dd 0x8c7e027e    ; 03c44: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3614c4ff, 0x00000400    ; 03c48: v_and_b32_e32 v10, 0x400, v98
    dd 0xbe82007e    ; 03c50: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03c54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 03c58: v_cmpx_ne_u32_e32 0, v10
    dd 0xcf411081, 0x00630083, 0x0b00630a    ; 03c5c: v_dual_add_nc_u32 v10, 1, v99 :: v_dual_lshlrev_b32 v11, 3, v99
    dd 0xbf870001    ; 03c68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6030a    ; 03c6c: v_mov_b32_e32 v99, v10
    dd 0xd9340030, 0x00000c0b    ; 03c70: ds_store_b64 v11, v[12:13] offset:48
    dd 0x8c7e027e    ; 03c78: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3614c4ff, 0x00000800    ; 03c7c: v_and_b32_e32 v10, 0x800, v98
    dd 0xbe82007e    ; 03c84: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03c88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 03c8c: v_cmpx_ne_u32_e32 0, v10
    dd 0xcf411081, 0x00630083, 0x0b00630a    ; 03c90: v_dual_add_nc_u32 v10, 1, v99 :: v_dual_lshlrev_b32 v11, 3, v99
    dd 0xbf870001    ; 03c9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6030a    ; 03ca0: v_mov_b32_e32 v99, v10
    dd 0xd9340030, 0x0000100b    ; 03ca4: ds_store_b64 v11, v[16:17] offset:48
    dd 0x8c7e027e    ; 03cac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 03cb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e3d    ; 03cb4: s_and_b32 s2, s61, exec_lo
    dd 0xbfa10030    ; 03cb8: s_cbranch_scc0 48
    dd 0x3614c4ff, 0x00001000    ; 03cbc: v_and_b32_e32 v10, 0x1000, v98
    dd 0xbe82007e    ; 03cc4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03cc8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a1480    ; 03ccc: v_cmpx_ne_u32_e32 0, v10
    dd 0xcf411081, 0x00630083, 0x0b00630a    ; 03cd0: v_dual_add_nc_u32 v10, 1, v99 :: v_dual_lshlrev_b32 v11, 3, v99
    dd 0xbf870001    ; 03cdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec6030a    ; 03ce0: v_mov_b32_e32 v99, v10
    dd 0xd9340030, 0x0000060b    ; 03ce4: ds_store_b64 v11, v[6:7] offset:48
    dd 0x8c7e027e    ; 03cec: s_or_b32 exec_lo, exec_lo, s2
    dd 0x360cc4ff, 0x00002000    ; 03cf0: v_and_b32_e32 v6, 0x2000, v98
    dd 0xbe82007e    ; 03cf8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03cfc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 03d00: v_cmpx_ne_u32_e32 0, v6
    dd 0xcf411081, 0x00630083, 0x07006306    ; 03d04: v_dual_add_nc_u32 v6, 1, v99 :: v_dual_lshlrev_b32 v7, 3, v99
    dd 0xbf870001    ; 03d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60306    ; 03d14: v_mov_b32_e32 v99, v6
    dd 0xd9340030, 0x00000807    ; 03d18: ds_store_b64 v7, v[8:9] offset:48
    dd 0x8c7e027e    ; 03d20: s_or_b32 exec_lo, exec_lo, s2
    dd 0x360cc4ff, 0x00004000    ; 03d24: v_and_b32_e32 v6, 0x4000, v98
    dd 0xbe82007e    ; 03d2c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03d30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0c80    ; 03d34: v_cmpx_ne_u32_e32 0, v6
    dd 0xcf411081, 0x00630083, 0x07006306    ; 03d38: v_dual_add_nc_u32 v6, 1, v99 :: v_dual_lshlrev_b32 v7, 3, v99
    dd 0xbf870001    ; 03d44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7ec60306    ; 03d48: v_mov_b32_e32 v99, v6
    dd 0xd9340030, 0x00000207    ; 03d4c: ds_store_b64 v7, v[2:3] offset:48
    dd 0x8c7e027e    ; 03d54: s_or_b32 exec_lo, exec_lo, s2
    dd 0x3604c4ff, 0x00008000    ; 03d58: v_and_b32_e32 v2, 0x8000, v98
    dd 0xbe82007e    ; 03d60: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03d64: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 03d68: v_cmpx_ne_u32_e32 0, v2
    dd 0x3004c683    ; 03d6c: v_lshlrev_b32_e32 v2, 3, v99
    dd 0xd9340030, 0x00000402    ; 03d70: ds_store_b64 v2, v[4:5] offset:48
    dd 0x8c7e027e    ; 03d78: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 03d7c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03d80: s_barrier_signal -1
    dd 0x4a020301    ; 03d84: v_add_nc_u32_e32 v1, v1, v1
    dd 0xbec50080    ; 03d88: s_mov_b32 s69, 0
    dd 0x7c980004    ; 03d8c: v_cmp_gt_u32_e32 vcc_lo, s4, v0
    dd 0x84823e44    ; 03d90: s_lshl_b64 s[2:3], s[68:69], s62
    dd 0xbf870009    ; 03d94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84828302    ; 03d98: s_lshl_b64 s[2:3], s[2:3], 3
    dd 0xbfc70000    ; 03d9c: s_wait_kmcnt 0x0
    dd 0xa9820242    ; 03da0: s_add_nc_u64 s[2:3], s[66:67], s[2:3]
    dd 0x8b06016a    ; 03da4: s_and_b32 s6, vcc_lo, s1
    dd 0xbf94ffff    ; 03da8: s_barrier_wait 0xffff
    dd 0xd9d80830, 0x02000001    ; 03dac: ds_load_b64 v[2:3], v1 offset:2096
    dd 0xbe852006    ; 03db4: s_and_saveexec_b32 s5, s6
    dd 0xbfa50006    ; 03db8: s_cbranch_execz 6
    dd 0xd9d80030, 0x04000001    ; 03dbc: ds_load_b64 v[4:5], v1 offset:48
    dd 0xbfc60000    ; 03dc4: s_wait_dscnt 0x0
    dd 0xee06c002, 0x02090000, 0x00000000    ; 03dc8: global_store_b64 v0, v[4:5], s[2:3] scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 03dd4: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 03dd8: s_or_b32 exec_lo, exec_lo, s5
    dd 0x380200ff, 0x00000100    ; 03ddc: v_or_b32_e32 v1, 0x100, v0
    dd 0xbf8704a1    ; 03de4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c980204    ; 03de8: v_cmp_gt_u32_e32 vcc_lo, s4, v1
    dd 0x8b06016a    ; 03dec: s_and_b32 s6, vcc_lo, s1
    dd 0xbe852006    ; 03df0: s_and_saveexec_b32 s5, s6
    dd 0xbfa50004    ; 03df4: s_cbranch_execz 4
    dd 0xbfc60000    ; 03df8: s_wait_dscnt 0x0
    dd 0xee06c002, 0x01090000, 0x00080000    ; 03dfc: global_store_b64 v0, v[2:3], s[2:3] offset:2048 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 03e08: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 03e0c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbfc10000    ; 03e10: s_wait_storecnt 0x0
    dd 0xbfc60000    ; 03e14: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03e18: s_barrier_signal -1
    dd 0xbf94ffff    ; 03e1c: s_barrier_wait 0xffff
    dd 0xbe822000    ; 03e20: s_and_saveexec_b32 s2, s0
    dd 0xbfa5000e    ; 03e24: s_cbranch_execz 14
    dd 0x84828344    ; 03e28: s_lshl_b64 s[2:3], s[68:69], 3
    dd 0xbe84129f    ; 03e2c: s_bitset1_b32 s4, 31
    dd 0x8b007e01    ; 03e30: s_and_b32 s0, s1, exec_lo
    dd 0x9800ff04, 0x80000000    ; 03e34: s_cselect_b32 s0, s4, 0x80000000
    dd 0x9801c13b    ; 03e3c: s_cselect_b32 s1, s59, -1
    dd 0xcf208080, 0x00000000, 0x00000002    ; 03e40: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v0, s0
    dd 0x7e020201    ; 03e4c: v_mov_b32_e32 v1, s1
    dd 0xa9800240    ; 03e50: s_add_nc_u64 s[0:1], s[64:65], s[2:3]
    dd 0xee06c000, 0x00080000, 0x00000802    ; 03e54: global_store_b64 v2, v[0:1], s[0:1] offset:8 scope:SCOPE_DEV
    dd 0xbfb60003    ; 03e60: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03e64: s_endpgm
