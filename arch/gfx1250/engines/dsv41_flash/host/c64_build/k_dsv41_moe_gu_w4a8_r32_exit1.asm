; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Expert gate/up projection, 32-row tile, epilogue row early exit.
; LDS 87040 B, kernarg 112 B, code 14156 B.
bits 64

    db 0x00, 0x54, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x70, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x06, 0x00, 0x00
    db 0x0b, 0x00, 0x0f, 0xe0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xbed00180    ; 00000: s_mov_b64 s[80:81], 0
    dd 0x7e000000    ; 00004: v_nop
    dd 0xee174050, 0x00040000, 0x00000000    ; 00008: global_prefetch_b8 v0, s[80:81] scope:SCOPE_SE
    dd 0xbe820075    ; 00014: s_mov_b32 s2, ttmp9
    dd 0xf4006200, 0xf8000000    ; 00018: s_load_b256 s[8:15], s[0:1], 0x0
    dd 0xf4006400, 0xf8000020    ; 00020: s_load_b256 s[16:23], s[0:1], 0x20
    dd 0xf4006600, 0xf8000040    ; 00028: s_load_b256 s[24:31], s[0:1], 0x40
    dd 0xf4004800, 0xf8000060    ; 00030: s_load_b128 s[32:35], s[0:1], 0x60
    dd 0xbfc50000    ; 00038: s_wait_xcnt 0x0
    dd 0xbfc70000    ; 0003c: s_wait_kmcnt 0x0
    dd 0x7e060500    ; 00040: v_readfirstlane_b32 s3, v0
    dd 0x85038503    ; 00044: s_lshr_b32 s3, s3, 5
    dd 0xbf88ff83    ; 00048: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3600009f    ; 0004c: v_and_b32_e32 v0, 31, v0
    dd 0xbec400ff, 0x00001400    ; 00050: s_mov_b32 s68, 0x1400
    dd 0xbf06441b    ; 00058: s_cmp_eq_u32 s27, s68
    dd 0xbfa10db8    ; 0005c: s_cbranch_scc0 3512
    dd 0xbec400ff, 0x00000240    ; 00060: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 00068: s_cmp_eq_u32 s28, s68
    dd 0xbfa10db4    ; 0006c: s_cbranch_scc0 3508
    dd 0xbf108022    ; 00070: s_cmp_eq_u64 s[34:35], 0
    dd 0xbfa20003    ; 00074: s_cbranch_scc1 3
    dd 0xf4400691, 0xf8000000    ; 00078: s_load_b32 s26, s[34:35], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 00080: s_wait_kmcnt 0x0
    dd 0xbf06c11a    ; 00084: s_cmp_eq_u32 s26, -1
    dd 0xbfa20dad    ; 00088: s_cbranch_scc1 3501
    dd 0xbec500ff, 0xaaaaaaab    ; 0008c: s_mov_b32 s69, 0xaaaaaaab
    dd 0x96ac4502    ; 00094: s_mul_hi_u32 s44, s2, s69
    dd 0x852c812c    ; 00098: s_lshr_b32 s44, s44, 1
    dd 0xbf0a1a2c    ; 0009c: s_cmp_lt_u32 s44, s26
    dd 0xbfa10da7    ; 000a0: s_cbranch_scc0 3495
    dd 0xbec300ff, 0x000000d0    ; 000a4: s_mov_b32 s67, 0xd0
    dd 0x8045832c    ; 000ac: s_add_co_u32 s69, s44, 3
    dd 0x4c280045    ; 000b0: v_sub_nc_u32_e32 v20, s69, v0
    dd 0x7c98281a    ; 000b4: v_cmp_gt_u32_e32 vcc_lo, s26, v20
    dd 0xbec2006a    ; 000b8: s_mov_b32 s66, vcc_lo
    dd 0x7e2a0280    ; 000bc: v_mov_b32_e32 v21, 0
    dd 0x02282915    ; 000c0: v_cndmask_b32_e32 v20, v21, v20, vcc_lo
    dd 0xd72c0014, 0x00008714    ; 000c4: v_mul_lo_u32 v20, v20, s67
    dd 0xbf880f9f    ; 000cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c014, 0x00000010, 0x00000014    ; 000d0: global_load_b128 v[16:19], v20, s[20:21]
    dd 0xbfc00000    ; 000dc: s_wait_loadcnt 0x0
    dd 0xd760002d, 0x02010710    ; 000e0: v_readlane_b32 s45, v16, 3
    dd 0x7c94202d    ; 000e8: v_cmp_eq_u32_e32 vcc_lo, s45, v16
    dd 0x8b426a42    ; 000ec: s_and_b32 s66, s66, vcc_lo
    dd 0xd7600030, 0x02010711    ; 000f0: v_readlane_b32 s48, v17, 3
    dd 0xd7600034, 0x02010712    ; 000f8: v_readlane_b32 s52, v18, 3
    dd 0xd7600031, 0x02010511    ; 00100: v_readlane_b32 s49, v17, 2
    dd 0xd7600035, 0x02010512    ; 00108: v_readlane_b32 s53, v18, 2
    dd 0xbec80042    ; 00110: s_mov_b32 s72, s66
    dd 0x85468442    ; 00114: s_lshr_b32 s70, s66, 4
    dd 0xbec400ff, 0xf0000000    ; 00118: s_mov_b32 s68, 0xf0000000
    dd 0x8c464446    ; 00120: s_or_b32 s70, s70, s68
    dd 0x80c59d2c    ; 00124: s_sub_co_u32 s69, s44, 29
    dd 0xbec71e46    ; 00128: s_not_b32 s71, s70
    dd 0xbf068047    ; 0012c: s_cmp_eq_u32 s71, 0
    dd 0xbfa10010    ; 00130: s_cbranch_scc0 16
    dd 0x4c280045    ; 00134: v_sub_nc_u32_e32 v20, s69, v0
    dd 0x7c98281a    ; 00138: v_cmp_gt_u32_e32 vcc_lo, s26, v20
    dd 0xbec2006a    ; 0013c: s_mov_b32 s66, vcc_lo
    dd 0x7e2a0280    ; 00140: v_mov_b32_e32 v21, 0
    dd 0x02282915    ; 00144: v_cndmask_b32_e32 v20, v21, v20, vcc_lo
    dd 0xd72c0014, 0x00008714    ; 00148: v_mul_lo_u32 v20, v20, s67
    dd 0xbf880f9f    ; 00150: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c014, 0x00000010, 0x00000014    ; 00154: global_load_b128 v[16:19], v20, s[20:21]
    dd 0xbfc00000    ; 00160: s_wait_loadcnt 0x0
    dd 0x7c94202d    ; 00164: v_cmp_eq_u32_e32 vcc_lo, s45, v16
    dd 0x8b466a42    ; 00168: s_and_b32 s70, s66, vcc_lo
    dd 0x80c5a045    ; 0016c: s_sub_co_u32 s69, s69, 32
    dd 0xbfa0ffed    ; 00170: s_branch 65517
    dd 0xbec70847    ; 00174: s_ctz_i32_b32 s71, s71
    dd 0x8b478147    ; 00178: s_and_b32 s71, s71, 1
    dd 0xbf068047    ; 0017c: s_cmp_eq_u32 s71, 0
    dd 0xbfa10d6f    ; 00180: s_cbranch_scc0 3439
    dd 0xbea40081    ; 00184: s_mov_b32 s36, 1
    dd 0xbec50030    ; 00188: s_mov_b32 s69, s48
    dd 0xbf0d8248    ; 0018c: s_bitcmp1_b32 s72, 2
    dd 0xbfa10002    ; 00190: s_cbranch_scc0 2
    dd 0x80248124    ; 00194: s_add_co_u32 s36, s36, 1
    dd 0x8c453145    ; 00198: s_or_b32 s69, s69, s49
    dd 0xbf068045    ; 0019c: s_cmp_eq_u32 s69, 0
    dd 0xbfa20d67    ; 001a0: s_cbranch_scc1 3431
    dd 0xbf0a2481    ; 001a4: s_cmp_lt_u32 1, s36
    dd 0x98318031    ; 001a8: s_cselect_b32 s49, s49, 0
    dd 0x9644832c    ; 001ac: s_mul_i32 s68, s44, 3
    dd 0x80ae4402    ; 001b0: s_sub_co_u32 s46, s2, s68
    dd 0x962e862e    ; 001b4: s_mul_i32 s46, s46, 6
    dd 0x802e032e    ; 001b8: s_add_co_u32 s46, s46, s3
    dd 0x842f812e    ; 001bc: s_lshl_b32 s47, s46, 1
    dd 0x9646432c    ; 001c0: s_mul_i32 s70, s44, s67
    dd 0x96c7432c    ; 001c4: s_mul_hi_u32 s71, s44, s67
    dd 0x80144614    ; 001c8: s_add_co_u32 s20, s20, s70
    dd 0x82154715    ; 001cc: s_add_co_ci_u32 s21, s21, s71
    dd 0x362c008f    ; 001d0: v_and_b32_e32 v22, 15, v0
    dd 0x302c2c82    ; 001d4: v_lshlrev_b32_e32 v22, 2, v22
    dd 0x7e320280    ; 001d8: v_mov_b32_e32 v25, 0
    dd 0x322e0084    ; 001dc: v_lshrrev_b32_e32 v23, 4, v0
    dd 0x4a2e2e80    ; 001e0: v_add_nc_u32_e32 v23, 0, v23
    dd 0x7c982e24    ; 001e4: v_cmp_gt_u32_e32 vcc_lo, s36, v23
    dd 0x022e2f19    ; 001e8: v_cndmask_b32_e32 v23, v25, v23, vcc_lo
    dd 0xd72c0017, 0x00008717    ; 001ec: v_mul_lo_u32 v23, v23, s67
    dd 0x4a2e2f16    ; 001f4: v_add_nc_u32_e32 v23, v22, v23
    dd 0xbf880f9f    ; 001f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee050014, 0x00000014, 0x00001017    ; 001fc: global_load_b32 v20, v23, s[20:21] offset:16
    dd 0xee050014, 0x00000007, 0x00005017    ; 00208: global_load_b32 v7, v23, s[20:21] offset:80
    dd 0xbec400ff, 0x0000a000    ; 00214: s_mov_b32 s68, 0xa000
    dd 0x9644442f    ; 0021c: s_mul_i32 s68, s47, s68
    dd 0x96461f2d    ; 00220: s_mul_i32 s70, s45, s31
    dd 0x96c71f2d    ; 00224: s_mul_hi_u32 s71, s45, s31
    dd 0x80464446    ; 00228: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 0022c: s_add_co_ci_u32 s71, s71, 0
    dd 0x800c460c    ; 00230: s_add_co_u32 s12, s12, s70
    dd 0x820d470d    ; 00234: s_add_co_ci_u32 s13, s13, s71
    dd 0x80104610    ; 00238: s_add_co_u32 s16, s16, s70
    dd 0x82114711    ; 0023c: s_add_co_ci_u32 s17, s17, s71
    dd 0xbec400ff, 0x00000a00    ; 00240: s_mov_b32 s68, 0xa00
    dd 0x9644442f    ; 00248: s_mul_i32 s68, s47, s68
    dd 0x9646202d    ; 0024c: s_mul_i32 s70, s45, s32
    dd 0x96c7202d    ; 00250: s_mul_hi_u32 s71, s45, s32
    dd 0x80464446    ; 00254: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 00258: s_add_co_ci_u32 s71, s71, 0
    dd 0x800e460e    ; 0025c: s_add_co_u32 s14, s14, s70
    dd 0x820f470f    ; 00260: s_add_co_ci_u32 s15, s15, s71
    dd 0x80124612    ; 00264: s_add_co_u32 s18, s18, s70
    dd 0x82134713    ; 00268: s_add_co_ci_u32 s19, s19, s71
    dd 0xbeb800ff, 0x03010200    ; 0026c: s_mov_b32 s56, 0x3010200
    dd 0xbecc0081    ; 00274: s_mov_b32 s76, 1
    dd 0xbed000ff, 0x00020000    ; 00278: s_mov_b32 s80, 0x20000
    dd 0xbed100ff, 0x01000000    ; 00280: s_mov_b32 s81, 0x1000000
    dd 0xbed200ff, 0x00020000    ; 00288: s_mov_b32 s82, 0x20000
    dd 0xbed300ff, 0x01000000    ; 00290: s_mov_b32 s83, 0x1000000
    dd 0xbed40082    ; 00298: s_mov_b32 s84, 2
    dd 0xbed500ff, 0x00002800    ; 0029c: s_mov_b32 s85, 0x2800
    dd 0xbed600ff, 0x00010000    ; 002a4: s_mov_b32 s86, 0x10000
    dd 0xbed70080    ; 002ac: s_mov_b32 s87, 0
    dd 0xbec400ff, 0x00002000    ; 002b0: s_mov_b32 s68, 0x2000
    dd 0x96584403    ; 002b8: s_mul_i32 s88, s3, s68
    dd 0xbec400ff, 0x00009400    ; 002bc: s_mov_b32 s68, 0x9400
    dd 0x80584458    ; 002c4: s_add_co_u32 s88, s88, s68
    dd 0xbebd00ff, 0x80000000    ; 002c8: s_mov_b32 s61, 0x80000000
    dd 0x30080082    ; 002d0: v_lshlrev_b32_e32 v4, 2, v0
    dd 0x300a0084    ; 002d4: v_lshlrev_b32_e32 v5, 4, v0
    dd 0x4a1c0a58    ; 002d8: v_add_nc_u32_e32 v14, s88, v5
    dd 0xbf880f9f    ; 002dc: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 002e0: s_mov_b32 s77, s88
    dd 0xbece000c    ; 002e4: s_mov_b32 s78, s12
    dd 0xbecf000d    ; 002e8: s_mov_b32 s79, s13
    dd 0x8c4f3d4f    ; 002ec: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002f0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002fc: v_nop
    dd 0xbec400ff, 0x00000800    ; 00300: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00308: s_add_co_u32 s77, s88, s68
    dd 0xbece0010    ; 0030c: s_mov_b32 s78, s16
    dd 0xbecf0011    ; 00310: s_mov_b32 s79, s17
    dd 0x8c4f3d4f    ; 00314: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00318: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00324: v_nop
    dd 0xbec400ff, 0x00001000    ; 00328: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00330: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000400    ; 00334: s_mov_b32 s68, 0x400
    dd 0x804e440c    ; 0033c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00340: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 00344: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00348: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00354: v_nop
    dd 0xbec400ff, 0x00001800    ; 00358: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00360: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000400    ; 00364: s_mov_b32 s68, 0x400
    dd 0x804e4410    ; 0036c: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00370: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 00374: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00378: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00384: v_nop
    dd 0xee05000e, 0x000000b0, 0x00000004    ; 00388: global_load_b32 v176, v4, s[14:15]
    dd 0xee05000e, 0x000000b1, 0x000a0004    ; 00394: global_load_b32 v177, v4, s[14:15] offset:2560
    dd 0xee05000e, 0x000000b2, 0x00008004    ; 003a0: global_load_b32 v178, v4, s[14:15] offset:128
    dd 0xee05000e, 0x000000b3, 0x000a8004    ; 003ac: global_load_b32 v179, v4, s[14:15] offset:2688
    dd 0xee050012, 0x000000b4, 0x00000004    ; 003b8: global_load_b32 v180, v4, s[18:19]
    dd 0xee050012, 0x000000b5, 0x000a0004    ; 003c4: global_load_b32 v181, v4, s[18:19] offset:2560
    dd 0xee050012, 0x000000b6, 0x00008004    ; 003d0: global_load_b32 v182, v4, s[18:19] offset:128
    dd 0xee050012, 0x000000b7, 0x000a8004    ; 003dc: global_load_b32 v183, v4, s[18:19] offset:2688
    dd 0xbfc50000    ; 003e8: s_wait_xcnt 0x0
    dd 0x362c008f    ; 003ec: v_and_b32_e32 v22, 15, v0
    dd 0x322e0084    ; 003f0: v_lshrrev_b32_e32 v23, 4, v0
    dd 0x32302c81    ; 003f4: v_lshrrev_b32_e32 v24, 1, v22
    dd 0x3a303117    ; 003f8: v_xor_b32_e32 v24, v23, v24
    dd 0x36322c81    ; 003fc: v_and_b32_e32 v25, 1, v22
    dd 0x30323282    ; 00400: v_lshlrev_b32_e32 v25, 2, v25
    dd 0x3a303119    ; 00404: v_xor_b32_e32 v24, v25, v24
    dd 0x30303084    ; 00408: v_lshlrev_b32_e32 v24, 4, v24
    dd 0x30322c87    ; 0040c: v_lshlrev_b32_e32 v25, 7, v22
    dd 0x3a143080    ; 00410: v_xor_b32_e32 v10, 0, v24
    dd 0x3a1630c0    ; 00414: v_xor_b32_e32 v11, 64, v24
    dd 0x3a1830a0    ; 00418: v_xor_b32_e32 v12, 32, v24
    dd 0xbec400b0    ; 0041c: s_mov_b32 s68, 48
    dd 0x80444444    ; 00420: s_add_co_u32 s68, s68, s68
    dd 0x3a1a3044    ; 00424: v_xor_b32_e32 v13, s68, v24
    dd 0x4a141519    ; 00428: v_add_nc_u32_e32 v10, v25, v10
    dd 0x4a161719    ; 0042c: v_add_nc_u32_e32 v11, v25, v11
    dd 0x4a181919    ; 00430: v_add_nc_u32_e32 v12, v25, v12
    dd 0x4a1a1b19    ; 00434: v_add_nc_u32_e32 v13, v25, v13
    dd 0x300c2c84    ; 00438: v_lshlrev_b32_e32 v6, 4, v22
    dd 0xbec400ff, 0x00008000    ; 0043c: s_mov_b32 s68, 0x8000
    dd 0x4a0c0c44    ; 00444: v_add_nc_u32_e32 v6, s68, v6
    dd 0x362c0087    ; 00448: v_and_b32_e32 v22, 7, v0
    dd 0x302c2c84    ; 0044c: v_lshlrev_b32_e32 v22, 4, v22
    dd 0x322e0083    ; 00450: v_lshrrev_b32_e32 v23, 3, v0
    dd 0xbec400ff, 0x00001000    ; 00454: s_mov_b32 s68, 0x1000
    dd 0xd72c0017, 0x00008917    ; 0045c: v_mul_lo_u32 v23, v23, s68
    dd 0x803a8603    ; 00464: s_add_co_u32 s58, s3, 6
    dd 0x84448403    ; 00468: s_lshl_b32 s68, s3, 4
    dd 0x3a022c44    ; 0046c: v_xor_b32_e32 v1, s68, v22
    dd 0x4a020317    ; 00470: v_add_nc_u32_e32 v1, v23, v1
    dd 0x8d458403    ; 00474: s_xor_b32 s69, s3, 4
    dd 0x84458845    ; 00478: s_lshl_b32 s69, s69, 8
    dd 0xbec400ff, 0x00000080    ; 0047c: s_mov_b32 s68, 0x80
    dd 0x80454445    ; 00484: s_add_co_u32 s69, s69, s68
    dd 0x4a040245    ; 00488: v_add_nc_u32_e32 v2, s69, v1
    dd 0x84448803    ; 0048c: s_lshl_b32 s68, s3, 8
    dd 0x4a020244    ; 00490: v_add_nc_u32_e32 v1, s68, v1
    dd 0x8444843a    ; 00494: s_lshl_b32 s68, s58, 4
    dd 0x3a062c44    ; 00498: v_xor_b32_e32 v3, s68, v22
    dd 0x4a060717    ; 0049c: v_add_nc_u32_e32 v3, v23, v3
    dd 0x8d45843a    ; 004a0: s_xor_b32 s69, s58, 4
    dd 0x84458845    ; 004a4: s_lshl_b32 s69, s69, 8
    dd 0xbec400ff, 0x00000080    ; 004a8: s_mov_b32 s68, 0x80
    dd 0x80454445    ; 004b0: s_add_co_u32 s69, s69, s68
    dd 0x4a120645    ; 004b4: v_add_nc_u32_e32 v9, s69, v3
    dd 0x8444883a    ; 004b8: s_lshl_b32 s68, s58, 8
    dd 0x4a060644    ; 004bc: v_add_nc_u32_e32 v3, s68, v3
    dd 0x3030008a    ; 004c0: v_lshlrev_b32_e32 v24, 10, v0
    dd 0x32303081    ; 004c4: v_lshrrev_b32_e32 v24, 1, v24
    dd 0xbfc00008    ; 004c8: s_wait_loadcnt 0x8
    dd 0xbea50080    ; 004cc: s_mov_b32 s37, 0
    dd 0xbec600ff, 0x00001400    ; 004d0: s_mov_b32 s70, 0x1400
    dd 0x84478103    ; 004d8: s_lshl_b32 s71, s3, 1
    dd 0xbf0a3047    ; 004dc: s_cmp_lt_u32 s71, s48
    dd 0xbfa1000d    ; 004e0: s_cbranch_scc0 13
    dd 0x80488047    ; 004e4: s_add_co_u32 s72, s71, 0
    dd 0xd7600049, 0x02009114    ; 004e8: v_readlane_b32 s73, v20, s72
    dd 0x965a4649    ; 004f0: s_mul_i32 s90, s73, s70
    dd 0x84448081    ; 004f4: s_lshl_b32 s68, 1, 0
    dd 0x8c254425    ; 004f8: s_or_b32 s37, s37, s68
    dd 0x8544855a    ; 004fc: s_lshr_b32 s68, s90, 5
    dd 0x4a400a44    ; 00500: v_add_nc_u32_e32 v32, s68, v5
    dd 0x84448447    ; 00504: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008000    ; 00508: s_mov_b32 s69, 0x8000
    dd 0x80444544    ; 00510: s_add_co_u32 s68, s68, s69
    dd 0x4a603044    ; 00514: v_add_nc_u32_e32 v48, s68, v24
    dd 0xbf0a3147    ; 00518: s_cmp_lt_u32 s71, s49
    dd 0xbfa1000d    ; 0051c: s_cbranch_scc0 13
    dd 0x80489047    ; 00520: s_add_co_u32 s72, s71, 16
    dd 0xd7600049, 0x02009114    ; 00524: v_readlane_b32 s73, v20, s72
    dd 0x965b4649    ; 0052c: s_mul_i32 s91, s73, s70
    dd 0x84448181    ; 00530: s_lshl_b32 s68, 1, 1
    dd 0x8c254425    ; 00534: s_or_b32 s37, s37, s68
    dd 0x8544855b    ; 00538: s_lshr_b32 s68, s91, 5
    dd 0x4a420a44    ; 0053c: v_add_nc_u32_e32 v33, s68, v5
    dd 0x84448447    ; 00540: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008100    ; 00544: s_mov_b32 s69, 0x8100
    dd 0x80444544    ; 0054c: s_add_co_u32 s68, s68, s69
    dd 0x4a623044    ; 00550: v_add_nc_u32_e32 v49, s68, v24
    dd 0x8d478403    ; 00554: s_xor_b32 s71, s3, 4
    dd 0x84478147    ; 00558: s_lshl_b32 s71, s71, 1
    dd 0x80478147    ; 0055c: s_add_co_u32 s71, s71, 1
    dd 0xbf0a3047    ; 00560: s_cmp_lt_u32 s71, s48
    dd 0xbfa1000d    ; 00564: s_cbranch_scc0 13
    dd 0x80488047    ; 00568: s_add_co_u32 s72, s71, 0
    dd 0xd7600049, 0x02009114    ; 0056c: v_readlane_b32 s73, v20, s72
    dd 0x965e4649    ; 00574: s_mul_i32 s94, s73, s70
    dd 0x84448481    ; 00578: s_lshl_b32 s68, 1, 4
    dd 0x8c254425    ; 0057c: s_or_b32 s37, s37, s68
    dd 0x8544855e    ; 00580: s_lshr_b32 s68, s94, 5
    dd 0x4a480a44    ; 00584: v_add_nc_u32_e32 v36, s68, v5
    dd 0x84448447    ; 00588: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008000    ; 0058c: s_mov_b32 s69, 0x8000
    dd 0x80444544    ; 00594: s_add_co_u32 s68, s68, s69
    dd 0x4a683044    ; 00598: v_add_nc_u32_e32 v52, s68, v24
    dd 0xbf0a3147    ; 0059c: s_cmp_lt_u32 s71, s49
    dd 0xbfa1000d    ; 005a0: s_cbranch_scc0 13
    dd 0x80489047    ; 005a4: s_add_co_u32 s72, s71, 16
    dd 0xd7600049, 0x02009114    ; 005a8: v_readlane_b32 s73, v20, s72
    dd 0x965f4649    ; 005b0: s_mul_i32 s95, s73, s70
    dd 0x84448581    ; 005b4: s_lshl_b32 s68, 1, 5
    dd 0x8c254425    ; 005b8: s_or_b32 s37, s37, s68
    dd 0x8544855f    ; 005bc: s_lshr_b32 s68, s95, 5
    dd 0x4a4a0a44    ; 005c0: v_add_nc_u32_e32 v37, s68, v5
    dd 0x84448447    ; 005c4: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008100    ; 005c8: s_mov_b32 s69, 0x8100
    dd 0x80444544    ; 005d0: s_add_co_u32 s68, s68, s69
    dd 0x4a6a3044    ; 005d4: v_add_nc_u32_e32 v53, s68, v24
    dd 0xbf0a8203    ; 005d8: s_cmp_lt_u32 s3, 2
    dd 0xbfa10040    ; 005dc: s_cbranch_scc0 64
    dd 0x8447813a    ; 005e0: s_lshl_b32 s71, s58, 1
    dd 0xbf0a3047    ; 005e4: s_cmp_lt_u32 s71, s48
    dd 0xbfa1000d    ; 005e8: s_cbranch_scc0 13
    dd 0x80488047    ; 005ec: s_add_co_u32 s72, s71, 0
    dd 0xd7600049, 0x02009114    ; 005f0: v_readlane_b32 s73, v20, s72
    dd 0x96624649    ; 005f8: s_mul_i32 s98, s73, s70
    dd 0x84448881    ; 005fc: s_lshl_b32 s68, 1, 8
    dd 0x8c254425    ; 00600: s_or_b32 s37, s37, s68
    dd 0x85448562    ; 00604: s_lshr_b32 s68, s98, 5
    dd 0x4a500a44    ; 00608: v_add_nc_u32_e32 v40, s68, v5
    dd 0x84448447    ; 0060c: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008000    ; 00610: s_mov_b32 s69, 0x8000
    dd 0x80444544    ; 00618: s_add_co_u32 s68, s68, s69
    dd 0x4a703044    ; 0061c: v_add_nc_u32_e32 v56, s68, v24
    dd 0xbf0a3147    ; 00620: s_cmp_lt_u32 s71, s49
    dd 0xbfa1000d    ; 00624: s_cbranch_scc0 13
    dd 0x80489047    ; 00628: s_add_co_u32 s72, s71, 16
    dd 0xd7600049, 0x02009114    ; 0062c: v_readlane_b32 s73, v20, s72
    dd 0x96634649    ; 00634: s_mul_i32 s99, s73, s70
    dd 0x84448981    ; 00638: s_lshl_b32 s68, 1, 9
    dd 0x8c254425    ; 0063c: s_or_b32 s37, s37, s68
    dd 0x85448563    ; 00640: s_lshr_b32 s68, s99, 5
    dd 0x4a520a44    ; 00644: v_add_nc_u32_e32 v41, s68, v5
    dd 0x84448447    ; 00648: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008100    ; 0064c: s_mov_b32 s69, 0x8100
    dd 0x80444544    ; 00654: s_add_co_u32 s68, s68, s69
    dd 0x4a723044    ; 00658: v_add_nc_u32_e32 v57, s68, v24
    dd 0x8d47843a    ; 0065c: s_xor_b32 s71, s58, 4
    dd 0x84478147    ; 00660: s_lshl_b32 s71, s71, 1
    dd 0x80478147    ; 00664: s_add_co_u32 s71, s71, 1
    dd 0xbf0a3047    ; 00668: s_cmp_lt_u32 s71, s48
    dd 0xbfa1000d    ; 0066c: s_cbranch_scc0 13
    dd 0x80488047    ; 00670: s_add_co_u32 s72, s71, 0
    dd 0xd7600049, 0x02009114    ; 00674: v_readlane_b32 s73, v20, s72
    dd 0x96664649    ; 0067c: s_mul_i32 s102, s73, s70
    dd 0x84448c81    ; 00680: s_lshl_b32 s68, 1, 12
    dd 0x8c254425    ; 00684: s_or_b32 s37, s37, s68
    dd 0x85448566    ; 00688: s_lshr_b32 s68, s102, 5
    dd 0x4a580a44    ; 0068c: v_add_nc_u32_e32 v44, s68, v5
    dd 0x84448447    ; 00690: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008000    ; 00694: s_mov_b32 s69, 0x8000
    dd 0x80444544    ; 0069c: s_add_co_u32 s68, s68, s69
    dd 0x4a783044    ; 006a0: v_add_nc_u32_e32 v60, s68, v24
    dd 0xbf0a3147    ; 006a4: s_cmp_lt_u32 s71, s49
    dd 0xbfa1000d    ; 006a8: s_cbranch_scc0 13
    dd 0x80489047    ; 006ac: s_add_co_u32 s72, s71, 16
    dd 0xd7600049, 0x02009114    ; 006b0: v_readlane_b32 s73, v20, s72
    dd 0x96674649    ; 006b8: s_mul_i32 s103, s73, s70
    dd 0x84448d81    ; 006bc: s_lshl_b32 s68, 1, 13
    dd 0x8c254425    ; 006c0: s_or_b32 s37, s37, s68
    dd 0x85448567    ; 006c4: s_lshr_b32 s68, s103, 5
    dd 0x4a5a0a44    ; 006c8: v_add_nc_u32_e32 v45, s68, v5
    dd 0x84448447    ; 006cc: s_lshl_b32 s68, s71, 4
    dd 0xbec500ff, 0x00008100    ; 006d0: s_mov_b32 s69, 0x8100
    dd 0x80444544    ; 006d8: s_add_co_u32 s68, s68, s69
    dd 0x4a7a3044    ; 006dc: v_add_nc_u32_e32 v61, s68, v24
    dd 0xbea80008    ; 006e0: s_mov_b32 s40, s8
    dd 0xbea90009    ; 006e4: s_mov_b32 s41, s9
    dd 0xbeaa0080    ; 006e8: s_mov_b32 s42, 0
    dd 0xbf880f9f    ; 006ec: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0d8025    ; 006f0: s_bitcmp1_b32 s37, 0
    dd 0xbfa1000f    ; 006f4: s_cbranch_scc0 15
    dd 0xbfc50000    ; 006f8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 006fc: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x00000030, 0x00000020    ; 00704: global_load_async_to_lds_b128 v48, v32, s[10:11]
    dd 0xbfc50000    ; 00710: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 00714: s_mov_b32 exec_lo, -1
    dd 0x803e5a28    ; 00718: s_add_co_u32 s62, s40, s90
    dd 0x823f8029    ; 0071c: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0x00000000    ; 00720: s_mov_b32 s68, lit(0x0)
    dd 0xee18803e, 0x00000001, 0x00000005    ; 00728: global_load_async_to_lds_b128 v1, v5, s[62:63]
    dd 0xbf0d8125    ; 00734: s_bitcmp1_b32 s37, 1
    dd 0xbfa10011    ; 00738: s_cbranch_scc0 17
    dd 0xbfc50000    ; 0073c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 00740: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x00000031, 0x00000021    ; 00748: global_load_async_to_lds_b128 v49, v33, s[10:11]
    dd 0xbfc50000    ; 00754: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 00758: s_mov_b32 exec_lo, -1
    dd 0x803e5b28    ; 0075c: s_add_co_u32 s62, s40, s91
    dd 0x823f8029    ; 00760: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 00764: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 0076c: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 00770: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000001, 0x00080005    ; 00774: global_load_async_to_lds_b128 v1, v5, s[62:63] offset:2048
    dd 0xbf0d8425    ; 00780: s_bitcmp1_b32 s37, 4
    dd 0xbfa1000f    ; 00784: s_cbranch_scc0 15
    dd 0xbfc50000    ; 00788: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 0078c: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x00000034, 0x00000024    ; 00794: global_load_async_to_lds_b128 v52, v36, s[10:11]
    dd 0xbfc50000    ; 007a0: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 007a4: s_mov_b32 exec_lo, -1
    dd 0x803e5e28    ; 007a8: s_add_co_u32 s62, s40, s94
    dd 0x823f8029    ; 007ac: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0x00000000    ; 007b0: s_mov_b32 s68, lit(0x0)
    dd 0xee18803e, 0x00000002, 0x00000005    ; 007b8: global_load_async_to_lds_b128 v2, v5, s[62:63]
    dd 0xbf0d8525    ; 007c4: s_bitcmp1_b32 s37, 5
    dd 0xbfa10011    ; 007c8: s_cbranch_scc0 17
    dd 0xbfc50000    ; 007cc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 007d0: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x00000035, 0x00000025    ; 007d8: global_load_async_to_lds_b128 v53, v37, s[10:11]
    dd 0xbfc50000    ; 007e4: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 007e8: s_mov_b32 exec_lo, -1
    dd 0x803e5f28    ; 007ec: s_add_co_u32 s62, s40, s95
    dd 0x823f8029    ; 007f0: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 007f4: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 007fc: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 00800: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000002, 0x00080005    ; 00804: global_load_async_to_lds_b128 v2, v5, s[62:63] offset:2048
    dd 0xbf0d8825    ; 00810: s_bitcmp1_b32 s37, 8
    dd 0xbfa1000f    ; 00814: s_cbranch_scc0 15
    dd 0xbfc50000    ; 00818: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 0081c: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x00000038, 0x00000028    ; 00824: global_load_async_to_lds_b128 v56, v40, s[10:11]
    dd 0xbfc50000    ; 00830: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 00834: s_mov_b32 exec_lo, -1
    dd 0x803e6228    ; 00838: s_add_co_u32 s62, s40, s98
    dd 0x823f8029    ; 0083c: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0x00000000    ; 00840: s_mov_b32 s68, lit(0x0)
    dd 0xee18803e, 0x00000003, 0x00000005    ; 00848: global_load_async_to_lds_b128 v3, v5, s[62:63]
    dd 0xbf0d8925    ; 00854: s_bitcmp1_b32 s37, 9
    dd 0xbfa10011    ; 00858: s_cbranch_scc0 17
    dd 0xbfc50000    ; 0085c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 00860: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x00000039, 0x00000029    ; 00868: global_load_async_to_lds_b128 v57, v41, s[10:11]
    dd 0xbfc50000    ; 00874: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 00878: s_mov_b32 exec_lo, -1
    dd 0x803e6328    ; 0087c: s_add_co_u32 s62, s40, s99
    dd 0x823f8029    ; 00880: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 00884: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 0088c: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 00890: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000003, 0x00080005    ; 00894: global_load_async_to_lds_b128 v3, v5, s[62:63] offset:2048
    dd 0xbf0d8c25    ; 008a0: s_bitcmp1_b32 s37, 12
    dd 0xbfa1000f    ; 008a4: s_cbranch_scc0 15
    dd 0xbfc50000    ; 008a8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 008ac: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x0000003c, 0x0000002c    ; 008b4: global_load_async_to_lds_b128 v60, v44, s[10:11]
    dd 0xbfc50000    ; 008c0: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 008c4: s_mov_b32 exec_lo, -1
    dd 0x803e6628    ; 008c8: s_add_co_u32 s62, s40, s102
    dd 0x823f8029    ; 008cc: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0x00000000    ; 008d0: s_mov_b32 s68, lit(0x0)
    dd 0xee18803e, 0x00000009, 0x00000005    ; 008d8: global_load_async_to_lds_b128 v9, v5, s[62:63]
    dd 0xbf0d8d25    ; 008e4: s_bitcmp1_b32 s37, 13
    dd 0xbfa10011    ; 008e8: s_cbranch_scc0 17
    dd 0xbfc50000    ; 008ec: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x000003ff    ; 008f0: s_mov_b32 exec_lo, 0x3ff
    dd 0xee18800a, 0x0000003d, 0x0000002d    ; 008f8: global_load_async_to_lds_b128 v61, v45, s[10:11]
    dd 0xbfc50000    ; 00904: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 00908: s_mov_b32 exec_lo, -1
    dd 0x803e6728    ; 0090c: s_add_co_u32 s62, s40, s103
    dd 0x823f8029    ; 00910: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 00914: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 0091c: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 00920: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000009, 0x00080005    ; 00924: global_load_async_to_lds_b128 v9, v5, s[62:63] offset:2048
    dd 0xbfc50000    ; 00930: s_wait_xcnt 0x0
    dd 0xbec400ff, 0x00000200    ; 00934: s_mov_b32 s68, 0x200
    dd 0x80284428    ; 0093c: s_add_co_u32 s40, s40, s68
    dd 0x82298029    ; 00940: s_add_co_ci_u32 s41, s41, 0
    dd 0xbfc00000    ; 00944: s_wait_loadcnt 0x0
    dd 0x7e200280    ; 00948: v_mov_b32_e32 v16, 0
    dd 0x7e220280    ; 0094c: v_mov_b32_e32 v17, 0
    dd 0x7e240280    ; 00950: v_mov_b32_e32 v18, 0
    dd 0x7e260280    ; 00954: v_mov_b32_e32 v19, 0
    dd 0x7e280280    ; 00958: v_mov_b32_e32 v20, 0
    dd 0x7e2a0280    ; 0095c: v_mov_b32_e32 v21, 0
    dd 0x7e2c0280    ; 00960: v_mov_b32_e32 v22, 0
    dd 0x7e2e0280    ; 00964: v_mov_b32_e32 v23, 0
    dd 0x7e300280    ; 00968: v_mov_b32_e32 v24, 0
    dd 0x7e320280    ; 0096c: v_mov_b32_e32 v25, 0
    dd 0x7e340280    ; 00970: v_mov_b32_e32 v26, 0
    dd 0x7e360280    ; 00974: v_mov_b32_e32 v27, 0
    dd 0x7e380280    ; 00978: v_mov_b32_e32 v28, 0
    dd 0x7e3a0280    ; 0097c: v_mov_b32_e32 v29, 0
    dd 0x7e3c0280    ; 00980: v_mov_b32_e32 v30, 0
    dd 0x7e3e0280    ; 00984: v_mov_b32_e32 v31, 0
    dd 0x7e400280    ; 00988: v_mov_b32_e32 v32, 0
    dd 0x7e420280    ; 0098c: v_mov_b32_e32 v33, 0
    dd 0x7e440280    ; 00990: v_mov_b32_e32 v34, 0
    dd 0x7e460280    ; 00994: v_mov_b32_e32 v35, 0
    dd 0x7e480280    ; 00998: v_mov_b32_e32 v36, 0
    dd 0x7e4a0280    ; 0099c: v_mov_b32_e32 v37, 0
    dd 0x7e4c0280    ; 009a0: v_mov_b32_e32 v38, 0
    dd 0x7e4e0280    ; 009a4: v_mov_b32_e32 v39, 0
    dd 0x7e500280    ; 009a8: v_mov_b32_e32 v40, 0
    dd 0x7e520280    ; 009ac: v_mov_b32_e32 v41, 0
    dd 0x7e540280    ; 009b0: v_mov_b32_e32 v42, 0
    dd 0x7e560280    ; 009b4: v_mov_b32_e32 v43, 0
    dd 0x7e580280    ; 009b8: v_mov_b32_e32 v44, 0
    dd 0x7e5a0280    ; 009bc: v_mov_b32_e32 v45, 0
    dd 0x7e5c0280    ; 009c0: v_mov_b32_e32 v46, 0
    dd 0x7e5e0280    ; 009c4: v_mov_b32_e32 v47, 0
    dd 0x7e600280    ; 009c8: v_mov_b32_e32 v48, 0
    dd 0x7e620280    ; 009cc: v_mov_b32_e32 v49, 0
    dd 0x7e640280    ; 009d0: v_mov_b32_e32 v50, 0
    dd 0x7e660280    ; 009d4: v_mov_b32_e32 v51, 0
    dd 0x7e680280    ; 009d8: v_mov_b32_e32 v52, 0
    dd 0x7e6a0280    ; 009dc: v_mov_b32_e32 v53, 0
    dd 0x7e6c0280    ; 009e0: v_mov_b32_e32 v54, 0
    dd 0x7e6e0280    ; 009e4: v_mov_b32_e32 v55, 0
    dd 0x7e700280    ; 009e8: v_mov_b32_e32 v56, 0
    dd 0x7e720280    ; 009ec: v_mov_b32_e32 v57, 0
    dd 0x7e740280    ; 009f0: v_mov_b32_e32 v58, 0
    dd 0x7e760280    ; 009f4: v_mov_b32_e32 v59, 0
    dd 0x7e780280    ; 009f8: v_mov_b32_e32 v60, 0
    dd 0x7e7a0280    ; 009fc: v_mov_b32_e32 v61, 0
    dd 0x7e7c0280    ; 00a00: v_mov_b32_e32 v62, 0
    dd 0x7e7e0280    ; 00a04: v_mov_b32_e32 v63, 0
    dd 0x7e800280    ; 00a08: v_mov_b32_e32 v64, 0
    dd 0x7e820280    ; 00a0c: v_mov_b32_e32 v65, 0
    dd 0x7e840280    ; 00a10: v_mov_b32_e32 v66, 0
    dd 0x7e860280    ; 00a14: v_mov_b32_e32 v67, 0
    dd 0x7e880280    ; 00a18: v_mov_b32_e32 v68, 0
    dd 0x7e8a0280    ; 00a1c: v_mov_b32_e32 v69, 0
    dd 0x7e8c0280    ; 00a20: v_mov_b32_e32 v70, 0
    dd 0x7e8e0280    ; 00a24: v_mov_b32_e32 v71, 0
    dd 0x7e900280    ; 00a28: v_mov_b32_e32 v72, 0
    dd 0x7e920280    ; 00a2c: v_mov_b32_e32 v73, 0
    dd 0x7e940280    ; 00a30: v_mov_b32_e32 v74, 0
    dd 0x7e960280    ; 00a34: v_mov_b32_e32 v75, 0
    dd 0x7e980280    ; 00a38: v_mov_b32_e32 v76, 0
    dd 0x7e9a0280    ; 00a3c: v_mov_b32_e32 v77, 0
    dd 0x7e9c0280    ; 00a40: v_mov_b32_e32 v78, 0
    dd 0x7e9e0280    ; 00a44: v_mov_b32_e32 v79, 0
    dd 0xbfca0000    ; 00a48: s_wait_asynccnt 0x0
    dd 0xbf88ff83    ; 00a4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbec400ff, 0x00004000    ; 00a50: s_mov_b32 s68, 0x4000
    dd 0x3a020244    ; 00a58: v_xor_b32_e32 v1, s68, v1
    dd 0x3a040444    ; 00a5c: v_xor_b32_e32 v2, s68, v2
    dd 0x3a060644    ; 00a60: v_xor_b32_e32 v3, s68, v3
    dd 0x3a121244    ; 00a64: v_xor_b32_e32 v9, s68, v9
    dd 0xbf880f9f    ; 00a68: s_wait_alu depctr_va_vdst(0)
    dd 0xbe804ec1    ; 00a6c: s_barrier_signal -1
    dd 0xbf94ffff    ; 00a70: s_barrier_wait 0xffff
    dd 0xbf068124    ; 00a74: s_cmp_eq_u32 s36, 1
    dd 0xbfa20001    ; 00a78: s_cbranch_scc1 1
    dd 0xbfa00293    ; 00a7c: s_branch 659
    dd 0xdbfc0000, 0x70000006    ; 00a80: ds_load_b128 v[112:115], v6
    dd 0xbfcb0003    ; 00a88: s_wait_tensorcnt 0x3
    dd 0xdbfc0000, 0x7800000e    ; 00a8c: ds_load_b128 v[120:123], v14
    dd 0xdbfc0200, 0x7c00000e    ; 00a94: ds_load_b128 v[124:127], v14 offset:512
    dd 0xdbfc0400, 0x8000000e    ; 00a9c: ds_load_b128 v[128:131], v14 offset:1024
    dd 0xdbfc0600, 0x8400000e    ; 00aa4: ds_load_b128 v[132:135], v14 offset:1536
    dd 0xdbfc0000, 0x5000000a    ; 00aac: ds_load_b128 v[80:83], v10
    dd 0xdbfc0000, 0x5400000b    ; 00ab4: ds_load_b128 v[84:87], v11
    dd 0xdbfc0000, 0x5800000c    ; 00abc: ds_load_b128 v[88:91], v12
    dd 0xdbfc0000, 0x5c00000d    ; 00ac4: ds_load_b128 v[92:95], v13
    dd 0xbfc00000    ; 00acc: s_wait_loadcnt 0x0
    dd 0xd64400a8, 0x00e361b0    ; 00ad0: v_perm_b32 v168, v176, v176, s56
    dd 0xd64400a9, 0x00e363b1    ; 00ad8: v_perm_b32 v169, v177, v177, s56
    dd 0xd64400aa, 0x00e365b2    ; 00ae0: v_perm_b32 v170, v178, v178, s56
    dd 0xd64400ab, 0x00e367b3    ; 00ae8: v_perm_b32 v171, v179, v179, s56
    dd 0xd64400ac, 0x00e369b4    ; 00af0: v_perm_b32 v172, v180, v180, s56
    dd 0xd64400ad, 0x00e36bb5    ; 00af8: v_perm_b32 v173, v181, v181, s56
    dd 0xd64400ae, 0x00e36db6    ; 00b00: v_perm_b32 v174, v182, v182, s56
    dd 0xd64400af, 0x00e36fb7    ; 00b08: v_perm_b32 v175, v183, v183, s56
    dd 0xbf880f9f    ; 00b10: s_wait_alu depctr_va_vdst(0)
    dd 0xee05000e, 0x000000b0, 0x00010004    ; 00b14: global_load_b32 v176, v4, s[14:15] offset:256
    dd 0xee05000e, 0x000000b1, 0x000b0004    ; 00b20: global_load_b32 v177, v4, s[14:15] offset:2816
    dd 0xee05000e, 0x000000b2, 0x00018004    ; 00b2c: global_load_b32 v178, v4, s[14:15] offset:384
    dd 0xee05000e, 0x000000b3, 0x000b8004    ; 00b38: global_load_b32 v179, v4, s[14:15] offset:2944
    dd 0xee050012, 0x000000b4, 0x00010004    ; 00b44: global_load_b32 v180, v4, s[18:19] offset:256
    dd 0xee050012, 0x000000b5, 0x000b0004    ; 00b50: global_load_b32 v181, v4, s[18:19] offset:2816
    dd 0xee050012, 0x000000b6, 0x00018004    ; 00b5c: global_load_b32 v182, v4, s[18:19] offset:384
    dd 0xee050012, 0x000000b7, 0x000b8004    ; 00b68: global_load_b32 v183, v4, s[18:19] offset:2944
    dd 0xbfc60008    ; 00b74: s_wait_dscnt 0x8
    dd 0xd6440070, 0x00e2e170    ; 00b78: v_perm_b32 v112, v112, v112, s56
    dd 0xd6440071, 0x00e2e371    ; 00b80: v_perm_b32 v113, v113, v113, s56
    dd 0xd6440072, 0x00e2e572    ; 00b88: v_perm_b32 v114, v114, v114, s56
    dd 0xd6440073, 0x00e2e773    ; 00b90: v_perm_b32 v115, v115, v115, s56
    dd 0xbfc60000    ; 00b98: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00b9c: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00000800    ; 00ba0: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 00ba8: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00bac: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 00bb0: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00bb4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00bc0: v_nop
    dd 0xbf0d8025    ; 00bc4: s_bitcmp1_b32 s37, 0
    dd 0xbfa10006    ; 00bc8: s_cbranch_scc0 6
    dd 0xbfc50000    ; 00bcc: s_wait_xcnt 0x0
    dd 0x803e5a28    ; 00bd0: s_add_co_u32 s62, s40, s90
    dd 0x823f8029    ; 00bd4: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000001, 0x00000005    ; 00bd8: global_load_async_to_lds_b128 v1, v5, s[62:63]
    dd 0xcc350000, 0x02035170, 0xcc334010, 0x0442f150    ; 00be4: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[120:127], v[16:23], v112, v168 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035370, 0xcc334018, 0x04630150    ; 00bf4: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[128:135], v[24:31], v112, v169 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfcb0003    ; 00c04: s_wait_tensorcnt 0x3
    dd 0xdbfc0800, 0x8800000e    ; 00c08: ds_load_b128 v[136:139], v14 offset:2048
    dd 0xdbfc0a00, 0x8c00000e    ; 00c10: ds_load_b128 v[140:143], v14 offset:2560
    dd 0xdbfc0c00, 0x9000000e    ; 00c18: ds_load_b128 v[144:147], v14 offset:3072
    dd 0xdbfc0e00, 0x9400000e    ; 00c20: ds_load_b128 v[148:151], v14 offset:3584
    dd 0xbfcb0002    ; 00c28: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x9800000e    ; 00c2c: ds_load_b128 v[152:155], v14 offset:4096
    dd 0xdbfc1200, 0x9c00000e    ; 00c34: ds_load_b128 v[156:159], v14 offset:4608
    dd 0xdbfc1400, 0xa000000e    ; 00c3c: ds_load_b128 v[160:163], v14 offset:5120
    dd 0xdbfc1600, 0xa400000e    ; 00c44: ds_load_b128 v[164:167], v14 offset:5632
    dd 0xdbfc1000, 0x6000000a    ; 00c4c: ds_load_b128 v[96:99], v10 offset:4096
    dd 0xdbfc1000, 0x6400000b    ; 00c54: ds_load_b128 v[100:103], v11 offset:4096
    dd 0xdbfc1000, 0x6800000c    ; 00c5c: ds_load_b128 v[104:107], v12 offset:4096
    dd 0xdbfc1000, 0x6c00000d    ; 00c64: ds_load_b128 v[108:111], v13 offset:4096
    dd 0xbfc60008    ; 00c6c: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00000800    ; 00c70: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00c78: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 00c7c: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 00c84: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00c88: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 00c8c: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00c90: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00c9c: v_nop
    dd 0xbf0d8825    ; 00ca0: s_bitcmp1_b32 s37, 8
    dd 0xbfa10006    ; 00ca4: s_cbranch_scc0 6
    dd 0xbfc50000    ; 00ca8: s_wait_xcnt 0x0
    dd 0x803e6228    ; 00cac: s_add_co_u32 s62, s40, s98
    dd 0x823f8029    ; 00cb0: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000003, 0x00000005    ; 00cb4: global_load_async_to_lds_b128 v3, v5, s[62:63]
    dd 0xcc350000, 0x02035970, 0xcc334020, 0x04831150    ; 00cc0: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[136:143], v[32:39], v112, v172 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035b70, 0xcc334028, 0x04a32150    ; 00cd0: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[144:151], v[40:47], v112, v173 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 00ce0: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 00ce4: s_wait_tensorcnt 0x2
    dd 0xdbfc1800, 0x7800000e    ; 00ce8: ds_load_b128 v[120:123], v14 offset:6144
    dd 0xdbfc1a00, 0x7c00000e    ; 00cf0: ds_load_b128 v[124:127], v14 offset:6656
    dd 0xdbfc1c00, 0x8000000e    ; 00cf8: ds_load_b128 v[128:131], v14 offset:7168
    dd 0xdbfc1e00, 0x8400000e    ; 00d00: ds_load_b128 v[132:135], v14 offset:7680
    dd 0xbfc60004    ; 00d08: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001000    ; 00d0c: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00d14: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 00d18: s_mov_b32 s68, 0xc00
    dd 0x804e440c    ; 00d20: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00d24: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 00d28: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00d2c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d38: v_nop
    dd 0xbf0d8425    ; 00d3c: s_bitcmp1_b32 s37, 4
    dd 0xbfa10006    ; 00d40: s_cbranch_scc0 6
    dd 0xbfc50000    ; 00d44: s_wait_xcnt 0x0
    dd 0x803e5e28    ; 00d48: s_add_co_u32 s62, s40, s94
    dd 0x823f8029    ; 00d4c: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000002, 0x00000005    ; 00d50: global_load_async_to_lds_b128 v2, v5, s[62:63]
    dd 0xcc350000, 0x0a035171, 0xcc334010, 0x04433160    ; 00d5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[96:111], v[152:159], v[16:23], v113, v168 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035371, 0xcc334018, 0x04634160    ; 00d6c: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[96:111], v[160:167], v[24:31], v113, v169 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 00d7c: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 00d80: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x8800000e    ; 00d84: ds_load_b128 v[136:139], v14
    dd 0xdbfc0200, 0x8c00000e    ; 00d8c: ds_load_b128 v[140:143], v14 offset:512
    dd 0xdbfc0400, 0x9000000e    ; 00d94: ds_load_b128 v[144:147], v14 offset:1024
    dd 0xdbfc0600, 0x9400000e    ; 00d9c: ds_load_b128 v[148:151], v14 offset:1536
    dd 0xbf882f9f    ; 00da4: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2000, 0x5000000a    ; 00da8: ds_load_b128 v[80:83], v10 offset:8192
    dd 0xdbfc2000, 0x5400000b    ; 00db0: ds_load_b128 v[84:87], v11 offset:8192
    dd 0xdbfc2000, 0x5800000c    ; 00db8: ds_load_b128 v[88:91], v12 offset:8192
    dd 0xdbfc2000, 0x5c00000d    ; 00dc0: ds_load_b128 v[92:95], v13 offset:8192
    dd 0xbfc60008    ; 00dc8: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00001800    ; 00dcc: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00dd4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 00dd8: s_mov_b32 s68, 0xc00
    dd 0x804e4410    ; 00de0: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00de4: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 00de8: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00dec: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00df8: v_nop
    dd 0xbf0d8c25    ; 00dfc: s_bitcmp1_b32 s37, 12
    dd 0xbfa10006    ; 00e00: s_cbranch_scc0 6
    dd 0xbfc50000    ; 00e04: s_wait_xcnt 0x0
    dd 0x803e6628    ; 00e08: s_add_co_u32 s62, s40, s102
    dd 0x823f8029    ; 00e0c: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000009, 0x00000005    ; 00e10: global_load_async_to_lds_b128 v9, v5, s[62:63]
    dd 0xcc350000, 0x0a035971, 0xcc334020, 0x0482f160    ; 00e1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[96:111], v[120:127], v[32:39], v113, v172 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035b71, 0xcc334028, 0x04a30160    ; 00e2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[96:111], v[128:135], v[40:47], v113, v173 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 00e3c: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 00e40: s_wait_tensorcnt 0x2
    dd 0xdbfc0800, 0x9800000e    ; 00e44: ds_load_b128 v[152:155], v14 offset:2048
    dd 0xdbfc0a00, 0x9c00000e    ; 00e4c: ds_load_b128 v[156:159], v14 offset:2560
    dd 0xdbfc0c00, 0xa000000e    ; 00e54: ds_load_b128 v[160:163], v14 offset:3072
    dd 0xdbfc0e00, 0xa400000e    ; 00e5c: ds_load_b128 v[164:167], v14 offset:3584
    dd 0xbfc60004    ; 00e64: s_wait_dscnt 0x4
    dd 0xbecd0058    ; 00e68: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00001000    ; 00e6c: s_mov_b32 s68, 0x1000
    dd 0x804e440c    ; 00e74: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00e78: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 00e7c: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00e80: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00e8c: v_nop
    dd 0xcc350000, 0x02035572, 0xcc334010, 0x04431150    ; 00e90: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[136:143], v[16:23], v114, v170 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035772, 0xcc334018, 0x04632150    ; 00ea0: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[144:151], v[24:31], v114, v171 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 00eb0: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 00eb4: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x7800000e    ; 00eb8: ds_load_b128 v[120:123], v14 offset:4096
    dd 0xdbfc1200, 0x7c00000e    ; 00ec0: ds_load_b128 v[124:127], v14 offset:4608
    dd 0xdbfc1400, 0x8000000e    ; 00ec8: ds_load_b128 v[128:131], v14 offset:5120
    dd 0xdbfc1600, 0x8400000e    ; 00ed0: ds_load_b128 v[132:135], v14 offset:5632
    dd 0xbf882f9f    ; 00ed8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc3000, 0x6000000a    ; 00edc: ds_load_b128 v[96:99], v10 offset:12288
    dd 0xdbfc3000, 0x6400000b    ; 00ee4: ds_load_b128 v[100:103], v11 offset:12288
    dd 0xdbfc3000, 0x6800000c    ; 00eec: ds_load_b128 v[104:107], v12 offset:12288
    dd 0xdbfc3000, 0x6c00000d    ; 00ef4: ds_load_b128 v[108:111], v13 offset:12288
    dd 0xbfc60008    ; 00efc: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00000800    ; 00f00: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00f08: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001000    ; 00f0c: s_mov_b32 s68, 0x1000
    dd 0x804e4410    ; 00f14: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00f18: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 00f1c: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00f20: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00f2c: v_nop
    dd 0xcc350000, 0x02035d72, 0xcc334020, 0x04833150    ; 00f30: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[152:159], v[32:39], v114, v174 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035f72, 0xcc334028, 0x04a34150    ; 00f40: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[160:167], v[40:47], v114, v175 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 00f50: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 00f54: s_wait_tensorcnt 0x2
    dd 0xdbfc1800, 0x8800000e    ; 00f58: ds_load_b128 v[136:139], v14 offset:6144
    dd 0xdbfc1a00, 0x8c00000e    ; 00f60: ds_load_b128 v[140:143], v14 offset:6656
    dd 0xdbfc1c00, 0x9000000e    ; 00f68: ds_load_b128 v[144:147], v14 offset:7168
    dd 0xdbfc1e00, 0x9400000e    ; 00f70: ds_load_b128 v[148:151], v14 offset:7680
    dd 0xbfc60004    ; 00f78: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001000    ; 00f7c: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00f84: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001400    ; 00f88: s_mov_b32 s68, 0x1400
    dd 0x804e440c    ; 00f90: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00f94: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 00f98: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00f9c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00fa8: v_nop
    dd 0xcc350000, 0x0a035573, 0xcc334010, 0x0442f160    ; 00fac: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[96:111], v[120:127], v[16:23], v115, v170 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035773, 0xcc334018, 0x04630160    ; 00fbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[96:111], v[128:135], v[24:31], v115, v171 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 00fcc: s_wait_dscnt 0x0
    dd 0xbec400ff, 0x00001800    ; 00fd0: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00fd8: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001400    ; 00fdc: s_mov_b32 s68, 0x1400
    dd 0x804e4410    ; 00fe4: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00fe8: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 00fec: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00ff0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00ffc: v_nop
    dd 0xcc350000, 0x0a035d73, 0xcc334020, 0x04831160    ; 01000: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[96:111], v[136:143], v[32:39], v115, v174 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035f73, 0xcc334028, 0x04a32160    ; 01010: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[96:111], v[144:151], v[40:47], v115, v175 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 01020: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01024: s_wait_alu depctr_va_vdst(0)
    dd 0xbfca0000    ; 01028: s_wait_asynccnt 0x0
    dd 0xbe804ec1    ; 0102c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01030: s_barrier_wait 0xffff
    dd 0xbec400ff, 0x00000200    ; 01034: s_mov_b32 s68, 0x200
    dd 0x80284428    ; 0103c: s_add_co_u32 s40, s40, s68
    dd 0x82298029    ; 01040: s_add_co_ci_u32 s41, s41, 0
    dd 0xbec400ff, 0x00001000    ; 01044: s_mov_b32 s68, 0x1000
    dd 0x800c440c    ; 0104c: s_add_co_u32 s12, s12, s68
    dd 0x820d800d    ; 01050: s_add_co_ci_u32 s13, s13, 0
    dd 0x80104410    ; 01054: s_add_co_u32 s16, s16, s68
    dd 0x82118011    ; 01058: s_add_co_ci_u32 s17, s17, 0
    dd 0xbec400ff, 0x00000100    ; 0105c: s_mov_b32 s68, 0x100
    dd 0xbfc50000    ; 01064: s_wait_xcnt 0x0
    dd 0x800e440e    ; 01068: s_add_co_u32 s14, s14, s68
    dd 0x820f800f    ; 0106c: s_add_co_ci_u32 s15, s15, 0
    dd 0x80124412    ; 01070: s_add_co_u32 s18, s18, s68
    dd 0x82138013    ; 01074: s_add_co_ci_u32 s19, s19, 0
    dd 0x802a812a    ; 01078: s_add_co_u32 s42, s42, 1
    dd 0xbec400ff, 0x00004000    ; 0107c: s_mov_b32 s68, 0x4000
    dd 0x3a141444    ; 01084: v_xor_b32_e32 v10, s68, v10
    dd 0x3a161644    ; 01088: v_xor_b32_e32 v11, s68, v11
    dd 0x3a181844    ; 0108c: v_xor_b32_e32 v12, s68, v12
    dd 0x3a1a1a44    ; 01090: v_xor_b32_e32 v13, s68, v13
    dd 0x3a020244    ; 01094: v_xor_b32_e32 v1, s68, v1
    dd 0x3a040444    ; 01098: v_xor_b32_e32 v2, s68, v2
    dd 0x3a060644    ; 0109c: v_xor_b32_e32 v3, s68, v3
    dd 0x3a121244    ; 010a0: v_xor_b32_e32 v9, s68, v9
    dd 0xbec400ff, 0x00000200    ; 010a4: s_mov_b32 s68, 0x200
    dd 0x4a0c0c44    ; 010ac: v_add_nc_u32_e32 v6, s68, v6
    dd 0xbf880f9f    ; 010b0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a892a    ; 010b4: s_cmp_lt_u32 s42, 9
    dd 0xbfa2fe71    ; 010b8: s_cbranch_scc1 65137
    dd 0xdbfc0000, 0x70000006    ; 010bc: ds_load_b128 v[112:115], v6
    dd 0xbfcb0003    ; 010c4: s_wait_tensorcnt 0x3
    dd 0xdbfc0000, 0x7800000e    ; 010c8: ds_load_b128 v[120:123], v14
    dd 0xdbfc0200, 0x7c00000e    ; 010d0: ds_load_b128 v[124:127], v14 offset:512
    dd 0xdbfc0400, 0x8000000e    ; 010d8: ds_load_b128 v[128:131], v14 offset:1024
    dd 0xdbfc0600, 0x8400000e    ; 010e0: ds_load_b128 v[132:135], v14 offset:1536
    dd 0xdbfc0000, 0x5000000a    ; 010e8: ds_load_b128 v[80:83], v10
    dd 0xdbfc0000, 0x5400000b    ; 010f0: ds_load_b128 v[84:87], v11
    dd 0xdbfc0000, 0x5800000c    ; 010f8: ds_load_b128 v[88:91], v12
    dd 0xdbfc0000, 0x5c00000d    ; 01100: ds_load_b128 v[92:95], v13
    dd 0xbfc00000    ; 01108: s_wait_loadcnt 0x0
    dd 0xd64400a8, 0x00e361b0    ; 0110c: v_perm_b32 v168, v176, v176, s56
    dd 0xd64400a9, 0x00e363b1    ; 01114: v_perm_b32 v169, v177, v177, s56
    dd 0xd64400aa, 0x00e365b2    ; 0111c: v_perm_b32 v170, v178, v178, s56
    dd 0xd64400ab, 0x00e367b3    ; 01124: v_perm_b32 v171, v179, v179, s56
    dd 0xd64400ac, 0x00e369b4    ; 0112c: v_perm_b32 v172, v180, v180, s56
    dd 0xd64400ad, 0x00e36bb5    ; 01134: v_perm_b32 v173, v181, v181, s56
    dd 0xd64400ae, 0x00e36db6    ; 0113c: v_perm_b32 v174, v182, v182, s56
    dd 0xd64400af, 0x00e36fb7    ; 01144: v_perm_b32 v175, v183, v183, s56
    dd 0xbfc60008    ; 0114c: s_wait_dscnt 0x8
    dd 0xd6440070, 0x00e2e170    ; 01150: v_perm_b32 v112, v112, v112, s56
    dd 0xd6440071, 0x00e2e371    ; 01158: v_perm_b32 v113, v113, v113, s56
    dd 0xd6440072, 0x00e2e572    ; 01160: v_perm_b32 v114, v114, v114, s56
    dd 0xd6440073, 0x00e2e773    ; 01168: v_perm_b32 v115, v115, v115, s56
    dd 0xbfc60000    ; 01170: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 01174: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00000800    ; 01178: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 01180: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01184: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 01188: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0118c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01198: v_nop
    dd 0xcc350000, 0x02035170, 0xcc334010, 0x0442f150    ; 0119c: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[120:127], v[16:23], v112, v168 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035370, 0xcc334018, 0x04630150    ; 011ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[128:135], v[24:31], v112, v169 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfcb0003    ; 011bc: s_wait_tensorcnt 0x3
    dd 0xdbfc0800, 0x8800000e    ; 011c0: ds_load_b128 v[136:139], v14 offset:2048
    dd 0xdbfc0a00, 0x8c00000e    ; 011c8: ds_load_b128 v[140:143], v14 offset:2560
    dd 0xdbfc0c00, 0x9000000e    ; 011d0: ds_load_b128 v[144:147], v14 offset:3072
    dd 0xdbfc0e00, 0x9400000e    ; 011d8: ds_load_b128 v[148:151], v14 offset:3584
    dd 0xbfcb0002    ; 011e0: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x9800000e    ; 011e4: ds_load_b128 v[152:155], v14 offset:4096
    dd 0xdbfc1200, 0x9c00000e    ; 011ec: ds_load_b128 v[156:159], v14 offset:4608
    dd 0xdbfc1400, 0xa000000e    ; 011f4: ds_load_b128 v[160:163], v14 offset:5120
    dd 0xdbfc1600, 0xa400000e    ; 011fc: ds_load_b128 v[164:167], v14 offset:5632
    dd 0xdbfc1000, 0x6000000a    ; 01204: ds_load_b128 v[96:99], v10 offset:4096
    dd 0xdbfc1000, 0x6400000b    ; 0120c: ds_load_b128 v[100:103], v11 offset:4096
    dd 0xdbfc1000, 0x6800000c    ; 01214: ds_load_b128 v[104:107], v12 offset:4096
    dd 0xdbfc1000, 0x6c00000d    ; 0121c: ds_load_b128 v[108:111], v13 offset:4096
    dd 0xbfc60008    ; 01224: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00000800    ; 01228: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 01230: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 01234: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 0123c: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01240: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01244: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01248: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01254: v_nop
    dd 0xcc350000, 0x02035970, 0xcc334020, 0x04831150    ; 01258: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[136:143], v[32:39], v112, v172 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035b70, 0xcc334028, 0x04a32150    ; 01268: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[144:151], v[40:47], v112, v173 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01278: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 0127c: s_wait_tensorcnt 0x2
    dd 0xdbfc1800, 0x7800000e    ; 01280: ds_load_b128 v[120:123], v14 offset:6144
    dd 0xdbfc1a00, 0x7c00000e    ; 01288: ds_load_b128 v[124:127], v14 offset:6656
    dd 0xdbfc1c00, 0x8000000e    ; 01290: ds_load_b128 v[128:131], v14 offset:7168
    dd 0xdbfc1e00, 0x8400000e    ; 01298: ds_load_b128 v[132:135], v14 offset:7680
    dd 0xbfc60004    ; 012a0: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001000    ; 012a4: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 012ac: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 012b0: s_mov_b32 s68, 0xc00
    dd 0x804e440c    ; 012b8: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 012bc: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 012c0: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 012c4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 012d0: v_nop
    dd 0xcc350000, 0x0a035171, 0xcc334010, 0x04433160    ; 012d4: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[96:111], v[152:159], v[16:23], v113, v168 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035371, 0xcc334018, 0x04634160    ; 012e4: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[96:111], v[160:167], v[24:31], v113, v169 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 012f4: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 012f8: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x8800000e    ; 012fc: ds_load_b128 v[136:139], v14
    dd 0xdbfc0200, 0x8c00000e    ; 01304: ds_load_b128 v[140:143], v14 offset:512
    dd 0xdbfc0400, 0x9000000e    ; 0130c: ds_load_b128 v[144:147], v14 offset:1024
    dd 0xdbfc0600, 0x9400000e    ; 01314: ds_load_b128 v[148:151], v14 offset:1536
    dd 0xbf882f9f    ; 0131c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2000, 0x5000000a    ; 01320: ds_load_b128 v[80:83], v10 offset:8192
    dd 0xdbfc2000, 0x5400000b    ; 01328: ds_load_b128 v[84:87], v11 offset:8192
    dd 0xdbfc2000, 0x5800000c    ; 01330: ds_load_b128 v[88:91], v12 offset:8192
    dd 0xdbfc2000, 0x5c00000d    ; 01338: ds_load_b128 v[92:95], v13 offset:8192
    dd 0xbfc60008    ; 01340: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00001800    ; 01344: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 0134c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 01350: s_mov_b32 s68, 0xc00
    dd 0x804e4410    ; 01358: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 0135c: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01360: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01364: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01370: v_nop
    dd 0xcc350000, 0x0a035971, 0xcc334020, 0x0482f160    ; 01374: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[96:111], v[120:127], v[32:39], v113, v172 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035b71, 0xcc334028, 0x04a30160    ; 01384: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[96:111], v[128:135], v[40:47], v113, v173 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 01394: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 01398: s_wait_tensorcnt 0x2
    dd 0xdbfc0800, 0x9800000e    ; 0139c: ds_load_b128 v[152:155], v14 offset:2048
    dd 0xdbfc0a00, 0x9c00000e    ; 013a4: ds_load_b128 v[156:159], v14 offset:2560
    dd 0xdbfc0c00, 0xa000000e    ; 013ac: ds_load_b128 v[160:163], v14 offset:3072
    dd 0xdbfc0e00, 0xa400000e    ; 013b4: ds_load_b128 v[164:167], v14 offset:3584
    dd 0xbfc60004    ; 013bc: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02035572, 0xcc334010, 0x04431150    ; 013c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[136:143], v[16:23], v114, v170 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035772, 0xcc334018, 0x04632150    ; 013d0: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[144:151], v[24:31], v114, v171 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 013e0: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0001    ; 013e4: s_wait_tensorcnt 0x1
    dd 0xdbfc1000, 0x7800000e    ; 013e8: ds_load_b128 v[120:123], v14 offset:4096
    dd 0xdbfc1200, 0x7c00000e    ; 013f0: ds_load_b128 v[124:127], v14 offset:4608
    dd 0xdbfc1400, 0x8000000e    ; 013f8: ds_load_b128 v[128:131], v14 offset:5120
    dd 0xdbfc1600, 0x8400000e    ; 01400: ds_load_b128 v[132:135], v14 offset:5632
    dd 0xbf882f9f    ; 01408: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc3000, 0x6000000a    ; 0140c: ds_load_b128 v[96:99], v10 offset:12288
    dd 0xdbfc3000, 0x6400000b    ; 01414: ds_load_b128 v[100:103], v11 offset:12288
    dd 0xdbfc3000, 0x6800000c    ; 0141c: ds_load_b128 v[104:107], v12 offset:12288
    dd 0xdbfc3000, 0x6c00000d    ; 01424: ds_load_b128 v[108:111], v13 offset:12288
    dd 0xbfc60008    ; 0142c: s_wait_dscnt 0x8
    dd 0xcc350000, 0x02035d72, 0xcc334020, 0x04833150    ; 01430: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[152:159], v[32:39], v114, v174 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035f72, 0xcc334028, 0x04a34150    ; 01440: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[160:167], v[40:47], v114, v175 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01450: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0000    ; 01454: s_wait_tensorcnt 0x0
    dd 0xdbfc1800, 0x8800000e    ; 01458: ds_load_b128 v[136:139], v14 offset:6144
    dd 0xdbfc1a00, 0x8c00000e    ; 01460: ds_load_b128 v[140:143], v14 offset:6656
    dd 0xdbfc1c00, 0x9000000e    ; 01468: ds_load_b128 v[144:147], v14 offset:7168
    dd 0xdbfc1e00, 0x9400000e    ; 01470: ds_load_b128 v[148:151], v14 offset:7680
    dd 0xbfc60004    ; 01478: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0a035573, 0xcc334010, 0x0442f160    ; 0147c: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[96:111], v[120:127], v[16:23], v115, v170 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035773, 0xcc334018, 0x04630160    ; 0148c: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[96:111], v[128:135], v[24:31], v115, v171 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 0149c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0a035d73, 0xcc334020, 0x04831160    ; 014a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[96:111], v[136:143], v[32:39], v115, v174 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035f73, 0xcc334028, 0x04a32160    ; 014b0: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[96:111], v[144:151], v[40:47], v115, v175 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 014c0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 014c4: s_wait_alu depctr_va_vdst(0)
    dd 0xbfa003a6    ; 014c8: s_branch 934
    dd 0xdbfc0000, 0x70000006    ; 014cc: ds_load_b128 v[112:115], v6
    dd 0xdbfc0100, 0x74000006    ; 014d4: ds_load_b128 v[116:119], v6 offset:256
    dd 0xbfcb0003    ; 014dc: s_wait_tensorcnt 0x3
    dd 0xdbfc0000, 0x7800000e    ; 014e0: ds_load_b128 v[120:123], v14
    dd 0xdbfc0200, 0x7c00000e    ; 014e8: ds_load_b128 v[124:127], v14 offset:512
    dd 0xdbfc0400, 0x8000000e    ; 014f0: ds_load_b128 v[128:131], v14 offset:1024
    dd 0xdbfc0600, 0x8400000e    ; 014f8: ds_load_b128 v[132:135], v14 offset:1536
    dd 0xdbfc0000, 0x5000000a    ; 01500: ds_load_b128 v[80:83], v10
    dd 0xdbfc0000, 0x5400000b    ; 01508: ds_load_b128 v[84:87], v11
    dd 0xdbfc0000, 0x5800000c    ; 01510: ds_load_b128 v[88:91], v12
    dd 0xdbfc0000, 0x5c00000d    ; 01518: ds_load_b128 v[92:95], v13
    dd 0xbfc00000    ; 01520: s_wait_loadcnt 0x0
    dd 0xd64400a8, 0x00e361b0    ; 01524: v_perm_b32 v168, v176, v176, s56
    dd 0xd64400a9, 0x00e363b1    ; 0152c: v_perm_b32 v169, v177, v177, s56
    dd 0xd64400aa, 0x00e365b2    ; 01534: v_perm_b32 v170, v178, v178, s56
    dd 0xd64400ab, 0x00e367b3    ; 0153c: v_perm_b32 v171, v179, v179, s56
    dd 0xd64400ac, 0x00e369b4    ; 01544: v_perm_b32 v172, v180, v180, s56
    dd 0xd64400ad, 0x00e36bb5    ; 0154c: v_perm_b32 v173, v181, v181, s56
    dd 0xd64400ae, 0x00e36db6    ; 01554: v_perm_b32 v174, v182, v182, s56
    dd 0xd64400af, 0x00e36fb7    ; 0155c: v_perm_b32 v175, v183, v183, s56
    dd 0xbf880f9f    ; 01564: s_wait_alu depctr_va_vdst(0)
    dd 0xee05000e, 0x000000b0, 0x00010004    ; 01568: global_load_b32 v176, v4, s[14:15] offset:256
    dd 0xee05000e, 0x000000b1, 0x000b0004    ; 01574: global_load_b32 v177, v4, s[14:15] offset:2816
    dd 0xee05000e, 0x000000b2, 0x00018004    ; 01580: global_load_b32 v178, v4, s[14:15] offset:384
    dd 0xee05000e, 0x000000b3, 0x000b8004    ; 0158c: global_load_b32 v179, v4, s[14:15] offset:2944
    dd 0xee050012, 0x000000b4, 0x00010004    ; 01598: global_load_b32 v180, v4, s[18:19] offset:256
    dd 0xee050012, 0x000000b5, 0x000b0004    ; 015a4: global_load_b32 v181, v4, s[18:19] offset:2816
    dd 0xee050012, 0x000000b6, 0x00018004    ; 015b0: global_load_b32 v182, v4, s[18:19] offset:384
    dd 0xee050012, 0x000000b7, 0x000b8004    ; 015bc: global_load_b32 v183, v4, s[18:19] offset:2944
    dd 0xbfc60008    ; 015c8: s_wait_dscnt 0x8
    dd 0xd6440070, 0x00e2e170    ; 015cc: v_perm_b32 v112, v112, v112, s56
    dd 0xd6440071, 0x00e2e371    ; 015d4: v_perm_b32 v113, v113, v113, s56
    dd 0xd6440072, 0x00e2e572    ; 015dc: v_perm_b32 v114, v114, v114, s56
    dd 0xd6440073, 0x00e2e773    ; 015e4: v_perm_b32 v115, v115, v115, s56
    dd 0xd6440074, 0x00e2e974    ; 015ec: v_perm_b32 v116, v116, v116, s56
    dd 0xd6440075, 0x00e2eb75    ; 015f4: v_perm_b32 v117, v117, v117, s56
    dd 0xd6440076, 0x00e2ed76    ; 015fc: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 01604: v_perm_b32 v119, v119, v119, s56
    dd 0xbfc60000    ; 0160c: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 01610: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00000800    ; 01614: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 0161c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01620: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 01624: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01628: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01634: v_nop
    dd 0xbf0d8025    ; 01638: s_bitcmp1_b32 s37, 0
    dd 0xbfa10006    ; 0163c: s_cbranch_scc0 6
    dd 0xbfc50000    ; 01640: s_wait_xcnt 0x0
    dd 0x803e5a28    ; 01644: s_add_co_u32 s62, s40, s90
    dd 0x823f8029    ; 01648: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000001, 0x00000005    ; 0164c: global_load_async_to_lds_b128 v1, v5, s[62:63]
    dd 0xcc350000, 0x02035170, 0xcc334010, 0x0442f150    ; 01658: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[120:127], v[16:23], v112, v168 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035370, 0xcc334018, 0x04630150    ; 01668: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[128:135], v[24:31], v112, v169 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfcb0003    ; 01678: s_wait_tensorcnt 0x3
    dd 0xdbfc0800, 0x8800000e    ; 0167c: ds_load_b128 v[136:139], v14 offset:2048
    dd 0xdbfc0a00, 0x8c00000e    ; 01684: ds_load_b128 v[140:143], v14 offset:2560
    dd 0xdbfc0c00, 0x9000000e    ; 0168c: ds_load_b128 v[144:147], v14 offset:3072
    dd 0xdbfc0e00, 0x9400000e    ; 01694: ds_load_b128 v[148:151], v14 offset:3584
    dd 0xdbfc0800, 0x6000000a    ; 0169c: ds_load_b128 v[96:99], v10 offset:2048
    dd 0xdbfc0800, 0x6400000b    ; 016a4: ds_load_b128 v[100:103], v11 offset:2048
    dd 0xdbfc0800, 0x6800000c    ; 016ac: ds_load_b128 v[104:107], v12 offset:2048
    dd 0xdbfc0800, 0x6c00000d    ; 016b4: ds_load_b128 v[108:111], v13 offset:2048
    dd 0xbfcb0002    ; 016bc: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x9800000e    ; 016c0: ds_load_b128 v[152:155], v14 offset:4096
    dd 0xdbfc1200, 0x9c00000e    ; 016c8: ds_load_b128 v[156:159], v14 offset:4608
    dd 0xdbfc1400, 0xa000000e    ; 016d0: ds_load_b128 v[160:163], v14 offset:5120
    dd 0xdbfc1600, 0xa400000e    ; 016d8: ds_load_b128 v[164:167], v14 offset:5632
    dd 0xbfc60008    ; 016e0: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00000800    ; 016e4: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 016ec: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 016f0: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 016f8: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 016fc: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01700: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01704: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01710: v_nop
    dd 0xbf0d8825    ; 01714: s_bitcmp1_b32 s37, 8
    dd 0xbfa10006    ; 01718: s_cbranch_scc0 6
    dd 0xbfc50000    ; 0171c: s_wait_xcnt 0x0
    dd 0x803e6228    ; 01720: s_add_co_u32 s62, s40, s98
    dd 0x823f8029    ; 01724: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000003, 0x00000005    ; 01728: global_load_async_to_lds_b128 v3, v5, s[62:63]
    dd 0xcc350000, 0x02035970, 0xcc334020, 0x04831150    ; 01734: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[136:143], v[32:39], v112, v172 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035b70, 0xcc334028, 0x04a32150    ; 01744: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[144:151], v[40:47], v112, v173 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60004    ; 01754: s_wait_dscnt 0x4
    dd 0xbf0d8425    ; 01758: s_bitcmp1_b32 s37, 4
    dd 0xbfa10006    ; 0175c: s_cbranch_scc0 6
    dd 0xbfc50000    ; 01760: s_wait_xcnt 0x0
    dd 0x803e5e28    ; 01764: s_add_co_u32 s62, s40, s94
    dd 0x823f8029    ; 01768: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000002, 0x00000005    ; 0176c: global_load_async_to_lds_b128 v2, v5, s[62:63]
    dd 0xcc350000, 0x02035174, 0xcc334030, 0x04c2f160    ; 01778: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[120:127], v[48:55], v116, v168 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035374, 0xcc334038, 0x04e30160    ; 01788: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[128:135], v[56:63], v116, v169 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01798: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1000, 0x5000000a    ; 0179c: ds_load_b128 v[80:83], v10 offset:4096
    dd 0xdbfc1000, 0x5400000b    ; 017a4: ds_load_b128 v[84:87], v11 offset:4096
    dd 0xdbfc1000, 0x5800000c    ; 017ac: ds_load_b128 v[88:91], v12 offset:4096
    dd 0xdbfc1000, 0x5c00000d    ; 017b4: ds_load_b128 v[92:95], v13 offset:4096
    dd 0xbf0d8c25    ; 017bc: s_bitcmp1_b32 s37, 12
    dd 0xbfa10006    ; 017c0: s_cbranch_scc0 6
    dd 0xbfc50000    ; 017c4: s_wait_xcnt 0x0
    dd 0x803e6628    ; 017c8: s_add_co_u32 s62, s40, s102
    dd 0x823f8029    ; 017cc: s_add_co_ci_u32 s63, s41, 0
    dd 0xee18803e, 0x00000009, 0x00000005    ; 017d0: global_load_async_to_lds_b128 v9, v5, s[62:63]
    dd 0xcc350000, 0x02035974, 0xcc334040, 0x05031160    ; 017dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[136:143], v[64:71], v116, v172 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035b74, 0xcc334048, 0x05232160    ; 017ec: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[144:151], v[72:79], v116, v173 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 017fc: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 01800: s_wait_tensorcnt 0x2
    dd 0xdbfc1800, 0x7800000e    ; 01804: ds_load_b128 v[120:123], v14 offset:6144
    dd 0xdbfc1a00, 0x7c00000e    ; 0180c: ds_load_b128 v[124:127], v14 offset:6656
    dd 0xdbfc1c00, 0x8000000e    ; 01814: ds_load_b128 v[128:131], v14 offset:7168
    dd 0xdbfc1e00, 0x8400000e    ; 0181c: ds_load_b128 v[132:135], v14 offset:7680
    dd 0xbfc60004    ; 01824: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001000    ; 01828: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 01830: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 01834: s_mov_b32 s68, 0xc00
    dd 0x804e440c    ; 0183c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01840: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 01844: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01848: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01854: v_nop
    dd 0xbf0d8125    ; 01858: s_bitcmp1_b32 s37, 1
    dd 0xbfa1000a    ; 0185c: s_cbranch_scc0 10
    dd 0xbfc50000    ; 01860: s_wait_xcnt 0x0
    dd 0x803e5b28    ; 01864: s_add_co_u32 s62, s40, s91
    dd 0x823f8029    ; 01868: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 0186c: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 01874: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 01878: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000001, 0x00080005    ; 0187c: global_load_async_to_lds_b128 v1, v5, s[62:63] offset:2048
    dd 0xcc350000, 0x0a035171, 0xcc334010, 0x04433150    ; 01888: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[152:159], v[16:23], v113, v168 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035371, 0xcc334018, 0x04634150    ; 01898: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[160:167], v[24:31], v113, v169 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 018a8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1800, 0x6000000a    ; 018ac: ds_load_b128 v[96:99], v10 offset:6144
    dd 0xdbfc1800, 0x6400000b    ; 018b4: ds_load_b128 v[100:103], v11 offset:6144
    dd 0xdbfc1800, 0x6800000c    ; 018bc: ds_load_b128 v[104:107], v12 offset:6144
    dd 0xdbfc1800, 0x6c00000d    ; 018c4: ds_load_b128 v[108:111], v13 offset:6144
    dd 0xbf882f9f    ; 018cc: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 018d0: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x8800000e    ; 018d4: ds_load_b128 v[136:139], v14
    dd 0xdbfc0200, 0x8c00000e    ; 018dc: ds_load_b128 v[140:143], v14 offset:512
    dd 0xdbfc0400, 0x9000000e    ; 018e4: ds_load_b128 v[144:147], v14 offset:1024
    dd 0xdbfc0600, 0x9400000e    ; 018ec: ds_load_b128 v[148:151], v14 offset:1536
    dd 0xbfc60008    ; 018f4: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00001800    ; 018f8: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 01900: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 01904: s_mov_b32 s68, 0xc00
    dd 0x804e4410    ; 0190c: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01910: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01914: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01918: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01924: v_nop
    dd 0xbf0d8925    ; 01928: s_bitcmp1_b32 s37, 9
    dd 0xbfa1000a    ; 0192c: s_cbranch_scc0 10
    dd 0xbfc50000    ; 01930: s_wait_xcnt 0x0
    dd 0x803e6328    ; 01934: s_add_co_u32 s62, s40, s99
    dd 0x823f8029    ; 01938: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 0193c: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 01944: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 01948: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000003, 0x00080005    ; 0194c: global_load_async_to_lds_b128 v3, v5, s[62:63] offset:2048
    dd 0xcc350000, 0x0a035971, 0xcc334020, 0x0482f150    ; 01958: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[120:127], v[32:39], v113, v172 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035b71, 0xcc334028, 0x04a30150    ; 01968: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[128:135], v[40:47], v113, v173 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60004    ; 01978: s_wait_dscnt 0x4
    dd 0xbf0d8525    ; 0197c: s_bitcmp1_b32 s37, 5
    dd 0xbfa1000a    ; 01980: s_cbranch_scc0 10
    dd 0xbfc50000    ; 01984: s_wait_xcnt 0x0
    dd 0x803e5f28    ; 01988: s_add_co_u32 s62, s40, s95
    dd 0x823f8029    ; 0198c: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 01990: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 01998: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 0199c: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000002, 0x00080005    ; 019a0: global_load_async_to_lds_b128 v2, v5, s[62:63] offset:2048
    dd 0xcc350000, 0x0a035175, 0xcc334030, 0x04c33160    ; 019ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[152:159], v[48:55], v117, v168 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035375, 0xcc334038, 0x04e34160    ; 019bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[160:167], v[56:63], v117, v169 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 019cc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2000, 0x5000000a    ; 019d0: ds_load_b128 v[80:83], v10 offset:8192
    dd 0xdbfc2000, 0x5400000b    ; 019d8: ds_load_b128 v[84:87], v11 offset:8192
    dd 0xdbfc2000, 0x5800000c    ; 019e0: ds_load_b128 v[88:91], v12 offset:8192
    dd 0xdbfc2000, 0x5c00000d    ; 019e8: ds_load_b128 v[92:95], v13 offset:8192
    dd 0xbf0d8d25    ; 019f0: s_bitcmp1_b32 s37, 13
    dd 0xbfa1000a    ; 019f4: s_cbranch_scc0 10
    dd 0xbfc50000    ; 019f8: s_wait_xcnt 0x0
    dd 0x803e6728    ; 019fc: s_add_co_u32 s62, s40, s103
    dd 0x823f8029    ; 01a00: s_add_co_ci_u32 s63, s41, 0
    dd 0xbec400ff, 0xfffff800    ; 01a04: s_mov_b32 s68, 0xfffff800
    dd 0x803e443e    ; 01a0c: s_add_co_u32 s62, s62, s68
    dd 0x823fc13f    ; 01a10: s_add_co_ci_u32 s63, s63, -1
    dd 0xee18803e, 0x00000009, 0x00080005    ; 01a14: global_load_async_to_lds_b128 v9, v5, s[62:63] offset:2048
    dd 0xcc350000, 0x0a035975, 0xcc334040, 0x0502f160    ; 01a20: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[120:127], v[64:71], v117, v172 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035b75, 0xcc334048, 0x05230160    ; 01a30: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[128:135], v[72:79], v117, v173 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 01a40: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 01a44: s_wait_tensorcnt 0x2
    dd 0xdbfc0800, 0x9800000e    ; 01a48: ds_load_b128 v[152:155], v14 offset:2048
    dd 0xdbfc0a00, 0x9c00000e    ; 01a50: ds_load_b128 v[156:159], v14 offset:2560
    dd 0xdbfc0c00, 0xa000000e    ; 01a58: ds_load_b128 v[160:163], v14 offset:3072
    dd 0xdbfc0e00, 0xa400000e    ; 01a60: ds_load_b128 v[164:167], v14 offset:3584
    dd 0xbfc60004    ; 01a68: s_wait_dscnt 0x4
    dd 0xbecd0058    ; 01a6c: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00001000    ; 01a70: s_mov_b32 s68, 0x1000
    dd 0x804e440c    ; 01a78: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01a7c: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 01a80: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01a84: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01a90: v_nop
    dd 0xcc350000, 0x02035572, 0xcc334010, 0x04431150    ; 01a94: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[136:143], v[16:23], v114, v170 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035772, 0xcc334018, 0x04632150    ; 01aa4: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[144:151], v[24:31], v114, v171 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01ab4: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2800, 0x6000000a    ; 01ab8: ds_load_b128 v[96:99], v10 offset:10240
    dd 0xdbfc2800, 0x6400000b    ; 01ac0: ds_load_b128 v[100:103], v11 offset:10240
    dd 0xdbfc2800, 0x6800000c    ; 01ac8: ds_load_b128 v[104:107], v12 offset:10240
    dd 0xdbfc2800, 0x6c00000d    ; 01ad0: ds_load_b128 v[108:111], v13 offset:10240
    dd 0xbf882f9f    ; 01ad8: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 01adc: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x7800000e    ; 01ae0: ds_load_b128 v[120:123], v14 offset:4096
    dd 0xdbfc1200, 0x7c00000e    ; 01ae8: ds_load_b128 v[124:127], v14 offset:4608
    dd 0xdbfc1400, 0x8000000e    ; 01af0: ds_load_b128 v[128:131], v14 offset:5120
    dd 0xdbfc1600, 0x8400000e    ; 01af8: ds_load_b128 v[132:135], v14 offset:5632
    dd 0xbfc60008    ; 01b00: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00000800    ; 01b04: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 01b0c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001000    ; 01b10: s_mov_b32 s68, 0x1000
    dd 0x804e4410    ; 01b18: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01b1c: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01b20: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01b24: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01b30: v_nop
    dd 0xcc350000, 0x02035d72, 0xcc334020, 0x04833150    ; 01b34: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[152:159], v[32:39], v114, v174 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035f72, 0xcc334028, 0x04a34150    ; 01b44: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[160:167], v[40:47], v114, v175 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60004    ; 01b54: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02035576, 0xcc334030, 0x04c31160    ; 01b58: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[136:143], v[48:55], v118, v170 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035776, 0xcc334038, 0x04e32160    ; 01b68: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[144:151], v[56:63], v118, v171 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01b78: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc3000, 0x5000000a    ; 01b7c: ds_load_b128 v[80:83], v10 offset:12288
    dd 0xdbfc3000, 0x5400000b    ; 01b84: ds_load_b128 v[84:87], v11 offset:12288
    dd 0xdbfc3000, 0x5800000c    ; 01b8c: ds_load_b128 v[88:91], v12 offset:12288
    dd 0xdbfc3000, 0x5c00000d    ; 01b94: ds_load_b128 v[92:95], v13 offset:12288
    dd 0xcc350000, 0x02035d76, 0xcc334040, 0x05033160    ; 01b9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[152:159], v[64:71], v118, v174 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035f76, 0xcc334048, 0x05234160    ; 01bac: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[160:167], v[72:79], v118, v175 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01bbc: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 01bc0: s_wait_tensorcnt 0x2
    dd 0xdbfc1800, 0x8800000e    ; 01bc4: ds_load_b128 v[136:139], v14 offset:6144
    dd 0xdbfc1a00, 0x8c00000e    ; 01bcc: ds_load_b128 v[140:143], v14 offset:6656
    dd 0xdbfc1c00, 0x9000000e    ; 01bd4: ds_load_b128 v[144:147], v14 offset:7168
    dd 0xdbfc1e00, 0x9400000e    ; 01bdc: ds_load_b128 v[148:151], v14 offset:7680
    dd 0xbfc60004    ; 01be4: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001000    ; 01be8: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 01bf0: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001400    ; 01bf4: s_mov_b32 s68, 0x1400
    dd 0x804e440c    ; 01bfc: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01c00: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 01c04: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01c08: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01c14: v_nop
    dd 0xcc350000, 0x0a035573, 0xcc334010, 0x0442f150    ; 01c18: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[120:127], v[16:23], v115, v170 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035773, 0xcc334018, 0x04630150    ; 01c28: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[128:135], v[24:31], v115, v171 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 01c38: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc3800, 0x6000000a    ; 01c3c: ds_load_b128 v[96:99], v10 offset:14336
    dd 0xdbfc3800, 0x6400000b    ; 01c44: ds_load_b128 v[100:103], v11 offset:14336
    dd 0xdbfc3800, 0x6800000c    ; 01c4c: ds_load_b128 v[104:107], v12 offset:14336
    dd 0xdbfc3800, 0x6c00000d    ; 01c54: ds_load_b128 v[108:111], v13 offset:14336
    dd 0xbfc60004    ; 01c5c: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001800    ; 01c60: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 01c68: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001400    ; 01c6c: s_mov_b32 s68, 0x1400
    dd 0x804e4410    ; 01c74: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01c78: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01c7c: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01c80: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01c8c: v_nop
    dd 0xcc350000, 0x0a035d73, 0xcc334020, 0x04831150    ; 01c90: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[136:143], v[32:39], v115, v174 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035f73, 0xcc334028, 0x04a32150    ; 01ca0: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[144:151], v[40:47], v115, v175 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 01cb0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0a035577, 0xcc334030, 0x04c2f160    ; 01cb4: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[120:127], v[48:55], v119, v170 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035777, 0xcc334038, 0x04e30160    ; 01cc4: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[128:135], v[56:63], v119, v171 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035d77, 0xcc334040, 0x05031160    ; 01cd4: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[136:143], v[64:71], v119, v174 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035f77, 0xcc334048, 0x05232160    ; 01ce4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[144:151], v[72:79], v119, v175 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 01cf4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01cf8: s_wait_alu depctr_va_vdst(0)
    dd 0xbfca0000    ; 01cfc: s_wait_asynccnt 0x0
    dd 0xbe804ec1    ; 01d00: s_barrier_signal -1
    dd 0xbf94ffff    ; 01d04: s_barrier_wait 0xffff
    dd 0xbec400ff, 0x00000200    ; 01d08: s_mov_b32 s68, 0x200
    dd 0x80284428    ; 01d10: s_add_co_u32 s40, s40, s68
    dd 0x82298029    ; 01d14: s_add_co_ci_u32 s41, s41, 0
    dd 0xbec400ff, 0x00001000    ; 01d18: s_mov_b32 s68, 0x1000
    dd 0x800c440c    ; 01d20: s_add_co_u32 s12, s12, s68
    dd 0x820d800d    ; 01d24: s_add_co_ci_u32 s13, s13, 0
    dd 0x80104410    ; 01d28: s_add_co_u32 s16, s16, s68
    dd 0x82118011    ; 01d2c: s_add_co_ci_u32 s17, s17, 0
    dd 0xbec400ff, 0x00000100    ; 01d30: s_mov_b32 s68, 0x100
    dd 0xbfc50000    ; 01d38: s_wait_xcnt 0x0
    dd 0x800e440e    ; 01d3c: s_add_co_u32 s14, s14, s68
    dd 0x820f800f    ; 01d40: s_add_co_ci_u32 s15, s15, 0
    dd 0x80124412    ; 01d44: s_add_co_u32 s18, s18, s68
    dd 0x82138013    ; 01d48: s_add_co_ci_u32 s19, s19, 0
    dd 0x802a812a    ; 01d4c: s_add_co_u32 s42, s42, 1
    dd 0xbec400ff, 0x00004000    ; 01d50: s_mov_b32 s68, 0x4000
    dd 0x3a141444    ; 01d58: v_xor_b32_e32 v10, s68, v10
    dd 0x3a161644    ; 01d5c: v_xor_b32_e32 v11, s68, v11
    dd 0x3a181844    ; 01d60: v_xor_b32_e32 v12, s68, v12
    dd 0x3a1a1a44    ; 01d64: v_xor_b32_e32 v13, s68, v13
    dd 0x3a020244    ; 01d68: v_xor_b32_e32 v1, s68, v1
    dd 0x3a040444    ; 01d6c: v_xor_b32_e32 v2, s68, v2
    dd 0x3a060644    ; 01d70: v_xor_b32_e32 v3, s68, v3
    dd 0x3a121244    ; 01d74: v_xor_b32_e32 v9, s68, v9
    dd 0xbec400ff, 0x00000200    ; 01d78: s_mov_b32 s68, 0x200
    dd 0x4a0c0c44    ; 01d80: v_add_nc_u32_e32 v6, s68, v6
    dd 0xbf880f9f    ; 01d84: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a892a    ; 01d88: s_cmp_lt_u32 s42, 9
    dd 0xbfa2fdcf    ; 01d8c: s_cbranch_scc1 64975
    dd 0xdbfc0000, 0x70000006    ; 01d90: ds_load_b128 v[112:115], v6
    dd 0xdbfc0100, 0x74000006    ; 01d98: ds_load_b128 v[116:119], v6 offset:256
    dd 0xbfcb0003    ; 01da0: s_wait_tensorcnt 0x3
    dd 0xdbfc0000, 0x7800000e    ; 01da4: ds_load_b128 v[120:123], v14
    dd 0xdbfc0200, 0x7c00000e    ; 01dac: ds_load_b128 v[124:127], v14 offset:512
    dd 0xdbfc0400, 0x8000000e    ; 01db4: ds_load_b128 v[128:131], v14 offset:1024
    dd 0xdbfc0600, 0x8400000e    ; 01dbc: ds_load_b128 v[132:135], v14 offset:1536
    dd 0xdbfc0000, 0x5000000a    ; 01dc4: ds_load_b128 v[80:83], v10
    dd 0xdbfc0000, 0x5400000b    ; 01dcc: ds_load_b128 v[84:87], v11
    dd 0xdbfc0000, 0x5800000c    ; 01dd4: ds_load_b128 v[88:91], v12
    dd 0xdbfc0000, 0x5c00000d    ; 01ddc: ds_load_b128 v[92:95], v13
    dd 0xbfc00000    ; 01de4: s_wait_loadcnt 0x0
    dd 0xd64400a8, 0x00e361b0    ; 01de8: v_perm_b32 v168, v176, v176, s56
    dd 0xd64400a9, 0x00e363b1    ; 01df0: v_perm_b32 v169, v177, v177, s56
    dd 0xd64400aa, 0x00e365b2    ; 01df8: v_perm_b32 v170, v178, v178, s56
    dd 0xd64400ab, 0x00e367b3    ; 01e00: v_perm_b32 v171, v179, v179, s56
    dd 0xd64400ac, 0x00e369b4    ; 01e08: v_perm_b32 v172, v180, v180, s56
    dd 0xd64400ad, 0x00e36bb5    ; 01e10: v_perm_b32 v173, v181, v181, s56
    dd 0xd64400ae, 0x00e36db6    ; 01e18: v_perm_b32 v174, v182, v182, s56
    dd 0xd64400af, 0x00e36fb7    ; 01e20: v_perm_b32 v175, v183, v183, s56
    dd 0xbfc60008    ; 01e28: s_wait_dscnt 0x8
    dd 0xd6440070, 0x00e2e170    ; 01e2c: v_perm_b32 v112, v112, v112, s56
    dd 0xd6440071, 0x00e2e371    ; 01e34: v_perm_b32 v113, v113, v113, s56
    dd 0xd6440072, 0x00e2e572    ; 01e3c: v_perm_b32 v114, v114, v114, s56
    dd 0xd6440073, 0x00e2e773    ; 01e44: v_perm_b32 v115, v115, v115, s56
    dd 0xd6440074, 0x00e2e974    ; 01e4c: v_perm_b32 v116, v116, v116, s56
    dd 0xd6440075, 0x00e2eb75    ; 01e54: v_perm_b32 v117, v117, v117, s56
    dd 0xd6440076, 0x00e2ed76    ; 01e5c: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 01e64: v_perm_b32 v119, v119, v119, s56
    dd 0xbfc60000    ; 01e6c: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 01e70: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00000800    ; 01e74: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 01e7c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01e80: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 01e84: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01e88: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01e94: v_nop
    dd 0xcc350000, 0x02035170, 0xcc334010, 0x0442f150    ; 01e98: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[120:127], v[16:23], v112, v168 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035370, 0xcc334018, 0x04630150    ; 01ea8: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[128:135], v[24:31], v112, v169 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfcb0003    ; 01eb8: s_wait_tensorcnt 0x3
    dd 0xdbfc0800, 0x8800000e    ; 01ebc: ds_load_b128 v[136:139], v14 offset:2048
    dd 0xdbfc0a00, 0x8c00000e    ; 01ec4: ds_load_b128 v[140:143], v14 offset:2560
    dd 0xdbfc0c00, 0x9000000e    ; 01ecc: ds_load_b128 v[144:147], v14 offset:3072
    dd 0xdbfc0e00, 0x9400000e    ; 01ed4: ds_load_b128 v[148:151], v14 offset:3584
    dd 0xdbfc0800, 0x6000000a    ; 01edc: ds_load_b128 v[96:99], v10 offset:2048
    dd 0xdbfc0800, 0x6400000b    ; 01ee4: ds_load_b128 v[100:103], v11 offset:2048
    dd 0xdbfc0800, 0x6800000c    ; 01eec: ds_load_b128 v[104:107], v12 offset:2048
    dd 0xdbfc0800, 0x6c00000d    ; 01ef4: ds_load_b128 v[108:111], v13 offset:2048
    dd 0xbfcb0002    ; 01efc: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x9800000e    ; 01f00: ds_load_b128 v[152:155], v14 offset:4096
    dd 0xdbfc1200, 0x9c00000e    ; 01f08: ds_load_b128 v[156:159], v14 offset:4608
    dd 0xdbfc1400, 0xa000000e    ; 01f10: ds_load_b128 v[160:163], v14 offset:5120
    dd 0xdbfc1600, 0xa400000e    ; 01f18: ds_load_b128 v[164:167], v14 offset:5632
    dd 0xbfc60008    ; 01f20: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00000800    ; 01f24: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 01f2c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 01f30: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 01f38: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01f3c: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 01f40: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01f44: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01f50: v_nop
    dd 0xcc350000, 0x02035970, 0xcc334020, 0x04831150    ; 01f54: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[136:143], v[32:39], v112, v172 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035b70, 0xcc334028, 0x04a32150    ; 01f64: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[144:151], v[40:47], v112, v173 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60004    ; 01f74: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02035174, 0xcc334030, 0x04c2f160    ; 01f78: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[120:127], v[48:55], v116, v168 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035374, 0xcc334038, 0x04e30160    ; 01f88: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[128:135], v[56:63], v116, v169 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01f98: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1000, 0x5000000a    ; 01f9c: ds_load_b128 v[80:83], v10 offset:4096
    dd 0xdbfc1000, 0x5400000b    ; 01fa4: ds_load_b128 v[84:87], v11 offset:4096
    dd 0xdbfc1000, 0x5800000c    ; 01fac: ds_load_b128 v[88:91], v12 offset:4096
    dd 0xdbfc1000, 0x5c00000d    ; 01fb4: ds_load_b128 v[92:95], v13 offset:4096
    dd 0xcc350000, 0x02035974, 0xcc334040, 0x05031160    ; 01fbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[136:143], v[64:71], v116, v172 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035b74, 0xcc334048, 0x05232160    ; 01fcc: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[144:151], v[72:79], v116, v173 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 01fdc: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 01fe0: s_wait_tensorcnt 0x2
    dd 0xdbfc1800, 0x7800000e    ; 01fe4: ds_load_b128 v[120:123], v14 offset:6144
    dd 0xdbfc1a00, 0x7c00000e    ; 01fec: ds_load_b128 v[124:127], v14 offset:6656
    dd 0xdbfc1c00, 0x8000000e    ; 01ff4: ds_load_b128 v[128:131], v14 offset:7168
    dd 0xdbfc1e00, 0x8400000e    ; 01ffc: ds_load_b128 v[132:135], v14 offset:7680
    dd 0xbfc60004    ; 02004: s_wait_dscnt 0x4
    dd 0xbec400ff, 0x00001000    ; 02008: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 02010: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 02014: s_mov_b32 s68, 0xc00
    dd 0x804e440c    ; 0201c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 02020: s_add_co_ci_u32 s79, s13, 0
    dd 0x8c4f3d4f    ; 02024: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 02028: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 02034: v_nop
    dd 0xcc350000, 0x0a035171, 0xcc334010, 0x04433150    ; 02038: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[152:159], v[16:23], v113, v168 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035371, 0xcc334018, 0x04634150    ; 02048: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[160:167], v[24:31], v113, v169 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 02058: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc1800, 0x6000000a    ; 0205c: ds_load_b128 v[96:99], v10 offset:6144
    dd 0xdbfc1800, 0x6400000b    ; 02064: ds_load_b128 v[100:103], v11 offset:6144
    dd 0xdbfc1800, 0x6800000c    ; 0206c: ds_load_b128 v[104:107], v12 offset:6144
    dd 0xdbfc1800, 0x6c00000d    ; 02074: ds_load_b128 v[108:111], v13 offset:6144
    dd 0xbf882f9f    ; 0207c: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 02080: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x8800000e    ; 02084: ds_load_b128 v[136:139], v14
    dd 0xdbfc0200, 0x8c00000e    ; 0208c: ds_load_b128 v[140:143], v14 offset:512
    dd 0xdbfc0400, 0x9000000e    ; 02094: ds_load_b128 v[144:147], v14 offset:1024
    dd 0xdbfc0600, 0x9400000e    ; 0209c: ds_load_b128 v[148:151], v14 offset:1536
    dd 0xbfc60008    ; 020a4: s_wait_dscnt 0x8
    dd 0xbec400ff, 0x00001800    ; 020a8: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 020b0: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000c00    ; 020b4: s_mov_b32 s68, 0xc00
    dd 0x804e4410    ; 020bc: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 020c0: s_add_co_ci_u32 s79, s17, 0
    dd 0x8c4f3d4f    ; 020c4: s_or_b32 s79, s79, s61
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 020c8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 020d4: v_nop
    dd 0xcc350000, 0x0a035971, 0xcc334020, 0x0482f150    ; 020d8: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[120:127], v[32:39], v113, v172 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035b71, 0xcc334028, 0x04a30150    ; 020e8: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[128:135], v[40:47], v113, v173 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60004    ; 020f8: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0a035175, 0xcc334030, 0x04c33160    ; 020fc: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[152:159], v[48:55], v117, v168 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035375, 0xcc334038, 0x04e34160    ; 0210c: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[160:167], v[56:63], v117, v169 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 0211c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2000, 0x5000000a    ; 02120: ds_load_b128 v[80:83], v10 offset:8192
    dd 0xdbfc2000, 0x5400000b    ; 02128: ds_load_b128 v[84:87], v11 offset:8192
    dd 0xdbfc2000, 0x5800000c    ; 02130: ds_load_b128 v[88:91], v12 offset:8192
    dd 0xdbfc2000, 0x5c00000d    ; 02138: ds_load_b128 v[92:95], v13 offset:8192
    dd 0xcc350000, 0x0a035975, 0xcc334040, 0x0502f160    ; 02140: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[120:127], v[64:71], v117, v172 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035b75, 0xcc334048, 0x05230160    ; 02150: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[128:135], v[72:79], v117, v173 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 02160: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0002    ; 02164: s_wait_tensorcnt 0x2
    dd 0xdbfc0800, 0x9800000e    ; 02168: ds_load_b128 v[152:155], v14 offset:2048
    dd 0xdbfc0a00, 0x9c00000e    ; 02170: ds_load_b128 v[156:159], v14 offset:2560
    dd 0xdbfc0c00, 0xa000000e    ; 02178: ds_load_b128 v[160:163], v14 offset:3072
    dd 0xdbfc0e00, 0xa400000e    ; 02180: ds_load_b128 v[164:167], v14 offset:3584
    dd 0xbfc60004    ; 02188: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02035572, 0xcc334010, 0x04431150    ; 0218c: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[136:143], v[16:23], v114, v170 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035772, 0xcc334018, 0x04632150    ; 0219c: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[144:151], v[24:31], v114, v171 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 021ac: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2800, 0x6000000a    ; 021b0: ds_load_b128 v[96:99], v10 offset:10240
    dd 0xdbfc2800, 0x6400000b    ; 021b8: ds_load_b128 v[100:103], v11 offset:10240
    dd 0xdbfc2800, 0x6800000c    ; 021c0: ds_load_b128 v[104:107], v12 offset:10240
    dd 0xdbfc2800, 0x6c00000d    ; 021c8: ds_load_b128 v[108:111], v13 offset:10240
    dd 0xbf882f9f    ; 021d0: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0001    ; 021d4: s_wait_tensorcnt 0x1
    dd 0xdbfc1000, 0x7800000e    ; 021d8: ds_load_b128 v[120:123], v14 offset:4096
    dd 0xdbfc1200, 0x7c00000e    ; 021e0: ds_load_b128 v[124:127], v14 offset:4608
    dd 0xdbfc1400, 0x8000000e    ; 021e8: ds_load_b128 v[128:131], v14 offset:5120
    dd 0xdbfc1600, 0x8400000e    ; 021f0: ds_load_b128 v[132:135], v14 offset:5632
    dd 0xbfc60008    ; 021f8: s_wait_dscnt 0x8
    dd 0xcc350000, 0x02035d72, 0xcc334020, 0x04833150    ; 021fc: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[152:159], v[32:39], v114, v174 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035f72, 0xcc334028, 0x04a34150    ; 0220c: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[160:167], v[40:47], v114, v175 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60004    ; 0221c: s_wait_dscnt 0x4
    dd 0xcc350000, 0x02035576, 0xcc334030, 0x04c31160    ; 02220: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[136:143], v[48:55], v118, v170 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035776, 0xcc334038, 0x04e32160    ; 02230: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[144:151], v[56:63], v118, v171 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 02240: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc3000, 0x5000000a    ; 02244: ds_load_b128 v[80:83], v10 offset:12288
    dd 0xdbfc3000, 0x5400000b    ; 0224c: ds_load_b128 v[84:87], v11 offset:12288
    dd 0xdbfc3000, 0x5800000c    ; 02254: ds_load_b128 v[88:91], v12 offset:12288
    dd 0xdbfc3000, 0x5c00000d    ; 0225c: ds_load_b128 v[92:95], v13 offset:12288
    dd 0xcc350000, 0x02035d76, 0xcc334040, 0x05033160    ; 02264: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[152:159], v[64:71], v118, v174 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x02035f76, 0xcc334048, 0x05234160    ; 02274: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[160:167], v[72:79], v118, v175 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbf882f9f    ; 02284: s_wait_alu depctr_va_vdst(2)
    dd 0xbfcb0000    ; 02288: s_wait_tensorcnt 0x0
    dd 0xdbfc1800, 0x8800000e    ; 0228c: ds_load_b128 v[136:139], v14 offset:6144
    dd 0xdbfc1a00, 0x8c00000e    ; 02294: ds_load_b128 v[140:143], v14 offset:6656
    dd 0xdbfc1c00, 0x9000000e    ; 0229c: ds_load_b128 v[144:147], v14 offset:7168
    dd 0xdbfc1e00, 0x9400000e    ; 022a4: ds_load_b128 v[148:151], v14 offset:7680
    dd 0xbfc60004    ; 022ac: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0a035573, 0xcc334010, 0x0442f150    ; 022b0: v_wmma_scale_f32_16x16x128_f8f6f4 v[16:23], v[80:95], v[120:127], v[16:23], v115, v170 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035773, 0xcc334018, 0x04630150    ; 022c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[24:31], v[80:95], v[128:135], v[24:31], v115, v171 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf882f9f    ; 022d0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc3800, 0x6000000a    ; 022d4: ds_load_b128 v[96:99], v10 offset:14336
    dd 0xdbfc3800, 0x6400000b    ; 022dc: ds_load_b128 v[100:103], v11 offset:14336
    dd 0xdbfc3800, 0x6800000c    ; 022e4: ds_load_b128 v[104:107], v12 offset:14336
    dd 0xdbfc3800, 0x6c00000d    ; 022ec: ds_load_b128 v[108:111], v13 offset:14336
    dd 0xbfc60004    ; 022f4: s_wait_dscnt 0x4
    dd 0xcc350000, 0x0a035d73, 0xcc334020, 0x04831150    ; 022f8: v_wmma_scale_f32_16x16x128_f8f6f4 v[32:39], v[80:95], v[136:143], v[32:39], v115, v174 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035f73, 0xcc334028, 0x04a32150    ; 02308: v_wmma_scale_f32_16x16x128_f8f6f4 v[40:47], v[80:95], v[144:151], v[40:47], v115, v175 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 02318: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0a035577, 0xcc334030, 0x04c2f160    ; 0231c: v_wmma_scale_f32_16x16x128_f8f6f4 v[48:55], v[96:111], v[120:127], v[48:55], v119, v170 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035777, 0xcc334038, 0x04e30160    ; 0232c: v_wmma_scale_f32_16x16x128_f8f6f4 v[56:63], v[96:111], v[128:135], v[56:63], v119, v171 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035d77, 0xcc334040, 0x05031160    ; 0233c: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[136:143], v[64:71], v119, v174 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a035f77, 0xcc334048, 0x05232160    ; 0234c: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[144:151], v[72:79], v119, v175 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfc60000    ; 0235c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02360: s_wait_alu depctr_va_vdst(0)
    dd 0xbfcb0000    ; 02364: s_wait_tensorcnt 0x0
    dd 0x3602008f    ; 02368: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 0236c: v_lshrrev_b32_e32 v2, 4, v0
    dd 0x300c0282    ; 02370: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbebe0080    ; 02374: s_mov_b32 s62, 0
    dd 0x7f040280    ; 02378: v_mov_b32_e32 v130, 0
    dd 0x7f0602ff, 0x00007f7f    ; 0237c: v_mov_b32_e32 v131, 0x7f7f
    dd 0xbeb90080    ; 02384: s_mov_b32 s57, 0
    dd 0xbf06912e    ; 02388: s_cmp_eq_u32 s46, 17
    dd 0xbfa10005    ; 0238c: s_cbranch_scc0 5
    dd 0xbec400ff, 0x00000240    ; 02390: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 02398: s_cmp_eq_u32 s28, s68
    dd 0xbfa10001    ; 0239c: s_cbranch_scc0 1
    dd 0x8b398121    ; 023a0: s_and_b32 s57, s33, 1
    dd 0xbec000ff, 0x41200000    ; 023a4: s_mov_b32 s64, 0x41200000
    dd 0xbec100ff, 0xc1200000    ; 023ac: s_mov_b32 s65, 0xc1200000
    dd 0xbec200ff, 0xbfb8aa3b    ; 023b4: s_mov_b32 s66, 0xbfb8aa3b
    dd 0xbec300ff, 0x00007fff    ; 023bc: s_mov_b32 s67, 0x7fff
    dd 0xbec400ff, 0xffff0000    ; 023c4: s_mov_b32 s68, 0xffff0000
    dd 0xbec500ff, 0x7fffffff    ; 023cc: s_mov_b32 s69, 0x7fffffff
    dd 0xbec600ff, 0x38d1b717    ; 023d4: s_mov_b32 s70, 0x38d1b717
    dd 0xbec700ff, 0x3b124925    ; 023dc: s_mov_b32 s71, 0x3b124925
    dd 0xbec800ff, 0x007fffff    ; 023e4: s_mov_b32 s72, 0x7fffff
    dd 0xbec900ff, 0x000000fe    ; 023ec: s_mov_b32 s73, 0xfe
    dd 0xbeca00ff, 0x43e00000    ; 023f4: s_mov_b32 s74, 0x43e00000
    dd 0xbecb00ff, 0xc3e00000    ; 023fc: s_mov_b32 s75, 0xc3e00000
    dd 0xbebb0030    ; 02404: s_mov_b32 s59, s48
    dd 0xbebc0034    ; 02408: s_mov_b32 s60, s52
    dd 0xbeba0080    ; 0240c: s_mov_b32 s58, 0
    dd 0xbf06803b    ; 02410: s_cmp_eq_u32 s59, 0
    dd 0xbfa2049e    ; 02414: s_cbranch_scc1 1182
    dd 0x31000483    ; 02418: v_lshlrev_b32_e32 v128, 3, v2
    dd 0x804d803a    ; 0241c: s_add_co_u32 s77, s58, 0
    dd 0xd760004c, 0x02009b07    ; 02420: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 02428: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 0242c: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 02434: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 02438: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 0243c: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a202040    ; 02440: v_min_num_f32_e32 v16, s64, v16
    dd 0x2a404040    ; 02444: v_min_num_f32_e32 v32, s64, v32
    dd 0x2c404041    ; 02448: v_max_num_f32_e32 v32, s65, v32
    dd 0x10f22042    ; 0244c: v_mul_f32_e32 v121, s66, v16
    dd 0x7ef24b79    ; 02450: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02454: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02458: v_rcp_f32_e32 v121, v121
    dd 0x1020f310    ; 0245c: v_mul_f32_e32 v16, v16, v121
    dd 0x10204110    ; 02460: v_mul_f32_e32 v16, v16, v32
    dd 0x1020f110    ; 02464: v_mul_f32_e32 v16, v16, v120
    dd 0x32f22090    ; 02468: v_lshrrev_b32_e32 v121, 16, v16
    dd 0x36f2f281    ; 0246c: v_and_b32_e32 v121, 1, v121
    dd 0x4a202043    ; 02470: v_add_nc_u32_e32 v16, s67, v16
    dd 0x4a202179    ; 02474: v_add_nc_u32_e32 v16, v121, v16
    dd 0x36202044    ; 02478: v_and_b32_e32 v16, s68, v16
    dd 0x2a303040    ; 0247c: v_min_num_f32_e32 v24, s64, v24
    dd 0x2a505040    ; 02480: v_min_num_f32_e32 v40, s64, v40
    dd 0x2c505041    ; 02484: v_max_num_f32_e32 v40, s65, v40
    dd 0x10f23042    ; 02488: v_mul_f32_e32 v121, s66, v24
    dd 0x7ef24b79    ; 0248c: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02490: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02494: v_rcp_f32_e32 v121, v121
    dd 0x1030f318    ; 02498: v_mul_f32_e32 v24, v24, v121
    dd 0x10305118    ; 0249c: v_mul_f32_e32 v24, v24, v40
    dd 0x1030f118    ; 024a0: v_mul_f32_e32 v24, v24, v120
    dd 0x32f23090    ; 024a4: v_lshrrev_b32_e32 v121, 16, v24
    dd 0x36f2f281    ; 024a8: v_and_b32_e32 v121, 1, v121
    dd 0x4a303043    ; 024ac: v_add_nc_u32_e32 v24, s67, v24
    dd 0x4a303179    ; 024b0: v_add_nc_u32_e32 v24, v121, v24
    dd 0x36303044    ; 024b4: v_and_b32_e32 v24, s68, v24
    dd 0x36f22045    ; 024b8: v_and_b32_e32 v121, s69, v16
    dd 0x36f43045    ; 024bc: v_and_b32_e32 v122, s69, v24
    dd 0x2cf2f579    ; 024c0: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 024c4: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 024cc: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 024d4: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 024dc: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 024e4: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 024e8: v_mul_f32_e32 v123, s71, v123
    dd 0x32c0f697    ; 024ec: v_lshrrev_b32_e32 v96, 23, v123
    dd 0x36f6f648    ; 024f0: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 024f4: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6c081    ; 024f8: v_add_nc_u32_e32 v123, 1, v96
    dd 0x02c0f760    ; 024fc: v_cndmask_b32_e32 v96, v96, v123, vcc_lo
    dd 0x7ef60281    ; 02500: v_mov_b32_e32 v123, 1
    dd 0x7c92c081    ; 02504: v_cmp_lt_u32_e32 vcc_lo, 1, v96
    dd 0x02c0c17b    ; 02508: v_cndmask_b32_e32 v96, v123, v96, vcc_lo
    dd 0x7ef60249    ; 0250c: v_mov_b32_e32 v123, s73
    dd 0x7c92c049    ; 02510: v_cmp_lt_u32_e32 vcc_lo, s73, v96
    dd 0x02c0f760    ; 02514: v_cndmask_b32_e32 v96, v96, v123, vcc_lo
    dd 0x4cf4c049    ; 02518: v_sub_nc_u32_e32 v122, s73, v96
    dd 0x30f4f497    ; 0251c: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f6217a    ; 02520: v_mul_f32_e32 v123, v122, v16
    dd 0x2af6f64a    ; 02524: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02528: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 0252c: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02534: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 0253c: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690050, 0x0202f97b    ; 02544: v_cvt_pk_fp8_f32 v80.l, v123, v124
    dd 0xd7694050, 0x0202fd7d    ; 0254c: v_cvt_pk_fp8_f32 v80.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f6317a    ; 02554: v_mul_f32_e32 v123, v122, v24
    dd 0x2af6f64a    ; 02558: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 0255c: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02560: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02568: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02570: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690058, 0x0202f97b    ; 02578: v_cvt_pk_fp8_f32 v88.l, v123, v124
    dd 0xd7694058, 0x0202fd7d    ; 02580: v_cvt_pk_fp8_f32 v88.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0080    ; 02588: v_add_nc_u32_e32 v127, 0, v128
    dd 0xd72c0068, 0x00003b7f    ; 0258c: v_mul_lo_u32 v104, v127, s29
    dd 0x4ad00368    ; 02594: v_add_nc_u32_e32 v104, v104, v1
    dd 0xd72c0070, 0x00003d7f    ; 02598: v_mul_lo_u32 v112, v127, s30
    dd 0xbf0a3b81    ; 025a0: s_cmp_lt_u32 1, s59
    dd 0xbfa102b3    ; 025a4: s_cbranch_scc0 691
    dd 0x804d813a    ; 025a8: s_add_co_u32 s77, s58, 1
    dd 0xd760004c, 0x02009b07    ; 025ac: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 025b4: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 025b8: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 025c0: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 025c4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 025c8: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a222240    ; 025cc: v_min_num_f32_e32 v17, s64, v17
    dd 0x2a424240    ; 025d0: v_min_num_f32_e32 v33, s64, v33
    dd 0x2c424241    ; 025d4: v_max_num_f32_e32 v33, s65, v33
    dd 0x10f22242    ; 025d8: v_mul_f32_e32 v121, s66, v17
    dd 0x7ef24b79    ; 025dc: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 025e0: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 025e4: v_rcp_f32_e32 v121, v121
    dd 0x1022f311    ; 025e8: v_mul_f32_e32 v17, v17, v121
    dd 0x10224311    ; 025ec: v_mul_f32_e32 v17, v17, v33
    dd 0x1022f111    ; 025f0: v_mul_f32_e32 v17, v17, v120
    dd 0x32f22290    ; 025f4: v_lshrrev_b32_e32 v121, 16, v17
    dd 0x36f2f281    ; 025f8: v_and_b32_e32 v121, 1, v121
    dd 0x4a222243    ; 025fc: v_add_nc_u32_e32 v17, s67, v17
    dd 0x4a222379    ; 02600: v_add_nc_u32_e32 v17, v121, v17
    dd 0x36222244    ; 02604: v_and_b32_e32 v17, s68, v17
    dd 0x2a323240    ; 02608: v_min_num_f32_e32 v25, s64, v25
    dd 0x2a525240    ; 0260c: v_min_num_f32_e32 v41, s64, v41
    dd 0x2c525241    ; 02610: v_max_num_f32_e32 v41, s65, v41
    dd 0x10f23242    ; 02614: v_mul_f32_e32 v121, s66, v25
    dd 0x7ef24b79    ; 02618: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 0261c: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02620: v_rcp_f32_e32 v121, v121
    dd 0x1032f319    ; 02624: v_mul_f32_e32 v25, v25, v121
    dd 0x10325319    ; 02628: v_mul_f32_e32 v25, v25, v41
    dd 0x1032f119    ; 0262c: v_mul_f32_e32 v25, v25, v120
    dd 0x32f23290    ; 02630: v_lshrrev_b32_e32 v121, 16, v25
    dd 0x36f2f281    ; 02634: v_and_b32_e32 v121, 1, v121
    dd 0x4a323243    ; 02638: v_add_nc_u32_e32 v25, s67, v25
    dd 0x4a323379    ; 0263c: v_add_nc_u32_e32 v25, v121, v25
    dd 0x36323244    ; 02640: v_and_b32_e32 v25, s68, v25
    dd 0x36f22245    ; 02644: v_and_b32_e32 v121, s69, v17
    dd 0x36f43245    ; 02648: v_and_b32_e32 v122, s69, v25
    dd 0x2cf2f579    ; 0264c: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 02650: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 02658: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 02660: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 02668: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 02670: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 02674: v_mul_f32_e32 v123, s71, v123
    dd 0x32c2f697    ; 02678: v_lshrrev_b32_e32 v97, 23, v123
    dd 0x36f6f648    ; 0267c: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 02680: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6c281    ; 02684: v_add_nc_u32_e32 v123, 1, v97
    dd 0x02c2f761    ; 02688: v_cndmask_b32_e32 v97, v97, v123, vcc_lo
    dd 0x7ef60281    ; 0268c: v_mov_b32_e32 v123, 1
    dd 0x7c92c281    ; 02690: v_cmp_lt_u32_e32 vcc_lo, 1, v97
    dd 0x02c2c37b    ; 02694: v_cndmask_b32_e32 v97, v123, v97, vcc_lo
    dd 0x7ef60249    ; 02698: v_mov_b32_e32 v123, s73
    dd 0x7c92c249    ; 0269c: v_cmp_lt_u32_e32 vcc_lo, s73, v97
    dd 0x02c2f761    ; 026a0: v_cndmask_b32_e32 v97, v97, v123, vcc_lo
    dd 0x4cf4c249    ; 026a4: v_sub_nc_u32_e32 v122, s73, v97
    dd 0x30f4f497    ; 026a8: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f6237a    ; 026ac: v_mul_f32_e32 v123, v122, v17
    dd 0x2af6f64a    ; 026b0: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 026b4: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 026b8: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 026c0: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 026c8: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690051, 0x0202f97b    ; 026d0: v_cvt_pk_fp8_f32 v81.l, v123, v124
    dd 0xd7694051, 0x0202fd7d    ; 026d8: v_cvt_pk_fp8_f32 v81.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f6337a    ; 026e0: v_mul_f32_e32 v123, v122, v25
    dd 0x2af6f64a    ; 026e4: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 026e8: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 026ec: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 026f4: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 026fc: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690059, 0x0202f97b    ; 02704: v_cvt_pk_fp8_f32 v89.l, v123, v124
    dd 0xd7694059, 0x0202fd7d    ; 0270c: v_cvt_pk_fp8_f32 v89.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0081    ; 02714: v_add_nc_u32_e32 v127, 1, v128
    dd 0xd72c0069, 0x00003b7f    ; 02718: v_mul_lo_u32 v105, v127, s29
    dd 0x4ad20369    ; 02720: v_add_nc_u32_e32 v105, v105, v1
    dd 0xd72c0071, 0x00003d7f    ; 02724: v_mul_lo_u32 v113, v127, s30
    dd 0xbf0a3b82    ; 0272c: s_cmp_lt_u32 2, s59
    dd 0xbfa10250    ; 02730: s_cbranch_scc0 592
    dd 0x804d823a    ; 02734: s_add_co_u32 s77, s58, 2
    dd 0xd760004c, 0x02009b07    ; 02738: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 02740: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 02744: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 0274c: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 02750: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 02754: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a242440    ; 02758: v_min_num_f32_e32 v18, s64, v18
    dd 0x2a444440    ; 0275c: v_min_num_f32_e32 v34, s64, v34
    dd 0x2c444441    ; 02760: v_max_num_f32_e32 v34, s65, v34
    dd 0x10f22442    ; 02764: v_mul_f32_e32 v121, s66, v18
    dd 0x7ef24b79    ; 02768: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 0276c: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02770: v_rcp_f32_e32 v121, v121
    dd 0x1024f312    ; 02774: v_mul_f32_e32 v18, v18, v121
    dd 0x10244512    ; 02778: v_mul_f32_e32 v18, v18, v34
    dd 0x1024f112    ; 0277c: v_mul_f32_e32 v18, v18, v120
    dd 0x32f22490    ; 02780: v_lshrrev_b32_e32 v121, 16, v18
    dd 0x36f2f281    ; 02784: v_and_b32_e32 v121, 1, v121
    dd 0x4a242443    ; 02788: v_add_nc_u32_e32 v18, s67, v18
    dd 0x4a242579    ; 0278c: v_add_nc_u32_e32 v18, v121, v18
    dd 0x36242444    ; 02790: v_and_b32_e32 v18, s68, v18
    dd 0x2a343440    ; 02794: v_min_num_f32_e32 v26, s64, v26
    dd 0x2a545440    ; 02798: v_min_num_f32_e32 v42, s64, v42
    dd 0x2c545441    ; 0279c: v_max_num_f32_e32 v42, s65, v42
    dd 0x10f23442    ; 027a0: v_mul_f32_e32 v121, s66, v26
    dd 0x7ef24b79    ; 027a4: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 027a8: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 027ac: v_rcp_f32_e32 v121, v121
    dd 0x1034f31a    ; 027b0: v_mul_f32_e32 v26, v26, v121
    dd 0x1034551a    ; 027b4: v_mul_f32_e32 v26, v26, v42
    dd 0x1034f11a    ; 027b8: v_mul_f32_e32 v26, v26, v120
    dd 0x32f23490    ; 027bc: v_lshrrev_b32_e32 v121, 16, v26
    dd 0x36f2f281    ; 027c0: v_and_b32_e32 v121, 1, v121
    dd 0x4a343443    ; 027c4: v_add_nc_u32_e32 v26, s67, v26
    dd 0x4a343579    ; 027c8: v_add_nc_u32_e32 v26, v121, v26
    dd 0x36343444    ; 027cc: v_and_b32_e32 v26, s68, v26
    dd 0x36f22445    ; 027d0: v_and_b32_e32 v121, s69, v18
    dd 0x36f43445    ; 027d4: v_and_b32_e32 v122, s69, v26
    dd 0x2cf2f579    ; 027d8: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 027dc: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 027e4: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 027ec: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 027f4: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 027fc: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 02800: v_mul_f32_e32 v123, s71, v123
    dd 0x32c4f697    ; 02804: v_lshrrev_b32_e32 v98, 23, v123
    dd 0x36f6f648    ; 02808: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 0280c: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6c481    ; 02810: v_add_nc_u32_e32 v123, 1, v98
    dd 0x02c4f762    ; 02814: v_cndmask_b32_e32 v98, v98, v123, vcc_lo
    dd 0x7ef60281    ; 02818: v_mov_b32_e32 v123, 1
    dd 0x7c92c481    ; 0281c: v_cmp_lt_u32_e32 vcc_lo, 1, v98
    dd 0x02c4c57b    ; 02820: v_cndmask_b32_e32 v98, v123, v98, vcc_lo
    dd 0x7ef60249    ; 02824: v_mov_b32_e32 v123, s73
    dd 0x7c92c449    ; 02828: v_cmp_lt_u32_e32 vcc_lo, s73, v98
    dd 0x02c4f762    ; 0282c: v_cndmask_b32_e32 v98, v98, v123, vcc_lo
    dd 0x4cf4c449    ; 02830: v_sub_nc_u32_e32 v122, s73, v98
    dd 0x30f4f497    ; 02834: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f6257a    ; 02838: v_mul_f32_e32 v123, v122, v18
    dd 0x2af6f64a    ; 0283c: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02840: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02844: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 0284c: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02854: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690052, 0x0202f97b    ; 0285c: v_cvt_pk_fp8_f32 v82.l, v123, v124
    dd 0xd7694052, 0x0202fd7d    ; 02864: v_cvt_pk_fp8_f32 v82.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f6357a    ; 0286c: v_mul_f32_e32 v123, v122, v26
    dd 0x2af6f64a    ; 02870: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02874: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02878: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02880: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02888: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769005a, 0x0202f97b    ; 02890: v_cvt_pk_fp8_f32 v90.l, v123, v124
    dd 0xd769405a, 0x0202fd7d    ; 02898: v_cvt_pk_fp8_f32 v90.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0082    ; 028a0: v_add_nc_u32_e32 v127, 2, v128
    dd 0xd72c006a, 0x00003b7f    ; 028a4: v_mul_lo_u32 v106, v127, s29
    dd 0x4ad4036a    ; 028ac: v_add_nc_u32_e32 v106, v106, v1
    dd 0xd72c0072, 0x00003d7f    ; 028b0: v_mul_lo_u32 v114, v127, s30
    dd 0xbf0a3b83    ; 028b8: s_cmp_lt_u32 3, s59
    dd 0xbfa101ed    ; 028bc: s_cbranch_scc0 493
    dd 0x804d833a    ; 028c0: s_add_co_u32 s77, s58, 3
    dd 0xd760004c, 0x02009b07    ; 028c4: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 028cc: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 028d0: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 028d8: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 028dc: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 028e0: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a262640    ; 028e4: v_min_num_f32_e32 v19, s64, v19
    dd 0x2a464640    ; 028e8: v_min_num_f32_e32 v35, s64, v35
    dd 0x2c464641    ; 028ec: v_max_num_f32_e32 v35, s65, v35
    dd 0x10f22642    ; 028f0: v_mul_f32_e32 v121, s66, v19
    dd 0x7ef24b79    ; 028f4: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 028f8: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 028fc: v_rcp_f32_e32 v121, v121
    dd 0x1026f313    ; 02900: v_mul_f32_e32 v19, v19, v121
    dd 0x10264713    ; 02904: v_mul_f32_e32 v19, v19, v35
    dd 0x1026f113    ; 02908: v_mul_f32_e32 v19, v19, v120
    dd 0x32f22690    ; 0290c: v_lshrrev_b32_e32 v121, 16, v19
    dd 0x36f2f281    ; 02910: v_and_b32_e32 v121, 1, v121
    dd 0x4a262643    ; 02914: v_add_nc_u32_e32 v19, s67, v19
    dd 0x4a262779    ; 02918: v_add_nc_u32_e32 v19, v121, v19
    dd 0x36262644    ; 0291c: v_and_b32_e32 v19, s68, v19
    dd 0x2a363640    ; 02920: v_min_num_f32_e32 v27, s64, v27
    dd 0x2a565640    ; 02924: v_min_num_f32_e32 v43, s64, v43
    dd 0x2c565641    ; 02928: v_max_num_f32_e32 v43, s65, v43
    dd 0x10f23642    ; 0292c: v_mul_f32_e32 v121, s66, v27
    dd 0x7ef24b79    ; 02930: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02934: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02938: v_rcp_f32_e32 v121, v121
    dd 0x1036f31b    ; 0293c: v_mul_f32_e32 v27, v27, v121
    dd 0x1036571b    ; 02940: v_mul_f32_e32 v27, v27, v43
    dd 0x1036f11b    ; 02944: v_mul_f32_e32 v27, v27, v120
    dd 0x32f23690    ; 02948: v_lshrrev_b32_e32 v121, 16, v27
    dd 0x36f2f281    ; 0294c: v_and_b32_e32 v121, 1, v121
    dd 0x4a363643    ; 02950: v_add_nc_u32_e32 v27, s67, v27
    dd 0x4a363779    ; 02954: v_add_nc_u32_e32 v27, v121, v27
    dd 0x36363644    ; 02958: v_and_b32_e32 v27, s68, v27
    dd 0x36f22645    ; 0295c: v_and_b32_e32 v121, s69, v19
    dd 0x36f43645    ; 02960: v_and_b32_e32 v122, s69, v27
    dd 0x2cf2f579    ; 02964: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 02968: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 02970: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 02978: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 02980: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 02988: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 0298c: v_mul_f32_e32 v123, s71, v123
    dd 0x32c6f697    ; 02990: v_lshrrev_b32_e32 v99, 23, v123
    dd 0x36f6f648    ; 02994: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 02998: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6c681    ; 0299c: v_add_nc_u32_e32 v123, 1, v99
    dd 0x02c6f763    ; 029a0: v_cndmask_b32_e32 v99, v99, v123, vcc_lo
    dd 0x7ef60281    ; 029a4: v_mov_b32_e32 v123, 1
    dd 0x7c92c681    ; 029a8: v_cmp_lt_u32_e32 vcc_lo, 1, v99
    dd 0x02c6c77b    ; 029ac: v_cndmask_b32_e32 v99, v123, v99, vcc_lo
    dd 0x7ef60249    ; 029b0: v_mov_b32_e32 v123, s73
    dd 0x7c92c649    ; 029b4: v_cmp_lt_u32_e32 vcc_lo, s73, v99
    dd 0x02c6f763    ; 029b8: v_cndmask_b32_e32 v99, v99, v123, vcc_lo
    dd 0x4cf4c649    ; 029bc: v_sub_nc_u32_e32 v122, s73, v99
    dd 0x30f4f497    ; 029c0: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f6277a    ; 029c4: v_mul_f32_e32 v123, v122, v19
    dd 0x2af6f64a    ; 029c8: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 029cc: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 029d0: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 029d8: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 029e0: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690053, 0x0202f97b    ; 029e8: v_cvt_pk_fp8_f32 v83.l, v123, v124
    dd 0xd7694053, 0x0202fd7d    ; 029f0: v_cvt_pk_fp8_f32 v83.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f6377a    ; 029f8: v_mul_f32_e32 v123, v122, v27
    dd 0x2af6f64a    ; 029fc: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02a00: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02a04: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02a0c: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02a14: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769005b, 0x0202f97b    ; 02a1c: v_cvt_pk_fp8_f32 v91.l, v123, v124
    dd 0xd769405b, 0x0202fd7d    ; 02a24: v_cvt_pk_fp8_f32 v91.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0083    ; 02a2c: v_add_nc_u32_e32 v127, 3, v128
    dd 0xd72c006b, 0x00003b7f    ; 02a30: v_mul_lo_u32 v107, v127, s29
    dd 0x4ad6036b    ; 02a38: v_add_nc_u32_e32 v107, v107, v1
    dd 0xd72c0073, 0x00003d7f    ; 02a3c: v_mul_lo_u32 v115, v127, s30
    dd 0xbf0a3b84    ; 02a44: s_cmp_lt_u32 4, s59
    dd 0xbfa1018a    ; 02a48: s_cbranch_scc0 394
    dd 0x804d843a    ; 02a4c: s_add_co_u32 s77, s58, 4
    dd 0xd760004c, 0x02009b07    ; 02a50: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 02a58: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 02a5c: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 02a64: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 02a68: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 02a6c: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a282840    ; 02a70: v_min_num_f32_e32 v20, s64, v20
    dd 0x2a484840    ; 02a74: v_min_num_f32_e32 v36, s64, v36
    dd 0x2c484841    ; 02a78: v_max_num_f32_e32 v36, s65, v36
    dd 0x10f22842    ; 02a7c: v_mul_f32_e32 v121, s66, v20
    dd 0x7ef24b79    ; 02a80: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02a84: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02a88: v_rcp_f32_e32 v121, v121
    dd 0x1028f314    ; 02a8c: v_mul_f32_e32 v20, v20, v121
    dd 0x10284914    ; 02a90: v_mul_f32_e32 v20, v20, v36
    dd 0x1028f114    ; 02a94: v_mul_f32_e32 v20, v20, v120
    dd 0x32f22890    ; 02a98: v_lshrrev_b32_e32 v121, 16, v20
    dd 0x36f2f281    ; 02a9c: v_and_b32_e32 v121, 1, v121
    dd 0x4a282843    ; 02aa0: v_add_nc_u32_e32 v20, s67, v20
    dd 0x4a282979    ; 02aa4: v_add_nc_u32_e32 v20, v121, v20
    dd 0x36282844    ; 02aa8: v_and_b32_e32 v20, s68, v20
    dd 0x2a383840    ; 02aac: v_min_num_f32_e32 v28, s64, v28
    dd 0x2a585840    ; 02ab0: v_min_num_f32_e32 v44, s64, v44
    dd 0x2c585841    ; 02ab4: v_max_num_f32_e32 v44, s65, v44
    dd 0x10f23842    ; 02ab8: v_mul_f32_e32 v121, s66, v28
    dd 0x7ef24b79    ; 02abc: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02ac0: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02ac4: v_rcp_f32_e32 v121, v121
    dd 0x1038f31c    ; 02ac8: v_mul_f32_e32 v28, v28, v121
    dd 0x1038591c    ; 02acc: v_mul_f32_e32 v28, v28, v44
    dd 0x1038f11c    ; 02ad0: v_mul_f32_e32 v28, v28, v120
    dd 0x32f23890    ; 02ad4: v_lshrrev_b32_e32 v121, 16, v28
    dd 0x36f2f281    ; 02ad8: v_and_b32_e32 v121, 1, v121
    dd 0x4a383843    ; 02adc: v_add_nc_u32_e32 v28, s67, v28
    dd 0x4a383979    ; 02ae0: v_add_nc_u32_e32 v28, v121, v28
    dd 0x36383844    ; 02ae4: v_and_b32_e32 v28, s68, v28
    dd 0x36f22845    ; 02ae8: v_and_b32_e32 v121, s69, v20
    dd 0x36f43845    ; 02aec: v_and_b32_e32 v122, s69, v28
    dd 0x2cf2f579    ; 02af0: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 02af4: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 02afc: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 02b04: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 02b0c: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 02b14: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 02b18: v_mul_f32_e32 v123, s71, v123
    dd 0x32c8f697    ; 02b1c: v_lshrrev_b32_e32 v100, 23, v123
    dd 0x36f6f648    ; 02b20: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 02b24: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6c881    ; 02b28: v_add_nc_u32_e32 v123, 1, v100
    dd 0x02c8f764    ; 02b2c: v_cndmask_b32_e32 v100, v100, v123, vcc_lo
    dd 0x7ef60281    ; 02b30: v_mov_b32_e32 v123, 1
    dd 0x7c92c881    ; 02b34: v_cmp_lt_u32_e32 vcc_lo, 1, v100
    dd 0x02c8c97b    ; 02b38: v_cndmask_b32_e32 v100, v123, v100, vcc_lo
    dd 0x7ef60249    ; 02b3c: v_mov_b32_e32 v123, s73
    dd 0x7c92c849    ; 02b40: v_cmp_lt_u32_e32 vcc_lo, s73, v100
    dd 0x02c8f764    ; 02b44: v_cndmask_b32_e32 v100, v100, v123, vcc_lo
    dd 0x4cf4c849    ; 02b48: v_sub_nc_u32_e32 v122, s73, v100
    dd 0x30f4f497    ; 02b4c: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f6297a    ; 02b50: v_mul_f32_e32 v123, v122, v20
    dd 0x2af6f64a    ; 02b54: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02b58: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02b5c: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02b64: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02b6c: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690054, 0x0202f97b    ; 02b74: v_cvt_pk_fp8_f32 v84.l, v123, v124
    dd 0xd7694054, 0x0202fd7d    ; 02b7c: v_cvt_pk_fp8_f32 v84.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f6397a    ; 02b84: v_mul_f32_e32 v123, v122, v28
    dd 0x2af6f64a    ; 02b88: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02b8c: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02b90: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02b98: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02ba0: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769005c, 0x0202f97b    ; 02ba8: v_cvt_pk_fp8_f32 v92.l, v123, v124
    dd 0xd769405c, 0x0202fd7d    ; 02bb0: v_cvt_pk_fp8_f32 v92.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0084    ; 02bb8: v_add_nc_u32_e32 v127, 4, v128
    dd 0xd72c006c, 0x00003b7f    ; 02bbc: v_mul_lo_u32 v108, v127, s29
    dd 0x4ad8036c    ; 02bc4: v_add_nc_u32_e32 v108, v108, v1
    dd 0xd72c0074, 0x00003d7f    ; 02bc8: v_mul_lo_u32 v116, v127, s30
    dd 0xbf0a3b85    ; 02bd0: s_cmp_lt_u32 5, s59
    dd 0xbfa10127    ; 02bd4: s_cbranch_scc0 295
    dd 0x804d853a    ; 02bd8: s_add_co_u32 s77, s58, 5
    dd 0xd760004c, 0x02009b07    ; 02bdc: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 02be4: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 02be8: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 02bf0: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 02bf4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 02bf8: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a2a2a40    ; 02bfc: v_min_num_f32_e32 v21, s64, v21
    dd 0x2a4a4a40    ; 02c00: v_min_num_f32_e32 v37, s64, v37
    dd 0x2c4a4a41    ; 02c04: v_max_num_f32_e32 v37, s65, v37
    dd 0x10f22a42    ; 02c08: v_mul_f32_e32 v121, s66, v21
    dd 0x7ef24b79    ; 02c0c: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02c10: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02c14: v_rcp_f32_e32 v121, v121
    dd 0x102af315    ; 02c18: v_mul_f32_e32 v21, v21, v121
    dd 0x102a4b15    ; 02c1c: v_mul_f32_e32 v21, v21, v37
    dd 0x102af115    ; 02c20: v_mul_f32_e32 v21, v21, v120
    dd 0x32f22a90    ; 02c24: v_lshrrev_b32_e32 v121, 16, v21
    dd 0x36f2f281    ; 02c28: v_and_b32_e32 v121, 1, v121
    dd 0x4a2a2a43    ; 02c2c: v_add_nc_u32_e32 v21, s67, v21
    dd 0x4a2a2b79    ; 02c30: v_add_nc_u32_e32 v21, v121, v21
    dd 0x362a2a44    ; 02c34: v_and_b32_e32 v21, s68, v21
    dd 0x2a3a3a40    ; 02c38: v_min_num_f32_e32 v29, s64, v29
    dd 0x2a5a5a40    ; 02c3c: v_min_num_f32_e32 v45, s64, v45
    dd 0x2c5a5a41    ; 02c40: v_max_num_f32_e32 v45, s65, v45
    dd 0x10f23a42    ; 02c44: v_mul_f32_e32 v121, s66, v29
    dd 0x7ef24b79    ; 02c48: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02c4c: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02c50: v_rcp_f32_e32 v121, v121
    dd 0x103af31d    ; 02c54: v_mul_f32_e32 v29, v29, v121
    dd 0x103a5b1d    ; 02c58: v_mul_f32_e32 v29, v29, v45
    dd 0x103af11d    ; 02c5c: v_mul_f32_e32 v29, v29, v120
    dd 0x32f23a90    ; 02c60: v_lshrrev_b32_e32 v121, 16, v29
    dd 0x36f2f281    ; 02c64: v_and_b32_e32 v121, 1, v121
    dd 0x4a3a3a43    ; 02c68: v_add_nc_u32_e32 v29, s67, v29
    dd 0x4a3a3b79    ; 02c6c: v_add_nc_u32_e32 v29, v121, v29
    dd 0x363a3a44    ; 02c70: v_and_b32_e32 v29, s68, v29
    dd 0x36f22a45    ; 02c74: v_and_b32_e32 v121, s69, v21
    dd 0x36f43a45    ; 02c78: v_and_b32_e32 v122, s69, v29
    dd 0x2cf2f579    ; 02c7c: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 02c80: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 02c88: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 02c90: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 02c98: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 02ca0: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 02ca4: v_mul_f32_e32 v123, s71, v123
    dd 0x32caf697    ; 02ca8: v_lshrrev_b32_e32 v101, 23, v123
    dd 0x36f6f648    ; 02cac: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 02cb0: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6ca81    ; 02cb4: v_add_nc_u32_e32 v123, 1, v101
    dd 0x02caf765    ; 02cb8: v_cndmask_b32_e32 v101, v101, v123, vcc_lo
    dd 0x7ef60281    ; 02cbc: v_mov_b32_e32 v123, 1
    dd 0x7c92ca81    ; 02cc0: v_cmp_lt_u32_e32 vcc_lo, 1, v101
    dd 0x02cacb7b    ; 02cc4: v_cndmask_b32_e32 v101, v123, v101, vcc_lo
    dd 0x7ef60249    ; 02cc8: v_mov_b32_e32 v123, s73
    dd 0x7c92ca49    ; 02ccc: v_cmp_lt_u32_e32 vcc_lo, s73, v101
    dd 0x02caf765    ; 02cd0: v_cndmask_b32_e32 v101, v101, v123, vcc_lo
    dd 0x4cf4ca49    ; 02cd4: v_sub_nc_u32_e32 v122, s73, v101
    dd 0x30f4f497    ; 02cd8: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f62b7a    ; 02cdc: v_mul_f32_e32 v123, v122, v21
    dd 0x2af6f64a    ; 02ce0: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02ce4: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02ce8: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02cf0: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02cf8: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690055, 0x0202f97b    ; 02d00: v_cvt_pk_fp8_f32 v85.l, v123, v124
    dd 0xd7694055, 0x0202fd7d    ; 02d08: v_cvt_pk_fp8_f32 v85.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f63b7a    ; 02d10: v_mul_f32_e32 v123, v122, v29
    dd 0x2af6f64a    ; 02d14: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02d18: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02d1c: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02d24: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02d2c: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769005d, 0x0202f97b    ; 02d34: v_cvt_pk_fp8_f32 v93.l, v123, v124
    dd 0xd769405d, 0x0202fd7d    ; 02d3c: v_cvt_pk_fp8_f32 v93.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0085    ; 02d44: v_add_nc_u32_e32 v127, 5, v128
    dd 0xd72c006d, 0x00003b7f    ; 02d48: v_mul_lo_u32 v109, v127, s29
    dd 0x4ada036d    ; 02d50: v_add_nc_u32_e32 v109, v109, v1
    dd 0xd72c0075, 0x00003d7f    ; 02d54: v_mul_lo_u32 v117, v127, s30
    dd 0xbf0a3b86    ; 02d5c: s_cmp_lt_u32 6, s59
    dd 0xbfa100c4    ; 02d60: s_cbranch_scc0 196
    dd 0x804d863a    ; 02d64: s_add_co_u32 s77, s58, 6
    dd 0xd760004c, 0x02009b07    ; 02d68: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 02d70: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 02d74: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 02d7c: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 02d80: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 02d84: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a2c2c40    ; 02d88: v_min_num_f32_e32 v22, s64, v22
    dd 0x2a4c4c40    ; 02d8c: v_min_num_f32_e32 v38, s64, v38
    dd 0x2c4c4c41    ; 02d90: v_max_num_f32_e32 v38, s65, v38
    dd 0x10f22c42    ; 02d94: v_mul_f32_e32 v121, s66, v22
    dd 0x7ef24b79    ; 02d98: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02d9c: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02da0: v_rcp_f32_e32 v121, v121
    dd 0x102cf316    ; 02da4: v_mul_f32_e32 v22, v22, v121
    dd 0x102c4d16    ; 02da8: v_mul_f32_e32 v22, v22, v38
    dd 0x102cf116    ; 02dac: v_mul_f32_e32 v22, v22, v120
    dd 0x32f22c90    ; 02db0: v_lshrrev_b32_e32 v121, 16, v22
    dd 0x36f2f281    ; 02db4: v_and_b32_e32 v121, 1, v121
    dd 0x4a2c2c43    ; 02db8: v_add_nc_u32_e32 v22, s67, v22
    dd 0x4a2c2d79    ; 02dbc: v_add_nc_u32_e32 v22, v121, v22
    dd 0x362c2c44    ; 02dc0: v_and_b32_e32 v22, s68, v22
    dd 0x2a3c3c40    ; 02dc4: v_min_num_f32_e32 v30, s64, v30
    dd 0x2a5c5c40    ; 02dc8: v_min_num_f32_e32 v46, s64, v46
    dd 0x2c5c5c41    ; 02dcc: v_max_num_f32_e32 v46, s65, v46
    dd 0x10f23c42    ; 02dd0: v_mul_f32_e32 v121, s66, v30
    dd 0x7ef24b79    ; 02dd4: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02dd8: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02ddc: v_rcp_f32_e32 v121, v121
    dd 0x103cf31e    ; 02de0: v_mul_f32_e32 v30, v30, v121
    dd 0x103c5d1e    ; 02de4: v_mul_f32_e32 v30, v30, v46
    dd 0x103cf11e    ; 02de8: v_mul_f32_e32 v30, v30, v120
    dd 0x32f23c90    ; 02dec: v_lshrrev_b32_e32 v121, 16, v30
    dd 0x36f2f281    ; 02df0: v_and_b32_e32 v121, 1, v121
    dd 0x4a3c3c43    ; 02df4: v_add_nc_u32_e32 v30, s67, v30
    dd 0x4a3c3d79    ; 02df8: v_add_nc_u32_e32 v30, v121, v30
    dd 0x363c3c44    ; 02dfc: v_and_b32_e32 v30, s68, v30
    dd 0x36f22c45    ; 02e00: v_and_b32_e32 v121, s69, v22
    dd 0x36f43c45    ; 02e04: v_and_b32_e32 v122, s69, v30
    dd 0x2cf2f579    ; 02e08: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 02e0c: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 02e14: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 02e1c: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 02e24: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 02e2c: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 02e30: v_mul_f32_e32 v123, s71, v123
    dd 0x32ccf697    ; 02e34: v_lshrrev_b32_e32 v102, 23, v123
    dd 0x36f6f648    ; 02e38: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 02e3c: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6cc81    ; 02e40: v_add_nc_u32_e32 v123, 1, v102
    dd 0x02ccf766    ; 02e44: v_cndmask_b32_e32 v102, v102, v123, vcc_lo
    dd 0x7ef60281    ; 02e48: v_mov_b32_e32 v123, 1
    dd 0x7c92cc81    ; 02e4c: v_cmp_lt_u32_e32 vcc_lo, 1, v102
    dd 0x02cccd7b    ; 02e50: v_cndmask_b32_e32 v102, v123, v102, vcc_lo
    dd 0x7ef60249    ; 02e54: v_mov_b32_e32 v123, s73
    dd 0x7c92cc49    ; 02e58: v_cmp_lt_u32_e32 vcc_lo, s73, v102
    dd 0x02ccf766    ; 02e5c: v_cndmask_b32_e32 v102, v102, v123, vcc_lo
    dd 0x4cf4cc49    ; 02e60: v_sub_nc_u32_e32 v122, s73, v102
    dd 0x30f4f497    ; 02e64: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f62d7a    ; 02e68: v_mul_f32_e32 v123, v122, v22
    dd 0x2af6f64a    ; 02e6c: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02e70: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02e74: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02e7c: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02e84: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690056, 0x0202f97b    ; 02e8c: v_cvt_pk_fp8_f32 v86.l, v123, v124
    dd 0xd7694056, 0x0202fd7d    ; 02e94: v_cvt_pk_fp8_f32 v86.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f63d7a    ; 02e9c: v_mul_f32_e32 v123, v122, v30
    dd 0x2af6f64a    ; 02ea0: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02ea4: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 02ea8: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 02eb0: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 02eb8: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769005e, 0x0202f97b    ; 02ec0: v_cvt_pk_fp8_f32 v94.l, v123, v124
    dd 0xd769405e, 0x0202fd7d    ; 02ec8: v_cvt_pk_fp8_f32 v94.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0086    ; 02ed0: v_add_nc_u32_e32 v127, 6, v128
    dd 0xd72c006e, 0x00003b7f    ; 02ed4: v_mul_lo_u32 v110, v127, s29
    dd 0x4adc036e    ; 02edc: v_add_nc_u32_e32 v110, v110, v1
    dd 0xd72c0076, 0x00003d7f    ; 02ee0: v_mul_lo_u32 v118, v127, s30
    dd 0xbf0a3b87    ; 02ee8: s_cmp_lt_u32 7, s59
    dd 0xbfa10061    ; 02eec: s_cbranch_scc0 97
    dd 0x804d873a    ; 02ef0: s_add_co_u32 s77, s58, 7
    dd 0xd760004c, 0x02009b07    ; 02ef4: v_readlane_b32 s76, v7, s77
    dd 0x804d884d    ; 02efc: s_add_co_u32 s77, s77, 8
    dd 0xd760004d, 0x02009b07    ; 02f00: v_readlane_b32 s77, v7, s77
    dd 0x7ef2024d    ; 02f08: v_mov_b32_e32 v121, s77
    dd 0x7c9a0480    ; 02f0c: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02f0f24c    ; 02f10: v_cndmask_b32_e32 v120, s76, v121, vcc_lo
    dd 0x2a2e2e40    ; 02f14: v_min_num_f32_e32 v23, s64, v23
    dd 0x2a4e4e40    ; 02f18: v_min_num_f32_e32 v39, s64, v39
    dd 0x2c4e4e41    ; 02f1c: v_max_num_f32_e32 v39, s65, v39
    dd 0x10f22e42    ; 02f20: v_mul_f32_e32 v121, s66, v23
    dd 0x7ef24b79    ; 02f24: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02f28: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02f2c: v_rcp_f32_e32 v121, v121
    dd 0x102ef317    ; 02f30: v_mul_f32_e32 v23, v23, v121
    dd 0x102e4f17    ; 02f34: v_mul_f32_e32 v23, v23, v39
    dd 0x102ef117    ; 02f38: v_mul_f32_e32 v23, v23, v120
    dd 0x32f22e90    ; 02f3c: v_lshrrev_b32_e32 v121, 16, v23
    dd 0x36f2f281    ; 02f40: v_and_b32_e32 v121, 1, v121
    dd 0x4a2e2e43    ; 02f44: v_add_nc_u32_e32 v23, s67, v23
    dd 0x4a2e2f79    ; 02f48: v_add_nc_u32_e32 v23, v121, v23
    dd 0x362e2e44    ; 02f4c: v_and_b32_e32 v23, s68, v23
    dd 0x2a3e3e40    ; 02f50: v_min_num_f32_e32 v31, s64, v31
    dd 0x2a5e5e40    ; 02f54: v_min_num_f32_e32 v47, s64, v47
    dd 0x2c5e5e41    ; 02f58: v_max_num_f32_e32 v47, s65, v47
    dd 0x10f23e42    ; 02f5c: v_mul_f32_e32 v121, s66, v31
    dd 0x7ef24b79    ; 02f60: v_exp_f32_e32 v121, v121
    dd 0x06f2f2f2    ; 02f64: v_add_f32_e32 v121, 1.0, v121
    dd 0x7ef25579    ; 02f68: v_rcp_f32_e32 v121, v121
    dd 0x103ef31f    ; 02f6c: v_mul_f32_e32 v31, v31, v121
    dd 0x103e5f1f    ; 02f70: v_mul_f32_e32 v31, v31, v47
    dd 0x103ef11f    ; 02f74: v_mul_f32_e32 v31, v31, v120
    dd 0x32f23e90    ; 02f78: v_lshrrev_b32_e32 v121, 16, v31
    dd 0x36f2f281    ; 02f7c: v_and_b32_e32 v121, 1, v121
    dd 0x4a3e3e43    ; 02f80: v_add_nc_u32_e32 v31, s67, v31
    dd 0x4a3e3f79    ; 02f84: v_add_nc_u32_e32 v31, v121, v31
    dd 0x363e3e44    ; 02f88: v_and_b32_e32 v31, s68, v31
    dd 0x36f22e45    ; 02f8c: v_and_b32_e32 v121, s69, v23
    dd 0x36f43e45    ; 02f90: v_and_b32_e32 v122, s69, v31
    dd 0x2cf2f579    ; 02f94: v_max_num_f32_e32 v121, v121, v122
    dd 0x2cf2f2fa, 0xff00b179    ; 02f98: v_max_num_f32_dpp v121, v121, v121 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff004e79    ; 02fa0: v_max_num_f32_dpp v121, v121, v121 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016479    ; 02fa8: v_max_num_f32_dpp v121, v121, v121 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cf2f2fa, 0xff016879    ; 02fb0: v_max_num_f32_dpp v121, v121, v121 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cf6f246    ; 02fb8: v_max_num_f32_e32 v123, s70, v121
    dd 0x10f6f647    ; 02fbc: v_mul_f32_e32 v123, s71, v123
    dd 0x32cef697    ; 02fc0: v_lshrrev_b32_e32 v103, 23, v123
    dd 0x36f6f648    ; 02fc4: v_and_b32_e32 v123, s72, v123
    dd 0x7c9af680    ; 02fc8: v_cmp_ne_u32_e32 vcc_lo, 0, v123
    dd 0x4af6ce81    ; 02fcc: v_add_nc_u32_e32 v123, 1, v103
    dd 0x02cef767    ; 02fd0: v_cndmask_b32_e32 v103, v103, v123, vcc_lo
    dd 0x7ef60281    ; 02fd4: v_mov_b32_e32 v123, 1
    dd 0x7c92ce81    ; 02fd8: v_cmp_lt_u32_e32 vcc_lo, 1, v103
    dd 0x02cecf7b    ; 02fdc: v_cndmask_b32_e32 v103, v123, v103, vcc_lo
    dd 0x7ef60249    ; 02fe0: v_mov_b32_e32 v123, s73
    dd 0x7c92ce49    ; 02fe4: v_cmp_lt_u32_e32 vcc_lo, s73, v103
    dd 0x02cef767    ; 02fe8: v_cndmask_b32_e32 v103, v103, v123, vcc_lo
    dd 0x4cf4ce49    ; 02fec: v_sub_nc_u32_e32 v122, s73, v103
    dd 0x30f4f497    ; 02ff0: v_lshlrev_b32_e32 v122, 23, v122
    dd 0x10f62f7a    ; 02ff4: v_mul_f32_e32 v123, v122, v23
    dd 0x2af6f64a    ; 02ff8: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 02ffc: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 03000: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 03008: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 03010: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690057, 0x0202f97b    ; 03018: v_cvt_pk_fp8_f32 v87.l, v123, v124
    dd 0xd7694057, 0x0202fd7d    ; 03020: v_cvt_pk_fp8_f32 v87.h, v125, v126 op_sel:[0,0,1]
    dd 0x10f63f7a    ; 03028: v_mul_f32_e32 v123, v122, v31
    dd 0x2af6f64a    ; 0302c: v_min_num_f32_e32 v123, s74, v123
    dd 0x2cf6f64b    ; 03030: v_max_num_f32_e32 v123, s75, v123
    dd 0x7ef802fa, 0xff00b17b    ; 03034: v_mov_b32_dpp v124, v123 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7efa02fa, 0xff004e7b    ; 0303c: v_mov_b32_dpp v125, v123 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7efc02fa, 0xff001b7b    ; 03044: v_mov_b32_dpp v126, v123 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769005f, 0x0202f97b    ; 0304c: v_cvt_pk_fp8_f32 v95.l, v123, v124
    dd 0xd769405f, 0x0202fd7d    ; 03054: v_cvt_pk_fp8_f32 v95.h, v125, v126 op_sel:[0,0,1]
    dd 0x4aff0087    ; 0305c: v_add_nc_u32_e32 v127, 7, v128
    dd 0xd72c006f, 0x00003b7f    ; 03060: v_mul_lo_u32 v111, v127, s29
    dd 0x4ade036f    ; 03068: v_add_nc_u32_e32 v111, v111, v1
    dd 0xd72c0077, 0x00003d7f    ; 0306c: v_mul_lo_u32 v119, v127, s30
    dd 0x8450843c    ; 03074: s_lshl_b32 s80, s60, 4
    dd 0x964c1d50    ; 03078: s_mul_i32 s76, s80, s29
    dd 0x96cd1d50    ; 0307c: s_mul_hi_u32 s77, s80, s29
    dd 0x964e1e50    ; 03080: s_mul_i32 s78, s80, s30
    dd 0x96cf1e50    ; 03084: s_mul_hi_u32 s79, s80, s30
    dd 0x8450852e    ; 03088: s_lshl_b32 s80, s46, 5
    dd 0x804c504c    ; 0308c: s_add_co_u32 s76, s76, s80
    dd 0x824d804d    ; 03090: s_add_co_ci_u32 s77, s77, 0
    dd 0x804c164c    ; 03094: s_add_co_u32 s76, s76, s22
    dd 0x824d174d    ; 03098: s_add_co_ci_u32 s77, s77, s23
    dd 0x804e2e4e    ; 0309c: s_add_co_u32 s78, s78, s46
    dd 0x824f804f    ; 030a0: s_add_co_ci_u32 s79, s79, 0
    dd 0x804e184e    ; 030a4: s_add_co_u32 s78, s78, s24
    dd 0x824f194f    ; 030a8: s_add_co_ci_u32 s79, s79, s25
    dd 0xbf0a883b    ; 030ac: s_cmp_lt_u32 s59, 8
    dd 0x9850883b    ; 030b0: s_cselect_b32 s80, s59, 8
    dd 0x80d1883b    ; 030b4: s_sub_co_u32 s81, s59, 8
    dd 0xbf0a883b    ; 030b8: s_cmp_lt_u32 s59, 8
    dd 0x98515180    ; 030bc: s_cselect_b32 s81, 0, s81
    dd 0xbf880f9f    ; 030c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0x11111111    ; 030c4: s_mov_b32 exec_lo, 0x11111111
    dd 0xbf0a5080    ; 030cc: s_cmp_lt_u32 0, s80
    dd 0xbfa10066    ; 030d0: s_cbranch_scc0 102
    dd 0xbf068051    ; 030d4: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 030d8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 030dc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 030e0: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x28000000, 0x00000068    ; 030e8: global_store_b32 v104, v80, s[76:77]
    dd 0xee06804c, 0x2c000000, 0x00001068    ; 030f4: global_store_b32 v104, v88, s[76:77] offset:16
    dd 0xbf0a5081    ; 03100: s_cmp_lt_u32 1, s80
    dd 0xbfa10059    ; 03104: s_cbranch_scc0 89
    dd 0xbf068151    ; 03108: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 0310c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03110: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 03114: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x28800000, 0x00000069    ; 0311c: global_store_b32 v105, v81, s[76:77]
    dd 0xee06804c, 0x2c800000, 0x00001069    ; 03128: global_store_b32 v105, v89, s[76:77] offset:16
    dd 0xbf0a5082    ; 03134: s_cmp_lt_u32 2, s80
    dd 0xbfa1004c    ; 03138: s_cbranch_scc0 76
    dd 0xbf068251    ; 0313c: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 03140: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03144: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 03148: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x29000000, 0x0000006a    ; 03150: global_store_b32 v106, v82, s[76:77]
    dd 0xee06804c, 0x2d000000, 0x0000106a    ; 0315c: global_store_b32 v106, v90, s[76:77] offset:16
    dd 0xbf0a5083    ; 03168: s_cmp_lt_u32 3, s80
    dd 0xbfa1003f    ; 0316c: s_cbranch_scc0 63
    dd 0xbf068351    ; 03170: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 03174: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03178: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 0317c: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x29800000, 0x0000006b    ; 03184: global_store_b32 v107, v83, s[76:77]
    dd 0xee06804c, 0x2d800000, 0x0000106b    ; 03190: global_store_b32 v107, v91, s[76:77] offset:16
    dd 0xbf0a5084    ; 0319c: s_cmp_lt_u32 4, s80
    dd 0xbfa10032    ; 031a0: s_cbranch_scc0 50
    dd 0xbf068451    ; 031a4: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 031a8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 031ac: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 031b0: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x2a000000, 0x0000006c    ; 031b8: global_store_b32 v108, v84, s[76:77]
    dd 0xee06804c, 0x2e000000, 0x0000106c    ; 031c4: global_store_b32 v108, v92, s[76:77] offset:16
    dd 0xbf0a5085    ; 031d0: s_cmp_lt_u32 5, s80
    dd 0xbfa10025    ; 031d4: s_cbranch_scc0 37
    dd 0xbf068551    ; 031d8: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 031dc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 031e0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 031e4: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x2a800000, 0x0000006d    ; 031ec: global_store_b32 v109, v85, s[76:77]
    dd 0xee06804c, 0x2e800000, 0x0000106d    ; 031f8: global_store_b32 v109, v93, s[76:77] offset:16
    dd 0xbf0a5086    ; 03204: s_cmp_lt_u32 6, s80
    dd 0xbfa10018    ; 03208: s_cbranch_scc0 24
    dd 0xbf068651    ; 0320c: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 03210: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03214: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 03218: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x2b000000, 0x0000006e    ; 03220: global_store_b32 v110, v86, s[76:77]
    dd 0xee06804c, 0x2f000000, 0x0000106e    ; 0322c: global_store_b32 v110, v94, s[76:77] offset:16
    dd 0xbf0a5087    ; 03238: s_cmp_lt_u32 7, s80
    dd 0xbfa1000b    ; 0323c: s_cbranch_scc0 11
    dd 0xbf068751    ; 03240: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 03244: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03248: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 0324c: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x2b800000, 0x0000006f    ; 03254: global_store_b32 v111, v87, s[76:77]
    dd 0xee06804c, 0x2f800000, 0x0000106f    ; 03260: global_store_b32 v111, v95, s[76:77] offset:16
    dd 0xbfc50000    ; 0326c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00010001    ; 03270: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 03278: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 0327c: s_cbranch_scc0 78
    dd 0xbf068051    ; 03280: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 03284: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03288: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 0328c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x30000000, 0x00000070    ; 03294: global_store_b8 v112, v96, s[78:79]
    dd 0xbf0a5081    ; 032a0: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 032a4: s_cbranch_scc0 68
    dd 0xbf068151    ; 032a8: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 032ac: s_cbranch_scc0 3
    dd 0xbfc50000    ; 032b0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 032b4: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x30800000, 0x00000071    ; 032bc: global_store_b8 v113, v97, s[78:79]
    dd 0xbf0a5082    ; 032c8: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 032cc: s_cbranch_scc0 58
    dd 0xbf068251    ; 032d0: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 032d4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 032d8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 032dc: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x31000000, 0x00000072    ; 032e4: global_store_b8 v114, v98, s[78:79]
    dd 0xbf0a5083    ; 032f0: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 032f4: s_cbranch_scc0 48
    dd 0xbf068351    ; 032f8: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 032fc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03300: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 03304: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x31800000, 0x00000073    ; 0330c: global_store_b8 v115, v99, s[78:79]
    dd 0xbf0a5084    ; 03318: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 0331c: s_cbranch_scc0 38
    dd 0xbf068451    ; 03320: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 03324: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03328: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 0332c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x32000000, 0x00000074    ; 03334: global_store_b8 v116, v100, s[78:79]
    dd 0xbf0a5085    ; 03340: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 03344: s_cbranch_scc0 28
    dd 0xbf068551    ; 03348: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 0334c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03350: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 03354: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x32800000, 0x00000075    ; 0335c: global_store_b8 v117, v101, s[78:79]
    dd 0xbf0a5086    ; 03368: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 0336c: s_cbranch_scc0 18
    dd 0xbf068651    ; 03370: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 03374: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03378: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 0337c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x33000000, 0x00000076    ; 03384: global_store_b8 v118, v102, s[78:79]
    dd 0xbf0a5087    ; 03390: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 03394: s_cbranch_scc0 8
    dd 0xbf068751    ; 03398: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 0339c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 033a0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 033a4: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x33800000, 0x00000077    ; 033ac: global_store_b8 v119, v103, s[78:79]
    dd 0xbfc50000    ; 033b8: s_wait_xcnt 0x0
    dd 0xbf068039    ; 033bc: s_cmp_eq_u32 s57, 0
    dd 0xbfa200b3    ; 033c0: s_cbranch_scc1 179
    dd 0xbefe00ff, 0x00010001    ; 033c4: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 033cc: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 033d0: s_cbranch_scc0 78
    dd 0xbf068051    ; 033d4: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 033d8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 033dc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 033e0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000170    ; 033e8: global_store_b16 v112, v131, s[78:79] offset:1
    dd 0xbf0a5081    ; 033f4: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 033f8: s_cbranch_scc0 68
    dd 0xbf068151    ; 033fc: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 03400: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03404: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 03408: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000171    ; 03410: global_store_b16 v113, v131, s[78:79] offset:1
    dd 0xbf0a5082    ; 0341c: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 03420: s_cbranch_scc0 58
    dd 0xbf068251    ; 03424: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 03428: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0342c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 03430: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000172    ; 03438: global_store_b16 v114, v131, s[78:79] offset:1
    dd 0xbf0a5083    ; 03444: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 03448: s_cbranch_scc0 48
    dd 0xbf068351    ; 0344c: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 03450: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03454: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 03458: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000173    ; 03460: global_store_b16 v115, v131, s[78:79] offset:1
    dd 0xbf0a5084    ; 0346c: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 03470: s_cbranch_scc0 38
    dd 0xbf068451    ; 03474: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 03478: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0347c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 03480: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000174    ; 03488: global_store_b16 v116, v131, s[78:79] offset:1
    dd 0xbf0a5085    ; 03494: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 03498: s_cbranch_scc0 28
    dd 0xbf068551    ; 0349c: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 034a0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 034a4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 034a8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000175    ; 034b0: global_store_b16 v117, v131, s[78:79] offset:1
    dd 0xbf0a5086    ; 034bc: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 034c0: s_cbranch_scc0 18
    dd 0xbf068651    ; 034c4: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 034c8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 034cc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 034d0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000176    ; 034d8: global_store_b16 v118, v131, s[78:79] offset:1
    dd 0xbf0a5087    ; 034e4: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 034e8: s_cbranch_scc0 8
    dd 0xbf068751    ; 034ec: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 034f0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 034f4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 034f8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x41800000, 0x00000177    ; 03500: global_store_b16 v119, v131, s[78:79] offset:1
    dd 0xbfc50000    ; 0350c: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 03510: s_mov_b32 exec_lo, -1
    dd 0xbf88ff83    ; 03514: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 03518: s_wait_xcnt 0x0
    dd 0x4d080306    ; 0351c: v_sub_nc_u32_e32 v132, v6, v1
    dd 0x4ad10968    ; 03520: v_add_nc_u32_e32 v104, v104, v132
    dd 0x4ad30969    ; 03524: v_add_nc_u32_e32 v105, v105, v132
    dd 0x4ad5096a    ; 03528: v_add_nc_u32_e32 v106, v106, v132
    dd 0x4ad7096b    ; 0352c: v_add_nc_u32_e32 v107, v107, v132
    dd 0x4ad9096c    ; 03530: v_add_nc_u32_e32 v108, v108, v132
    dd 0x4adb096d    ; 03534: v_add_nc_u32_e32 v109, v109, v132
    dd 0x4add096e    ; 03538: v_add_nc_u32_e32 v110, v110, v132
    dd 0x4adf096f    ; 0353c: v_add_nc_u32_e32 v111, v111, v132
    dd 0xbf880f9f    ; 03540: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0xffffffff    ; 03544: s_mov_b32 exec_lo, lit(0xffffffff)
    dd 0xbf0a5080    ; 0354c: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 03550: s_cbranch_scc0 78
    dd 0xbf068051    ; 03554: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 03558: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0355c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 03560: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x00002068    ; 03568: global_store_b32 v104, v130, s[76:77] offset:32
    dd 0xbf0a5081    ; 03574: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 03578: s_cbranch_scc0 68
    dd 0xbf068151    ; 0357c: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 03580: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03584: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 03588: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x00002069    ; 03590: global_store_b32 v105, v130, s[76:77] offset:32
    dd 0xbf0a5082    ; 0359c: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 035a0: s_cbranch_scc0 58
    dd 0xbf068251    ; 035a4: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 035a8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 035ac: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 035b0: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x0000206a    ; 035b8: global_store_b32 v106, v130, s[76:77] offset:32
    dd 0xbf0a5083    ; 035c4: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 035c8: s_cbranch_scc0 48
    dd 0xbf068351    ; 035cc: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 035d0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 035d4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 035d8: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x0000206b    ; 035e0: global_store_b32 v107, v130, s[76:77] offset:32
    dd 0xbf0a5084    ; 035ec: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 035f0: s_cbranch_scc0 38
    dd 0xbf068451    ; 035f4: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 035f8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 035fc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 03600: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x0000206c    ; 03608: global_store_b32 v108, v130, s[76:77] offset:32
    dd 0xbf0a5085    ; 03614: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 03618: s_cbranch_scc0 28
    dd 0xbf068551    ; 0361c: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 03620: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03624: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 03628: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x0000206d    ; 03630: global_store_b32 v109, v130, s[76:77] offset:32
    dd 0xbf0a5086    ; 0363c: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 03640: s_cbranch_scc0 18
    dd 0xbf068651    ; 03644: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 03648: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0364c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 03650: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x0000206e    ; 03658: global_store_b32 v110, v130, s[76:77] offset:32
    dd 0xbf0a5087    ; 03664: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 03668: s_cbranch_scc0 8
    dd 0xbf068751    ; 0366c: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 03670: s_cbranch_scc0 3
    dd 0xbfc50000    ; 03674: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 03678: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x41000000, 0x0000206f    ; 03680: global_store_b32 v111, v130, s[76:77] offset:32
    dd 0xbfc50000    ; 0368c: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 03690: s_mov_b32 exec_lo, -1
    dd 0x803e813e    ; 03694: s_add_co_u32 s62, s62, 1
    dd 0xbf0a243e    ; 03698: s_cmp_lt_u32 s62, s36
    dd 0xbfa10028    ; 0369c: s_cbranch_scc0 40
    dd 0xbf88ff83    ; 036a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbfc50000    ; 036a4: s_wait_xcnt 0x0
    dd 0xbf06813e    ; 036a8: s_cmp_eq_u32 s62, 1
    dd 0xbfa10024    ; 036ac: s_cbranch_scc0 36
    dd 0xbebb0031    ; 036b0: s_mov_b32 s59, s49
    dd 0xbebc0035    ; 036b4: s_mov_b32 s60, s53
    dd 0xbeba0090    ; 036b8: s_mov_b32 s58, 16
    dd 0x7e200330    ; 036bc: v_mov_b32_e32 v16, v48
    dd 0x7e220331    ; 036c0: v_mov_b32_e32 v17, v49
    dd 0x7e240332    ; 036c4: v_mov_b32_e32 v18, v50
    dd 0x7e260333    ; 036c8: v_mov_b32_e32 v19, v51
    dd 0x7e280334    ; 036cc: v_mov_b32_e32 v20, v52
    dd 0x7e2a0335    ; 036d0: v_mov_b32_e32 v21, v53
    dd 0x7e2c0336    ; 036d4: v_mov_b32_e32 v22, v54
    dd 0x7e2e0337    ; 036d8: v_mov_b32_e32 v23, v55
    dd 0x7e300338    ; 036dc: v_mov_b32_e32 v24, v56
    dd 0x7e320339    ; 036e0: v_mov_b32_e32 v25, v57
    dd 0x7e34033a    ; 036e4: v_mov_b32_e32 v26, v58
    dd 0x7e36033b    ; 036e8: v_mov_b32_e32 v27, v59
    dd 0x7e38033c    ; 036ec: v_mov_b32_e32 v28, v60
    dd 0x7e3a033d    ; 036f0: v_mov_b32_e32 v29, v61
    dd 0x7e3c033e    ; 036f4: v_mov_b32_e32 v30, v62
    dd 0x7e3e033f    ; 036f8: v_mov_b32_e32 v31, v63
    dd 0x7e400340    ; 036fc: v_mov_b32_e32 v32, v64
    dd 0x7e420341    ; 03700: v_mov_b32_e32 v33, v65
    dd 0x7e440342    ; 03704: v_mov_b32_e32 v34, v66
    dd 0x7e460343    ; 03708: v_mov_b32_e32 v35, v67
    dd 0x7e480344    ; 0370c: v_mov_b32_e32 v36, v68
    dd 0x7e4a0345    ; 03710: v_mov_b32_e32 v37, v69
    dd 0x7e4c0346    ; 03714: v_mov_b32_e32 v38, v70
    dd 0x7e4e0347    ; 03718: v_mov_b32_e32 v39, v71
    dd 0x7e500348    ; 0371c: v_mov_b32_e32 v40, v72
    dd 0x7e520349    ; 03720: v_mov_b32_e32 v41, v73
    dd 0x7e54034a    ; 03724: v_mov_b32_e32 v42, v74
    dd 0x7e56034b    ; 03728: v_mov_b32_e32 v43, v75
    dd 0x7e58034c    ; 0372c: v_mov_b32_e32 v44, v76
    dd 0x7e5a034d    ; 03730: v_mov_b32_e32 v45, v77
    dd 0x7e5c034e    ; 03734: v_mov_b32_e32 v46, v78
    dd 0x7e5e034f    ; 03738: v_mov_b32_e32 v47, v79
    dd 0xbfa0fb34    ; 0373c: s_branch 64308
    dd 0xbfc10000    ; 03740: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 03744: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 03748: s_endpgm
