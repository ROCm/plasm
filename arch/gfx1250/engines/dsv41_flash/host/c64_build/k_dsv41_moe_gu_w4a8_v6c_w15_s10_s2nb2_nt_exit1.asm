; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Expert gate/up projection, two slots, two buffers, epilogue row early exit.
; LDS 57344 B, kernarg 112 B, code 7780 B.
bits 64

    db 0x00, 0xe0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x70, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd0, 0x03, 0x00, 0x00
    db 0x07, 0x00, 0x0f, 0xe0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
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
    dd 0x3602008f    ; 00050: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 00054: v_lshrrev_b32_e32 v2, 4, v0
    dd 0xbec400ff, 0x00001400    ; 00058: s_mov_b32 s68, 0x1400
    dd 0xbf06441b    ; 00060: s_cmp_eq_u32 s27, s68
    dd 0xbfa1077c    ; 00064: s_cbranch_scc0 1916
    dd 0xbf108022    ; 00068: s_cmp_eq_u64 s[34:35], 0
    dd 0xbfa20003    ; 0006c: s_cbranch_scc1 3
    dd 0xf4400691, 0xf8000000    ; 00070: s_load_b32 s26, s[34:35], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 00078: s_wait_kmcnt 0x0
    dd 0xbf06c11a    ; 0007c: s_cmp_eq_u32 s26, -1
    dd 0xbfa20775    ; 00080: s_cbranch_scc1 1909
    dd 0xbec500ff, 0xaaaaaaab    ; 00084: s_mov_b32 s69, 0xaaaaaaab
    dd 0x96ac4502    ; 0008c: s_mul_hi_u32 s44, s2, s69
    dd 0xbec400ff, 0x00000240    ; 00090: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 00098: s_cmp_eq_u32 s28, s68
    dd 0xbfa10003    ; 0009c: s_cbranch_scc0 3
    dd 0xbeb90083    ; 000a0: s_mov_b32 s57, 3
    dd 0x852c812c    ; 000a4: s_lshr_b32 s44, s44, 1
    dd 0xbfa00006    ; 000a8: s_branch 6
    dd 0xbec400ff, 0x00000900    ; 000ac: s_mov_b32 s68, 0x900
    dd 0xbf06441c    ; 000b4: s_cmp_eq_u32 s28, s68
    dd 0xbfa10767    ; 000b8: s_cbranch_scc0 1895
    dd 0xbeb9008c    ; 000bc: s_mov_b32 s57, 12
    dd 0x852c832c    ; 000c0: s_lshr_b32 s44, s44, 3
    dd 0xbf0a1a2c    ; 000c4: s_cmp_lt_u32 s44, s26
    dd 0xbfa10763    ; 000c8: s_cbranch_scc0 1891
    dd 0x9644392c    ; 000cc: s_mul_i32 s68, s44, s57
    dd 0x80ae4402    ; 000d0: s_sub_co_u32 s46, s2, s68
    dd 0x962e862e    ; 000d4: s_mul_i32 s46, s46, 6
    dd 0x802e032e    ; 000d8: s_add_co_u32 s46, s46, s3
    dd 0x842f812e    ; 000dc: s_lshl_b32 s47, s46, 1
    dd 0xbec400ff, 0x000000d0    ; 000e0: s_mov_b32 s68, 0xd0
    dd 0x9646442c    ; 000e8: s_mul_i32 s70, s44, s68
    dd 0x96c7442c    ; 000ec: s_mul_hi_u32 s71, s44, s68
    dd 0x80144614    ; 000f0: s_add_co_u32 s20, s20, s70
    dd 0x82154715    ; 000f4: s_add_co_ci_u32 s21, s21, s71
    dd 0xf4004c0a, 0xf8000000    ; 000f8: s_load_b128 s[48:51], s[20:21], 0x0
    dd 0xbfc70000    ; 00100: s_wait_kmcnt 0x0
    dd 0xbead0030    ; 00104: s_mov_b32 s45, s48
    dd 0xbea40031    ; 00108: s_mov_b32 s36, s49
    dd 0xbea50032    ; 0010c: s_mov_b32 s37, s50
    dd 0xbeab0024    ; 00110: s_mov_b32 s43, s36
    dd 0xbf06802b    ; 00114: s_cmp_eq_u32 s43, 0
    dd 0xbfa2074f    ; 00118: s_cbranch_scc1 1871
    dd 0x300c0282    ; 0011c: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbf880f9f    ; 00120: s_wait_alu depctr_va_vdst(0)
    dd 0xee050014, 0x00000007, 0x00001006    ; 00124: global_load_b32 v7, v6, s[20:21] offset:16
    dd 0xee050014, 0x00000008, 0x00005006    ; 00130: global_load_b32 v8, v6, s[20:21] offset:80
    dd 0xbec400ff, 0x0000a000    ; 0013c: s_mov_b32 s68, 0xa000
    dd 0x9644442f    ; 00144: s_mul_i32 s68, s47, s68
    dd 0x96461f2d    ; 00148: s_mul_i32 s70, s45, s31
    dd 0x96c71f2d    ; 0014c: s_mul_hi_u32 s71, s45, s31
    dd 0x80464446    ; 00150: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 00154: s_add_co_ci_u32 s71, s71, 0
    dd 0x800c460c    ; 00158: s_add_co_u32 s12, s12, s70
    dd 0x820d470d    ; 0015c: s_add_co_ci_u32 s13, s13, s71
    dd 0x80104610    ; 00160: s_add_co_u32 s16, s16, s70
    dd 0x82114711    ; 00164: s_add_co_ci_u32 s17, s17, s71
    dd 0xbec400ff, 0x00000a00    ; 00168: s_mov_b32 s68, 0xa00
    dd 0x9644442f    ; 00170: s_mul_i32 s68, s47, s68
    dd 0x9646202d    ; 00174: s_mul_i32 s70, s45, s32
    dd 0x96c7202d    ; 00178: s_mul_hi_u32 s71, s45, s32
    dd 0x80464446    ; 0017c: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 00180: s_add_co_ci_u32 s71, s71, 0
    dd 0x800e460e    ; 00184: s_add_co_u32 s14, s14, s70
    dd 0x820f470f    ; 00188: s_add_co_ci_u32 s15, s15, s71
    dd 0x80124612    ; 0018c: s_add_co_u32 s18, s18, s70
    dd 0x82134713    ; 00190: s_add_co_ci_u32 s19, s19, s71
    dd 0xbeb800ff, 0x03010200    ; 00194: s_mov_b32 s56, 0x3010200
    dd 0xbecc0081    ; 0019c: s_mov_b32 s76, 1
    dd 0xbed000ff, 0x00020000    ; 001a0: s_mov_b32 s80, 0x20000
    dd 0xbed100ff, 0x02000000    ; 001a8: s_mov_b32 s81, 0x2000000
    dd 0xbed200ff, 0x00010000    ; 001b0: s_mov_b32 s82, 0x10000
    dd 0xbed300ff, 0x02000000    ; 001b8: s_mov_b32 s83, 0x2000000
    dd 0xbed40081    ; 001c0: s_mov_b32 s84, 1
    dd 0xbed500ff, 0x00000200    ; 001c4: s_mov_b32 s85, 0x200
    dd 0xbed600ff, 0x00010000    ; 001cc: s_mov_b32 s86, 0x10000
    dd 0xbed70080    ; 001d4: s_mov_b32 s87, 0
    dd 0xbec400ff, 0x00002000    ; 001d8: s_mov_b32 s68, 0x2000
    dd 0x96584403    ; 001e0: s_mul_i32 s88, s3, s68
    dd 0xbec400ff, 0x00002000    ; 001e4: s_mov_b32 s68, 0x2000
    dd 0x80584458    ; 001ec: s_add_co_u32 s88, s88, s68
    dd 0xbecd0058    ; 001f0: s_mov_b32 s77, s88
    dd 0xbece000c    ; 001f4: s_mov_b32 s78, s12
    dd 0xbecf000d    ; 001f8: s_mov_b32 s79, s13
    dd 0xbec400ff, 0x80000000    ; 001fc: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00204: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00208: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00214: v_nop
    dd 0xbec400ff, 0x00000800    ; 00218: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00220: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 00224: s_mov_b32 s68, 0xa000
    dd 0x804e440c    ; 0022c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00230: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00234: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 0023c: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00240: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0024c: v_nop
    dd 0xbec400ff, 0x00001000    ; 00250: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00258: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 0025c: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 00264: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00268: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 0026c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00274: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00278: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00284: v_nop
    dd 0xbec400ff, 0x00001800    ; 00288: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00290: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 00294: s_mov_b32 s68, 0xa800
    dd 0x804e440c    ; 0029c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 002a0: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 002a4: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 002ac: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002b0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002bc: v_nop
    dd 0x300a0084    ; 002c0: v_lshlrev_b32_e32 v5, 4, v0
    dd 0x4a200a58    ; 002c4: v_add_nc_u32_e32 v16, s88, v5
    dd 0x321e0083    ; 002c8: v_lshrrev_b32_e32 v15, 3, v0
    dd 0x301e1e8b    ; 002cc: v_lshlrev_b32_e32 v15, 11, v15
    dd 0x7e240280    ; 002d0: v_mov_b32_e32 v18, 0
    dd 0x7e260280    ; 002d4: v_mov_b32_e32 v19, 0
    dd 0x7e280280    ; 002d8: v_mov_b32_e32 v20, 0
    dd 0x7e2a0280    ; 002dc: v_mov_b32_e32 v21, 0
    dd 0x7e2c0280    ; 002e0: v_mov_b32_e32 v22, 0
    dd 0x7e2e0280    ; 002e4: v_mov_b32_e32 v23, 0
    dd 0x7e300280    ; 002e8: v_mov_b32_e32 v24, 0
    dd 0x7e320280    ; 002ec: v_mov_b32_e32 v25, 0
    dd 0x7e340280    ; 002f0: v_mov_b32_e32 v26, 0
    dd 0x7e360280    ; 002f4: v_mov_b32_e32 v27, 0
    dd 0x7e380280    ; 002f8: v_mov_b32_e32 v28, 0
    dd 0x7e3a0280    ; 002fc: v_mov_b32_e32 v29, 0
    dd 0x7e3c0280    ; 00300: v_mov_b32_e32 v30, 0
    dd 0x7e3e0280    ; 00304: v_mov_b32_e32 v31, 0
    dd 0x7e400280    ; 00308: v_mov_b32_e32 v32, 0
    dd 0x7e420280    ; 0030c: v_mov_b32_e32 v33, 0
    dd 0x7e440280    ; 00310: v_mov_b32_e32 v34, 0
    dd 0x7e460280    ; 00314: v_mov_b32_e32 v35, 0
    dd 0x7e480280    ; 00318: v_mov_b32_e32 v36, 0
    dd 0x7e4a0280    ; 0031c: v_mov_b32_e32 v37, 0
    dd 0x7e4c0280    ; 00320: v_mov_b32_e32 v38, 0
    dd 0x7e4e0280    ; 00324: v_mov_b32_e32 v39, 0
    dd 0x7e500280    ; 00328: v_mov_b32_e32 v40, 0
    dd 0x7e520280    ; 0032c: v_mov_b32_e32 v41, 0
    dd 0x7e540280    ; 00330: v_mov_b32_e32 v42, 0
    dd 0x7e560280    ; 00334: v_mov_b32_e32 v43, 0
    dd 0x7e580280    ; 00338: v_mov_b32_e32 v44, 0
    dd 0x7e5a0280    ; 0033c: v_mov_b32_e32 v45, 0
    dd 0x7e5c0280    ; 00340: v_mov_b32_e32 v46, 0
    dd 0x7e5e0280    ; 00344: v_mov_b32_e32 v47, 0
    dd 0x7e600280    ; 00348: v_mov_b32_e32 v48, 0
    dd 0x7e620280    ; 0034c: v_mov_b32_e32 v49, 0
    dd 0x7e060280    ; 00350: v_mov_b32_e32 v3, 0
    dd 0x7c980224    ; 00354: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x02060303    ; 00358: v_cndmask_b32_e32 v3, v3, v1, vcc_lo
    dd 0x32080681    ; 0035c: v_lshrrev_b32_e32 v4, 1, v3
    dd 0x36140681    ; 00360: v_and_b32_e32 v10, 1, v3
    dd 0x30141482    ; 00364: v_lshlrev_b32_e32 v10, 2, v10
    dd 0x3a081504    ; 00368: v_xor_b32_e32 v4, v4, v10
    dd 0x3a080902    ; 0036c: v_xor_b32_e32 v4, v2, v4
    dd 0x30060687    ; 00370: v_lshlrev_b32_e32 v3, 7, v3
    dd 0x3a140880    ; 00374: v_xor_b32_e32 v10, 0, v4
    dd 0x30141484    ; 00378: v_lshlrev_b32_e32 v10, 4, v10
    dd 0x4a14070a    ; 0037c: v_add_nc_u32_e32 v10, v10, v3
    dd 0x3a160884    ; 00380: v_xor_b32_e32 v11, 4, v4
    dd 0x30161684    ; 00384: v_lshlrev_b32_e32 v11, 4, v11
    dd 0x4a16070b    ; 00388: v_add_nc_u32_e32 v11, v11, v3
    dd 0x3a180882    ; 0038c: v_xor_b32_e32 v12, 2, v4
    dd 0x30181884    ; 00390: v_lshlrev_b32_e32 v12, 4, v12
    dd 0x4a18070c    ; 00394: v_add_nc_u32_e32 v12, v12, v3
    dd 0x3a1a0886    ; 00398: v_xor_b32_e32 v13, 6, v4
    dd 0x301a1a84    ; 0039c: v_lshlrev_b32_e32 v13, 4, v13
    dd 0x4a1a070d    ; 003a0: v_add_nc_u32_e32 v13, v13, v3
    dd 0x30080082    ; 003a4: v_lshlrev_b32_e32 v4, 2, v0
    dd 0xbf880f9f    ; 003a8: s_wait_alu depctr_va_vdst(0)
    dd 0xbfc00000    ; 003ac: s_wait_loadcnt 0x0
    dd 0xd7600046, 0x02010107    ; 003b0: v_readlane_b32 s70, v7, 0
    dd 0x7c980224    ; 003b8: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x021c0e46    ; 003bc: v_cndmask_b32_e32 v14, s70, v7, vcc_lo
    dd 0xbec400ff, 0x000000a0    ; 003c0: s_mov_b32 s68, 0xa0
    dd 0xd72c000e, 0x0000890e    ; 003c8: v_mul_lo_u32 v14, v14, s68
    dd 0xbebd002b    ; 003d0: s_mov_b32 s61, s43
    dd 0xbeaa0080    ; 003d4: s_mov_b32 s42, 0
    dd 0xbea80080    ; 003d8: s_mov_b32 s40, 0
    dd 0xbea90080    ; 003dc: s_mov_b32 s41, 0
    dd 0xbeba0081    ; 003e0: s_mov_b32 s58, 1
    dd 0xbfa00034    ; 003e4: s_branch 52
    dd 0xbecd0058    ; 003e8: s_mov_b32 s77, s88
    dd 0xbece000c    ; 003ec: s_mov_b32 s78, s12
    dd 0xbecf000d    ; 003f0: s_mov_b32 s79, s13
    dd 0xbec400ff, 0x80000000    ; 003f4: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 003fc: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00400: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0040c: v_nop
    dd 0xbec400ff, 0x00000800    ; 00410: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00418: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 0041c: s_mov_b32 s68, 0xa000
    dd 0x804e440c    ; 00424: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00428: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 0042c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00434: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00438: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00444: v_nop
    dd 0xbec400ff, 0x00001000    ; 00448: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00450: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 00454: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 0045c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00460: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00464: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 0046c: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00470: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0047c: v_nop
    dd 0xbec400ff, 0x00001800    ; 00480: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00488: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 0048c: s_mov_b32 s68, 0xa800
    dd 0x804e440c    ; 00494: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00498: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 0049c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 004a4: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 004a8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 004b4: v_nop
    dd 0xbebe0003    ; 004b8: s_mov_b32 s62, s3
    dd 0xbebf0080    ; 004bc: s_mov_b32 s63, 0
    dd 0xbf0a3d3e    ; 004c0: s_cmp_lt_u32 s62, s61
    dd 0xbfa10043    ; 004c4: s_cbranch_scc0 67
    dd 0xd7600049, 0x02007d07    ; 004c8: v_readlane_b32 s73, v7, s62
    dd 0x96491b49    ; 004d0: s_mul_i32 s73, s73, s27
    dd 0x80492849    ; 004d4: s_add_co_u32 s73, s73, s40
    dd 0x4a8c0a49    ; 004d8: v_add_nc_u32_e32 v70, s73, v5
    dd 0xbf880f9f    ; 004dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000032, 0x00000046    ; 004e0: global_load_b128 v[50:53], v70, s[8:9]
    dd 0x8548813e    ; 004ec: s_lshr_b32 s72, s62, 1
    dd 0x8b44813e    ; 004f0: s_and_b32 s68, s62, 1
    dd 0x84448244    ; 004f4: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 004f8: s_xor_b32 s72, s72, s68
    dd 0x8444873e    ; 004fc: s_lshl_b32 s68, s62, 7
    dd 0x36840087    ; 00500: v_and_b32_e32 v66, 7, v0
    dd 0x3a848448    ; 00504: v_xor_b32_e32 v66, s72, v66
    dd 0x30848484    ; 00508: v_lshlrev_b32_e32 v66, 4, v66
    dd 0x4a841f42    ; 0050c: v_add_nc_u32_e32 v66, v66, v15
    dd 0x4a848444    ; 00510: v_add_nc_u32_e32 v66, s68, v66
    dd 0x803e863e    ; 00514: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 00518: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 0051c: s_cmp_lt_u32 s62, s61
    dd 0xbfa1002c    ; 00520: s_cbranch_scc0 44
    dd 0xd7600049, 0x02007d07    ; 00524: v_readlane_b32 s73, v7, s62
    dd 0x96491b49    ; 0052c: s_mul_i32 s73, s73, s27
    dd 0x80492849    ; 00530: s_add_co_u32 s73, s73, s40
    dd 0x4a8e0a49    ; 00534: v_add_nc_u32_e32 v71, s73, v5
    dd 0xbf880f9f    ; 00538: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000036, 0x00000047    ; 0053c: global_load_b128 v[54:57], v71, s[8:9]
    dd 0x8548813e    ; 00548: s_lshr_b32 s72, s62, 1
    dd 0x8b44813e    ; 0054c: s_and_b32 s68, s62, 1
    dd 0x84448244    ; 00550: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 00554: s_xor_b32 s72, s72, s68
    dd 0x8444873e    ; 00558: s_lshl_b32 s68, s62, 7
    dd 0x36860087    ; 0055c: v_and_b32_e32 v67, 7, v0
    dd 0x3a868648    ; 00560: v_xor_b32_e32 v67, s72, v67
    dd 0x30868684    ; 00564: v_lshlrev_b32_e32 v67, 4, v67
    dd 0x4a861f43    ; 00568: v_add_nc_u32_e32 v67, v67, v15
    dd 0x4a868644    ; 0056c: v_add_nc_u32_e32 v67, s68, v67
    dd 0x803e863e    ; 00570: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 00574: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 00578: s_cmp_lt_u32 s62, s61
    dd 0xbfa10015    ; 0057c: s_cbranch_scc0 21
    dd 0xd7600049, 0x02007d07    ; 00580: v_readlane_b32 s73, v7, s62
    dd 0x96491b49    ; 00588: s_mul_i32 s73, s73, s27
    dd 0x80492849    ; 0058c: s_add_co_u32 s73, s73, s40
    dd 0x4a900a49    ; 00590: v_add_nc_u32_e32 v72, s73, v5
    dd 0xbf880f9f    ; 00594: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x0000003a, 0x00000048    ; 00598: global_load_b128 v[58:61], v72, s[8:9]
    dd 0x8548813e    ; 005a4: s_lshr_b32 s72, s62, 1
    dd 0x8b44813e    ; 005a8: s_and_b32 s68, s62, 1
    dd 0x84448244    ; 005ac: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 005b0: s_xor_b32 s72, s72, s68
    dd 0x8444873e    ; 005b4: s_lshl_b32 s68, s62, 7
    dd 0x36880087    ; 005b8: v_and_b32_e32 v68, 7, v0
    dd 0x3a888848    ; 005bc: v_xor_b32_e32 v68, s72, v68
    dd 0x30888884    ; 005c0: v_lshlrev_b32_e32 v68, 4, v68
    dd 0x4a881f44    ; 005c4: v_add_nc_u32_e32 v68, v68, v15
    dd 0x4a888844    ; 005c8: v_add_nc_u32_e32 v68, s68, v68
    dd 0x803e863e    ; 005cc: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 005d0: s_add_co_u32 s63, s63, 1
    dd 0x4a121c29    ; 005d4: v_add_nc_u32_e32 v9, s41, v14
    dd 0xbf880f9f    ; 005d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000052, 0x00000009    ; 005dc: global_load_b128 v[82:85], v9, s[10:11]
    dd 0xee05000e, 0x00000076, 0x00000004    ; 005e8: global_load_b32 v118, v4, s[14:15]
    dd 0xee05000e, 0x00000077, 0x000a0004    ; 005f4: global_load_b32 v119, v4, s[14:15] offset:2560
    dd 0xee05000e, 0x00000078, 0x00008004    ; 00600: global_load_b32 v120, v4, s[14:15] offset:128
    dd 0xee05000e, 0x00000079, 0x000a8004    ; 0060c: global_load_b32 v121, v4, s[14:15] offset:2688
    dd 0xee050012, 0x0000007a, 0x00000004    ; 00618: global_load_b32 v122, v4, s[18:19]
    dd 0xee050012, 0x0000007b, 0x000a0004    ; 00624: global_load_b32 v123, v4, s[18:19] offset:2560
    dd 0xee050012, 0x0000007c, 0x00008004    ; 00630: global_load_b32 v124, v4, s[18:19] offset:128
    dd 0xee050012, 0x0000007d, 0x000a8004    ; 0063c: global_load_b32 v125, v4, s[18:19] offset:2688
    dd 0xbf06803a    ; 00648: s_cmp_eq_u32 s58, 0
    dd 0xbfa10003    ; 0064c: s_cbranch_scc0 3
    dd 0xbe804ec1    ; 00650: s_barrier_signal -1
    dd 0xbf94ffff    ; 00654: s_barrier_wait 0xffff
    dd 0xbeba0081    ; 00658: s_mov_b32 s58, 1
    dd 0xbfc00009    ; 0065c: s_wait_loadcnt 0x9
    dd 0xbf880f9f    ; 00660: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a3f80    ; 00664: s_cmp_lt_u32 0, s63
    dd 0xbfa1000a    ; 00668: s_cbranch_scc0 10
    dd 0xdb7c0000, 0x00003242    ; 0066c: ds_store_b128 v66, v[50:53]
    dd 0xbf0a3f81    ; 00674: s_cmp_lt_u32 1, s63
    dd 0xbfa10006    ; 00678: s_cbranch_scc0 6
    dd 0xdb7c0000, 0x00003643    ; 0067c: ds_store_b128 v67, v[54:57]
    dd 0xbf0a3f82    ; 00684: s_cmp_lt_u32 2, s63
    dd 0xbfa10002    ; 00688: s_cbranch_scc0 2
    dd 0xdb7c0000, 0x00003a44    ; 0068c: ds_store_b128 v68, v[58:61]
    dd 0xbfc60000    ; 00694: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00698: s_barrier_signal -1
    dd 0xbf94ffff    ; 0069c: s_barrier_wait 0xffff
    dd 0xbfcb0002    ; 006a0: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x3200000a    ; 006a4: ds_load_b128 v[50:53], v10
    dd 0xdbfc0000, 0x3600000b    ; 006ac: ds_load_b128 v[54:57], v11
    dd 0xdbfc0000, 0x3a00000c    ; 006b4: ds_load_b128 v[58:61], v12
    dd 0xdbfc0000, 0x3e00000d    ; 006bc: ds_load_b128 v[62:65], v13
    dd 0xdbfc0000, 0x56000010    ; 006c4: ds_load_b128 v[86:89], v16
    dd 0xdbfc0200, 0x5a000010    ; 006cc: ds_load_b128 v[90:93], v16 offset:512
    dd 0xdbfc0800, 0x5e000010    ; 006d4: ds_load_b128 v[94:97], v16 offset:2048
    dd 0xdbfc0a00, 0x62000010    ; 006dc: ds_load_b128 v[98:101], v16 offset:2560
    dd 0xbfc60000    ; 006e4: s_wait_dscnt 0x0
    dd 0xdbfc0800, 0x4200000a    ; 006e8: ds_load_b128 v[66:69], v10 offset:2048
    dd 0xdbfc0800, 0x4600000b    ; 006f0: ds_load_b128 v[70:73], v11 offset:2048
    dd 0xdbfc0800, 0x4a00000c    ; 006f8: ds_load_b128 v[74:77], v12 offset:2048
    dd 0xdbfc0800, 0x4e00000d    ; 00700: ds_load_b128 v[78:81], v13 offset:2048
    dd 0xdbfc0400, 0x66000010    ; 00708: ds_load_b128 v[102:105], v16 offset:1024
    dd 0xdbfc0600, 0x6a000010    ; 00710: ds_load_b128 v[106:109], v16 offset:1536
    dd 0xdbfc0c00, 0x6e000010    ; 00718: ds_load_b128 v[110:113], v16 offset:3072
    dd 0xdbfc0e00, 0x72000010    ; 00720: ds_load_b128 v[114:117], v16 offset:3584
    dd 0xbfc00006    ; 00728: s_wait_loadcnt 0x6
    dd 0xd6440052, 0x00e2a552    ; 0072c: v_perm_b32 v82, v82, v82, s56
    dd 0xd6440053, 0x00e2a753    ; 00734: v_perm_b32 v83, v83, v83, s56
    dd 0xd6440054, 0x00e2a954    ; 0073c: v_perm_b32 v84, v84, v84, s56
    dd 0xd6440055, 0x00e2ab55    ; 00744: v_perm_b32 v85, v85, v85, s56
    dd 0xd6440076, 0x00e2ed76    ; 0074c: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 00754: v_perm_b32 v119, v119, v119, s56
    dd 0xcc350000, 0x0202ed52, 0xcc334012, 0x044aad32    ; 0075c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:93], v[18:25], v82, v118 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ef52, 0xcc33401a, 0x046abd32    ; 0076c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[94:101], v[26:33], v82, v119 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0077c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00780: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 00784: s_mov_b32 s77, s88
    dd 0xbece0010    ; 00788: s_mov_b32 s78, s16
    dd 0xbecf0011    ; 0078c: s_mov_b32 s79, s17
    dd 0xbec400ff, 0x80000000    ; 00790: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00798: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0079c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 007a8: v_nop
    dd 0xbec400ff, 0x00000800    ; 007ac: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 007b4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 007b8: s_mov_b32 s68, 0xa000
    dd 0x804e4410    ; 007c0: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 007c4: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 007c8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 007d0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 007d4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 007e0: v_nop
    dd 0xdbfc1000, 0x3200000a    ; 007e4: ds_load_b128 v[50:53], v10 offset:4096
    dd 0xdbfc1000, 0x3600000b    ; 007ec: ds_load_b128 v[54:57], v11 offset:4096
    dd 0xdbfc1000, 0x3a00000c    ; 007f4: ds_load_b128 v[58:61], v12 offset:4096
    dd 0xdbfc1000, 0x3e00000d    ; 007fc: ds_load_b128 v[62:65], v13 offset:4096
    dd 0xcc350000, 0x0a02ed53, 0xcc334012, 0x044acd42    ; 00804: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[102:109], v[18:25], v83, v118 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ef53, 0xcc33401a, 0x046add42    ; 00814: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[110:117], v[26:33], v83, v119 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 00824: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x56000010    ; 00828: ds_load_b128 v[86:89], v16 offset:4096
    dd 0xdbfc1200, 0x5a000010    ; 00830: ds_load_b128 v[90:93], v16 offset:4608
    dd 0xdbfc1800, 0x5e000010    ; 00838: ds_load_b128 v[94:97], v16 offset:6144
    dd 0xdbfc1a00, 0x62000010    ; 00840: ds_load_b128 v[98:101], v16 offset:6656
    dd 0xbfc60000    ; 00848: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0084c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x4200000a    ; 00850: ds_load_b128 v[66:69], v10 offset:6144
    dd 0xdbfc1800, 0x4600000b    ; 00858: ds_load_b128 v[70:73], v11 offset:6144
    dd 0xdbfc1800, 0x4a00000c    ; 00860: ds_load_b128 v[74:77], v12 offset:6144
    dd 0xdbfc1800, 0x4e00000d    ; 00868: ds_load_b128 v[78:81], v13 offset:6144
    dd 0xdbfc1400, 0x66000010    ; 00870: ds_load_b128 v[102:105], v16 offset:5120
    dd 0xdbfc1600, 0x6a000010    ; 00878: ds_load_b128 v[106:109], v16 offset:5632
    dd 0xdbfc1c00, 0x6e000010    ; 00880: ds_load_b128 v[110:113], v16 offset:7168
    dd 0xdbfc1e00, 0x72000010    ; 00888: ds_load_b128 v[114:117], v16 offset:7680
    dd 0xbfc00004    ; 00890: s_wait_loadcnt 0x4
    dd 0xd6440078, 0x00e2f178    ; 00894: v_perm_b32 v120, v120, v120, s56
    dd 0xd6440079, 0x00e2f379    ; 0089c: v_perm_b32 v121, v121, v121, s56
    dd 0xcc350000, 0x0202f154, 0xcc334012, 0x044aad32    ; 008a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:93], v[18:25], v84, v120 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f354, 0xcc33401a, 0x046abd32    ; 008b4: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[94:101], v[26:33], v84, v121 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 008c4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 008c8: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 008cc: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 008d4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 008d8: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 008e0: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 008e4: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 008e8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 008f0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 008f4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00900: v_nop
    dd 0xbec400ff, 0x00001800    ; 00904: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 0090c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 00910: s_mov_b32 s68, 0xa800
    dd 0x804e4410    ; 00918: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 0091c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 00920: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00928: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0092c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00938: v_nop
    dd 0xdbfc0000, 0x3200000a    ; 0093c: ds_load_b128 v[50:53], v10
    dd 0xdbfc0000, 0x3600000b    ; 00944: ds_load_b128 v[54:57], v11
    dd 0xdbfc0000, 0x3a00000c    ; 0094c: ds_load_b128 v[58:61], v12
    dd 0xdbfc0000, 0x3e00000d    ; 00954: ds_load_b128 v[62:65], v13
    dd 0xcc350000, 0x0a02f155, 0xcc334012, 0x044acd42    ; 0095c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[102:109], v[18:25], v85, v120 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f355, 0xcc33401a, 0x046add42    ; 0096c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[110:117], v[26:33], v85, v121 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 0097c: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x56000010    ; 00980: ds_load_b128 v[86:89], v16
    dd 0xdbfc0200, 0x5a000010    ; 00988: ds_load_b128 v[90:93], v16 offset:512
    dd 0xdbfc0800, 0x5e000010    ; 00990: ds_load_b128 v[94:97], v16 offset:2048
    dd 0xdbfc0a00, 0x62000010    ; 00998: ds_load_b128 v[98:101], v16 offset:2560
    dd 0xbfc60000    ; 009a0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 009a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x4200000a    ; 009a8: ds_load_b128 v[66:69], v10 offset:2048
    dd 0xdbfc0800, 0x4600000b    ; 009b0: ds_load_b128 v[70:73], v11 offset:2048
    dd 0xdbfc0800, 0x4a00000c    ; 009b8: ds_load_b128 v[74:77], v12 offset:2048
    dd 0xdbfc0800, 0x4e00000d    ; 009c0: ds_load_b128 v[78:81], v13 offset:2048
    dd 0xdbfc0400, 0x66000010    ; 009c8: ds_load_b128 v[102:105], v16 offset:1024
    dd 0xdbfc0600, 0x6a000010    ; 009d0: ds_load_b128 v[106:109], v16 offset:1536
    dd 0xdbfc0c00, 0x6e000010    ; 009d8: ds_load_b128 v[110:113], v16 offset:3072
    dd 0xdbfc0e00, 0x72000010    ; 009e0: ds_load_b128 v[114:117], v16 offset:3584
    dd 0xbfc00002    ; 009e8: s_wait_loadcnt 0x2
    dd 0xd644007a, 0x00e2f57a    ; 009ec: v_perm_b32 v122, v122, v122, s56
    dd 0xd644007b, 0x00e2f77b    ; 009f4: v_perm_b32 v123, v123, v123, s56
    dd 0xcc350000, 0x0202f552, 0xcc334022, 0x048aad32    ; 009fc: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:93], v[34:41], v82, v122 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f752, 0xcc33402a, 0x04aabd32    ; 00a0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[94:101], v[42:49], v82, v123 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00a1c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00a20: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x3200000a    ; 00a24: ds_load_b128 v[50:53], v10 offset:4096
    dd 0xdbfc1000, 0x3600000b    ; 00a2c: ds_load_b128 v[54:57], v11 offset:4096
    dd 0xdbfc1000, 0x3a00000c    ; 00a34: ds_load_b128 v[58:61], v12 offset:4096
    dd 0xdbfc1000, 0x3e00000d    ; 00a3c: ds_load_b128 v[62:65], v13 offset:4096
    dd 0xcc350000, 0x0a02f553, 0xcc334022, 0x048acd42    ; 00a44: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[102:109], v[34:41], v83, v122 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f753, 0xcc33402a, 0x04aadd42    ; 00a54: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[110:117], v[42:49], v83, v123 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0000    ; 00a64: s_wait_tensorcnt 0x0
    dd 0xdbfc1000, 0x56000010    ; 00a68: ds_load_b128 v[86:89], v16 offset:4096
    dd 0xdbfc1200, 0x5a000010    ; 00a70: ds_load_b128 v[90:93], v16 offset:4608
    dd 0xdbfc1800, 0x5e000010    ; 00a78: ds_load_b128 v[94:97], v16 offset:6144
    dd 0xdbfc1a00, 0x62000010    ; 00a80: ds_load_b128 v[98:101], v16 offset:6656
    dd 0xbfc60000    ; 00a88: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x4200000a    ; 00a90: ds_load_b128 v[66:69], v10 offset:6144
    dd 0xdbfc1800, 0x4600000b    ; 00a98: ds_load_b128 v[70:73], v11 offset:6144
    dd 0xdbfc1800, 0x4a00000c    ; 00aa0: ds_load_b128 v[74:77], v12 offset:6144
    dd 0xdbfc1800, 0x4e00000d    ; 00aa8: ds_load_b128 v[78:81], v13 offset:6144
    dd 0xdbfc1400, 0x66000010    ; 00ab0: ds_load_b128 v[102:105], v16 offset:5120
    dd 0xdbfc1600, 0x6a000010    ; 00ab8: ds_load_b128 v[106:109], v16 offset:5632
    dd 0xdbfc1c00, 0x6e000010    ; 00ac0: ds_load_b128 v[110:113], v16 offset:7168
    dd 0xdbfc1e00, 0x72000010    ; 00ac8: ds_load_b128 v[114:117], v16 offset:7680
    dd 0xbfc00000    ; 00ad0: s_wait_loadcnt 0x0
    dd 0xd644007c, 0x00e2f97c    ; 00ad4: v_perm_b32 v124, v124, v124, s56
    dd 0xd644007d, 0x00e2fb7d    ; 00adc: v_perm_b32 v125, v125, v125, s56
    dd 0xcc350000, 0x0202f954, 0xcc334022, 0x048aad32    ; 00ae4: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:93], v[34:41], v84, v124 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202fb54, 0xcc33402a, 0x04aabd32    ; 00af4: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[94:101], v[42:49], v84, v125 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00b04: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00b08: s_wait_alu depctr_va_vdst(0)
    dd 0xcc350000, 0x0a02f955, 0xcc334022, 0x048acd42    ; 00b0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[102:109], v[34:41], v85, v124 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02fb55, 0xcc33402a, 0x04aadd42    ; 00b1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[110:117], v[42:49], v85, v125 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf880f9f    ; 00b2c: s_wait_alu depctr_va_vdst(0)
    dd 0xbfcb0000    ; 00b30: s_wait_tensorcnt 0x0
    dd 0xbfc60000    ; 00b34: s_wait_dscnt 0x0
    dd 0x802a812a    ; 00b38: s_add_co_u32 s42, s42, 1
    dd 0xbf0a8a2a    ; 00b3c: s_cmp_lt_u32 s42, 10
    dd 0xbfa10012    ; 00b40: s_cbranch_scc0 18
    dd 0xbec400ff, 0x00000200    ; 00b44: s_mov_b32 s68, 0x200
    dd 0x80284428    ; 00b4c: s_add_co_u32 s40, s40, s68
    dd 0x80299029    ; 00b50: s_add_co_u32 s41, s41, 16
    dd 0xbec400ff, 0x00001000    ; 00b54: s_mov_b32 s68, 0x1000
    dd 0x800c440c    ; 00b5c: s_add_co_u32 s12, s12, s68
    dd 0x820d800d    ; 00b60: s_add_co_ci_u32 s13, s13, 0
    dd 0x80104410    ; 00b64: s_add_co_u32 s16, s16, s68
    dd 0x82118011    ; 00b68: s_add_co_ci_u32 s17, s17, 0
    dd 0xbec400ff, 0x00000100    ; 00b6c: s_mov_b32 s68, 0x100
    dd 0x800e440e    ; 00b74: s_add_co_u32 s14, s14, s68
    dd 0x820f800f    ; 00b78: s_add_co_ci_u32 s15, s15, 0
    dd 0x80124412    ; 00b7c: s_add_co_u32 s18, s18, s68
    dd 0x82138013    ; 00b80: s_add_co_ci_u32 s19, s19, 0
    dd 0xbeba0080    ; 00b84: s_mov_b32 s58, 0
    dd 0xbfa0fe17    ; 00b88: s_branch 65047
    dd 0xbebb0024    ; 00b8c: s_mov_b32 s59, s36
    dd 0xbebc0025    ; 00b90: s_mov_b32 s60, s37
    dd 0x7ec80280    ; 00b94: v_mov_b32_e32 v100, 0
    dd 0x7eca02ff, 0x00007f7f    ; 00b98: v_mov_b32_e32 v101, 0x7f7f
    dd 0xbeb90080    ; 00ba0: s_mov_b32 s57, 0
    dd 0xbf06912e    ; 00ba4: s_cmp_eq_u32 s46, 17
    dd 0xbfa10005    ; 00ba8: s_cbranch_scc0 5
    dd 0xbec400ff, 0x00000240    ; 00bac: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 00bb4: s_cmp_eq_u32 s28, s68
    dd 0xbfa10001    ; 00bb8: s_cbranch_scc0 1
    dd 0x8b398121    ; 00bbc: s_and_b32 s57, s33, 1
    dd 0xbec000ff, 0x41200000    ; 00bc0: s_mov_b32 s64, 0x41200000
    dd 0xbec100ff, 0xc1200000    ; 00bc8: s_mov_b32 s65, 0xc1200000
    dd 0xbec200ff, 0xbfb8aa3b    ; 00bd0: s_mov_b32 s66, 0xbfb8aa3b
    dd 0xbec300ff, 0x00007fff    ; 00bd8: s_mov_b32 s67, 0x7fff
    dd 0xbec400ff, 0xffff0000    ; 00be0: s_mov_b32 s68, 0xffff0000
    dd 0xbec500ff, 0x7fffffff    ; 00be8: s_mov_b32 s69, 0x7fffffff
    dd 0xbec600ff, 0x38d1b717    ; 00bf0: s_mov_b32 s70, 0x38d1b717
    dd 0xbec700ff, 0x3b124925    ; 00bf8: s_mov_b32 s71, 0x3b124925
    dd 0xbec800ff, 0x007fffff    ; 00c00: s_mov_b32 s72, 0x7fffff
    dd 0xbec900ff, 0x000000fe    ; 00c08: s_mov_b32 s73, 0xfe
    dd 0xbeca00ff, 0x43e00000    ; 00c10: s_mov_b32 s74, 0x43e00000
    dd 0xbecb00ff, 0xc3e00000    ; 00c18: s_mov_b32 s75, 0xc3e00000
    dd 0x30c40483    ; 00c20: v_lshlrev_b32_e32 v98, 3, v2
    dd 0xd760004c, 0x02010108    ; 00c24: v_readlane_b32 s76, v8, 0
    dd 0xd760004d, 0x02011108    ; 00c2c: v_readlane_b32 s77, v8, 8
    dd 0x7eb6024d    ; 00c34: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 00c38: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 00c3c: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a242440    ; 00c40: v_min_num_f32_e32 v18, s64, v18
    dd 0x2a444440    ; 00c44: v_min_num_f32_e32 v34, s64, v34
    dd 0x2c444441    ; 00c48: v_max_num_f32_e32 v34, s65, v34
    dd 0x10b62442    ; 00c4c: v_mul_f32_e32 v91, s66, v18
    dd 0x7eb64b5b    ; 00c50: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 00c54: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 00c58: v_rcp_f32_e32 v91, v91
    dd 0x1024b712    ; 00c5c: v_mul_f32_e32 v18, v18, v91
    dd 0x10244512    ; 00c60: v_mul_f32_e32 v18, v18, v34
    dd 0x1024b512    ; 00c64: v_mul_f32_e32 v18, v18, v90
    dd 0x32b62490    ; 00c68: v_lshrrev_b32_e32 v91, 16, v18
    dd 0x36b6b681    ; 00c6c: v_and_b32_e32 v91, 1, v91
    dd 0x4a242443    ; 00c70: v_add_nc_u32_e32 v18, s67, v18
    dd 0x4a24255b    ; 00c74: v_add_nc_u32_e32 v18, v91, v18
    dd 0x36242444    ; 00c78: v_and_b32_e32 v18, s68, v18
    dd 0x2a343440    ; 00c7c: v_min_num_f32_e32 v26, s64, v26
    dd 0x2a545440    ; 00c80: v_min_num_f32_e32 v42, s64, v42
    dd 0x2c545441    ; 00c84: v_max_num_f32_e32 v42, s65, v42
    dd 0x10b63442    ; 00c88: v_mul_f32_e32 v91, s66, v26
    dd 0x7eb64b5b    ; 00c8c: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 00c90: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 00c94: v_rcp_f32_e32 v91, v91
    dd 0x1034b71a    ; 00c98: v_mul_f32_e32 v26, v26, v91
    dd 0x1034551a    ; 00c9c: v_mul_f32_e32 v26, v26, v42
    dd 0x1034b51a    ; 00ca0: v_mul_f32_e32 v26, v26, v90
    dd 0x32b63490    ; 00ca4: v_lshrrev_b32_e32 v91, 16, v26
    dd 0x36b6b681    ; 00ca8: v_and_b32_e32 v91, 1, v91
    dd 0x4a343443    ; 00cac: v_add_nc_u32_e32 v26, s67, v26
    dd 0x4a34355b    ; 00cb0: v_add_nc_u32_e32 v26, v91, v26
    dd 0x36343444    ; 00cb4: v_and_b32_e32 v26, s68, v26
    dd 0x36b62445    ; 00cb8: v_and_b32_e32 v91, s69, v18
    dd 0x36b83445    ; 00cbc: v_and_b32_e32 v92, s69, v26
    dd 0x2cb6b95b    ; 00cc0: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 00cc4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 00ccc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 00cd4: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 00cdc: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 00ce4: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 00ce8: v_mul_f32_e32 v93, s71, v93
    dd 0x3284ba97    ; 00cec: v_lshrrev_b32_e32 v66, 23, v93
    dd 0x36baba48    ; 00cf0: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 00cf4: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8481    ; 00cf8: v_add_nc_u32_e32 v93, 1, v66
    dd 0x0284bb42    ; 00cfc: v_cndmask_b32_e32 v66, v66, v93, vcc_lo
    dd 0x7eba0281    ; 00d00: v_mov_b32_e32 v93, 1
    dd 0x7c928481    ; 00d04: v_cmp_lt_u32_e32 vcc_lo, 1, v66
    dd 0x0284855d    ; 00d08: v_cndmask_b32_e32 v66, v93, v66, vcc_lo
    dd 0x7eba0249    ; 00d0c: v_mov_b32_e32 v93, s73
    dd 0x7c928449    ; 00d10: v_cmp_lt_u32_e32 vcc_lo, s73, v66
    dd 0x0284bb42    ; 00d14: v_cndmask_b32_e32 v66, v66, v93, vcc_lo
    dd 0x4cb88449    ; 00d18: v_sub_nc_u32_e32 v92, s73, v66
    dd 0x30b8b897    ; 00d1c: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba255c    ; 00d20: v_mul_f32_e32 v93, v92, v18
    dd 0x2ababa4a    ; 00d24: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 00d28: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 00d2c: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 00d34: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 00d3c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690032, 0x0202bd5d    ; 00d44: v_cvt_pk_fp8_f32 v50.l, v93, v94
    dd 0xd7694032, 0x0202c15f    ; 00d4c: v_cvt_pk_fp8_f32 v50.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba355c    ; 00d54: v_mul_f32_e32 v93, v92, v26
    dd 0x2ababa4a    ; 00d58: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 00d5c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 00d60: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 00d68: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 00d70: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003a, 0x0202bd5d    ; 00d78: v_cvt_pk_fp8_f32 v58.l, v93, v94
    dd 0xd769403a, 0x0202c15f    ; 00d80: v_cvt_pk_fp8_f32 v58.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c480    ; 00d88: v_add_nc_u32_e32 v97, 0, v98
    dd 0xd72c004a, 0x00003b61    ; 00d8c: v_mul_lo_u32 v74, v97, s29
    dd 0x4a94034a    ; 00d94: v_add_nc_u32_e32 v74, v74, v1
    dd 0xd72c0052, 0x00003d61    ; 00d98: v_mul_lo_u32 v82, v97, s30
    dd 0xbf0a3b81    ; 00da0: s_cmp_lt_u32 1, s59
    dd 0xbfa102a5    ; 00da4: s_cbranch_scc0 677
    dd 0xd760004c, 0x02010308    ; 00da8: v_readlane_b32 s76, v8, 1
    dd 0xd760004d, 0x02011308    ; 00db0: v_readlane_b32 s77, v8, 9
    dd 0x7eb6024d    ; 00db8: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 00dbc: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 00dc0: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a262640    ; 00dc4: v_min_num_f32_e32 v19, s64, v19
    dd 0x2a464640    ; 00dc8: v_min_num_f32_e32 v35, s64, v35
    dd 0x2c464641    ; 00dcc: v_max_num_f32_e32 v35, s65, v35
    dd 0x10b62642    ; 00dd0: v_mul_f32_e32 v91, s66, v19
    dd 0x7eb64b5b    ; 00dd4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 00dd8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 00ddc: v_rcp_f32_e32 v91, v91
    dd 0x1026b713    ; 00de0: v_mul_f32_e32 v19, v19, v91
    dd 0x10264713    ; 00de4: v_mul_f32_e32 v19, v19, v35
    dd 0x1026b513    ; 00de8: v_mul_f32_e32 v19, v19, v90
    dd 0x32b62690    ; 00dec: v_lshrrev_b32_e32 v91, 16, v19
    dd 0x36b6b681    ; 00df0: v_and_b32_e32 v91, 1, v91
    dd 0x4a262643    ; 00df4: v_add_nc_u32_e32 v19, s67, v19
    dd 0x4a26275b    ; 00df8: v_add_nc_u32_e32 v19, v91, v19
    dd 0x36262644    ; 00dfc: v_and_b32_e32 v19, s68, v19
    dd 0x2a363640    ; 00e00: v_min_num_f32_e32 v27, s64, v27
    dd 0x2a565640    ; 00e04: v_min_num_f32_e32 v43, s64, v43
    dd 0x2c565641    ; 00e08: v_max_num_f32_e32 v43, s65, v43
    dd 0x10b63642    ; 00e0c: v_mul_f32_e32 v91, s66, v27
    dd 0x7eb64b5b    ; 00e10: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 00e14: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 00e18: v_rcp_f32_e32 v91, v91
    dd 0x1036b71b    ; 00e1c: v_mul_f32_e32 v27, v27, v91
    dd 0x1036571b    ; 00e20: v_mul_f32_e32 v27, v27, v43
    dd 0x1036b51b    ; 00e24: v_mul_f32_e32 v27, v27, v90
    dd 0x32b63690    ; 00e28: v_lshrrev_b32_e32 v91, 16, v27
    dd 0x36b6b681    ; 00e2c: v_and_b32_e32 v91, 1, v91
    dd 0x4a363643    ; 00e30: v_add_nc_u32_e32 v27, s67, v27
    dd 0x4a36375b    ; 00e34: v_add_nc_u32_e32 v27, v91, v27
    dd 0x36363644    ; 00e38: v_and_b32_e32 v27, s68, v27
    dd 0x36b62645    ; 00e3c: v_and_b32_e32 v91, s69, v19
    dd 0x36b83645    ; 00e40: v_and_b32_e32 v92, s69, v27
    dd 0x2cb6b95b    ; 00e44: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 00e48: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 00e50: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 00e58: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 00e60: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 00e68: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 00e6c: v_mul_f32_e32 v93, s71, v93
    dd 0x3286ba97    ; 00e70: v_lshrrev_b32_e32 v67, 23, v93
    dd 0x36baba48    ; 00e74: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 00e78: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8681    ; 00e7c: v_add_nc_u32_e32 v93, 1, v67
    dd 0x0286bb43    ; 00e80: v_cndmask_b32_e32 v67, v67, v93, vcc_lo
    dd 0x7eba0281    ; 00e84: v_mov_b32_e32 v93, 1
    dd 0x7c928681    ; 00e88: v_cmp_lt_u32_e32 vcc_lo, 1, v67
    dd 0x0286875d    ; 00e8c: v_cndmask_b32_e32 v67, v93, v67, vcc_lo
    dd 0x7eba0249    ; 00e90: v_mov_b32_e32 v93, s73
    dd 0x7c928649    ; 00e94: v_cmp_lt_u32_e32 vcc_lo, s73, v67
    dd 0x0286bb43    ; 00e98: v_cndmask_b32_e32 v67, v67, v93, vcc_lo
    dd 0x4cb88649    ; 00e9c: v_sub_nc_u32_e32 v92, s73, v67
    dd 0x30b8b897    ; 00ea0: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba275c    ; 00ea4: v_mul_f32_e32 v93, v92, v19
    dd 0x2ababa4a    ; 00ea8: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 00eac: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 00eb0: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 00eb8: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 00ec0: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690033, 0x0202bd5d    ; 00ec8: v_cvt_pk_fp8_f32 v51.l, v93, v94
    dd 0xd7694033, 0x0202c15f    ; 00ed0: v_cvt_pk_fp8_f32 v51.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba375c    ; 00ed8: v_mul_f32_e32 v93, v92, v27
    dd 0x2ababa4a    ; 00edc: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 00ee0: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 00ee4: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 00eec: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 00ef4: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003b, 0x0202bd5d    ; 00efc: v_cvt_pk_fp8_f32 v59.l, v93, v94
    dd 0xd769403b, 0x0202c15f    ; 00f04: v_cvt_pk_fp8_f32 v59.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c481    ; 00f0c: v_add_nc_u32_e32 v97, 1, v98
    dd 0xd72c004b, 0x00003b61    ; 00f10: v_mul_lo_u32 v75, v97, s29
    dd 0x4a96034b    ; 00f18: v_add_nc_u32_e32 v75, v75, v1
    dd 0xd72c0053, 0x00003d61    ; 00f1c: v_mul_lo_u32 v83, v97, s30
    dd 0xbf0a3b82    ; 00f24: s_cmp_lt_u32 2, s59
    dd 0xbfa10244    ; 00f28: s_cbranch_scc0 580
    dd 0xd760004c, 0x02010508    ; 00f2c: v_readlane_b32 s76, v8, 2
    dd 0xd760004d, 0x02011508    ; 00f34: v_readlane_b32 s77, v8, 10
    dd 0x7eb6024d    ; 00f3c: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 00f40: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 00f44: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a282840    ; 00f48: v_min_num_f32_e32 v20, s64, v20
    dd 0x2a484840    ; 00f4c: v_min_num_f32_e32 v36, s64, v36
    dd 0x2c484841    ; 00f50: v_max_num_f32_e32 v36, s65, v36
    dd 0x10b62842    ; 00f54: v_mul_f32_e32 v91, s66, v20
    dd 0x7eb64b5b    ; 00f58: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 00f5c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 00f60: v_rcp_f32_e32 v91, v91
    dd 0x1028b714    ; 00f64: v_mul_f32_e32 v20, v20, v91
    dd 0x10284914    ; 00f68: v_mul_f32_e32 v20, v20, v36
    dd 0x1028b514    ; 00f6c: v_mul_f32_e32 v20, v20, v90
    dd 0x32b62890    ; 00f70: v_lshrrev_b32_e32 v91, 16, v20
    dd 0x36b6b681    ; 00f74: v_and_b32_e32 v91, 1, v91
    dd 0x4a282843    ; 00f78: v_add_nc_u32_e32 v20, s67, v20
    dd 0x4a28295b    ; 00f7c: v_add_nc_u32_e32 v20, v91, v20
    dd 0x36282844    ; 00f80: v_and_b32_e32 v20, s68, v20
    dd 0x2a383840    ; 00f84: v_min_num_f32_e32 v28, s64, v28
    dd 0x2a585840    ; 00f88: v_min_num_f32_e32 v44, s64, v44
    dd 0x2c585841    ; 00f8c: v_max_num_f32_e32 v44, s65, v44
    dd 0x10b63842    ; 00f90: v_mul_f32_e32 v91, s66, v28
    dd 0x7eb64b5b    ; 00f94: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 00f98: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 00f9c: v_rcp_f32_e32 v91, v91
    dd 0x1038b71c    ; 00fa0: v_mul_f32_e32 v28, v28, v91
    dd 0x1038591c    ; 00fa4: v_mul_f32_e32 v28, v28, v44
    dd 0x1038b51c    ; 00fa8: v_mul_f32_e32 v28, v28, v90
    dd 0x32b63890    ; 00fac: v_lshrrev_b32_e32 v91, 16, v28
    dd 0x36b6b681    ; 00fb0: v_and_b32_e32 v91, 1, v91
    dd 0x4a383843    ; 00fb4: v_add_nc_u32_e32 v28, s67, v28
    dd 0x4a38395b    ; 00fb8: v_add_nc_u32_e32 v28, v91, v28
    dd 0x36383844    ; 00fbc: v_and_b32_e32 v28, s68, v28
    dd 0x36b62845    ; 00fc0: v_and_b32_e32 v91, s69, v20
    dd 0x36b83845    ; 00fc4: v_and_b32_e32 v92, s69, v28
    dd 0x2cb6b95b    ; 00fc8: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 00fcc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 00fd4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 00fdc: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 00fe4: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 00fec: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 00ff0: v_mul_f32_e32 v93, s71, v93
    dd 0x3288ba97    ; 00ff4: v_lshrrev_b32_e32 v68, 23, v93
    dd 0x36baba48    ; 00ff8: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 00ffc: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8881    ; 01000: v_add_nc_u32_e32 v93, 1, v68
    dd 0x0288bb44    ; 01004: v_cndmask_b32_e32 v68, v68, v93, vcc_lo
    dd 0x7eba0281    ; 01008: v_mov_b32_e32 v93, 1
    dd 0x7c928881    ; 0100c: v_cmp_lt_u32_e32 vcc_lo, 1, v68
    dd 0x0288895d    ; 01010: v_cndmask_b32_e32 v68, v93, v68, vcc_lo
    dd 0x7eba0249    ; 01014: v_mov_b32_e32 v93, s73
    dd 0x7c928849    ; 01018: v_cmp_lt_u32_e32 vcc_lo, s73, v68
    dd 0x0288bb44    ; 0101c: v_cndmask_b32_e32 v68, v68, v93, vcc_lo
    dd 0x4cb88849    ; 01020: v_sub_nc_u32_e32 v92, s73, v68
    dd 0x30b8b897    ; 01024: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba295c    ; 01028: v_mul_f32_e32 v93, v92, v20
    dd 0x2ababa4a    ; 0102c: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01030: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01034: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 0103c: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01044: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690034, 0x0202bd5d    ; 0104c: v_cvt_pk_fp8_f32 v52.l, v93, v94
    dd 0xd7694034, 0x0202c15f    ; 01054: v_cvt_pk_fp8_f32 v52.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba395c    ; 0105c: v_mul_f32_e32 v93, v92, v28
    dd 0x2ababa4a    ; 01060: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01064: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01068: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01070: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01078: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003c, 0x0202bd5d    ; 01080: v_cvt_pk_fp8_f32 v60.l, v93, v94
    dd 0xd769403c, 0x0202c15f    ; 01088: v_cvt_pk_fp8_f32 v60.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c482    ; 01090: v_add_nc_u32_e32 v97, 2, v98
    dd 0xd72c004c, 0x00003b61    ; 01094: v_mul_lo_u32 v76, v97, s29
    dd 0x4a98034c    ; 0109c: v_add_nc_u32_e32 v76, v76, v1
    dd 0xd72c0054, 0x00003d61    ; 010a0: v_mul_lo_u32 v84, v97, s30
    dd 0xbf0a3b83    ; 010a8: s_cmp_lt_u32 3, s59
    dd 0xbfa101e3    ; 010ac: s_cbranch_scc0 483
    dd 0xd760004c, 0x02010708    ; 010b0: v_readlane_b32 s76, v8, 3
    dd 0xd760004d, 0x02011708    ; 010b8: v_readlane_b32 s77, v8, 11
    dd 0x7eb6024d    ; 010c0: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 010c4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 010c8: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2a2a40    ; 010cc: v_min_num_f32_e32 v21, s64, v21
    dd 0x2a4a4a40    ; 010d0: v_min_num_f32_e32 v37, s64, v37
    dd 0x2c4a4a41    ; 010d4: v_max_num_f32_e32 v37, s65, v37
    dd 0x10b62a42    ; 010d8: v_mul_f32_e32 v91, s66, v21
    dd 0x7eb64b5b    ; 010dc: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 010e0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 010e4: v_rcp_f32_e32 v91, v91
    dd 0x102ab715    ; 010e8: v_mul_f32_e32 v21, v21, v91
    dd 0x102a4b15    ; 010ec: v_mul_f32_e32 v21, v21, v37
    dd 0x102ab515    ; 010f0: v_mul_f32_e32 v21, v21, v90
    dd 0x32b62a90    ; 010f4: v_lshrrev_b32_e32 v91, 16, v21
    dd 0x36b6b681    ; 010f8: v_and_b32_e32 v91, 1, v91
    dd 0x4a2a2a43    ; 010fc: v_add_nc_u32_e32 v21, s67, v21
    dd 0x4a2a2b5b    ; 01100: v_add_nc_u32_e32 v21, v91, v21
    dd 0x362a2a44    ; 01104: v_and_b32_e32 v21, s68, v21
    dd 0x2a3a3a40    ; 01108: v_min_num_f32_e32 v29, s64, v29
    dd 0x2a5a5a40    ; 0110c: v_min_num_f32_e32 v45, s64, v45
    dd 0x2c5a5a41    ; 01110: v_max_num_f32_e32 v45, s65, v45
    dd 0x10b63a42    ; 01114: v_mul_f32_e32 v91, s66, v29
    dd 0x7eb64b5b    ; 01118: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0111c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01120: v_rcp_f32_e32 v91, v91
    dd 0x103ab71d    ; 01124: v_mul_f32_e32 v29, v29, v91
    dd 0x103a5b1d    ; 01128: v_mul_f32_e32 v29, v29, v45
    dd 0x103ab51d    ; 0112c: v_mul_f32_e32 v29, v29, v90
    dd 0x32b63a90    ; 01130: v_lshrrev_b32_e32 v91, 16, v29
    dd 0x36b6b681    ; 01134: v_and_b32_e32 v91, 1, v91
    dd 0x4a3a3a43    ; 01138: v_add_nc_u32_e32 v29, s67, v29
    dd 0x4a3a3b5b    ; 0113c: v_add_nc_u32_e32 v29, v91, v29
    dd 0x363a3a44    ; 01140: v_and_b32_e32 v29, s68, v29
    dd 0x36b62a45    ; 01144: v_and_b32_e32 v91, s69, v21
    dd 0x36b83a45    ; 01148: v_and_b32_e32 v92, s69, v29
    dd 0x2cb6b95b    ; 0114c: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 01150: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 01158: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 01160: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 01168: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 01170: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 01174: v_mul_f32_e32 v93, s71, v93
    dd 0x328aba97    ; 01178: v_lshrrev_b32_e32 v69, 23, v93
    dd 0x36baba48    ; 0117c: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 01180: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8a81    ; 01184: v_add_nc_u32_e32 v93, 1, v69
    dd 0x028abb45    ; 01188: v_cndmask_b32_e32 v69, v69, v93, vcc_lo
    dd 0x7eba0281    ; 0118c: v_mov_b32_e32 v93, 1
    dd 0x7c928a81    ; 01190: v_cmp_lt_u32_e32 vcc_lo, 1, v69
    dd 0x028a8b5d    ; 01194: v_cndmask_b32_e32 v69, v93, v69, vcc_lo
    dd 0x7eba0249    ; 01198: v_mov_b32_e32 v93, s73
    dd 0x7c928a49    ; 0119c: v_cmp_lt_u32_e32 vcc_lo, s73, v69
    dd 0x028abb45    ; 011a0: v_cndmask_b32_e32 v69, v69, v93, vcc_lo
    dd 0x4cb88a49    ; 011a4: v_sub_nc_u32_e32 v92, s73, v69
    dd 0x30b8b897    ; 011a8: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2b5c    ; 011ac: v_mul_f32_e32 v93, v92, v21
    dd 0x2ababa4a    ; 011b0: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 011b4: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 011b8: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 011c0: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 011c8: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690035, 0x0202bd5d    ; 011d0: v_cvt_pk_fp8_f32 v53.l, v93, v94
    dd 0xd7694035, 0x0202c15f    ; 011d8: v_cvt_pk_fp8_f32 v53.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3b5c    ; 011e0: v_mul_f32_e32 v93, v92, v29
    dd 0x2ababa4a    ; 011e4: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 011e8: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 011ec: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 011f4: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 011fc: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003d, 0x0202bd5d    ; 01204: v_cvt_pk_fp8_f32 v61.l, v93, v94
    dd 0xd769403d, 0x0202c15f    ; 0120c: v_cvt_pk_fp8_f32 v61.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c483    ; 01214: v_add_nc_u32_e32 v97, 3, v98
    dd 0xd72c004d, 0x00003b61    ; 01218: v_mul_lo_u32 v77, v97, s29
    dd 0x4a9a034d    ; 01220: v_add_nc_u32_e32 v77, v77, v1
    dd 0xd72c0055, 0x00003d61    ; 01224: v_mul_lo_u32 v85, v97, s30
    dd 0xbf0a3b84    ; 0122c: s_cmp_lt_u32 4, s59
    dd 0xbfa10182    ; 01230: s_cbranch_scc0 386
    dd 0xd760004c, 0x02010908    ; 01234: v_readlane_b32 s76, v8, 4
    dd 0xd760004d, 0x02011908    ; 0123c: v_readlane_b32 s77, v8, 12
    dd 0x7eb6024d    ; 01244: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 01248: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 0124c: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2c2c40    ; 01250: v_min_num_f32_e32 v22, s64, v22
    dd 0x2a4c4c40    ; 01254: v_min_num_f32_e32 v38, s64, v38
    dd 0x2c4c4c41    ; 01258: v_max_num_f32_e32 v38, s65, v38
    dd 0x10b62c42    ; 0125c: v_mul_f32_e32 v91, s66, v22
    dd 0x7eb64b5b    ; 01260: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 01264: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01268: v_rcp_f32_e32 v91, v91
    dd 0x102cb716    ; 0126c: v_mul_f32_e32 v22, v22, v91
    dd 0x102c4d16    ; 01270: v_mul_f32_e32 v22, v22, v38
    dd 0x102cb516    ; 01274: v_mul_f32_e32 v22, v22, v90
    dd 0x32b62c90    ; 01278: v_lshrrev_b32_e32 v91, 16, v22
    dd 0x36b6b681    ; 0127c: v_and_b32_e32 v91, 1, v91
    dd 0x4a2c2c43    ; 01280: v_add_nc_u32_e32 v22, s67, v22
    dd 0x4a2c2d5b    ; 01284: v_add_nc_u32_e32 v22, v91, v22
    dd 0x362c2c44    ; 01288: v_and_b32_e32 v22, s68, v22
    dd 0x2a3c3c40    ; 0128c: v_min_num_f32_e32 v30, s64, v30
    dd 0x2a5c5c40    ; 01290: v_min_num_f32_e32 v46, s64, v46
    dd 0x2c5c5c41    ; 01294: v_max_num_f32_e32 v46, s65, v46
    dd 0x10b63c42    ; 01298: v_mul_f32_e32 v91, s66, v30
    dd 0x7eb64b5b    ; 0129c: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 012a0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 012a4: v_rcp_f32_e32 v91, v91
    dd 0x103cb71e    ; 012a8: v_mul_f32_e32 v30, v30, v91
    dd 0x103c5d1e    ; 012ac: v_mul_f32_e32 v30, v30, v46
    dd 0x103cb51e    ; 012b0: v_mul_f32_e32 v30, v30, v90
    dd 0x32b63c90    ; 012b4: v_lshrrev_b32_e32 v91, 16, v30
    dd 0x36b6b681    ; 012b8: v_and_b32_e32 v91, 1, v91
    dd 0x4a3c3c43    ; 012bc: v_add_nc_u32_e32 v30, s67, v30
    dd 0x4a3c3d5b    ; 012c0: v_add_nc_u32_e32 v30, v91, v30
    dd 0x363c3c44    ; 012c4: v_and_b32_e32 v30, s68, v30
    dd 0x36b62c45    ; 012c8: v_and_b32_e32 v91, s69, v22
    dd 0x36b83c45    ; 012cc: v_and_b32_e32 v92, s69, v30
    dd 0x2cb6b95b    ; 012d0: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 012d4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 012dc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 012e4: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 012ec: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 012f4: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 012f8: v_mul_f32_e32 v93, s71, v93
    dd 0x328cba97    ; 012fc: v_lshrrev_b32_e32 v70, 23, v93
    dd 0x36baba48    ; 01300: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 01304: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8c81    ; 01308: v_add_nc_u32_e32 v93, 1, v70
    dd 0x028cbb46    ; 0130c: v_cndmask_b32_e32 v70, v70, v93, vcc_lo
    dd 0x7eba0281    ; 01310: v_mov_b32_e32 v93, 1
    dd 0x7c928c81    ; 01314: v_cmp_lt_u32_e32 vcc_lo, 1, v70
    dd 0x028c8d5d    ; 01318: v_cndmask_b32_e32 v70, v93, v70, vcc_lo
    dd 0x7eba0249    ; 0131c: v_mov_b32_e32 v93, s73
    dd 0x7c928c49    ; 01320: v_cmp_lt_u32_e32 vcc_lo, s73, v70
    dd 0x028cbb46    ; 01324: v_cndmask_b32_e32 v70, v70, v93, vcc_lo
    dd 0x4cb88c49    ; 01328: v_sub_nc_u32_e32 v92, s73, v70
    dd 0x30b8b897    ; 0132c: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2d5c    ; 01330: v_mul_f32_e32 v93, v92, v22
    dd 0x2ababa4a    ; 01334: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01338: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 0133c: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01344: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 0134c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690036, 0x0202bd5d    ; 01354: v_cvt_pk_fp8_f32 v54.l, v93, v94
    dd 0xd7694036, 0x0202c15f    ; 0135c: v_cvt_pk_fp8_f32 v54.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3d5c    ; 01364: v_mul_f32_e32 v93, v92, v30
    dd 0x2ababa4a    ; 01368: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 0136c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01370: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01378: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01380: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003e, 0x0202bd5d    ; 01388: v_cvt_pk_fp8_f32 v62.l, v93, v94
    dd 0xd769403e, 0x0202c15f    ; 01390: v_cvt_pk_fp8_f32 v62.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c484    ; 01398: v_add_nc_u32_e32 v97, 4, v98
    dd 0xd72c004e, 0x00003b61    ; 0139c: v_mul_lo_u32 v78, v97, s29
    dd 0x4a9c034e    ; 013a4: v_add_nc_u32_e32 v78, v78, v1
    dd 0xd72c0056, 0x00003d61    ; 013a8: v_mul_lo_u32 v86, v97, s30
    dd 0xbf0a3b85    ; 013b0: s_cmp_lt_u32 5, s59
    dd 0xbfa10121    ; 013b4: s_cbranch_scc0 289
    dd 0xd760004c, 0x02010b08    ; 013b8: v_readlane_b32 s76, v8, 5
    dd 0xd760004d, 0x02011b08    ; 013c0: v_readlane_b32 s77, v8, 13
    dd 0x7eb6024d    ; 013c8: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 013cc: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 013d0: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2e2e40    ; 013d4: v_min_num_f32_e32 v23, s64, v23
    dd 0x2a4e4e40    ; 013d8: v_min_num_f32_e32 v39, s64, v39
    dd 0x2c4e4e41    ; 013dc: v_max_num_f32_e32 v39, s65, v39
    dd 0x10b62e42    ; 013e0: v_mul_f32_e32 v91, s66, v23
    dd 0x7eb64b5b    ; 013e4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 013e8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 013ec: v_rcp_f32_e32 v91, v91
    dd 0x102eb717    ; 013f0: v_mul_f32_e32 v23, v23, v91
    dd 0x102e4f17    ; 013f4: v_mul_f32_e32 v23, v23, v39
    dd 0x102eb517    ; 013f8: v_mul_f32_e32 v23, v23, v90
    dd 0x32b62e90    ; 013fc: v_lshrrev_b32_e32 v91, 16, v23
    dd 0x36b6b681    ; 01400: v_and_b32_e32 v91, 1, v91
    dd 0x4a2e2e43    ; 01404: v_add_nc_u32_e32 v23, s67, v23
    dd 0x4a2e2f5b    ; 01408: v_add_nc_u32_e32 v23, v91, v23
    dd 0x362e2e44    ; 0140c: v_and_b32_e32 v23, s68, v23
    dd 0x2a3e3e40    ; 01410: v_min_num_f32_e32 v31, s64, v31
    dd 0x2a5e5e40    ; 01414: v_min_num_f32_e32 v47, s64, v47
    dd 0x2c5e5e41    ; 01418: v_max_num_f32_e32 v47, s65, v47
    dd 0x10b63e42    ; 0141c: v_mul_f32_e32 v91, s66, v31
    dd 0x7eb64b5b    ; 01420: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 01424: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01428: v_rcp_f32_e32 v91, v91
    dd 0x103eb71f    ; 0142c: v_mul_f32_e32 v31, v31, v91
    dd 0x103e5f1f    ; 01430: v_mul_f32_e32 v31, v31, v47
    dd 0x103eb51f    ; 01434: v_mul_f32_e32 v31, v31, v90
    dd 0x32b63e90    ; 01438: v_lshrrev_b32_e32 v91, 16, v31
    dd 0x36b6b681    ; 0143c: v_and_b32_e32 v91, 1, v91
    dd 0x4a3e3e43    ; 01440: v_add_nc_u32_e32 v31, s67, v31
    dd 0x4a3e3f5b    ; 01444: v_add_nc_u32_e32 v31, v91, v31
    dd 0x363e3e44    ; 01448: v_and_b32_e32 v31, s68, v31
    dd 0x36b62e45    ; 0144c: v_and_b32_e32 v91, s69, v23
    dd 0x36b83e45    ; 01450: v_and_b32_e32 v92, s69, v31
    dd 0x2cb6b95b    ; 01454: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 01458: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 01460: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 01468: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 01470: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 01478: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 0147c: v_mul_f32_e32 v93, s71, v93
    dd 0x328eba97    ; 01480: v_lshrrev_b32_e32 v71, 23, v93
    dd 0x36baba48    ; 01484: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 01488: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8e81    ; 0148c: v_add_nc_u32_e32 v93, 1, v71
    dd 0x028ebb47    ; 01490: v_cndmask_b32_e32 v71, v71, v93, vcc_lo
    dd 0x7eba0281    ; 01494: v_mov_b32_e32 v93, 1
    dd 0x7c928e81    ; 01498: v_cmp_lt_u32_e32 vcc_lo, 1, v71
    dd 0x028e8f5d    ; 0149c: v_cndmask_b32_e32 v71, v93, v71, vcc_lo
    dd 0x7eba0249    ; 014a0: v_mov_b32_e32 v93, s73
    dd 0x7c928e49    ; 014a4: v_cmp_lt_u32_e32 vcc_lo, s73, v71
    dd 0x028ebb47    ; 014a8: v_cndmask_b32_e32 v71, v71, v93, vcc_lo
    dd 0x4cb88e49    ; 014ac: v_sub_nc_u32_e32 v92, s73, v71
    dd 0x30b8b897    ; 014b0: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2f5c    ; 014b4: v_mul_f32_e32 v93, v92, v23
    dd 0x2ababa4a    ; 014b8: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 014bc: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 014c0: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 014c8: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 014d0: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690037, 0x0202bd5d    ; 014d8: v_cvt_pk_fp8_f32 v55.l, v93, v94
    dd 0xd7694037, 0x0202c15f    ; 014e0: v_cvt_pk_fp8_f32 v55.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3f5c    ; 014e8: v_mul_f32_e32 v93, v92, v31
    dd 0x2ababa4a    ; 014ec: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 014f0: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 014f4: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 014fc: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01504: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003f, 0x0202bd5d    ; 0150c: v_cvt_pk_fp8_f32 v63.l, v93, v94
    dd 0xd769403f, 0x0202c15f    ; 01514: v_cvt_pk_fp8_f32 v63.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c485    ; 0151c: v_add_nc_u32_e32 v97, 5, v98
    dd 0xd72c004f, 0x00003b61    ; 01520: v_mul_lo_u32 v79, v97, s29
    dd 0x4a9e034f    ; 01528: v_add_nc_u32_e32 v79, v79, v1
    dd 0xd72c0057, 0x00003d61    ; 0152c: v_mul_lo_u32 v87, v97, s30
    dd 0xbf0a3b86    ; 01534: s_cmp_lt_u32 6, s59
    dd 0xbfa100c0    ; 01538: s_cbranch_scc0 192
    dd 0xd760004c, 0x02010d08    ; 0153c: v_readlane_b32 s76, v8, 6
    dd 0xd760004d, 0x02011d08    ; 01544: v_readlane_b32 s77, v8, 14
    dd 0x7eb6024d    ; 0154c: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 01550: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 01554: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a303040    ; 01558: v_min_num_f32_e32 v24, s64, v24
    dd 0x2a505040    ; 0155c: v_min_num_f32_e32 v40, s64, v40
    dd 0x2c505041    ; 01560: v_max_num_f32_e32 v40, s65, v40
    dd 0x10b63042    ; 01564: v_mul_f32_e32 v91, s66, v24
    dd 0x7eb64b5b    ; 01568: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0156c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01570: v_rcp_f32_e32 v91, v91
    dd 0x1030b718    ; 01574: v_mul_f32_e32 v24, v24, v91
    dd 0x10305118    ; 01578: v_mul_f32_e32 v24, v24, v40
    dd 0x1030b518    ; 0157c: v_mul_f32_e32 v24, v24, v90
    dd 0x32b63090    ; 01580: v_lshrrev_b32_e32 v91, 16, v24
    dd 0x36b6b681    ; 01584: v_and_b32_e32 v91, 1, v91
    dd 0x4a303043    ; 01588: v_add_nc_u32_e32 v24, s67, v24
    dd 0x4a30315b    ; 0158c: v_add_nc_u32_e32 v24, v91, v24
    dd 0x36303044    ; 01590: v_and_b32_e32 v24, s68, v24
    dd 0x2a404040    ; 01594: v_min_num_f32_e32 v32, s64, v32
    dd 0x2a606040    ; 01598: v_min_num_f32_e32 v48, s64, v48
    dd 0x2c606041    ; 0159c: v_max_num_f32_e32 v48, s65, v48
    dd 0x10b64042    ; 015a0: v_mul_f32_e32 v91, s66, v32
    dd 0x7eb64b5b    ; 015a4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 015a8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 015ac: v_rcp_f32_e32 v91, v91
    dd 0x1040b720    ; 015b0: v_mul_f32_e32 v32, v32, v91
    dd 0x10406120    ; 015b4: v_mul_f32_e32 v32, v32, v48
    dd 0x1040b520    ; 015b8: v_mul_f32_e32 v32, v32, v90
    dd 0x32b64090    ; 015bc: v_lshrrev_b32_e32 v91, 16, v32
    dd 0x36b6b681    ; 015c0: v_and_b32_e32 v91, 1, v91
    dd 0x4a404043    ; 015c4: v_add_nc_u32_e32 v32, s67, v32
    dd 0x4a40415b    ; 015c8: v_add_nc_u32_e32 v32, v91, v32
    dd 0x36404044    ; 015cc: v_and_b32_e32 v32, s68, v32
    dd 0x36b63045    ; 015d0: v_and_b32_e32 v91, s69, v24
    dd 0x36b84045    ; 015d4: v_and_b32_e32 v92, s69, v32
    dd 0x2cb6b95b    ; 015d8: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 015dc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 015e4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 015ec: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 015f4: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 015fc: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 01600: v_mul_f32_e32 v93, s71, v93
    dd 0x3290ba97    ; 01604: v_lshrrev_b32_e32 v72, 23, v93
    dd 0x36baba48    ; 01608: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 0160c: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba9081    ; 01610: v_add_nc_u32_e32 v93, 1, v72
    dd 0x0290bb48    ; 01614: v_cndmask_b32_e32 v72, v72, v93, vcc_lo
    dd 0x7eba0281    ; 01618: v_mov_b32_e32 v93, 1
    dd 0x7c929081    ; 0161c: v_cmp_lt_u32_e32 vcc_lo, 1, v72
    dd 0x0290915d    ; 01620: v_cndmask_b32_e32 v72, v93, v72, vcc_lo
    dd 0x7eba0249    ; 01624: v_mov_b32_e32 v93, s73
    dd 0x7c929049    ; 01628: v_cmp_lt_u32_e32 vcc_lo, s73, v72
    dd 0x0290bb48    ; 0162c: v_cndmask_b32_e32 v72, v72, v93, vcc_lo
    dd 0x4cb89049    ; 01630: v_sub_nc_u32_e32 v92, s73, v72
    dd 0x30b8b897    ; 01634: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba315c    ; 01638: v_mul_f32_e32 v93, v92, v24
    dd 0x2ababa4a    ; 0163c: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01640: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01644: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 0164c: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01654: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690038, 0x0202bd5d    ; 0165c: v_cvt_pk_fp8_f32 v56.l, v93, v94
    dd 0xd7694038, 0x0202c15f    ; 01664: v_cvt_pk_fp8_f32 v56.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba415c    ; 0166c: v_mul_f32_e32 v93, v92, v32
    dd 0x2ababa4a    ; 01670: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01674: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01678: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01680: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01688: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690040, 0x0202bd5d    ; 01690: v_cvt_pk_fp8_f32 v64.l, v93, v94
    dd 0xd7694040, 0x0202c15f    ; 01698: v_cvt_pk_fp8_f32 v64.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c486    ; 016a0: v_add_nc_u32_e32 v97, 6, v98
    dd 0xd72c0050, 0x00003b61    ; 016a4: v_mul_lo_u32 v80, v97, s29
    dd 0x4aa00350    ; 016ac: v_add_nc_u32_e32 v80, v80, v1
    dd 0xd72c0058, 0x00003d61    ; 016b0: v_mul_lo_u32 v88, v97, s30
    dd 0xbf0a3b87    ; 016b8: s_cmp_lt_u32 7, s59
    dd 0xbfa1005f    ; 016bc: s_cbranch_scc0 95
    dd 0xd760004c, 0x02010f08    ; 016c0: v_readlane_b32 s76, v8, 7
    dd 0xd760004d, 0x02011f08    ; 016c8: v_readlane_b32 s77, v8, 15
    dd 0x7eb6024d    ; 016d0: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 016d4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 016d8: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a323240    ; 016dc: v_min_num_f32_e32 v25, s64, v25
    dd 0x2a525240    ; 016e0: v_min_num_f32_e32 v41, s64, v41
    dd 0x2c525241    ; 016e4: v_max_num_f32_e32 v41, s65, v41
    dd 0x10b63242    ; 016e8: v_mul_f32_e32 v91, s66, v25
    dd 0x7eb64b5b    ; 016ec: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 016f0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 016f4: v_rcp_f32_e32 v91, v91
    dd 0x1032b719    ; 016f8: v_mul_f32_e32 v25, v25, v91
    dd 0x10325319    ; 016fc: v_mul_f32_e32 v25, v25, v41
    dd 0x1032b519    ; 01700: v_mul_f32_e32 v25, v25, v90
    dd 0x32b63290    ; 01704: v_lshrrev_b32_e32 v91, 16, v25
    dd 0x36b6b681    ; 01708: v_and_b32_e32 v91, 1, v91
    dd 0x4a323243    ; 0170c: v_add_nc_u32_e32 v25, s67, v25
    dd 0x4a32335b    ; 01710: v_add_nc_u32_e32 v25, v91, v25
    dd 0x36323244    ; 01714: v_and_b32_e32 v25, s68, v25
    dd 0x2a424240    ; 01718: v_min_num_f32_e32 v33, s64, v33
    dd 0x2a626240    ; 0171c: v_min_num_f32_e32 v49, s64, v49
    dd 0x2c626241    ; 01720: v_max_num_f32_e32 v49, s65, v49
    dd 0x10b64242    ; 01724: v_mul_f32_e32 v91, s66, v33
    dd 0x7eb64b5b    ; 01728: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0172c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01730: v_rcp_f32_e32 v91, v91
    dd 0x1042b721    ; 01734: v_mul_f32_e32 v33, v33, v91
    dd 0x10426321    ; 01738: v_mul_f32_e32 v33, v33, v49
    dd 0x1042b521    ; 0173c: v_mul_f32_e32 v33, v33, v90
    dd 0x32b64290    ; 01740: v_lshrrev_b32_e32 v91, 16, v33
    dd 0x36b6b681    ; 01744: v_and_b32_e32 v91, 1, v91
    dd 0x4a424243    ; 01748: v_add_nc_u32_e32 v33, s67, v33
    dd 0x4a42435b    ; 0174c: v_add_nc_u32_e32 v33, v91, v33
    dd 0x36424244    ; 01750: v_and_b32_e32 v33, s68, v33
    dd 0x36b63245    ; 01754: v_and_b32_e32 v91, s69, v25
    dd 0x36b84245    ; 01758: v_and_b32_e32 v92, s69, v33
    dd 0x2cb6b95b    ; 0175c: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 01760: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 01768: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 01770: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 01778: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 01780: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 01784: v_mul_f32_e32 v93, s71, v93
    dd 0x3292ba97    ; 01788: v_lshrrev_b32_e32 v73, 23, v93
    dd 0x36baba48    ; 0178c: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 01790: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba9281    ; 01794: v_add_nc_u32_e32 v93, 1, v73
    dd 0x0292bb49    ; 01798: v_cndmask_b32_e32 v73, v73, v93, vcc_lo
    dd 0x7eba0281    ; 0179c: v_mov_b32_e32 v93, 1
    dd 0x7c929281    ; 017a0: v_cmp_lt_u32_e32 vcc_lo, 1, v73
    dd 0x0292935d    ; 017a4: v_cndmask_b32_e32 v73, v93, v73, vcc_lo
    dd 0x7eba0249    ; 017a8: v_mov_b32_e32 v93, s73
    dd 0x7c929249    ; 017ac: v_cmp_lt_u32_e32 vcc_lo, s73, v73
    dd 0x0292bb49    ; 017b0: v_cndmask_b32_e32 v73, v73, v93, vcc_lo
    dd 0x4cb89249    ; 017b4: v_sub_nc_u32_e32 v92, s73, v73
    dd 0x30b8b897    ; 017b8: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba335c    ; 017bc: v_mul_f32_e32 v93, v92, v25
    dd 0x2ababa4a    ; 017c0: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 017c4: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 017c8: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 017d0: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 017d8: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690039, 0x0202bd5d    ; 017e0: v_cvt_pk_fp8_f32 v57.l, v93, v94
    dd 0xd7694039, 0x0202c15f    ; 017e8: v_cvt_pk_fp8_f32 v57.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba435c    ; 017f0: v_mul_f32_e32 v93, v92, v33
    dd 0x2ababa4a    ; 017f4: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 017f8: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 017fc: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01804: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 0180c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690041, 0x0202bd5d    ; 01814: v_cvt_pk_fp8_f32 v65.l, v93, v94
    dd 0xd7694041, 0x0202c15f    ; 0181c: v_cvt_pk_fp8_f32 v65.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c487    ; 01824: v_add_nc_u32_e32 v97, 7, v98
    dd 0xd72c0051, 0x00003b61    ; 01828: v_mul_lo_u32 v81, v97, s29
    dd 0x4aa20351    ; 01830: v_add_nc_u32_e32 v81, v81, v1
    dd 0xd72c0059, 0x00003d61    ; 01834: v_mul_lo_u32 v89, v97, s30
    dd 0x8450843c    ; 0183c: s_lshl_b32 s80, s60, 4
    dd 0x964c1d50    ; 01840: s_mul_i32 s76, s80, s29
    dd 0x96cd1d50    ; 01844: s_mul_hi_u32 s77, s80, s29
    dd 0x964e1e50    ; 01848: s_mul_i32 s78, s80, s30
    dd 0x96cf1e50    ; 0184c: s_mul_hi_u32 s79, s80, s30
    dd 0x8450852e    ; 01850: s_lshl_b32 s80, s46, 5
    dd 0x804c504c    ; 01854: s_add_co_u32 s76, s76, s80
    dd 0x824d804d    ; 01858: s_add_co_ci_u32 s77, s77, 0
    dd 0x804c164c    ; 0185c: s_add_co_u32 s76, s76, s22
    dd 0x824d174d    ; 01860: s_add_co_ci_u32 s77, s77, s23
    dd 0x804e2e4e    ; 01864: s_add_co_u32 s78, s78, s46
    dd 0x824f804f    ; 01868: s_add_co_ci_u32 s79, s79, 0
    dd 0x804e184e    ; 0186c: s_add_co_u32 s78, s78, s24
    dd 0x824f194f    ; 01870: s_add_co_ci_u32 s79, s79, s25
    dd 0xbf0a883b    ; 01874: s_cmp_lt_u32 s59, 8
    dd 0x9850883b    ; 01878: s_cselect_b32 s80, s59, 8
    dd 0x80d1883b    ; 0187c: s_sub_co_u32 s81, s59, 8
    dd 0xbf0a883b    ; 01880: s_cmp_lt_u32 s59, 8
    dd 0x98515180    ; 01884: s_cselect_b32 s81, 0, s81
    dd 0xbf880f9f    ; 01888: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0x11111111    ; 0188c: s_mov_b32 exec_lo, 0x11111111
    dd 0xbf0a5080    ; 01894: s_cmp_lt_u32 0, s80
    dd 0xbfa10066    ; 01898: s_cbranch_scc0 102
    dd 0xbf068051    ; 0189c: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 018a0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 018a4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 018a8: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x19000000, 0x0000004a    ; 018b0: global_store_b32 v74, v50, s[76:77]
    dd 0xee06804c, 0x1d000000, 0x0000104a    ; 018bc: global_store_b32 v74, v58, s[76:77] offset:16
    dd 0xbf0a5081    ; 018c8: s_cmp_lt_u32 1, s80
    dd 0xbfa10059    ; 018cc: s_cbranch_scc0 89
    dd 0xbf068151    ; 018d0: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 018d4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 018d8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 018dc: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x19800000, 0x0000004b    ; 018e4: global_store_b32 v75, v51, s[76:77]
    dd 0xee06804c, 0x1d800000, 0x0000104b    ; 018f0: global_store_b32 v75, v59, s[76:77] offset:16
    dd 0xbf0a5082    ; 018fc: s_cmp_lt_u32 2, s80
    dd 0xbfa1004c    ; 01900: s_cbranch_scc0 76
    dd 0xbf068251    ; 01904: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 01908: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0190c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 01910: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1a000000, 0x0000004c    ; 01918: global_store_b32 v76, v52, s[76:77]
    dd 0xee06804c, 0x1e000000, 0x0000104c    ; 01924: global_store_b32 v76, v60, s[76:77] offset:16
    dd 0xbf0a5083    ; 01930: s_cmp_lt_u32 3, s80
    dd 0xbfa1003f    ; 01934: s_cbranch_scc0 63
    dd 0xbf068351    ; 01938: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 0193c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01940: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 01944: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1a800000, 0x0000004d    ; 0194c: global_store_b32 v77, v53, s[76:77]
    dd 0xee06804c, 0x1e800000, 0x0000104d    ; 01958: global_store_b32 v77, v61, s[76:77] offset:16
    dd 0xbf0a5084    ; 01964: s_cmp_lt_u32 4, s80
    dd 0xbfa10032    ; 01968: s_cbranch_scc0 50
    dd 0xbf068451    ; 0196c: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 01970: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01974: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 01978: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1b000000, 0x0000004e    ; 01980: global_store_b32 v78, v54, s[76:77]
    dd 0xee06804c, 0x1f000000, 0x0000104e    ; 0198c: global_store_b32 v78, v62, s[76:77] offset:16
    dd 0xbf0a5085    ; 01998: s_cmp_lt_u32 5, s80
    dd 0xbfa10025    ; 0199c: s_cbranch_scc0 37
    dd 0xbf068551    ; 019a0: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 019a4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 019a8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 019ac: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1b800000, 0x0000004f    ; 019b4: global_store_b32 v79, v55, s[76:77]
    dd 0xee06804c, 0x1f800000, 0x0000104f    ; 019c0: global_store_b32 v79, v63, s[76:77] offset:16
    dd 0xbf0a5086    ; 019cc: s_cmp_lt_u32 6, s80
    dd 0xbfa10018    ; 019d0: s_cbranch_scc0 24
    dd 0xbf068651    ; 019d4: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 019d8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 019dc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 019e0: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1c000000, 0x00000050    ; 019e8: global_store_b32 v80, v56, s[76:77]
    dd 0xee06804c, 0x20000000, 0x00001050    ; 019f4: global_store_b32 v80, v64, s[76:77] offset:16
    dd 0xbf0a5087    ; 01a00: s_cmp_lt_u32 7, s80
    dd 0xbfa1000b    ; 01a04: s_cbranch_scc0 11
    dd 0xbf068751    ; 01a08: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 01a0c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01a10: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 01a14: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1c800000, 0x00000051    ; 01a1c: global_store_b32 v81, v57, s[76:77]
    dd 0xee06804c, 0x20800000, 0x00001051    ; 01a28: global_store_b32 v81, v65, s[76:77] offset:16
    dd 0xbfc50000    ; 01a34: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00010001    ; 01a38: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 01a40: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 01a44: s_cbranch_scc0 78
    dd 0xbf068051    ; 01a48: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 01a4c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01a50: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01a54: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x21000000, 0x00000052    ; 01a5c: global_store_b8 v82, v66, s[78:79]
    dd 0xbf0a5081    ; 01a68: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 01a6c: s_cbranch_scc0 68
    dd 0xbf068151    ; 01a70: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 01a74: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01a78: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01a7c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x21800000, 0x00000053    ; 01a84: global_store_b8 v83, v67, s[78:79]
    dd 0xbf0a5082    ; 01a90: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 01a94: s_cbranch_scc0 58
    dd 0xbf068251    ; 01a98: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 01a9c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01aa0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01aa4: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x22000000, 0x00000054    ; 01aac: global_store_b8 v84, v68, s[78:79]
    dd 0xbf0a5083    ; 01ab8: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 01abc: s_cbranch_scc0 48
    dd 0xbf068351    ; 01ac0: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 01ac4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01ac8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01acc: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x22800000, 0x00000055    ; 01ad4: global_store_b8 v85, v69, s[78:79]
    dd 0xbf0a5084    ; 01ae0: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 01ae4: s_cbranch_scc0 38
    dd 0xbf068451    ; 01ae8: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 01aec: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01af0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01af4: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x23000000, 0x00000056    ; 01afc: global_store_b8 v86, v70, s[78:79]
    dd 0xbf0a5085    ; 01b08: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 01b0c: s_cbranch_scc0 28
    dd 0xbf068551    ; 01b10: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 01b14: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01b18: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01b1c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x23800000, 0x00000057    ; 01b24: global_store_b8 v87, v71, s[78:79]
    dd 0xbf0a5086    ; 01b30: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 01b34: s_cbranch_scc0 18
    dd 0xbf068651    ; 01b38: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 01b3c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01b40: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01b44: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x24000000, 0x00000058    ; 01b4c: global_store_b8 v88, v72, s[78:79]
    dd 0xbf0a5087    ; 01b58: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 01b5c: s_cbranch_scc0 8
    dd 0xbf068751    ; 01b60: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 01b64: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01b68: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01b6c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x24800000, 0x00000059    ; 01b74: global_store_b8 v89, v73, s[78:79]
    dd 0xbfc50000    ; 01b80: s_wait_xcnt 0x0
    dd 0xbf068039    ; 01b84: s_cmp_eq_u32 s57, 0
    dd 0xbfa200b2    ; 01b88: s_cbranch_scc1 178
    dd 0xbefe00ff, 0x00010001    ; 01b8c: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 01b94: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 01b98: s_cbranch_scc0 78
    dd 0xbf068051    ; 01b9c: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 01ba0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01ba4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01ba8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000152    ; 01bb0: global_store_b16 v82, v101, s[78:79] offset:1
    dd 0xbf0a5081    ; 01bbc: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 01bc0: s_cbranch_scc0 68
    dd 0xbf068151    ; 01bc4: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 01bc8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01bcc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01bd0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000153    ; 01bd8: global_store_b16 v83, v101, s[78:79] offset:1
    dd 0xbf0a5082    ; 01be4: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 01be8: s_cbranch_scc0 58
    dd 0xbf068251    ; 01bec: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 01bf0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01bf4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01bf8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000154    ; 01c00: global_store_b16 v84, v101, s[78:79] offset:1
    dd 0xbf0a5083    ; 01c0c: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 01c10: s_cbranch_scc0 48
    dd 0xbf068351    ; 01c14: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 01c18: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01c1c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01c20: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000155    ; 01c28: global_store_b16 v85, v101, s[78:79] offset:1
    dd 0xbf0a5084    ; 01c34: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 01c38: s_cbranch_scc0 38
    dd 0xbf068451    ; 01c3c: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 01c40: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01c44: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01c48: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000156    ; 01c50: global_store_b16 v86, v101, s[78:79] offset:1
    dd 0xbf0a5085    ; 01c5c: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 01c60: s_cbranch_scc0 28
    dd 0xbf068551    ; 01c64: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 01c68: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01c6c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01c70: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000157    ; 01c78: global_store_b16 v87, v101, s[78:79] offset:1
    dd 0xbf0a5086    ; 01c84: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 01c88: s_cbranch_scc0 18
    dd 0xbf068651    ; 01c8c: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 01c90: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01c94: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01c98: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000158    ; 01ca0: global_store_b16 v88, v101, s[78:79] offset:1
    dd 0xbf0a5087    ; 01cac: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 01cb0: s_cbranch_scc0 8
    dd 0xbf068751    ; 01cb4: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 01cb8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01cbc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 01cc0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000159    ; 01cc8: global_store_b16 v89, v101, s[78:79] offset:1
    dd 0xbfc50000    ; 01cd4: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 01cd8: s_mov_b32 exec_lo, -1
    dd 0xbf88ff83    ; 01cdc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4ccc0306    ; 01ce0: v_sub_nc_u32_e32 v102, v6, v1
    dd 0x4a94cd4a    ; 01ce4: v_add_nc_u32_e32 v74, v74, v102
    dd 0x4a96cd4b    ; 01ce8: v_add_nc_u32_e32 v75, v75, v102
    dd 0x4a98cd4c    ; 01cec: v_add_nc_u32_e32 v76, v76, v102
    dd 0x4a9acd4d    ; 01cf0: v_add_nc_u32_e32 v77, v77, v102
    dd 0x4a9ccd4e    ; 01cf4: v_add_nc_u32_e32 v78, v78, v102
    dd 0x4a9ecd4f    ; 01cf8: v_add_nc_u32_e32 v79, v79, v102
    dd 0x4aa0cd50    ; 01cfc: v_add_nc_u32_e32 v80, v80, v102
    dd 0x4aa2cd51    ; 01d00: v_add_nc_u32_e32 v81, v81, v102
    dd 0xbf880f9f    ; 01d04: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0xffffffff    ; 01d08: s_mov_b32 exec_lo, lit(0xffffffff)
    dd 0xbf0a5080    ; 01d10: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 01d14: s_cbranch_scc0 78
    dd 0xbf068051    ; 01d18: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 01d1c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01d20: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01d24: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204a    ; 01d2c: global_store_b32 v74, v100, s[76:77] offset:32
    dd 0xbf0a5081    ; 01d38: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 01d3c: s_cbranch_scc0 68
    dd 0xbf068151    ; 01d40: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 01d44: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01d48: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01d4c: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204b    ; 01d54: global_store_b32 v75, v100, s[76:77] offset:32
    dd 0xbf0a5082    ; 01d60: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 01d64: s_cbranch_scc0 58
    dd 0xbf068251    ; 01d68: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 01d6c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01d70: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01d74: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204c    ; 01d7c: global_store_b32 v76, v100, s[76:77] offset:32
    dd 0xbf0a5083    ; 01d88: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 01d8c: s_cbranch_scc0 48
    dd 0xbf068351    ; 01d90: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 01d94: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01d98: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01d9c: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204d    ; 01da4: global_store_b32 v77, v100, s[76:77] offset:32
    dd 0xbf0a5084    ; 01db0: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 01db4: s_cbranch_scc0 38
    dd 0xbf068451    ; 01db8: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 01dbc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01dc0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01dc4: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204e    ; 01dcc: global_store_b32 v78, v100, s[76:77] offset:32
    dd 0xbf0a5085    ; 01dd8: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 01ddc: s_cbranch_scc0 28
    dd 0xbf068551    ; 01de0: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 01de4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01de8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01dec: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204f    ; 01df4: global_store_b32 v79, v100, s[76:77] offset:32
    dd 0xbf0a5086    ; 01e00: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 01e04: s_cbranch_scc0 18
    dd 0xbf068651    ; 01e08: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 01e0c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01e10: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01e14: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x00002050    ; 01e1c: global_store_b32 v80, v100, s[76:77] offset:32
    dd 0xbf0a5087    ; 01e28: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 01e2c: s_cbranch_scc0 8
    dd 0xbf068751    ; 01e30: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 01e34: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01e38: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01e3c: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x00002051    ; 01e44: global_store_b32 v81, v100, s[76:77] offset:32
    dd 0xbfc50000    ; 01e50: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 01e54: s_mov_b32 exec_lo, -1
    dd 0xbfc10000    ; 01e58: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 01e5c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 01e60: s_endpgm
