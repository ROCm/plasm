; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Shared and routed gate/up projection, 17..48 rows, three buffers, epilogue row early exit.
; LDS 116224 B, kernarg 160 B, code 18888 B.
bits 64

    db 0x00, 0xc6, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xa0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x40, 0x09, 0x00, 0x00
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
    dd 0xf4001700, 0xf8000090    ; 00038: s_load_b32 s92, s[0:1], 0x90
    dd 0xbfc50000    ; 00040: s_wait_xcnt 0x0
    dd 0xbfc70000    ; 00044: s_wait_kmcnt 0x0
    dd 0x7e060500    ; 00048: v_readfirstlane_b32 s3, v0
    dd 0x85038503    ; 0004c: s_lshr_b32 s3, s3, 5
    dd 0xbf88ff83    ; 00050: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3600009f    ; 00054: v_and_b32_e32 v0, 31, v0
    dd 0x3602008f    ; 00058: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 0005c: v_lshrrev_b32_e32 v2, 4, v0
    dd 0xbec400ff, 0x00001400    ; 00060: s_mov_b32 s68, 0x1400
    dd 0xbf06441b    ; 00068: s_cmp_eq_u32 s27, s68
    dd 0xbfa11253    ; 0006c: s_cbranch_scc0 4691
    dd 0xbf108022    ; 00070: s_cmp_eq_u64 s[34:35], 0
    dd 0xbfa20003    ; 00074: s_cbranch_scc1 3
    dd 0xf4400691, 0xf8000000    ; 00078: s_load_b32 s26, s[34:35], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 00080: s_wait_kmcnt 0x0
    dd 0xbf06c11a    ; 00084: s_cmp_eq_u32 s26, -1
    dd 0xbfa2124c    ; 00088: s_cbranch_scc1 4684
    dd 0xbf06801a    ; 0008c: s_cmp_eq_u32 s26, 0
    dd 0xbfa2124a    ; 00090: s_cbranch_scc1 4682
    dd 0xbec400ff, 0x00000240    ; 00094: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 0009c: s_cmp_eq_u32 s28, s68
    dd 0xbfa10005    ; 000a0: s_cbranch_scc0 5
    dd 0xbeb90083    ; 000a4: s_mov_b32 s57, 3
    dd 0xbebb0081    ; 000a8: s_mov_b32 s59, 1
    dd 0xbebc0092    ; 000ac: s_mov_b32 s60, 18
    dd 0xbebd0084    ; 000b0: s_mov_b32 s61, 4
    dd 0xbfa00009    ; 000b4: s_branch 9
    dd 0xbec400ff, 0x00000900    ; 000b8: s_mov_b32 s68, 0x900
    dd 0xbf06441c    ; 000c0: s_cmp_eq_u32 s28, s68
    dd 0xbfa1123d    ; 000c4: s_cbranch_scc0 4669
    dd 0xbeb9008c    ; 000c8: s_mov_b32 s57, 12
    dd 0xbebb0083    ; 000cc: s_mov_b32 s59, 3
    dd 0xbebc00ff, 0x00000048    ; 000d0: s_mov_b32 s60, 0x48
    dd 0xbebd0086    ; 000d8: s_mov_b32 s61, 6
    dd 0x804b8f5c    ; 000dc: s_add_co_u32 s75, s92, 15
    dd 0x854b844b    ; 000e0: s_lshr_b32 s75, s75, 4
    dd 0x964c3c4b    ; 000e4: s_mul_i32 s76, s75, s60
    dd 0xbf0a4c02    ; 000e8: s_cmp_lt_u32 s2, s76
    dd 0xbfa20933    ; 000ec: s_cbranch_scc1 2355
    dd 0x80c44c02    ; 000f0: s_sub_co_u32 s68, s2, s76
    dd 0xbec500ff, 0xaaaaaaab    ; 000f4: s_mov_b32 s69, 0xaaaaaaab
    dd 0x96ac4544    ; 000fc: s_mul_hi_u32 s44, s68, s69
    dd 0x852c3b2c    ; 00100: s_lshr_b32 s44, s44, s59
    dd 0xbf0a1a2c    ; 00104: s_cmp_lt_u32 s44, s26
    dd 0xbfa1122c    ; 00108: s_cbranch_scc0 4652
    dd 0x9645392c    ; 0010c: s_mul_i32 s69, s44, s57
    dd 0x80ae4544    ; 00110: s_sub_co_u32 s46, s68, s69
    dd 0x962e862e    ; 00114: s_mul_i32 s46, s46, 6
    dd 0x802e032e    ; 00118: s_add_co_u32 s46, s46, s3
    dd 0x842f812e    ; 0011c: s_lshl_b32 s47, s46, 1
    dd 0xbec400ff, 0x000000d0    ; 00120: s_mov_b32 s68, 0xd0
    dd 0x9646442c    ; 00128: s_mul_i32 s70, s44, s68
    dd 0x96c7442c    ; 0012c: s_mul_hi_u32 s71, s44, s68
    dd 0x80144614    ; 00130: s_add_co_u32 s20, s20, s70
    dd 0x82154715    ; 00134: s_add_co_ci_u32 s21, s21, s71
    dd 0xf4004c0a, 0xf8000000    ; 00138: s_load_b128 s[48:51], s[20:21], 0x0
    dd 0xbfc70000    ; 00140: s_wait_kmcnt 0x0
    dd 0xbea60080    ; 00144: s_mov_b32 s38, 0
    dd 0xbead0030    ; 00148: s_mov_b32 s45, s48
    dd 0xbea40031    ; 0014c: s_mov_b32 s36, s49
    dd 0xbea50032    ; 00150: s_mov_b32 s37, s50
    dd 0xbeab0024    ; 00154: s_mov_b32 s43, s36
    dd 0xbf06802b    ; 00158: s_cmp_eq_u32 s43, 0
    dd 0xbfa21217    ; 0015c: s_cbranch_scc1 4631
    dd 0x300c0282    ; 00160: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbf880f9f    ; 00164: s_wait_alu depctr_va_vdst(0)
    dd 0xee050014, 0x00000007, 0x00001006    ; 00168: global_load_b32 v7, v6, s[20:21] offset:16
    dd 0xee050014, 0x00000008, 0x00005006    ; 00174: global_load_b32 v8, v6, s[20:21] offset:80
    dd 0xbec400ff, 0x0000a000    ; 00180: s_mov_b32 s68, 0xa000
    dd 0x9644442f    ; 00188: s_mul_i32 s68, s47, s68
    dd 0x96461f2d    ; 0018c: s_mul_i32 s70, s45, s31
    dd 0x96c71f2d    ; 00190: s_mul_hi_u32 s71, s45, s31
    dd 0x80464446    ; 00194: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 00198: s_add_co_ci_u32 s71, s71, 0
    dd 0x800c460c    ; 0019c: s_add_co_u32 s12, s12, s70
    dd 0x820d470d    ; 001a0: s_add_co_ci_u32 s13, s13, s71
    dd 0x80104610    ; 001a4: s_add_co_u32 s16, s16, s70
    dd 0x82114711    ; 001a8: s_add_co_ci_u32 s17, s17, s71
    dd 0xbec400ff, 0x00000a00    ; 001ac: s_mov_b32 s68, 0xa00
    dd 0x9644442f    ; 001b4: s_mul_i32 s68, s47, s68
    dd 0x9646202d    ; 001b8: s_mul_i32 s70, s45, s32
    dd 0x96c7202d    ; 001bc: s_mul_hi_u32 s71, s45, s32
    dd 0x80464446    ; 001c0: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 001c4: s_add_co_ci_u32 s71, s71, 0
    dd 0x800e460e    ; 001c8: s_add_co_u32 s14, s14, s70
    dd 0x820f470f    ; 001cc: s_add_co_ci_u32 s15, s15, s71
    dd 0x80124612    ; 001d0: s_add_co_u32 s18, s18, s70
    dd 0x82134713    ; 001d4: s_add_co_ci_u32 s19, s19, s71
    dd 0xbeb800ff, 0x03010200    ; 001d8: s_mov_b32 s56, 0x3010200
    dd 0xbecc0081    ; 001e0: s_mov_b32 s76, 1
    dd 0xbed000ff, 0x00020000    ; 001e4: s_mov_b32 s80, 0x20000
    dd 0xbed100ff, 0x02000000    ; 001ec: s_mov_b32 s81, 0x2000000
    dd 0xbed200ff, 0x00010000    ; 001f4: s_mov_b32 s82, 0x10000
    dd 0xbed300ff, 0x02000000    ; 001fc: s_mov_b32 s83, 0x2000000
    dd 0xbed40081    ; 00204: s_mov_b32 s84, 1
    dd 0xbed500ff, 0x00000200    ; 00208: s_mov_b32 s85, 0x200
    dd 0xbed600ff, 0x00010000    ; 00210: s_mov_b32 s86, 0x10000
    dd 0xbed70080    ; 00218: s_mov_b32 s87, 0
    dd 0xbec400ff, 0x00003000    ; 0021c: s_mov_b32 s68, 0x3000
    dd 0x96584403    ; 00224: s_mul_i32 s88, s3, s68
    dd 0xbec400ff, 0x0000a600    ; 00228: s_mov_b32 s68, 0xa600
    dd 0x80584458    ; 00230: s_add_co_u32 s88, s88, s68
    dd 0x300a0084    ; 00234: v_lshlrev_b32_e32 v5, 4, v0
    dd 0x4a200a58    ; 00238: v_add_nc_u32_e32 v16, s88, v5
    dd 0x321e0083    ; 0023c: v_lshrrev_b32_e32 v15, 3, v0
    dd 0x301e1e8b    ; 00240: v_lshlrev_b32_e32 v15, 11, v15
    dd 0x7e120293    ; 00244: v_mov_b32_e32 v9, 19
    dd 0x7c980094    ; 00248: v_cmp_gt_u32_e32 vcc_lo, 20, v0
    dd 0x02120109    ; 0024c: v_cndmask_b32_e32 v9, v9, v0, vcc_lo
    dd 0x30121282    ; 00250: v_lshlrev_b32_e32 v9, 2, v9
    dd 0x7e240280    ; 00254: v_mov_b32_e32 v18, 0
    dd 0x7e260280    ; 00258: v_mov_b32_e32 v19, 0
    dd 0x7e280280    ; 0025c: v_mov_b32_e32 v20, 0
    dd 0x7e2a0280    ; 00260: v_mov_b32_e32 v21, 0
    dd 0x7e2c0280    ; 00264: v_mov_b32_e32 v22, 0
    dd 0x7e2e0280    ; 00268: v_mov_b32_e32 v23, 0
    dd 0x7e300280    ; 0026c: v_mov_b32_e32 v24, 0
    dd 0x7e320280    ; 00270: v_mov_b32_e32 v25, 0
    dd 0x7e340280    ; 00274: v_mov_b32_e32 v26, 0
    dd 0x7e360280    ; 00278: v_mov_b32_e32 v27, 0
    dd 0x7e380280    ; 0027c: v_mov_b32_e32 v28, 0
    dd 0x7e3a0280    ; 00280: v_mov_b32_e32 v29, 0
    dd 0x7e3c0280    ; 00284: v_mov_b32_e32 v30, 0
    dd 0x7e3e0280    ; 00288: v_mov_b32_e32 v31, 0
    dd 0x7e400280    ; 0028c: v_mov_b32_e32 v32, 0
    dd 0x7e420280    ; 00290: v_mov_b32_e32 v33, 0
    dd 0x7e440280    ; 00294: v_mov_b32_e32 v34, 0
    dd 0x7e460280    ; 00298: v_mov_b32_e32 v35, 0
    dd 0x7e480280    ; 0029c: v_mov_b32_e32 v36, 0
    dd 0x7e4a0280    ; 002a0: v_mov_b32_e32 v37, 0
    dd 0x7e4c0280    ; 002a4: v_mov_b32_e32 v38, 0
    dd 0x7e4e0280    ; 002a8: v_mov_b32_e32 v39, 0
    dd 0x7e500280    ; 002ac: v_mov_b32_e32 v40, 0
    dd 0x7e520280    ; 002b0: v_mov_b32_e32 v41, 0
    dd 0x7e540280    ; 002b4: v_mov_b32_e32 v42, 0
    dd 0x7e560280    ; 002b8: v_mov_b32_e32 v43, 0
    dd 0x7e580280    ; 002bc: v_mov_b32_e32 v44, 0
    dd 0x7e5a0280    ; 002c0: v_mov_b32_e32 v45, 0
    dd 0x7e5c0280    ; 002c4: v_mov_b32_e32 v46, 0
    dd 0x7e5e0280    ; 002c8: v_mov_b32_e32 v47, 0
    dd 0x7e600280    ; 002cc: v_mov_b32_e32 v48, 0
    dd 0x7e620280    ; 002d0: v_mov_b32_e32 v49, 0
    dd 0xbfc00000    ; 002d4: s_wait_loadcnt 0x0
    dd 0x7e060280    ; 002d8: v_mov_b32_e32 v3, 0
    dd 0x7c980224    ; 002dc: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x02060303    ; 002e0: v_cndmask_b32_e32 v3, v3, v1, vcc_lo
    dd 0xbec400ff, 0x00000054    ; 002e4: s_mov_b32 s68, 0x54
    dd 0xd72c000e, 0x00008903    ; 002ec: v_mul_lo_u32 v14, v3, s68
    dd 0xbec400ff, 0x0000a000    ; 002f4: s_mov_b32 s68, 0xa000
    dd 0x4a1c1c44    ; 002fc: v_add_nc_u32_e32 v14, s68, v14
    dd 0x32080681    ; 00300: v_lshrrev_b32_e32 v4, 1, v3
    dd 0x36140681    ; 00304: v_and_b32_e32 v10, 1, v3
    dd 0x30141482    ; 00308: v_lshlrev_b32_e32 v10, 2, v10
    dd 0x3a081504    ; 0030c: v_xor_b32_e32 v4, v4, v10
    dd 0x3a080902    ; 00310: v_xor_b32_e32 v4, v2, v4
    dd 0x30060687    ; 00314: v_lshlrev_b32_e32 v3, 7, v3
    dd 0xbec400ff, 0x00000000    ; 00318: s_mov_b32 s68, lit(0x0)
    dd 0x4a060644    ; 00320: v_add_nc_u32_e32 v3, s68, v3
    dd 0x3a140880    ; 00324: v_xor_b32_e32 v10, 0, v4
    dd 0x30141484    ; 00328: v_lshlrev_b32_e32 v10, 4, v10
    dd 0x4a14070a    ; 0032c: v_add_nc_u32_e32 v10, v10, v3
    dd 0x3a160884    ; 00330: v_xor_b32_e32 v11, 4, v4
    dd 0x30161684    ; 00334: v_lshlrev_b32_e32 v11, 4, v11
    dd 0x4a16070b    ; 00338: v_add_nc_u32_e32 v11, v11, v3
    dd 0x3a180882    ; 0033c: v_xor_b32_e32 v12, 2, v4
    dd 0x30181884    ; 00340: v_lshlrev_b32_e32 v12, 4, v12
    dd 0x4a18070c    ; 00344: v_add_nc_u32_e32 v12, v12, v3
    dd 0x3a1a0886    ; 00348: v_xor_b32_e32 v13, 6, v4
    dd 0x301a1a84    ; 0034c: v_lshlrev_b32_e32 v13, 4, v13
    dd 0x4a1a070d    ; 00350: v_add_nc_u32_e32 v13, v13, v3
    dd 0x30080082    ; 00354: v_lshlrev_b32_e32 v4, 2, v0
    dd 0xbf880f9f    ; 00358: s_wait_alu depctr_va_vdst(0)
    dd 0x963d852b    ; 0035c: s_mul_i32 s61, s43, 5
    dd 0xbeaa0080    ; 00360: s_mov_b32 s42, 0
    dd 0xbea80080    ; 00364: s_mov_b32 s40, 0
    dd 0xbea90080    ; 00368: s_mov_b32 s41, 0
    dd 0xbeba0081    ; 0036c: s_mov_b32 s58, 1
    dd 0xbecd0058    ; 00370: s_mov_b32 s77, s88
    dd 0xbece000c    ; 00374: s_mov_b32 s78, s12
    dd 0xbecf000d    ; 00378: s_mov_b32 s79, s13
    dd 0xbec400ff, 0x80000000    ; 0037c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00384: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00388: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00394: v_nop
    dd 0xbec400ff, 0x00000800    ; 00398: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 003a0: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 003a4: s_mov_b32 s68, 0xa000
    dd 0x804e440c    ; 003ac: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 003b0: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 003b4: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 003bc: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 003c0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 003cc: v_nop
    dd 0xbec400ff, 0x00001000    ; 003d0: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 003d8: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 003dc: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 003e4: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 003e8: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 003ec: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 003f4: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 003f8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00404: v_nop
    dd 0xbec400ff, 0x00001800    ; 00408: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00410: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 00414: s_mov_b32 s68, 0xa800
    dd 0x804e440c    ; 0041c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00420: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00424: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 0042c: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00430: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0043c: v_nop
    dd 0xbec400ff, 0x00002000    ; 00440: s_mov_b32 s68, 0x2000
    dd 0x804d4458    ; 00448: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001000    ; 0044c: s_mov_b32 s68, 0x1000
    dd 0x804e440c    ; 00454: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00458: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 0045c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00464: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00468: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00474: v_nop
    dd 0xbec400ff, 0x00002800    ; 00478: s_mov_b32 s68, 0x2800
    dd 0x804d4458    ; 00480: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000b000    ; 00484: s_mov_b32 s68, 0xb000
    dd 0x804e440c    ; 0048c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00490: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00494: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 0049c: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 004a0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 004ac: v_nop
    dd 0xbebe0003    ; 004b0: s_mov_b32 s62, s3
    dd 0xbebf0080    ; 004b4: s_mov_b32 s63, 0
    dd 0xbf0a3d3e    ; 004b8: s_cmp_lt_u32 s62, s61
    dd 0xbfa10095    ; 004bc: s_cbranch_scc0 149
    dd 0xbec400ff, 0xcccccccd    ; 004c0: s_mov_b32 s68, 0xcccccccd
    dd 0x96c6443e    ; 004c8: s_mul_hi_u32 s70, s62, s68
    dd 0x85468246    ; 004cc: s_lshr_b32 s70, s70, 2
    dd 0x96448546    ; 004d0: s_mul_i32 s68, s70, 5
    dd 0x80c7443e    ; 004d4: s_sub_co_u32 s71, s62, s68
    dd 0xd7600049, 0x02008d07    ; 004d8: v_readlane_b32 s73, v7, s70
    dd 0x96491b49    ; 004e0: s_mul_i32 s73, s73, s27
    dd 0x84448947    ; 004e4: s_lshl_b32 s68, s71, 9
    dd 0x80494449    ; 004e8: s_add_co_u32 s73, s73, s68
    dd 0x80492849    ; 004ec: s_add_co_u32 s73, s73, s40
    dd 0x4a8c0a49    ; 004f0: v_add_nc_u32_e32 v70, s73, v5
    dd 0xbf880f9f    ; 004f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000032, 0x00000046    ; 004f8: global_load_b128 v[50:53], v70, s[8:9]
    dd 0x85488146    ; 00504: s_lshr_b32 s72, s70, 1
    dd 0x8b448146    ; 00508: s_and_b32 s68, s70, 1
    dd 0x84448244    ; 0050c: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 00510: s_xor_b32 s72, s72, s68
    dd 0x84498d47    ; 00514: s_lshl_b32 s73, s71, 13
    dd 0x84448746    ; 00518: s_lshl_b32 s68, s70, 7
    dd 0x80494449    ; 0051c: s_add_co_u32 s73, s73, s68
    dd 0x36840087    ; 00520: v_and_b32_e32 v66, 7, v0
    dd 0x3a848448    ; 00524: v_xor_b32_e32 v66, s72, v66
    dd 0x30848484    ; 00528: v_lshlrev_b32_e32 v66, 4, v66
    dd 0x4a841f42    ; 0052c: v_add_nc_u32_e32 v66, v66, v15
    dd 0x4a848449    ; 00530: v_add_nc_u32_e32 v66, s73, v66
    dd 0x803e863e    ; 00534: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 00538: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 0053c: s_cmp_lt_u32 s62, s61
    dd 0xbfa10074    ; 00540: s_cbranch_scc0 116
    dd 0xbec400ff, 0xcccccccd    ; 00544: s_mov_b32 s68, 0xcccccccd
    dd 0x96c6443e    ; 0054c: s_mul_hi_u32 s70, s62, s68
    dd 0x85468246    ; 00550: s_lshr_b32 s70, s70, 2
    dd 0x96448546    ; 00554: s_mul_i32 s68, s70, 5
    dd 0x80c7443e    ; 00558: s_sub_co_u32 s71, s62, s68
    dd 0xd7600049, 0x02008d07    ; 0055c: v_readlane_b32 s73, v7, s70
    dd 0x96491b49    ; 00564: s_mul_i32 s73, s73, s27
    dd 0x84448947    ; 00568: s_lshl_b32 s68, s71, 9
    dd 0x80494449    ; 0056c: s_add_co_u32 s73, s73, s68
    dd 0x80492849    ; 00570: s_add_co_u32 s73, s73, s40
    dd 0x4a8e0a49    ; 00574: v_add_nc_u32_e32 v71, s73, v5
    dd 0xbf880f9f    ; 00578: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000036, 0x00000047    ; 0057c: global_load_b128 v[54:57], v71, s[8:9]
    dd 0x85488146    ; 00588: s_lshr_b32 s72, s70, 1
    dd 0x8b448146    ; 0058c: s_and_b32 s68, s70, 1
    dd 0x84448244    ; 00590: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 00594: s_xor_b32 s72, s72, s68
    dd 0x84498d47    ; 00598: s_lshl_b32 s73, s71, 13
    dd 0x84448746    ; 0059c: s_lshl_b32 s68, s70, 7
    dd 0x80494449    ; 005a0: s_add_co_u32 s73, s73, s68
    dd 0x36860087    ; 005a4: v_and_b32_e32 v67, 7, v0
    dd 0x3a868648    ; 005a8: v_xor_b32_e32 v67, s72, v67
    dd 0x30868684    ; 005ac: v_lshlrev_b32_e32 v67, 4, v67
    dd 0x4a861f43    ; 005b0: v_add_nc_u32_e32 v67, v67, v15
    dd 0x4a868649    ; 005b4: v_add_nc_u32_e32 v67, s73, v67
    dd 0x803e863e    ; 005b8: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 005bc: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 005c0: s_cmp_lt_u32 s62, s61
    dd 0xbfa10053    ; 005c4: s_cbranch_scc0 83
    dd 0xbec400ff, 0xcccccccd    ; 005c8: s_mov_b32 s68, 0xcccccccd
    dd 0x96c6443e    ; 005d0: s_mul_hi_u32 s70, s62, s68
    dd 0x85468246    ; 005d4: s_lshr_b32 s70, s70, 2
    dd 0x96448546    ; 005d8: s_mul_i32 s68, s70, 5
    dd 0x80c7443e    ; 005dc: s_sub_co_u32 s71, s62, s68
    dd 0xd7600049, 0x02008d07    ; 005e0: v_readlane_b32 s73, v7, s70
    dd 0x96491b49    ; 005e8: s_mul_i32 s73, s73, s27
    dd 0x84448947    ; 005ec: s_lshl_b32 s68, s71, 9
    dd 0x80494449    ; 005f0: s_add_co_u32 s73, s73, s68
    dd 0x80492849    ; 005f4: s_add_co_u32 s73, s73, s40
    dd 0x4a900a49    ; 005f8: v_add_nc_u32_e32 v72, s73, v5
    dd 0xbf880f9f    ; 005fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x0000003a, 0x00000048    ; 00600: global_load_b128 v[58:61], v72, s[8:9]
    dd 0x85488146    ; 0060c: s_lshr_b32 s72, s70, 1
    dd 0x8b448146    ; 00610: s_and_b32 s68, s70, 1
    dd 0x84448244    ; 00614: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 00618: s_xor_b32 s72, s72, s68
    dd 0x84498d47    ; 0061c: s_lshl_b32 s73, s71, 13
    dd 0x84448746    ; 00620: s_lshl_b32 s68, s70, 7
    dd 0x80494449    ; 00624: s_add_co_u32 s73, s73, s68
    dd 0x36880087    ; 00628: v_and_b32_e32 v68, 7, v0
    dd 0x3a888848    ; 0062c: v_xor_b32_e32 v68, s72, v68
    dd 0x30888884    ; 00630: v_lshlrev_b32_e32 v68, 4, v68
    dd 0x4a881f44    ; 00634: v_add_nc_u32_e32 v68, v68, v15
    dd 0x4a888849    ; 00638: v_add_nc_u32_e32 v68, s73, v68
    dd 0x803e863e    ; 0063c: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 00640: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 00644: s_cmp_lt_u32 s62, s61
    dd 0xbfa10032    ; 00648: s_cbranch_scc0 50
    dd 0xbec400ff, 0xcccccccd    ; 0064c: s_mov_b32 s68, 0xcccccccd
    dd 0x96c6443e    ; 00654: s_mul_hi_u32 s70, s62, s68
    dd 0x85468246    ; 00658: s_lshr_b32 s70, s70, 2
    dd 0x96448546    ; 0065c: s_mul_i32 s68, s70, 5
    dd 0x80c7443e    ; 00660: s_sub_co_u32 s71, s62, s68
    dd 0xd7600049, 0x02008d07    ; 00664: v_readlane_b32 s73, v7, s70
    dd 0x96491b49    ; 0066c: s_mul_i32 s73, s73, s27
    dd 0x84448947    ; 00670: s_lshl_b32 s68, s71, 9
    dd 0x80494449    ; 00674: s_add_co_u32 s73, s73, s68
    dd 0x80492849    ; 00678: s_add_co_u32 s73, s73, s40
    dd 0x4a920a49    ; 0067c: v_add_nc_u32_e32 v73, s73, v5
    dd 0xbf880f9f    ; 00680: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x0000003e, 0x00000049    ; 00684: global_load_b128 v[62:65], v73, s[8:9]
    dd 0x85488146    ; 00690: s_lshr_b32 s72, s70, 1
    dd 0x8b448146    ; 00694: s_and_b32 s68, s70, 1
    dd 0x84448244    ; 00698: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 0069c: s_xor_b32 s72, s72, s68
    dd 0x84498d47    ; 006a0: s_lshl_b32 s73, s71, 13
    dd 0x84448746    ; 006a4: s_lshl_b32 s68, s70, 7
    dd 0x80494449    ; 006a8: s_add_co_u32 s73, s73, s68
    dd 0x368a0087    ; 006ac: v_and_b32_e32 v69, 7, v0
    dd 0x3a8a8a48    ; 006b0: v_xor_b32_e32 v69, s72, v69
    dd 0x308a8a84    ; 006b4: v_lshlrev_b32_e32 v69, 4, v69
    dd 0x4a8a1f45    ; 006b8: v_add_nc_u32_e32 v69, v69, v15
    dd 0x4a8a8a49    ; 006bc: v_add_nc_u32_e32 v69, s73, v69
    dd 0x803e863e    ; 006c0: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 006c4: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 006c8: s_cmp_lt_u32 s62, s61
    dd 0xbfa10011    ; 006cc: s_cbranch_scc0 17
    dd 0xbf06803a    ; 006d0: s_cmp_eq_u32 s58, 0
    dd 0xbfa10003    ; 006d4: s_cbranch_scc0 3
    dd 0xbe804ec1    ; 006d8: s_barrier_signal -1
    dd 0xbf94ffff    ; 006dc: s_barrier_wait 0xffff
    dd 0xbeba0081    ; 006e0: s_mov_b32 s58, 1
    dd 0xbfc00000    ; 006e4: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 006e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00003242    ; 006ec: ds_store_b128 v66, v[50:53]
    dd 0xdb7c0000, 0x00003643    ; 006f4: ds_store_b128 v67, v[54:57]
    dd 0xdb7c0000, 0x00003a44    ; 006fc: ds_store_b128 v68, v[58:61]
    dd 0xdb7c0000, 0x00003e45    ; 00704: ds_store_b128 v69, v[62:65]
    dd 0xbfc60000    ; 0070c: s_wait_dscnt 0x0
    dd 0xbfa0ff68    ; 00710: s_branch 65384
    dd 0x80468003    ; 00714: s_add_co_u32 s70, s3, 0
    dd 0xbf0a2b46    ; 00718: s_cmp_lt_u32 s70, s43
    dd 0xbfa10012    ; 0071c: s_cbranch_scc0 18
    dd 0xd7600049, 0x02008d07    ; 00720: v_readlane_b32 s73, v7, s70
    dd 0xbec400ff, 0x000000a0    ; 00728: s_mov_b32 s68, 0xa0
    dd 0x96494449    ; 00730: s_mul_i32 s73, s73, s68
    dd 0x80492949    ; 00734: s_add_co_u32 s73, s73, s41
    dd 0x4aa01249    ; 00738: v_add_nc_u32_e32 v80, s73, v9
    dd 0xbf880f9f    ; 0073c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05000a, 0x0000004a, 0x00000050    ; 00740: global_load_b32 v74, v80, s[10:11]
    dd 0xbec400ff, 0x00000054    ; 0074c: s_mov_b32 s68, 0x54
    dd 0x96494446    ; 00754: s_mul_i32 s73, s70, s68
    dd 0xbec500ff, 0x0000a000    ; 00758: s_mov_b32 s69, 0xa000
    dd 0x80494549    ; 00760: s_add_co_u32 s73, s73, s69
    dd 0x4a9a1249    ; 00764: v_add_nc_u32_e32 v77, s73, v9
    dd 0x80468603    ; 00768: s_add_co_u32 s70, s3, 6
    dd 0xbf0a2b46    ; 0076c: s_cmp_lt_u32 s70, s43
    dd 0xbfa10012    ; 00770: s_cbranch_scc0 18
    dd 0xd7600049, 0x02008d07    ; 00774: v_readlane_b32 s73, v7, s70
    dd 0xbec400ff, 0x000000a0    ; 0077c: s_mov_b32 s68, 0xa0
    dd 0x96494449    ; 00784: s_mul_i32 s73, s73, s68
    dd 0x80492949    ; 00788: s_add_co_u32 s73, s73, s41
    dd 0x4aa21249    ; 0078c: v_add_nc_u32_e32 v81, s73, v9
    dd 0xbf880f9f    ; 00790: s_wait_alu depctr_va_vdst(0)
    dd 0xee05000a, 0x0000004b, 0x00000051    ; 00794: global_load_b32 v75, v81, s[10:11]
    dd 0xbec400ff, 0x00000054    ; 007a0: s_mov_b32 s68, 0x54
    dd 0x96494446    ; 007a8: s_mul_i32 s73, s70, s68
    dd 0xbec500ff, 0x0000a000    ; 007ac: s_mov_b32 s69, 0xa000
    dd 0x80494549    ; 007b4: s_add_co_u32 s73, s73, s69
    dd 0x4a9c1249    ; 007b8: v_add_nc_u32_e32 v78, s73, v9
    dd 0x80468c03    ; 007bc: s_add_co_u32 s70, s3, 12
    dd 0xbf0a2b46    ; 007c0: s_cmp_lt_u32 s70, s43
    dd 0xbfa10012    ; 007c4: s_cbranch_scc0 18
    dd 0xd7600049, 0x02008d07    ; 007c8: v_readlane_b32 s73, v7, s70
    dd 0xbec400ff, 0x000000a0    ; 007d0: s_mov_b32 s68, 0xa0
    dd 0x96494449    ; 007d8: s_mul_i32 s73, s73, s68
    dd 0x80492949    ; 007dc: s_add_co_u32 s73, s73, s41
    dd 0x4aa41249    ; 007e0: v_add_nc_u32_e32 v82, s73, v9
    dd 0xbf880f9f    ; 007e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05000a, 0x0000004c, 0x00000052    ; 007e8: global_load_b32 v76, v82, s[10:11]
    dd 0xbec400ff, 0x00000054    ; 007f4: s_mov_b32 s68, 0x54
    dd 0x96494446    ; 007fc: s_mul_i32 s73, s70, s68
    dd 0xbec500ff, 0x0000a000    ; 00800: s_mov_b32 s69, 0xa000
    dd 0x80494549    ; 00808: s_add_co_u32 s73, s73, s69
    dd 0x4a9e1249    ; 0080c: v_add_nc_u32_e32 v79, s73, v9
    dd 0xee05000e, 0x00000074, 0x00000004    ; 00810: global_load_b32 v116, v4, s[14:15]
    dd 0xee05000e, 0x00000075, 0x000a0004    ; 0081c: global_load_b32 v117, v4, s[14:15] offset:2560
    dd 0xee05000e, 0x00000076, 0x00008004    ; 00828: global_load_b32 v118, v4, s[14:15] offset:128
    dd 0xee05000e, 0x00000077, 0x000a8004    ; 00834: global_load_b32 v119, v4, s[14:15] offset:2688
    dd 0xee05000e, 0x00000078, 0x00010004    ; 00840: global_load_b32 v120, v4, s[14:15] offset:256
    dd 0xee05000e, 0x00000079, 0x000b0004    ; 0084c: global_load_b32 v121, v4, s[14:15] offset:2816
    dd 0xee05000e, 0x0000007a, 0x00018004    ; 00858: global_load_b32 v122, v4, s[14:15] offset:384
    dd 0xee05000e, 0x0000007b, 0x000b8004    ; 00864: global_load_b32 v123, v4, s[14:15] offset:2944
    dd 0xee05000e, 0x0000007c, 0x00020004    ; 00870: global_load_b32 v124, v4, s[14:15] offset:512
    dd 0xee05000e, 0x0000007d, 0x000c0004    ; 0087c: global_load_b32 v125, v4, s[14:15] offset:3072
    dd 0xbf06803a    ; 00888: s_cmp_eq_u32 s58, 0
    dd 0xbfa10003    ; 0088c: s_cbranch_scc0 3
    dd 0xbe804ec1    ; 00890: s_barrier_signal -1
    dd 0xbf94ffff    ; 00894: s_barrier_wait 0xffff
    dd 0xbeba0081    ; 00898: s_mov_b32 s58, 1
    dd 0xbfc0000a    ; 0089c: s_wait_loadcnt 0xa
    dd 0xbf880f9f    ; 008a0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a3f80    ; 008a4: s_cmp_lt_u32 0, s63
    dd 0xbfa1000e    ; 008a8: s_cbranch_scc0 14
    dd 0xdb7c0000, 0x00003242    ; 008ac: ds_store_b128 v66, v[50:53]
    dd 0xbf0a3f81    ; 008b4: s_cmp_lt_u32 1, s63
    dd 0xbfa1000a    ; 008b8: s_cbranch_scc0 10
    dd 0xdb7c0000, 0x00003643    ; 008bc: ds_store_b128 v67, v[54:57]
    dd 0xbf0a3f82    ; 008c4: s_cmp_lt_u32 2, s63
    dd 0xbfa10006    ; 008c8: s_cbranch_scc0 6
    dd 0xdb7c0000, 0x00003a44    ; 008cc: ds_store_b128 v68, v[58:61]
    dd 0xbf0a3f83    ; 008d4: s_cmp_lt_u32 3, s63
    dd 0xbfa10002    ; 008d8: s_cbranch_scc0 2
    dd 0xdb7c0000, 0x00003e45    ; 008dc: ds_store_b128 v69, v[62:65]
    dd 0x80468003    ; 008e4: s_add_co_u32 s70, s3, 0
    dd 0xbf0a2b46    ; 008e8: s_cmp_lt_u32 s70, s43
    dd 0xbfa10005    ; 008ec: s_cbranch_scc0 5
    dd 0xd644004a, 0x00e2954a    ; 008f0: v_perm_b32 v74, v74, v74, s56
    dd 0xbf880f9f    ; 008f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004a4d    ; 008fc: ds_store_b32 v77, v74
    dd 0x80468603    ; 00904: s_add_co_u32 s70, s3, 6
    dd 0xbf0a2b46    ; 00908: s_cmp_lt_u32 s70, s43
    dd 0xbfa10005    ; 0090c: s_cbranch_scc0 5
    dd 0xd644004b, 0x00e2974b    ; 00910: v_perm_b32 v75, v75, v75, s56
    dd 0xbf880f9f    ; 00918: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004b4e    ; 0091c: ds_store_b32 v78, v75
    dd 0x80468c03    ; 00924: s_add_co_u32 s70, s3, 12
    dd 0xbf0a2b46    ; 00928: s_cmp_lt_u32 s70, s43
    dd 0xbfa10005    ; 0092c: s_cbranch_scc0 5
    dd 0xd644004c, 0x00e2994c    ; 00930: v_perm_b32 v76, v76, v76, s56
    dd 0xbf880f9f    ; 00938: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00004c4f    ; 0093c: ds_store_b32 v79, v76
    dd 0xbfc60000    ; 00944: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00948: s_barrier_signal -1
    dd 0xbf94ffff    ; 0094c: s_barrier_wait 0xffff
    dd 0xbfcb0004    ; 00950: s_wait_tensorcnt 0x4
    dd 0xdbfc0000, 0x3200000a    ; 00954: ds_load_b128 v[50:53], v10
    dd 0xdbfc0000, 0x3600000b    ; 0095c: ds_load_b128 v[54:57], v11
    dd 0xdbfc0000, 0x3a00000c    ; 00964: ds_load_b128 v[58:61], v12
    dd 0xdbfc0000, 0x3e00000d    ; 0096c: ds_load_b128 v[62:65], v13
    dd 0xd8d80000, 0x5200000e    ; 00974: ds_load_b32 v82, v14
    dd 0xdbfc0000, 0x54000010    ; 0097c: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 00984: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 0098c: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 00994: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 0099c: s_wait_dscnt 0x0
    dd 0xdbfc0800, 0x4200000a    ; 009a0: ds_load_b128 v[66:69], v10 offset:2048
    dd 0xdbfc0800, 0x4600000b    ; 009a8: ds_load_b128 v[70:73], v11 offset:2048
    dd 0xdbfc0800, 0x4a00000c    ; 009b0: ds_load_b128 v[74:77], v12 offset:2048
    dd 0xdbfc0800, 0x4e00000d    ; 009b8: ds_load_b128 v[78:81], v13 offset:2048
    dd 0xd8d80004, 0x5300000e    ; 009c0: ds_load_b32 v83, v14 offset:4
    dd 0xdbfc0400, 0x64000010    ; 009c8: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 009d0: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 009d8: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 009e0: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00008    ; 009e8: s_wait_loadcnt 0x8
    dd 0xd6440074, 0x00e2e974    ; 009ec: v_perm_b32 v116, v116, v116, s56
    dd 0xd6440075, 0x00e2eb75    ; 009f4: v_perm_b32 v117, v117, v117, s56
    dd 0xcc350000, 0x0202e952, 0xcc334012, 0x044aa932    ; 009fc: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v116 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202eb52, 0xcc33401a, 0x046ab932    ; 00a0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v117 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00a1c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00a20: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 00a24: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00001800    ; 00a28: s_mov_b32 s68, 0x1800
    dd 0x804e440c    ; 00a30: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00a34: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00a38: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00a40: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00a44: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a50: v_nop
    dd 0xbec400ff, 0x00000800    ; 00a54: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00a5c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000b800    ; 00a60: s_mov_b32 s68, 0xb800
    dd 0x804e440c    ; 00a68: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00a6c: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00a70: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00a78: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00a7c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a88: v_nop
    dd 0xdbfc1000, 0x3200000a    ; 00a8c: ds_load_b128 v[50:53], v10 offset:4096
    dd 0xdbfc1000, 0x3600000b    ; 00a94: ds_load_b128 v[54:57], v11 offset:4096
    dd 0xdbfc1000, 0x3a00000c    ; 00a9c: ds_load_b128 v[58:61], v12 offset:4096
    dd 0xdbfc1000, 0x3e00000d    ; 00aa4: ds_load_b128 v[62:65], v13 offset:4096
    dd 0xd8d80008, 0x5200000e    ; 00aac: ds_load_b32 v82, v14 offset:8
    dd 0xcc350000, 0x0a02e953, 0xcc334012, 0x044ac942    ; 00ab4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v116 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02eb53, 0xcc33401a, 0x046ad942    ; 00ac4: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v117 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee05000e, 0x0000007e, 0x00028004    ; 00ad4: global_load_b32 v126, v4, s[14:15] offset:640
    dd 0xee05000e, 0x0000007f, 0x000c8004    ; 00ae0: global_load_b32 v127, v4, s[14:15] offset:3200
    dd 0xbfcb0004    ; 00aec: s_wait_tensorcnt 0x4
    dd 0xdbfc1000, 0x54000010    ; 00af0: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 00af8: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 00b00: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 00b08: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 00b10: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00b14: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x4200000a    ; 00b18: ds_load_b128 v[66:69], v10 offset:6144
    dd 0xdbfc1800, 0x4600000b    ; 00b20: ds_load_b128 v[70:73], v11 offset:6144
    dd 0xdbfc1800, 0x4a00000c    ; 00b28: ds_load_b128 v[74:77], v12 offset:6144
    dd 0xdbfc1800, 0x4e00000d    ; 00b30: ds_load_b128 v[78:81], v13 offset:6144
    dd 0xd8d8000c, 0x5300000e    ; 00b38: ds_load_b32 v83, v14 offset:12
    dd 0xdbfc1400, 0x64000010    ; 00b40: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 00b48: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 00b50: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 00b58: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00008    ; 00b60: s_wait_loadcnt 0x8
    dd 0xd6440076, 0x00e2ed76    ; 00b64: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 00b6c: v_perm_b32 v119, v119, v119, s56
    dd 0xcc350000, 0x0202ed52, 0xcc334012, 0x044aa932    ; 00b74: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v118 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ef52, 0xcc33401a, 0x046ab932    ; 00b84: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v119 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00b94: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00b98: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 00b9c: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00ba4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00002000    ; 00ba8: s_mov_b32 s68, 0x2000
    dd 0x804e440c    ; 00bb0: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00bb4: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00bb8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00bc0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00bc4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00bd0: v_nop
    dd 0xbec400ff, 0x00001800    ; 00bd4: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 00bdc: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000c000    ; 00be0: s_mov_b32 s68, 0xc000
    dd 0x804e440c    ; 00be8: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00bec: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00bf0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00bf8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00bfc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00c08: v_nop
    dd 0xdbfc2000, 0x3200000a    ; 00c0c: ds_load_b128 v[50:53], v10 offset:8192
    dd 0xdbfc2000, 0x3600000b    ; 00c14: ds_load_b128 v[54:57], v11 offset:8192
    dd 0xdbfc2000, 0x3a00000c    ; 00c1c: ds_load_b128 v[58:61], v12 offset:8192
    dd 0xdbfc2000, 0x3e00000d    ; 00c24: ds_load_b128 v[62:65], v13 offset:8192
    dd 0xd8d80010, 0x5200000e    ; 00c2c: ds_load_b32 v82, v14 offset:16
    dd 0xcc350000, 0x0a02ed53, 0xcc334012, 0x044ac942    ; 00c34: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v118 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ef53, 0xcc33401a, 0x046ad942    ; 00c44: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v119 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee05000e, 0x00000074, 0x00030004    ; 00c54: global_load_b32 v116, v4, s[14:15] offset:768
    dd 0xee05000e, 0x00000075, 0x000d0004    ; 00c60: global_load_b32 v117, v4, s[14:15] offset:3328
    dd 0xbfcb0004    ; 00c6c: s_wait_tensorcnt 0x4
    dd 0xdbfc2000, 0x54000010    ; 00c70: ds_load_b128 v[84:87], v16 offset:8192
    dd 0xdbfc2200, 0x58000010    ; 00c78: ds_load_b128 v[88:91], v16 offset:8704
    dd 0xdbfc2800, 0x5c000010    ; 00c80: ds_load_b128 v[92:95], v16 offset:10240
    dd 0xdbfc2a00, 0x60000010    ; 00c88: ds_load_b128 v[96:99], v16 offset:10752
    dd 0xbfc60000    ; 00c90: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00c94: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2800, 0x4200000a    ; 00c98: ds_load_b128 v[66:69], v10 offset:10240
    dd 0xdbfc2800, 0x4600000b    ; 00ca0: ds_load_b128 v[70:73], v11 offset:10240
    dd 0xdbfc2800, 0x4a00000c    ; 00ca8: ds_load_b128 v[74:77], v12 offset:10240
    dd 0xdbfc2800, 0x4e00000d    ; 00cb0: ds_load_b128 v[78:81], v13 offset:10240
    dd 0xd8d80014, 0x5300000e    ; 00cb8: ds_load_b32 v83, v14 offset:20
    dd 0xdbfc2400, 0x64000010    ; 00cc0: ds_load_b128 v[100:103], v16 offset:9216
    dd 0xdbfc2600, 0x68000010    ; 00cc8: ds_load_b128 v[104:107], v16 offset:9728
    dd 0xdbfc2c00, 0x6c000010    ; 00cd0: ds_load_b128 v[108:111], v16 offset:11264
    dd 0xdbfc2e00, 0x70000010    ; 00cd8: ds_load_b128 v[112:115], v16 offset:11776
    dd 0xbfc00008    ; 00ce0: s_wait_loadcnt 0x8
    dd 0xd6440078, 0x00e2f178    ; 00ce4: v_perm_b32 v120, v120, v120, s56
    dd 0xd6440079, 0x00e2f379    ; 00cec: v_perm_b32 v121, v121, v121, s56
    dd 0xcc350000, 0x0202f152, 0xcc334012, 0x044aa932    ; 00cf4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v120 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f352, 0xcc33401a, 0x046ab932    ; 00d04: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v121 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00d14: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00d18: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00002000    ; 00d1c: s_mov_b32 s68, 0x2000
    dd 0x804d4458    ; 00d24: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00002800    ; 00d28: s_mov_b32 s68, 0x2800
    dd 0x804e440c    ; 00d30: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00d34: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00d38: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00d40: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00d44: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d50: v_nop
    dd 0xbec400ff, 0x00002800    ; 00d54: s_mov_b32 s68, 0x2800
    dd 0x804d4458    ; 00d5c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000c800    ; 00d60: s_mov_b32 s68, 0xc800
    dd 0x804e440c    ; 00d68: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00d6c: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00d70: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00d78: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00d7c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00d88: v_nop
    dd 0xdbfc3000, 0x3200000a    ; 00d8c: ds_load_b128 v[50:53], v10 offset:12288
    dd 0xdbfc3000, 0x3600000b    ; 00d94: ds_load_b128 v[54:57], v11 offset:12288
    dd 0xdbfc3000, 0x3a00000c    ; 00d9c: ds_load_b128 v[58:61], v12 offset:12288
    dd 0xdbfc3000, 0x3e00000d    ; 00da4: ds_load_b128 v[62:65], v13 offset:12288
    dd 0xd8d80018, 0x5200000e    ; 00dac: ds_load_b32 v82, v14 offset:24
    dd 0xcc350000, 0x0a02f153, 0xcc334012, 0x044ac942    ; 00db4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v120 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f353, 0xcc33401a, 0x046ad942    ; 00dc4: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v121 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee05000e, 0x00000076, 0x00038004    ; 00dd4: global_load_b32 v118, v4, s[14:15] offset:896
    dd 0xee05000e, 0x00000077, 0x000d8004    ; 00de0: global_load_b32 v119, v4, s[14:15] offset:3456
    dd 0xbfcb0004    ; 00dec: s_wait_tensorcnt 0x4
    dd 0xdbfc0000, 0x54000010    ; 00df0: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 00df8: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 00e00: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 00e08: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 00e10: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00e14: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3800, 0x4200000a    ; 00e18: ds_load_b128 v[66:69], v10 offset:14336
    dd 0xdbfc3800, 0x4600000b    ; 00e20: ds_load_b128 v[70:73], v11 offset:14336
    dd 0xdbfc3800, 0x4a00000c    ; 00e28: ds_load_b128 v[74:77], v12 offset:14336
    dd 0xdbfc3800, 0x4e00000d    ; 00e30: ds_load_b128 v[78:81], v13 offset:14336
    dd 0xd8d8001c, 0x5300000e    ; 00e38: ds_load_b32 v83, v14 offset:28
    dd 0xdbfc0400, 0x64000010    ; 00e40: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 00e48: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 00e50: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 00e58: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00008    ; 00e60: s_wait_loadcnt 0x8
    dd 0xd644007a, 0x00e2f57a    ; 00e64: v_perm_b32 v122, v122, v122, s56
    dd 0xd644007b, 0x00e2f77b    ; 00e6c: v_perm_b32 v123, v123, v123, s56
    dd 0xcc350000, 0x0202f552, 0xcc334012, 0x044aa932    ; 00e74: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v122 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f752, 0xcc33401a, 0x046ab932    ; 00e84: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v123 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00e94: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00e98: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 00e9c: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00003000    ; 00ea0: s_mov_b32 s68, 0x3000
    dd 0x804e440c    ; 00ea8: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00eac: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00eb0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00eb8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00ebc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00ec8: v_nop
    dd 0xbec400ff, 0x00000800    ; 00ecc: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00ed4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000d000    ; 00ed8: s_mov_b32 s68, 0xd000
    dd 0x804e440c    ; 00ee0: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00ee4: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00ee8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00ef0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00ef4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00f00: v_nop
    dd 0xdbfc4000, 0x3200000a    ; 00f04: ds_load_b128 v[50:53], v10 offset:16384
    dd 0xdbfc4000, 0x3600000b    ; 00f0c: ds_load_b128 v[54:57], v11 offset:16384
    dd 0xdbfc4000, 0x3a00000c    ; 00f14: ds_load_b128 v[58:61], v12 offset:16384
    dd 0xdbfc4000, 0x3e00000d    ; 00f1c: ds_load_b128 v[62:65], v13 offset:16384
    dd 0xd8d80020, 0x5200000e    ; 00f24: ds_load_b32 v82, v14 offset:32
    dd 0xcc350000, 0x0a02f553, 0xcc334012, 0x044ac942    ; 00f2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v122 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f753, 0xcc33401a, 0x046ad942    ; 00f3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v123 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee05000e, 0x00000078, 0x00040004    ; 00f4c: global_load_b32 v120, v4, s[14:15] offset:1024
    dd 0xee05000e, 0x00000079, 0x000e0004    ; 00f58: global_load_b32 v121, v4, s[14:15] offset:3584
    dd 0xbfcb0004    ; 00f64: s_wait_tensorcnt 0x4
    dd 0xdbfc1000, 0x54000010    ; 00f68: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 00f70: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 00f78: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 00f80: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 00f88: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00f8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4800, 0x4200000a    ; 00f90: ds_load_b128 v[66:69], v10 offset:18432
    dd 0xdbfc4800, 0x4600000b    ; 00f98: ds_load_b128 v[70:73], v11 offset:18432
    dd 0xdbfc4800, 0x4a00000c    ; 00fa0: ds_load_b128 v[74:77], v12 offset:18432
    dd 0xdbfc4800, 0x4e00000d    ; 00fa8: ds_load_b128 v[78:81], v13 offset:18432
    dd 0xd8d80024, 0x5300000e    ; 00fb0: ds_load_b32 v83, v14 offset:36
    dd 0xdbfc1400, 0x64000010    ; 00fb8: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 00fc0: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 00fc8: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 00fd0: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00008    ; 00fd8: s_wait_loadcnt 0x8
    dd 0xd644007c, 0x00e2f97c    ; 00fdc: v_perm_b32 v124, v124, v124, s56
    dd 0xd644007d, 0x00e2fb7d    ; 00fe4: v_perm_b32 v125, v125, v125, s56
    dd 0xcc350000, 0x0202f952, 0xcc334012, 0x044aa932    ; 00fec: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v124 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202fb52, 0xcc33401a, 0x046ab932    ; 00ffc: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v125 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0100c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01010: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 01014: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 0101c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00003800    ; 01020: s_mov_b32 s68, 0x3800
    dd 0x804e440c    ; 01028: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 0102c: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 01030: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01038: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0103c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01048: v_nop
    dd 0xbec400ff, 0x00001800    ; 0104c: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 01054: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000d800    ; 01058: s_mov_b32 s68, 0xd800
    dd 0x804e440c    ; 01060: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01064: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 01068: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01070: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01074: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01080: v_nop
    dd 0xdbfc5000, 0x3200000a    ; 01084: ds_load_b128 v[50:53], v10 offset:20480
    dd 0xdbfc5000, 0x3600000b    ; 0108c: ds_load_b128 v[54:57], v11 offset:20480
    dd 0xdbfc5000, 0x3a00000c    ; 01094: ds_load_b128 v[58:61], v12 offset:20480
    dd 0xdbfc5000, 0x3e00000d    ; 0109c: ds_load_b128 v[62:65], v13 offset:20480
    dd 0xd8d80028, 0x5200000e    ; 010a4: ds_load_b32 v82, v14 offset:40
    dd 0xcc350000, 0x0a02f953, 0xcc334012, 0x044ac942    ; 010ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v124 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02fb53, 0xcc33401a, 0x046ad942    ; 010bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v125 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee05000e, 0x0000007a, 0x00048004    ; 010cc: global_load_b32 v122, v4, s[14:15] offset:1152
    dd 0xee05000e, 0x0000007b, 0x000e8004    ; 010d8: global_load_b32 v123, v4, s[14:15] offset:3712
    dd 0xbfcb0004    ; 010e4: s_wait_tensorcnt 0x4
    dd 0xdbfc2000, 0x54000010    ; 010e8: ds_load_b128 v[84:87], v16 offset:8192
    dd 0xdbfc2200, 0x58000010    ; 010f0: ds_load_b128 v[88:91], v16 offset:8704
    dd 0xdbfc2800, 0x5c000010    ; 010f8: ds_load_b128 v[92:95], v16 offset:10240
    dd 0xdbfc2a00, 0x60000010    ; 01100: ds_load_b128 v[96:99], v16 offset:10752
    dd 0xbfc60000    ; 01108: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0110c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc5800, 0x4200000a    ; 01110: ds_load_b128 v[66:69], v10 offset:22528
    dd 0xdbfc5800, 0x4600000b    ; 01118: ds_load_b128 v[70:73], v11 offset:22528
    dd 0xdbfc5800, 0x4a00000c    ; 01120: ds_load_b128 v[74:77], v12 offset:22528
    dd 0xdbfc5800, 0x4e00000d    ; 01128: ds_load_b128 v[78:81], v13 offset:22528
    dd 0xd8d8002c, 0x5300000e    ; 01130: ds_load_b32 v83, v14 offset:44
    dd 0xdbfc2400, 0x64000010    ; 01138: ds_load_b128 v[100:103], v16 offset:9216
    dd 0xdbfc2600, 0x68000010    ; 01140: ds_load_b128 v[104:107], v16 offset:9728
    dd 0xdbfc2c00, 0x6c000010    ; 01148: ds_load_b128 v[108:111], v16 offset:11264
    dd 0xdbfc2e00, 0x70000010    ; 01150: ds_load_b128 v[112:115], v16 offset:11776
    dd 0xbfc00008    ; 01158: s_wait_loadcnt 0x8
    dd 0xd644007e, 0x00e2fd7e    ; 0115c: v_perm_b32 v126, v126, v126, s56
    dd 0xd644007f, 0x00e2ff7f    ; 01164: v_perm_b32 v127, v127, v127, s56
    dd 0xcc350000, 0x0202fd52, 0xcc334012, 0x044aa932    ; 0116c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v126 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ff52, 0xcc33401a, 0x046ab932    ; 0117c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v127 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0118c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01190: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00002000    ; 01194: s_mov_b32 s68, 0x2000
    dd 0x804d4458    ; 0119c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00004000    ; 011a0: s_mov_b32 s68, 0x4000
    dd 0x804e440c    ; 011a8: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 011ac: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 011b0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 011b8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 011bc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 011c8: v_nop
    dd 0xbec400ff, 0x00002800    ; 011cc: s_mov_b32 s68, 0x2800
    dd 0x804d4458    ; 011d4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000e000    ; 011d8: s_mov_b32 s68, 0xe000
    dd 0x804e440c    ; 011e0: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 011e4: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 011e8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 011f0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 011f4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01200: v_nop
    dd 0xdbfc6000, 0x3200000a    ; 01204: ds_load_b128 v[50:53], v10 offset:24576
    dd 0xdbfc6000, 0x3600000b    ; 0120c: ds_load_b128 v[54:57], v11 offset:24576
    dd 0xdbfc6000, 0x3a00000c    ; 01214: ds_load_b128 v[58:61], v12 offset:24576
    dd 0xdbfc6000, 0x3e00000d    ; 0121c: ds_load_b128 v[62:65], v13 offset:24576
    dd 0xd8d80030, 0x5200000e    ; 01224: ds_load_b32 v82, v14 offset:48
    dd 0xcc350000, 0x0a02fd53, 0xcc334012, 0x044ac942    ; 0122c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v126 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ff53, 0xcc33401a, 0x046ad942    ; 0123c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v127 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x0000007c, 0x00000004    ; 0124c: global_load_b32 v124, v4, s[18:19]
    dd 0xee050012, 0x0000007d, 0x000a0004    ; 01258: global_load_b32 v125, v4, s[18:19] offset:2560
    dd 0xbfcb0004    ; 01264: s_wait_tensorcnt 0x4
    dd 0xdbfc0000, 0x54000010    ; 01268: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 01270: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 01278: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 01280: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 01288: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0128c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6800, 0x4200000a    ; 01290: ds_load_b128 v[66:69], v10 offset:26624
    dd 0xdbfc6800, 0x4600000b    ; 01298: ds_load_b128 v[70:73], v11 offset:26624
    dd 0xdbfc6800, 0x4a00000c    ; 012a0: ds_load_b128 v[74:77], v12 offset:26624
    dd 0xdbfc6800, 0x4e00000d    ; 012a8: ds_load_b128 v[78:81], v13 offset:26624
    dd 0xd8d80034, 0x5300000e    ; 012b0: ds_load_b32 v83, v14 offset:52
    dd 0xdbfc0400, 0x64000010    ; 012b8: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 012c0: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 012c8: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 012d0: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00008    ; 012d8: s_wait_loadcnt 0x8
    dd 0xd6440074, 0x00e2e974    ; 012dc: v_perm_b32 v116, v116, v116, s56
    dd 0xd6440075, 0x00e2eb75    ; 012e4: v_perm_b32 v117, v117, v117, s56
    dd 0xcc350000, 0x0202e952, 0xcc334012, 0x044aa932    ; 012ec: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v116 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202eb52, 0xcc33401a, 0x046ab932    ; 012fc: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v117 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0130c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01310: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 01314: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00004800    ; 01318: s_mov_b32 s68, 0x4800
    dd 0x804e440c    ; 01320: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 01324: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 01328: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01330: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01334: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01340: v_nop
    dd 0xbec400ff, 0x00000800    ; 01344: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 0134c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000e800    ; 01350: s_mov_b32 s68, 0xe800
    dd 0x804e440c    ; 01358: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 0135c: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 01360: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01368: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0136c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01378: v_nop
    dd 0xdbfc7000, 0x3200000a    ; 0137c: ds_load_b128 v[50:53], v10 offset:28672
    dd 0xdbfc7000, 0x3600000b    ; 01384: ds_load_b128 v[54:57], v11 offset:28672
    dd 0xdbfc7000, 0x3a00000c    ; 0138c: ds_load_b128 v[58:61], v12 offset:28672
    dd 0xdbfc7000, 0x3e00000d    ; 01394: ds_load_b128 v[62:65], v13 offset:28672
    dd 0xd8d80038, 0x5200000e    ; 0139c: ds_load_b32 v82, v14 offset:56
    dd 0xcc350000, 0x0a02e953, 0xcc334012, 0x044ac942    ; 013a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v116 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02eb53, 0xcc33401a, 0x046ad942    ; 013b4: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v117 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x0000007e, 0x00008004    ; 013c4: global_load_b32 v126, v4, s[18:19] offset:128
    dd 0xee050012, 0x0000007f, 0x000a8004    ; 013d0: global_load_b32 v127, v4, s[18:19] offset:2688
    dd 0xbfcb0004    ; 013dc: s_wait_tensorcnt 0x4
    dd 0xdbfc1000, 0x54000010    ; 013e0: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 013e8: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 013f0: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 013f8: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 01400: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01404: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7800, 0x4200000a    ; 01408: ds_load_b128 v[66:69], v10 offset:30720
    dd 0xdbfc7800, 0x4600000b    ; 01410: ds_load_b128 v[70:73], v11 offset:30720
    dd 0xdbfc7800, 0x4a00000c    ; 01418: ds_load_b128 v[74:77], v12 offset:30720
    dd 0xdbfc7800, 0x4e00000d    ; 01420: ds_load_b128 v[78:81], v13 offset:30720
    dd 0xd8d8003c, 0x5300000e    ; 01428: ds_load_b32 v83, v14 offset:60
    dd 0xdbfc1400, 0x64000010    ; 01430: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 01438: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 01440: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 01448: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00008    ; 01450: s_wait_loadcnt 0x8
    dd 0xd6440076, 0x00e2ed76    ; 01454: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 0145c: v_perm_b32 v119, v119, v119, s56
    dd 0xcc350000, 0x0202ed52, 0xcc334012, 0x044aa932    ; 01464: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v118 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ef52, 0xcc33401a, 0x046ab932    ; 01474: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v119 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 01484: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01488: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 0148c: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 01494: s_add_co_u32 s77, s88, s68
    dd 0xbece0010    ; 01498: s_mov_b32 s78, s16
    dd 0xbecf0011    ; 0149c: s_mov_b32 s79, s17
    dd 0xbec400ff, 0x80000000    ; 014a0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 014a8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 014ac: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 014b8: v_nop
    dd 0xbec400ff, 0x00001800    ; 014bc: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 014c4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 014c8: s_mov_b32 s68, 0xa000
    dd 0x804e4410    ; 014d0: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 014d4: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 014d8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 014e0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 014e4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 014f0: v_nop
    dd 0xdbfc8000, 0x3200000a    ; 014f4: ds_load_b128 v[50:53], v10 offset:32768
    dd 0xdbfc8000, 0x3600000b    ; 014fc: ds_load_b128 v[54:57], v11 offset:32768
    dd 0xdbfc8000, 0x3a00000c    ; 01504: ds_load_b128 v[58:61], v12 offset:32768
    dd 0xdbfc8000, 0x3e00000d    ; 0150c: ds_load_b128 v[62:65], v13 offset:32768
    dd 0xd8d80040, 0x5200000e    ; 01514: ds_load_b32 v82, v14 offset:64
    dd 0xcc350000, 0x0a02ed53, 0xcc334012, 0x044ac942    ; 0151c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v118 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ef53, 0xcc33401a, 0x046ad942    ; 0152c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v119 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x00000074, 0x00010004    ; 0153c: global_load_b32 v116, v4, s[18:19] offset:256
    dd 0xee050012, 0x00000075, 0x000b0004    ; 01548: global_load_b32 v117, v4, s[18:19] offset:2816
    dd 0xbfcb0004    ; 01554: s_wait_tensorcnt 0x4
    dd 0xdbfc2000, 0x54000010    ; 01558: ds_load_b128 v[84:87], v16 offset:8192
    dd 0xdbfc2200, 0x58000010    ; 01560: ds_load_b128 v[88:91], v16 offset:8704
    dd 0xdbfc2800, 0x5c000010    ; 01568: ds_load_b128 v[92:95], v16 offset:10240
    dd 0xdbfc2a00, 0x60000010    ; 01570: ds_load_b128 v[96:99], v16 offset:10752
    dd 0xbfc60000    ; 01578: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0157c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc8800, 0x4200000a    ; 01580: ds_load_b128 v[66:69], v10 offset:34816
    dd 0xdbfc8800, 0x4600000b    ; 01588: ds_load_b128 v[70:73], v11 offset:34816
    dd 0xdbfc8800, 0x4a00000c    ; 01590: ds_load_b128 v[74:77], v12 offset:34816
    dd 0xdbfc8800, 0x4e00000d    ; 01598: ds_load_b128 v[78:81], v13 offset:34816
    dd 0xd8d80044, 0x5300000e    ; 015a0: ds_load_b32 v83, v14 offset:68
    dd 0xdbfc2400, 0x64000010    ; 015a8: ds_load_b128 v[100:103], v16 offset:9216
    dd 0xdbfc2600, 0x68000010    ; 015b0: ds_load_b128 v[104:107], v16 offset:9728
    dd 0xdbfc2c00, 0x6c000010    ; 015b8: ds_load_b128 v[108:111], v16 offset:11264
    dd 0xdbfc2e00, 0x70000010    ; 015c0: ds_load_b128 v[112:115], v16 offset:11776
    dd 0xbfc00008    ; 015c8: s_wait_loadcnt 0x8
    dd 0xd6440078, 0x00e2f178    ; 015cc: v_perm_b32 v120, v120, v120, s56
    dd 0xd6440079, 0x00e2f379    ; 015d4: v_perm_b32 v121, v121, v121, s56
    dd 0xcc350000, 0x0202f152, 0xcc334012, 0x044aa932    ; 015dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v120 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f352, 0xcc33401a, 0x046ab932    ; 015ec: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v121 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 015fc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01600: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00002000    ; 01604: s_mov_b32 s68, 0x2000
    dd 0x804d4458    ; 0160c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 01610: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 01618: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 0161c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01620: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01628: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0162c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01638: v_nop
    dd 0xbec400ff, 0x00002800    ; 0163c: s_mov_b32 s68, 0x2800
    dd 0x804d4458    ; 01644: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 01648: s_mov_b32 s68, 0xa800
    dd 0x804e4410    ; 01650: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01654: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01658: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01660: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01664: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01670: v_nop
    dd 0xdbfc9000, 0x3200000a    ; 01674: ds_load_b128 v[50:53], v10 offset:36864
    dd 0xdbfc9000, 0x3600000b    ; 0167c: ds_load_b128 v[54:57], v11 offset:36864
    dd 0xdbfc9000, 0x3a00000c    ; 01684: ds_load_b128 v[58:61], v12 offset:36864
    dd 0xdbfc9000, 0x3e00000d    ; 0168c: ds_load_b128 v[62:65], v13 offset:36864
    dd 0xd8d80048, 0x5200000e    ; 01694: ds_load_b32 v82, v14 offset:72
    dd 0xcc350000, 0x0a02f153, 0xcc334012, 0x044ac942    ; 0169c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v120 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f353, 0xcc33401a, 0x046ad942    ; 016ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v121 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x00000076, 0x00018004    ; 016bc: global_load_b32 v118, v4, s[18:19] offset:384
    dd 0xee050012, 0x00000077, 0x000b8004    ; 016c8: global_load_b32 v119, v4, s[18:19] offset:2944
    dd 0xbfcb0004    ; 016d4: s_wait_tensorcnt 0x4
    dd 0xdbfc0000, 0x54000010    ; 016d8: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 016e0: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 016e8: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 016f0: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 016f8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 016fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc9800, 0x4200000a    ; 01700: ds_load_b128 v[66:69], v10 offset:38912
    dd 0xdbfc9800, 0x4600000b    ; 01708: ds_load_b128 v[70:73], v11 offset:38912
    dd 0xdbfc9800, 0x4a00000c    ; 01710: ds_load_b128 v[74:77], v12 offset:38912
    dd 0xdbfc9800, 0x4e00000d    ; 01718: ds_load_b128 v[78:81], v13 offset:38912
    dd 0xd8d8004c, 0x5300000e    ; 01720: ds_load_b32 v83, v14 offset:76
    dd 0xdbfc0400, 0x64000010    ; 01728: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 01730: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 01738: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 01740: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00008    ; 01748: s_wait_loadcnt 0x8
    dd 0xd644007a, 0x00e2f57a    ; 0174c: v_perm_b32 v122, v122, v122, s56
    dd 0xd644007b, 0x00e2f77b    ; 01754: v_perm_b32 v123, v123, v123, s56
    dd 0xcc350000, 0x0202f552, 0xcc334012, 0x044aa932    ; 0175c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:91], v[18:25], v82, v122 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f752, 0xcc33401a, 0x046ab932    ; 0176c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[92:99], v[26:33], v82, v123 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0177c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01780: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 01784: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00001000    ; 01788: s_mov_b32 s68, 0x1000
    dd 0x804e4410    ; 01790: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01794: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01798: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 017a0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 017a4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 017b0: v_nop
    dd 0xbec400ff, 0x00000800    ; 017b4: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 017bc: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000b000    ; 017c0: s_mov_b32 s68, 0xb000
    dd 0x804e4410    ; 017c8: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 017cc: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 017d0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 017d8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 017dc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 017e8: v_nop
    dd 0xdbfc0000, 0x3200000a    ; 017ec: ds_load_b128 v[50:53], v10
    dd 0xdbfc0000, 0x3600000b    ; 017f4: ds_load_b128 v[54:57], v11
    dd 0xdbfc0000, 0x3a00000c    ; 017fc: ds_load_b128 v[58:61], v12
    dd 0xdbfc0000, 0x3e00000d    ; 01804: ds_load_b128 v[62:65], v13
    dd 0xd8d80000, 0x5200000e    ; 0180c: ds_load_b32 v82, v14
    dd 0xcc350000, 0x0a02f553, 0xcc334012, 0x044ac942    ; 01814: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[100:107], v[18:25], v83, v122 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f753, 0xcc33401a, 0x046ad942    ; 01824: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[108:115], v[26:33], v83, v123 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x00000078, 0x00020004    ; 01834: global_load_b32 v120, v4, s[18:19] offset:512
    dd 0xee050012, 0x00000079, 0x000c0004    ; 01840: global_load_b32 v121, v4, s[18:19] offset:3072
    dd 0xbfcb0004    ; 0184c: s_wait_tensorcnt 0x4
    dd 0xdbfc1000, 0x54000010    ; 01850: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 01858: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 01860: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 01868: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 01870: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01874: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x4200000a    ; 01878: ds_load_b128 v[66:69], v10 offset:2048
    dd 0xdbfc0800, 0x4600000b    ; 01880: ds_load_b128 v[70:73], v11 offset:2048
    dd 0xdbfc0800, 0x4a00000c    ; 01888: ds_load_b128 v[74:77], v12 offset:2048
    dd 0xdbfc0800, 0x4e00000d    ; 01890: ds_load_b128 v[78:81], v13 offset:2048
    dd 0xd8d80004, 0x5300000e    ; 01898: ds_load_b32 v83, v14 offset:4
    dd 0xdbfc1400, 0x64000010    ; 018a0: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 018a8: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 018b0: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 018b8: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00008    ; 018c0: s_wait_loadcnt 0x8
    dd 0xd644007c, 0x00e2f97c    ; 018c4: v_perm_b32 v124, v124, v124, s56
    dd 0xd644007d, 0x00e2fb7d    ; 018cc: v_perm_b32 v125, v125, v125, s56
    dd 0xcc350000, 0x0202f952, 0xcc334022, 0x048aa932    ; 018d4: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v124 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202fb52, 0xcc33402a, 0x04aab932    ; 018e4: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v125 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 018f4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 018f8: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 018fc: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 01904: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00001800    ; 01908: s_mov_b32 s68, 0x1800
    dd 0x804e4410    ; 01910: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01914: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01918: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01920: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01924: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01930: v_nop
    dd 0xbec400ff, 0x00001800    ; 01934: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 0193c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000b800    ; 01940: s_mov_b32 s68, 0xb800
    dd 0x804e4410    ; 01948: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 0194c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01950: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01958: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0195c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01968: v_nop
    dd 0xdbfc1000, 0x3200000a    ; 0196c: ds_load_b128 v[50:53], v10 offset:4096
    dd 0xdbfc1000, 0x3600000b    ; 01974: ds_load_b128 v[54:57], v11 offset:4096
    dd 0xdbfc1000, 0x3a00000c    ; 0197c: ds_load_b128 v[58:61], v12 offset:4096
    dd 0xdbfc1000, 0x3e00000d    ; 01984: ds_load_b128 v[62:65], v13 offset:4096
    dd 0xd8d80008, 0x5200000e    ; 0198c: ds_load_b32 v82, v14 offset:8
    dd 0xcc350000, 0x0a02f953, 0xcc334022, 0x048ac942    ; 01994: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v124 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02fb53, 0xcc33402a, 0x04aad942    ; 019a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v125 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x0000007a, 0x00028004    ; 019b4: global_load_b32 v122, v4, s[18:19] offset:640
    dd 0xee050012, 0x0000007b, 0x000c8004    ; 019c0: global_load_b32 v123, v4, s[18:19] offset:3200
    dd 0xbfcb0004    ; 019cc: s_wait_tensorcnt 0x4
    dd 0xdbfc2000, 0x54000010    ; 019d0: ds_load_b128 v[84:87], v16 offset:8192
    dd 0xdbfc2200, 0x58000010    ; 019d8: ds_load_b128 v[88:91], v16 offset:8704
    dd 0xdbfc2800, 0x5c000010    ; 019e0: ds_load_b128 v[92:95], v16 offset:10240
    dd 0xdbfc2a00, 0x60000010    ; 019e8: ds_load_b128 v[96:99], v16 offset:10752
    dd 0xbfc60000    ; 019f0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 019f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x4200000a    ; 019f8: ds_load_b128 v[66:69], v10 offset:6144
    dd 0xdbfc1800, 0x4600000b    ; 01a00: ds_load_b128 v[70:73], v11 offset:6144
    dd 0xdbfc1800, 0x4a00000c    ; 01a08: ds_load_b128 v[74:77], v12 offset:6144
    dd 0xdbfc1800, 0x4e00000d    ; 01a10: ds_load_b128 v[78:81], v13 offset:6144
    dd 0xd8d8000c, 0x5300000e    ; 01a18: ds_load_b32 v83, v14 offset:12
    dd 0xdbfc2400, 0x64000010    ; 01a20: ds_load_b128 v[100:103], v16 offset:9216
    dd 0xdbfc2600, 0x68000010    ; 01a28: ds_load_b128 v[104:107], v16 offset:9728
    dd 0xdbfc2c00, 0x6c000010    ; 01a30: ds_load_b128 v[108:111], v16 offset:11264
    dd 0xdbfc2e00, 0x70000010    ; 01a38: ds_load_b128 v[112:115], v16 offset:11776
    dd 0xbfc00008    ; 01a40: s_wait_loadcnt 0x8
    dd 0xd644007e, 0x00e2fd7e    ; 01a44: v_perm_b32 v126, v126, v126, s56
    dd 0xd644007f, 0x00e2ff7f    ; 01a4c: v_perm_b32 v127, v127, v127, s56
    dd 0xcc350000, 0x0202fd52, 0xcc334022, 0x048aa932    ; 01a54: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v126 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ff52, 0xcc33402a, 0x04aab932    ; 01a64: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v127 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 01a74: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01a78: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00002000    ; 01a7c: s_mov_b32 s68, 0x2000
    dd 0x804d4458    ; 01a84: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00002000    ; 01a88: s_mov_b32 s68, 0x2000
    dd 0x804e4410    ; 01a90: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01a94: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01a98: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01aa0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01aa4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01ab0: v_nop
    dd 0xbec400ff, 0x00002800    ; 01ab4: s_mov_b32 s68, 0x2800
    dd 0x804d4458    ; 01abc: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000c000    ; 01ac0: s_mov_b32 s68, 0xc000
    dd 0x804e4410    ; 01ac8: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01acc: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01ad0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01ad8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01adc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01ae8: v_nop
    dd 0xdbfc2000, 0x3200000a    ; 01aec: ds_load_b128 v[50:53], v10 offset:8192
    dd 0xdbfc2000, 0x3600000b    ; 01af4: ds_load_b128 v[54:57], v11 offset:8192
    dd 0xdbfc2000, 0x3a00000c    ; 01afc: ds_load_b128 v[58:61], v12 offset:8192
    dd 0xdbfc2000, 0x3e00000d    ; 01b04: ds_load_b128 v[62:65], v13 offset:8192
    dd 0xd8d80010, 0x5200000e    ; 01b0c: ds_load_b32 v82, v14 offset:16
    dd 0xcc350000, 0x0a02fd53, 0xcc334022, 0x048ac942    ; 01b14: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v126 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ff53, 0xcc33402a, 0x04aad942    ; 01b24: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v127 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x0000007c, 0x00030004    ; 01b34: global_load_b32 v124, v4, s[18:19] offset:768
    dd 0xee050012, 0x0000007d, 0x000d0004    ; 01b40: global_load_b32 v125, v4, s[18:19] offset:3328
    dd 0xbfcb0004    ; 01b4c: s_wait_tensorcnt 0x4
    dd 0xdbfc0000, 0x54000010    ; 01b50: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 01b58: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 01b60: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 01b68: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 01b70: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01b74: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2800, 0x4200000a    ; 01b78: ds_load_b128 v[66:69], v10 offset:10240
    dd 0xdbfc2800, 0x4600000b    ; 01b80: ds_load_b128 v[70:73], v11 offset:10240
    dd 0xdbfc2800, 0x4a00000c    ; 01b88: ds_load_b128 v[74:77], v12 offset:10240
    dd 0xdbfc2800, 0x4e00000d    ; 01b90: ds_load_b128 v[78:81], v13 offset:10240
    dd 0xd8d80014, 0x5300000e    ; 01b98: ds_load_b32 v83, v14 offset:20
    dd 0xdbfc0400, 0x64000010    ; 01ba0: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 01ba8: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 01bb0: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 01bb8: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00008    ; 01bc0: s_wait_loadcnt 0x8
    dd 0xd6440074, 0x00e2e974    ; 01bc4: v_perm_b32 v116, v116, v116, s56
    dd 0xd6440075, 0x00e2eb75    ; 01bcc: v_perm_b32 v117, v117, v117, s56
    dd 0xcc350000, 0x0202e952, 0xcc334022, 0x048aa932    ; 01bd4: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v116 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202eb52, 0xcc33402a, 0x04aab932    ; 01be4: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v117 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 01bf4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01bf8: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 01bfc: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00002800    ; 01c00: s_mov_b32 s68, 0x2800
    dd 0x804e4410    ; 01c08: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01c0c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01c10: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01c18: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01c1c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01c28: v_nop
    dd 0xbec400ff, 0x00000800    ; 01c2c: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 01c34: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000c800    ; 01c38: s_mov_b32 s68, 0xc800
    dd 0x804e4410    ; 01c40: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01c44: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01c48: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01c50: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01c54: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01c60: v_nop
    dd 0xdbfc3000, 0x3200000a    ; 01c64: ds_load_b128 v[50:53], v10 offset:12288
    dd 0xdbfc3000, 0x3600000b    ; 01c6c: ds_load_b128 v[54:57], v11 offset:12288
    dd 0xdbfc3000, 0x3a00000c    ; 01c74: ds_load_b128 v[58:61], v12 offset:12288
    dd 0xdbfc3000, 0x3e00000d    ; 01c7c: ds_load_b128 v[62:65], v13 offset:12288
    dd 0xd8d80018, 0x5200000e    ; 01c84: ds_load_b32 v82, v14 offset:24
    dd 0xcc350000, 0x0a02e953, 0xcc334022, 0x048ac942    ; 01c8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v116 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02eb53, 0xcc33402a, 0x04aad942    ; 01c9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v117 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x0000007e, 0x00038004    ; 01cac: global_load_b32 v126, v4, s[18:19] offset:896
    dd 0xee050012, 0x0000007f, 0x000d8004    ; 01cb8: global_load_b32 v127, v4, s[18:19] offset:3456
    dd 0xbfcb0004    ; 01cc4: s_wait_tensorcnt 0x4
    dd 0xdbfc1000, 0x54000010    ; 01cc8: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 01cd0: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 01cd8: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 01ce0: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 01ce8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01cec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3800, 0x4200000a    ; 01cf0: ds_load_b128 v[66:69], v10 offset:14336
    dd 0xdbfc3800, 0x4600000b    ; 01cf8: ds_load_b128 v[70:73], v11 offset:14336
    dd 0xdbfc3800, 0x4a00000c    ; 01d00: ds_load_b128 v[74:77], v12 offset:14336
    dd 0xdbfc3800, 0x4e00000d    ; 01d08: ds_load_b128 v[78:81], v13 offset:14336
    dd 0xd8d8001c, 0x5300000e    ; 01d10: ds_load_b32 v83, v14 offset:28
    dd 0xdbfc1400, 0x64000010    ; 01d18: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 01d20: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 01d28: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 01d30: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00008    ; 01d38: s_wait_loadcnt 0x8
    dd 0xd6440076, 0x00e2ed76    ; 01d3c: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 01d44: v_perm_b32 v119, v119, v119, s56
    dd 0xcc350000, 0x0202ed52, 0xcc334022, 0x048aa932    ; 01d4c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v118 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ef52, 0xcc33402a, 0x04aab932    ; 01d5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v119 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 01d6c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d70: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 01d74: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 01d7c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00003000    ; 01d80: s_mov_b32 s68, 0x3000
    dd 0x804e4410    ; 01d88: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01d8c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01d90: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01d98: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01d9c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01da8: v_nop
    dd 0xbec400ff, 0x00001800    ; 01dac: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 01db4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000d000    ; 01db8: s_mov_b32 s68, 0xd000
    dd 0x804e4410    ; 01dc0: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01dc4: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01dc8: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01dd0: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01dd4: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01de0: v_nop
    dd 0xdbfc4000, 0x3200000a    ; 01de4: ds_load_b128 v[50:53], v10 offset:16384
    dd 0xdbfc4000, 0x3600000b    ; 01dec: ds_load_b128 v[54:57], v11 offset:16384
    dd 0xdbfc4000, 0x3a00000c    ; 01df4: ds_load_b128 v[58:61], v12 offset:16384
    dd 0xdbfc4000, 0x3e00000d    ; 01dfc: ds_load_b128 v[62:65], v13 offset:16384
    dd 0xd8d80020, 0x5200000e    ; 01e04: ds_load_b32 v82, v14 offset:32
    dd 0xcc350000, 0x0a02ed53, 0xcc334022, 0x048ac942    ; 01e0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v118 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ef53, 0xcc33402a, 0x04aad942    ; 01e1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v119 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x00000074, 0x00040004    ; 01e2c: global_load_b32 v116, v4, s[18:19] offset:1024
    dd 0xee050012, 0x00000075, 0x000e0004    ; 01e38: global_load_b32 v117, v4, s[18:19] offset:3584
    dd 0xbfcb0004    ; 01e44: s_wait_tensorcnt 0x4
    dd 0xdbfc2000, 0x54000010    ; 01e48: ds_load_b128 v[84:87], v16 offset:8192
    dd 0xdbfc2200, 0x58000010    ; 01e50: ds_load_b128 v[88:91], v16 offset:8704
    dd 0xdbfc2800, 0x5c000010    ; 01e58: ds_load_b128 v[92:95], v16 offset:10240
    dd 0xdbfc2a00, 0x60000010    ; 01e60: ds_load_b128 v[96:99], v16 offset:10752
    dd 0xbfc60000    ; 01e68: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4800, 0x4200000a    ; 01e70: ds_load_b128 v[66:69], v10 offset:18432
    dd 0xdbfc4800, 0x4600000b    ; 01e78: ds_load_b128 v[70:73], v11 offset:18432
    dd 0xdbfc4800, 0x4a00000c    ; 01e80: ds_load_b128 v[74:77], v12 offset:18432
    dd 0xdbfc4800, 0x4e00000d    ; 01e88: ds_load_b128 v[78:81], v13 offset:18432
    dd 0xd8d80024, 0x5300000e    ; 01e90: ds_load_b32 v83, v14 offset:36
    dd 0xdbfc2400, 0x64000010    ; 01e98: ds_load_b128 v[100:103], v16 offset:9216
    dd 0xdbfc2600, 0x68000010    ; 01ea0: ds_load_b128 v[104:107], v16 offset:9728
    dd 0xdbfc2c00, 0x6c000010    ; 01ea8: ds_load_b128 v[108:111], v16 offset:11264
    dd 0xdbfc2e00, 0x70000010    ; 01eb0: ds_load_b128 v[112:115], v16 offset:11776
    dd 0xbfc00008    ; 01eb8: s_wait_loadcnt 0x8
    dd 0xd6440078, 0x00e2f178    ; 01ebc: v_perm_b32 v120, v120, v120, s56
    dd 0xd6440079, 0x00e2f379    ; 01ec4: v_perm_b32 v121, v121, v121, s56
    dd 0xcc350000, 0x0202f152, 0xcc334022, 0x048aa932    ; 01ecc: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v120 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f352, 0xcc33402a, 0x04aab932    ; 01edc: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v121 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 01eec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ef0: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00002000    ; 01ef4: s_mov_b32 s68, 0x2000
    dd 0x804d4458    ; 01efc: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00003800    ; 01f00: s_mov_b32 s68, 0x3800
    dd 0x804e4410    ; 01f08: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01f0c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01f10: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01f18: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01f1c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01f28: v_nop
    dd 0xbec400ff, 0x00002800    ; 01f2c: s_mov_b32 s68, 0x2800
    dd 0x804d4458    ; 01f34: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000d800    ; 01f38: s_mov_b32 s68, 0xd800
    dd 0x804e4410    ; 01f40: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 01f44: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 01f48: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 01f50: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 01f54: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 01f60: v_nop
    dd 0xdbfc5000, 0x3200000a    ; 01f64: ds_load_b128 v[50:53], v10 offset:20480
    dd 0xdbfc5000, 0x3600000b    ; 01f6c: ds_load_b128 v[54:57], v11 offset:20480
    dd 0xdbfc5000, 0x3a00000c    ; 01f74: ds_load_b128 v[58:61], v12 offset:20480
    dd 0xdbfc5000, 0x3e00000d    ; 01f7c: ds_load_b128 v[62:65], v13 offset:20480
    dd 0xd8d80028, 0x5200000e    ; 01f84: ds_load_b32 v82, v14 offset:40
    dd 0xcc350000, 0x0a02f153, 0xcc334022, 0x048ac942    ; 01f8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v120 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f353, 0xcc33402a, 0x04aad942    ; 01f9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v121 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xee050012, 0x00000076, 0x00048004    ; 01fac: global_load_b32 v118, v4, s[18:19] offset:1152
    dd 0xee050012, 0x00000077, 0x000e8004    ; 01fb8: global_load_b32 v119, v4, s[18:19] offset:3712
    dd 0xbfcb0004    ; 01fc4: s_wait_tensorcnt 0x4
    dd 0xdbfc0000, 0x54000010    ; 01fc8: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 01fd0: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 01fd8: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 01fe0: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 01fe8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01fec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc5800, 0x4200000a    ; 01ff0: ds_load_b128 v[66:69], v10 offset:22528
    dd 0xdbfc5800, 0x4600000b    ; 01ff8: ds_load_b128 v[70:73], v11 offset:22528
    dd 0xdbfc5800, 0x4a00000c    ; 02000: ds_load_b128 v[74:77], v12 offset:22528
    dd 0xdbfc5800, 0x4e00000d    ; 02008: ds_load_b128 v[78:81], v13 offset:22528
    dd 0xd8d8002c, 0x5300000e    ; 02010: ds_load_b32 v83, v14 offset:44
    dd 0xdbfc0400, 0x64000010    ; 02018: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 02020: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 02028: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 02030: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00008    ; 02038: s_wait_loadcnt 0x8
    dd 0xd644007a, 0x00e2f57a    ; 0203c: v_perm_b32 v122, v122, v122, s56
    dd 0xd644007b, 0x00e2f77b    ; 02044: v_perm_b32 v123, v123, v123, s56
    dd 0xcc350000, 0x0202f552, 0xcc334022, 0x048aa932    ; 0204c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v122 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f752, 0xcc33402a, 0x04aab932    ; 0205c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v123 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0206c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02070: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 02074: s_mov_b32 s77, s88
    dd 0xbec400ff, 0x00004000    ; 02078: s_mov_b32 s68, 0x4000
    dd 0x804e4410    ; 02080: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 02084: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 02088: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 02090: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 02094: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 020a0: v_nop
    dd 0xbec400ff, 0x00000800    ; 020a4: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 020ac: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000e000    ; 020b0: s_mov_b32 s68, 0xe000
    dd 0x804e4410    ; 020b8: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 020bc: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 020c0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 020c8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 020cc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 020d8: v_nop
    dd 0xdbfc6000, 0x3200000a    ; 020dc: ds_load_b128 v[50:53], v10 offset:24576
    dd 0xdbfc6000, 0x3600000b    ; 020e4: ds_load_b128 v[54:57], v11 offset:24576
    dd 0xdbfc6000, 0x3a00000c    ; 020ec: ds_load_b128 v[58:61], v12 offset:24576
    dd 0xdbfc6000, 0x3e00000d    ; 020f4: ds_load_b128 v[62:65], v13 offset:24576
    dd 0xd8d80030, 0x5200000e    ; 020fc: ds_load_b32 v82, v14 offset:48
    dd 0xcc350000, 0x0a02f553, 0xcc334022, 0x048ac942    ; 02104: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v122 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f753, 0xcc33402a, 0x04aad942    ; 02114: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v123 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0004    ; 02124: s_wait_tensorcnt 0x4
    dd 0xdbfc1000, 0x54000010    ; 02128: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 02130: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 02138: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 02140: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 02148: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0214c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6800, 0x4200000a    ; 02150: ds_load_b128 v[66:69], v10 offset:26624
    dd 0xdbfc6800, 0x4600000b    ; 02158: ds_load_b128 v[70:73], v11 offset:26624
    dd 0xdbfc6800, 0x4a00000c    ; 02160: ds_load_b128 v[74:77], v12 offset:26624
    dd 0xdbfc6800, 0x4e00000d    ; 02168: ds_load_b128 v[78:81], v13 offset:26624
    dd 0xd8d80034, 0x5300000e    ; 02170: ds_load_b32 v83, v14 offset:52
    dd 0xdbfc1400, 0x64000010    ; 02178: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 02180: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 02188: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 02190: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00006    ; 02198: s_wait_loadcnt 0x6
    dd 0xd644007c, 0x00e2f97c    ; 0219c: v_perm_b32 v124, v124, v124, s56
    dd 0xd644007d, 0x00e2fb7d    ; 021a4: v_perm_b32 v125, v125, v125, s56
    dd 0xcc350000, 0x0202f952, 0xcc334022, 0x048aa932    ; 021ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v124 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202fb52, 0xcc33402a, 0x04aab932    ; 021bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v125 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 021cc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 021d0: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 021d4: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 021dc: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00004800    ; 021e0: s_mov_b32 s68, 0x4800
    dd 0x804e4410    ; 021e8: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 021ec: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 021f0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 021f8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 021fc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 02208: v_nop
    dd 0xbec400ff, 0x00001800    ; 0220c: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 02214: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000e800    ; 02218: s_mov_b32 s68, 0xe800
    dd 0x804e4410    ; 02220: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 02224: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 02228: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 02230: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 02234: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 02240: v_nop
    dd 0xdbfc7000, 0x3200000a    ; 02244: ds_load_b128 v[50:53], v10 offset:28672
    dd 0xdbfc7000, 0x3600000b    ; 0224c: ds_load_b128 v[54:57], v11 offset:28672
    dd 0xdbfc7000, 0x3a00000c    ; 02254: ds_load_b128 v[58:61], v12 offset:28672
    dd 0xdbfc7000, 0x3e00000d    ; 0225c: ds_load_b128 v[62:65], v13 offset:28672
    dd 0xd8d80038, 0x5200000e    ; 02264: ds_load_b32 v82, v14 offset:56
    dd 0xcc350000, 0x0a02f953, 0xcc334022, 0x048ac942    ; 0226c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v124 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02fb53, 0xcc33402a, 0x04aad942    ; 0227c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v125 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0004    ; 0228c: s_wait_tensorcnt 0x4
    dd 0xdbfc2000, 0x54000010    ; 02290: ds_load_b128 v[84:87], v16 offset:8192
    dd 0xdbfc2200, 0x58000010    ; 02298: ds_load_b128 v[88:91], v16 offset:8704
    dd 0xdbfc2800, 0x5c000010    ; 022a0: ds_load_b128 v[92:95], v16 offset:10240
    dd 0xdbfc2a00, 0x60000010    ; 022a8: ds_load_b128 v[96:99], v16 offset:10752
    dd 0xbfc60000    ; 022b0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 022b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7800, 0x4200000a    ; 022b8: ds_load_b128 v[66:69], v10 offset:30720
    dd 0xdbfc7800, 0x4600000b    ; 022c0: ds_load_b128 v[70:73], v11 offset:30720
    dd 0xdbfc7800, 0x4a00000c    ; 022c8: ds_load_b128 v[74:77], v12 offset:30720
    dd 0xdbfc7800, 0x4e00000d    ; 022d0: ds_load_b128 v[78:81], v13 offset:30720
    dd 0xd8d8003c, 0x5300000e    ; 022d8: ds_load_b32 v83, v14 offset:60
    dd 0xdbfc2400, 0x64000010    ; 022e0: ds_load_b128 v[100:103], v16 offset:9216
    dd 0xdbfc2600, 0x68000010    ; 022e8: ds_load_b128 v[104:107], v16 offset:9728
    dd 0xdbfc2c00, 0x6c000010    ; 022f0: ds_load_b128 v[108:111], v16 offset:11264
    dd 0xdbfc2e00, 0x70000010    ; 022f8: ds_load_b128 v[112:115], v16 offset:11776
    dd 0xbfc00004    ; 02300: s_wait_loadcnt 0x4
    dd 0xd644007e, 0x00e2fd7e    ; 02304: v_perm_b32 v126, v126, v126, s56
    dd 0xd644007f, 0x00e2ff7f    ; 0230c: v_perm_b32 v127, v127, v127, s56
    dd 0xcc350000, 0x0202fd52, 0xcc334022, 0x048aa932    ; 02314: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v126 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ff52, 0xcc33402a, 0x04aab932    ; 02324: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v127 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 02334: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02338: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc8000, 0x3200000a    ; 0233c: ds_load_b128 v[50:53], v10 offset:32768
    dd 0xdbfc8000, 0x3600000b    ; 02344: ds_load_b128 v[54:57], v11 offset:32768
    dd 0xdbfc8000, 0x3a00000c    ; 0234c: ds_load_b128 v[58:61], v12 offset:32768
    dd 0xdbfc8000, 0x3e00000d    ; 02354: ds_load_b128 v[62:65], v13 offset:32768
    dd 0xd8d80040, 0x5200000e    ; 0235c: ds_load_b32 v82, v14 offset:64
    dd 0xcc350000, 0x0a02fd53, 0xcc334022, 0x048ac942    ; 02364: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v126 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ff53, 0xcc33402a, 0x04aad942    ; 02374: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v127 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 02384: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x54000010    ; 02388: ds_load_b128 v[84:87], v16
    dd 0xdbfc0200, 0x58000010    ; 02390: ds_load_b128 v[88:91], v16 offset:512
    dd 0xdbfc0800, 0x5c000010    ; 02398: ds_load_b128 v[92:95], v16 offset:2048
    dd 0xdbfc0a00, 0x60000010    ; 023a0: ds_load_b128 v[96:99], v16 offset:2560
    dd 0xbfc60000    ; 023a8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 023ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc8800, 0x4200000a    ; 023b0: ds_load_b128 v[66:69], v10 offset:34816
    dd 0xdbfc8800, 0x4600000b    ; 023b8: ds_load_b128 v[70:73], v11 offset:34816
    dd 0xdbfc8800, 0x4a00000c    ; 023c0: ds_load_b128 v[74:77], v12 offset:34816
    dd 0xdbfc8800, 0x4e00000d    ; 023c8: ds_load_b128 v[78:81], v13 offset:34816
    dd 0xd8d80044, 0x5300000e    ; 023d0: ds_load_b32 v83, v14 offset:68
    dd 0xdbfc0400, 0x64000010    ; 023d8: ds_load_b128 v[100:103], v16 offset:1024
    dd 0xdbfc0600, 0x68000010    ; 023e0: ds_load_b128 v[104:107], v16 offset:1536
    dd 0xdbfc0c00, 0x6c000010    ; 023e8: ds_load_b128 v[108:111], v16 offset:3072
    dd 0xdbfc0e00, 0x70000010    ; 023f0: ds_load_b128 v[112:115], v16 offset:3584
    dd 0xbfc00002    ; 023f8: s_wait_loadcnt 0x2
    dd 0xd6440074, 0x00e2e974    ; 023fc: v_perm_b32 v116, v116, v116, s56
    dd 0xd6440075, 0x00e2eb75    ; 02404: v_perm_b32 v117, v117, v117, s56
    dd 0xcc350000, 0x0202e952, 0xcc334022, 0x048aa932    ; 0240c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v116 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202eb52, 0xcc33402a, 0x04aab932    ; 0241c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v117 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0242c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02430: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc9000, 0x3200000a    ; 02434: ds_load_b128 v[50:53], v10 offset:36864
    dd 0xdbfc9000, 0x3600000b    ; 0243c: ds_load_b128 v[54:57], v11 offset:36864
    dd 0xdbfc9000, 0x3a00000c    ; 02444: ds_load_b128 v[58:61], v12 offset:36864
    dd 0xdbfc9000, 0x3e00000d    ; 0244c: ds_load_b128 v[62:65], v13 offset:36864
    dd 0xd8d80048, 0x5200000e    ; 02454: ds_load_b32 v82, v14 offset:72
    dd 0xcc350000, 0x0a02e953, 0xcc334022, 0x048ac942    ; 0245c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v116 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02eb53, 0xcc33402a, 0x04aad942    ; 0246c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v117 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0000    ; 0247c: s_wait_tensorcnt 0x0
    dd 0xdbfc1000, 0x54000010    ; 02480: ds_load_b128 v[84:87], v16 offset:4096
    dd 0xdbfc1200, 0x58000010    ; 02488: ds_load_b128 v[88:91], v16 offset:4608
    dd 0xdbfc1800, 0x5c000010    ; 02490: ds_load_b128 v[92:95], v16 offset:6144
    dd 0xdbfc1a00, 0x60000010    ; 02498: ds_load_b128 v[96:99], v16 offset:6656
    dd 0xbfc60000    ; 024a0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 024a4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc9800, 0x4200000a    ; 024a8: ds_load_b128 v[66:69], v10 offset:38912
    dd 0xdbfc9800, 0x4600000b    ; 024b0: ds_load_b128 v[70:73], v11 offset:38912
    dd 0xdbfc9800, 0x4a00000c    ; 024b8: ds_load_b128 v[74:77], v12 offset:38912
    dd 0xdbfc9800, 0x4e00000d    ; 024c0: ds_load_b128 v[78:81], v13 offset:38912
    dd 0xd8d8004c, 0x5300000e    ; 024c8: ds_load_b32 v83, v14 offset:76
    dd 0xdbfc1400, 0x64000010    ; 024d0: ds_load_b128 v[100:103], v16 offset:5120
    dd 0xdbfc1600, 0x68000010    ; 024d8: ds_load_b128 v[104:107], v16 offset:5632
    dd 0xdbfc1c00, 0x6c000010    ; 024e0: ds_load_b128 v[108:111], v16 offset:7168
    dd 0xdbfc1e00, 0x70000010    ; 024e8: ds_load_b128 v[112:115], v16 offset:7680
    dd 0xbfc00000    ; 024f0: s_wait_loadcnt 0x0
    dd 0xd6440076, 0x00e2ed76    ; 024f4: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 024fc: v_perm_b32 v119, v119, v119, s56
    dd 0xcc350000, 0x0202ed52, 0xcc334022, 0x048aa932    ; 02504: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:91], v[34:41], v82, v118 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ef52, 0xcc33402a, 0x04aab932    ; 02514: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[92:99], v[42:49], v82, v119 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 02524: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02528: s_wait_alu depctr_va_vdst(0)
    dd 0xcc350000, 0x0a02ed53, 0xcc334022, 0x048ac942    ; 0252c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[100:107], v[34:41], v83, v118 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ef53, 0xcc33402a, 0x04aad942    ; 0253c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[108:115], v[42:49], v83, v119 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 0254c: v_nop
    dd 0x7e000000    ; 02550: v_nop
    dd 0x7e000000    ; 02554: v_nop
    dd 0x7e000000    ; 02558: v_nop
    dd 0xbf880f9f    ; 0255c: s_wait_alu depctr_va_vdst(0)
    dd 0xbfcb0000    ; 02560: s_wait_tensorcnt 0x0
    dd 0xbfc60000    ; 02564: s_wait_dscnt 0x0
    dd 0xbf06802a    ; 02568: s_cmp_eq_u32 s42, 0
    dd 0xbfa10460    ; 0256c: s_cbranch_scc0 1120
    dd 0xbeaa0081    ; 02570: s_mov_b32 s42, 1
    dd 0xbea800ff, 0x00000a00    ; 02574: s_mov_b32 s40, 0xa00
    dd 0xbea900ff, 0x00000050    ; 0257c: s_mov_b32 s41, 0x50
    dd 0xbec400ff, 0x00005000    ; 02584: s_mov_b32 s68, 0x5000
    dd 0x800c440c    ; 0258c: s_add_co_u32 s12, s12, s68
    dd 0x820d800d    ; 02590: s_add_co_ci_u32 s13, s13, 0
    dd 0x80104410    ; 02594: s_add_co_u32 s16, s16, s68
    dd 0x82118011    ; 02598: s_add_co_ci_u32 s17, s17, 0
    dd 0xbec400ff, 0x00000500    ; 0259c: s_mov_b32 s68, 0x500
    dd 0x800e440e    ; 025a4: s_add_co_u32 s14, s14, s68
    dd 0x820f800f    ; 025a8: s_add_co_ci_u32 s15, s15, 0
    dd 0x80124412    ; 025ac: s_add_co_u32 s18, s18, s68
    dd 0x82138013    ; 025b0: s_add_co_ci_u32 s19, s19, 0
    dd 0xbeba0080    ; 025b4: s_mov_b32 s58, 0
    dd 0xbfa0f76d    ; 025b8: s_branch 63341
    dd 0xf4006300, 0xf8000070    ; 025bc: s_load_b256 s[12:19], s[0:1], 0x70
    dd 0xbec500ff, 0xe38e38e4    ; 025c4: s_mov_b32 s69, 0xe38e38e4
    dd 0x96ac4502    ; 025cc: s_mul_hi_u32 s44, s2, s69
    dd 0x852c3d2c    ; 025d0: s_lshr_b32 s44, s44, s61
    dd 0x96443c2c    ; 025d4: s_mul_i32 s68, s44, s60
    dd 0x80ae4402    ; 025d8: s_sub_co_u32 s46, s2, s68
    dd 0x844b842c    ; 025dc: s_lshl_b32 s75, s44, 4
    dd 0x80a44b5c    ; 025e0: s_sub_co_u32 s36, s92, s75
    dd 0xbf0a9024    ; 025e4: s_cmp_lt_u32 s36, 16
    dd 0x98249024    ; 025e8: s_cselect_b32 s36, s36, 16
    dd 0x80252c1a    ; 025ec: s_add_co_u32 s37, s26, s44
    dd 0xbeb800ff, 0x03010200    ; 025f0: s_mov_b32 s56, 0x3010200
    dd 0x96288703    ; 025f8: s_mul_i32 s40, s3, 7
    dd 0x80c48403    ; 025fc: s_sub_co_u32 s68, s3, 4
    dd 0x96448644    ; 02600: s_mul_i32 s68, s68, 6
    dd 0x80449c44    ; 02604: s_add_co_u32 s68, s68, 28
    dd 0xbf0a8403    ; 02608: s_cmp_lt_u32 s3, 4
    dd 0x98284428    ; 0260c: s_cselect_b32 s40, s40, s68
    dd 0x300c0282    ; 02610: v_lshlrev_b32_e32 v6, 2, v1
    dd 0x4a0e024b    ; 02614: v_add_nc_u32_e32 v7, s75, v1
    dd 0x7e12024b    ; 02618: v_mov_b32_e32 v9, s75
    dd 0x7c980224    ; 0261c: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x020e0f09    ; 02620: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0x7e1002f2    ; 02624: v_mov_b32_e32 v8, 1.0
    dd 0x30120484    ; 02628: v_lshlrev_b32_e32 v9, 4, v2
    dd 0xd72c000a, 0x00003707    ; 0262c: v_mul_lo_u32 v10, v7, s27
    dd 0x4a14130a    ; 02634: v_add_nc_u32_e32 v10, v10, v9
    dd 0xbec400ff, 0x000000a0    ; 02638: s_mov_b32 s68, 0xa0
    dd 0xd72c000b, 0x00008907    ; 02640: v_mul_lo_u32 v11, v7, s68
    dd 0xd72c0010, 0x00003701    ; 02648: v_mul_lo_u32 v16, v1, s27
    dd 0x4a201310    ; 02650: v_add_nc_u32_e32 v16, v16, v9
    dd 0xbec400ff, 0x00014000    ; 02654: s_mov_b32 s68, 0x14000
    dd 0x4a222044    ; 0265c: v_add_nc_u32_e32 v17, s68, v16
    dd 0x7e240280    ; 02660: v_mov_b32_e32 v18, 0
    dd 0x7e260280    ; 02664: v_mov_b32_e32 v19, 0
    dd 0x7e280280    ; 02668: v_mov_b32_e32 v20, 0
    dd 0x7e2a0280    ; 0266c: v_mov_b32_e32 v21, 0
    dd 0x7e2c0280    ; 02670: v_mov_b32_e32 v22, 0
    dd 0x7e2e0280    ; 02674: v_mov_b32_e32 v23, 0
    dd 0x7e300280    ; 02678: v_mov_b32_e32 v24, 0
    dd 0x7e320280    ; 0267c: v_mov_b32_e32 v25, 0
    dd 0x7e340280    ; 02680: v_mov_b32_e32 v26, 0
    dd 0x7e360280    ; 02684: v_mov_b32_e32 v27, 0
    dd 0x7e380280    ; 02688: v_mov_b32_e32 v28, 0
    dd 0x7e3a0280    ; 0268c: v_mov_b32_e32 v29, 0
    dd 0x7e3c0280    ; 02690: v_mov_b32_e32 v30, 0
    dd 0x7e3e0280    ; 02694: v_mov_b32_e32 v31, 0
    dd 0x7e400280    ; 02698: v_mov_b32_e32 v32, 0
    dd 0x7e420280    ; 0269c: v_mov_b32_e32 v33, 0
    dd 0x7e440280    ; 026a0: v_mov_b32_e32 v34, 0
    dd 0x7e460280    ; 026a4: v_mov_b32_e32 v35, 0
    dd 0x7e480280    ; 026a8: v_mov_b32_e32 v36, 0
    dd 0x7e4a0280    ; 026ac: v_mov_b32_e32 v37, 0
    dd 0x7e4c0280    ; 026b0: v_mov_b32_e32 v38, 0
    dd 0x7e4e0280    ; 026b4: v_mov_b32_e32 v39, 0
    dd 0x7e500280    ; 026b8: v_mov_b32_e32 v40, 0
    dd 0x7e520280    ; 026bc: v_mov_b32_e32 v41, 0
    dd 0x7e540280    ; 026c0: v_mov_b32_e32 v42, 0
    dd 0x7e560280    ; 026c4: v_mov_b32_e32 v43, 0
    dd 0x7e580280    ; 026c8: v_mov_b32_e32 v44, 0
    dd 0x7e5a0280    ; 026cc: v_mov_b32_e32 v45, 0
    dd 0x7e5c0280    ; 026d0: v_mov_b32_e32 v46, 0
    dd 0x7e5e0280    ; 026d4: v_mov_b32_e32 v47, 0
    dd 0x7e600280    ; 026d8: v_mov_b32_e32 v48, 0
    dd 0x7e620280    ; 026dc: v_mov_b32_e32 v49, 0
    dd 0xbfc70000    ; 026e0: s_wait_kmcnt 0x0
    dd 0x84488728    ; 026e4: s_lshl_b32 s72, s40, 7
    dd 0x84498228    ; 026e8: s_lshl_b32 s73, s40, 2
    dd 0x80084808    ; 026ec: s_add_co_u32 s8, s8, s72
    dd 0x82098009    ; 026f0: s_add_co_ci_u32 s9, s9, 0
    dd 0x800a490a    ; 026f4: s_add_co_u32 s10, s10, s73
    dd 0x820b800b    ; 026f8: s_add_co_ci_u32 s11, s11, 0
    dd 0xbec400ff, 0x00028000    ; 026fc: s_mov_b32 s68, 0x28000
    dd 0x9646442e    ; 02704: s_mul_i32 s70, s46, s68
    dd 0x96c7442e    ; 02708: s_mul_hi_u32 s71, s46, s68
    dd 0x80464846    ; 0270c: s_add_co_u32 s70, s70, s72
    dd 0x82478047    ; 02710: s_add_co_ci_u32 s71, s71, 0
    dd 0x800c460c    ; 02714: s_add_co_u32 s12, s12, s70
    dd 0x820d470d    ; 02718: s_add_co_ci_u32 s13, s13, s71
    dd 0x80104610    ; 0271c: s_add_co_u32 s16, s16, s70
    dd 0x82114711    ; 02720: s_add_co_ci_u32 s17, s17, s71
    dd 0xbec400ff, 0x000000a0    ; 02724: s_mov_b32 s68, 0xa0
    dd 0x9646442e    ; 0272c: s_mul_i32 s70, s46, s68
    dd 0x96c7442e    ; 02730: s_mul_hi_u32 s71, s46, s68
    dd 0x80464946    ; 02734: s_add_co_u32 s70, s70, s73
    dd 0x82478047    ; 02738: s_add_co_ci_u32 s71, s71, 0
    dd 0x800e460e    ; 0273c: s_add_co_u32 s14, s14, s70
    dd 0x820f470f    ; 02740: s_add_co_ci_u32 s15, s15, s71
    dd 0x80124612    ; 02744: s_add_co_u32 s18, s18, s70
    dd 0x82134713    ; 02748: s_add_co_ci_u32 s19, s19, s71
    dd 0xf4000c07, 0xf8000000    ; 0274c: s_load_b32 s48, s[14:15], 0x0
    dd 0xf4001409, 0xf8000000    ; 02754: s_load_b32 s80, s[18:19], 0x0
    dd 0xf4000c47, 0xf8000004    ; 0275c: s_load_b32 s49, s[14:15], 0x4
    dd 0xf4001449, 0xf8000004    ; 02764: s_load_b32 s81, s[18:19], 0x4
    dd 0xf4000c87, 0xf8000008    ; 0276c: s_load_b32 s50, s[14:15], 0x8
    dd 0xf4001489, 0xf8000008    ; 02774: s_load_b32 s82, s[18:19], 0x8
    dd 0xf4000cc7, 0xf800000c    ; 0277c: s_load_b32 s51, s[14:15], 0xc
    dd 0xf40014c9, 0xf800000c    ; 02784: s_load_b32 s83, s[18:19], 0xc
    dd 0xf4000d07, 0xf8000010    ; 0278c: s_load_b32 s52, s[14:15], 0x10
    dd 0xf4001509, 0xf8000010    ; 02794: s_load_b32 s84, s[18:19], 0x10
    dd 0xf4000d47, 0xf8000014    ; 0279c: s_load_b32 s53, s[14:15], 0x14
    dd 0xf4001549, 0xf8000014    ; 027a4: s_load_b32 s85, s[18:19], 0x14
    dd 0xbf0a8403    ; 027ac: s_cmp_lt_u32 s3, 4
    dd 0xbfa10004    ; 027b0: s_cbranch_scc0 4
    dd 0xf4000d87, 0xf8000018    ; 027b4: s_load_b32 s54, s[14:15], 0x18
    dd 0xf4001589, 0xf8000018    ; 027bc: s_load_b32 s86, s[18:19], 0x18
    dd 0xbf880f9f    ; 027c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000032, 0x0000000a    ; 027c8: global_load_b128 v[50:53], v10, s[8:9]
    dd 0xee05c008, 0x00000036, 0x0000400a    ; 027d4: global_load_b128 v[54:57], v10, s[8:9] offset:64
    dd 0xee05c008, 0x0000003a, 0x0000200a    ; 027e0: global_load_b128 v[58:61], v10, s[8:9] offset:32
    dd 0xee05c008, 0x0000003e, 0x0000600a    ; 027ec: global_load_b128 v[62:65], v10, s[8:9] offset:96
    dd 0xee05000a, 0x00000052, 0x0000000b    ; 027f8: global_load_b32 v82, v11, s[10:11]
    dd 0xee05c00c, 0x00000054, 0x00000010    ; 02804: global_load_b128 v[84:87], v16, s[12:13]
    dd 0xee05c00c, 0x00000058, 0x00004010    ; 02810: global_load_b128 v[88:91], v16, s[12:13] offset:64
    dd 0xee05c00c, 0x0000005c, 0x00002010    ; 0281c: global_load_b128 v[92:95], v16, s[12:13] offset:32
    dd 0xee05c00c, 0x00000060, 0x00006010    ; 02828: global_load_b128 v[96:99], v16, s[12:13] offset:96
    dd 0xee05c00c, 0x00000064, 0x00000011    ; 02834: global_load_b128 v[100:103], v17, s[12:13]
    dd 0xee05c00c, 0x00000068, 0x00004011    ; 02840: global_load_b128 v[104:107], v17, s[12:13] offset:64
    dd 0xee05c00c, 0x0000006c, 0x00002011    ; 0284c: global_load_b128 v[108:111], v17, s[12:13] offset:32
    dd 0xee05c00c, 0x00000070, 0x00006011    ; 02858: global_load_b128 v[112:115], v17, s[12:13] offset:96
    dd 0xbfc70000    ; 02864: s_wait_kmcnt 0x0
    dd 0x7ee80230    ; 02868: v_mov_b32_e32 v116, s48
    dd 0xd6440074, 0x00e2e974    ; 0286c: v_perm_b32 v116, v116, v116, s56
    dd 0x7eea0250    ; 02874: v_mov_b32_e32 v117, s80
    dd 0xd6440075, 0x00e2eb75    ; 02878: v_perm_b32 v117, v117, v117, s56
    dd 0xbfc00004    ; 02880: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 02884: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202e952, 0xcc330012, 0x044aa932    ; 0288c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:99], v[18:25], v82, v116
    dd 0xbfc00000    ; 0289c: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202e952, 0xcc33001a, 0x046ac932    ; 028a0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[100:115], v[26:33], v82, v116
    dd 0x7eec0231    ; 028b0: v_mov_b32_e32 v118, s49
    dd 0xd6440076, 0x00e2ed76    ; 028b4: v_perm_b32 v118, v118, v118, s56
    dd 0x7e000000    ; 028bc: v_nop
    dd 0x7e000000    ; 028c0: v_nop
    dd 0xbf880f9f    ; 028c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00000010    ; 028c8: global_load_b128 v[84:87], v16, s[16:17]
    dd 0xee05c010, 0x00000058, 0x00004010    ; 028d4: global_load_b128 v[88:91], v16, s[16:17] offset:64
    dd 0xee05c010, 0x0000005c, 0x00002010    ; 028e0: global_load_b128 v[92:95], v16, s[16:17] offset:32
    dd 0xee05c010, 0x00000060, 0x00006010    ; 028ec: global_load_b128 v[96:99], v16, s[16:17] offset:96
    dd 0xee05c010, 0x00000064, 0x00000011    ; 028f8: global_load_b128 v[100:103], v17, s[16:17]
    dd 0xee05c010, 0x00000068, 0x00004011    ; 02904: global_load_b128 v[104:107], v17, s[16:17] offset:64
    dd 0xee05c010, 0x0000006c, 0x00002011    ; 02910: global_load_b128 v[108:111], v17, s[16:17] offset:32
    dd 0xee05c010, 0x00000070, 0x00006011    ; 0291c: global_load_b128 v[112:115], v17, s[16:17] offset:96
    dd 0xee05c008, 0x00000042, 0x0000800a    ; 02928: global_load_b128 v[66:69], v10, s[8:9] offset:128
    dd 0xee05c008, 0x00000046, 0x0000c00a    ; 02934: global_load_b128 v[70:73], v10, s[8:9] offset:192
    dd 0xee05c008, 0x0000004a, 0x0000a00a    ; 02940: global_load_b128 v[74:77], v10, s[8:9] offset:160
    dd 0xee05c008, 0x0000004e, 0x0000e00a    ; 0294c: global_load_b128 v[78:81], v10, s[8:9] offset:224
    dd 0xee05000a, 0x00000053, 0x0000040b    ; 02958: global_load_b32 v83, v11, s[10:11] offset:4
    dd 0xbfc00009    ; 02964: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202eb52, 0xcc330022, 0x048aa932    ; 02968: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:99], v[34:41], v82, v117
    dd 0xbfc00005    ; 02978: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202eb52, 0xcc33002a, 0x04aac932    ; 0297c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[100:115], v[42:49], v82, v117
    dd 0x7eee0251    ; 0298c: v_mov_b32_e32 v119, s81
    dd 0xd6440077, 0x00e2ef77    ; 02990: v_perm_b32 v119, v119, v119, s56
    dd 0x7e000000    ; 02998: v_nop
    dd 0x7e000000    ; 0299c: v_nop
    dd 0xbf880f9f    ; 029a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000054, 0x00008010    ; 029a4: global_load_b128 v[84:87], v16, s[12:13] offset:128
    dd 0xee05c00c, 0x00000058, 0x0000c010    ; 029b0: global_load_b128 v[88:91], v16, s[12:13] offset:192
    dd 0xee05c00c, 0x0000005c, 0x0000a010    ; 029bc: global_load_b128 v[92:95], v16, s[12:13] offset:160
    dd 0xee05c00c, 0x00000060, 0x0000e010    ; 029c8: global_load_b128 v[96:99], v16, s[12:13] offset:224
    dd 0xee05c00c, 0x00000064, 0x00008011    ; 029d4: global_load_b128 v[100:103], v17, s[12:13] offset:128
    dd 0xee05c00c, 0x00000068, 0x0000c011    ; 029e0: global_load_b128 v[104:107], v17, s[12:13] offset:192
    dd 0xee05c00c, 0x0000006c, 0x0000a011    ; 029ec: global_load_b128 v[108:111], v17, s[12:13] offset:160
    dd 0xee05c00c, 0x00000070, 0x0000e011    ; 029f8: global_load_b128 v[112:115], v17, s[12:13] offset:224
    dd 0xbfc00004    ; 02a04: s_wait_loadcnt 0x4
    dd 0xd6440053, 0x00e2a753    ; 02a08: v_perm_b32 v83, v83, v83, s56
    dd 0xcc350000, 0x0202ed53, 0xcc330012, 0x044aa942    ; 02a10: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[84:99], v[18:25], v83, v118
    dd 0xbfc00000    ; 02a20: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed53, 0xcc33001a, 0x046ac942    ; 02a24: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[100:115], v[26:33], v83, v118
    dd 0x7ee80232    ; 02a34: v_mov_b32_e32 v116, s50
    dd 0xd6440074, 0x00e2e974    ; 02a38: v_perm_b32 v116, v116, v116, s56
    dd 0x7e000000    ; 02a40: v_nop
    dd 0x7e000000    ; 02a44: v_nop
    dd 0xbf880f9f    ; 02a48: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00008010    ; 02a4c: global_load_b128 v[84:87], v16, s[16:17] offset:128
    dd 0xee05c010, 0x00000058, 0x0000c010    ; 02a58: global_load_b128 v[88:91], v16, s[16:17] offset:192
    dd 0xee05c010, 0x0000005c, 0x0000a010    ; 02a64: global_load_b128 v[92:95], v16, s[16:17] offset:160
    dd 0xee05c010, 0x00000060, 0x0000e010    ; 02a70: global_load_b128 v[96:99], v16, s[16:17] offset:224
    dd 0xee05c010, 0x00000064, 0x00008011    ; 02a7c: global_load_b128 v[100:103], v17, s[16:17] offset:128
    dd 0xee05c010, 0x00000068, 0x0000c011    ; 02a88: global_load_b128 v[104:107], v17, s[16:17] offset:192
    dd 0xee05c010, 0x0000006c, 0x0000a011    ; 02a94: global_load_b128 v[108:111], v17, s[16:17] offset:160
    dd 0xee05c010, 0x00000070, 0x0000e011    ; 02aa0: global_load_b128 v[112:115], v17, s[16:17] offset:224
    dd 0xee05c008, 0x00000032, 0x0001000a    ; 02aac: global_load_b128 v[50:53], v10, s[8:9] offset:256
    dd 0xee05c008, 0x00000036, 0x0001400a    ; 02ab8: global_load_b128 v[54:57], v10, s[8:9] offset:320
    dd 0xee05c008, 0x0000003a, 0x0001200a    ; 02ac4: global_load_b128 v[58:61], v10, s[8:9] offset:288
    dd 0xee05c008, 0x0000003e, 0x0001600a    ; 02ad0: global_load_b128 v[62:65], v10, s[8:9] offset:352
    dd 0xee05000a, 0x00000052, 0x0000080b    ; 02adc: global_load_b32 v82, v11, s[10:11] offset:8
    dd 0xbfc00009    ; 02ae8: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202ef53, 0xcc330022, 0x048aa942    ; 02aec: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[84:99], v[34:41], v83, v119
    dd 0xbfc00005    ; 02afc: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202ef53, 0xcc33002a, 0x04aac942    ; 02b00: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[100:115], v[42:49], v83, v119
    dd 0x7eea0252    ; 02b10: v_mov_b32_e32 v117, s82
    dd 0xd6440075, 0x00e2eb75    ; 02b14: v_perm_b32 v117, v117, v117, s56
    dd 0x7e000000    ; 02b1c: v_nop
    dd 0x7e000000    ; 02b20: v_nop
    dd 0xbf880f9f    ; 02b24: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000054, 0x00010010    ; 02b28: global_load_b128 v[84:87], v16, s[12:13] offset:256
    dd 0xee05c00c, 0x00000058, 0x00014010    ; 02b34: global_load_b128 v[88:91], v16, s[12:13] offset:320
    dd 0xee05c00c, 0x0000005c, 0x00012010    ; 02b40: global_load_b128 v[92:95], v16, s[12:13] offset:288
    dd 0xee05c00c, 0x00000060, 0x00016010    ; 02b4c: global_load_b128 v[96:99], v16, s[12:13] offset:352
    dd 0xee05c00c, 0x00000064, 0x00010011    ; 02b58: global_load_b128 v[100:103], v17, s[12:13] offset:256
    dd 0xee05c00c, 0x00000068, 0x00014011    ; 02b64: global_load_b128 v[104:107], v17, s[12:13] offset:320
    dd 0xee05c00c, 0x0000006c, 0x00012011    ; 02b70: global_load_b128 v[108:111], v17, s[12:13] offset:288
    dd 0xee05c00c, 0x00000070, 0x00016011    ; 02b7c: global_load_b128 v[112:115], v17, s[12:13] offset:352
    dd 0xbfc00004    ; 02b88: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 02b8c: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202e952, 0xcc330012, 0x044aa932    ; 02b94: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:99], v[18:25], v82, v116
    dd 0xbfc00000    ; 02ba4: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202e952, 0xcc33001a, 0x046ac932    ; 02ba8: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[100:115], v[26:33], v82, v116
    dd 0x7eec0233    ; 02bb8: v_mov_b32_e32 v118, s51
    dd 0xd6440076, 0x00e2ed76    ; 02bbc: v_perm_b32 v118, v118, v118, s56
    dd 0x7e000000    ; 02bc4: v_nop
    dd 0x7e000000    ; 02bc8: v_nop
    dd 0xbf880f9f    ; 02bcc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00010010    ; 02bd0: global_load_b128 v[84:87], v16, s[16:17] offset:256
    dd 0xee05c010, 0x00000058, 0x00014010    ; 02bdc: global_load_b128 v[88:91], v16, s[16:17] offset:320
    dd 0xee05c010, 0x0000005c, 0x00012010    ; 02be8: global_load_b128 v[92:95], v16, s[16:17] offset:288
    dd 0xee05c010, 0x00000060, 0x00016010    ; 02bf4: global_load_b128 v[96:99], v16, s[16:17] offset:352
    dd 0xee05c010, 0x00000064, 0x00010011    ; 02c00: global_load_b128 v[100:103], v17, s[16:17] offset:256
    dd 0xee05c010, 0x00000068, 0x00014011    ; 02c0c: global_load_b128 v[104:107], v17, s[16:17] offset:320
    dd 0xee05c010, 0x0000006c, 0x00012011    ; 02c18: global_load_b128 v[108:111], v17, s[16:17] offset:288
    dd 0xee05c010, 0x00000070, 0x00016011    ; 02c24: global_load_b128 v[112:115], v17, s[16:17] offset:352
    dd 0xee05c008, 0x00000042, 0x0001800a    ; 02c30: global_load_b128 v[66:69], v10, s[8:9] offset:384
    dd 0xee05c008, 0x00000046, 0x0001c00a    ; 02c3c: global_load_b128 v[70:73], v10, s[8:9] offset:448
    dd 0xee05c008, 0x0000004a, 0x0001a00a    ; 02c48: global_load_b128 v[74:77], v10, s[8:9] offset:416
    dd 0xee05c008, 0x0000004e, 0x0001e00a    ; 02c54: global_load_b128 v[78:81], v10, s[8:9] offset:480
    dd 0xee05000a, 0x00000053, 0x00000c0b    ; 02c60: global_load_b32 v83, v11, s[10:11] offset:12
    dd 0xbfc00009    ; 02c6c: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202eb52, 0xcc330022, 0x048aa932    ; 02c70: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:99], v[34:41], v82, v117
    dd 0xbfc00005    ; 02c80: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202eb52, 0xcc33002a, 0x04aac932    ; 02c84: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[100:115], v[42:49], v82, v117
    dd 0x7eee0253    ; 02c94: v_mov_b32_e32 v119, s83
    dd 0xd6440077, 0x00e2ef77    ; 02c98: v_perm_b32 v119, v119, v119, s56
    dd 0x7e000000    ; 02ca0: v_nop
    dd 0x7e000000    ; 02ca4: v_nop
    dd 0xbf880f9f    ; 02ca8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000054, 0x00018010    ; 02cac: global_load_b128 v[84:87], v16, s[12:13] offset:384
    dd 0xee05c00c, 0x00000058, 0x0001c010    ; 02cb8: global_load_b128 v[88:91], v16, s[12:13] offset:448
    dd 0xee05c00c, 0x0000005c, 0x0001a010    ; 02cc4: global_load_b128 v[92:95], v16, s[12:13] offset:416
    dd 0xee05c00c, 0x00000060, 0x0001e010    ; 02cd0: global_load_b128 v[96:99], v16, s[12:13] offset:480
    dd 0xee05c00c, 0x00000064, 0x00018011    ; 02cdc: global_load_b128 v[100:103], v17, s[12:13] offset:384
    dd 0xee05c00c, 0x00000068, 0x0001c011    ; 02ce8: global_load_b128 v[104:107], v17, s[12:13] offset:448
    dd 0xee05c00c, 0x0000006c, 0x0001a011    ; 02cf4: global_load_b128 v[108:111], v17, s[12:13] offset:416
    dd 0xee05c00c, 0x00000070, 0x0001e011    ; 02d00: global_load_b128 v[112:115], v17, s[12:13] offset:480
    dd 0xbfc00004    ; 02d0c: s_wait_loadcnt 0x4
    dd 0xd6440053, 0x00e2a753    ; 02d10: v_perm_b32 v83, v83, v83, s56
    dd 0xcc350000, 0x0202ed53, 0xcc330012, 0x044aa942    ; 02d18: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[84:99], v[18:25], v83, v118
    dd 0xbfc00000    ; 02d28: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed53, 0xcc33001a, 0x046ac942    ; 02d2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[100:115], v[26:33], v83, v118
    dd 0x7ee80234    ; 02d3c: v_mov_b32_e32 v116, s52
    dd 0xd6440074, 0x00e2e974    ; 02d40: v_perm_b32 v116, v116, v116, s56
    dd 0x7e000000    ; 02d48: v_nop
    dd 0x7e000000    ; 02d4c: v_nop
    dd 0xbf880f9f    ; 02d50: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00018010    ; 02d54: global_load_b128 v[84:87], v16, s[16:17] offset:384
    dd 0xee05c010, 0x00000058, 0x0001c010    ; 02d60: global_load_b128 v[88:91], v16, s[16:17] offset:448
    dd 0xee05c010, 0x0000005c, 0x0001a010    ; 02d6c: global_load_b128 v[92:95], v16, s[16:17] offset:416
    dd 0xee05c010, 0x00000060, 0x0001e010    ; 02d78: global_load_b128 v[96:99], v16, s[16:17] offset:480
    dd 0xee05c010, 0x00000064, 0x00018011    ; 02d84: global_load_b128 v[100:103], v17, s[16:17] offset:384
    dd 0xee05c010, 0x00000068, 0x0001c011    ; 02d90: global_load_b128 v[104:107], v17, s[16:17] offset:448
    dd 0xee05c010, 0x0000006c, 0x0001a011    ; 02d9c: global_load_b128 v[108:111], v17, s[16:17] offset:416
    dd 0xee05c010, 0x00000070, 0x0001e011    ; 02da8: global_load_b128 v[112:115], v17, s[16:17] offset:480
    dd 0xee05c008, 0x00000032, 0x0002000a    ; 02db4: global_load_b128 v[50:53], v10, s[8:9] offset:512
    dd 0xee05c008, 0x00000036, 0x0002400a    ; 02dc0: global_load_b128 v[54:57], v10, s[8:9] offset:576
    dd 0xee05c008, 0x0000003a, 0x0002200a    ; 02dcc: global_load_b128 v[58:61], v10, s[8:9] offset:544
    dd 0xee05c008, 0x0000003e, 0x0002600a    ; 02dd8: global_load_b128 v[62:65], v10, s[8:9] offset:608
    dd 0xee05000a, 0x00000052, 0x0000100b    ; 02de4: global_load_b32 v82, v11, s[10:11] offset:16
    dd 0xbfc00009    ; 02df0: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202ef53, 0xcc330022, 0x048aa942    ; 02df4: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[84:99], v[34:41], v83, v119
    dd 0xbfc00005    ; 02e04: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202ef53, 0xcc33002a, 0x04aac942    ; 02e08: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[100:115], v[42:49], v83, v119
    dd 0x7eea0254    ; 02e18: v_mov_b32_e32 v117, s84
    dd 0xd6440075, 0x00e2eb75    ; 02e1c: v_perm_b32 v117, v117, v117, s56
    dd 0x7e000000    ; 02e24: v_nop
    dd 0x7e000000    ; 02e28: v_nop
    dd 0xbf880f9f    ; 02e2c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000054, 0x00020010    ; 02e30: global_load_b128 v[84:87], v16, s[12:13] offset:512
    dd 0xee05c00c, 0x00000058, 0x00024010    ; 02e3c: global_load_b128 v[88:91], v16, s[12:13] offset:576
    dd 0xee05c00c, 0x0000005c, 0x00022010    ; 02e48: global_load_b128 v[92:95], v16, s[12:13] offset:544
    dd 0xee05c00c, 0x00000060, 0x00026010    ; 02e54: global_load_b128 v[96:99], v16, s[12:13] offset:608
    dd 0xee05c00c, 0x00000064, 0x00020011    ; 02e60: global_load_b128 v[100:103], v17, s[12:13] offset:512
    dd 0xee05c00c, 0x00000068, 0x00024011    ; 02e6c: global_load_b128 v[104:107], v17, s[12:13] offset:576
    dd 0xee05c00c, 0x0000006c, 0x00022011    ; 02e78: global_load_b128 v[108:111], v17, s[12:13] offset:544
    dd 0xee05c00c, 0x00000070, 0x00026011    ; 02e84: global_load_b128 v[112:115], v17, s[12:13] offset:608
    dd 0xbfc00004    ; 02e90: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 02e94: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202e952, 0xcc330012, 0x044aa932    ; 02e9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:99], v[18:25], v82, v116
    dd 0xbfc00000    ; 02eac: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202e952, 0xcc33001a, 0x046ac932    ; 02eb0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[100:115], v[26:33], v82, v116
    dd 0x7eec0235    ; 02ec0: v_mov_b32_e32 v118, s53
    dd 0xd6440076, 0x00e2ed76    ; 02ec4: v_perm_b32 v118, v118, v118, s56
    dd 0x7e000000    ; 02ecc: v_nop
    dd 0x7e000000    ; 02ed0: v_nop
    dd 0xbf880f9f    ; 02ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00020010    ; 02ed8: global_load_b128 v[84:87], v16, s[16:17] offset:512
    dd 0xee05c010, 0x00000058, 0x00024010    ; 02ee4: global_load_b128 v[88:91], v16, s[16:17] offset:576
    dd 0xee05c010, 0x0000005c, 0x00022010    ; 02ef0: global_load_b128 v[92:95], v16, s[16:17] offset:544
    dd 0xee05c010, 0x00000060, 0x00026010    ; 02efc: global_load_b128 v[96:99], v16, s[16:17] offset:608
    dd 0xee05c010, 0x00000064, 0x00020011    ; 02f08: global_load_b128 v[100:103], v17, s[16:17] offset:512
    dd 0xee05c010, 0x00000068, 0x00024011    ; 02f14: global_load_b128 v[104:107], v17, s[16:17] offset:576
    dd 0xee05c010, 0x0000006c, 0x00022011    ; 02f20: global_load_b128 v[108:111], v17, s[16:17] offset:544
    dd 0xee05c010, 0x00000070, 0x00026011    ; 02f2c: global_load_b128 v[112:115], v17, s[16:17] offset:608
    dd 0xee05c008, 0x00000042, 0x0002800a    ; 02f38: global_load_b128 v[66:69], v10, s[8:9] offset:640
    dd 0xee05c008, 0x00000046, 0x0002c00a    ; 02f44: global_load_b128 v[70:73], v10, s[8:9] offset:704
    dd 0xee05c008, 0x0000004a, 0x0002a00a    ; 02f50: global_load_b128 v[74:77], v10, s[8:9] offset:672
    dd 0xee05c008, 0x0000004e, 0x0002e00a    ; 02f5c: global_load_b128 v[78:81], v10, s[8:9] offset:736
    dd 0xee05000a, 0x00000053, 0x0000140b    ; 02f68: global_load_b32 v83, v11, s[10:11] offset:20
    dd 0xbfc00009    ; 02f74: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202eb52, 0xcc330022, 0x048aa932    ; 02f78: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:99], v[34:41], v82, v117
    dd 0xbfc00005    ; 02f88: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202eb52, 0xcc33002a, 0x04aac932    ; 02f8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[100:115], v[42:49], v82, v117
    dd 0x7eee0255    ; 02f9c: v_mov_b32_e32 v119, s85
    dd 0xd6440077, 0x00e2ef77    ; 02fa0: v_perm_b32 v119, v119, v119, s56
    dd 0x7e000000    ; 02fa8: v_nop
    dd 0x7e000000    ; 02fac: v_nop
    dd 0xbf880f9f    ; 02fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000054, 0x00028010    ; 02fb4: global_load_b128 v[84:87], v16, s[12:13] offset:640
    dd 0xee05c00c, 0x00000058, 0x0002c010    ; 02fc0: global_load_b128 v[88:91], v16, s[12:13] offset:704
    dd 0xee05c00c, 0x0000005c, 0x0002a010    ; 02fcc: global_load_b128 v[92:95], v16, s[12:13] offset:672
    dd 0xee05c00c, 0x00000060, 0x0002e010    ; 02fd8: global_load_b128 v[96:99], v16, s[12:13] offset:736
    dd 0xee05c00c, 0x00000064, 0x00028011    ; 02fe4: global_load_b128 v[100:103], v17, s[12:13] offset:640
    dd 0xee05c00c, 0x00000068, 0x0002c011    ; 02ff0: global_load_b128 v[104:107], v17, s[12:13] offset:704
    dd 0xee05c00c, 0x0000006c, 0x0002a011    ; 02ffc: global_load_b128 v[108:111], v17, s[12:13] offset:672
    dd 0xee05c00c, 0x00000070, 0x0002e011    ; 03008: global_load_b128 v[112:115], v17, s[12:13] offset:736
    dd 0xbfc00004    ; 03014: s_wait_loadcnt 0x4
    dd 0xd6440053, 0x00e2a753    ; 03018: v_perm_b32 v83, v83, v83, s56
    dd 0xcc350000, 0x0202ed53, 0xcc330012, 0x044aa942    ; 03020: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[84:99], v[18:25], v83, v118
    dd 0xbfc00000    ; 03030: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed53, 0xcc33001a, 0x046ac942    ; 03034: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[100:115], v[26:33], v83, v118
    dd 0x7e000000    ; 03044: v_nop
    dd 0x7e000000    ; 03048: v_nop
    dd 0x7e000000    ; 0304c: v_nop
    dd 0x7e000000    ; 03050: v_nop
    dd 0xbf880f9f    ; 03054: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00028010    ; 03058: global_load_b128 v[84:87], v16, s[16:17] offset:640
    dd 0xee05c010, 0x00000058, 0x0002c010    ; 03064: global_load_b128 v[88:91], v16, s[16:17] offset:704
    dd 0xee05c010, 0x0000005c, 0x0002a010    ; 03070: global_load_b128 v[92:95], v16, s[16:17] offset:672
    dd 0xee05c010, 0x00000060, 0x0002e010    ; 0307c: global_load_b128 v[96:99], v16, s[16:17] offset:736
    dd 0xee05c010, 0x00000064, 0x00028011    ; 03088: global_load_b128 v[100:103], v17, s[16:17] offset:640
    dd 0xee05c010, 0x00000068, 0x0002c011    ; 03094: global_load_b128 v[104:107], v17, s[16:17] offset:704
    dd 0xee05c010, 0x0000006c, 0x0002a011    ; 030a0: global_load_b128 v[108:111], v17, s[16:17] offset:672
    dd 0xee05c010, 0x00000070, 0x0002e011    ; 030ac: global_load_b128 v[112:115], v17, s[16:17] offset:736
    dd 0xbfc00004    ; 030b8: s_wait_loadcnt 0x4
    dd 0xcc350000, 0x0202ef53, 0xcc330022, 0x048aa942    ; 030bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[84:99], v[34:41], v83, v119
    dd 0xbfc00000    ; 030cc: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ef53, 0xcc33002a, 0x04aac942    ; 030d0: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[100:115], v[42:49], v83, v119
    dd 0x7e000000    ; 030e0: v_nop
    dd 0x7e000000    ; 030e4: v_nop
    dd 0x7e000000    ; 030e8: v_nop
    dd 0x7e000000    ; 030ec: v_nop
    dd 0xbf880f9f    ; 030f0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a8403    ; 030f4: s_cmp_lt_u32 s3, 4
    dd 0xbfa10065    ; 030f8: s_cbranch_scc0 101
    dd 0xee05c008, 0x00000032, 0x0003000a    ; 030fc: global_load_b128 v[50:53], v10, s[8:9] offset:768
    dd 0xee05c008, 0x00000036, 0x0003400a    ; 03108: global_load_b128 v[54:57], v10, s[8:9] offset:832
    dd 0xee05c008, 0x0000003a, 0x0003200a    ; 03114: global_load_b128 v[58:61], v10, s[8:9] offset:800
    dd 0xee05c008, 0x0000003e, 0x0003600a    ; 03120: global_load_b128 v[62:65], v10, s[8:9] offset:864
    dd 0xee05000a, 0x00000052, 0x0000180b    ; 0312c: global_load_b32 v82, v11, s[10:11] offset:24
    dd 0xee05c00c, 0x00000054, 0x00030010    ; 03138: global_load_b128 v[84:87], v16, s[12:13] offset:768
    dd 0xee05c00c, 0x00000058, 0x00034010    ; 03144: global_load_b128 v[88:91], v16, s[12:13] offset:832
    dd 0xee05c00c, 0x0000005c, 0x00032010    ; 03150: global_load_b128 v[92:95], v16, s[12:13] offset:800
    dd 0xee05c00c, 0x00000060, 0x00036010    ; 0315c: global_load_b128 v[96:99], v16, s[12:13] offset:864
    dd 0xee05c00c, 0x00000064, 0x00030011    ; 03168: global_load_b128 v[100:103], v17, s[12:13] offset:768
    dd 0xee05c00c, 0x00000068, 0x00034011    ; 03174: global_load_b128 v[104:107], v17, s[12:13] offset:832
    dd 0xee05c00c, 0x0000006c, 0x00032011    ; 03180: global_load_b128 v[108:111], v17, s[12:13] offset:800
    dd 0xee05c00c, 0x00000070, 0x00036011    ; 0318c: global_load_b128 v[112:115], v17, s[12:13] offset:864
    dd 0x7ee80236    ; 03198: v_mov_b32_e32 v116, s54
    dd 0xd6440074, 0x00e2e974    ; 0319c: v_perm_b32 v116, v116, v116, s56
    dd 0x7eea0256    ; 031a4: v_mov_b32_e32 v117, s86
    dd 0xd6440075, 0x00e2eb75    ; 031a8: v_perm_b32 v117, v117, v117, s56
    dd 0xbfc00004    ; 031b0: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 031b4: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202e952, 0xcc330012, 0x044aa932    ; 031bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[84:99], v[18:25], v82, v116
    dd 0xbfc00000    ; 031cc: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202e952, 0xcc33001a, 0x046ac932    ; 031d0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[100:115], v[26:33], v82, v116
    dd 0x7e000000    ; 031e0: v_nop
    dd 0x7e000000    ; 031e4: v_nop
    dd 0x7e000000    ; 031e8: v_nop
    dd 0x7e000000    ; 031ec: v_nop
    dd 0xbf880f9f    ; 031f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000054, 0x00030010    ; 031f4: global_load_b128 v[84:87], v16, s[16:17] offset:768
    dd 0xee05c010, 0x00000058, 0x00034010    ; 03200: global_load_b128 v[88:91], v16, s[16:17] offset:832
    dd 0xee05c010, 0x0000005c, 0x00032010    ; 0320c: global_load_b128 v[92:95], v16, s[16:17] offset:800
    dd 0xee05c010, 0x00000060, 0x00036010    ; 03218: global_load_b128 v[96:99], v16, s[16:17] offset:864
    dd 0xee05c010, 0x00000064, 0x00030011    ; 03224: global_load_b128 v[100:103], v17, s[16:17] offset:768
    dd 0xee05c010, 0x00000068, 0x00034011    ; 03230: global_load_b128 v[104:107], v17, s[16:17] offset:832
    dd 0xee05c010, 0x0000006c, 0x00032011    ; 0323c: global_load_b128 v[108:111], v17, s[16:17] offset:800
    dd 0xee05c010, 0x00000070, 0x00036011    ; 03248: global_load_b128 v[112:115], v17, s[16:17] offset:864
    dd 0xbfc00004    ; 03254: s_wait_loadcnt 0x4
    dd 0xcc350000, 0x0202eb52, 0xcc330022, 0x048aa932    ; 03258: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[84:99], v[34:41], v82, v117
    dd 0xbfc00000    ; 03268: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202eb52, 0xcc33002a, 0x04aac932    ; 0326c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[100:115], v[42:49], v82, v117
    dd 0x7e000000    ; 0327c: v_nop
    dd 0x7e000000    ; 03280: v_nop
    dd 0x7e000000    ; 03284: v_nop
    dd 0x7e000000    ; 03288: v_nop
    dd 0xbf880f9f    ; 0328c: s_wait_alu depctr_va_vdst(0)
    dd 0x300a0084    ; 03290: v_lshlrev_b32_e32 v5, 4, v0
    dd 0xbf068003    ; 03294: s_cmp_eq_u32 s3, 0
    dd 0xbfa20018    ; 03298: s_cbranch_scc1 24
    dd 0x80c48103    ; 0329c: s_sub_co_u32 s68, s3, 1
    dd 0x84448c44    ; 032a0: s_lshl_b32 s68, s68, 12
    dd 0x4a120a44    ; 032a4: v_add_nc_u32_e32 v9, s68, v5
    dd 0xbf880f9f    ; 032a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001209    ; 032ac: ds_store_b128 v9, v[18:21]
    dd 0xdb7c0200, 0x00001609    ; 032b4: ds_store_b128 v9, v[22:25] offset:512
    dd 0xdb7c0400, 0x00001a09    ; 032bc: ds_store_b128 v9, v[26:29] offset:1024
    dd 0xdb7c0600, 0x00001e09    ; 032c4: ds_store_b128 v9, v[30:33] offset:1536
    dd 0xdb7c0800, 0x00002209    ; 032cc: ds_store_b128 v9, v[34:37] offset:2048
    dd 0xdb7c0a00, 0x00002609    ; 032d4: ds_store_b128 v9, v[38:41] offset:2560
    dd 0xdb7c0c00, 0x00002a09    ; 032dc: ds_store_b128 v9, v[42:45] offset:3072
    dd 0xdb7c0e00, 0x00002e09    ; 032e4: ds_store_b128 v9, v[46:49] offset:3584
    dd 0xbfc60000    ; 032ec: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 032f0: s_barrier_signal -1
    dd 0xbf94ffff    ; 032f4: s_barrier_wait 0xffff
    dd 0xbfa005b0    ; 032f8: s_branch 1456
    dd 0xbe804ec1    ; 032fc: s_barrier_signal -1
    dd 0xbf94ffff    ; 03300: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 03304: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x32000005    ; 03308: ds_load_b128 v[50:53], v5
    dd 0xdbfc0200, 0x36000005    ; 03310: ds_load_b128 v[54:57], v5 offset:512
    dd 0xdbfc0400, 0x3a000005    ; 03318: ds_load_b128 v[58:61], v5 offset:1024
    dd 0xdbfc0600, 0x3e000005    ; 03320: ds_load_b128 v[62:65], v5 offset:1536
    dd 0xdbfc0800, 0x42000005    ; 03328: ds_load_b128 v[66:69], v5 offset:2048
    dd 0xdbfc0a00, 0x46000005    ; 03330: ds_load_b128 v[70:73], v5 offset:2560
    dd 0xdbfc0c00, 0x4a000005    ; 03338: ds_load_b128 v[74:77], v5 offset:3072
    dd 0xdbfc0e00, 0x4e000005    ; 03340: ds_load_b128 v[78:81], v5 offset:3584
    dd 0xbfc60000    ; 03348: s_wait_dscnt 0x0
    dd 0x06246512    ; 0334c: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 03350: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 03354: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 03358: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 0335c: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 03360: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 03364: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 03368: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 0336c: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 03370: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 03374: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 03378: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 0337c: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 03380: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 03384: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 03388: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 0338c: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 03390: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 03394: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 03398: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 0339c: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 033a0: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 033a4: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 033a8: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 033ac: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 033b0: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 033b4: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 033b8: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 033bc: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 033c0: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 033c4: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 033c8: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 033cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x32000005    ; 033d0: ds_load_b128 v[50:53], v5 offset:4096
    dd 0xdbfc1200, 0x36000005    ; 033d8: ds_load_b128 v[54:57], v5 offset:4608
    dd 0xdbfc1400, 0x3a000005    ; 033e0: ds_load_b128 v[58:61], v5 offset:5120
    dd 0xdbfc1600, 0x3e000005    ; 033e8: ds_load_b128 v[62:65], v5 offset:5632
    dd 0xdbfc1800, 0x42000005    ; 033f0: ds_load_b128 v[66:69], v5 offset:6144
    dd 0xdbfc1a00, 0x46000005    ; 033f8: ds_load_b128 v[70:73], v5 offset:6656
    dd 0xdbfc1c00, 0x4a000005    ; 03400: ds_load_b128 v[74:77], v5 offset:7168
    dd 0xdbfc1e00, 0x4e000005    ; 03408: ds_load_b128 v[78:81], v5 offset:7680
    dd 0xbfc60000    ; 03410: s_wait_dscnt 0x0
    dd 0x06246512    ; 03414: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 03418: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 0341c: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 03420: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 03424: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 03428: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 0342c: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 03430: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 03434: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 03438: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 0343c: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 03440: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 03444: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 03448: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 0344c: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 03450: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 03454: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 03458: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 0345c: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 03460: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 03464: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 03468: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 0346c: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 03470: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 03474: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 03478: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 0347c: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 03480: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 03484: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 03488: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 0348c: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 03490: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 03494: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2000, 0x32000005    ; 03498: ds_load_b128 v[50:53], v5 offset:8192
    dd 0xdbfc2200, 0x36000005    ; 034a0: ds_load_b128 v[54:57], v5 offset:8704
    dd 0xdbfc2400, 0x3a000005    ; 034a8: ds_load_b128 v[58:61], v5 offset:9216
    dd 0xdbfc2600, 0x3e000005    ; 034b0: ds_load_b128 v[62:65], v5 offset:9728
    dd 0xdbfc2800, 0x42000005    ; 034b8: ds_load_b128 v[66:69], v5 offset:10240
    dd 0xdbfc2a00, 0x46000005    ; 034c0: ds_load_b128 v[70:73], v5 offset:10752
    dd 0xdbfc2c00, 0x4a000005    ; 034c8: ds_load_b128 v[74:77], v5 offset:11264
    dd 0xdbfc2e00, 0x4e000005    ; 034d0: ds_load_b128 v[78:81], v5 offset:11776
    dd 0xbfc60000    ; 034d8: s_wait_dscnt 0x0
    dd 0x06246512    ; 034dc: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 034e0: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 034e4: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 034e8: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 034ec: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 034f0: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 034f4: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 034f8: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 034fc: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 03500: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 03504: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 03508: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 0350c: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 03510: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 03514: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 03518: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 0351c: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 03520: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 03524: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 03528: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 0352c: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 03530: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 03534: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 03538: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 0353c: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 03540: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 03544: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 03548: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 0354c: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 03550: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 03554: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 03558: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 0355c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3000, 0x32000005    ; 03560: ds_load_b128 v[50:53], v5 offset:12288
    dd 0xdbfc3200, 0x36000005    ; 03568: ds_load_b128 v[54:57], v5 offset:12800
    dd 0xdbfc3400, 0x3a000005    ; 03570: ds_load_b128 v[58:61], v5 offset:13312
    dd 0xdbfc3600, 0x3e000005    ; 03578: ds_load_b128 v[62:65], v5 offset:13824
    dd 0xdbfc3800, 0x42000005    ; 03580: ds_load_b128 v[66:69], v5 offset:14336
    dd 0xdbfc3a00, 0x46000005    ; 03588: ds_load_b128 v[70:73], v5 offset:14848
    dd 0xdbfc3c00, 0x4a000005    ; 03590: ds_load_b128 v[74:77], v5 offset:15360
    dd 0xdbfc3e00, 0x4e000005    ; 03598: ds_load_b128 v[78:81], v5 offset:15872
    dd 0xbfc60000    ; 035a0: s_wait_dscnt 0x0
    dd 0x06246512    ; 035a4: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 035a8: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 035ac: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 035b0: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 035b4: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 035b8: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 035bc: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 035c0: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 035c4: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 035c8: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 035cc: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 035d0: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 035d4: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 035d8: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 035dc: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 035e0: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 035e4: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 035e8: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 035ec: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 035f0: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 035f4: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 035f8: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 035fc: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 03600: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 03604: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 03608: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 0360c: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 03610: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 03614: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 03618: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 0361c: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 03620: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 03624: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4000, 0x32000005    ; 03628: ds_load_b128 v[50:53], v5 offset:16384
    dd 0xdbfc4200, 0x36000005    ; 03630: ds_load_b128 v[54:57], v5 offset:16896
    dd 0xdbfc4400, 0x3a000005    ; 03638: ds_load_b128 v[58:61], v5 offset:17408
    dd 0xdbfc4600, 0x3e000005    ; 03640: ds_load_b128 v[62:65], v5 offset:17920
    dd 0xdbfc4800, 0x42000005    ; 03648: ds_load_b128 v[66:69], v5 offset:18432
    dd 0xdbfc4a00, 0x46000005    ; 03650: ds_load_b128 v[70:73], v5 offset:18944
    dd 0xdbfc4c00, 0x4a000005    ; 03658: ds_load_b128 v[74:77], v5 offset:19456
    dd 0xdbfc4e00, 0x4e000005    ; 03660: ds_load_b128 v[78:81], v5 offset:19968
    dd 0xbfc60000    ; 03668: s_wait_dscnt 0x0
    dd 0x06246512    ; 0366c: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 03670: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 03674: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 03678: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 0367c: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 03680: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 03684: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 03688: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 0368c: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 03690: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 03694: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 03698: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 0369c: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 036a0: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 036a4: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 036a8: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 036ac: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 036b0: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 036b4: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 036b8: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 036bc: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 036c0: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 036c4: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 036c8: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 036cc: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 036d0: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 036d4: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 036d8: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 036dc: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 036e0: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 036e4: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 036e8: v_add_f32_e32 v49, v49, v81
    dd 0xbfa00000    ; 036ec: s_branch 0
    dd 0xbebb0024    ; 036f0: s_mov_b32 s59, s36
    dd 0xbebc0025    ; 036f4: s_mov_b32 s60, s37
    dd 0x7ec80280    ; 036f8: v_mov_b32_e32 v100, 0
    dd 0x7eca02ff, 0x00007f7f    ; 036fc: v_mov_b32_e32 v101, 0x7f7f
    dd 0xbeb90080    ; 03704: s_mov_b32 s57, 0
    dd 0xbf06912e    ; 03708: s_cmp_eq_u32 s46, 17
    dd 0xbfa10005    ; 0370c: s_cbranch_scc0 5
    dd 0xbec400ff, 0x00000240    ; 03710: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 03718: s_cmp_eq_u32 s28, s68
    dd 0xbfa10001    ; 0371c: s_cbranch_scc0 1
    dd 0x8b398121    ; 03720: s_and_b32 s57, s33, 1
    dd 0xbec000ff, 0x41200000    ; 03724: s_mov_b32 s64, 0x41200000
    dd 0xbec100ff, 0xc1200000    ; 0372c: s_mov_b32 s65, 0xc1200000
    dd 0xbec200ff, 0xbfb8aa3b    ; 03734: s_mov_b32 s66, 0xbfb8aa3b
    dd 0xbec300ff, 0x00007fff    ; 0373c: s_mov_b32 s67, 0x7fff
    dd 0xbec400ff, 0xffff0000    ; 03744: s_mov_b32 s68, 0xffff0000
    dd 0xbec500ff, 0x7fffffff    ; 0374c: s_mov_b32 s69, 0x7fffffff
    dd 0xbec600ff, 0x38d1b717    ; 03754: s_mov_b32 s70, 0x38d1b717
    dd 0xbec700ff, 0x3b124925    ; 0375c: s_mov_b32 s71, 0x3b124925
    dd 0xbec800ff, 0x007fffff    ; 03764: s_mov_b32 s72, 0x7fffff
    dd 0xbec900ff, 0x000000fe    ; 0376c: s_mov_b32 s73, 0xfe
    dd 0xbeca00ff, 0x43e00000    ; 03774: s_mov_b32 s74, 0x43e00000
    dd 0xbecb00ff, 0xc3e00000    ; 0377c: s_mov_b32 s75, 0xc3e00000
    dd 0x30c40483    ; 03784: v_lshlrev_b32_e32 v98, 3, v2
    dd 0xd760004c, 0x02010108    ; 03788: v_readlane_b32 s76, v8, 0
    dd 0xd760004d, 0x02011108    ; 03790: v_readlane_b32 s77, v8, 8
    dd 0x7eb6024d    ; 03798: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 0379c: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 037a0: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a242440    ; 037a4: v_min_num_f32_e32 v18, s64, v18
    dd 0x2a444440    ; 037a8: v_min_num_f32_e32 v34, s64, v34
    dd 0x2c444441    ; 037ac: v_max_num_f32_e32 v34, s65, v34
    dd 0x10b62442    ; 037b0: v_mul_f32_e32 v91, s66, v18
    dd 0x7eb64b5b    ; 037b4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 037b8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 037bc: v_rcp_f32_e32 v91, v91
    dd 0x1024b712    ; 037c0: v_mul_f32_e32 v18, v18, v91
    dd 0x10244512    ; 037c4: v_mul_f32_e32 v18, v18, v34
    dd 0x1024b512    ; 037c8: v_mul_f32_e32 v18, v18, v90
    dd 0x32b62490    ; 037cc: v_lshrrev_b32_e32 v91, 16, v18
    dd 0x36b6b681    ; 037d0: v_and_b32_e32 v91, 1, v91
    dd 0x4a242443    ; 037d4: v_add_nc_u32_e32 v18, s67, v18
    dd 0x4a24255b    ; 037d8: v_add_nc_u32_e32 v18, v91, v18
    dd 0x36242444    ; 037dc: v_and_b32_e32 v18, s68, v18
    dd 0x2a343440    ; 037e0: v_min_num_f32_e32 v26, s64, v26
    dd 0x2a545440    ; 037e4: v_min_num_f32_e32 v42, s64, v42
    dd 0x2c545441    ; 037e8: v_max_num_f32_e32 v42, s65, v42
    dd 0x10b63442    ; 037ec: v_mul_f32_e32 v91, s66, v26
    dd 0x7eb64b5b    ; 037f0: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 037f4: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 037f8: v_rcp_f32_e32 v91, v91
    dd 0x1034b71a    ; 037fc: v_mul_f32_e32 v26, v26, v91
    dd 0x1034551a    ; 03800: v_mul_f32_e32 v26, v26, v42
    dd 0x1034b51a    ; 03804: v_mul_f32_e32 v26, v26, v90
    dd 0x32b63490    ; 03808: v_lshrrev_b32_e32 v91, 16, v26
    dd 0x36b6b681    ; 0380c: v_and_b32_e32 v91, 1, v91
    dd 0x4a343443    ; 03810: v_add_nc_u32_e32 v26, s67, v26
    dd 0x4a34355b    ; 03814: v_add_nc_u32_e32 v26, v91, v26
    dd 0x36343444    ; 03818: v_and_b32_e32 v26, s68, v26
    dd 0x36b62445    ; 0381c: v_and_b32_e32 v91, s69, v18
    dd 0x36b83445    ; 03820: v_and_b32_e32 v92, s69, v26
    dd 0x2cb6b95b    ; 03824: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 03828: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 03830: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 03838: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 03840: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 03848: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 0384c: v_mul_f32_e32 v93, s71, v93
    dd 0x3284ba97    ; 03850: v_lshrrev_b32_e32 v66, 23, v93
    dd 0x36baba48    ; 03854: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 03858: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8481    ; 0385c: v_add_nc_u32_e32 v93, 1, v66
    dd 0x0284bb42    ; 03860: v_cndmask_b32_e32 v66, v66, v93, vcc_lo
    dd 0x7eba0281    ; 03864: v_mov_b32_e32 v93, 1
    dd 0x7c928481    ; 03868: v_cmp_lt_u32_e32 vcc_lo, 1, v66
    dd 0x0284855d    ; 0386c: v_cndmask_b32_e32 v66, v93, v66, vcc_lo
    dd 0x7eba0249    ; 03870: v_mov_b32_e32 v93, s73
    dd 0x7c928449    ; 03874: v_cmp_lt_u32_e32 vcc_lo, s73, v66
    dd 0x0284bb42    ; 03878: v_cndmask_b32_e32 v66, v66, v93, vcc_lo
    dd 0x4cb88449    ; 0387c: v_sub_nc_u32_e32 v92, s73, v66
    dd 0x30b8b897    ; 03880: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba255c    ; 03884: v_mul_f32_e32 v93, v92, v18
    dd 0x2ababa4a    ; 03888: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 0388c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03890: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03898: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 038a0: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690032, 0x0202bd5d    ; 038a8: v_cvt_pk_fp8_f32 v50.l, v93, v94
    dd 0xd7694032, 0x0202c15f    ; 038b0: v_cvt_pk_fp8_f32 v50.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba355c    ; 038b8: v_mul_f32_e32 v93, v92, v26
    dd 0x2ababa4a    ; 038bc: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 038c0: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 038c4: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 038cc: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 038d4: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003a, 0x0202bd5d    ; 038dc: v_cvt_pk_fp8_f32 v58.l, v93, v94
    dd 0xd769403a, 0x0202c15f    ; 038e4: v_cvt_pk_fp8_f32 v58.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c480    ; 038ec: v_add_nc_u32_e32 v97, 0, v98
    dd 0xd72c004a, 0x00003b61    ; 038f0: v_mul_lo_u32 v74, v97, s29
    dd 0x4a94034a    ; 038f8: v_add_nc_u32_e32 v74, v74, v1
    dd 0xd72c0052, 0x00003d61    ; 038fc: v_mul_lo_u32 v82, v97, s30
    dd 0xbf0a3b81    ; 03904: s_cmp_lt_u32 1, s59
    dd 0xbfa102a5    ; 03908: s_cbranch_scc0 677
    dd 0xd760004c, 0x02010308    ; 0390c: v_readlane_b32 s76, v8, 1
    dd 0xd760004d, 0x02011308    ; 03914: v_readlane_b32 s77, v8, 9
    dd 0x7eb6024d    ; 0391c: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 03920: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 03924: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a262640    ; 03928: v_min_num_f32_e32 v19, s64, v19
    dd 0x2a464640    ; 0392c: v_min_num_f32_e32 v35, s64, v35
    dd 0x2c464641    ; 03930: v_max_num_f32_e32 v35, s65, v35
    dd 0x10b62642    ; 03934: v_mul_f32_e32 v91, s66, v19
    dd 0x7eb64b5b    ; 03938: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0393c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03940: v_rcp_f32_e32 v91, v91
    dd 0x1026b713    ; 03944: v_mul_f32_e32 v19, v19, v91
    dd 0x10264713    ; 03948: v_mul_f32_e32 v19, v19, v35
    dd 0x1026b513    ; 0394c: v_mul_f32_e32 v19, v19, v90
    dd 0x32b62690    ; 03950: v_lshrrev_b32_e32 v91, 16, v19
    dd 0x36b6b681    ; 03954: v_and_b32_e32 v91, 1, v91
    dd 0x4a262643    ; 03958: v_add_nc_u32_e32 v19, s67, v19
    dd 0x4a26275b    ; 0395c: v_add_nc_u32_e32 v19, v91, v19
    dd 0x36262644    ; 03960: v_and_b32_e32 v19, s68, v19
    dd 0x2a363640    ; 03964: v_min_num_f32_e32 v27, s64, v27
    dd 0x2a565640    ; 03968: v_min_num_f32_e32 v43, s64, v43
    dd 0x2c565641    ; 0396c: v_max_num_f32_e32 v43, s65, v43
    dd 0x10b63642    ; 03970: v_mul_f32_e32 v91, s66, v27
    dd 0x7eb64b5b    ; 03974: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03978: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 0397c: v_rcp_f32_e32 v91, v91
    dd 0x1036b71b    ; 03980: v_mul_f32_e32 v27, v27, v91
    dd 0x1036571b    ; 03984: v_mul_f32_e32 v27, v27, v43
    dd 0x1036b51b    ; 03988: v_mul_f32_e32 v27, v27, v90
    dd 0x32b63690    ; 0398c: v_lshrrev_b32_e32 v91, 16, v27
    dd 0x36b6b681    ; 03990: v_and_b32_e32 v91, 1, v91
    dd 0x4a363643    ; 03994: v_add_nc_u32_e32 v27, s67, v27
    dd 0x4a36375b    ; 03998: v_add_nc_u32_e32 v27, v91, v27
    dd 0x36363644    ; 0399c: v_and_b32_e32 v27, s68, v27
    dd 0x36b62645    ; 039a0: v_and_b32_e32 v91, s69, v19
    dd 0x36b83645    ; 039a4: v_and_b32_e32 v92, s69, v27
    dd 0x2cb6b95b    ; 039a8: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 039ac: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 039b4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 039bc: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 039c4: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 039cc: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 039d0: v_mul_f32_e32 v93, s71, v93
    dd 0x3286ba97    ; 039d4: v_lshrrev_b32_e32 v67, 23, v93
    dd 0x36baba48    ; 039d8: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 039dc: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8681    ; 039e0: v_add_nc_u32_e32 v93, 1, v67
    dd 0x0286bb43    ; 039e4: v_cndmask_b32_e32 v67, v67, v93, vcc_lo
    dd 0x7eba0281    ; 039e8: v_mov_b32_e32 v93, 1
    dd 0x7c928681    ; 039ec: v_cmp_lt_u32_e32 vcc_lo, 1, v67
    dd 0x0286875d    ; 039f0: v_cndmask_b32_e32 v67, v93, v67, vcc_lo
    dd 0x7eba0249    ; 039f4: v_mov_b32_e32 v93, s73
    dd 0x7c928649    ; 039f8: v_cmp_lt_u32_e32 vcc_lo, s73, v67
    dd 0x0286bb43    ; 039fc: v_cndmask_b32_e32 v67, v67, v93, vcc_lo
    dd 0x4cb88649    ; 03a00: v_sub_nc_u32_e32 v92, s73, v67
    dd 0x30b8b897    ; 03a04: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba275c    ; 03a08: v_mul_f32_e32 v93, v92, v19
    dd 0x2ababa4a    ; 03a0c: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03a10: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03a14: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03a1c: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03a24: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690033, 0x0202bd5d    ; 03a2c: v_cvt_pk_fp8_f32 v51.l, v93, v94
    dd 0xd7694033, 0x0202c15f    ; 03a34: v_cvt_pk_fp8_f32 v51.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba375c    ; 03a3c: v_mul_f32_e32 v93, v92, v27
    dd 0x2ababa4a    ; 03a40: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03a44: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03a48: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03a50: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03a58: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003b, 0x0202bd5d    ; 03a60: v_cvt_pk_fp8_f32 v59.l, v93, v94
    dd 0xd769403b, 0x0202c15f    ; 03a68: v_cvt_pk_fp8_f32 v59.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c481    ; 03a70: v_add_nc_u32_e32 v97, 1, v98
    dd 0xd72c004b, 0x00003b61    ; 03a74: v_mul_lo_u32 v75, v97, s29
    dd 0x4a96034b    ; 03a7c: v_add_nc_u32_e32 v75, v75, v1
    dd 0xd72c0053, 0x00003d61    ; 03a80: v_mul_lo_u32 v83, v97, s30
    dd 0xbf0a3b82    ; 03a88: s_cmp_lt_u32 2, s59
    dd 0xbfa10244    ; 03a8c: s_cbranch_scc0 580
    dd 0xd760004c, 0x02010508    ; 03a90: v_readlane_b32 s76, v8, 2
    dd 0xd760004d, 0x02011508    ; 03a98: v_readlane_b32 s77, v8, 10
    dd 0x7eb6024d    ; 03aa0: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 03aa4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 03aa8: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a282840    ; 03aac: v_min_num_f32_e32 v20, s64, v20
    dd 0x2a484840    ; 03ab0: v_min_num_f32_e32 v36, s64, v36
    dd 0x2c484841    ; 03ab4: v_max_num_f32_e32 v36, s65, v36
    dd 0x10b62842    ; 03ab8: v_mul_f32_e32 v91, s66, v20
    dd 0x7eb64b5b    ; 03abc: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03ac0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03ac4: v_rcp_f32_e32 v91, v91
    dd 0x1028b714    ; 03ac8: v_mul_f32_e32 v20, v20, v91
    dd 0x10284914    ; 03acc: v_mul_f32_e32 v20, v20, v36
    dd 0x1028b514    ; 03ad0: v_mul_f32_e32 v20, v20, v90
    dd 0x32b62890    ; 03ad4: v_lshrrev_b32_e32 v91, 16, v20
    dd 0x36b6b681    ; 03ad8: v_and_b32_e32 v91, 1, v91
    dd 0x4a282843    ; 03adc: v_add_nc_u32_e32 v20, s67, v20
    dd 0x4a28295b    ; 03ae0: v_add_nc_u32_e32 v20, v91, v20
    dd 0x36282844    ; 03ae4: v_and_b32_e32 v20, s68, v20
    dd 0x2a383840    ; 03ae8: v_min_num_f32_e32 v28, s64, v28
    dd 0x2a585840    ; 03aec: v_min_num_f32_e32 v44, s64, v44
    dd 0x2c585841    ; 03af0: v_max_num_f32_e32 v44, s65, v44
    dd 0x10b63842    ; 03af4: v_mul_f32_e32 v91, s66, v28
    dd 0x7eb64b5b    ; 03af8: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03afc: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03b00: v_rcp_f32_e32 v91, v91
    dd 0x1038b71c    ; 03b04: v_mul_f32_e32 v28, v28, v91
    dd 0x1038591c    ; 03b08: v_mul_f32_e32 v28, v28, v44
    dd 0x1038b51c    ; 03b0c: v_mul_f32_e32 v28, v28, v90
    dd 0x32b63890    ; 03b10: v_lshrrev_b32_e32 v91, 16, v28
    dd 0x36b6b681    ; 03b14: v_and_b32_e32 v91, 1, v91
    dd 0x4a383843    ; 03b18: v_add_nc_u32_e32 v28, s67, v28
    dd 0x4a38395b    ; 03b1c: v_add_nc_u32_e32 v28, v91, v28
    dd 0x36383844    ; 03b20: v_and_b32_e32 v28, s68, v28
    dd 0x36b62845    ; 03b24: v_and_b32_e32 v91, s69, v20
    dd 0x36b83845    ; 03b28: v_and_b32_e32 v92, s69, v28
    dd 0x2cb6b95b    ; 03b2c: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 03b30: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 03b38: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 03b40: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 03b48: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 03b50: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 03b54: v_mul_f32_e32 v93, s71, v93
    dd 0x3288ba97    ; 03b58: v_lshrrev_b32_e32 v68, 23, v93
    dd 0x36baba48    ; 03b5c: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 03b60: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8881    ; 03b64: v_add_nc_u32_e32 v93, 1, v68
    dd 0x0288bb44    ; 03b68: v_cndmask_b32_e32 v68, v68, v93, vcc_lo
    dd 0x7eba0281    ; 03b6c: v_mov_b32_e32 v93, 1
    dd 0x7c928881    ; 03b70: v_cmp_lt_u32_e32 vcc_lo, 1, v68
    dd 0x0288895d    ; 03b74: v_cndmask_b32_e32 v68, v93, v68, vcc_lo
    dd 0x7eba0249    ; 03b78: v_mov_b32_e32 v93, s73
    dd 0x7c928849    ; 03b7c: v_cmp_lt_u32_e32 vcc_lo, s73, v68
    dd 0x0288bb44    ; 03b80: v_cndmask_b32_e32 v68, v68, v93, vcc_lo
    dd 0x4cb88849    ; 03b84: v_sub_nc_u32_e32 v92, s73, v68
    dd 0x30b8b897    ; 03b88: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba295c    ; 03b8c: v_mul_f32_e32 v93, v92, v20
    dd 0x2ababa4a    ; 03b90: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03b94: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03b98: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03ba0: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03ba8: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690034, 0x0202bd5d    ; 03bb0: v_cvt_pk_fp8_f32 v52.l, v93, v94
    dd 0xd7694034, 0x0202c15f    ; 03bb8: v_cvt_pk_fp8_f32 v52.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba395c    ; 03bc0: v_mul_f32_e32 v93, v92, v28
    dd 0x2ababa4a    ; 03bc4: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03bc8: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03bcc: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03bd4: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03bdc: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003c, 0x0202bd5d    ; 03be4: v_cvt_pk_fp8_f32 v60.l, v93, v94
    dd 0xd769403c, 0x0202c15f    ; 03bec: v_cvt_pk_fp8_f32 v60.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c482    ; 03bf4: v_add_nc_u32_e32 v97, 2, v98
    dd 0xd72c004c, 0x00003b61    ; 03bf8: v_mul_lo_u32 v76, v97, s29
    dd 0x4a98034c    ; 03c00: v_add_nc_u32_e32 v76, v76, v1
    dd 0xd72c0054, 0x00003d61    ; 03c04: v_mul_lo_u32 v84, v97, s30
    dd 0xbf0a3b83    ; 03c0c: s_cmp_lt_u32 3, s59
    dd 0xbfa101e3    ; 03c10: s_cbranch_scc0 483
    dd 0xd760004c, 0x02010708    ; 03c14: v_readlane_b32 s76, v8, 3
    dd 0xd760004d, 0x02011708    ; 03c1c: v_readlane_b32 s77, v8, 11
    dd 0x7eb6024d    ; 03c24: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 03c28: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 03c2c: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2a2a40    ; 03c30: v_min_num_f32_e32 v21, s64, v21
    dd 0x2a4a4a40    ; 03c34: v_min_num_f32_e32 v37, s64, v37
    dd 0x2c4a4a41    ; 03c38: v_max_num_f32_e32 v37, s65, v37
    dd 0x10b62a42    ; 03c3c: v_mul_f32_e32 v91, s66, v21
    dd 0x7eb64b5b    ; 03c40: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03c44: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03c48: v_rcp_f32_e32 v91, v91
    dd 0x102ab715    ; 03c4c: v_mul_f32_e32 v21, v21, v91
    dd 0x102a4b15    ; 03c50: v_mul_f32_e32 v21, v21, v37
    dd 0x102ab515    ; 03c54: v_mul_f32_e32 v21, v21, v90
    dd 0x32b62a90    ; 03c58: v_lshrrev_b32_e32 v91, 16, v21
    dd 0x36b6b681    ; 03c5c: v_and_b32_e32 v91, 1, v91
    dd 0x4a2a2a43    ; 03c60: v_add_nc_u32_e32 v21, s67, v21
    dd 0x4a2a2b5b    ; 03c64: v_add_nc_u32_e32 v21, v91, v21
    dd 0x362a2a44    ; 03c68: v_and_b32_e32 v21, s68, v21
    dd 0x2a3a3a40    ; 03c6c: v_min_num_f32_e32 v29, s64, v29
    dd 0x2a5a5a40    ; 03c70: v_min_num_f32_e32 v45, s64, v45
    dd 0x2c5a5a41    ; 03c74: v_max_num_f32_e32 v45, s65, v45
    dd 0x10b63a42    ; 03c78: v_mul_f32_e32 v91, s66, v29
    dd 0x7eb64b5b    ; 03c7c: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03c80: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03c84: v_rcp_f32_e32 v91, v91
    dd 0x103ab71d    ; 03c88: v_mul_f32_e32 v29, v29, v91
    dd 0x103a5b1d    ; 03c8c: v_mul_f32_e32 v29, v29, v45
    dd 0x103ab51d    ; 03c90: v_mul_f32_e32 v29, v29, v90
    dd 0x32b63a90    ; 03c94: v_lshrrev_b32_e32 v91, 16, v29
    dd 0x36b6b681    ; 03c98: v_and_b32_e32 v91, 1, v91
    dd 0x4a3a3a43    ; 03c9c: v_add_nc_u32_e32 v29, s67, v29
    dd 0x4a3a3b5b    ; 03ca0: v_add_nc_u32_e32 v29, v91, v29
    dd 0x363a3a44    ; 03ca4: v_and_b32_e32 v29, s68, v29
    dd 0x36b62a45    ; 03ca8: v_and_b32_e32 v91, s69, v21
    dd 0x36b83a45    ; 03cac: v_and_b32_e32 v92, s69, v29
    dd 0x2cb6b95b    ; 03cb0: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 03cb4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 03cbc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 03cc4: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 03ccc: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 03cd4: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 03cd8: v_mul_f32_e32 v93, s71, v93
    dd 0x328aba97    ; 03cdc: v_lshrrev_b32_e32 v69, 23, v93
    dd 0x36baba48    ; 03ce0: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 03ce4: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8a81    ; 03ce8: v_add_nc_u32_e32 v93, 1, v69
    dd 0x028abb45    ; 03cec: v_cndmask_b32_e32 v69, v69, v93, vcc_lo
    dd 0x7eba0281    ; 03cf0: v_mov_b32_e32 v93, 1
    dd 0x7c928a81    ; 03cf4: v_cmp_lt_u32_e32 vcc_lo, 1, v69
    dd 0x028a8b5d    ; 03cf8: v_cndmask_b32_e32 v69, v93, v69, vcc_lo
    dd 0x7eba0249    ; 03cfc: v_mov_b32_e32 v93, s73
    dd 0x7c928a49    ; 03d00: v_cmp_lt_u32_e32 vcc_lo, s73, v69
    dd 0x028abb45    ; 03d04: v_cndmask_b32_e32 v69, v69, v93, vcc_lo
    dd 0x4cb88a49    ; 03d08: v_sub_nc_u32_e32 v92, s73, v69
    dd 0x30b8b897    ; 03d0c: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2b5c    ; 03d10: v_mul_f32_e32 v93, v92, v21
    dd 0x2ababa4a    ; 03d14: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03d18: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03d1c: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03d24: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03d2c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690035, 0x0202bd5d    ; 03d34: v_cvt_pk_fp8_f32 v53.l, v93, v94
    dd 0xd7694035, 0x0202c15f    ; 03d3c: v_cvt_pk_fp8_f32 v53.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3b5c    ; 03d44: v_mul_f32_e32 v93, v92, v29
    dd 0x2ababa4a    ; 03d48: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03d4c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03d50: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03d58: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03d60: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003d, 0x0202bd5d    ; 03d68: v_cvt_pk_fp8_f32 v61.l, v93, v94
    dd 0xd769403d, 0x0202c15f    ; 03d70: v_cvt_pk_fp8_f32 v61.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c483    ; 03d78: v_add_nc_u32_e32 v97, 3, v98
    dd 0xd72c004d, 0x00003b61    ; 03d7c: v_mul_lo_u32 v77, v97, s29
    dd 0x4a9a034d    ; 03d84: v_add_nc_u32_e32 v77, v77, v1
    dd 0xd72c0055, 0x00003d61    ; 03d88: v_mul_lo_u32 v85, v97, s30
    dd 0xbf0a3b84    ; 03d90: s_cmp_lt_u32 4, s59
    dd 0xbfa10182    ; 03d94: s_cbranch_scc0 386
    dd 0xd760004c, 0x02010908    ; 03d98: v_readlane_b32 s76, v8, 4
    dd 0xd760004d, 0x02011908    ; 03da0: v_readlane_b32 s77, v8, 12
    dd 0x7eb6024d    ; 03da8: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 03dac: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 03db0: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2c2c40    ; 03db4: v_min_num_f32_e32 v22, s64, v22
    dd 0x2a4c4c40    ; 03db8: v_min_num_f32_e32 v38, s64, v38
    dd 0x2c4c4c41    ; 03dbc: v_max_num_f32_e32 v38, s65, v38
    dd 0x10b62c42    ; 03dc0: v_mul_f32_e32 v91, s66, v22
    dd 0x7eb64b5b    ; 03dc4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03dc8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03dcc: v_rcp_f32_e32 v91, v91
    dd 0x102cb716    ; 03dd0: v_mul_f32_e32 v22, v22, v91
    dd 0x102c4d16    ; 03dd4: v_mul_f32_e32 v22, v22, v38
    dd 0x102cb516    ; 03dd8: v_mul_f32_e32 v22, v22, v90
    dd 0x32b62c90    ; 03ddc: v_lshrrev_b32_e32 v91, 16, v22
    dd 0x36b6b681    ; 03de0: v_and_b32_e32 v91, 1, v91
    dd 0x4a2c2c43    ; 03de4: v_add_nc_u32_e32 v22, s67, v22
    dd 0x4a2c2d5b    ; 03de8: v_add_nc_u32_e32 v22, v91, v22
    dd 0x362c2c44    ; 03dec: v_and_b32_e32 v22, s68, v22
    dd 0x2a3c3c40    ; 03df0: v_min_num_f32_e32 v30, s64, v30
    dd 0x2a5c5c40    ; 03df4: v_min_num_f32_e32 v46, s64, v46
    dd 0x2c5c5c41    ; 03df8: v_max_num_f32_e32 v46, s65, v46
    dd 0x10b63c42    ; 03dfc: v_mul_f32_e32 v91, s66, v30
    dd 0x7eb64b5b    ; 03e00: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03e04: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03e08: v_rcp_f32_e32 v91, v91
    dd 0x103cb71e    ; 03e0c: v_mul_f32_e32 v30, v30, v91
    dd 0x103c5d1e    ; 03e10: v_mul_f32_e32 v30, v30, v46
    dd 0x103cb51e    ; 03e14: v_mul_f32_e32 v30, v30, v90
    dd 0x32b63c90    ; 03e18: v_lshrrev_b32_e32 v91, 16, v30
    dd 0x36b6b681    ; 03e1c: v_and_b32_e32 v91, 1, v91
    dd 0x4a3c3c43    ; 03e20: v_add_nc_u32_e32 v30, s67, v30
    dd 0x4a3c3d5b    ; 03e24: v_add_nc_u32_e32 v30, v91, v30
    dd 0x363c3c44    ; 03e28: v_and_b32_e32 v30, s68, v30
    dd 0x36b62c45    ; 03e2c: v_and_b32_e32 v91, s69, v22
    dd 0x36b83c45    ; 03e30: v_and_b32_e32 v92, s69, v30
    dd 0x2cb6b95b    ; 03e34: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 03e38: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 03e40: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 03e48: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 03e50: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 03e58: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 03e5c: v_mul_f32_e32 v93, s71, v93
    dd 0x328cba97    ; 03e60: v_lshrrev_b32_e32 v70, 23, v93
    dd 0x36baba48    ; 03e64: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 03e68: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8c81    ; 03e6c: v_add_nc_u32_e32 v93, 1, v70
    dd 0x028cbb46    ; 03e70: v_cndmask_b32_e32 v70, v70, v93, vcc_lo
    dd 0x7eba0281    ; 03e74: v_mov_b32_e32 v93, 1
    dd 0x7c928c81    ; 03e78: v_cmp_lt_u32_e32 vcc_lo, 1, v70
    dd 0x028c8d5d    ; 03e7c: v_cndmask_b32_e32 v70, v93, v70, vcc_lo
    dd 0x7eba0249    ; 03e80: v_mov_b32_e32 v93, s73
    dd 0x7c928c49    ; 03e84: v_cmp_lt_u32_e32 vcc_lo, s73, v70
    dd 0x028cbb46    ; 03e88: v_cndmask_b32_e32 v70, v70, v93, vcc_lo
    dd 0x4cb88c49    ; 03e8c: v_sub_nc_u32_e32 v92, s73, v70
    dd 0x30b8b897    ; 03e90: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2d5c    ; 03e94: v_mul_f32_e32 v93, v92, v22
    dd 0x2ababa4a    ; 03e98: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03e9c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03ea0: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03ea8: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03eb0: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690036, 0x0202bd5d    ; 03eb8: v_cvt_pk_fp8_f32 v54.l, v93, v94
    dd 0xd7694036, 0x0202c15f    ; 03ec0: v_cvt_pk_fp8_f32 v54.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3d5c    ; 03ec8: v_mul_f32_e32 v93, v92, v30
    dd 0x2ababa4a    ; 03ecc: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 03ed0: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 03ed4: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 03edc: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 03ee4: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003e, 0x0202bd5d    ; 03eec: v_cvt_pk_fp8_f32 v62.l, v93, v94
    dd 0xd769403e, 0x0202c15f    ; 03ef4: v_cvt_pk_fp8_f32 v62.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c484    ; 03efc: v_add_nc_u32_e32 v97, 4, v98
    dd 0xd72c004e, 0x00003b61    ; 03f00: v_mul_lo_u32 v78, v97, s29
    dd 0x4a9c034e    ; 03f08: v_add_nc_u32_e32 v78, v78, v1
    dd 0xd72c0056, 0x00003d61    ; 03f0c: v_mul_lo_u32 v86, v97, s30
    dd 0xbf0a3b85    ; 03f14: s_cmp_lt_u32 5, s59
    dd 0xbfa10121    ; 03f18: s_cbranch_scc0 289
    dd 0xd760004c, 0x02010b08    ; 03f1c: v_readlane_b32 s76, v8, 5
    dd 0xd760004d, 0x02011b08    ; 03f24: v_readlane_b32 s77, v8, 13
    dd 0x7eb6024d    ; 03f2c: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 03f30: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 03f34: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2e2e40    ; 03f38: v_min_num_f32_e32 v23, s64, v23
    dd 0x2a4e4e40    ; 03f3c: v_min_num_f32_e32 v39, s64, v39
    dd 0x2c4e4e41    ; 03f40: v_max_num_f32_e32 v39, s65, v39
    dd 0x10b62e42    ; 03f44: v_mul_f32_e32 v91, s66, v23
    dd 0x7eb64b5b    ; 03f48: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03f4c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03f50: v_rcp_f32_e32 v91, v91
    dd 0x102eb717    ; 03f54: v_mul_f32_e32 v23, v23, v91
    dd 0x102e4f17    ; 03f58: v_mul_f32_e32 v23, v23, v39
    dd 0x102eb517    ; 03f5c: v_mul_f32_e32 v23, v23, v90
    dd 0x32b62e90    ; 03f60: v_lshrrev_b32_e32 v91, 16, v23
    dd 0x36b6b681    ; 03f64: v_and_b32_e32 v91, 1, v91
    dd 0x4a2e2e43    ; 03f68: v_add_nc_u32_e32 v23, s67, v23
    dd 0x4a2e2f5b    ; 03f6c: v_add_nc_u32_e32 v23, v91, v23
    dd 0x362e2e44    ; 03f70: v_and_b32_e32 v23, s68, v23
    dd 0x2a3e3e40    ; 03f74: v_min_num_f32_e32 v31, s64, v31
    dd 0x2a5e5e40    ; 03f78: v_min_num_f32_e32 v47, s64, v47
    dd 0x2c5e5e41    ; 03f7c: v_max_num_f32_e32 v47, s65, v47
    dd 0x10b63e42    ; 03f80: v_mul_f32_e32 v91, s66, v31
    dd 0x7eb64b5b    ; 03f84: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 03f88: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 03f8c: v_rcp_f32_e32 v91, v91
    dd 0x103eb71f    ; 03f90: v_mul_f32_e32 v31, v31, v91
    dd 0x103e5f1f    ; 03f94: v_mul_f32_e32 v31, v31, v47
    dd 0x103eb51f    ; 03f98: v_mul_f32_e32 v31, v31, v90
    dd 0x32b63e90    ; 03f9c: v_lshrrev_b32_e32 v91, 16, v31
    dd 0x36b6b681    ; 03fa0: v_and_b32_e32 v91, 1, v91
    dd 0x4a3e3e43    ; 03fa4: v_add_nc_u32_e32 v31, s67, v31
    dd 0x4a3e3f5b    ; 03fa8: v_add_nc_u32_e32 v31, v91, v31
    dd 0x363e3e44    ; 03fac: v_and_b32_e32 v31, s68, v31
    dd 0x36b62e45    ; 03fb0: v_and_b32_e32 v91, s69, v23
    dd 0x36b83e45    ; 03fb4: v_and_b32_e32 v92, s69, v31
    dd 0x2cb6b95b    ; 03fb8: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 03fbc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 03fc4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 03fcc: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 03fd4: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 03fdc: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 03fe0: v_mul_f32_e32 v93, s71, v93
    dd 0x328eba97    ; 03fe4: v_lshrrev_b32_e32 v71, 23, v93
    dd 0x36baba48    ; 03fe8: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 03fec: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8e81    ; 03ff0: v_add_nc_u32_e32 v93, 1, v71
    dd 0x028ebb47    ; 03ff4: v_cndmask_b32_e32 v71, v71, v93, vcc_lo
    dd 0x7eba0281    ; 03ff8: v_mov_b32_e32 v93, 1
    dd 0x7c928e81    ; 03ffc: v_cmp_lt_u32_e32 vcc_lo, 1, v71
    dd 0x028e8f5d    ; 04000: v_cndmask_b32_e32 v71, v93, v71, vcc_lo
    dd 0x7eba0249    ; 04004: v_mov_b32_e32 v93, s73
    dd 0x7c928e49    ; 04008: v_cmp_lt_u32_e32 vcc_lo, s73, v71
    dd 0x028ebb47    ; 0400c: v_cndmask_b32_e32 v71, v71, v93, vcc_lo
    dd 0x4cb88e49    ; 04010: v_sub_nc_u32_e32 v92, s73, v71
    dd 0x30b8b897    ; 04014: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2f5c    ; 04018: v_mul_f32_e32 v93, v92, v23
    dd 0x2ababa4a    ; 0401c: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 04020: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 04024: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 0402c: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 04034: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690037, 0x0202bd5d    ; 0403c: v_cvt_pk_fp8_f32 v55.l, v93, v94
    dd 0xd7694037, 0x0202c15f    ; 04044: v_cvt_pk_fp8_f32 v55.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3f5c    ; 0404c: v_mul_f32_e32 v93, v92, v31
    dd 0x2ababa4a    ; 04050: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 04054: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 04058: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 04060: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 04068: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003f, 0x0202bd5d    ; 04070: v_cvt_pk_fp8_f32 v63.l, v93, v94
    dd 0xd769403f, 0x0202c15f    ; 04078: v_cvt_pk_fp8_f32 v63.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c485    ; 04080: v_add_nc_u32_e32 v97, 5, v98
    dd 0xd72c004f, 0x00003b61    ; 04084: v_mul_lo_u32 v79, v97, s29
    dd 0x4a9e034f    ; 0408c: v_add_nc_u32_e32 v79, v79, v1
    dd 0xd72c0057, 0x00003d61    ; 04090: v_mul_lo_u32 v87, v97, s30
    dd 0xbf0a3b86    ; 04098: s_cmp_lt_u32 6, s59
    dd 0xbfa100c0    ; 0409c: s_cbranch_scc0 192
    dd 0xd760004c, 0x02010d08    ; 040a0: v_readlane_b32 s76, v8, 6
    dd 0xd760004d, 0x02011d08    ; 040a8: v_readlane_b32 s77, v8, 14
    dd 0x7eb6024d    ; 040b0: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 040b4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 040b8: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a303040    ; 040bc: v_min_num_f32_e32 v24, s64, v24
    dd 0x2a505040    ; 040c0: v_min_num_f32_e32 v40, s64, v40
    dd 0x2c505041    ; 040c4: v_max_num_f32_e32 v40, s65, v40
    dd 0x10b63042    ; 040c8: v_mul_f32_e32 v91, s66, v24
    dd 0x7eb64b5b    ; 040cc: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 040d0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 040d4: v_rcp_f32_e32 v91, v91
    dd 0x1030b718    ; 040d8: v_mul_f32_e32 v24, v24, v91
    dd 0x10305118    ; 040dc: v_mul_f32_e32 v24, v24, v40
    dd 0x1030b518    ; 040e0: v_mul_f32_e32 v24, v24, v90
    dd 0x32b63090    ; 040e4: v_lshrrev_b32_e32 v91, 16, v24
    dd 0x36b6b681    ; 040e8: v_and_b32_e32 v91, 1, v91
    dd 0x4a303043    ; 040ec: v_add_nc_u32_e32 v24, s67, v24
    dd 0x4a30315b    ; 040f0: v_add_nc_u32_e32 v24, v91, v24
    dd 0x36303044    ; 040f4: v_and_b32_e32 v24, s68, v24
    dd 0x2a404040    ; 040f8: v_min_num_f32_e32 v32, s64, v32
    dd 0x2a606040    ; 040fc: v_min_num_f32_e32 v48, s64, v48
    dd 0x2c606041    ; 04100: v_max_num_f32_e32 v48, s65, v48
    dd 0x10b64042    ; 04104: v_mul_f32_e32 v91, s66, v32
    dd 0x7eb64b5b    ; 04108: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0410c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 04110: v_rcp_f32_e32 v91, v91
    dd 0x1040b720    ; 04114: v_mul_f32_e32 v32, v32, v91
    dd 0x10406120    ; 04118: v_mul_f32_e32 v32, v32, v48
    dd 0x1040b520    ; 0411c: v_mul_f32_e32 v32, v32, v90
    dd 0x32b64090    ; 04120: v_lshrrev_b32_e32 v91, 16, v32
    dd 0x36b6b681    ; 04124: v_and_b32_e32 v91, 1, v91
    dd 0x4a404043    ; 04128: v_add_nc_u32_e32 v32, s67, v32
    dd 0x4a40415b    ; 0412c: v_add_nc_u32_e32 v32, v91, v32
    dd 0x36404044    ; 04130: v_and_b32_e32 v32, s68, v32
    dd 0x36b63045    ; 04134: v_and_b32_e32 v91, s69, v24
    dd 0x36b84045    ; 04138: v_and_b32_e32 v92, s69, v32
    dd 0x2cb6b95b    ; 0413c: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 04140: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 04148: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 04150: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 04158: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 04160: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 04164: v_mul_f32_e32 v93, s71, v93
    dd 0x3290ba97    ; 04168: v_lshrrev_b32_e32 v72, 23, v93
    dd 0x36baba48    ; 0416c: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 04170: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba9081    ; 04174: v_add_nc_u32_e32 v93, 1, v72
    dd 0x0290bb48    ; 04178: v_cndmask_b32_e32 v72, v72, v93, vcc_lo
    dd 0x7eba0281    ; 0417c: v_mov_b32_e32 v93, 1
    dd 0x7c929081    ; 04180: v_cmp_lt_u32_e32 vcc_lo, 1, v72
    dd 0x0290915d    ; 04184: v_cndmask_b32_e32 v72, v93, v72, vcc_lo
    dd 0x7eba0249    ; 04188: v_mov_b32_e32 v93, s73
    dd 0x7c929049    ; 0418c: v_cmp_lt_u32_e32 vcc_lo, s73, v72
    dd 0x0290bb48    ; 04190: v_cndmask_b32_e32 v72, v72, v93, vcc_lo
    dd 0x4cb89049    ; 04194: v_sub_nc_u32_e32 v92, s73, v72
    dd 0x30b8b897    ; 04198: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba315c    ; 0419c: v_mul_f32_e32 v93, v92, v24
    dd 0x2ababa4a    ; 041a0: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 041a4: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 041a8: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 041b0: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 041b8: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690038, 0x0202bd5d    ; 041c0: v_cvt_pk_fp8_f32 v56.l, v93, v94
    dd 0xd7694038, 0x0202c15f    ; 041c8: v_cvt_pk_fp8_f32 v56.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba415c    ; 041d0: v_mul_f32_e32 v93, v92, v32
    dd 0x2ababa4a    ; 041d4: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 041d8: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 041dc: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 041e4: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 041ec: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690040, 0x0202bd5d    ; 041f4: v_cvt_pk_fp8_f32 v64.l, v93, v94
    dd 0xd7694040, 0x0202c15f    ; 041fc: v_cvt_pk_fp8_f32 v64.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c486    ; 04204: v_add_nc_u32_e32 v97, 6, v98
    dd 0xd72c0050, 0x00003b61    ; 04208: v_mul_lo_u32 v80, v97, s29
    dd 0x4aa00350    ; 04210: v_add_nc_u32_e32 v80, v80, v1
    dd 0xd72c0058, 0x00003d61    ; 04214: v_mul_lo_u32 v88, v97, s30
    dd 0xbf0a3b87    ; 0421c: s_cmp_lt_u32 7, s59
    dd 0xbfa1005f    ; 04220: s_cbranch_scc0 95
    dd 0xd760004c, 0x02010f08    ; 04224: v_readlane_b32 s76, v8, 7
    dd 0xd760004d, 0x02011f08    ; 0422c: v_readlane_b32 s77, v8, 15
    dd 0x7eb6024d    ; 04234: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 04238: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 0423c: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a323240    ; 04240: v_min_num_f32_e32 v25, s64, v25
    dd 0x2a525240    ; 04244: v_min_num_f32_e32 v41, s64, v41
    dd 0x2c525241    ; 04248: v_max_num_f32_e32 v41, s65, v41
    dd 0x10b63242    ; 0424c: v_mul_f32_e32 v91, s66, v25
    dd 0x7eb64b5b    ; 04250: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 04254: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 04258: v_rcp_f32_e32 v91, v91
    dd 0x1032b719    ; 0425c: v_mul_f32_e32 v25, v25, v91
    dd 0x10325319    ; 04260: v_mul_f32_e32 v25, v25, v41
    dd 0x1032b519    ; 04264: v_mul_f32_e32 v25, v25, v90
    dd 0x32b63290    ; 04268: v_lshrrev_b32_e32 v91, 16, v25
    dd 0x36b6b681    ; 0426c: v_and_b32_e32 v91, 1, v91
    dd 0x4a323243    ; 04270: v_add_nc_u32_e32 v25, s67, v25
    dd 0x4a32335b    ; 04274: v_add_nc_u32_e32 v25, v91, v25
    dd 0x36323244    ; 04278: v_and_b32_e32 v25, s68, v25
    dd 0x2a424240    ; 0427c: v_min_num_f32_e32 v33, s64, v33
    dd 0x2a626240    ; 04280: v_min_num_f32_e32 v49, s64, v49
    dd 0x2c626241    ; 04284: v_max_num_f32_e32 v49, s65, v49
    dd 0x10b64242    ; 04288: v_mul_f32_e32 v91, s66, v33
    dd 0x7eb64b5b    ; 0428c: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 04290: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 04294: v_rcp_f32_e32 v91, v91
    dd 0x1042b721    ; 04298: v_mul_f32_e32 v33, v33, v91
    dd 0x10426321    ; 0429c: v_mul_f32_e32 v33, v33, v49
    dd 0x1042b521    ; 042a0: v_mul_f32_e32 v33, v33, v90
    dd 0x32b64290    ; 042a4: v_lshrrev_b32_e32 v91, 16, v33
    dd 0x36b6b681    ; 042a8: v_and_b32_e32 v91, 1, v91
    dd 0x4a424243    ; 042ac: v_add_nc_u32_e32 v33, s67, v33
    dd 0x4a42435b    ; 042b0: v_add_nc_u32_e32 v33, v91, v33
    dd 0x36424244    ; 042b4: v_and_b32_e32 v33, s68, v33
    dd 0x36b63245    ; 042b8: v_and_b32_e32 v91, s69, v25
    dd 0x36b84245    ; 042bc: v_and_b32_e32 v92, s69, v33
    dd 0x2cb6b95b    ; 042c0: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 042c4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 042cc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 042d4: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 042dc: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 042e4: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 042e8: v_mul_f32_e32 v93, s71, v93
    dd 0x3292ba97    ; 042ec: v_lshrrev_b32_e32 v73, 23, v93
    dd 0x36baba48    ; 042f0: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 042f4: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba9281    ; 042f8: v_add_nc_u32_e32 v93, 1, v73
    dd 0x0292bb49    ; 042fc: v_cndmask_b32_e32 v73, v73, v93, vcc_lo
    dd 0x7eba0281    ; 04300: v_mov_b32_e32 v93, 1
    dd 0x7c929281    ; 04304: v_cmp_lt_u32_e32 vcc_lo, 1, v73
    dd 0x0292935d    ; 04308: v_cndmask_b32_e32 v73, v93, v73, vcc_lo
    dd 0x7eba0249    ; 0430c: v_mov_b32_e32 v93, s73
    dd 0x7c929249    ; 04310: v_cmp_lt_u32_e32 vcc_lo, s73, v73
    dd 0x0292bb49    ; 04314: v_cndmask_b32_e32 v73, v73, v93, vcc_lo
    dd 0x4cb89249    ; 04318: v_sub_nc_u32_e32 v92, s73, v73
    dd 0x30b8b897    ; 0431c: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba335c    ; 04320: v_mul_f32_e32 v93, v92, v25
    dd 0x2ababa4a    ; 04324: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 04328: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 0432c: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 04334: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 0433c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690039, 0x0202bd5d    ; 04344: v_cvt_pk_fp8_f32 v57.l, v93, v94
    dd 0xd7694039, 0x0202c15f    ; 0434c: v_cvt_pk_fp8_f32 v57.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba435c    ; 04354: v_mul_f32_e32 v93, v92, v33
    dd 0x2ababa4a    ; 04358: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 0435c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 04360: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 04368: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 04370: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690041, 0x0202bd5d    ; 04378: v_cvt_pk_fp8_f32 v65.l, v93, v94
    dd 0xd7694041, 0x0202c15f    ; 04380: v_cvt_pk_fp8_f32 v65.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c487    ; 04388: v_add_nc_u32_e32 v97, 7, v98
    dd 0xd72c0051, 0x00003b61    ; 0438c: v_mul_lo_u32 v81, v97, s29
    dd 0x4aa20351    ; 04394: v_add_nc_u32_e32 v81, v81, v1
    dd 0xd72c0059, 0x00003d61    ; 04398: v_mul_lo_u32 v89, v97, s30
    dd 0x8450843c    ; 043a0: s_lshl_b32 s80, s60, 4
    dd 0x964c1d50    ; 043a4: s_mul_i32 s76, s80, s29
    dd 0x96cd1d50    ; 043a8: s_mul_hi_u32 s77, s80, s29
    dd 0x964e1e50    ; 043ac: s_mul_i32 s78, s80, s30
    dd 0x96cf1e50    ; 043b0: s_mul_hi_u32 s79, s80, s30
    dd 0x8450852e    ; 043b4: s_lshl_b32 s80, s46, 5
    dd 0x804c504c    ; 043b8: s_add_co_u32 s76, s76, s80
    dd 0x824d804d    ; 043bc: s_add_co_ci_u32 s77, s77, 0
    dd 0x804c164c    ; 043c0: s_add_co_u32 s76, s76, s22
    dd 0x824d174d    ; 043c4: s_add_co_ci_u32 s77, s77, s23
    dd 0x804e2e4e    ; 043c8: s_add_co_u32 s78, s78, s46
    dd 0x824f804f    ; 043cc: s_add_co_ci_u32 s79, s79, 0
    dd 0x804e184e    ; 043d0: s_add_co_u32 s78, s78, s24
    dd 0x824f194f    ; 043d4: s_add_co_ci_u32 s79, s79, s25
    dd 0xbf0a883b    ; 043d8: s_cmp_lt_u32 s59, 8
    dd 0x9850883b    ; 043dc: s_cselect_b32 s80, s59, 8
    dd 0x80d1883b    ; 043e0: s_sub_co_u32 s81, s59, 8
    dd 0xbf0a883b    ; 043e4: s_cmp_lt_u32 s59, 8
    dd 0x98515180    ; 043e8: s_cselect_b32 s81, 0, s81
    dd 0xbf880f9f    ; 043ec: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0x11111111    ; 043f0: s_mov_b32 exec_lo, 0x11111111
    dd 0xbf0a5080    ; 043f8: s_cmp_lt_u32 0, s80
    dd 0xbfa10066    ; 043fc: s_cbranch_scc0 102
    dd 0xbf068051    ; 04400: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 04404: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04408: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 0440c: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x19000000, 0x0000004a    ; 04414: global_store_b32 v74, v50, s[76:77]
    dd 0xee06804c, 0x1d000000, 0x0000104a    ; 04420: global_store_b32 v74, v58, s[76:77] offset:16
    dd 0xbf0a5081    ; 0442c: s_cmp_lt_u32 1, s80
    dd 0xbfa10059    ; 04430: s_cbranch_scc0 89
    dd 0xbf068151    ; 04434: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 04438: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0443c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 04440: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x19800000, 0x0000004b    ; 04448: global_store_b32 v75, v51, s[76:77]
    dd 0xee06804c, 0x1d800000, 0x0000104b    ; 04454: global_store_b32 v75, v59, s[76:77] offset:16
    dd 0xbf0a5082    ; 04460: s_cmp_lt_u32 2, s80
    dd 0xbfa1004c    ; 04464: s_cbranch_scc0 76
    dd 0xbf068251    ; 04468: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 0446c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04470: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 04474: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1a000000, 0x0000004c    ; 0447c: global_store_b32 v76, v52, s[76:77]
    dd 0xee06804c, 0x1e000000, 0x0000104c    ; 04488: global_store_b32 v76, v60, s[76:77] offset:16
    dd 0xbf0a5083    ; 04494: s_cmp_lt_u32 3, s80
    dd 0xbfa1003f    ; 04498: s_cbranch_scc0 63
    dd 0xbf068351    ; 0449c: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 044a0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 044a4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 044a8: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1a800000, 0x0000004d    ; 044b0: global_store_b32 v77, v53, s[76:77]
    dd 0xee06804c, 0x1e800000, 0x0000104d    ; 044bc: global_store_b32 v77, v61, s[76:77] offset:16
    dd 0xbf0a5084    ; 044c8: s_cmp_lt_u32 4, s80
    dd 0xbfa10032    ; 044cc: s_cbranch_scc0 50
    dd 0xbf068451    ; 044d0: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 044d4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 044d8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 044dc: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1b000000, 0x0000004e    ; 044e4: global_store_b32 v78, v54, s[76:77]
    dd 0xee06804c, 0x1f000000, 0x0000104e    ; 044f0: global_store_b32 v78, v62, s[76:77] offset:16
    dd 0xbf0a5085    ; 044fc: s_cmp_lt_u32 5, s80
    dd 0xbfa10025    ; 04500: s_cbranch_scc0 37
    dd 0xbf068551    ; 04504: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 04508: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0450c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 04510: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1b800000, 0x0000004f    ; 04518: global_store_b32 v79, v55, s[76:77]
    dd 0xee06804c, 0x1f800000, 0x0000104f    ; 04524: global_store_b32 v79, v63, s[76:77] offset:16
    dd 0xbf0a5086    ; 04530: s_cmp_lt_u32 6, s80
    dd 0xbfa10018    ; 04534: s_cbranch_scc0 24
    dd 0xbf068651    ; 04538: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 0453c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04540: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 04544: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1c000000, 0x00000050    ; 0454c: global_store_b32 v80, v56, s[76:77]
    dd 0xee06804c, 0x20000000, 0x00001050    ; 04558: global_store_b32 v80, v64, s[76:77] offset:16
    dd 0xbf0a5087    ; 04564: s_cmp_lt_u32 7, s80
    dd 0xbfa1000b    ; 04568: s_cbranch_scc0 11
    dd 0xbf068751    ; 0456c: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 04570: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04574: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 04578: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1c800000, 0x00000051    ; 04580: global_store_b32 v81, v57, s[76:77]
    dd 0xee06804c, 0x20800000, 0x00001051    ; 0458c: global_store_b32 v81, v65, s[76:77] offset:16
    dd 0xbfc50000    ; 04598: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00010001    ; 0459c: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 045a4: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 045a8: s_cbranch_scc0 78
    dd 0xbf068051    ; 045ac: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 045b0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 045b4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 045b8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x21000000, 0x00000052    ; 045c0: global_store_b8 v82, v66, s[78:79]
    dd 0xbf0a5081    ; 045cc: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 045d0: s_cbranch_scc0 68
    dd 0xbf068151    ; 045d4: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 045d8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 045dc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 045e0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x21800000, 0x00000053    ; 045e8: global_store_b8 v83, v67, s[78:79]
    dd 0xbf0a5082    ; 045f4: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 045f8: s_cbranch_scc0 58
    dd 0xbf068251    ; 045fc: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 04600: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04604: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04608: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x22000000, 0x00000054    ; 04610: global_store_b8 v84, v68, s[78:79]
    dd 0xbf0a5083    ; 0461c: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 04620: s_cbranch_scc0 48
    dd 0xbf068351    ; 04624: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 04628: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0462c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04630: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x22800000, 0x00000055    ; 04638: global_store_b8 v85, v69, s[78:79]
    dd 0xbf0a5084    ; 04644: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 04648: s_cbranch_scc0 38
    dd 0xbf068451    ; 0464c: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 04650: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04654: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04658: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x23000000, 0x00000056    ; 04660: global_store_b8 v86, v70, s[78:79]
    dd 0xbf0a5085    ; 0466c: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 04670: s_cbranch_scc0 28
    dd 0xbf068551    ; 04674: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 04678: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0467c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04680: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x23800000, 0x00000057    ; 04688: global_store_b8 v87, v71, s[78:79]
    dd 0xbf0a5086    ; 04694: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 04698: s_cbranch_scc0 18
    dd 0xbf068651    ; 0469c: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 046a0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 046a4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 046a8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x24000000, 0x00000058    ; 046b0: global_store_b8 v88, v72, s[78:79]
    dd 0xbf0a5087    ; 046bc: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 046c0: s_cbranch_scc0 8
    dd 0xbf068751    ; 046c4: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 046c8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 046cc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 046d0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x24800000, 0x00000059    ; 046d8: global_store_b8 v89, v73, s[78:79]
    dd 0xbfc50000    ; 046e4: s_wait_xcnt 0x0
    dd 0xbf068039    ; 046e8: s_cmp_eq_u32 s57, 0
    dd 0xbfa200b2    ; 046ec: s_cbranch_scc1 178
    dd 0xbefe00ff, 0x00010001    ; 046f0: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 046f8: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 046fc: s_cbranch_scc0 78
    dd 0xbf068051    ; 04700: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 04704: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04708: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 0470c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000152    ; 04714: global_store_b16 v82, v101, s[78:79] offset:1
    dd 0xbf0a5081    ; 04720: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 04724: s_cbranch_scc0 68
    dd 0xbf068151    ; 04728: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 0472c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04730: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04734: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000153    ; 0473c: global_store_b16 v83, v101, s[78:79] offset:1
    dd 0xbf0a5082    ; 04748: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 0474c: s_cbranch_scc0 58
    dd 0xbf068251    ; 04750: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 04754: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04758: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 0475c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000154    ; 04764: global_store_b16 v84, v101, s[78:79] offset:1
    dd 0xbf0a5083    ; 04770: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 04774: s_cbranch_scc0 48
    dd 0xbf068351    ; 04778: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 0477c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04780: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04784: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000155    ; 0478c: global_store_b16 v85, v101, s[78:79] offset:1
    dd 0xbf0a5084    ; 04798: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 0479c: s_cbranch_scc0 38
    dd 0xbf068451    ; 047a0: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 047a4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 047a8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 047ac: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000156    ; 047b4: global_store_b16 v86, v101, s[78:79] offset:1
    dd 0xbf0a5085    ; 047c0: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 047c4: s_cbranch_scc0 28
    dd 0xbf068551    ; 047c8: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 047cc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 047d0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 047d4: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000157    ; 047dc: global_store_b16 v87, v101, s[78:79] offset:1
    dd 0xbf0a5086    ; 047e8: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 047ec: s_cbranch_scc0 18
    dd 0xbf068651    ; 047f0: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 047f4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 047f8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 047fc: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000158    ; 04804: global_store_b16 v88, v101, s[78:79] offset:1
    dd 0xbf0a5087    ; 04810: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 04814: s_cbranch_scc0 8
    dd 0xbf068751    ; 04818: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 0481c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04820: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 04824: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000159    ; 0482c: global_store_b16 v89, v101, s[78:79] offset:1
    dd 0xbfc50000    ; 04838: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 0483c: s_mov_b32 exec_lo, -1
    dd 0xbf88ff83    ; 04840: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4ccc0306    ; 04844: v_sub_nc_u32_e32 v102, v6, v1
    dd 0x4a94cd4a    ; 04848: v_add_nc_u32_e32 v74, v74, v102
    dd 0x4a96cd4b    ; 0484c: v_add_nc_u32_e32 v75, v75, v102
    dd 0x4a98cd4c    ; 04850: v_add_nc_u32_e32 v76, v76, v102
    dd 0x4a9acd4d    ; 04854: v_add_nc_u32_e32 v77, v77, v102
    dd 0x4a9ccd4e    ; 04858: v_add_nc_u32_e32 v78, v78, v102
    dd 0x4a9ecd4f    ; 0485c: v_add_nc_u32_e32 v79, v79, v102
    dd 0x4aa0cd50    ; 04860: v_add_nc_u32_e32 v80, v80, v102
    dd 0x4aa2cd51    ; 04864: v_add_nc_u32_e32 v81, v81, v102
    dd 0xbf880f9f    ; 04868: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0xffffffff    ; 0486c: s_mov_b32 exec_lo, lit(0xffffffff)
    dd 0xbf0a5080    ; 04874: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 04878: s_cbranch_scc0 78
    dd 0xbf068051    ; 0487c: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 04880: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04884: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 04888: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204a    ; 04890: global_store_b32 v74, v100, s[76:77] offset:32
    dd 0xbf0a5081    ; 0489c: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 048a0: s_cbranch_scc0 68
    dd 0xbf068151    ; 048a4: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 048a8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 048ac: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 048b0: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204b    ; 048b8: global_store_b32 v75, v100, s[76:77] offset:32
    dd 0xbf0a5082    ; 048c4: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 048c8: s_cbranch_scc0 58
    dd 0xbf068251    ; 048cc: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 048d0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 048d4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 048d8: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204c    ; 048e0: global_store_b32 v76, v100, s[76:77] offset:32
    dd 0xbf0a5083    ; 048ec: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 048f0: s_cbranch_scc0 48
    dd 0xbf068351    ; 048f4: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 048f8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 048fc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 04900: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204d    ; 04908: global_store_b32 v77, v100, s[76:77] offset:32
    dd 0xbf0a5084    ; 04914: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 04918: s_cbranch_scc0 38
    dd 0xbf068451    ; 0491c: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 04920: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04924: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 04928: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204e    ; 04930: global_store_b32 v78, v100, s[76:77] offset:32
    dd 0xbf0a5085    ; 0493c: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 04940: s_cbranch_scc0 28
    dd 0xbf068551    ; 04944: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 04948: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0494c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 04950: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204f    ; 04958: global_store_b32 v79, v100, s[76:77] offset:32
    dd 0xbf0a5086    ; 04964: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 04968: s_cbranch_scc0 18
    dd 0xbf068651    ; 0496c: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 04970: s_cbranch_scc0 3
    dd 0xbfc50000    ; 04974: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 04978: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x00002050    ; 04980: global_store_b32 v80, v100, s[76:77] offset:32
    dd 0xbf0a5087    ; 0498c: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 04990: s_cbranch_scc0 8
    dd 0xbf068751    ; 04994: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 04998: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0499c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 049a0: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x00002051    ; 049a8: global_store_b32 v81, v100, s[76:77] offset:32
    dd 0xbfc50000    ; 049b4: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 049b8: s_mov_b32 exec_lo, -1
    dd 0xbfc10000    ; 049bc: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 049c0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 049c4: s_endpgm
