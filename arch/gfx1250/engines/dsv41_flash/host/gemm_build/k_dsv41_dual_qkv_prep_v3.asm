; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Query and KV preparation behind WQKV_A. Arguments of k_dsv41_dual_qkv_prep.
; LDS 16 B, kernarg 96 B, code 10112 B.
bits 64

    db 0x10, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x60, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x04, 0x00, 0x00
    db 0x01, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xf41005c0, 0xf8000050    ; 0001c: s_load_b32 s23, s[0:1], 0x50 nv
    dd 0x9302ff72, 0x0004000c    ; 00024: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x8b038f72    ; 0002c: s_and_b32 s3, ttmp6, 15
    dd 0x81028102    ; 00030: s_add_co_i32 s2, s2, 1
    dd 0xb884199c    ; 00034: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96020275    ; 00038: s_mul_i32 s2, ttmp9, s2
    dd 0xbf8704d9    ; 0003c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81030203    ; 00040: s_add_co_i32 s3, s3, s2
    dd 0xbf068004    ; 00044: s_cmp_eq_u32 s4, 0
    dd 0x98180375    ; 00048: s_cselect_b32 s24, ttmp9, s3
    dd 0xbfc70000    ; 0004c: s_wait_kmcnt 0x0
    dd 0x84028117    ; 00050: s_lshl_b32 s2, s23, 1
    dd 0xbf090218    ; 00054: s_cmp_ge_u32 s24, s2
    dd 0xbfa2063e    ; 00058: s_cbranch_scc1 1598
    dd 0xbf850002    ; 0005c: s_clause 0x2
    dd 0xf4100080, 0xf8000054    ; 00060: s_load_b32 s2, s[0:1], 0x54 nv
    dd 0xf4102500, 0xf8000058    ; 00068: s_load_b64 s[20:21], s[0:1], 0x58 nv
    dd 0xf4108100, 0xf8000000    ; 00070: s_load_b512 s[4:19], s[0:1], 0x0 nv
    dd 0x7e060500    ; 00078: v_readfirstlane_b32 s3, v0
    dd 0x3618009f    ; 0007c: v_and_b32_e32 v12, 31, v0
    dd 0x85168503    ; 00080: s_lshr_b32 s22, s3, 5
    dd 0xbfc70000    ; 00084: s_wait_kmcnt 0x0
    dd 0xbf078002    ; 00088: s_cmp_lg_u32 s2, 0
    dd 0x9802ff02, 0x00000700    ; 0008c: s_cselect_b32 s2, s2, 0x700
    dd 0xbf091718    ; 00094: s_cmp_ge_u32 s24, s23
    dd 0xbfa20078    ; 00098: s_cbranch_scc1 120
    dd 0x8b08ff03, 0x00000060    ; 0009c: s_and_b32 s8, s3, 0x60
    dd 0xbe990080    ; 000a4: s_mov_b32 s25, 0
    dd 0x840c8108    ; 000a8: s_lshl_b32 s12, s8, 1
    dd 0xbe830019    ; 000ac: s_mov_b32 s3, s25
    dd 0xbf068014    ; 000b0: s_cmp_eq_u32 s20, 0
    dd 0xbe8000ff, 0x00000480    ; 000b4: s_mov_b32 s0, 0x480
    dd 0xbf870009    ; 000bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000000, 0x16540c0d    ; 000c0: v_dual_mov_b32 v13, 0 :: v_dual_bitop2_b32 v22, s0, v12 bitop3:0x54
    dd 0xbe890019    ; 000cc: s_mov_b32 s9, s25
    dd 0xaa801802    ; 000d0: s_mul_u64 s[0:1], s[2:3], s[24:25]
    dd 0xbe8d0019    ; 000d4: s_mov_b32 s13, s25
    dd 0x980a80c1    ; 000d8: s_cselect_b32 s10, -1, 0
    dd 0xa9820800    ; 000dc: s_add_nc_u64 s[2:3], s[0:1], s[8:9]
    dd 0x8b6a0a7e    ; 000e0: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xa9800c06    ; 000e4: s_add_nc_u64 s[0:1], s[6:7], s[12:13]
    dd 0xbfa400c9    ; 000e8: s_cbranch_vccnz 201
    dd 0x84868102    ; 000ec: s_lshl_b64 s[6:7], s[2:3], 1
    dd 0xbf870009    ; 000f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860604    ; 000f4: s_add_nc_u64 s[6:7], s[4:5], s[6:7]
    dd 0xbf850012    ; 000f8: s_clause 0x12
    dd 0xee048000, 0x00010001, 0x0000000c    ; 000fc: global_load_u16 v1, v12, s[0:1] scale_offset
    dd 0xee048000, 0x00010002, 0x0001000c    ; 00108: global_load_u16 v2, v12, s[0:1] offset:256 scale_offset
    dd 0xee048000, 0x00010003, 0x0002000c    ; 00114: global_load_u16 v3, v12, s[0:1] offset:512 scale_offset
    dd 0xee048000, 0x00010004, 0x0003000c    ; 00120: global_load_u16 v4, v12, s[0:1] offset:768 scale_offset
    dd 0xee048006, 0x00010005, 0x0000000c    ; 0012c: global_load_u16 v5, v12, s[6:7] scale_offset
    dd 0xee048006, 0x00010006, 0x0001000c    ; 00138: global_load_u16 v6, v12, s[6:7] offset:256 scale_offset
    dd 0xee048006, 0x00010007, 0x0002000c    ; 00144: global_load_u16 v7, v12, s[6:7] offset:512 scale_offset
    dd 0xee048006, 0x00010008, 0x0003000c    ; 00150: global_load_u16 v8, v12, s[6:7] offset:768 scale_offset
    dd 0xee048006, 0x00010009, 0x0004000c    ; 0015c: global_load_u16 v9, v12, s[6:7] offset:1024 scale_offset
    dd 0xee048006, 0x0001000b, 0x0005000c    ; 00168: global_load_u16 v11, v12, s[6:7] offset:1280 scale_offset
    dd 0xee048006, 0x0001000e, 0x0006000c    ; 00174: global_load_u16 v14, v12, s[6:7] offset:1536 scale_offset
    dd 0xee048006, 0x0001000f, 0x0007000c    ; 00180: global_load_u16 v15, v12, s[6:7] offset:1792 scale_offset
    dd 0xee048006, 0x00010017, 0x0008000c    ; 0018c: global_load_u16 v23, v12, s[6:7] offset:2048 scale_offset
    dd 0xee048006, 0x00010018, 0x0009000c    ; 00198: global_load_u16 v24, v12, s[6:7] offset:2304 scale_offset
    dd 0xee048000, 0x00010019, 0x0004000c    ; 001a4: global_load_u16 v25, v12, s[0:1] offset:1024 scale_offset
    dd 0xee048000, 0x0001001a, 0x0005000c    ; 001b0: global_load_u16 v26, v12, s[0:1] offset:1280 scale_offset
    dd 0xee048000, 0x0001001b, 0x0006000c    ; 001bc: global_load_u16 v27, v12, s[0:1] offset:1536 scale_offset
    dd 0xee048000, 0x0001001c, 0x0007000c    ; 001c8: global_load_u16 v28, v12, s[0:1] offset:1792 scale_offset
    dd 0xee048000, 0x0001001d, 0x0008000c    ; 001d4: global_load_u16 v29, v12, s[0:1] offset:2048 scale_offset
    dd 0xbfc00011    ; 001e0: s_wait_loadcnt 0x11
    dd 0xcf451090, 0x00010090, 0x0100020a    ; 001e4: v_dual_lshlrev_b32 v10, 16, v1 :: v_dual_lshlrev_b32 v1, 16, v2
    dd 0xbfc0000f    ; 001f0: s_wait_loadcnt 0xf
    dd 0xcf451090, 0x00030090, 0x03000402    ; 001f4: v_dual_lshlrev_b32 v2, 16, v3 :: v_dual_lshlrev_b32 v3, 16, v4
    dd 0xbfc0000d    ; 00200: s_wait_loadcnt 0xd
    dd 0xcf451090, 0x00050090, 0x15000614    ; 00204: v_dual_lshlrev_b32 v20, 16, v5 :: v_dual_lshlrev_b32 v21, 16, v6
    dd 0xbfc0000b    ; 00210: s_wait_loadcnt 0xb
    dd 0xcf451090, 0x00070090, 0x13000812    ; 00214: v_dual_lshlrev_b32 v18, 16, v7 :: v_dual_lshlrev_b32 v19, 16, v8
    dd 0xbfc00009    ; 00220: s_wait_loadcnt 0x9
    dd 0xcf451090, 0x00090090, 0x11000b10    ; 00224: v_dual_lshlrev_b32 v16, 16, v9 :: v_dual_lshlrev_b32 v17, 16, v11
    dd 0xbfc00007    ; 00230: s_wait_loadcnt 0x7
    dd 0xcf451090, 0x000e0090, 0x0f000f0e    ; 00234: v_dual_lshlrev_b32 v14, 16, v14 :: v_dual_lshlrev_b32 v15, 16, v15
    dd 0xbfc00005    ; 00240: s_wait_loadcnt 0x5
    dd 0xcf451090, 0x00170090, 0x09001817    ; 00244: v_dual_lshlrev_b32 v23, 16, v23 :: v_dual_lshlrev_b32 v9, 16, v24
    dd 0xbfc00003    ; 00250: s_wait_loadcnt 0x3
    dd 0xcf451090, 0x00190090, 0x05001a04    ; 00254: v_dual_lshlrev_b32 v4, 16, v25 :: v_dual_lshlrev_b32 v5, 16, v26
    dd 0xbfc00001    ; 00260: s_wait_loadcnt 0x1
    dd 0xcf451090, 0x001b0090, 0x07001c06    ; 00264: v_dual_lshlrev_b32 v6, 16, v27 :: v_dual_lshlrev_b32 v7, 16, v28
    dd 0xbfc00000    ; 00270: s_wait_loadcnt 0x0
    dd 0x30103a90    ; 00274: v_lshlrev_b32_e32 v8, 16, v29
    dd 0xbfa000b4    ; 00278: s_branch 180
    dd 0x81901718    ; 0027c: s_sub_co_i32 s16, s24, s23
    dd 0xbe910080    ; 00280: s_mov_b32 s17, 0
    dd 0xbf870009    ; 00284: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84868210    ; 00288: s_lshl_b64 s[6:7], s[16:17], 2
    dd 0xbf0c8015    ; 0028c: s_bitcmp0_b32 s21, 0
    dd 0xa98c060c    ; 00290: s_add_nc_u64 s[12:13], s[12:13], s[6:7]
    dd 0xf4000486, 0xf8000000    ; 00294: s_load_b32 s18, s[12:13], 0x0
    dd 0xbfa1000c    ; 0029c: s_cbranch_scc0 12
    dd 0xbfc70000    ; 002a0: s_wait_kmcnt 0x0
    dd 0x85068212    ; 002a4: s_lshr_b32 s6, s18, 2
    dd 0x8b078f12    ; 002a8: s_and_b32 s7, s18, 15
    dd 0x8b06ff06, 0x3ffffffc    ; 002ac: s_and_b32 s6, s6, 0x3ffffffc
    dd 0xf4000187, 0x0c000000    ; 002b4: s_load_b32 s6, s[14:15], s6 offset:0x0
    dd 0xbfc70000    ; 002bc: s_wait_kmcnt 0x0
    dd 0x84068406    ; 002c0: s_lshl_b32 s6, s6, 4
    dd 0xbf870009    ; 002c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c060706    ; 002c8: s_or_b32 s6, s6, s7
    dd 0xbfa00003    ; 002cc: s_branch 3
    dd 0xa986060e    ; 002d0: s_add_nc_u64 s[6:7], s[14:15], s[6:7]
    dd 0xf4000183, 0xf8000000    ; 002d4: s_load_b32 s6, s[6:7], 0x0
    dd 0x8b0cff03, 0x00000060    ; 002dc: s_and_b32 s12, s3, 0x60
    dd 0xca100080, 0x060c0080    ; 002e4: v_dual_mov_b32 v6, 0 :: v_dual_mov_b32 v13, 0
    dd 0x7e0e0280    ; 002ec: v_mov_b32_e32 v7, 0
    dd 0xbf08bf03    ; 002f0: s_cmp_gt_u32 s3, 63
    dd 0xbe8d0080    ; 002f4: s_mov_b32 s13, 0
    dd 0x980e80c1    ; 002f8: s_cselect_b32 s14, -1, 0
    dd 0xbf0ac003    ; 002fc: s_cmp_lt_u32 s3, 64
    dd 0xbfa2000f    ; 00300: s_cbranch_scc1 15
    dd 0x8183c00c    ; 00304: s_sub_co_i32 s3, s12, 64
    dd 0xbe93000d    ; 00308: s_mov_b32 s19, s13
    dd 0xd6570002, 0x000d3d00    ; 0030c: v_and_or_b32 v2, v0, 30, s3
    dd 0xbfc70000    ; 00314: s_wait_kmcnt 0x0
    dd 0x84928812    ; 00318: s_lshl_b64 s[18:19], s[18:19], 8
    dd 0xbf870099    ; 0031c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xa98a120a    ; 00320: s_add_nc_u64 s[10:11], s[10:11], s[18:19]
    dd 0x3406049f    ; 00324: v_ashrrev_i32_e32 v3, 31, v2
    dd 0xbf870001    ; 00328: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00290502    ; 0032c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[10:11]
    dd 0xee05407c, 0x00000006, 0x00000002    ; 00334: global_load_b64 v[6:7], v[2:3], off
    dd 0x840a810c    ; 00340: s_lshl_b32 s10, s12, 1
    dd 0xbe83000d    ; 00344: s_mov_b32 s3, s13
    dd 0xbf068014    ; 00348: s_cmp_eq_u32 s20, 0
    dd 0x381c18ff, 0x00000180    ; 0034c: v_or_b32_e32 v14, 0x180, v12
    dd 0xaa821002    ; 00354: s_mul_u64 s[2:3], s[2:3], s[16:17]
    dd 0x980f80c1    ; 00358: s_cselect_b32 s15, -1, 0
    dd 0xbe8b000d    ; 0035c: s_mov_b32 s11, s13
    dd 0x8b6a0f7e    ; 00360: s_and_b32 vcc_lo, exec_lo, s15
    dd 0xa982020c    ; 00364: s_add_nc_u64 s[2:3], s[12:13], s[2:3]
    dd 0xa9880a08    ; 00368: s_add_nc_u64 s[8:9], s[8:9], s[10:11]
    dd 0xbfa4062a    ; 0036c: s_cbranch_vccnz 1578
    dd 0x848a8102    ; 00370: s_lshl_b64 s[10:11], s[2:3], 1
    dd 0xbf870009    ; 00374: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa98a0a04    ; 00378: s_add_nc_u64 s[10:11], s[4:5], s[10:11]
    dd 0xbf850006    ; 0037c: s_clause 0x6
    dd 0xee048008, 0x00010001, 0x0000000c    ; 00380: global_load_u16 v1, v12, s[8:9] scale_offset
    dd 0xee048008, 0x00010002, 0x0001000c    ; 0038c: global_load_u16 v2, v12, s[8:9] offset:256 scale_offset
    dd 0xee04800a, 0x00010003, 0x000a000c    ; 00398: global_load_u16 v3, v12, s[10:11] offset:2560 scale_offset
    dd 0xee04800a, 0x00010005, 0x000b000c    ; 003a4: global_load_u16 v5, v12, s[10:11] offset:2816 scale_offset
    dd 0xee04800a, 0x00010008, 0x000c000c    ; 003b0: global_load_u16 v8, v12, s[10:11] offset:3072 scale_offset
    dd 0xee04800a, 0x00010009, 0x000d000c    ; 003bc: global_load_u16 v9, v12, s[10:11] offset:3328 scale_offset
    dd 0xee048008, 0x0001000f, 0x0002000c    ; 003c8: global_load_u16 v15, v12, s[8:9] offset:512 scale_offset
    dd 0xbfc00005    ; 003d4: s_wait_loadcnt 0x5
    dd 0xcf451090, 0x00010090, 0x01000204    ; 003d8: v_dual_lshlrev_b32 v4, 16, v1 :: v_dual_lshlrev_b32 v1, 16, v2
    dd 0xbfc00003    ; 003e4: s_wait_loadcnt 0x3
    dd 0xcf451090, 0x00030090, 0x0b00050a    ; 003e8: v_dual_lshlrev_b32 v10, 16, v3 :: v_dual_lshlrev_b32 v11, 16, v5
    dd 0xbfc00001    ; 003f4: s_wait_loadcnt 0x1
    dd 0xcf451090, 0x00080090, 0x09000908    ; 003f8: v_dual_lshlrev_b32 v8, 16, v8 :: v_dual_lshlrev_b32 v9, 16, v9
    dd 0xbfc00000    ; 00404: s_wait_loadcnt 0x0
    dd 0x30041e90    ; 00408: v_lshlrev_b32_e32 v2, 16, v15
    dd 0xbfa00621    ; 0040c: s_branch 1569
    dd 0x84868202    ; 00410: s_lshl_b64 s[6:7], s[2:3], 2
    dd 0xbf870009    ; 00414: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860604    ; 00418: s_add_nc_u64 s[6:7], s[4:5], s[6:7]
    dd 0xbf850012    ; 0041c: s_clause 0x12
    dd 0xee048000, 0x00010001, 0x0000000c    ; 00420: global_load_u16 v1, v12, s[0:1] scale_offset
    dd 0xee048000, 0x00010002, 0x0001000c    ; 0042c: global_load_u16 v2, v12, s[0:1] offset:256 scale_offset
    dd 0xee048000, 0x00010003, 0x0002000c    ; 00438: global_load_u16 v3, v12, s[0:1] offset:512 scale_offset
    dd 0xee048000, 0x00010004, 0x0003000c    ; 00444: global_load_u16 v4, v12, s[0:1] offset:768 scale_offset
    dd 0xee048000, 0x00010005, 0x0004000c    ; 00450: global_load_u16 v5, v12, s[0:1] offset:1024 scale_offset
    dd 0xee048000, 0x00010006, 0x0005000c    ; 0045c: global_load_u16 v6, v12, s[0:1] offset:1280 scale_offset
    dd 0xee048000, 0x00010007, 0x0006000c    ; 00468: global_load_u16 v7, v12, s[0:1] offset:1536 scale_offset
    dd 0xee048000, 0x00010008, 0x0007000c    ; 00474: global_load_u16 v8, v12, s[0:1] offset:1792 scale_offset
    dd 0xee050006, 0x00010015, 0x0002000c    ; 00480: global_load_b32 v21, v12, s[6:7] offset:512 scale_offset
    dd 0xee050006, 0x00010012, 0x0004000c    ; 0048c: global_load_b32 v18, v12, s[6:7] offset:1024 scale_offset
    dd 0xee050006, 0x00010013, 0x0006000c    ; 00498: global_load_b32 v19, v12, s[6:7] offset:1536 scale_offset
    dd 0xee050006, 0x00010010, 0x0008000c    ; 004a4: global_load_b32 v16, v12, s[6:7] offset:2048 scale_offset
    dd 0xee050006, 0x00010011, 0x000a000c    ; 004b0: global_load_b32 v17, v12, s[6:7] offset:2560 scale_offset
    dd 0xee050006, 0x0001000e, 0x000c000c    ; 004bc: global_load_b32 v14, v12, s[6:7] offset:3072 scale_offset
    dd 0xee048000, 0x0001000b, 0x0008000c    ; 004c8: global_load_u16 v11, v12, s[0:1] offset:2048 scale_offset
    dd 0xee050006, 0x00010014, 0x0000000c    ; 004d4: global_load_b32 v20, v12, s[6:7] scale_offset
    dd 0xee050006, 0x0001000f, 0x000e000c    ; 004e0: global_load_b32 v15, v12, s[6:7] offset:3584 scale_offset
    dd 0xee050006, 0x00010017, 0x0010000c    ; 004ec: global_load_b32 v23, v12, s[6:7] offset:4096 scale_offset
    dd 0xee050006, 0x00010009, 0x0012000c    ; 004f8: global_load_b32 v9, v12, s[6:7] offset:4608 scale_offset
    dd 0xbfc00011    ; 00504: s_wait_loadcnt 0x11
    dd 0xcf451090, 0x00010090, 0x0100020a    ; 00508: v_dual_lshlrev_b32 v10, 16, v1 :: v_dual_lshlrev_b32 v1, 16, v2
    dd 0xbfc0000f    ; 00514: s_wait_loadcnt 0xf
    dd 0xcf451090, 0x00030090, 0x03000402    ; 00518: v_dual_lshlrev_b32 v2, 16, v3 :: v_dual_lshlrev_b32 v3, 16, v4
    dd 0xbfc0000d    ; 00524: s_wait_loadcnt 0xd
    dd 0xcf451090, 0x00050090, 0x05000604    ; 00528: v_dual_lshlrev_b32 v4, 16, v5 :: v_dual_lshlrev_b32 v5, 16, v6
    dd 0xbfc0000b    ; 00534: s_wait_loadcnt 0xb
    dd 0xcf451090, 0x00070090, 0x07000806    ; 00538: v_dual_lshlrev_b32 v6, 16, v7 :: v_dual_lshlrev_b32 v7, 16, v8
    dd 0xbfc00004    ; 00544: s_wait_loadcnt 0x4
    dd 0x30101690    ; 00548: v_lshlrev_b32_e32 v8, 16, v11
    dd 0xee048000, 0x00010016, 0x00000016    ; 0054c: global_load_u16 v22, v22, s[0:1] scale_offset
    dd 0xbfc00004    ; 00558: s_wait_loadcnt 0x4
    dd 0xcc284018, 0x1a022914    ; 0055c: v_pk_mul_f32 v[24:25], v[20:21], v[20:21]
    dd 0xcc28401a, 0x1a022512    ; 00564: v_pk_mul_f32 v[26:27], v[18:19], v[18:19]
    dd 0xbfc50000    ; 0056c: s_wait_xcnt 0x0
    dd 0xbe8100ff, 0x76543210    ; 00570: s_mov_b32 s1, 0x76543210
    dd 0xd44a0000, 0x02021880    ; 00578: v_cmp_eq_u32_e64 s0, 0, v12
    dd 0x06163318    ; 00580: v_add_f32_e32 v11, v24, v25
    dd 0xcc284018, 0x1a022110    ; 00584: v_pk_mul_f32 v[24:25], v[16:17], v[16:17]
    dd 0xbf870092    ; 0058c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0616350b    ; 00590: v_add_f32_e32 v11, v11, v26
    dd 0x0616370b    ; 00594: v_add_f32_e32 v11, v11, v27
    dd 0xbfc00003    ; 00598: s_wait_loadcnt 0x3
    dd 0xcc28401a, 0x1a021d0e    ; 0059c: v_pk_mul_f32 v[26:27], v[14:15], v[14:15]
    dd 0xbf870132    ; 005a4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x0616310b    ; 005a8: v_add_f32_e32 v11, v11, v24
    dd 0xbfc00002    ; 005ac: s_wait_loadcnt 0x2
    dd 0x10302f17    ; 005b0: v_mul_f32_e32 v24, v23, v23
    dd 0x0616330b    ; 005b4: v_add_f32_e32 v11, v11, v25
    dd 0xbf870091    ; 005b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0616350b    ; 005bc: v_add_f32_e32 v11, v11, v26
    dd 0x0616370b    ; 005c0: v_add_f32_e32 v11, v11, v27
    dd 0xbfc00001    ; 005c4: s_wait_loadcnt 0x1
    dd 0xbf870091    ; 005c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc906310b, 0x0b181309    ; 005cc: v_dual_add_f32 v11, v11, v24 :: v_dual_mul_f32 v24, v9, v9
    dd 0x0616310b    ; 005d4: v_add_f32_e32 v11, v11, v24
    dd 0xbf870091    ; 005d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e30030b    ; 005dc: v_mov_b32_e32 v24, v11
    dd 0xd65c0018, 0x03fc0318, 0xfedcba98    ; 005e0: v_permlanex16_b32 v24, v24, s1, 0xfedcba98
    dd 0xbf870091    ; 005ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0616310b    ; 005f0: v_add_f32_e32 v11, v11, v24
    dd 0x061616fa, 0xff09680b    ; 005f4: v_add_f32_dpp v11, v11, v11 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 005fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061616fa, 0xff09640b    ; 00600: v_add_f32_dpp v11, v11, v11 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x061616fa, 0xff084e0b    ; 00608: v_add_f32_dpp v11, v11, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870001    ; 00610: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e3002fa, 0xff08b10b    ; 00614: v_mov_b32_dpp v24, v11 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe862000    ; 0061c: s_and_saveexec_b32 s6, s0
    dd 0x84078216    ; 00620: s_lshl_b32 s7, s22, 2
    dd 0xbf870481    ; 00624: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xc910310b, 0x0b180007    ; 00628: v_dual_add_f32 v11, v11, v24 :: v_dual_mov_b32 v24, s7
    dd 0xd8340000, 0x00000b18    ; 00630: ds_store_b32 v24, v11
    dd 0x8c7e067e    ; 00638: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc80000    ; 0063c: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 00640: s_barrier_signal -1
    dd 0xcf212080, 0x00000083, 0x00400019    ; 00644: v_dual_mov_b32 v25, 0 :: v_dual_bitop2_b32 v0, 3, v0 bitop3:0x40
    dd 0xbf94ffff    ; 00650: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x1a000019    ; 00654: ds_load_b128 v[26:29], v25
    dd 0x7e323880    ; 0065c: v_mov_b16_e32 v25.l, 0
    dd 0xbfc60000    ; 00660: s_wait_dscnt 0x0
    dd 0x7e0c051a    ; 00664: v_readfirstlane_b32 s6, v26
    dd 0x7e0e051b    ; 00668: v_readfirstlane_b32 s7, v27
    dd 0x7e16051c    ; 0066c: v_readfirstlane_b32 s11, v28
    dd 0x7e18051d    ; 00670: v_readfirstlane_b32 s12, v29
    dd 0xa0060706    ; 00674: s_add_f32 s6, s6, s7
    dd 0xa0070c0b    ; 00678: s_add_f32 s7, s11, s12
    dd 0xbf87059b    ; 0067c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0060706    ; 00680: s_add_f32 s6, s6, s7
    dd 0xa206ff06, 0x3a4ccccd    ; 00684: s_mul_f32 s6, s6, 0x3a4ccccd
    dd 0xbf87059b    ; 0068c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa006ff06, 0x1e3ce508    ; 00690: s_add_f32 s6, s6, 0x1e3ce508
    dd 0xa207ff06, 0x4f800000    ; 00698: s_mul_f32 s7, s6, 0x4f800000
    dd 0xbf41ff06, 0x0f800000    ; 006a0: s_cmp_lt_f32 s6, 0xf800000
    dd 0xbf87049a    ; 006a8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98070607    ; 006ac: s_cselect_b32 s7, s7, s6
    dd 0xd688000b, 0x02010007    ; 006b0: v_s_sqrt_f32 s11, s7
    dd 0xbe8d0007    ; 006b8: s_mov_b32 s13, s7
    dd 0xbf870495    ; 006bc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x810cc10b    ; 006c0: s_add_co_i32 s12, s11, -1
    dd 0x8d0eff0c, 0x80000000    ; 006c4: s_xor_b32 s14, s12, 0x80000000
    dd 0xbf870529    ; 006cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_2)
    dd 0xa38d0b0e    ; 006d0: s_fmac_f32 s13, s14, s11
    dd 0xbe8e0007    ; 006d4: s_mov_b32 s14, s7
    dd 0xbf43800d    ; 006d8: s_cmp_le_f32 s13, 0
    dd 0x980c0b0c    ; 006dc: s_cselect_b32 s12, s12, s11
    dd 0x810d810b    ; 006e0: s_add_co_i32 s13, s11, 1
    dd 0xbf870499    ; 006e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d0fff0d, 0x80000000    ; 006e8: s_xor_b32 s15, s13, 0x80000000
    dd 0xa38e0b0f    ; 006f0: s_fmac_f32 s14, s15, s11
    dd 0xd47e000b, 0x0201fe07, 0x00000260    ; 006f4: v_cmp_class_f32_e64 s11, s7, 0x260
    dd 0xbf8705ca    ; 00700: s_delay_alu instid0(SALU_CYCLE_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf44800e    ; 00704: s_cmp_gt_f32 s14, 0
    dd 0x980c0c0d    ; 00708: s_cselect_b32 s12, s13, s12
    dd 0xbf41ff06, 0x0f800000    ; 0070c: s_cmp_lt_f32 s6, 0xf800000
    dd 0xa206ff0c, 0x37800000    ; 00714: s_mul_f32 s6, s12, 0x37800000
    dd 0x98060c06    ; 0071c: s_cselect_b32 s6, s6, s12
    dd 0xbf07800b    ; 00720: s_cmp_lg_u32 s11, 0
    dd 0x98060607    ; 00724: s_cselect_b32 s6, s7, s6
    dd 0xbf870129    ; 00728: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c0b, 0x03c80c06    ; 0072c: v_div_scale_f32 v11, null, s6, s6, 1.0
    dd 0xd6fc6a1b, 0x03c80cf2    ; 00734: v_div_scale_f32 v27, vcc_lo, 1.0, s6, 1.0
    dd 0x7e30550b    ; 0073c: v_rcp_f32_e32 v24, v11
    dd 0x3a3416ff, 0x80000000    ; 00740: v_xor_b32_e32 v26, 0x80000000, v11
    dd 0xbf870085    ; 00748: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x03ca311a    ; 0074c: v_fma_f32 v11, v26, v24, 1.0
    dd 0xbf870091    ; 00754: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5630310b    ; 00758: v_fmac_f32_e32 v24, v11, v24
    dd 0x1016311b    ; 0075c: v_mul_f32_e32 v11, v27, v24
    dd 0xbf870091    ; 00760: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001c, 0x046e171a    ; 00764: v_fma_f32 v28, v26, v11, v27
    dd 0x5616311c    ; 0076c: v_fmac_f32_e32 v11, v28, v24
    dd 0xbf870091    ; 00770: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5636171a    ; 00774: v_fmac_f32_e32 v27, v26, v11
    dd 0xd637000b, 0x042e311b    ; 00778: v_div_fmas_f32 v11, v27, v24, v11
    dd 0xbf8704a1    ; 00780: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6270018, 0x03c80d0b    ; 00784: v_div_fixup_f32 v24, v11, s6, 1.0
    dd 0xaa86ff18, 0x00000500    ; 0078c: s_mul_u64 s[6:7], s[24:25], 0x500
    dd 0xa9860610    ; 00794: s_add_nc_u64 s[6:7], s[16:17], s[6:7]
    dd 0xbf8700a1    ; 00798: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x10162918    ; 0079c: v_mul_f32_e32 v11, v24, v20
    dd 0xa9860806    ; 007a0: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0x1014170a    ; 007a4: v_mul_f32_e32 v10, v10, v11
    dd 0xbf870091    ; 007a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 007ac: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 007b4: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870091    ; 007c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361614ff, 0xffff0000    ; 007c4: v_and_b32_e32 v11, 0xffff0000, v10
    dd 0x362816ff, 0x7fffffff    ; 007cc: v_and_b32_e32 v20, 0x7fffffff, v11
    dd 0xbf870091    ; 007d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c1616fa, 0xff88b114    ; 007d8: v_max_num_f32_dpp v11, v20, |v11| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c1616fa, 0xff084e0b    ; 007e0: v_max_num_f32_dpp v11, v11, v11 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 007e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c1616fa, 0xff09640b    ; 007ec: v_max_num_f32_dpp v11, v11, v11 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c1616fa, 0xff09680b    ; 007f4: v_max_num_f32_dpp v11, v11, v11 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 007fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e28030b    ; 00800: v_mov_b32_e32 v20, v11
    dd 0xd65c0014, 0x03fc0314, 0xfedcba98    ; 00804: v_permlanex16_b32 v20, v20, s1, 0xfedcba98
    dd 0xbe8100ff, 0xc3e00000    ; 00810: s_mov_b32 s1, 0xc3e00000
    dd 0xbf870091    ; 00818: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a000b, 0x03fe290b, 0x38d1b717    ; 0081c: v_max3_num_f32 v11, v11, v20, 0x38d1b717
    dd 0xd6fc7c14, 0x042dfeff, 0x43e00000    ; 00828: v_div_scale_f32 v20, null, 0x43e00000, 0x43e00000, v11
    dd 0xd6fc6a1c, 0x042dff0b, 0x43e00000    ; 00834: v_div_scale_f32 v28, vcc_lo, v11, 0x43e00000, v11
    dd 0xbf8702a2    ; 00840: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e345514    ; 00844: v_rcp_f32_e32 v26, v20
    dd 0x7e000000    ; 00848: v_nop
    dd 0xd613001b, 0x23ca3514    ; 0084c: v_fma_f32 v27, -v20, v26, 1.0
    dd 0xbf870091    ; 00854: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5634351b    ; 00858: v_fmac_f32_e32 v26, v27, v26
    dd 0x1036351c    ; 0085c: v_mul_f32_e32 v27, v28, v26
    dd 0xbf870091    ; 00860: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001d, 0x24723714    ; 00864: v_fma_f32 v29, -v20, v27, v28
    dd 0x5636351d    ; 0086c: v_fmac_f32_e32 v27, v29, v26
    dd 0xbf870091    ; 00870: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130014, 0x24723714    ; 00874: v_fma_f32 v20, -v20, v27, v28
    dd 0xd6370014, 0x046e3514    ; 0087c: v_div_fmas_f32 v20, v20, v26, v27
    dd 0xbf870091    ; 00884: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd627000b, 0x042dff14, 0x43e00000    ; 00888: v_div_fixup_f32 v11, v20, 0x43e00000, v11
    dd 0x4a1616ff, 0x007fffff    ; 00894: v_add_nc_u32_e32 v11, 0x7fffff, v11
    dd 0xbf870091    ; 0089c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32161697    ; 008a0: v_lshrrev_b32_e32 v11, 23, v11
    dd 0x262816ff, 0x000000fe    ; 008a4: v_min_u32_e32 v20, 0xfe, v11
    dd 0x7c9a1680    ; 008ac: v_cmp_ne_u32_e32 vcc_lo, 0, v11
    dd 0xbf870092    ; 008b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02282881    ; 008b4: v_cndmask_b32_e32 v20, 1, v20, vcc_lo
    dd 0x30162897    ; 008b8: v_lshlrev_b32_e32 v11, 23, v20
    dd 0x7c9a28ff, 0x000000fe    ; 008bc: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v20
    dd 0xbf870092    ; 008c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c1616ff, 0x7f000000    ; 008c8: v_sub_nc_u32_e32 v11, 0x7f000000, v11
    dd 0x021616ff, 0x00400000    ; 008d0: v_cndmask_b32_e32 v11, 0x400000, v11, vcc_lo
    dd 0xbf870091    ; 008d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d080a, 0x8a02170a    ; 008dc: v_fma_mix_f32_bf16 v10, v10, v11, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd669000a, 0x03fc030a, 0x43e00000    ; 008e4: v_maxmin_num_f32 v10, v10, s1, 0x43e00000
    dd 0xd44a0001, 0x02020080    ; 008f0: v_cmp_eq_u32_e64 s1, 0, v0
    dd 0xbf870092    ; 008f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e1602fa, 0xff08b10a    ; 008fc: v_mov_b32_dpp v11, v10 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd7690019, 0x0202170a    ; 00904: v_cvt_pk_fp8_f32 v25.l, v10, v11
    dd 0x50141806    ; 0090c: v_add_nc_u64_e32 v[10:11], s[6:7], v[12:13]
    dd 0xbf870002    ; 00910: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e0002fa, 0xff084e19    ; 00914: v_mov_b32_dpp v0, v25 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe862001    ; 0091c: s_and_saveexec_b32 s6, s1
    dd 0xbfa50008    ; 00920: s_cbranch_execz 8
    dd 0xbf870091    ; 00924: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30000090    ; 00928: v_lshlrev_b32_e32 v0, 16, v0
    dd 0xd6570000, 0x0401ff19, 0x0000ffff    ; 0092c: v_and_or_b32 v0, v25, 0xffff, v0
    dd 0xee06807c, 0x00000000, 0x0000000a    ; 00938: global_store_b32 v[10:11], v0, off
    dd 0xbfc50000    ; 00944: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 00948: s_or_b32 exec_lo, exec_lo, s6
    dd 0xaa86a818    ; 0094c: s_mul_u64 s[6:7], s[24:25], 40
    dd 0xbe970080    ; 00950: s_mov_b32 s23, 0
    dd 0xa9860612    ; 00954: s_add_nc_u64 s[6:7], s[18:19], s[6:7]
    dd 0xbf870009    ; 00958: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9861606    ; 0095c: s_add_nc_u64 s[6:7], s[6:7], s[22:23]
    dd 0xbe882000    ; 00960: s_and_saveexec_b32 s8, s0
    dd 0xbfa50004    ; 00964: s_cbranch_execz 4
    dd 0x7e000280    ; 00968: v_mov_b32_e32 v0, 0
    dd 0xee060006, 0x0a000000, 0x00000000    ; 0096c: global_store_b8 v0, v20, s[6:7]
    dd 0xbfc50000    ; 00978: s_wait_xcnt 0x0
    dd 0x8c7e087e    ; 0097c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf0d8115    ; 00980: s_bitcmp1_b32 s21, 1
    dd 0x980b80c1    ; 00984: s_cselect_b32 s11, -1, 0
    dd 0x84888202    ; 00988: s_lshl_b64 s[8:9], s[2:3], 2
    dd 0x8b0a0b0a    ; 0098c: s_and_b32 s10, s10, s11
    dd 0xa9880804    ; 00990: s_add_nc_u64 s[8:9], s[4:5], s[8:9]
    dd 0x8b0b7e0a    ; 00994: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 00998: s_cbranch_scc0 4
    dd 0x7e000280    ; 0099c: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x0000000c    ; 009a0: global_store_b32 v12, v0, s[8:9] scale_offset
    dd 0xbfc50000    ; 009ac: s_wait_xcnt 0x0
    dd 0x10002b18    ; 009b0: v_mul_f32_e32 v0, v24, v21
    dd 0xbe8b00ff, 0x76543210    ; 009b4: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 009bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000101    ; 009c0: v_mul_f32_e32 v0, v1, v0
    dd 0xd6100001, 0x02052100    ; 009c4: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 009cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 009d0: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 009dc: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 009e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361a00ff, 0x7fffffff    ; 009e8: v_and_b32_e32 v13, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b10d    ; 009f0: v_max_num_f32_dpp v0, v13, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 009f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 009fc: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 00a04: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00a0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 00a10: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e1a0300    ; 00a18: v_mov_b32_e32 v13, v0
    dd 0xbf8700a1    ; 00a1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c000d, 0x03fc170d, 0xfedcba98    ; 00a20: v_permlanex16_b32 v13, v13, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 00a2c: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe1b00, 0x38d1b717    ; 00a34: v_max3_num_f32 v0, v0, v13, 0x38d1b717
    dd 0xbf870121    ; 00a40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c0d, 0x0401feff, 0x43e00000    ; 00a44: v_div_scale_f32 v13, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a19, 0x0401ff00, 0x43e00000    ; 00a50: v_div_scale_f32 v25, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e28550d    ; 00a5c: v_rcp_f32_e32 v20, v13
    dd 0x7e000000    ; 00a60: v_nop
    dd 0xbf870095    ; 00a64: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130015, 0x23ca290d    ; 00a68: v_fma_f32 v21, -v13, v20, 1.0
    dd 0x56282915    ; 00a70: v_fmac_f32_e32 v20, v21, v20
    dd 0xbf870091    ; 00a74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x102a2919    ; 00a78: v_mul_f32_e32 v21, v25, v20
    dd 0xd613001a, 0x24662b0d    ; 00a7c: v_fma_f32 v26, -v13, v21, v25
    dd 0xbf870091    ; 00a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a291a    ; 00a88: v_fmac_f32_e32 v21, v26, v20
    dd 0xd613000d, 0x24662b0d    ; 00a8c: v_fma_f32 v13, -v13, v21, v25
    dd 0xbf870091    ; 00a94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd637000d, 0x0456290d    ; 00a98: v_div_fmas_f32 v13, v13, v20, v21
    dd 0xd6270000, 0x0401ff0d, 0x43e00000    ; 00aa0: v_div_fixup_f32 v0, v13, 0x43e00000, v0
    dd 0xbf870091    ; 00aac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 00ab0: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 00ab8: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 00abc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x261a00ff, 0x000000fe    ; 00ac0: v_min_u32_e32 v13, 0xfe, v0
    dd 0x7c9a0080    ; 00ac8: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02001a81    ; 00acc: v_cndmask_b32_e32 v0, 1, v13, vcc_lo
    dd 0xbf870121    ; 00ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x301a0097    ; 00ad4: v_lshlrev_b32_e32 v13, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 00ad8: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c1a1aff, 0x7f000000    ; 00ae0: v_sub_nc_u32_e32 v13, 0x7f000000, v13
    dd 0xbf870091    ; 00ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x021a1aff, 0x00400000    ; 00aec: v_cndmask_b32_e32 v13, 0x400000, v13, vcc_lo
    dd 0xcc3d0801, 0x8a021b01    ; 00af4: v_fma_mix_f32_bf16 v1, v1, v13, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 00afc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd669000d, 0x03fc1701, 0x43e00000    ; 00b00: v_maxmin_num_f32 v13, v1, s11, 0x43e00000
    dd 0x7e020280    ; 00b0c: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 00b10: v_mov_b16_e32 v1.l, 0
    dd 0x7e2802fa, 0xff08b10d    ; 00b14: v_mov_b32_dpp v20, v13 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00b1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x0202290d    ; 00b20: v_cvt_pk_fp8_f32 v1.l, v13, v20
    dd 0x7e1a02fa, 0xff084e01    ; 00b28: v_mov_b32_dpp v13, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 00b30: s_and_saveexec_b32 s11, s1
    dd 0xbfa60388    ; 00b34: s_cbranch_execnz 904
    dd 0x8c7e0b7e    ; 00b38: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 00b3c: s_and_saveexec_b32 s11, s0
    dd 0xbfa60391    ; 00b40: s_cbranch_execnz 913
    dd 0x8c7e0b7e    ; 00b44: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 00b48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 00b4c: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 00b50: s_cbranch_scc0 4
    dd 0x7e000280    ; 00b54: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x0002000c    ; 00b58: global_store_b32 v12, v0, s[8:9] offset:512 scale_offset
    dd 0xbfc50000    ; 00b64: s_wait_xcnt 0x0
    dd 0x10002518    ; 00b68: v_mul_f32_e32 v0, v24, v18
    dd 0xbe8b00ff, 0x76543210    ; 00b6c: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 00b74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000102    ; 00b78: v_mul_f32_e32 v0, v2, v0
    dd 0xd6100001, 0x02052100    ; 00b7c: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 00b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 00b88: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 00b94: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 00b9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 00ba0: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 00ba8: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00bb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 00bb4: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 00bbc: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 00bc8: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 00bd0: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 00bd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 00bd8: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 00be4: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 00bec: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 00bf8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 00bfc: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a14, 0x0401ff00, 0x43e00000    ; 00c08: v_div_scale_f32 v20, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e1a5502    ; 00c14: v_rcp_f32_e32 v13, v2
    dd 0x7e000000    ; 00c18: v_nop
    dd 0xbf870095    ; 00c1c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x23ca1b02    ; 00c20: v_fma_f32 v18, -v2, v13, 1.0
    dd 0x561a1b12    ; 00c28: v_fmac_f32_e32 v13, v18, v13
    dd 0xbf870091    ; 00c2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10241b14    ; 00c30: v_mul_f32_e32 v18, v20, v13
    dd 0xd6130015, 0x24522502    ; 00c34: v_fma_f32 v21, -v2, v18, v20
    dd 0xbf870091    ; 00c3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56241b15    ; 00c40: v_fmac_f32_e32 v18, v21, v13
    dd 0xd6130002, 0x24522502    ; 00c44: v_fma_f32 v2, -v2, v18, v20
    dd 0xbf870091    ; 00c4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x044a1b02    ; 00c50: v_div_fmas_f32 v2, v2, v13, v18
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 00c58: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 00c64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 00c68: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 00c70: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 00c74: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 00c78: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 00c80: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 00c84: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870091    ; 00c88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040097    ; 00c8c: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x4c0404ff, 0x7f000000    ; 00c90: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0x7c9a00ff, 0x000000fe    ; 00c98: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0xbf870092    ; 00ca0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 00ca4: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 00cac: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 00cb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 00cb8: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 00cc4: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 00cc8: v_mov_b16_e32 v1.l, 0
    dd 0x7e1a02fa, 0xff08b102    ; 00ccc: v_mov_b32_dpp v13, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00cd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02021b02    ; 00cd8: v_cvt_pk_fp8_f32 v1.l, v2, v13
    dd 0x7e0402fa, 0xff084e01    ; 00ce0: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 00ce8: s_and_saveexec_b32 s11, s1
    dd 0xbfa60330    ; 00cec: s_cbranch_execnz 816
    dd 0x8c7e0b7e    ; 00cf0: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 00cf4: s_and_saveexec_b32 s11, s0
    dd 0xbfa60339    ; 00cf8: s_cbranch_execnz 825
    dd 0x8c7e0b7e    ; 00cfc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 00d00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 00d04: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 00d08: s_cbranch_scc0 4
    dd 0x7e000280    ; 00d0c: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x0004000c    ; 00d10: global_store_b32 v12, v0, s[8:9] offset:1024 scale_offset
    dd 0xbfc50000    ; 00d1c: s_wait_xcnt 0x0
    dd 0x10002718    ; 00d20: v_mul_f32_e32 v0, v24, v19
    dd 0xbe8b00ff, 0x76543210    ; 00d24: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 00d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000103    ; 00d30: v_mul_f32_e32 v0, v3, v0
    dd 0xd6100001, 0x02052100    ; 00d34: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 00d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 00d40: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 00d4c: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 00d54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 00d58: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 00d60: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00d68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 00d6c: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 00d74: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00d7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 00d80: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 00d88: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 00d8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 00d90: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 00d9c: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 00da4: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 00db0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 00db4: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a12, 0x0401ff00, 0x43e00000    ; 00dc0: v_div_scale_f32 v18, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 00dcc: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 00dd0: v_nop
    dd 0xbf870095    ; 00dd4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000d, 0x23ca0702    ; 00dd8: v_fma_f32 v13, -v2, v3, 1.0
    dd 0x5606070d    ; 00de0: v_fmac_f32_e32 v3, v13, v3
    dd 0xbf870091    ; 00de4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101a0712    ; 00de8: v_mul_f32_e32 v13, v18, v3
    dd 0xd6130013, 0x244a1b02    ; 00dec: v_fma_f32 v19, -v2, v13, v18
    dd 0xbf870091    ; 00df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561a0713    ; 00df8: v_fmac_f32_e32 v13, v19, v3
    dd 0xd6130002, 0x244a1b02    ; 00dfc: v_fma_f32 v2, -v2, v13, v18
    dd 0xbf870091    ; 00e04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04360702    ; 00e08: v_div_fmas_f32 v2, v2, v3, v13
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 00e10: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 00e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 00e20: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 00e28: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 00e2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 00e30: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 00e38: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 00e3c: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870091    ; 00e40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040097    ; 00e44: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x4c0404ff, 0x7f000000    ; 00e48: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0x7c9a00ff, 0x000000fe    ; 00e50: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0xbf870092    ; 00e58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 00e5c: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 00e64: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 00e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 00e70: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 00e7c: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 00e80: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 00e84: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 00e90: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 00e98: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 00ea0: s_and_saveexec_b32 s11, s1
    dd 0xbfa602d8    ; 00ea4: s_cbranch_execnz 728
    dd 0x8c7e0b7e    ; 00ea8: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 00eac: s_and_saveexec_b32 s11, s0
    dd 0xbfa602e1    ; 00eb0: s_cbranch_execnz 737
    dd 0x8c7e0b7e    ; 00eb4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 00eb8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 00ebc: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 00ec0: s_cbranch_scc0 4
    dd 0x7e000280    ; 00ec4: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x0006000c    ; 00ec8: global_store_b32 v12, v0, s[8:9] offset:1536 scale_offset
    dd 0xbfc50000    ; 00ed4: s_wait_xcnt 0x0
    dd 0x10002118    ; 00ed8: v_mul_f32_e32 v0, v24, v16
    dd 0xbe8b00ff, 0x76543210    ; 00edc: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 00ee4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000104    ; 00ee8: v_mul_f32_e32 v0, v4, v0
    dd 0xd6100001, 0x02052100    ; 00eec: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 00ef4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 00ef8: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 00f04: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 00f0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 00f10: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 00f18: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00f20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 00f24: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 00f2c: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 00f34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 00f38: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 00f40: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 00f44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 00f48: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 00f54: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 00f5c: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 00f68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 00f6c: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a0d, 0x0401ff00, 0x43e00000    ; 00f78: v_div_scale_f32 v13, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 00f84: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 00f88: v_nop
    dd 0xbf870095    ; 00f8c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0702    ; 00f90: v_fma_f32 v4, -v2, v3, 1.0
    dd 0x56060704    ; 00f98: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 00f9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x1008070d    ; 00fa0: v_mul_f32_e32 v4, v13, v3
    dd 0xd6130010, 0x24360902    ; 00fa4: v_fma_f32 v16, -v2, v4, v13
    dd 0xbf870091    ; 00fac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080710    ; 00fb0: v_fmac_f32_e32 v4, v16, v3
    dd 0xd6130002, 0x24360902    ; 00fb4: v_fma_f32 v2, -v2, v4, v13
    dd 0xbf870091    ; 00fbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04120702    ; 00fc0: v_div_fmas_f32 v2, v2, v3, v4
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 00fc8: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 00fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 00fd8: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 00fe0: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 00fe4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 00fe8: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 00ff0: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 00ff4: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 00ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 00ffc: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 01000: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 01008: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 01010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 01014: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 0101c: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 01024: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 01028: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 01034: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 01038: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 0103c: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 01048: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 01050: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 01058: s_and_saveexec_b32 s11, s1
    dd 0xbfa60280    ; 0105c: s_cbranch_execnz 640
    dd 0x8c7e0b7e    ; 01060: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01064: s_and_saveexec_b32 s11, s0
    dd 0xbfa60289    ; 01068: s_cbranch_execnz 649
    dd 0x8c7e0b7e    ; 0106c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01070: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01074: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 01078: s_cbranch_scc0 4
    dd 0x7e000280    ; 0107c: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x0008000c    ; 01080: global_store_b32 v12, v0, s[8:9] offset:2048 scale_offset
    dd 0xbfc50000    ; 0108c: s_wait_xcnt 0x0
    dd 0x10002318    ; 01090: v_mul_f32_e32 v0, v24, v17
    dd 0xbe8b00ff, 0x76543210    ; 01094: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 0109c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000105    ; 010a0: v_mul_f32_e32 v0, v5, v0
    dd 0xd6100001, 0x02052100    ; 010a4: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 010ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 010b0: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 010bc: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 010c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 010c8: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 010d0: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 010d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 010dc: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 010e4: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 010ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 010f0: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 010f8: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 010fc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 01100: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 0110c: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 01114: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 01120: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 01124: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a05, 0x0401ff00, 0x43e00000    ; 01130: v_div_scale_f32 v5, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 0113c: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 01140: v_nop
    dd 0xbf870095    ; 01144: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0702    ; 01148: v_fma_f32 v4, -v2, v3, 1.0
    dd 0x56060704    ; 01150: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 01154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080705    ; 01158: v_mul_f32_e32 v4, v5, v3
    dd 0xd613000d, 0x24160902    ; 0115c: v_fma_f32 v13, -v2, v4, v5
    dd 0xbf870091    ; 01164: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5608070d    ; 01168: v_fmac_f32_e32 v4, v13, v3
    dd 0xd6130002, 0x24160902    ; 0116c: v_fma_f32 v2, -v2, v4, v5
    dd 0xbf870091    ; 01174: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04120702    ; 01178: v_div_fmas_f32 v2, v2, v3, v4
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 01180: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 0118c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 01190: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 01198: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 0119c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 011a0: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 011a8: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 011ac: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 011b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 011b4: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 011b8: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 011c0: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 011c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 011cc: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 011d4: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 011dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 011e0: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 011ec: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 011f0: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 011f4: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 011fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 01200: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 01208: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 01210: s_and_saveexec_b32 s11, s1
    dd 0xbfa60228    ; 01214: s_cbranch_execnz 552
    dd 0x8c7e0b7e    ; 01218: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 0121c: s_and_saveexec_b32 s11, s0
    dd 0xbfa60231    ; 01220: s_cbranch_execnz 561
    dd 0x8c7e0b7e    ; 01224: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01228: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 0122c: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 01230: s_cbranch_scc0 4
    dd 0x7e000280    ; 01234: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x000a000c    ; 01238: global_store_b32 v12, v0, s[8:9] offset:2560 scale_offset
    dd 0xbfc50000    ; 01244: s_wait_xcnt 0x0
    dd 0x10001d18    ; 01248: v_mul_f32_e32 v0, v24, v14
    dd 0xbe8b00ff, 0x76543210    ; 0124c: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 01254: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000106    ; 01258: v_mul_f32_e32 v0, v6, v0
    dd 0xd6100001, 0x02052100    ; 0125c: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 01264: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 01268: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 01274: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 0127c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 01280: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 01288: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01290: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 01294: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 0129c: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 012a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 012a8: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 012b0: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 012b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 012b8: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 012c4: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 012cc: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 012d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 012dc: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a05, 0x0401ff00, 0x43e00000    ; 012e8: v_div_scale_f32 v5, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 012f4: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 012f8: v_nop
    dd 0xbf870095    ; 012fc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0702    ; 01300: v_fma_f32 v4, -v2, v3, 1.0
    dd 0x56060704    ; 01308: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 0130c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080705    ; 01310: v_mul_f32_e32 v4, v5, v3
    dd 0xd6130006, 0x24160902    ; 01314: v_fma_f32 v6, -v2, v4, v5
    dd 0xbf870091    ; 0131c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080706    ; 01320: v_fmac_f32_e32 v4, v6, v3
    dd 0xd6130002, 0x24160902    ; 01324: v_fma_f32 v2, -v2, v4, v5
    dd 0xbf870091    ; 0132c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04120702    ; 01330: v_div_fmas_f32 v2, v2, v3, v4
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 01338: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 01344: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 01348: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 01350: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 01354: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 01358: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 01360: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 01364: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 01368: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 0136c: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 01370: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 01378: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 01380: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 01384: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 0138c: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 01394: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 01398: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 013a4: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 013a8: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 013ac: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 013b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 013b8: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 013c0: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 013c8: s_and_saveexec_b32 s11, s1
    dd 0xbfa601d0    ; 013cc: s_cbranch_execnz 464
    dd 0x8c7e0b7e    ; 013d0: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 013d4: s_and_saveexec_b32 s11, s0
    dd 0xbfa601d9    ; 013d8: s_cbranch_execnz 473
    dd 0x8c7e0b7e    ; 013dc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 013e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 013e4: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 013e8: s_cbranch_scc0 4
    dd 0x7e000280    ; 013ec: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x000c000c    ; 013f0: global_store_b32 v12, v0, s[8:9] offset:3072 scale_offset
    dd 0xbfc50000    ; 013fc: s_wait_xcnt 0x0
    dd 0x10001f18    ; 01400: v_mul_f32_e32 v0, v24, v15
    dd 0xbe8b00ff, 0x76543210    ; 01404: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 0140c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000107    ; 01410: v_mul_f32_e32 v0, v7, v0
    dd 0xd6100001, 0x02052100    ; 01414: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 0141c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 01420: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 0142c: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 01434: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 01438: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 01440: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 0144c: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 01454: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 0145c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 01460: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 01468: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 0146c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 01470: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 0147c: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 01484: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 01490: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 01494: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a05, 0x0401ff00, 0x43e00000    ; 014a0: v_div_scale_f32 v5, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 014ac: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 014b0: v_nop
    dd 0xbf870095    ; 014b4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0702    ; 014b8: v_fma_f32 v4, -v2, v3, 1.0
    dd 0x56060704    ; 014c0: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 014c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080705    ; 014c8: v_mul_f32_e32 v4, v5, v3
    dd 0xd6130006, 0x24160902    ; 014cc: v_fma_f32 v6, -v2, v4, v5
    dd 0xbf870091    ; 014d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080706    ; 014d8: v_fmac_f32_e32 v4, v6, v3
    dd 0xd6130002, 0x24160902    ; 014dc: v_fma_f32 v2, -v2, v4, v5
    dd 0xbf870091    ; 014e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04120702    ; 014e8: v_div_fmas_f32 v2, v2, v3, v4
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 014f0: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 014fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 01500: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 01508: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 0150c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 01510: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 01518: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 0151c: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 01520: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 01524: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 01528: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 01530: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 01538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 0153c: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 01544: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 0154c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 01550: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 0155c: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 01560: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 01564: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 0156c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 01570: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 01578: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 01580: s_and_saveexec_b32 s11, s1
    dd 0xbfa60178    ; 01584: s_cbranch_execnz 376
    dd 0x8c7e0b7e    ; 01588: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 0158c: s_and_saveexec_b32 s11, s0
    dd 0xbfa60181    ; 01590: s_cbranch_execnz 385
    dd 0x8c7e0b7e    ; 01594: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01598: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 0159c: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 015a0: s_cbranch_scc0 4
    dd 0x7e000280    ; 015a4: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x000e000c    ; 015a8: global_store_b32 v12, v0, s[8:9] offset:3584 scale_offset
    dd 0xbfc50000    ; 015b4: s_wait_xcnt 0x0
    dd 0x10002f18    ; 015b8: v_mul_f32_e32 v0, v24, v23
    dd 0xbe8b00ff, 0x76543210    ; 015bc: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 015c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000108    ; 015c8: v_mul_f32_e32 v0, v8, v0
    dd 0xd6100001, 0x02052100    ; 015cc: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 015d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 015d8: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 015e4: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 015ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 015f0: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 015f8: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01600: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 01604: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 0160c: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01614: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 01618: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 01620: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 01624: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1702, 0xfedcba98    ; 01628: v_permlanex16_b32 v2, v2, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 01634: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 0163c: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 01648: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 0164c: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a05, 0x0401ff00, 0x43e00000    ; 01658: v_div_scale_f32 v5, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 01664: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 01668: v_nop
    dd 0xbf870095    ; 0166c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0702    ; 01670: v_fma_f32 v4, -v2, v3, 1.0
    dd 0x56060704    ; 01678: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 0167c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080705    ; 01680: v_mul_f32_e32 v4, v5, v3
    dd 0xd6130006, 0x24160902    ; 01684: v_fma_f32 v6, -v2, v4, v5
    dd 0xbf870091    ; 0168c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080706    ; 01690: v_fmac_f32_e32 v4, v6, v3
    dd 0xd6130002, 0x24160902    ; 01694: v_fma_f32 v2, -v2, v4, v5
    dd 0xbf870091    ; 0169c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04120702    ; 016a0: v_div_fmas_f32 v2, v2, v3, v4
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 016a8: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 016b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 016b8: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 016c0: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 016c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 016c8: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 016d0: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 016d4: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 016d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 016dc: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 016e0: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 016e8: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 016f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 016f4: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 016fc: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 01704: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1701, 0x43e00000    ; 01708: v_maxmin_num_f32 v2, v1, s11, 0x43e00000
    dd 0x7e020280    ; 01714: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 01718: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 0171c: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01724: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 01728: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 01730: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 01738: s_and_saveexec_b32 s11, s1
    dd 0xbfa60120    ; 0173c: s_cbranch_execnz 288
    dd 0x8c7e0b7e    ; 01740: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01744: s_and_saveexec_b32 s11, s0
    dd 0xbfa60129    ; 01748: s_cbranch_execnz 297
    dd 0x8c7e0b7e    ; 0174c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01750: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01754: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 01758: s_cbranch_scc0 4
    dd 0x7e000280    ; 0175c: v_mov_b32_e32 v0, 0
    dd 0xee068008, 0x00010000, 0x0010000c    ; 01760: global_store_b32 v12, v0, s[8:9] offset:4096 scale_offset
    dd 0xbfc50000    ; 0176c: s_wait_xcnt 0x0
    dd 0xc8e21318, 0x01002c90    ; 01770: v_dual_mul_f32 v1, v24, v9 :: v_dual_lshlrev_b32 v0, 16, v22
    dd 0xbe8800ff, 0x76543210    ; 01778: s_mov_b32 s8, 0x76543210
    dd 0xbf870091    ; 01780: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000101    ; 01784: v_mul_f32_e32 v0, v1, v0
    dd 0xd6100001, 0x02052100    ; 01788: v_bfe_u32 v1, v0, 16, 1
    dd 0xbf870091    ; 01790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0300, 0x00007fff    ; 01794: v_add3_u32 v1, v0, v1, 0x7fff
    dd 0x360002ff, 0xffff0000    ; 017a0: v_and_b32_e32 v0, 0xffff0000, v1
    dd 0xbf870091    ; 017a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360400ff, 0x7fffffff    ; 017ac: v_and_b32_e32 v2, 0x7fffffff, v0
    dd 0x2c0000fa, 0xff88b102    ; 017b4: v_max_num_f32_dpp v0, v2, |v0| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 017bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 017c0: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 017c8: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 017d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 017d4: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 017dc: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 017e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1102, 0xfedcba98    ; 017e4: v_permlanex16_b32 v2, v2, s8, 0xfedcba98
    dd 0xbe8800ff, 0xc3e00000    ; 017f0: s_mov_b32 s8, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 017f8: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 01804: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 01808: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a05, 0x0401ff00, 0x43e00000    ; 01814: v_div_scale_f32 v5, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 01820: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 01824: v_nop
    dd 0xbf870095    ; 01828: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0702    ; 0182c: v_fma_f32 v4, -v2, v3, 1.0
    dd 0x56060704    ; 01834: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 01838: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080705    ; 0183c: v_mul_f32_e32 v4, v5, v3
    dd 0xd6130006, 0x24160902    ; 01840: v_fma_f32 v6, -v2, v4, v5
    dd 0xbf870091    ; 01848: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080706    ; 0184c: v_fmac_f32_e32 v4, v6, v3
    dd 0xd6130002, 0x24160902    ; 01850: v_fma_f32 v2, -v2, v4, v5
    dd 0xbf870091    ; 01858: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x04120702    ; 0185c: v_div_fmas_f32 v2, v2, v3, v4
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 01864: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 01870: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 01874: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 0187c: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 01880: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 01884: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 0188c: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 01890: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 01894: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 01898: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 0189c: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 018a4: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 018ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 018b0: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0xcc3d0801, 0x8a020501    ; 018b8: v_fma_mix_f32_bf16 v1, v1, v2, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 018c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1101, 0x43e00000    ; 018c4: v_maxmin_num_f32 v2, v1, s8, 0x43e00000
    dd 0x7e020280    ; 018d0: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 018d4: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 018d8: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 018e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 018e4: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 018ec: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe882001    ; 018f4: s_and_saveexec_b32 s8, s1
    dd 0xbfa50008    ; 018f8: s_cbranch_execz 8
    dd 0xbf870091    ; 018fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01900: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01904: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0004800a    ; 01910: global_store_b32 v[10:11], v1, off offset:1152
    dd 0xbfc50000    ; 0191c: s_wait_xcnt 0x0
    dd 0x8c7e087e    ; 01920: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe812000    ; 01924: s_and_saveexec_b32 s1, s0
    dd 0xbfa50004    ; 01928: s_cbranch_execz 4
    dd 0x7e020280    ; 0192c: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00002401    ; 01930: global_store_b8 v1, v0, s[6:7] offset:36
    dd 0xbfc50000    ; 0193c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01940: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe8001ff, 0x00001200    ; 01944: s_mov_b64 s[0:1], 0x1200
    dd 0x8b6a0a7e    ; 0194c: s_and_b32 vcc_lo, exec_lo, s10
    dd 0xbfa4037e    ; 01950: s_cbranch_vccnz 894
    dd 0xbfb00000    ; 01954: s_endpgm
    dd 0xbf870091    ; 01958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301a1a90    ; 0195c: v_lshlrev_b32_e32 v13, 16, v13
    dd 0xd6570001, 0x0435ff01, 0x0000ffff    ; 01960: v_and_or_b32 v1, v1, 0xffff, v13
    dd 0xee06807c, 0x00800000, 0x0000800a    ; 0196c: global_store_b32 v[10:11], v1, off offset:128
    dd 0xbfc50000    ; 01978: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 0197c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01980: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fc6f    ; 01984: s_cbranch_execz 64623
    dd 0x7e020280    ; 01988: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00000401    ; 0198c: global_store_b8 v1, v0, s[6:7] offset:4
    dd 0xbfc50000    ; 01998: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 0199c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 019a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 019a4: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fc6a    ; 019a8: s_cbranch_scc1 64618
    dd 0xbfa0fc6d    ; 019ac: s_branch 64621
    dd 0xbf870091    ; 019b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 019b4: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 019b8: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0001000a    ; 019c4: global_store_b32 v[10:11], v1, off offset:256
    dd 0xbfc50000    ; 019d0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 019d4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 019d8: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fcc7    ; 019dc: s_cbranch_execz 64711
    dd 0x7e020280    ; 019e0: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00000801    ; 019e4: global_store_b8 v1, v0, s[6:7] offset:8
    dd 0xbfc50000    ; 019f0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 019f4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 019f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 019fc: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fcc2    ; 01a00: s_cbranch_scc1 64706
    dd 0xbfa0fcc5    ; 01a04: s_branch 64709
    dd 0xbf870091    ; 01a08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01a0c: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01a10: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0001800a    ; 01a1c: global_store_b32 v[10:11], v1, off offset:384
    dd 0xbfc50000    ; 01a28: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01a2c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01a30: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fd1f    ; 01a34: s_cbranch_execz 64799
    dd 0x7e020280    ; 01a38: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00000c01    ; 01a3c: global_store_b8 v1, v0, s[6:7] offset:12
    dd 0xbfc50000    ; 01a48: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01a4c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01a50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01a54: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fd1a    ; 01a58: s_cbranch_scc1 64794
    dd 0xbfa0fd1d    ; 01a5c: s_branch 64797
    dd 0xbf870091    ; 01a60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01a64: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01a68: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0002000a    ; 01a74: global_store_b32 v[10:11], v1, off offset:512
    dd 0xbfc50000    ; 01a80: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01a84: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01a88: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fd77    ; 01a8c: s_cbranch_execz 64887
    dd 0x7e020280    ; 01a90: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00001001    ; 01a94: global_store_b8 v1, v0, s[6:7] offset:16
    dd 0xbfc50000    ; 01aa0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01aa4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01aa8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01aac: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fd72    ; 01ab0: s_cbranch_scc1 64882
    dd 0xbfa0fd75    ; 01ab4: s_branch 64885
    dd 0xbf870091    ; 01ab8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01abc: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01ac0: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0002800a    ; 01acc: global_store_b32 v[10:11], v1, off offset:640
    dd 0xbfc50000    ; 01ad8: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01adc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01ae0: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fdcf    ; 01ae4: s_cbranch_execz 64975
    dd 0x7e020280    ; 01ae8: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00001401    ; 01aec: global_store_b8 v1, v0, s[6:7] offset:20
    dd 0xbfc50000    ; 01af8: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01afc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01b00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01b04: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fdca    ; 01b08: s_cbranch_scc1 64970
    dd 0xbfa0fdcd    ; 01b0c: s_branch 64973
    dd 0xbf870091    ; 01b10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01b14: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01b18: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0003000a    ; 01b24: global_store_b32 v[10:11], v1, off offset:768
    dd 0xbfc50000    ; 01b30: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01b34: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01b38: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fe27    ; 01b3c: s_cbranch_execz 65063
    dd 0x7e020280    ; 01b40: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00001801    ; 01b44: global_store_b8 v1, v0, s[6:7] offset:24
    dd 0xbfc50000    ; 01b50: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01b54: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01b58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01b5c: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fe22    ; 01b60: s_cbranch_scc1 65058
    dd 0xbfa0fe25    ; 01b64: s_branch 65061
    dd 0xbf870091    ; 01b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01b6c: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01b70: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0003800a    ; 01b7c: global_store_b32 v[10:11], v1, off offset:896
    dd 0xbfc50000    ; 01b88: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01b8c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01b90: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fe7f    ; 01b94: s_cbranch_execz 65151
    dd 0x7e020280    ; 01b98: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00001c01    ; 01b9c: global_store_b8 v1, v0, s[6:7] offset:28
    dd 0xbfc50000    ; 01ba8: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01bac: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01bb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01bb4: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fe7a    ; 01bb8: s_cbranch_scc1 65146
    dd 0xbfa0fe7d    ; 01bbc: s_branch 65149
    dd 0xbf870091    ; 01bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 01bc4: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 01bc8: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x0004000a    ; 01bd4: global_store_b32 v[10:11], v1, off offset:1024
    dd 0xbfc50000    ; 01be0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01be4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 01be8: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fed7    ; 01bec: s_cbranch_execz 65239
    dd 0x7e020280    ; 01bf0: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00002001    ; 01bf4: global_store_b8 v1, v0, s[6:7] offset:32
    dd 0xbfc50000    ; 01c00: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 01c04: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 01c08: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 01c0c: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fed2    ; 01c10: s_cbranch_scc1 65234
    dd 0xbfa0fed5    ; 01c14: s_branch 65237
    dd 0x848a8202    ; 01c18: s_lshl_b64 s[10:11], s[2:3], 2
    dd 0xbf870009    ; 01c1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa98a0a04    ; 01c20: s_add_nc_u64 s[10:11], s[4:5], s[10:11]
    dd 0xbf850006    ; 01c24: s_clause 0x6
    dd 0xee048008, 0x00010001, 0x0000000c    ; 01c28: global_load_u16 v1, v12, s[8:9] scale_offset
    dd 0xee048008, 0x00010002, 0x0001000c    ; 01c34: global_load_u16 v2, v12, s[8:9] offset:256 scale_offset
    dd 0xee05000a, 0x0001000b, 0x0016000c    ; 01c40: global_load_b32 v11, v12, s[10:11] offset:5632 scale_offset
    dd 0xee05000a, 0x00010008, 0x0018000c    ; 01c4c: global_load_b32 v8, v12, s[10:11] offset:6144 scale_offset
    dd 0xee05000a, 0x00010009, 0x001a000c    ; 01c58: global_load_b32 v9, v12, s[10:11] offset:6656 scale_offset
    dd 0xee048008, 0x00010003, 0x0002000c    ; 01c64: global_load_u16 v3, v12, s[8:9] offset:512 scale_offset
    dd 0xee05000a, 0x0001000a, 0x0014000c    ; 01c70: global_load_b32 v10, v12, s[10:11] offset:5120 scale_offset
    dd 0xbfc00005    ; 01c7c: s_wait_loadcnt 0x5
    dd 0xcf451090, 0x00010090, 0x01000204    ; 01c80: v_dual_lshlrev_b32 v4, 16, v1 :: v_dual_lshlrev_b32 v1, 16, v2
    dd 0xbfc00001    ; 01c8c: s_wait_loadcnt 0x1
    dd 0x30040690    ; 01c90: v_lshlrev_b32_e32 v2, 16, v3
    dd 0xee048008, 0x00010003, 0x0000000e    ; 01c94: global_load_u16 v3, v14, s[8:9] scale_offset
    dd 0xbfc00001    ; 01ca0: s_wait_loadcnt 0x1
    dd 0xcc284010, 0x1a02150a    ; 01ca4: v_pk_mul_f32 v[16:17], v[10:11], v[10:11]
    dd 0xcc284012, 0x1a021108    ; 01cac: v_pk_mul_f32 v[18:19], v[8:9], v[8:9]
    dd 0xbe9000ff, 0x76543210    ; 01cb4: s_mov_b32 s16, 0x76543210
    dd 0xbfc50000    ; 01cbc: s_wait_xcnt 0x0
    dd 0xf4104200, 0xf8000040    ; 01cc0: s_load_b128 s[8:11], s[0:1], 0x40 nv
    dd 0xbfc50000    ; 01cc8: s_wait_xcnt 0x0
    dd 0xd44a0000, 0x02021880    ; 01ccc: v_cmp_eq_u32_e64 s0, 0, v12
    dd 0x060a2310    ; 01cd4: v_add_f32_e32 v5, v16, v17
    dd 0xbe870080    ; 01cd8: s_mov_b32 s7, 0
    dd 0xbf870091    ; 01cdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a2505    ; 01ce0: v_add_f32_e32 v5, v5, v18
    dd 0x060a2705    ; 01ce4: v_add_f32_e32 v5, v5, v19
    dd 0xbf870091    ; 01ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e200305    ; 01cec: v_mov_b32_e32 v16, v5
    dd 0xd65c0010, 0x03fc2110, 0xfedcba98    ; 01cf0: v_permlanex16_b32 v16, v16, s16, 0xfedcba98
    dd 0xbf870091    ; 01cfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a2105    ; 01d00: v_add_f32_e32 v5, v5, v16
    dd 0x060a0afa, 0xff096805    ; 01d04: v_add_f32_dpp v5, v5, v5 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0afa, 0xff096405    ; 01d10: v_add_f32_dpp v5, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x060a0afa, 0xff084e05    ; 01d18: v_add_f32_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870001    ; 01d20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e2002fa, 0xff08b105    ; 01d24: v_mov_b32_dpp v16, v5 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe812000    ; 01d2c: s_and_saveexec_b32 s1, s0
    dd 0x84118216    ; 01d30: s_lshl_b32 s17, s22, 2
    dd 0xbf870481    ; 01d34: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xc9102105, 0x050e0011    ; 01d38: v_dual_add_f32 v5, v5, v16 :: v_dual_mov_b32 v14, s17
    dd 0xd8340000, 0x0000050e    ; 01d40: ds_store_b32 v14, v5
    dd 0x8c7e017e    ; 01d48: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc80000    ; 01d4c: s_wait_loadcnt_dscnt 0x0
    dd 0xbe804ec1    ; 01d50: s_barrier_signal -1
    dd 0x7e1e0280    ; 01d54: v_mov_b32_e32 v15, 0
    dd 0xbf94ffff    ; 01d58: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x1000000f    ; 01d5c: ds_load_b128 v[16:19], v15
    dd 0x7e1e3880    ; 01d64: v_mov_b16_e32 v15.l, 0
    dd 0xbfc60000    ; 01d68: s_wait_dscnt 0x0
    dd 0x7e020510    ; 01d6c: v_readfirstlane_b32 s1, v16
    dd 0x7e220511    ; 01d70: v_readfirstlane_b32 s17, v17
    dd 0xbfc70000    ; 01d74: s_wait_kmcnt 0x0
    dd 0x7e240512    ; 01d78: v_readfirstlane_b32 s18, v18
    dd 0x7e260513    ; 01d7c: v_readfirstlane_b32 s19, v19
    dd 0xa0011101    ; 01d80: s_add_f32 s1, s1, s17
    dd 0xa0111312    ; 01d84: s_add_f32 s17, s18, s19
    dd 0xbf87059b    ; 01d88: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0011101    ; 01d8c: s_add_f32 s1, s1, s17
    dd 0xa201ff01, 0x3b000000    ; 01d90: s_mul_f32 s1, s1, 0x3b000000
    dd 0xbf87059b    ; 01d98: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa001ff01, 0x1e3ce508    ; 01d9c: s_add_f32 s1, s1, 0x1e3ce508
    dd 0xa211ff01, 0x4f800000    ; 01da4: s_mul_f32 s17, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 01dac: s_cmp_lt_f32 s1, 0xf800000
    dd 0xbf87049a    ; 01db4: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98110111    ; 01db8: s_cselect_b32 s17, s17, s1
    dd 0xd6880012, 0x02010011    ; 01dbc: v_s_sqrt_f32 s18, s17
    dd 0xbe940011    ; 01dc4: s_mov_b32 s20, s17
    dd 0xbf870495    ; 01dc8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8113c112    ; 01dcc: s_add_co_i32 s19, s18, -1
    dd 0x8d17ff13, 0x80000000    ; 01dd0: s_xor_b32 s23, s19, 0x80000000
    dd 0xbf870529    ; 01dd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_2)
    dd 0xa3941217    ; 01ddc: s_fmac_f32 s20, s23, s18
    dd 0xbe970011    ; 01de0: s_mov_b32 s23, s17
    dd 0xbf438014    ; 01de4: s_cmp_le_f32 s20, 0
    dd 0x98131213    ; 01de8: s_cselect_b32 s19, s19, s18
    dd 0x81148112    ; 01dec: s_add_co_i32 s20, s18, 1
    dd 0xbf870499    ; 01df0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d18ff14, 0x80000000    ; 01df4: s_xor_b32 s24, s20, 0x80000000
    dd 0xa3971218    ; 01dfc: s_fmac_f32 s23, s24, s18
    dd 0xd47e0012, 0x0201fe11, 0x00000260    ; 01e00: v_cmp_class_f32_e64 s18, s17, 0x260
    dd 0xbf8705ca    ; 01e0c: s_delay_alu instid0(SALU_CYCLE_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf448017    ; 01e10: s_cmp_gt_f32 s23, 0
    dd 0x98131314    ; 01e14: s_cselect_b32 s19, s20, s19
    dd 0xbf41ff01, 0x0f800000    ; 01e18: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff13, 0x37800000    ; 01e20: s_mul_f32 s1, s19, 0x37800000
    dd 0x98011301    ; 01e28: s_cselect_b32 s1, s1, s19
    dd 0xbf078012    ; 01e2c: s_cmp_lg_u32 s18, 0
    dd 0x98010111    ; 01e30: s_cselect_b32 s1, s17, s1
    dd 0xbf870129    ; 01e34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c05, 0x03c80201    ; 01e38: v_div_scale_f32 v5, null, s1, s1, 1.0
    dd 0xd6fc6a11, 0x03c802f2    ; 01e40: v_div_scale_f32 v17, vcc_lo, 1.0, s1, 1.0
    dd 0x7e1c5505    ; 01e48: v_rcp_f32_e32 v14, v5
    dd 0x3a200aff, 0x80000000    ; 01e4c: v_xor_b32_e32 v16, 0x80000000, v5
    dd 0xbf870085    ; 01e54: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd6130005, 0x03ca1d10    ; 01e58: v_fma_f32 v5, v16, v14, 1.0
    dd 0xbf870091    ; 01e60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561c1d05    ; 01e64: v_fmac_f32_e32 v14, v5, v14
    dd 0x100a1d11    ; 01e68: v_mul_f32_e32 v5, v17, v14
    dd 0xbf870091    ; 01e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130012, 0x04460b10    ; 01e70: v_fma_f32 v18, v16, v5, v17
    dd 0x560a1d12    ; 01e78: v_fmac_f32_e32 v5, v18, v14
    dd 0xbf870091    ; 01e7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56220b10    ; 01e80: v_fmac_f32_e32 v17, v16, v5
    dd 0xd6370005, 0x04161d11    ; 01e84: v_div_fmas_f32 v5, v17, v14, v5
    dd 0xbf8700a1    ; 01e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd627000e, 0x03c80305    ; 01e90: v_div_fixup_f32 v14, v5, s1, 1.0
    dd 0xbe8100ff, 0xc3e00000    ; 01e98: s_mov_b32 s1, 0xc3e00000
    dd 0x100a150e    ; 01ea0: v_mul_f32_e32 v5, v14, v10
    dd 0xbf870091    ; 01ea4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080b04    ; 01ea8: v_mul_f32_e32 v4, v4, v5
    dd 0xd6100005, 0x02052104    ; 01eac: v_bfe_u32 v5, v4, 16, 1
    dd 0xbf870091    ; 01eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550004, 0x03fe0b04, 0x00007fff    ; 01eb8: v_add3_u32 v4, v4, v5, 0x7fff
    dd 0x360a08ff, 0xffff0000    ; 01ec4: v_and_b32_e32 v5, 0xffff0000, v4
    dd 0xbf870091    ; 01ecc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36140aff, 0x7fffffff    ; 01ed0: v_and_b32_e32 v10, 0x7fffffff, v5
    dd 0x2c0a0afa, 0xff88b10a    ; 01ed8: v_max_num_f32_dpp v5, v10, |v5| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0a0afa, 0xff084e05    ; 01ee4: v_max_num_f32_dpp v5, v5, v5 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0a0afa, 0xff096405    ; 01eec: v_max_num_f32_dpp v5, v5, v5 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 01ef4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0a0afa, 0xff096805    ; 01ef8: v_max_num_f32_dpp v5, v5, v5 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e140305    ; 01f00: v_mov_b32_e32 v10, v5
    dd 0xbf8704a1    ; 01f04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd65c000a, 0x03fc210a, 0xfedcba98    ; 01f08: v_permlanex16_b32 v10, v10, s16, 0xfedcba98
    dd 0x84908906    ; 01f14: s_lshl_b64 s[16:17], s[6:7], 9
    dd 0xa9881008    ; 01f18: s_add_nc_u64 s[8:9], s[8:9], s[16:17]
    dd 0xbf8700a1    ; 01f1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd62a0005, 0x03fe1505, 0x38d1b717    ; 01f20: v_max3_num_f32 v5, v5, v10, 0x38d1b717
    dd 0xa9880c08    ; 01f2c: s_add_nc_u64 s[8:9], s[8:9], s[12:13]
    dd 0xd6fc7c0a, 0x0415feff, 0x43e00000    ; 01f30: v_div_scale_f32 v10, null, 0x43e00000, 0x43e00000, v5
    dd 0xd6fc6a12, 0x0415ff05, 0x43e00000    ; 01f3c: v_div_scale_f32 v18, vcc_lo, v5, 0x43e00000, v5
    dd 0xbf8702a2    ; 01f48: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e20550a    ; 01f4c: v_rcp_f32_e32 v16, v10
    dd 0x7e000000    ; 01f50: v_nop
    dd 0xd6130011, 0x23ca210a    ; 01f54: v_fma_f32 v17, -v10, v16, 1.0
    dd 0xbf870091    ; 01f5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56202111    ; 01f60: v_fmac_f32_e32 v16, v17, v16
    dd 0x10222112    ; 01f64: v_mul_f32_e32 v17, v18, v16
    dd 0xbf870091    ; 01f68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130013, 0x244a230a    ; 01f6c: v_fma_f32 v19, -v10, v17, v18
    dd 0x56222113    ; 01f74: v_fmac_f32_e32 v17, v19, v16
    dd 0xbf870091    ; 01f78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x244a230a    ; 01f7c: v_fma_f32 v10, -v10, v17, v18
    dd 0xd637000a, 0x0446210a    ; 01f84: v_div_fmas_f32 v10, v10, v16, v17
    dd 0x36200083    ; 01f8c: v_and_b32_e32 v16, 3, v0
    dd 0xbf870092    ; 01f90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270005, 0x0415ff0a, 0x43e00000    ; 01f94: v_div_fixup_f32 v5, v10, 0x43e00000, v5
    dd 0x4a0a0aff, 0x007fffff    ; 01fa0: v_add_nc_u32_e32 v5, 0x7fffff, v5
    dd 0xbf870091    ; 01fa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x320a0a97    ; 01fac: v_lshrrev_b32_e32 v5, 23, v5
    dd 0x26140aff, 0x000000fe    ; 01fb0: v_min_u32_e32 v10, 0xfe, v5
    dd 0x7c9a0a80    ; 01fb8: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbf870092    ; 01fbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02141481    ; 01fc0: v_cndmask_b32_e32 v10, 1, v10, vcc_lo
    dd 0x300a1497    ; 01fc4: v_lshlrev_b32_e32 v5, 23, v10
    dd 0x7c9a14ff, 0x000000fe    ; 01fc8: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v10
    dd 0xbf870092    ; 01fd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c0a0aff, 0x7f000000    ; 01fd4: v_sub_nc_u32_e32 v5, 0x7f000000, v5
    dd 0x020a0aff, 0x00400000    ; 01fdc: v_cndmask_b32_e32 v5, 0x400000, v5, vcc_lo
    dd 0xbf870091    ; 01fe4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcc3d0804, 0x8a020b04    ; 01fe8: v_fma_mix_f32_bf16 v4, v4, v5, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xd6690004, 0x03fc0304, 0x43e00000    ; 01ff0: v_maxmin_num_f32 v4, v4, s1, 0x43e00000
    dd 0xd44a0001, 0x02022080    ; 01ffc: v_cmp_eq_u32_e64 s1, 0, v16
    dd 0xbf870092    ; 02004: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0a02fa, 0xff08b104    ; 02008: v_mov_b32_dpp v5, v4 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xd769000f, 0x02020b04    ; 02010: v_cvt_pk_fp8_f32 v15.l, v4, v5
    dd 0x50081808    ; 02018: v_add_nc_u64_e32 v[4:5], s[8:9], v[12:13]
    dd 0xbf870002    ; 0201c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e1a02fa, 0xff084e0f    ; 02020: v_mov_b32_dpp v13, v15 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe882001    ; 02028: s_and_saveexec_b32 s8, s1
    dd 0xbfa50008    ; 0202c: s_cbranch_execz 8
    dd 0xbf870091    ; 02030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x301a1a90    ; 02034: v_lshlrev_b32_e32 v13, 16, v13
    dd 0xd657000d, 0x0435ff0f, 0x0000ffff    ; 02038: v_and_or_b32 v13, v15, 0xffff, v13
    dd 0xee06807c, 0x06800000, 0x00000004    ; 02044: global_store_b32 v[4:5], v13, off
    dd 0xbfc50000    ; 02050: s_wait_xcnt 0x0
    dd 0x8c7e087e    ; 02054: s_or_b32 exec_lo, exec_lo, s8
    dd 0x84868406    ; 02058: s_lshl_b64 s[6:7], s[6:7], 4
    dd 0xbe970080    ; 0205c: s_mov_b32 s23, 0
    dd 0xa986060a    ; 02060: s_add_nc_u64 s[6:7], s[10:11], s[6:7]
    dd 0xbf870009    ; 02064: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9861606    ; 02068: s_add_nc_u64 s[6:7], s[6:7], s[22:23]
    dd 0xbe882000    ; 0206c: s_and_saveexec_b32 s8, s0
    dd 0xbfa50004    ; 02070: s_cbranch_execz 4
    dd 0x7e1a0280    ; 02074: v_mov_b32_e32 v13, 0
    dd 0xee060006, 0x05000000, 0x0000000d    ; 02078: global_store_b8 v13, v10, s[6:7]
    dd 0xbfc50000    ; 02084: s_wait_xcnt 0x0
    dd 0x8c7e087e    ; 02088: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf0d8115    ; 0208c: s_bitcmp1_b32 s21, 1
    dd 0x980a80c1    ; 02090: s_cselect_b32 s10, -1, 0
    dd 0x84888202    ; 02094: s_lshl_b64 s[8:9], s[2:3], 2
    dd 0x8b0a0a0f    ; 02098: s_and_b32 s10, s15, s10
    dd 0xa9880804    ; 0209c: s_add_nc_u64 s[8:9], s[4:5], s[8:9]
    dd 0x8b0b7e0a    ; 020a0: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 020a4: s_cbranch_scc0 4
    dd 0x7e140280    ; 020a8: v_mov_b32_e32 v10, 0
    dd 0xee068008, 0x05010000, 0x0014000c    ; 020ac: global_store_b32 v12, v10, s[8:9] offset:5120 scale_offset
    dd 0xbfc50000    ; 020b8: s_wait_xcnt 0x0
    dd 0x1014170e    ; 020bc: v_mul_f32_e32 v10, v14, v11
    dd 0xbe8b00ff, 0x76543210    ; 020c0: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 020c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10021501    ; 020cc: v_mul_f32_e32 v1, v1, v10
    dd 0xd610000a, 0x02052101    ; 020d0: v_bfe_u32 v10, v1, 16, 1
    dd 0xbf870091    ; 020d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000a, 0x03fe1501, 0x00007fff    ; 020dc: v_add3_u32 v10, v1, v10, 0x7fff
    dd 0x360214ff, 0xffff0000    ; 020e8: v_and_b32_e32 v1, 0xffff0000, v10
    dd 0xbf870091    ; 020f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361602ff, 0x7fffffff    ; 020f4: v_and_b32_e32 v11, 0x7fffffff, v1
    dd 0x2c0202fa, 0xff88b10b    ; 020fc: v_max_num_f32_dpp v1, v11, |v1| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 02104: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0202fa, 0xff084e01    ; 02108: v_max_num_f32_dpp v1, v1, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0202fa, 0xff096401    ; 02110: v_max_num_f32_dpp v1, v1, v1 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 02118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0202fa, 0xff096801    ; 0211c: v_max_num_f32_dpp v1, v1, v1 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e160301    ; 02124: v_mov_b32_e32 v11, v1
    dd 0xbf8700a1    ; 02128: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c000b, 0x03fc170b, 0xfedcba98    ; 0212c: v_permlanex16_b32 v11, v11, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 02138: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0001, 0x03fe1701, 0x38d1b717    ; 02140: v_max3_num_f32 v1, v1, v11, 0x38d1b717
    dd 0xbf870121    ; 0214c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c0b, 0x0405feff, 0x43e00000    ; 02150: v_div_scale_f32 v11, null, 0x43e00000, 0x43e00000, v1
    dd 0xd6fc6a10, 0x0405ff01, 0x43e00000    ; 0215c: v_div_scale_f32 v16, vcc_lo, v1, 0x43e00000, v1
    dd 0x7e1a550b    ; 02168: v_rcp_f32_e32 v13, v11
    dd 0x7e000000    ; 0216c: v_nop
    dd 0xbf870095    ; 02170: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000f, 0x23ca1b0b    ; 02174: v_fma_f32 v15, -v11, v13, 1.0
    dd 0x561a1b0f    ; 0217c: v_fmac_f32_e32 v13, v15, v13
    dd 0xbf870091    ; 02180: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x101e1b10    ; 02184: v_mul_f32_e32 v15, v16, v13
    dd 0xd6130011, 0x24421f0b    ; 02188: v_fma_f32 v17, -v11, v15, v16
    dd 0xbf870091    ; 02190: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x561e1b11    ; 02194: v_fmac_f32_e32 v15, v17, v13
    dd 0xd613000b, 0x24421f0b    ; 02198: v_fma_f32 v11, -v11, v15, v16
    dd 0xbf870091    ; 021a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd637000b, 0x043e1b0b    ; 021a4: v_div_fmas_f32 v11, v11, v13, v15
    dd 0xd6270001, 0x0405ff0b, 0x43e00000    ; 021ac: v_div_fixup_f32 v1, v11, 0x43e00000, v1
    dd 0xbf870091    ; 021b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0202ff, 0x007fffff    ; 021bc: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x32020297    ; 021c4: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xbf870121    ; 021c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x261602ff, 0x000000fe    ; 021cc: v_min_u32_e32 v11, 0xfe, v1
    dd 0x7c9a0280    ; 021d4: v_cmp_ne_u32_e32 vcc_lo, 0, v1
    dd 0x02021681    ; 021d8: v_cndmask_b32_e32 v1, 1, v11, vcc_lo
    dd 0xbf870121    ; 021dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30160297    ; 021e0: v_lshlrev_b32_e32 v11, 23, v1
    dd 0x7c9a02ff, 0x000000fe    ; 021e4: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v1
    dd 0x4c1616ff, 0x7f000000    ; 021ec: v_sub_nc_u32_e32 v11, 0x7f000000, v11
    dd 0xbf870091    ; 021f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x021616ff, 0x00400000    ; 021f8: v_cndmask_b32_e32 v11, 0x400000, v11, vcc_lo
    dd 0xcc3d080a, 0x8a02170a    ; 02200: v_fma_mix_f32_bf16 v10, v10, v11, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 02208: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd669000b, 0x03fc170a, 0x43e00000    ; 0220c: v_maxmin_num_f32 v11, v10, s11, 0x43e00000
    dd 0x7e140280    ; 02218: v_mov_b32_e32 v10, 0
    dd 0x7e143880    ; 0221c: v_mov_b16_e32 v10.l, 0
    dd 0x7e1a02fa, 0xff08b10b    ; 02220: v_mov_b32_dpp v13, v11 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 02228: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd769000a, 0x02021b0b    ; 0222c: v_cvt_pk_fp8_f32 v10.l, v11, v13
    dd 0x7e1602fa, 0xff084e0a    ; 02234: v_mov_b32_dpp v11, v10 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 0223c: s_and_saveexec_b32 s11, s1
    dd 0xbfa600fd    ; 02240: s_cbranch_execnz 253
    dd 0x8c7e0b7e    ; 02244: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 02248: s_and_saveexec_b32 s11, s0
    dd 0xbfa60106    ; 0224c: s_cbranch_execnz 262
    dd 0x8c7e0b7e    ; 02250: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 02254: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 02258: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 0225c: s_cbranch_scc0 4
    dd 0x7e020280    ; 02260: v_mov_b32_e32 v1, 0
    dd 0xee068008, 0x00810000, 0x0016000c    ; 02264: global_store_b32 v12, v1, s[8:9] offset:5632 scale_offset
    dd 0xbfc50000    ; 02270: s_wait_xcnt 0x0
    dd 0x1002110e    ; 02274: v_mul_f32_e32 v1, v14, v8
    dd 0xbe8b00ff, 0x76543210    ; 02278: s_mov_b32 s11, 0x76543210
    dd 0xbf870091    ; 02280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10020302    ; 02284: v_mul_f32_e32 v1, v2, v1
    dd 0xd6100002, 0x02052101    ; 02288: v_bfe_u32 v2, v1, 16, 1
    dd 0xbf870091    ; 02290: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x03fe0501, 0x00007fff    ; 02294: v_add3_u32 v2, v1, v2, 0x7fff
    dd 0x360204ff, 0xffff0000    ; 022a0: v_and_b32_e32 v1, 0xffff0000, v2
    dd 0xbf870091    ; 022a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361002ff, 0x7fffffff    ; 022ac: v_and_b32_e32 v8, 0x7fffffff, v1
    dd 0x2c0202fa, 0xff88b108    ; 022b4: v_max_num_f32_dpp v1, v8, |v1| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 022bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0202fa, 0xff084e01    ; 022c0: v_max_num_f32_dpp v1, v1, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0202fa, 0xff096401    ; 022c8: v_max_num_f32_dpp v1, v1, v1 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 022d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0202fa, 0xff096801    ; 022d4: v_max_num_f32_dpp v1, v1, v1 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e100301    ; 022dc: v_mov_b32_e32 v8, v1
    dd 0xbf8700a1    ; 022e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0008, 0x03fc1708, 0xfedcba98    ; 022e4: v_permlanex16_b32 v8, v8, s11, 0xfedcba98
    dd 0xbe8b00ff, 0xc3e00000    ; 022f0: s_mov_b32 s11, 0xc3e00000
    dd 0xd62a0001, 0x03fe1101, 0x38d1b717    ; 022f8: v_max3_num_f32 v1, v1, v8, 0x38d1b717
    dd 0xbf870121    ; 02304: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c08, 0x0405feff, 0x43e00000    ; 02308: v_div_scale_f32 v8, null, 0x43e00000, 0x43e00000, v1
    dd 0xd6fc6a0d, 0x0405ff01, 0x43e00000    ; 02314: v_div_scale_f32 v13, vcc_lo, v1, 0x43e00000, v1
    dd 0x7e145508    ; 02320: v_rcp_f32_e32 v10, v8
    dd 0x7e000000    ; 02324: v_nop
    dd 0xbf870095    ; 02328: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x23ca1508    ; 0232c: v_fma_f32 v11, -v8, v10, 1.0
    dd 0x5614150b    ; 02334: v_fmac_f32_e32 v10, v11, v10
    dd 0xbf870091    ; 02338: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x1016150d    ; 0233c: v_mul_f32_e32 v11, v13, v10
    dd 0xd613000f, 0x24361708    ; 02340: v_fma_f32 v15, -v8, v11, v13
    dd 0xbf870091    ; 02348: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5616150f    ; 0234c: v_fmac_f32_e32 v11, v15, v10
    dd 0xd6130008, 0x24361708    ; 02350: v_fma_f32 v8, -v8, v11, v13
    dd 0xbf870091    ; 02358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370008, 0x042e1508    ; 0235c: v_div_fmas_f32 v8, v8, v10, v11
    dd 0xd6270001, 0x0405ff08, 0x43e00000    ; 02364: v_div_fixup_f32 v1, v8, 0x43e00000, v1
    dd 0xbf870091    ; 02370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0202ff, 0x007fffff    ; 02374: v_add_nc_u32_e32 v1, 0x7fffff, v1
    dd 0x32020297    ; 0237c: v_lshrrev_b32_e32 v1, 23, v1
    dd 0xbf870121    ; 02380: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x261002ff, 0x000000fe    ; 02384: v_min_u32_e32 v8, 0xfe, v1
    dd 0x7c9a0280    ; 0238c: v_cmp_ne_u32_e32 vcc_lo, 0, v1
    dd 0x02021081    ; 02390: v_cndmask_b32_e32 v1, 1, v8, vcc_lo
    dd 0xbf870091    ; 02394: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30100297    ; 02398: v_lshlrev_b32_e32 v8, 23, v1
    dd 0x4c1010ff, 0x7f000000    ; 0239c: v_sub_nc_u32_e32 v8, 0x7f000000, v8
    dd 0x7c9a02ff, 0x000000fe    ; 023a4: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v1
    dd 0xbf870092    ; 023ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x021010ff, 0x00400000    ; 023b0: v_cndmask_b32_e32 v8, 0x400000, v8, vcc_lo
    dd 0xcc3d0802, 0x8a021102    ; 023b8: v_fma_mix_f32_bf16 v2, v2, v8, neg(0) op_sel:[1,0,0] op_sel_hi:[1,0,0]
    dd 0xbf8701b1    ; 023c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690008, 0x03fc1702, 0x43e00000    ; 023c4: v_maxmin_num_f32 v8, v2, s11, 0x43e00000
    dd 0x7e040280    ; 023d0: v_mov_b32_e32 v2, 0
    dd 0x7e043880    ; 023d4: v_mov_b16_e32 v2.l, 0
    dd 0x7e1402fa, 0xff08b108    ; 023d8: v_mov_b32_dpp v10, v8 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 023e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690002, 0x02021508    ; 023e4: v_cvt_pk_fp8_f32 v2.l, v8, v10
    dd 0x7e1002fa, 0xff084e02    ; 023ec: v_mov_b32_dpp v8, v2 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe8b2001    ; 023f4: s_and_saveexec_b32 s11, s1
    dd 0xbfa600a5    ; 023f8: s_cbranch_execnz 165
    dd 0x8c7e0b7e    ; 023fc: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 02400: s_and_saveexec_b32 s11, s0
    dd 0xbfa600ae    ; 02404: s_cbranch_execnz 174
    dd 0x8c7e0b7e    ; 02408: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 0240c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 02410: s_and_b32 s11, s10, exec_lo
    dd 0xbfa10004    ; 02414: s_cbranch_scc0 4
    dd 0x7e020280    ; 02418: v_mov_b32_e32 v1, 0
    dd 0xee068008, 0x00810000, 0x0018000c    ; 0241c: global_store_b32 v12, v1, s[8:9] offset:6144 scale_offset
    dd 0xbfc50000    ; 02428: s_wait_xcnt 0x0
    dd 0xc8e2130e, 0x02000690    ; 0242c: v_dual_mul_f32 v2, v14, v9 :: v_dual_lshlrev_b32 v1, 16, v3
    dd 0x8b087e0e    ; 02434: s_and_b32 s8, s14, exec_lo
    dd 0xbf870091    ; 02438: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10020302    ; 0243c: v_mul_f32_e32 v1, v2, v1
    dd 0xd6100002, 0x02052101    ; 02440: v_bfe_u32 v2, v1, 16, 1
    dd 0xbf870091    ; 02448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x03fe0501, 0x00007fff    ; 0244c: v_add3_u32 v1, v1, v2, 0x7fff
    dd 0x360202ff, 0xffff0000    ; 02458: v_and_b32_e32 v1, 0xffff0000, v1
    dd 0xbfa10017    ; 02460: s_cbranch_scc0 23
    dd 0x36000081    ; 02464: v_and_b32_e32 v0, 1, v0
    dd 0xbf8701a2    ; 02468: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x10040efa, 0xff08b101    ; 0246c: v_mul_f32_dpp v2, v1, v7 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x10020306    ; 02474: v_mul_f32_e32 v1, v6, v1
    dd 0x7c940081    ; 02478: v_cmp_eq_u32_e32 vcc_lo, 1, v0
    dd 0xbe88206a    ; 0247c: s_and_saveexec_b32 s8, vcc_lo
    dd 0xbf870009    ; 02480: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d08087e    ; 02484: s_xor_b32 s8, exec_lo, s8
    dd 0xbf870002    ; 02488: s_delay_alu instid0(VALU_DEP_2)
    dd 0x06000501    ; 0248c: v_add_f32_e32 v0, v1, v2
    dd 0xbe883008    ; 02490: s_and_not1_saveexec_b32 s8, s8
    dd 0x08000501    ; 02494: v_sub_f32_e32 v0, v1, v2
    dd 0x8c7e087e    ; 02498: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870091    ; 0249c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100001, 0x02052100    ; 024a0: v_bfe_u32 v1, v0, 16, 1
    dd 0xd6550000, 0x03fe0300, 0x00007fff    ; 024a8: v_add3_u32 v0, v0, v1, 0x7fff
    dd 0xbf870001    ; 024b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x360200ff, 0xffff0000    ; 024b8: v_and_b32_e32 v1, 0xffff0000, v0
    dd 0xbf8700a1    ; 024c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360002ff, 0x7fffffff    ; 024c4: v_and_b32_e32 v0, 0x7fffffff, v1
    dd 0xbe8800ff, 0x76543210    ; 024cc: s_mov_b32 s8, 0x76543210
    dd 0x2c0002fa, 0xff88b100    ; 024d4: v_max_num_f32_dpp v0, v0, |v1| quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 024dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff084e00    ; 024e0: v_max_num_f32_dpp v0, v0, v0 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x2c0000fa, 0xff096400    ; 024e8: v_max_num_f32_dpp v0, v0, v0 row_xmask:4 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 024f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c0000fa, 0xff096800    ; 024f4: v_max_num_f32_dpp v0, v0, v0 row_xmask:8 row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0x7e040300    ; 024fc: v_mov_b32_e32 v2, v0
    dd 0xbf8700a1    ; 02500: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd65c0002, 0x03fc1102, 0xfedcba98    ; 02504: v_permlanex16_b32 v2, v2, s8, 0xfedcba98
    dd 0xbe8800ff, 0xc3e00000    ; 02510: s_mov_b32 s8, 0xc3e00000
    dd 0xd62a0000, 0x03fe0500, 0x38d1b717    ; 02518: v_max3_num_f32 v0, v0, v2, 0x38d1b717
    dd 0xbf870121    ; 02524: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c02, 0x0401feff, 0x43e00000    ; 02528: v_div_scale_f32 v2, null, 0x43e00000, 0x43e00000, v0
    dd 0xd6fc6a07, 0x0401ff00, 0x43e00000    ; 02534: v_div_scale_f32 v7, vcc_lo, v0, 0x43e00000, v0
    dd 0x7e065502    ; 02540: v_rcp_f32_e32 v3, v2
    dd 0x7e000000    ; 02544: v_nop
    dd 0xbf870095    ; 02548: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130006, 0x23ca0702    ; 0254c: v_fma_f32 v6, -v2, v3, 1.0
    dd 0x56060706    ; 02554: v_fmac_f32_e32 v3, v6, v3
    dd 0xbf870091    ; 02558: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x100c0707    ; 0255c: v_mul_f32_e32 v6, v7, v3
    dd 0xd6130008, 0x241e0d02    ; 02560: v_fma_f32 v8, -v2, v6, v7
    dd 0xbf870091    ; 02568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560c0708    ; 0256c: v_fmac_f32_e32 v6, v8, v3
    dd 0xd6130002, 0x241e0d02    ; 02570: v_fma_f32 v2, -v2, v6, v7
    dd 0xbf870091    ; 02578: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370002, 0x041a0702    ; 0257c: v_div_fmas_f32 v2, v2, v3, v6
    dd 0xd6270000, 0x0401ff02, 0x43e00000    ; 02584: v_div_fixup_f32 v0, v2, 0x43e00000, v0
    dd 0xbf870091    ; 02590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0000ff, 0x007fffff    ; 02594: v_add_nc_u32_e32 v0, 0x7fffff, v0
    dd 0x32000097    ; 0259c: v_lshrrev_b32_e32 v0, 23, v0
    dd 0xbf870121    ; 025a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x260400ff, 0x000000fe    ; 025a4: v_min_u32_e32 v2, 0xfe, v0
    dd 0x7c9a0080    ; 025ac: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x02000481    ; 025b0: v_cndmask_b32_e32 v0, 1, v2, vcc_lo
    dd 0xbf870121    ; 025b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x30040097    ; 025b8: v_lshlrev_b32_e32 v2, 23, v0
    dd 0x7c9a00ff, 0x000000fe    ; 025bc: v_cmp_ne_u32_e32 vcc_lo, 0xfe, v0
    dd 0x4c0404ff, 0x7f000000    ; 025c4: v_sub_nc_u32_e32 v2, 0x7f000000, v2
    dd 0xbf870091    ; 025cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020404ff, 0x00400000    ; 025d0: v_cndmask_b32_e32 v2, 0x400000, v2, vcc_lo
    dd 0x10020501    ; 025d8: v_mul_f32_e32 v1, v1, v2
    dd 0xbf8701b1    ; 025dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xd6690002, 0x03fc1101, 0x43e00000    ; 025e0: v_maxmin_num_f32 v2, v1, s8, 0x43e00000
    dd 0x7e020280    ; 025ec: v_mov_b32_e32 v1, 0
    dd 0x7e023880    ; 025f0: v_mov_b16_e32 v1.l, 0
    dd 0x7e0602fa, 0xff08b102    ; 025f4: v_mov_b32_dpp v3, v2 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbf870091    ; 025fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7690001, 0x02020702    ; 02600: v_cvt_pk_fp8_f32 v1.l, v2, v3
    dd 0x7e0402fa, 0xff084e01    ; 02608: v_mov_b32_dpp v2, v1 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf bound_ctrl:1
    dd 0xbe882001    ; 02610: s_and_saveexec_b32 s8, s1
    dd 0xbfa60034    ; 02614: s_cbranch_execnz 52
    dd 0x8c7e087e    ; 02618: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe812000    ; 0261c: s_and_saveexec_b32 s1, s0
    dd 0xbfa6003d    ; 02620: s_cbranch_execnz 61
    dd 0x8c7e017e    ; 02624: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02628: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e0a    ; 0262c: s_and_b32 s0, s10, exec_lo
    dd 0xbfa1fcc8    ; 02630: s_cbranch_scc0 64712
    dd 0xbfa00041    ; 02634: s_branch 65
    dd 0xbf870091    ; 02638: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30161690    ; 0263c: v_lshlrev_b32_e32 v11, 16, v11
    dd 0xd657000a, 0x042dff0a, 0x0000ffff    ; 02640: v_and_or_b32 v10, v10, 0xffff, v11
    dd 0xee06807c, 0x05000000, 0x00008004    ; 0264c: global_store_b32 v[4:5], v10, off offset:128
    dd 0xbfc50000    ; 02658: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 0265c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 02660: s_and_saveexec_b32 s11, s0
    dd 0xbfa5fefa    ; 02664: s_cbranch_execz 65274
    dd 0x7e140280    ; 02668: v_mov_b32_e32 v10, 0
    dd 0xee060006, 0x00800000, 0x0000040a    ; 0266c: global_store_b8 v10, v1, s[6:7] offset:4
    dd 0xbfc50000    ; 02678: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 0267c: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 02680: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 02684: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2fef5    ; 02688: s_cbranch_scc1 65269
    dd 0xbfa0fef8    ; 0268c: s_branch 65272
    dd 0xbf870091    ; 02690: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30101090    ; 02694: v_lshlrev_b32_e32 v8, 16, v8
    dd 0xd6570002, 0x0421ff02, 0x0000ffff    ; 02698: v_and_or_b32 v2, v2, 0xffff, v8
    dd 0xee06807c, 0x01000000, 0x00010004    ; 026a4: global_store_b32 v[4:5], v2, off offset:256
    dd 0xbfc50000    ; 026b0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 026b4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbe8b2000    ; 026b8: s_and_saveexec_b32 s11, s0
    dd 0xbfa5ff52    ; 026bc: s_cbranch_execz 65362
    dd 0x7e040280    ; 026c0: v_mov_b32_e32 v2, 0
    dd 0xee060006, 0x00800000, 0x00000802    ; 026c4: global_store_b8 v2, v1, s[6:7] offset:8
    dd 0xbfc50000    ; 026d0: s_wait_xcnt 0x0
    dd 0x8c7e0b7e    ; 026d4: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf870009    ; 026d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0b7e0a    ; 026dc: s_and_b32 s11, s10, exec_lo
    dd 0xbfa2ff4d    ; 026e0: s_cbranch_scc1 65357
    dd 0xbfa0ff50    ; 026e4: s_branch 65360
    dd 0xbf870091    ; 026e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x30040490    ; 026ec: v_lshlrev_b32_e32 v2, 16, v2
    dd 0xd6570001, 0x0409ff01, 0x0000ffff    ; 026f0: v_and_or_b32 v1, v1, 0xffff, v2
    dd 0xee06807c, 0x00800000, 0x00018004    ; 026fc: global_store_b32 v[4:5], v1, off offset:384
    dd 0xbfc50000    ; 02708: s_wait_xcnt 0x0
    dd 0x8c7e087e    ; 0270c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbe812000    ; 02710: s_and_saveexec_b32 s1, s0
    dd 0xbfa5ffc3    ; 02714: s_cbranch_execz 65475
    dd 0x7e020280    ; 02718: v_mov_b32_e32 v1, 0
    dd 0xee060006, 0x00000000, 0x00000c01    ; 0271c: global_store_b8 v1, v0, s[6:7] offset:12
    dd 0xbfc50000    ; 02728: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0272c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 02730: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e0a    ; 02734: s_and_b32 s0, s10, exec_lo
    dd 0xbfa1fc86    ; 02738: s_cbranch_scc0 64646
    dd 0xbe8001ff, 0x00000600    ; 0273c: s_mov_b64 s[0:1], 0x600
    dd 0xa982ff02, 0x00000500    ; 02744: s_add_nc_u64 s[2:3], s[2:3], 0x500
    dd 0xca220080, 0x01001882    ; 0274c: v_dual_mov_b32 v1, 0 :: v_dual_lshlrev_b32 v0, 2, v12
    dd 0x84828202    ; 02754: s_lshl_b64 s[2:3], s[2:3], 2
    dd 0xbf870009    ; 02758: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820204    ; 0275c: s_add_nc_u64 s[2:3], s[4:5], s[2:3]
    dd 0xbf870481    ; 02760: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x50040002    ; 02764: v_add_nc_u64_e32 v[2:3], s[2:3], v[0:1]
    dd 0xbf870001    ; 02768: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040400    ; 0276c: v_add_nc_u64_e32 v[2:3], s[0:1], v[2:3]
    dd 0xee06807c, 0x00800000, 0x00000002    ; 02770: global_store_b32 v[2:3], v1, off
    dd 0xbfb00000    ; 0277c: s_endpgm
