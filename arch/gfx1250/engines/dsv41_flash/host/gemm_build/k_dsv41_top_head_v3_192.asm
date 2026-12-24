; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Target LM head, up to 192 rows per workgroup of 1024 threads. Arguments of k_dsv41_top_head.
; LDS 270336 B, kernarg 32 B, code 6376 B.
bits 64

    db 0x00, 0x20, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x20, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x20, 0x03, 0x00, 0x00
    db 0x07, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xf4102780, 0xf8000018    ; 0001c: s_load_b64 s[30:31], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 00024: s_wait_kmcnt 0x0
    dd 0xbf08831f    ; 00028: s_cmp_gt_u32 s31, 3
    dd 0x980280c1    ; 0002c: s_cselect_b32 s2, -1, 0
    dd 0x8103ff1e, 0xfffffbff    ; 00030: s_add_co_i32 s3, s30, 0xfffffbff
    dd 0xbf8704a9    ; 00038: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xbf0aff03, 0xfffffc00    ; 0003c: s_cmp_lt_u32 s3, 0xfffffc00
    dd 0x980380c1    ; 00044: s_cselect_b32 s3, -1, 0
    dd 0x8c020302    ; 00048: s_or_b32 s2, s2, s3
    dd 0xbf870009    ; 0004c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 00050: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa40622    ; 00054: s_cbranch_vccnz 1570
    dd 0x8102ff1e, 0x000000bf    ; 00058: s_add_co_i32 s2, s30, 0xbf
    dd 0x9303ff72, 0x0004000c    ; 00060: s_bfe_u32 s3, ttmp6, 0x4000c
    dd 0x8b02ff02, 0x0000ffff    ; 00068: s_and_b32 s2, s2, 0xffff
    dd 0x81038103    ; 00070: s_add_co_i32 s3, s3, 1
    dd 0x9602ff02, 0x0000aaab    ; 00074: s_mul_i32 s2, s2, 0xaaab
    dd 0x8b048f72    ; 0007c: s_and_b32 s4, ttmp6, 15
    dd 0x85089702    ; 00080: s_lshr_b32 s8, s2, 23
    dd 0x96030375    ; 00084: s_mul_i32 s3, ttmp9, s3
    dd 0xbe826508    ; 00088: s_cvt_f32_u32 s2, s8
    dd 0xb885199c    ; 0008c: s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81040304    ; 00090: s_add_co_i32 s4, s4, s3
    dd 0xbf068005    ; 00094: s_cmp_eq_u32 s5, 0
    dd 0xd6840002, 0x02010002    ; 00098: v_s_rcp_f32 s2, s2
    dd 0x98090475    ; 000a0: s_cselect_b32 s9, ttmp9, s4
    dd 0x81830880    ; 000a4: s_sub_co_i32 s3, 0, s8
    dd 0xbf870595    ; 000a8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa202ff02, 0x4f7ffffe    ; 000ac: s_mul_f32 s2, s2, 0x4f7ffffe
    dd 0xbe826702    ; 000b4: s_cvt_u32_f32 s2, s2
    dd 0xbf87049b    ; 000b8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x96030203    ; 000bc: s_mul_i32 s3, s3, s2
    dd 0x96830302    ; 000c0: s_mul_hi_u32 s3, s2, s3
    dd 0xbf870499    ; 000c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81020302    ; 000c8: s_add_co_i32 s2, s2, s3
    dd 0x96820209    ; 000cc: s_mul_hi_u32 s2, s9, s2
    dd 0xbf8704b9    ; 000d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x96030802    ; 000d4: s_mul_i32 s3, s2, s8
    dd 0x81048102    ; 000d8: s_add_co_i32 s4, s2, 1
    dd 0x81830309    ; 000dc: s_sub_co_i32 s3, s9, s3
    dd 0x81850803    ; 000e0: s_sub_co_i32 s5, s3, s8
    dd 0xbf090803    ; 000e4: s_cmp_ge_u32 s3, s8
    dd 0x98020204    ; 000e8: s_cselect_b32 s2, s4, s2
    dd 0x98030305    ; 000ec: s_cselect_b32 s3, s5, s3
    dd 0x81048102    ; 000f0: s_add_co_i32 s4, s2, 1
    dd 0xbf090803    ; 000f4: s_cmp_ge_u32 s3, s8
    dd 0xbe830080    ; 000f8: s_mov_b32 s3, 0
    dd 0x98210204    ; 000fc: s_cselect_b32 s33, s4, s2
    dd 0xbf870009    ; 00100: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf08ff21, 0x000001f8    ; 00104: s_cmp_gt_u32 s33, 0x1f8
    dd 0xbfa205f4    ; 0010c: s_cbranch_scc1 1524
    dd 0xbf850001    ; 00110: s_clause 0x1
    dd 0xf4104100, 0xf8000000    ; 00114: s_load_b128 s[4:7], s[0:1], 0x0 nv
    dd 0xf4102700, 0xf8000010    ; 0011c: s_load_b64 s[28:29], s[0:1], 0x10 nv
    dd 0xbfc50000    ; 00124: s_wait_xcnt 0x0
    dd 0x7e000500    ; 00128: v_readfirstlane_b32 s0, v0
    dd 0x9602ff21, 0x00050000    ; 0012c: s_mul_i32 s2, s33, 0x50000
    dd 0xbf8704a9    ; 00134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x84828102    ; 00138: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0x85148500    ; 0013c: s_lshr_b32 s20, s0, 5
    dd 0xbf068014    ; 00140: s_cmp_eq_u32 s20, 0
    dd 0x982a80c1    ; 00144: s_cselect_b32 s42, -1, 0
    dd 0xbf078014    ; 00148: s_cmp_lg_u32 s20, 0
    dd 0xbfc70000    ; 0014c: s_wait_kmcnt 0x0
    dd 0xa9a40206    ; 00150: s_add_nc_u64 s[36:37], s[6:7], s[2:3]
    dd 0xbfa20026    ; 00154: s_cbranch_scc1 38
    dd 0x8b01ff25, 0x01ffffff    ; 00158: s_and_b32 s1, s37, 0x1ffffff
    dd 0xbe990080    ; 00160: s_mov_b32 s25, 0
    dd 0xa9aeff24, 0x00000200    ; 00164: s_add_nc_u64 s[46:47], s[36:37], 0x200
    dd 0x8c1bff01, 0x80000000    ; 0016c: s_or_b32 s27, s1, 0x80000000
    dd 0xbe980081    ; 00174: s_mov_b32 s24, 1
    dd 0xbe9a0024    ; 00178: s_mov_b32 s26, s36
    dd 0xb0111400    ; 0017c: s_movk_i32 s17, 0x1400
    dd 0xbe9000c0    ; 00180: s_mov_b32 s16, 64
    dd 0xbe8f00ff, 0x01000000    ; 00184: s_mov_b32 s15, 0x1000000
    dd 0xbe8e00ff, 0x00400000    ; 0018c: s_mov_b32 s14, 0x400000
    dd 0xbe8d04a8    ; 00194: s_brev_b32 s13, 40
    dd 0xbe8c00ff, 0x07910000    ; 00198: s_mov_b32 s12, 0x7910000
    dd 0xbe920019    ; 001a0: s_mov_b32 s18, s25
    dd 0xbe930019    ; 001a4: s_mov_b32 s19, s25
    dd 0x8b01ff2f, 0x01ffffff    ; 001a8: s_and_b32 s1, s47, 0x1ffffff
    dd 0xd0710001, 0x7c100000, 0x7c7c0c18    ; 001b0: tensor_load_to_lds s[24:27], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 001bc: v_nop
    dd 0x8c2fff01, 0x80000000    ; 001c0: s_or_b32 s47, s1, 0x80000000
    dd 0xbead00ff, 0x00008400    ; 001c8: s_mov_b32 s45, 0x8400
    dd 0xbeac0018    ; 001d0: s_mov_b32 s44, s24
    dd 0xbe8d00ff, 0x13000000    ; 001d4: s_mov_b32 s13, 0x13000000
    dd 0xbfcb000a    ; 001dc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0c2c    ; 001e0: tensor_load_to_lds s[44:47], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 001ec: v_nop
    dd 0x96010821    ; 001f0: s_mul_i32 s1, s33, s8
    dd 0xbe860080    ; 001f4: s_mov_b32 s6, 0
    dd 0x81810109    ; 001f8: s_sub_co_i32 s1, s9, s1
    dd 0xbea30006    ; 001fc: s_mov_b32 s35, s6
    dd 0x9622ff01, 0x000000c0    ; 00200: s_mul_i32 s34, s1, 0xc0
    dd 0xb00c00c0    ; 00208: s_movk_i32 s12, 0xc0
    dd 0x8a81221e    ; 0020c: s_max_u32 s1, s30, s34
    dd 0xaa82ff22, 0x00002800    ; 00210: s_mul_u64 s[2:3], s[34:35], 0x2800
    dd 0x81812201    ; 00218: s_sub_co_i32 s1, s1, s34
    dd 0xa9a60204    ; 0021c: s_add_nc_u64 s[38:39], s[4:5], s[2:3]
    dd 0x8981ff01, 0x000000c0    ; 00220: s_min_u32 s1, s1, 0xc0
    dd 0xbf068114    ; 00228: s_cmp_eq_u32 s20, 1
    dd 0xbe900081    ; 0022c: s_mov_b32 s16, 1
    dd 0x982c80c1    ; 00230: s_cselect_b32 s44, -1, 0
    dd 0xbf078114    ; 00234: s_cmp_lg_u32 s20, 1
    dd 0xbfa20024    ; 00238: s_cbranch_scc1 36
    dd 0x8b02ff27, 0x01ffffff    ; 0023c: s_and_b32 s2, s39, 0x1ffffff
    dd 0xbe8e0080    ; 00244: s_mov_b32 s14, 0
    dd 0xbe9100ff, 0x00010800    ; 00248: s_mov_b32 s17, 0x10800
    dd 0x8c13ff02, 0x80000000    ; 00250: s_or_b32 s19, s2, 0x80000000
    dd 0xbe920026    ; 00258: s_mov_b32 s18, s38
    dd 0x840a9001    ; 0025c: s_lshl_b32 s10, s1, 16
    dd 0xb00d1400    ; 00260: s_movk_i32 s13, 0x1400
    dd 0xbe8b00ff, 0x01000000    ; 00264: s_mov_b32 s11, 0x1000000
    dd 0xbe8904a8    ; 0026c: s_brev_b32 s9, 40
    dd 0xbe8800ff, 0x07910000    ; 00270: s_mov_b32 s8, 0x7910000
    dd 0xbe8f000e    ; 00278: s_mov_b32 s15, s14
    dd 0xbfcb000a    ; 0027c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 00280: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 0028c: v_nop
    dd 0xa992ff26, 0x00000200    ; 00290: s_add_nc_u64 s[18:19], s[38:39], 0x200
    dd 0xbe9100ff, 0x00029400    ; 00298: s_mov_b32 s17, 0x29400
    dd 0x8b02ff13, 0x01ffffff    ; 002a0: s_and_b32 s2, s19, 0x1ffffff
    dd 0xbe8900ff, 0x13000000    ; 002a8: s_mov_b32 s9, 0x13000000
    dd 0x8c13ff02, 0x80000000    ; 002b0: s_or_b32 s19, s2, 0x80000000
    dd 0xbfcb000a    ; 002b8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0810    ; 002bc: tensor_load_to_lds s[16:19], s[8:15]
    dd 0x7e000000    ; 002c8: v_nop
    dd 0xcf452081, 0x0000008f, 0x65400001    ; 002cc: v_dual_lshlrev_b32 v1, 1, v0 :: v_dual_bitop2_b32 v101, 15, v0 bitop3:0x40
    dd 0x8b238714    ; 002d8: s_and_b32 s35, s20, 7
    dd 0x852b8800    ; 002dc: s_lshr_b32 s43, s0, 8
    dd 0x84008623    ; 002e0: s_lshl_b32 s0, s35, 6
    dd 0xca100080, 0x42420080    ; 002e4: v_dual_mov_b32 v66, 0 :: v_dual_mov_b32 v67, 0
    dd 0xd6570001, 0x00014101    ; 002ec: v_and_or_b32 v1, v1, 32, s0
    dd 0x9600ff2b, 0x00006300    ; 002f4: s_mul_i32 s0, s43, 0x6300
    dd 0xca100080, 0x44440080    ; 002fc: v_dual_mov_b32 v68, 0 :: v_dual_mov_b32 v69, 0
    dd 0xca100080, 0x46460080    ; 00304: v_dual_mov_b32 v70, 0 :: v_dual_mov_b32 v71, 0
    dd 0xbf870243    ; 0030c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xd60b0001, 0x0405ff65, 0x00000210    ; 00310: v_mad_u32_u24 v1, v101, 0x210, v1
    dd 0xca100080, 0x4a4a0080    ; 0031c: v_dual_mov_b32 v74, 0 :: v_dual_mov_b32 v75, 0
    dd 0xcf208080, 0x00000080, 0x4c000048    ; 00324: v_dual_mov_b32 v72, 0 :: v_dual_mov_b32 v76, 0
    dd 0x7e9a0280    ; 00330: v_mov_b32_e32 v77, 0
    dd 0xd6550062, 0x0405fe00, 0x00010800    ; 00334: v_add3_u32 v98, s0, 0x10800, v1
    dd 0x4ac602ff, 0x00008400    ; 00340: v_add_nc_u32_e32 v99, 0x8400, v1
    dd 0xca100080, 0x494e0080    ; 00348: v_dual_mov_b32 v73, 0 :: v_dual_mov_b32 v78, 0
    dd 0xbf870003    ; 00350: s_delay_alu instid0(VALU_DEP_3)
    dd 0xca200080, 0x4f64c4ff, 0x00018c00    ; 00354: v_dual_mov_b32 v79, 0 :: v_dual_add_nc_u32 v100, 0x18c00, v98
    dd 0xca100080, 0x50500080    ; 00360: v_dual_mov_b32 v80, 0 :: v_dual_mov_b32 v81, 0
    dd 0xca100080, 0x52520080    ; 00368: v_dual_mov_b32 v82, 0 :: v_dual_mov_b32 v83, 0
    dd 0xca100080, 0x54540080    ; 00370: v_dual_mov_b32 v84, 0 :: v_dual_mov_b32 v85, 0
    dd 0xca100080, 0x56560080    ; 00378: v_dual_mov_b32 v86, 0 :: v_dual_mov_b32 v87, 0
    dd 0xca100080, 0x58580080    ; 00380: v_dual_mov_b32 v88, 0 :: v_dual_mov_b32 v89, 0
    dd 0xca100080, 0x5a5a0080    ; 00388: v_dual_mov_b32 v90, 0 :: v_dual_mov_b32 v91, 0
    dd 0xca100080, 0x5c5c0080    ; 00390: v_dual_mov_b32 v92, 0 :: v_dual_mov_b32 v93, 0
    dd 0xca100080, 0x5e5e0080    ; 00398: v_dual_mov_b32 v94, 0 :: v_dual_mov_b32 v95, 0
    dd 0xca100080, 0x60600080    ; 003a0: v_dual_mov_b32 v96, 0 :: v_dual_mov_b32 v97, 0
    dd 0xca100080, 0x22220080    ; 003a8: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xca100080, 0x24240080    ; 003b0: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xca100080, 0x26260080    ; 003b8: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xca100080, 0x28280080    ; 003c0: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x2a2a0080    ; 003c8: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v43, 0
    dd 0xca100080, 0x2c2c0080    ; 003d0: v_dual_mov_b32 v44, 0 :: v_dual_mov_b32 v45, 0
    dd 0xca100080, 0x2e2e0080    ; 003d8: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 0
    dd 0xca100080, 0x30300080    ; 003e0: v_dual_mov_b32 v48, 0 :: v_dual_mov_b32 v49, 0
    dd 0xca100080, 0x32320080    ; 003e8: v_dual_mov_b32 v50, 0 :: v_dual_mov_b32 v51, 0
    dd 0xca100080, 0x34340080    ; 003f0: v_dual_mov_b32 v52, 0 :: v_dual_mov_b32 v53, 0
    dd 0xca100080, 0x36360080    ; 003f8: v_dual_mov_b32 v54, 0 :: v_dual_mov_b32 v55, 0
    dd 0xca100080, 0x38380080    ; 00400: v_dual_mov_b32 v56, 0 :: v_dual_mov_b32 v57, 0
    dd 0xca100080, 0x3a3a0080    ; 00408: v_dual_mov_b32 v58, 0 :: v_dual_mov_b32 v59, 0
    dd 0xca100080, 0x3c3c0080    ; 00410: v_dual_mov_b32 v60, 0 :: v_dual_mov_b32 v61, 0
    dd 0xca100080, 0x3e3e0080    ; 00418: v_dual_mov_b32 v62, 0 :: v_dual_mov_b32 v63, 0
    dd 0xca100080, 0x40400080    ; 00420: v_dual_mov_b32 v64, 0 :: v_dual_mov_b32 v65, 0
    dd 0xca100080, 0x02020080    ; 00428: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xca100080, 0x04040080    ; 00430: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0xca100080, 0x06060080    ; 00438: v_dual_mov_b32 v6, 0 :: v_dual_mov_b32 v7, 0
    dd 0xca100080, 0x08080080    ; 00440: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xca100080, 0x0a0a0080    ; 00448: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 00450: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0e0e0080    ; 00458: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10100080    ; 00460: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x12120080    ; 00468: v_dual_mov_b32 v18, 0 :: v_dual_mov_b32 v19, 0
    dd 0xca100080, 0x14140080    ; 00470: v_dual_mov_b32 v20, 0 :: v_dual_mov_b32 v21, 0
    dd 0xca100080, 0x16160080    ; 00478: v_dual_mov_b32 v22, 0 :: v_dual_mov_b32 v23, 0
    dd 0xca100080, 0x18180080    ; 00480: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v25, 0
    dd 0xca100080, 0x1a1a0080    ; 00488: v_dual_mov_b32 v26, 0 :: v_dual_mov_b32 v27, 0
    dd 0xca100080, 0x1c1c0080    ; 00490: v_dual_mov_b32 v28, 0 :: v_dual_mov_b32 v29, 0
    dd 0xca100080, 0x1e1e0080    ; 00498: v_dual_mov_b32 v30, 0 :: v_dual_mov_b32 v31, 0
    dd 0xca100080, 0x20200080    ; 004a0: v_dual_mov_b32 v32, 0 :: v_dual_mov_b32 v33, 0
    dd 0xbe9500ff, 0x00010800    ; 004a8: s_mov_b32 s21, 0x10800
    dd 0xbe9100ff, 0x00008400    ; 004b0: s_mov_b32 s17, 0x8400
    dd 0xbea80180    ; 004b8: s_mov_b64 s[40:41], 0
    dd 0xbead0084    ; 004bc: s_mov_b32 s45, 4
    dd 0xb0051400    ; 004c0: s_movk_i32 s5, 0x1400
    dd 0xbe8400c0    ; 004c4: s_mov_b32 s4, 64
    dd 0xbe8300ff, 0x01000000    ; 004c8: s_mov_b32 s3, 0x1000000
    dd 0xbe8200ff, 0x00400000    ; 004d0: s_mov_b32 s2, 0x400000
    dd 0xbe8000ff, 0x07910000    ; 004d8: s_mov_b32 s0, 0x7910000
    dd 0xbe9900ff, 0x00029400    ; 004e0: s_mov_b32 s25, 0x29400
    dd 0x840a9001    ; 004e8: s_lshl_b32 s10, s1, 16
    dd 0xbeae0006    ; 004ec: s_mov_b32 s46, s6
    dd 0xbfa00056    ; 004f0: s_branch 86
    dd 0x812e842e    ; 004f4: s_add_co_i32 s46, s46, 4
    dd 0xca100163, 0x7e7e0164    ; 004f8: v_dual_mov_b32 v126, v99 :: v_dual_mov_b32 v127, v100
    dd 0xdbfc0000, 0x6600007f    ; 00500: ds_load_b128 v[102:105], v127
    dd 0xdbfc0010, 0x6a00007f    ; 00508: ds_load_b128 v[106:109], v127 offset:16
    dd 0xdbfc0000, 0x6e00007e    ; 00510: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 00518: ds_load_b128 v[114:117], v126 offset:16
    dd 0xdbfc2110, 0x7a00007f    ; 00520: ds_load_b128 v[122:125], v127 offset:8464
    dd 0xdbfc2100, 0x7600007f    ; 00528: ds_load_b128 v[118:121], v127 offset:8448
    dd 0xbfc60002    ; 00530: s_wait_dscnt 0x2
    dd 0xcc620042, 0x1d0add66    ; 00534: v_wmma_f32_16x16x32_bf16 v[66:73], v[102:109], v[110:117], v[66:73]
    dd 0xbfc60000    ; 0053c: s_wait_dscnt 0x0
    dd 0xcc620022, 0x1c8add76    ; 00540: v_wmma_f32_16x16x32_bf16 v[34:41], v[118:125], v[110:117], v[34:41]
    dd 0xdbfc2110, 0x7200007e    ; 00548: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 00550: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00558: s_wait_dscnt 0x0
    dd 0xcc62004a, 0x1d2add66    ; 0055c: v_wmma_f32_16x16x32_bf16 v[74:81], v[102:109], v[110:117], v[74:81]
    dd 0xcc62002a, 0x1caadd76    ; 00564: v_wmma_f32_16x16x32_bf16 v[42:49], v[118:125], v[110:117], v[42:49]
    dd 0xdbfc4210, 0x7200007e    ; 0056c: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00574: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 0057c: s_wait_dscnt 0x0
    dd 0xcc620052, 0x1d4add66    ; 00580: v_wmma_f32_16x16x32_bf16 v[82:89], v[102:109], v[110:117], v[82:89]
    dd 0xcc620032, 0x1ccadd76    ; 00588: v_wmma_f32_16x16x32_bf16 v[50:57], v[118:125], v[110:117], v[50:57]
    dd 0xdbfc6310, 0x7200007e    ; 00590: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00598: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 005a0: s_wait_dscnt 0x0
    dd 0xcc62005a, 0x1d6add66    ; 005a4: v_wmma_f32_16x16x32_bf16 v[90:97], v[102:109], v[110:117], v[90:97]
    dd 0xcc62003a, 0x1ceadd76    ; 005ac: v_wmma_f32_16x16x32_bf16 v[58:65], v[118:125], v[110:117], v[58:65]
    dd 0xdbfc4200, 0x6600007f    ; 005b4: ds_load_b128 v[102:105], v127 offset:16896
    dd 0xdbfc4210, 0x6a00007f    ; 005bc: ds_load_b128 v[106:109], v127 offset:16912
    dd 0xdbfc0000, 0x6e00007e    ; 005c4: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 005cc: ds_load_b128 v[114:117], v126 offset:16
    dd 0xa9a8ff28, 0x00000800    ; 005d4: s_add_nc_u64 s[40:41], s[40:41], 0x800
    dd 0x812d842d    ; 005dc: s_add_co_i32 s45, s45, 4
    dd 0xbf06ff28, 0x00002800    ; 005e0: s_cmp_eq_u32 s40, 0x2800
    dd 0xbfc60000    ; 005e8: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0add66    ; 005ec: v_wmma_f32_16x16x32_bf16 v[2:9], v[102:109], v[110:117], v[2:9]
    dd 0xdbfc2110, 0x7200007e    ; 005f4: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 005fc: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00604: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2add66    ; 00608: v_wmma_f32_16x16x32_bf16 v[10:17], v[102:109], v[110:117], v[10:17]
    dd 0xdbfc4210, 0x7200007e    ; 00610: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00618: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 00620: s_wait_dscnt 0x0
    dd 0xcc620012, 0x1c4add66    ; 00624: v_wmma_f32_16x16x32_bf16 v[18:25], v[102:109], v[110:117], v[18:25]
    dd 0xdbfc6310, 0x7200007e    ; 0062c: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00634: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 0063c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6add66    ; 00640: v_wmma_f32_16x16x32_bf16 v[26:33], v[102:109], v[110:117], v[26:33]
    dd 0xbfa201e6    ; 00648: s_cbranch_scc1 486
    dd 0x8b017e2a    ; 0064c: s_and_b32 s1, s42, exec_lo
    dd 0xbfa20006    ; 00650: s_cbranch_scc1 6
    dd 0x8b6a2c7e    ; 00654: s_and_b32 vcc_lo, exec_lo, s44
    dd 0xbfa30010    ; 00658: s_cbranch_vccz 16
    dd 0xbf068028    ; 0065c: s_cmp_eq_u32 s40, 0
    dd 0xbfa20008    ; 00660: s_cbranch_scc1 8
    dd 0xbfcb0000    ; 00664: s_wait_tensorcnt 0x0
    dd 0xbfa0000c    ; 00668: s_branch 12
    dd 0xbf068028    ; 0066c: s_cmp_eq_u32 s40, 0
    dd 0xbfa20007    ; 00670: s_cbranch_scc1 7
    dd 0xbfcb0000    ; 00674: s_wait_tensorcnt 0x0
    dd 0x8b6a2c7e    ; 00678: s_and_b32 vcc_lo, exec_lo, s44
    dd 0xbfa30007    ; 0067c: s_cbranch_vccz 7
    dd 0xbfa0fff6    ; 00680: s_branch 65526
    dd 0xbfcb0001    ; 00684: s_wait_tensorcnt 0x1
    dd 0xbeaf0080    ; 00688: s_mov_b32 s47, 0
    dd 0xbfa00004    ; 0068c: s_branch 4
    dd 0xbfcb0001    ; 00690: s_wait_tensorcnt 0x1
    dd 0x8b6a2c7e    ; 00694: s_and_b32 vcc_lo, exec_lo, s44
    dd 0xbfa4fff0    ; 00698: s_cbranch_vccnz 65520
    dd 0xbeaf0028    ; 0069c: s_mov_b32 s47, s40
    dd 0xbe804ec1    ; 006a0: s_barrier_signal -1
    dd 0xbf06802f    ; 006a4: s_cmp_eq_u32 s47, 0
    dd 0xbf94ffff    ; 006a8: s_barrier_wait 0xffff
    dd 0xbfa2001a    ; 006ac: s_cbranch_scc1 26
    dd 0x8108c32d    ; 006b0: s_add_co_i32 s8, s45, -3
    dd 0x8b017e2a    ; 006b4: s_and_b32 s1, s42, exec_lo
    dd 0xbfa2018b    ; 006b8: s_cbranch_scc1 395
    dd 0x8b012c7e    ; 006bc: s_and_b32 s1, exec_lo, s44
    dd 0xbfa10015    ; 006c0: s_cbranch_scc0 21
    dd 0xa98e2826    ; 006c4: s_add_nc_u64 s[14:15], s[38:39], s[40:41]
    dd 0x84019808    ; 006c8: s_lshl_b32 s1, s8, 24
    dd 0xa99aff0e, 0x00000200    ; 006cc: s_add_nc_u64 s[26:27], s[14:15], 0x200
    dd 0xbe980010    ; 006d4: s_mov_b32 s24, s16
    dd 0x8b07ff1b, 0x01ffffff    ; 006d8: s_and_b32 s7, s27, 0x1ffffff
    dd 0x818901ff, 0x14000000    ; 006e0: s_sub_co_i32 s9, 0x14000000, s1
    dd 0x8c1bff07, 0x80000000    ; 006e8: s_or_b32 s27, s7, 0x80000000
    dd 0xbe880000    ; 006f0: s_mov_b32 s8, s0
    dd 0xbe8b0003    ; 006f4: s_mov_b32 s11, s3
    dd 0xbe8d0005    ; 006f8: s_mov_b32 s13, s5
    dd 0xbe8e0006    ; 006fc: s_mov_b32 s14, s6
    dd 0xbe8f0006    ; 00700: s_mov_b32 s15, s6
    dd 0xbfcb000a    ; 00704: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 00708: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 00714: v_nop
    dd 0xca100101, 0x7e7e0162    ; 00718: v_dual_mov_b32 v126, v1 :: v_dual_mov_b32 v127, v98
    dd 0xdbfc0000, 0x6600007f    ; 00720: ds_load_b128 v[102:105], v127
    dd 0xdbfc0010, 0x6a00007f    ; 00728: ds_load_b128 v[106:109], v127 offset:16
    dd 0xdbfc0000, 0x6e00007e    ; 00730: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 00738: ds_load_b128 v[114:117], v126 offset:16
    dd 0xdbfc2110, 0x7a00007f    ; 00740: ds_load_b128 v[122:125], v127 offset:8464
    dd 0xdbfc2100, 0x7600007f    ; 00748: ds_load_b128 v[118:121], v127 offset:8448
    dd 0xbfc60002    ; 00750: s_wait_dscnt 0x2
    dd 0xcc620042, 0x1d0add66    ; 00754: v_wmma_f32_16x16x32_bf16 v[66:73], v[102:109], v[110:117], v[66:73]
    dd 0xbfc60000    ; 0075c: s_wait_dscnt 0x0
    dd 0xcc620022, 0x1c8add76    ; 00760: v_wmma_f32_16x16x32_bf16 v[34:41], v[118:125], v[110:117], v[34:41]
    dd 0xdbfc2110, 0x7200007e    ; 00768: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 00770: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00778: s_wait_dscnt 0x0
    dd 0xcc62004a, 0x1d2add66    ; 0077c: v_wmma_f32_16x16x32_bf16 v[74:81], v[102:109], v[110:117], v[74:81]
    dd 0xcc62002a, 0x1caadd76    ; 00784: v_wmma_f32_16x16x32_bf16 v[42:49], v[118:125], v[110:117], v[42:49]
    dd 0xdbfc4210, 0x7200007e    ; 0078c: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00794: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 0079c: s_wait_dscnt 0x0
    dd 0xcc620052, 0x1d4add66    ; 007a0: v_wmma_f32_16x16x32_bf16 v[82:89], v[102:109], v[110:117], v[82:89]
    dd 0xcc620032, 0x1ccadd76    ; 007a8: v_wmma_f32_16x16x32_bf16 v[50:57], v[118:125], v[110:117], v[50:57]
    dd 0xdbfc6310, 0x7200007e    ; 007b0: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 007b8: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 007c0: s_wait_dscnt 0x0
    dd 0xcc62005a, 0x1d6add66    ; 007c4: v_wmma_f32_16x16x32_bf16 v[90:97], v[102:109], v[110:117], v[90:97]
    dd 0xcc62003a, 0x1ceadd76    ; 007cc: v_wmma_f32_16x16x32_bf16 v[58:65], v[118:125], v[110:117], v[58:65]
    dd 0xdbfc4200, 0x6600007f    ; 007d4: ds_load_b128 v[102:105], v127 offset:16896
    dd 0xdbfc4210, 0x6a00007f    ; 007dc: ds_load_b128 v[106:109], v127 offset:16912
    dd 0xdbfc0000, 0x6e00007e    ; 007e4: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 007ec: ds_load_b128 v[114:117], v126 offset:16
    dd 0x8b017e2a    ; 007f4: s_and_b32 s1, s42, exec_lo
    dd 0xbfc60000    ; 007f8: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0add66    ; 007fc: v_wmma_f32_16x16x32_bf16 v[2:9], v[102:109], v[110:117], v[2:9]
    dd 0xdbfc2110, 0x7200007e    ; 00804: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 0080c: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00814: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2add66    ; 00818: v_wmma_f32_16x16x32_bf16 v[10:17], v[102:109], v[110:117], v[10:17]
    dd 0xdbfc4210, 0x7200007e    ; 00820: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00828: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 00830: s_wait_dscnt 0x0
    dd 0xcc620012, 0x1c4add66    ; 00834: v_wmma_f32_16x16x32_bf16 v[18:25], v[102:109], v[110:117], v[18:25]
    dd 0xdbfc6310, 0x7200007e    ; 0083c: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00844: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 0084c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6add66    ; 00850: v_wmma_f32_16x16x32_bf16 v[26:33], v[102:109], v[110:117], v[26:33]
    dd 0xbfa200ee    ; 00858: s_cbranch_scc1 238
    dd 0x8b012c7e    ; 0085c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa10001    ; 00860: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00864: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00868: s_barrier_signal -1
    dd 0x8108c22d    ; 0086c: s_add_co_i32 s8, s45, -2
    dd 0x8b017e2a    ; 00870: s_and_b32 s1, s42, exec_lo
    dd 0xbf94ffff    ; 00874: s_barrier_wait 0xffff
    dd 0xbfa200ea    ; 00878: s_cbranch_scc1 234
    dd 0x8b012c7e    ; 0087c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa10015    ; 00880: s_cbranch_scc0 21
    dd 0xa98e2826    ; 00884: s_add_nc_u64 s[14:15], s[38:39], s[40:41]
    dd 0x84019808    ; 00888: s_lshl_b32 s1, s8, 24
    dd 0xa996ff0e, 0x00000400    ; 0088c: s_add_nc_u64 s[22:23], s[14:15], 0x400
    dd 0xbe940010    ; 00894: s_mov_b32 s20, s16
    dd 0x8b07ff17, 0x01ffffff    ; 00898: s_and_b32 s7, s23, 0x1ffffff
    dd 0x818901ff, 0x14000000    ; 008a0: s_sub_co_i32 s9, 0x14000000, s1
    dd 0x8c17ff07, 0x80000000    ; 008a8: s_or_b32 s23, s7, 0x80000000
    dd 0xbe880000    ; 008b0: s_mov_b32 s8, s0
    dd 0xbe8b0003    ; 008b4: s_mov_b32 s11, s3
    dd 0xbe8d0005    ; 008b8: s_mov_b32 s13, s5
    dd 0xbe8e0006    ; 008bc: s_mov_b32 s14, s6
    dd 0xbe8f0006    ; 008c0: s_mov_b32 s15, s6
    dd 0xbfcb000a    ; 008c4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0814    ; 008c8: tensor_load_to_lds s[20:23], s[8:15]
    dd 0x7e000000    ; 008d4: v_nop
    dd 0xca100163, 0x7e7e0164    ; 008d8: v_dual_mov_b32 v126, v99 :: v_dual_mov_b32 v127, v100
    dd 0xdbfc0000, 0x6600007f    ; 008e0: ds_load_b128 v[102:105], v127
    dd 0xdbfc0010, 0x6a00007f    ; 008e8: ds_load_b128 v[106:109], v127 offset:16
    dd 0xdbfc0000, 0x6e00007e    ; 008f0: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 008f8: ds_load_b128 v[114:117], v126 offset:16
    dd 0xdbfc2110, 0x7a00007f    ; 00900: ds_load_b128 v[122:125], v127 offset:8464
    dd 0xdbfc2100, 0x7600007f    ; 00908: ds_load_b128 v[118:121], v127 offset:8448
    dd 0xbfc60002    ; 00910: s_wait_dscnt 0x2
    dd 0xcc620042, 0x1d0add66    ; 00914: v_wmma_f32_16x16x32_bf16 v[66:73], v[102:109], v[110:117], v[66:73]
    dd 0xbfc60000    ; 0091c: s_wait_dscnt 0x0
    dd 0xcc620022, 0x1c8add76    ; 00920: v_wmma_f32_16x16x32_bf16 v[34:41], v[118:125], v[110:117], v[34:41]
    dd 0xdbfc2110, 0x7200007e    ; 00928: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 00930: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00938: s_wait_dscnt 0x0
    dd 0xcc62004a, 0x1d2add66    ; 0093c: v_wmma_f32_16x16x32_bf16 v[74:81], v[102:109], v[110:117], v[74:81]
    dd 0xcc62002a, 0x1caadd76    ; 00944: v_wmma_f32_16x16x32_bf16 v[42:49], v[118:125], v[110:117], v[42:49]
    dd 0xdbfc4210, 0x7200007e    ; 0094c: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00954: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 0095c: s_wait_dscnt 0x0
    dd 0xcc620052, 0x1d4add66    ; 00960: v_wmma_f32_16x16x32_bf16 v[82:89], v[102:109], v[110:117], v[82:89]
    dd 0xcc620032, 0x1ccadd76    ; 00968: v_wmma_f32_16x16x32_bf16 v[50:57], v[118:125], v[110:117], v[50:57]
    dd 0xdbfc6310, 0x7200007e    ; 00970: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00978: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 00980: s_wait_dscnt 0x0
    dd 0xcc62005a, 0x1d6add66    ; 00984: v_wmma_f32_16x16x32_bf16 v[90:97], v[102:109], v[110:117], v[90:97]
    dd 0xcc62003a, 0x1ceadd76    ; 0098c: v_wmma_f32_16x16x32_bf16 v[58:65], v[118:125], v[110:117], v[58:65]
    dd 0xdbfc4200, 0x6600007f    ; 00994: ds_load_b128 v[102:105], v127 offset:16896
    dd 0xdbfc4210, 0x6a00007f    ; 0099c: ds_load_b128 v[106:109], v127 offset:16912
    dd 0xdbfc0000, 0x6e00007e    ; 009a4: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 009ac: ds_load_b128 v[114:117], v126 offset:16
    dd 0x8b017e2a    ; 009b4: s_and_b32 s1, s42, exec_lo
    dd 0xbfc60000    ; 009b8: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0add66    ; 009bc: v_wmma_f32_16x16x32_bf16 v[2:9], v[102:109], v[110:117], v[2:9]
    dd 0xdbfc2110, 0x7200007e    ; 009c4: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 009cc: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 009d4: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2add66    ; 009d8: v_wmma_f32_16x16x32_bf16 v[10:17], v[102:109], v[110:117], v[10:17]
    dd 0xdbfc4210, 0x7200007e    ; 009e0: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 009e8: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 009f0: s_wait_dscnt 0x0
    dd 0xcc620012, 0x1c4add66    ; 009f4: v_wmma_f32_16x16x32_bf16 v[18:25], v[102:109], v[110:117], v[18:25]
    dd 0xdbfc6310, 0x7200007e    ; 009fc: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00a04: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 00a0c: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6add66    ; 00a10: v_wmma_f32_16x16x32_bf16 v[26:33], v[102:109], v[110:117], v[26:33]
    dd 0xbfa20097    ; 00a18: s_cbranch_scc1 151
    dd 0x8b012c7e    ; 00a1c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa10001    ; 00a20: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00a24: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00a28: s_barrier_signal -1
    dd 0x8108c12d    ; 00a2c: s_add_co_i32 s8, s45, -1
    dd 0x8b017e2a    ; 00a30: s_and_b32 s1, s42, exec_lo
    dd 0xbf94ffff    ; 00a34: s_barrier_wait 0xffff
    dd 0xbfa20093    ; 00a38: s_cbranch_scc1 147
    dd 0x8b012c7e    ; 00a3c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa10015    ; 00a40: s_cbranch_scc0 21
    dd 0xa98e2826    ; 00a44: s_add_nc_u64 s[14:15], s[38:39], s[40:41]
    dd 0x84019808    ; 00a48: s_lshl_b32 s1, s8, 24
    dd 0xa99aff0e, 0x00000600    ; 00a4c: s_add_nc_u64 s[26:27], s[14:15], 0x600
    dd 0xbe980010    ; 00a54: s_mov_b32 s24, s16
    dd 0x8b07ff1b, 0x01ffffff    ; 00a58: s_and_b32 s7, s27, 0x1ffffff
    dd 0x818901ff, 0x14000000    ; 00a60: s_sub_co_i32 s9, 0x14000000, s1
    dd 0x8c1bff07, 0x80000000    ; 00a68: s_or_b32 s27, s7, 0x80000000
    dd 0xbe880000    ; 00a70: s_mov_b32 s8, s0
    dd 0xbe8b0003    ; 00a74: s_mov_b32 s11, s3
    dd 0xbe8d0005    ; 00a78: s_mov_b32 s13, s5
    dd 0xbe8e0006    ; 00a7c: s_mov_b32 s14, s6
    dd 0xbe8f0006    ; 00a80: s_mov_b32 s15, s6
    dd 0xbfcb000a    ; 00a84: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0818    ; 00a88: tensor_load_to_lds s[24:27], s[8:15]
    dd 0x7e000000    ; 00a94: v_nop
    dd 0xca100101, 0x7e7e0162    ; 00a98: v_dual_mov_b32 v126, v1 :: v_dual_mov_b32 v127, v98
    dd 0xdbfc0000, 0x6600007f    ; 00aa0: ds_load_b128 v[102:105], v127
    dd 0xdbfc0010, 0x6a00007f    ; 00aa8: ds_load_b128 v[106:109], v127 offset:16
    dd 0xdbfc0000, 0x6e00007e    ; 00ab0: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 00ab8: ds_load_b128 v[114:117], v126 offset:16
    dd 0xdbfc2110, 0x7a00007f    ; 00ac0: ds_load_b128 v[122:125], v127 offset:8464
    dd 0xdbfc2100, 0x7600007f    ; 00ac8: ds_load_b128 v[118:121], v127 offset:8448
    dd 0xbfc60002    ; 00ad0: s_wait_dscnt 0x2
    dd 0xcc620042, 0x1d0add66    ; 00ad4: v_wmma_f32_16x16x32_bf16 v[66:73], v[102:109], v[110:117], v[66:73]
    dd 0xbfc60000    ; 00adc: s_wait_dscnt 0x0
    dd 0xcc620022, 0x1c8add76    ; 00ae0: v_wmma_f32_16x16x32_bf16 v[34:41], v[118:125], v[110:117], v[34:41]
    dd 0xdbfc2110, 0x7200007e    ; 00ae8: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 00af0: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00af8: s_wait_dscnt 0x0
    dd 0xcc62004a, 0x1d2add66    ; 00afc: v_wmma_f32_16x16x32_bf16 v[74:81], v[102:109], v[110:117], v[74:81]
    dd 0xcc62002a, 0x1caadd76    ; 00b04: v_wmma_f32_16x16x32_bf16 v[42:49], v[118:125], v[110:117], v[42:49]
    dd 0xdbfc4210, 0x7200007e    ; 00b0c: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00b14: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 00b1c: s_wait_dscnt 0x0
    dd 0xcc620052, 0x1d4add66    ; 00b20: v_wmma_f32_16x16x32_bf16 v[82:89], v[102:109], v[110:117], v[82:89]
    dd 0xcc620032, 0x1ccadd76    ; 00b28: v_wmma_f32_16x16x32_bf16 v[50:57], v[118:125], v[110:117], v[50:57]
    dd 0xdbfc6310, 0x7200007e    ; 00b30: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00b38: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 00b40: s_wait_dscnt 0x0
    dd 0xcc62005a, 0x1d6add66    ; 00b44: v_wmma_f32_16x16x32_bf16 v[90:97], v[102:109], v[110:117], v[90:97]
    dd 0xcc62003a, 0x1ceadd76    ; 00b4c: v_wmma_f32_16x16x32_bf16 v[58:65], v[118:125], v[110:117], v[58:65]
    dd 0xdbfc4200, 0x6600007f    ; 00b54: ds_load_b128 v[102:105], v127 offset:16896
    dd 0xdbfc4210, 0x6a00007f    ; 00b5c: ds_load_b128 v[106:109], v127 offset:16912
    dd 0xdbfc0000, 0x6e00007e    ; 00b64: ds_load_b128 v[110:113], v126
    dd 0xdbfc0010, 0x7200007e    ; 00b6c: ds_load_b128 v[114:117], v126 offset:16
    dd 0x8b017e2a    ; 00b74: s_and_b32 s1, s42, exec_lo
    dd 0xbfc60000    ; 00b78: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0add66    ; 00b7c: v_wmma_f32_16x16x32_bf16 v[2:9], v[102:109], v[110:117], v[2:9]
    dd 0xdbfc2110, 0x7200007e    ; 00b84: ds_load_b128 v[114:117], v126 offset:8464
    dd 0xdbfc2100, 0x6e00007e    ; 00b8c: ds_load_b128 v[110:113], v126 offset:8448
    dd 0xbfc60000    ; 00b94: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2add66    ; 00b98: v_wmma_f32_16x16x32_bf16 v[10:17], v[102:109], v[110:117], v[10:17]
    dd 0xdbfc4210, 0x7200007e    ; 00ba0: ds_load_b128 v[114:117], v126 offset:16912
    dd 0xdbfc4200, 0x6e00007e    ; 00ba8: ds_load_b128 v[110:113], v126 offset:16896
    dd 0xbfc60000    ; 00bb0: s_wait_dscnt 0x0
    dd 0xcc620012, 0x1c4add66    ; 00bb4: v_wmma_f32_16x16x32_bf16 v[18:25], v[102:109], v[110:117], v[18:25]
    dd 0xdbfc6310, 0x7200007e    ; 00bbc: ds_load_b128 v[114:117], v126 offset:25360
    dd 0xdbfc6300, 0x6e00007e    ; 00bc4: ds_load_b128 v[110:113], v126 offset:25344
    dd 0xbfc60000    ; 00bcc: s_wait_dscnt 0x0
    dd 0xcc62001a, 0x1c6add66    ; 00bd0: v_wmma_f32_16x16x32_bf16 v[26:33], v[102:109], v[110:117], v[26:33]
    dd 0xbfa2003f    ; 00bd8: s_cbranch_scc1 63
    dd 0x8b012c7e    ; 00bdc: s_and_b32 s1, exec_lo, s44
    dd 0xbfa10001    ; 00be0: s_cbranch_scc0 1
    dd 0xbfcb0000    ; 00be4: s_wait_tensorcnt 0x0
    dd 0xbe804ec1    ; 00be8: s_barrier_signal -1
    dd 0xbf07ff2f, 0x00002000    ; 00bec: s_cmp_lg_u32 s47, 0x2000
    dd 0xbf94ffff    ; 00bf4: s_barrier_wait 0xffff
    dd 0xbfa1fe3e    ; 00bf8: s_cbranch_scc0 65086
    dd 0x8b017e2a    ; 00bfc: s_and_b32 s1, s42, exec_lo
    dd 0xbfa2004d    ; 00c00: s_cbranch_scc1 77
    dd 0x812e842e    ; 00c04: s_add_co_i32 s46, s46, 4
    dd 0x8b012c7e    ; 00c08: s_and_b32 s1, exec_lo, s44
    dd 0xbfa1fe3a    ; 00c0c: s_cbranch_scc0 65082
    dd 0xbfa0005e    ; 00c10: s_branch 94
    dd 0xbfcb0000    ; 00c14: s_wait_tensorcnt 0x0
    dd 0x8b012c7e    ; 00c18: s_and_b32 s1, exec_lo, s44
    dd 0xbfa2ff11    ; 00c1c: s_cbranch_scc1 65297
    dd 0xbfa0ff11    ; 00c20: s_branch 65297
    dd 0xa98e2824    ; 00c24: s_add_nc_u64 s[14:15], s[36:37], s[40:41]
    dd 0x84079808    ; 00c28: s_lshl_b32 s7, s8, 24
    dd 0xa9b2ff0e, 0x00000400    ; 00c2c: s_add_nc_u64 s[50:51], s[14:15], 0x400
    dd 0xbeb00010    ; 00c34: s_mov_b32 s48, s16
    dd 0x8b01ff33, 0x01ffffff    ; 00c38: s_and_b32 s1, s51, 0x1ffffff
    dd 0xbeb10006    ; 00c40: s_mov_b32 s49, s6
    dd 0x8c33ff01, 0x80000000    ; 00c44: s_or_b32 s51, s1, 0x80000000
    dd 0x818107ff, 0x14000000    ; 00c4c: s_sub_co_i32 s1, 0x14000000, s7
    dd 0xbe870006    ; 00c54: s_mov_b32 s7, s6
    dd 0xbfcb000a    ; 00c58: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0030    ; 00c5c: tensor_load_to_lds s[48:51], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00c68: v_nop
    dd 0x8b012c7e    ; 00c6c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa2ff04    ; 00c70: s_cbranch_scc1 65284
    dd 0xbfa0ff18    ; 00c74: s_branch 65304
    dd 0xbfcb0000    ; 00c78: s_wait_tensorcnt 0x0
    dd 0x8b012c7e    ; 00c7c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa2ff68    ; 00c80: s_cbranch_scc1 65384
    dd 0xbfa0ff68    ; 00c84: s_branch 65384
    dd 0xa98e2824    ; 00c88: s_add_nc_u64 s[14:15], s[36:37], s[40:41]
    dd 0x84019808    ; 00c8c: s_lshl_b32 s1, s8, 24
    dd 0xa992ff0e, 0x00000600    ; 00c90: s_add_nc_u64 s[18:19], s[14:15], 0x600
    dd 0x818101ff, 0x14000000    ; 00c98: s_sub_co_i32 s1, 0x14000000, s1
    dd 0x8b07ff13, 0x01ffffff    ; 00ca0: s_and_b32 s7, s19, 0x1ffffff
    dd 0xbf870009    ; 00ca8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c13ff07, 0x80000000    ; 00cac: s_or_b32 s19, s7, 0x80000000
    dd 0xbe870006    ; 00cb4: s_mov_b32 s7, s6
    dd 0xbfcb000a    ; 00cb8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 00cbc: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00cc8: v_nop
    dd 0x8b012c7e    ; 00ccc: s_and_b32 s1, exec_lo, s44
    dd 0xbfa2ff5c    ; 00cd0: s_cbranch_scc1 65372
    dd 0xbfa0ff70    ; 00cd4: s_branch 65392
    dd 0xbfcb0000    ; 00cd8: s_wait_tensorcnt 0x0
    dd 0x8b012c7e    ; 00cdc: s_and_b32 s1, exec_lo, s44
    dd 0xbfa2ffc0    ; 00ce0: s_cbranch_scc1 65472
    dd 0xbfa0ffc0    ; 00ce4: s_branch 65472
    dd 0xa98e2824    ; 00ce8: s_add_nc_u64 s[14:15], s[36:37], s[40:41]
    dd 0x84019808    ; 00cec: s_lshl_b32 s1, s8, 24
    dd 0xa992ff0e, 0x00000200    ; 00cf0: s_add_nc_u64 s[18:19], s[14:15], 0x200
    dd 0x818101ff, 0x14000000    ; 00cf8: s_sub_co_i32 s1, 0x14000000, s1
    dd 0x8b07ff13, 0x01ffffff    ; 00d00: s_and_b32 s7, s19, 0x1ffffff
    dd 0xbf870009    ; 00d08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c13ff07, 0x80000000    ; 00d0c: s_or_b32 s19, s7, 0x80000000
    dd 0xbe870006    ; 00d14: s_mov_b32 s7, s6
    dd 0xbfcb000a    ; 00d18: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 00d1c: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d28: v_nop
    dd 0x8b012c7e    ; 00d2c: s_and_b32 s1, exec_lo, s44
    dd 0xbfa2fe64    ; 00d30: s_cbranch_scc1 65124
    dd 0xbfa0fe78    ; 00d34: s_branch 65144
    dd 0xa9882824    ; 00d38: s_add_nc_u64 s[8:9], s[36:37], s[40:41]
    dd 0x8407982d    ; 00d3c: s_lshl_b32 s7, s45, 24
    dd 0xa9b2ff08, 0x00000800    ; 00d40: s_add_nc_u64 s[50:51], s[8:9], 0x800
    dd 0xbeb00010    ; 00d48: s_mov_b32 s48, s16
    dd 0x8b01ff33, 0x01ffffff    ; 00d4c: s_and_b32 s1, s51, 0x1ffffff
    dd 0xbeb10006    ; 00d54: s_mov_b32 s49, s6
    dd 0x8c33ff01, 0x80000000    ; 00d58: s_or_b32 s51, s1, 0x80000000
    dd 0x818107ff, 0x14000000    ; 00d60: s_sub_co_i32 s1, 0x14000000, s7
    dd 0xbe870006    ; 00d68: s_mov_b32 s7, s6
    dd 0xbfcb000a    ; 00d6c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0030    ; 00d70: tensor_load_to_lds s[48:51], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d7c: v_nop
    dd 0x812e842e    ; 00d80: s_add_co_i32 s46, s46, 4
    dd 0x8b012c7e    ; 00d84: s_and_b32 s1, exec_lo, s44
    dd 0xbfa1fddb    ; 00d88: s_cbranch_scc0 64987
    dd 0xa9882826    ; 00d8c: s_add_nc_u64 s[8:9], s[38:39], s[40:41]
    dd 0x8401982d    ; 00d90: s_lshl_b32 s1, s45, 24
    dd 0xa996ff08, 0x00000800    ; 00d94: s_add_nc_u64 s[22:23], s[8:9], 0x800
    dd 0xbe940010    ; 00d9c: s_mov_b32 s20, s16
    dd 0x8b07ff17, 0x01ffffff    ; 00da0: s_and_b32 s7, s23, 0x1ffffff
    dd 0x818901ff, 0x14000000    ; 00da8: s_sub_co_i32 s9, 0x14000000, s1
    dd 0x8c17ff07, 0x80000000    ; 00db0: s_or_b32 s23, s7, 0x80000000
    dd 0xbe880000    ; 00db8: s_mov_b32 s8, s0
    dd 0xbe8b0003    ; 00dbc: s_mov_b32 s11, s3
    dd 0xbe8d0005    ; 00dc0: s_mov_b32 s13, s5
    dd 0xbe8e0006    ; 00dc4: s_mov_b32 s14, s6
    dd 0xbe8f0006    ; 00dc8: s_mov_b32 s15, s6
    dd 0xbfcb000a    ; 00dcc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c000000, 0x7c7c0814    ; 00dd0: tensor_load_to_lds s[20:23], s[8:15]
    dd 0x7e000000    ; 00ddc: v_nop
    dd 0xbfa0fdc5    ; 00de0: s_branch 64965
    dd 0x3602009f    ; 00de4: v_and_b32_e32 v1, 31, v0
    dd 0xbe804ec1    ; 00de8: s_barrier_signal -1
    dd 0x84008f2b    ; 00dec: s_lshl_b32 s0, s43, 15
    dd 0x84018c23    ; 00df0: s_lshl_b32 s1, s35, 12
    dd 0xbf8700c1    ; 00df4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf455082, 0x00010081, 0x00000001    ; 00df8: v_dual_lshlrev_b32 v1, 2, v1 :: v_dual_lshrrev_b32 v0, 1, v0
    dd 0x8c000100    ; 00e04: s_or_b32 s0, s0, s1
    dd 0x9602ff23, 0xfffff080    ; 00e08: s_mul_i32 s2, s35, 0xfffff080
    dd 0x9601b02b    ; 00e10: s_mul_i32 s1, s43, 48
    dd 0x38c40200    ; 00e14: v_or_b32_e32 v98, s0, v1
    dd 0x81000200    ; 00e18: s_add_co_i32 s0, s0, s2
    dd 0x81012201    ; 00e1c: s_add_co_i32 s1, s1, s34
    dd 0x84038621    ; 00e20: s_lshl_b32 s3, s33, 6
    dd 0xbe84007e    ; 00e24: s_mov_b32 s4, exec_lo
    dd 0xbe8200ff, 0x00000800    ; 00e28: s_mov_b32 s2, 0x800
    dd 0xbf870009    ; 00e30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412002, 0x00620088, 0x00400063    ; 00e34: v_dual_add_nc_u32 v99, s2, v98 :: v_dual_bitop2_b32 v0, 8, v0 bitop3:0x40
    dd 0x4ac8c4ff, 0x00000400    ; 00e40: v_add_nc_u32_e32 v100, 0x400, v98
    dd 0xbf94ffff    ; 00e48: s_barrier_wait 0xffff
    dd 0xd8382000, 0x00434262    ; 00e4c: ds_store_2addr_b32 v98, v66, v67 offset1:32
    dd 0xd8386040, 0x00454462    ; 00e54: ds_store_2addr_b32 v98, v68, v69 offset0:64 offset1:96
    dd 0xd838a080, 0x00474662    ; 00e5c: ds_store_2addr_b32 v98, v70, v71 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00494862    ; 00e64: ds_store_2addr_b32 v98, v72, v73 offset0:192 offset1:224
    dd 0xd8382000, 0x004b4a64    ; 00e6c: ds_store_2addr_b32 v100, v74, v75 offset1:32
    dd 0xd8386040, 0x004d4c64    ; 00e74: ds_store_2addr_b32 v100, v76, v77 offset0:64 offset1:96
    dd 0xd838a080, 0x004f4e64    ; 00e7c: ds_store_2addr_b32 v100, v78, v79 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00515064    ; 00e84: ds_store_2addr_b32 v100, v80, v81 offset0:192 offset1:224
    dd 0xbe8200ff, 0x00000c00    ; 00e8c: s_mov_b32 s2, 0xc00
    dd 0xbf870009    ; 00e94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf412002, 0x00620000, 0x46540147    ; 00e98: v_dual_add_nc_u32 v71, s2, v98 :: v_dual_bitop2_b32 v70, s0, v1 bitop3:0x54
    dd 0xd8382000, 0x00535263    ; 00ea4: ds_store_2addr_b32 v99, v82, v83 offset1:32
    dd 0xd8386040, 0x00555463    ; 00eac: ds_store_2addr_b32 v99, v84, v85 offset0:64 offset1:96
    dd 0xd838a080, 0x00575663    ; 00eb4: ds_store_2addr_b32 v99, v86, v87 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00595863    ; 00ebc: ds_store_2addr_b32 v99, v88, v89 offset0:192 offset1:224
    dd 0xd8382000, 0x005b5a47    ; 00ec4: ds_store_2addr_b32 v71, v90, v91 offset1:32
    dd 0xd8386040, 0x005d5c47    ; 00ecc: ds_store_2addr_b32 v71, v92, v93 offset0:64 offset1:96
    dd 0xd838a080, 0x005f5e47    ; 00ed4: ds_store_2addr_b32 v71, v94, v95 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00616047    ; 00edc: ds_store_2addr_b32 v71, v96, v97 offset0:192 offset1:224
    dd 0xbfc60000    ; 00ee4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00ee8: s_barrier_signal -1
    dd 0xd6580000, 0x008e0001    ; 00eec: v_or3_b32 v0, s1, v0, s35
    dd 0x9600ff1f, 0x00007e40    ; 00ef4: s_mul_i32 s0, s31, 0x7e40
    dd 0xbf8700a9    ; 00efc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x81030003    ; 00f00: s_add_co_i32 s3, s3, s0
    dd 0xbf94ffff    ; 00f04: s_barrier_wait 0xffff
    dd 0x7d98001e    ; 00f08: v_cmpx_gt_u32_e32 s30, v0
    dd 0xbfa500ad    ; 00f0c: s_cbranch_execz 173
    dd 0xd8e00400, 0x42000046    ; 00f10: ds_load_2addr_stride64_b32 v[66:67], v70 offset1:4
    dd 0xd8e00c08, 0x44000046    ; 00f18: ds_load_2addr_stride64_b32 v[68:69], v70 offset0:8 offset1:12
    dd 0xd8e01410, 0x48000046    ; 00f20: ds_load_2addr_stride64_b32 v[72:73], v70 offset0:16 offset1:20
    dd 0xd8e01c18, 0x4a000046    ; 00f28: ds_load_2addr_stride64_b32 v[74:75], v70 offset0:24 offset1:28
    dd 0xd8e02420, 0x4c000046    ; 00f30: ds_load_2addr_stride64_b32 v[76:77], v70 offset0:32 offset1:36
    dd 0xd8e02c28, 0x4e000046    ; 00f38: ds_load_2addr_stride64_b32 v[78:79], v70 offset0:40 offset1:44
    dd 0xd8e03430, 0x50000046    ; 00f40: ds_load_2addr_stride64_b32 v[80:81], v70 offset0:48 offset1:52
    dd 0xd8e03c38, 0x52000046    ; 00f48: ds_load_2addr_stride64_b32 v[82:83], v70 offset0:56 offset1:60
    dd 0xd8e04c48, 0x54000046    ; 00f50: ds_load_2addr_stride64_b32 v[84:85], v70 offset0:72 offset1:76
    dd 0xd8e05c58, 0x56000046    ; 00f58: ds_load_2addr_stride64_b32 v[86:87], v70 offset0:88 offset1:92
    dd 0xd8e04440, 0x58000046    ; 00f60: ds_load_2addr_stride64_b32 v[88:89], v70 offset0:64 offset1:68
    dd 0xbfc6000a    ; 00f68: s_wait_dscnt 0xa
    dd 0xc9088680, 0x015c8480    ; 00f6c: v_dual_add_f32 v1, 0, v67 :: v_dual_add_f32 v92, 0, v66
    dd 0xd8e06c68, 0x42000046    ; 00f74: ds_load_2addr_stride64_b32 v[66:67], v70 offset0:104 offset1:108
    dd 0xd8e05450, 0x5a000046    ; 00f7c: ds_load_2addr_stride64_b32 v[90:91], v70 offset0:80 offset1:84
    dd 0xbfc6000b    ; 00f84: s_wait_dscnt 0xb
    dd 0xc9088880, 0x445c8a80    ; 00f88: v_dual_add_f32 v68, 0, v68 :: v_dual_add_f32 v93, 0, v69
    dd 0xbfc6000a    ; 00f90: s_wait_dscnt 0xa
    dd 0xc9089301, 0x015c915c    ; 00f94: v_dual_add_f32 v1, v1, v73 :: v_dual_add_f32 v92, v92, v72
    dd 0xd8e06460, 0x48000046    ; 00f9c: ds_load_2addr_stride64_b32 v[72:73], v70 offset0:96 offset1:100
    dd 0xbfc6000a    ; 00fa4: s_wait_dscnt 0xa
    dd 0x06949544    ; 00fa8: v_add_f32_e32 v74, v68, v74
    dd 0xd8e07470, 0x44000046    ; 00fac: ds_load_2addr_stride64_b32 v[68:69], v70 offset0:112 offset1:116
    dd 0xbfc6000a    ; 00fb4: s_wait_dscnt 0xa
    dd 0xc9089b01, 0x014c995c    ; 00fb8: v_dual_add_f32 v1, v1, v77 :: v_dual_add_f32 v76, v92, v76
    dd 0xbfc60009    ; 00fc0: s_wait_dscnt 0x9
    dd 0xc908975d, 0x4d4e9d4a    ; 00fc4: v_dual_add_f32 v77, v93, v75 :: v_dual_add_f32 v78, v74, v78
    dd 0xd8e07c78, 0x4a000046    ; 00fcc: ds_load_2addr_stride64_b32 v[74:75], v70 offset0:120 offset1:124
    dd 0xbfc60009    ; 00fd4: s_wait_dscnt 0x9
    dd 0xc908a301, 0x014ca14c    ; 00fd8: v_dual_add_f32 v1, v1, v81 :: v_dual_add_f32 v76, v76, v80
    dd 0xbfc60008    ; 00fe0: s_wait_dscnt 0x8
    dd 0xc9089f4d, 0x4d4ea54e    ; 00fe4: v_dual_add_f32 v77, v77, v79 :: v_dual_add_f32 v78, v78, v82
    dd 0xbfc60005    ; 00fec: s_wait_dscnt 0x5
    dd 0xbf870112    ; 00ff0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908b301, 0x014cb14c    ; 00ff4: v_dual_add_f32 v1, v1, v89 :: v_dual_add_f32 v76, v76, v88
    dd 0xc908a74d, 0x4d4ea94e    ; 00ffc: v_dual_add_f32 v77, v77, v83 :: v_dual_add_f32 v78, v78, v84
    dd 0xbfc60003    ; 01004: s_wait_dscnt 0x3
    dd 0xbf870112    ; 01008: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc908b701, 0x014cb54c    ; 0100c: v_dual_add_f32 v1, v1, v91 :: v_dual_add_f32 v76, v76, v90
    dd 0xc908ab4d, 0x4d4ead4e    ; 01014: v_dual_add_f32 v77, v77, v85 :: v_dual_add_f32 v78, v78, v86
    dd 0xbfc60002    ; 0101c: s_wait_dscnt 0x2
    dd 0xbf870112    ; 01020: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9089301, 0x0148914c    ; 01024: v_dual_add_f32 v1, v1, v73 :: v_dual_add_f32 v72, v76, v72
    dd 0xc908af4d, 0x4942854e    ; 0102c: v_dual_add_f32 v73, v77, v87 :: v_dual_add_f32 v66, v78, v66
    dd 0xbfc60001    ; 01034: s_wait_dscnt 0x1
    dd 0xbf870112    ; 01038: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9088b01, 0x01448948    ; 0103c: v_dual_add_f32 v1, v1, v69 :: v_dual_add_f32 v68, v72, v68
    dd 0x06868749    ; 01044: v_add_f32_e32 v67, v73, v67
    dd 0xbf8700b2    ; 01048: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7c288901    ; 0104c: v_cmp_gt_f32_e32 vcc_lo, v1, v68
    dd 0xbfc60000    ; 01050: s_wait_dscnt 0x0
    dd 0xc9129542, 0x42000344    ; 01054: v_dual_add_f32 v66, v66, v74 :: v_dual_cndmask_b32 v1, v68, v1
    dd 0xd4140000, 0x02020342    ; 0105c: v_cmp_gt_f32_e64 s0, v66, v1
    dd 0xbf870091    ; 01064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf109143, 0x004b0101, 0x01004243    ; 01068: v_dual_add_f32 v67, v67, v75 :: v_dual_cndmask_b32 v1, v1, v66, s0
    dd 0xd4140001, 0x02020343    ; 01074: v_cmp_gt_f32_e64 s1, v67, v1
    dd 0xbf870121    ; 0107c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd5010044, 0x00068701    ; 01080: v_cndmask_b32_e64 v68, v1, v67, s1
    dd 0xd5010043, 0x01a92080    ; 01088: v_cndmask_b32_e64 v67, 0, 16, vcc_lo
    dd 0x7e0202fa, 0xff016144    ; 01090: v_mov_b32_dpp v1, v68 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01098: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140002, 0x02020344    ; 0109c: v_cmp_gt_f32_e64 s2, v68, v1
    dd 0xd5010001, 0x000a8901    ; 010a4: v_cndmask_b32_e64 v1, v1, v68, s2
    dd 0xbf870091    ; 010ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e8402fa, 0xff016201    ; 010b0: v_mov_b32_dpp v66, v1 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xd4140002, 0x02028501    ; 010b8: v_cmp_gt_f32_e64 s2, v1, v66
    dd 0xbf870091    ; 010c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0342    ; 010c4: v_cndmask_b32_e64 v1, v66, v1, s2
    dd 0x7e8402fa, 0xff016401    ; 010cc: v_mov_b32_dpp v66, v1 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870131    ; 010d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c288501    ; 010d8: v_cmp_gt_f32_e32 vcc_lo, v1, v66
    dd 0x02020342    ; 010dc: v_cndmask_b32_e32 v1, v66, v1, vcc_lo
    dd 0xd5010042, 0x00014143    ; 010e0: v_cndmask_b32_e64 v66, v67, 32, s0
    dd 0x7e8602fa, 0xff016801    ; 010e8: v_mov_b32_dpp v67, v1 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 010f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010042, 0x00056142    ; 010f4: v_cndmask_b32_e64 v66, v66, 48, s1
    dd 0x7c288701    ; 010fc: v_cmp_gt_f32_e32 vcc_lo, v1, v67
    dd 0xbf8700a2    ; 01100: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6580048, 0x05968403    ; 01104: v_or3_b32 v72, s3, v66, v101
    dd 0x02020343    ; 0110c: v_cndmask_b32_e32 v1, v67, v1, vcc_lo
    dd 0x7c240344    ; 01110: v_cmp_eq_f32_e32 vcc_lo, v68, v1
    dd 0xbf870093    ; 01114: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020290c1    ; 01118: v_cndmask_b32_e32 v1, -1, v72, vcc_lo
    dd 0x7e8402fa, 0xff016101    ; 0111c: v_mov_b32_dpp v66, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01124: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26028501    ; 01128: v_min_u32_e32 v1, v1, v66
    dd 0x7e8402fa, 0xff016201    ; 0112c: v_mov_b32_dpp v66, v1 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26028501    ; 01138: v_min_u32_e32 v1, v1, v66
    dd 0x7e8402fa, 0xff016401    ; 0113c: v_mov_b32_dpp v66, v1 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26028501    ; 01148: v_min_u32_e32 v1, v1, v66
    dd 0x7e8402fa, 0xff016801    ; 0114c: v_mov_b32_dpp v66, v1 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26028501    ; 01158: v_min_u32_e32 v1, v1, v66
    dd 0x7c940348    ; 0115c: v_cmp_eq_u32_e32 vcc_lo, v72, v1
    dd 0x8b7e6a7e    ; 01160: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50017    ; 01164: s_cbranch_execz 23
    dd 0x7e020280    ; 01168: v_mov_b32_e32 v1, 0
    dd 0x7c3a8880    ; 0116c: v_cmp_neq_f32_e32 vcc_lo, 0, v68
    dd 0xbf8700d2    ; 01170: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd6520042, 0x00710700    ; 01174: v_lshl_add_u64 v[66:67], v[0:1], 3, s[28:29]
    dd 0x02028880    ; 0117c: v_cndmask_b32_e32 v1, 0, v68, vcc_lo
    dd 0xee05407c, 0x0008004a, 0x00000042    ; 01180: global_load_b64 v[74:75], v[66:67], off scope:SCOPE_DEV
    dd 0x7c8202c1    ; 0118c: v_cmp_lt_i32_e32 vcc_lo, -1, v1
    dd 0xd5010044, 0x01a9fec1, 0x80000000    ; 01190: v_cndmask_b32_e64 v68, -1, 0x80000000, vcc_lo
    dd 0x3a8a0344    ; 0119c: v_xor_b32_e32 v69, v68, v1
    dd 0x7e886f48    ; 011a0: v_not_b32_e32 v68, v72
    dd 0xbfc00000    ; 011a4: s_wait_loadcnt 0x0
    dd 0xbf870001    ; 011a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7cb89544    ; 011ac: v_cmp_gt_u64_e32 vcc_lo, v[68:69], v[74:75]
    dd 0x8b7e6a7e    ; 011b0: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50003    ; 011b4: s_cbranch_execz 3
    dd 0xee12007c, 0x22080000, 0x00000042    ; 011b8: global_atomic_max_u64 v[66:67], v[68:69], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 011c4: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 011c8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 011cc: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 011d0: s_barrier_signal -1
    dd 0xbe84007e    ; 011d4: s_mov_b32 s4, exec_lo
    dd 0xbf94ffff    ; 011d8: s_barrier_wait 0xffff
    dd 0xd8382000, 0x00232262    ; 011dc: ds_store_2addr_b32 v98, v34, v35 offset1:32
    dd 0xd8386040, 0x00252462    ; 011e4: ds_store_2addr_b32 v98, v36, v37 offset0:64 offset1:96
    dd 0xd838a080, 0x00272662    ; 011ec: ds_store_2addr_b32 v98, v38, v39 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00292862    ; 011f4: ds_store_2addr_b32 v98, v40, v41 offset0:192 offset1:224
    dd 0xd8382000, 0x002b2a64    ; 011fc: ds_store_2addr_b32 v100, v42, v43 offset1:32
    dd 0xd8386040, 0x002d2c64    ; 01204: ds_store_2addr_b32 v100, v44, v45 offset0:64 offset1:96
    dd 0xd838a080, 0x002f2e64    ; 0120c: ds_store_2addr_b32 v100, v46, v47 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00313064    ; 01214: ds_store_2addr_b32 v100, v48, v49 offset0:192 offset1:224
    dd 0xd8382000, 0x00333263    ; 0121c: ds_store_2addr_b32 v99, v50, v51 offset1:32
    dd 0xd8386040, 0x00353463    ; 01224: ds_store_2addr_b32 v99, v52, v53 offset0:64 offset1:96
    dd 0xd838a080, 0x00373663    ; 0122c: ds_store_2addr_b32 v99, v54, v55 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00393863    ; 01234: ds_store_2addr_b32 v99, v56, v57 offset0:192 offset1:224
    dd 0xd8382000, 0x003b3a47    ; 0123c: ds_store_2addr_b32 v71, v58, v59 offset1:32
    dd 0xd8386040, 0x003d3c47    ; 01244: ds_store_2addr_b32 v71, v60, v61 offset0:64 offset1:96
    dd 0xd838a080, 0x003f3e47    ; 0124c: ds_store_2addr_b32 v71, v62, v63 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00414047    ; 01254: ds_store_2addr_b32 v71, v64, v65 offset0:192 offset1:224
    dd 0xbfc60000    ; 0125c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01260: s_barrier_signal -1
    dd 0x4a440090    ; 01264: v_add_nc_u32_e32 v34, 16, v0
    dd 0xbf94ffff    ; 01268: s_barrier_wait 0xffff
    dd 0xbf870001    ; 0126c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d98441e    ; 01270: v_cmpx_gt_u32_e32 s30, v34
    dd 0xbfa500b8    ; 01274: s_cbranch_execz 184
    dd 0xd8e00400, 0x24000046    ; 01278: ds_load_2addr_stride64_b32 v[36:37], v70 offset1:4
    dd 0xd8e00c08, 0x26000046    ; 01280: ds_load_2addr_stride64_b32 v[38:39], v70 offset0:8 offset1:12
    dd 0xd8e01410, 0x28000046    ; 01288: ds_load_2addr_stride64_b32 v[40:41], v70 offset0:16 offset1:20
    dd 0xd8e01c18, 0x2a000046    ; 01290: ds_load_2addr_stride64_b32 v[42:43], v70 offset0:24 offset1:28
    dd 0xd8e02420, 0x2c000046    ; 01298: ds_load_2addr_stride64_b32 v[44:45], v70 offset0:32 offset1:36
    dd 0xd8e02c28, 0x2e000046    ; 012a0: ds_load_2addr_stride64_b32 v[46:47], v70 offset0:40 offset1:44
    dd 0xd8e03430, 0x30000046    ; 012a8: ds_load_2addr_stride64_b32 v[48:49], v70 offset0:48 offset1:52
    dd 0xd8e03c38, 0x32000046    ; 012b0: ds_load_2addr_stride64_b32 v[50:51], v70 offset0:56 offset1:60
    dd 0xd8e04c48, 0x34000046    ; 012b8: ds_load_2addr_stride64_b32 v[52:53], v70 offset0:72 offset1:76
    dd 0xd8e05c58, 0x36000046    ; 012c0: ds_load_2addr_stride64_b32 v[54:55], v70 offset0:88 offset1:92
    dd 0xd8e04440, 0x38000046    ; 012c8: ds_load_2addr_stride64_b32 v[56:57], v70 offset0:64 offset1:68
    dd 0xbfc6000a    ; 012d0: s_wait_dscnt 0xa
    dd 0xcf104080, 0x00250080, 0x23002401    ; 012d4: v_dual_add_f32 v1, 0, v37 :: v_dual_add_f32 v35, 0, v36
    dd 0xd8e06c68, 0x24000046    ; 012e0: ds_load_2addr_stride64_b32 v[36:37], v70 offset0:104 offset1:108
    dd 0xd8e05450, 0x3a000046    ; 012e8: ds_load_2addr_stride64_b32 v[58:59], v70 offset0:80 offset1:84
    dd 0xbfc6000b    ; 012f0: s_wait_dscnt 0xb
    dd 0xcf104080, 0x00260080, 0x3c002726    ; 012f4: v_dual_add_f32 v38, 0, v38 :: v_dual_add_f32 v60, 0, v39
    dd 0xbfc6000a    ; 01300: s_wait_dscnt 0xa
    dd 0xcf104101, 0x00290123, 0x23002801    ; 01304: v_dual_add_f32 v1, v1, v41 :: v_dual_add_f32 v35, v35, v40
    dd 0xd8e06460, 0x28000046    ; 01310: ds_load_2addr_stride64_b32 v[40:41], v70 offset0:96 offset1:100
    dd 0xbfc6000a    ; 01318: s_wait_dscnt 0xa
    dd 0x06545526    ; 0131c: v_add_f32_e32 v42, v38, v42
    dd 0xd8e07470, 0x26000046    ; 01320: ds_load_2addr_stride64_b32 v[38:39], v70 offset0:112 offset1:116
    dd 0xbfc6000a    ; 01328: s_wait_dscnt 0xa
    dd 0xcf104101, 0x002d0123, 0x23002c01    ; 0132c: v_dual_add_f32 v1, v1, v45 :: v_dual_add_f32 v35, v35, v44
    dd 0xbfc60009    ; 01338: s_wait_dscnt 0x9
    dd 0xc908573c, 0x2c2c5d2a    ; 0133c: v_dual_add_f32 v44, v60, v43 :: v_dual_add_f32 v45, v42, v46
    dd 0xd8e07c78, 0x2a000046    ; 01344: ds_load_2addr_stride64_b32 v[42:43], v70 offset0:120 offset1:124
    dd 0xbfc60009    ; 0134c: s_wait_dscnt 0x9
    dd 0xcf104101, 0x00310123, 0x23003001    ; 01350: v_dual_add_f32 v1, v1, v49 :: v_dual_add_f32 v35, v35, v48
    dd 0xbfc60008    ; 0135c: s_wait_dscnt 0x8
    dd 0xc9085f2c, 0x2c2c652d    ; 01360: v_dual_add_f32 v44, v44, v47 :: v_dual_add_f32 v45, v45, v50
    dd 0xbfc60005    ; 01368: s_wait_dscnt 0x5
    dd 0xbf870112    ; 0136c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104101, 0x00390123, 0x23003801    ; 01370: v_dual_add_f32 v1, v1, v57 :: v_dual_add_f32 v35, v35, v56
    dd 0xc908672c, 0x2c2c692d    ; 0137c: v_dual_add_f32 v44, v44, v51 :: v_dual_add_f32 v45, v45, v52
    dd 0xbfc60003    ; 01384: s_wait_dscnt 0x3
    dd 0xbf870112    ; 01388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104101, 0x003b0123, 0x23003a01    ; 0138c: v_dual_add_f32 v1, v1, v59 :: v_dual_add_f32 v35, v35, v58
    dd 0xc9086b2c, 0x2c2c6d2d    ; 01398: v_dual_add_f32 v44, v44, v53 :: v_dual_add_f32 v45, v45, v54
    dd 0xbfc60002    ; 013a0: s_wait_dscnt 0x2
    dd 0xbf870112    ; 013a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104101, 0x00290123, 0x23002801    ; 013a8: v_dual_add_f32 v1, v1, v41 :: v_dual_add_f32 v35, v35, v40
    dd 0xcf10412c, 0x0037012d, 0x24002428    ; 013b4: v_dual_add_f32 v40, v44, v55 :: v_dual_add_f32 v36, v45, v36
    dd 0xbfc60001    ; 013c0: s_wait_dscnt 0x1
    dd 0xbf870112    ; 013c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf104101, 0x00270123, 0x23002601    ; 013c8: v_dual_add_f32 v1, v1, v39 :: v_dual_add_f32 v35, v35, v38
    dd 0x064a4b28    ; 013d4: v_add_f32_e32 v37, v40, v37
    dd 0xbf8701b2    ; 013d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x7c284701    ; 013dc: v_cmp_gt_f32_e32 vcc_lo, v1, v35
    dd 0xbfc60000    ; 013e0: s_wait_dscnt 0x0
    dd 0xc9125524, 0x24000323    ; 013e4: v_dual_add_f32 v36, v36, v42 :: v_dual_cndmask_b32 v1, v35, v1
    dd 0x06465725    ; 013ec: v_add_f32_e32 v35, v37, v43
    dd 0xd5010025, 0x01a92080    ; 013f0: v_cndmask_b32_e64 v37, 0, 16, vcc_lo
    dd 0xbf870093    ; 013f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140000, 0x02020324    ; 013fc: v_cmp_gt_f32_e64 s0, v36, v1
    dd 0xd5010001, 0x00024901    ; 01404: v_cndmask_b32_e64 v1, v1, v36, s0
    dd 0xbf870091    ; 0140c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140001, 0x02020323    ; 01410: v_cmp_gt_f32_e64 s1, v35, v1
    dd 0xd5010001, 0x00064701    ; 01418: v_cndmask_b32_e64 v1, v1, v35, s1
    dd 0xbf870091    ; 01420: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e4602fa, 0xff016101    ; 01424: v_mov_b32_dpp v35, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xd4140002, 0x02024701    ; 0142c: v_cmp_gt_f32_e64 s2, v1, v35
    dd 0xbf870091    ; 01434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010023, 0x000a0323    ; 01438: v_cndmask_b32_e64 v35, v35, v1, s2
    dd 0x7e4802fa, 0xff016223    ; 01440: v_mov_b32_dpp v36, v35 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140002, 0x02024923    ; 0144c: v_cmp_gt_f32_e64 s2, v35, v36
    dd 0xd5010023, 0x000a4724    ; 01454: v_cndmask_b32_e64 v35, v36, v35, s2
    dd 0xbf870091    ; 0145c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e4802fa, 0xff016423    ; 01460: v_mov_b32_dpp v36, v35 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x7c284923    ; 01468: v_cmp_gt_f32_e32 vcc_lo, v35, v36
    dd 0x02464724    ; 0146c: v_cndmask_b32_e32 v35, v36, v35, vcc_lo
    dd 0xd5010024, 0x00014125    ; 01470: v_cndmask_b32_e64 v36, v37, 32, s0
    dd 0xbf870112    ; 01478: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7e4a02fa, 0xff016823    ; 0147c: v_mov_b32_dpp v37, v35 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xd5010024, 0x00056124    ; 01484: v_cndmask_b32_e64 v36, v36, 48, s1
    dd 0xbf870112    ; 0148c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c284b23    ; 01490: v_cmp_gt_f32_e32 vcc_lo, v35, v37
    dd 0xd6580024, 0x05964803    ; 01494: v_or3_b32 v36, s3, v36, v101
    dd 0x02464725    ; 0149c: v_cndmask_b32_e32 v35, v37, v35, vcc_lo
    dd 0xbf870191    ; 014a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x7c244701    ; 014a4: v_cmp_eq_f32_e32 vcc_lo, v1, v35
    dd 0x024648c1    ; 014a8: v_cndmask_b32_e32 v35, -1, v36, vcc_lo
    dd 0xbf870091    ; 014ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e4a02fa, 0xff016123    ; 014b0: v_mov_b32_dpp v37, v35 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0x26464b23    ; 014b8: v_min_u32_e32 v35, v35, v37
    dd 0xbf870091    ; 014bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e4a02fa, 0xff016223    ; 014c0: v_mov_b32_dpp v37, v35 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0x26464b23    ; 014c8: v_min_u32_e32 v35, v35, v37
    dd 0xbf870091    ; 014cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e4a02fa, 0xff016423    ; 014d0: v_mov_b32_dpp v37, v35 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x26464b23    ; 014d8: v_min_u32_e32 v35, v35, v37
    dd 0xbf870091    ; 014dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e4a02fa, 0xff016823    ; 014e0: v_mov_b32_dpp v37, v35 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x26464b23    ; 014e8: v_min_u32_e32 v35, v35, v37
    dd 0xbf870001    ; 014ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c944724    ; 014f0: v_cmp_eq_u32_e32 vcc_lo, v36, v35
    dd 0x8b7e6a7e    ; 014f4: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50017    ; 014f8: s_cbranch_execz 23
    dd 0x7c3a0280    ; 014fc: v_cmp_neq_f32_e32 vcc_lo, 0, v1
    dd 0x7e460280    ; 01500: v_mov_b32_e32 v35, 0
    dd 0x7e486f24    ; 01504: v_not_b32_e32 v36, v36
    dd 0x02020280    ; 01508: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870113    ; 0150c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520022, 0x00710722    ; 01510: v_lshl_add_u64 v[34:35], v[34:35], 3, s[28:29]
    dd 0x7c8202c1    ; 01518: v_cmp_lt_i32_e32 vcc_lo, -1, v1
    dd 0xee05407c, 0x00080026, 0x00000022    ; 0151c: global_load_b64 v[38:39], v[34:35], off scope:SCOPE_DEV
    dd 0xd5010025, 0x01a9fec1, 0x80000000    ; 01528: v_cndmask_b32_e64 v37, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 01534: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a4a0325    ; 01538: v_xor_b32_e32 v37, v37, v1
    dd 0xbfc00000    ; 0153c: s_wait_loadcnt 0x0
    dd 0x7cb84d24    ; 01540: v_cmp_gt_u64_e32 vcc_lo, v[36:37], v[38:39]
    dd 0x8b7e6a7e    ; 01544: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50003    ; 01548: s_cbranch_execz 3
    dd 0xee12007c, 0x12080000, 0x00000022    ; 0154c: global_atomic_max_u64 v[34:35], v[36:37], off scope:SCOPE_DEV
    dd 0xbfc50000    ; 01558: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0155c: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc10000    ; 01560: s_wait_storecnt 0x0
    dd 0xbe804ec1    ; 01564: s_barrier_signal -1
    dd 0xbe8000ff, 0x00000400    ; 01568: s_mov_b32 s0, 0x400
    dd 0xbf870009    ; 01570: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf410000, 0x006200a0, 0x00000001    ; 01574: v_dual_add_nc_u32 v1, s0, v98 :: v_dual_add_nc_u32 v0, 32, v0
    dd 0x4a44c4ff, 0x00000800    ; 01580: v_add_nc_u32_e32 v34, 0x800, v98
    dd 0x4a46c4ff, 0x00000c00    ; 01588: v_add_nc_u32_e32 v35, 0xc00, v98
    dd 0xbe80007e    ; 01590: s_mov_b32 s0, exec_lo
    dd 0xbf94ffff    ; 01594: s_barrier_wait 0xffff
    dd 0xd8382000, 0x00030262    ; 01598: ds_store_2addr_b32 v98, v2, v3 offset1:32
    dd 0xd8386040, 0x00050462    ; 015a0: ds_store_2addr_b32 v98, v4, v5 offset0:64 offset1:96
    dd 0xd838a080, 0x00070662    ; 015a8: ds_store_2addr_b32 v98, v6, v7 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00090862    ; 015b0: ds_store_2addr_b32 v98, v8, v9 offset0:192 offset1:224
    dd 0xd8382000, 0x000b0a01    ; 015b8: ds_store_2addr_b32 v1, v10, v11 offset1:32
    dd 0xd8386040, 0x000d0c01    ; 015c0: ds_store_2addr_b32 v1, v12, v13 offset0:64 offset1:96
    dd 0xd838a080, 0x000f0e01    ; 015c8: ds_store_2addr_b32 v1, v14, v15 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00111001    ; 015d0: ds_store_2addr_b32 v1, v16, v17 offset0:192 offset1:224
    dd 0xd8382000, 0x00131222    ; 015d8: ds_store_2addr_b32 v34, v18, v19 offset1:32
    dd 0xd8386040, 0x00151422    ; 015e0: ds_store_2addr_b32 v34, v20, v21 offset0:64 offset1:96
    dd 0xd838a080, 0x00171622    ; 015e8: ds_store_2addr_b32 v34, v22, v23 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00191822    ; 015f0: ds_store_2addr_b32 v34, v24, v25 offset0:192 offset1:224
    dd 0xd8382000, 0x001b1a23    ; 015f8: ds_store_2addr_b32 v35, v26, v27 offset1:32
    dd 0xd8386040, 0x001d1c23    ; 01600: ds_store_2addr_b32 v35, v28, v29 offset0:64 offset1:96
    dd 0xd838a080, 0x001f1e23    ; 01608: ds_store_2addr_b32 v35, v30, v31 offset0:128 offset1:160
    dd 0xd838e0c0, 0x00212023    ; 01610: ds_store_2addr_b32 v35, v32, v33 offset0:192 offset1:224
    dd 0xbfc60000    ; 01618: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0161c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01620: s_barrier_wait 0xffff
    dd 0x7d98001e    ; 01624: v_cmpx_gt_u32_e32 s30, v0
    dd 0xbfa500ad    ; 01628: s_cbranch_execz 173
    dd 0xd8e00400, 0x02000046    ; 0162c: ds_load_2addr_stride64_b32 v[2:3], v70 offset1:4
    dd 0xd8e00c08, 0x04000046    ; 01634: ds_load_2addr_stride64_b32 v[4:5], v70 offset0:8 offset1:12
    dd 0xd8e01410, 0x06000046    ; 0163c: ds_load_2addr_stride64_b32 v[6:7], v70 offset0:16 offset1:20
    dd 0xd8e01c18, 0x08000046    ; 01644: ds_load_2addr_stride64_b32 v[8:9], v70 offset0:24 offset1:28
    dd 0xd8e02420, 0x0a000046    ; 0164c: ds_load_2addr_stride64_b32 v[10:11], v70 offset0:32 offset1:36
    dd 0xd8e02c28, 0x0c000046    ; 01654: ds_load_2addr_stride64_b32 v[12:13], v70 offset0:40 offset1:44
    dd 0xd8e03430, 0x0e000046    ; 0165c: ds_load_2addr_stride64_b32 v[14:15], v70 offset0:48 offset1:52
    dd 0xd8e03c38, 0x10000046    ; 01664: ds_load_2addr_stride64_b32 v[16:17], v70 offset0:56 offset1:60
    dd 0xd8e04c48, 0x12000046    ; 0166c: ds_load_2addr_stride64_b32 v[18:19], v70 offset0:72 offset1:76
    dd 0xd8e05c58, 0x14000046    ; 01674: ds_load_2addr_stride64_b32 v[20:21], v70 offset0:88 offset1:92
    dd 0xd8e04440, 0x16000046    ; 0167c: ds_load_2addr_stride64_b32 v[22:23], v70 offset0:64 offset1:68
    dd 0xbfc6000a    ; 01684: s_wait_dscnt 0xa
    dd 0xc9080680, 0x011a0480    ; 01688: v_dual_add_f32 v1, 0, v3 :: v_dual_add_f32 v26, 0, v2
    dd 0xd8e06c68, 0x02000046    ; 01690: ds_load_2addr_stride64_b32 v[2:3], v70 offset0:104 offset1:108
    dd 0xd8e05450, 0x18000046    ; 01698: ds_load_2addr_stride64_b32 v[24:25], v70 offset0:80 offset1:84
    dd 0xbfc6000b    ; 016a0: s_wait_dscnt 0xb
    dd 0xc9080880, 0x041a0a80    ; 016a4: v_dual_add_f32 v4, 0, v4 :: v_dual_add_f32 v27, 0, v5
    dd 0xbfc6000a    ; 016ac: s_wait_dscnt 0xa
    dd 0xc9080f01, 0x011a0d1a    ; 016b0: v_dual_add_f32 v1, v1, v7 :: v_dual_add_f32 v26, v26, v6
    dd 0xd8e06460, 0x06000046    ; 016b8: ds_load_2addr_stride64_b32 v[6:7], v70 offset0:96 offset1:100
    dd 0xbfc6000a    ; 016c0: s_wait_dscnt 0xa
    dd 0x06101104    ; 016c4: v_add_f32_e32 v8, v4, v8
    dd 0xd8e07470, 0x04000046    ; 016c8: ds_load_2addr_stride64_b32 v[4:5], v70 offset0:112 offset1:116
    dd 0xbfc6000a    ; 016d0: s_wait_dscnt 0xa
    dd 0xc9081701, 0x010a151a    ; 016d4: v_dual_add_f32 v1, v1, v11 :: v_dual_add_f32 v10, v26, v10
    dd 0xbfc60009    ; 016dc: s_wait_dscnt 0x9
    dd 0xc908131b, 0x0b0c1908    ; 016e0: v_dual_add_f32 v11, v27, v9 :: v_dual_add_f32 v12, v8, v12
    dd 0xd8e07c78, 0x08000046    ; 016e8: ds_load_2addr_stride64_b32 v[8:9], v70 offset0:120 offset1:124
    dd 0xbfc60009    ; 016f0: s_wait_dscnt 0x9
    dd 0xc9081f01, 0x010a1d0a    ; 016f4: v_dual_add_f32 v1, v1, v15 :: v_dual_add_f32 v10, v10, v14
    dd 0xbfc60008    ; 016fc: s_wait_dscnt 0x8
    dd 0xc9081b0b, 0x0b0c210c    ; 01700: v_dual_add_f32 v11, v11, v13 :: v_dual_add_f32 v12, v12, v16
    dd 0xbfc60005    ; 01708: s_wait_dscnt 0x5
    dd 0xbf870112    ; 0170c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9082f01, 0x010a2d0a    ; 01710: v_dual_add_f32 v1, v1, v23 :: v_dual_add_f32 v10, v10, v22
    dd 0xc908230b, 0x0b0c250c    ; 01718: v_dual_add_f32 v11, v11, v17 :: v_dual_add_f32 v12, v12, v18
    dd 0xbfc60003    ; 01720: s_wait_dscnt 0x3
    dd 0xbf870112    ; 01724: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9083301, 0x010a310a    ; 01728: v_dual_add_f32 v1, v1, v25 :: v_dual_add_f32 v10, v10, v24
    dd 0xc908270b, 0x0b0c290c    ; 01730: v_dual_add_f32 v11, v11, v19 :: v_dual_add_f32 v12, v12, v20
    dd 0xbfc60002    ; 01738: s_wait_dscnt 0x2
    dd 0xbf870112    ; 0173c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9080f01, 0x01060d0a    ; 01740: v_dual_add_f32 v1, v1, v7 :: v_dual_add_f32 v6, v10, v6
    dd 0xc9082b0b, 0x0702050c    ; 01748: v_dual_add_f32 v7, v11, v21 :: v_dual_add_f32 v2, v12, v2
    dd 0xbfc60001    ; 01750: s_wait_dscnt 0x1
    dd 0xbf870112    ; 01754: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc9080b01, 0x01040906    ; 01758: v_dual_add_f32 v1, v1, v5 :: v_dual_add_f32 v4, v6, v4
    dd 0x06060707    ; 01760: v_add_f32_e32 v3, v7, v3
    dd 0xbf870142    ; 01764: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x7c280901    ; 01768: v_cmp_gt_f32_e32 vcc_lo, v1, v4
    dd 0xbfc60000    ; 0176c: s_wait_dscnt 0x0
    dd 0xc9121102, 0x02000304    ; 01770: v_dual_add_f32 v2, v2, v8 :: v_dual_cndmask_b32 v1, v4, v1
    dd 0xd5010004, 0x01a92080    ; 01778: v_cndmask_b32_e64 v4, 0, 16, vcc_lo
    dd 0xd4140000, 0x02020302    ; 01780: v_cmp_gt_f32_e64 s0, v2, v1
    dd 0xbf870091    ; 01788: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf109103, 0x00090101, 0x01000203    ; 0178c: v_dual_add_f32 v3, v3, v9 :: v_dual_cndmask_b32 v1, v1, v2, s0
    dd 0xd4140001, 0x02020303    ; 01798: v_cmp_gt_f32_e64 s1, v3, v1
    dd 0xbf870091    ; 017a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x00060701    ; 017a4: v_cndmask_b32_e64 v2, v1, v3, s1
    dd 0x7e0202fa, 0xff016102    ; 017ac: v_mov_b32_dpp v1, v2 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 017b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4140002, 0x02020302    ; 017b8: v_cmp_gt_f32_e64 s2, v2, v1
    dd 0xd5010001, 0x000a0501    ; 017c0: v_cndmask_b32_e64 v1, v1, v2, s2
    dd 0xbf870091    ; 017c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0602fa, 0xff016201    ; 017cc: v_mov_b32_dpp v3, v1 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xd4140002, 0x02020701    ; 017d4: v_cmp_gt_f32_e64 s2, v1, v3
    dd 0xbf870091    ; 017dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0303    ; 017e0: v_cndmask_b32_e64 v1, v3, v1, s2
    dd 0x7e0602fa, 0xff016401    ; 017e8: v_mov_b32_dpp v3, v1 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870131    ; 017f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c280701    ; 017f4: v_cmp_gt_f32_e32 vcc_lo, v1, v3
    dd 0x02020303    ; 017f8: v_cndmask_b32_e32 v1, v3, v1, vcc_lo
    dd 0xd5010003, 0x00014104    ; 017fc: v_cndmask_b32_e64 v3, v4, 32, s0
    dd 0x7e0802fa, 0xff016801    ; 01804: v_mov_b32_dpp v4, v1 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870112    ; 0180c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x00056103    ; 01810: v_cndmask_b32_e64 v3, v3, 48, s1
    dd 0x7c280901    ; 01818: v_cmp_gt_f32_e32 vcc_lo, v1, v4
    dd 0x02020304    ; 0181c: v_cndmask_b32_e32 v1, v4, v1, vcc_lo
    dd 0xbf870113    ; 01820: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580004, 0x05960603    ; 01824: v_or3_b32 v4, s3, v3, v101
    dd 0x7c240302    ; 0182c: v_cmp_eq_f32_e32 vcc_lo, v2, v1
    dd 0xbf870092    ; 01830: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020208c1    ; 01834: v_cndmask_b32_e32 v1, -1, v4, vcc_lo
    dd 0x7e0602fa, 0xff016101    ; 01838: v_mov_b32_dpp v3, v1 row_xmask:1 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26020701    ; 01844: v_min_u32_e32 v1, v1, v3
    dd 0x7e0602fa, 0xff016201    ; 01848: v_mov_b32_dpp v3, v1 row_xmask:2 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01850: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26020701    ; 01854: v_min_u32_e32 v1, v1, v3
    dd 0x7e0602fa, 0xff016401    ; 01858: v_mov_b32_dpp v3, v1 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01860: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26020701    ; 01864: v_min_u32_e32 v1, v1, v3
    dd 0x7e0602fa, 0xff016801    ; 01868: v_mov_b32_dpp v3, v1 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 01870: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x26020701    ; 01874: v_min_u32_e32 v1, v1, v3
    dd 0x7c940304    ; 01878: v_cmp_eq_u32_e32 vcc_lo, v4, v1
    dd 0x8b7e6a7e    ; 0187c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50017    ; 01880: s_cbranch_execz 23
    dd 0x7c3a0480    ; 01884: v_cmp_neq_f32_e32 vcc_lo, 0, v2
    dd 0xca120080, 0x01020480    ; 01888: v_dual_mov_b32 v1, 0 :: v_dual_cndmask_b32 v2, 0, v2
    dd 0xbf870111    ; 01890: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6520000, 0x00710700    ; 01894: v_lshl_add_u64 v[0:1], v[0:1], 3, s[28:29]
    dd 0x7c8204c1    ; 0189c: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xee05407c, 0x00080006, 0x00000000    ; 018a0: global_load_b64 v[6:7], v[0:1], off scope:SCOPE_DEV
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 018ac: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0xbf8700b1    ; 018b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x3a060503    ; 018bc: v_xor_b32_e32 v3, v3, v2
    dd 0x7e046f04    ; 018c0: v_not_b32_e32 v2, v4
    dd 0xbfc00000    ; 018c4: s_wait_loadcnt 0x0
    dd 0x7cb80d02    ; 018c8: v_cmp_gt_u64_e32 vcc_lo, v[2:3], v[6:7]
    dd 0x8b7e6a7e    ; 018cc: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50003    ; 018d0: s_cbranch_execz 3
    dd 0xee12007c, 0x01080000, 0x00000000    ; 018d4: global_atomic_max_u64 v[0:1], v[2:3], off scope:SCOPE_DEV
    dd 0xbfb60003    ; 018e0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 018e4: s_endpgm
