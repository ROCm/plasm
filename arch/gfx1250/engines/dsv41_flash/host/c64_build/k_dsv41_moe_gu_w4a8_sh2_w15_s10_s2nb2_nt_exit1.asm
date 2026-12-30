; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Shared and routed gate/up projection, 49..96 rows, two buffers, epilogue row early exit.
; LDS 57344 B, kernarg 160 B, code 12248 B.
bits 64

    db 0x00, 0xe0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xa0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x06, 0x00, 0x00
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
    dd 0xbfa10bd7    ; 0006c: s_cbranch_scc0 3031
    dd 0xbf108022    ; 00070: s_cmp_eq_u64 s[34:35], 0
    dd 0xbfa20003    ; 00074: s_cbranch_scc1 3
    dd 0xf4400691, 0xf8000000    ; 00078: s_load_b32 s26, s[34:35], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 00080: s_wait_kmcnt 0x0
    dd 0xbf06c11a    ; 00084: s_cmp_eq_u32 s26, -1
    dd 0xbfa20bd0    ; 00088: s_cbranch_scc1 3024
    dd 0xbf06801a    ; 0008c: s_cmp_eq_u32 s26, 0
    dd 0xbfa20bce    ; 00090: s_cbranch_scc1 3022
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
    dd 0xbfa10bc1    ; 000c4: s_cbranch_scc0 3009
    dd 0xbeb9008c    ; 000c8: s_mov_b32 s57, 12
    dd 0xbebb0083    ; 000cc: s_mov_b32 s59, 3
    dd 0xbebc00ff, 0x00000048    ; 000d0: s_mov_b32 s60, 0x48
    dd 0xbebd0086    ; 000d8: s_mov_b32 s61, 6
    dd 0x804b8f5c    ; 000dc: s_add_co_u32 s75, s92, 15
    dd 0x854b844b    ; 000e0: s_lshr_b32 s75, s75, 4
    dd 0x964c3c4b    ; 000e4: s_mul_i32 s76, s75, s60
    dd 0xbf0a4c02    ; 000e8: s_cmp_lt_u32 s2, s76
    dd 0xbfa202b7    ; 000ec: s_cbranch_scc1 695
    dd 0x80c44c02    ; 000f0: s_sub_co_u32 s68, s2, s76
    dd 0xbec500ff, 0xaaaaaaab    ; 000f4: s_mov_b32 s69, 0xaaaaaaab
    dd 0x96ac4544    ; 000fc: s_mul_hi_u32 s44, s68, s69
    dd 0x852c3b2c    ; 00100: s_lshr_b32 s44, s44, s59
    dd 0xbf0a1a2c    ; 00104: s_cmp_lt_u32 s44, s26
    dd 0xbfa10bb0    ; 00108: s_cbranch_scc0 2992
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
    dd 0xbead0030    ; 00144: s_mov_b32 s45, s48
    dd 0xbea40031    ; 00148: s_mov_b32 s36, s49
    dd 0xbea50032    ; 0014c: s_mov_b32 s37, s50
    dd 0xbeab0024    ; 00150: s_mov_b32 s43, s36
    dd 0xbf06802b    ; 00154: s_cmp_eq_u32 s43, 0
    dd 0xbfa20b9c    ; 00158: s_cbranch_scc1 2972
    dd 0x300c0282    ; 0015c: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbf880f9f    ; 00160: s_wait_alu depctr_va_vdst(0)
    dd 0xee050014, 0x00000007, 0x00001006    ; 00164: global_load_b32 v7, v6, s[20:21] offset:16
    dd 0xee050014, 0x00000008, 0x00005006    ; 00170: global_load_b32 v8, v6, s[20:21] offset:80
    dd 0xbec400ff, 0x0000a000    ; 0017c: s_mov_b32 s68, 0xa000
    dd 0x9644442f    ; 00184: s_mul_i32 s68, s47, s68
    dd 0x96461f2d    ; 00188: s_mul_i32 s70, s45, s31
    dd 0x96c71f2d    ; 0018c: s_mul_hi_u32 s71, s45, s31
    dd 0x80464446    ; 00190: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 00194: s_add_co_ci_u32 s71, s71, 0
    dd 0x800c460c    ; 00198: s_add_co_u32 s12, s12, s70
    dd 0x820d470d    ; 0019c: s_add_co_ci_u32 s13, s13, s71
    dd 0x80104610    ; 001a0: s_add_co_u32 s16, s16, s70
    dd 0x82114711    ; 001a4: s_add_co_ci_u32 s17, s17, s71
    dd 0xbec400ff, 0x00000a00    ; 001a8: s_mov_b32 s68, 0xa00
    dd 0x9644442f    ; 001b0: s_mul_i32 s68, s47, s68
    dd 0x9646202d    ; 001b4: s_mul_i32 s70, s45, s32
    dd 0x96c7202d    ; 001b8: s_mul_hi_u32 s71, s45, s32
    dd 0x80464446    ; 001bc: s_add_co_u32 s70, s70, s68
    dd 0x82478047    ; 001c0: s_add_co_ci_u32 s71, s71, 0
    dd 0x800e460e    ; 001c4: s_add_co_u32 s14, s14, s70
    dd 0x820f470f    ; 001c8: s_add_co_ci_u32 s15, s15, s71
    dd 0x80124612    ; 001cc: s_add_co_u32 s18, s18, s70
    dd 0x82134713    ; 001d0: s_add_co_ci_u32 s19, s19, s71
    dd 0xbeb800ff, 0x03010200    ; 001d4: s_mov_b32 s56, 0x3010200
    dd 0xbecc0081    ; 001dc: s_mov_b32 s76, 1
    dd 0xbed000ff, 0x00020000    ; 001e0: s_mov_b32 s80, 0x20000
    dd 0xbed100ff, 0x02000000    ; 001e8: s_mov_b32 s81, 0x2000000
    dd 0xbed200ff, 0x00010000    ; 001f0: s_mov_b32 s82, 0x10000
    dd 0xbed300ff, 0x02000000    ; 001f8: s_mov_b32 s83, 0x2000000
    dd 0xbed40081    ; 00200: s_mov_b32 s84, 1
    dd 0xbed500ff, 0x00000200    ; 00204: s_mov_b32 s85, 0x200
    dd 0xbed600ff, 0x00010000    ; 0020c: s_mov_b32 s86, 0x10000
    dd 0xbed70080    ; 00214: s_mov_b32 s87, 0
    dd 0xbec400ff, 0x00002000    ; 00218: s_mov_b32 s68, 0x2000
    dd 0x96584403    ; 00220: s_mul_i32 s88, s3, s68
    dd 0xbec400ff, 0x00002000    ; 00224: s_mov_b32 s68, 0x2000
    dd 0x80584458    ; 0022c: s_add_co_u32 s88, s88, s68
    dd 0xbecd0058    ; 00230: s_mov_b32 s77, s88
    dd 0xbece000c    ; 00234: s_mov_b32 s78, s12
    dd 0xbecf000d    ; 00238: s_mov_b32 s79, s13
    dd 0xbec400ff, 0x80000000    ; 0023c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00244: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00248: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00254: v_nop
    dd 0xbec400ff, 0x00000800    ; 00258: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00260: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 00264: s_mov_b32 s68, 0xa000
    dd 0x804e440c    ; 0026c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00270: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 00274: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 0027c: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00280: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0028c: v_nop
    dd 0xbec400ff, 0x00001000    ; 00290: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00298: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 0029c: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 002a4: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 002a8: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 002ac: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 002b4: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002b8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002c4: v_nop
    dd 0xbec400ff, 0x00001800    ; 002c8: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 002d0: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 002d4: s_mov_b32 s68, 0xa800
    dd 0x804e440c    ; 002dc: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 002e0: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 002e4: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 002ec: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002f0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002fc: v_nop
    dd 0x300a0084    ; 00300: v_lshlrev_b32_e32 v5, 4, v0
    dd 0x4a200a58    ; 00304: v_add_nc_u32_e32 v16, s88, v5
    dd 0x321e0083    ; 00308: v_lshrrev_b32_e32 v15, 3, v0
    dd 0x301e1e8b    ; 0030c: v_lshlrev_b32_e32 v15, 11, v15
    dd 0x7e240280    ; 00310: v_mov_b32_e32 v18, 0
    dd 0x7e260280    ; 00314: v_mov_b32_e32 v19, 0
    dd 0x7e280280    ; 00318: v_mov_b32_e32 v20, 0
    dd 0x7e2a0280    ; 0031c: v_mov_b32_e32 v21, 0
    dd 0x7e2c0280    ; 00320: v_mov_b32_e32 v22, 0
    dd 0x7e2e0280    ; 00324: v_mov_b32_e32 v23, 0
    dd 0x7e300280    ; 00328: v_mov_b32_e32 v24, 0
    dd 0x7e320280    ; 0032c: v_mov_b32_e32 v25, 0
    dd 0x7e340280    ; 00330: v_mov_b32_e32 v26, 0
    dd 0x7e360280    ; 00334: v_mov_b32_e32 v27, 0
    dd 0x7e380280    ; 00338: v_mov_b32_e32 v28, 0
    dd 0x7e3a0280    ; 0033c: v_mov_b32_e32 v29, 0
    dd 0x7e3c0280    ; 00340: v_mov_b32_e32 v30, 0
    dd 0x7e3e0280    ; 00344: v_mov_b32_e32 v31, 0
    dd 0x7e400280    ; 00348: v_mov_b32_e32 v32, 0
    dd 0x7e420280    ; 0034c: v_mov_b32_e32 v33, 0
    dd 0x7e440280    ; 00350: v_mov_b32_e32 v34, 0
    dd 0x7e460280    ; 00354: v_mov_b32_e32 v35, 0
    dd 0x7e480280    ; 00358: v_mov_b32_e32 v36, 0
    dd 0x7e4a0280    ; 0035c: v_mov_b32_e32 v37, 0
    dd 0x7e4c0280    ; 00360: v_mov_b32_e32 v38, 0
    dd 0x7e4e0280    ; 00364: v_mov_b32_e32 v39, 0
    dd 0x7e500280    ; 00368: v_mov_b32_e32 v40, 0
    dd 0x7e520280    ; 0036c: v_mov_b32_e32 v41, 0
    dd 0x7e540280    ; 00370: v_mov_b32_e32 v42, 0
    dd 0x7e560280    ; 00374: v_mov_b32_e32 v43, 0
    dd 0x7e580280    ; 00378: v_mov_b32_e32 v44, 0
    dd 0x7e5a0280    ; 0037c: v_mov_b32_e32 v45, 0
    dd 0x7e5c0280    ; 00380: v_mov_b32_e32 v46, 0
    dd 0x7e5e0280    ; 00384: v_mov_b32_e32 v47, 0
    dd 0x7e600280    ; 00388: v_mov_b32_e32 v48, 0
    dd 0x7e620280    ; 0038c: v_mov_b32_e32 v49, 0
    dd 0x7e060280    ; 00390: v_mov_b32_e32 v3, 0
    dd 0x7c980224    ; 00394: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x02060303    ; 00398: v_cndmask_b32_e32 v3, v3, v1, vcc_lo
    dd 0x32080681    ; 0039c: v_lshrrev_b32_e32 v4, 1, v3
    dd 0x36140681    ; 003a0: v_and_b32_e32 v10, 1, v3
    dd 0x30141482    ; 003a4: v_lshlrev_b32_e32 v10, 2, v10
    dd 0x3a081504    ; 003a8: v_xor_b32_e32 v4, v4, v10
    dd 0x3a080902    ; 003ac: v_xor_b32_e32 v4, v2, v4
    dd 0x30060687    ; 003b0: v_lshlrev_b32_e32 v3, 7, v3
    dd 0x3a140880    ; 003b4: v_xor_b32_e32 v10, 0, v4
    dd 0x30141484    ; 003b8: v_lshlrev_b32_e32 v10, 4, v10
    dd 0x4a14070a    ; 003bc: v_add_nc_u32_e32 v10, v10, v3
    dd 0x3a160884    ; 003c0: v_xor_b32_e32 v11, 4, v4
    dd 0x30161684    ; 003c4: v_lshlrev_b32_e32 v11, 4, v11
    dd 0x4a16070b    ; 003c8: v_add_nc_u32_e32 v11, v11, v3
    dd 0x3a180882    ; 003cc: v_xor_b32_e32 v12, 2, v4
    dd 0x30181884    ; 003d0: v_lshlrev_b32_e32 v12, 4, v12
    dd 0x4a18070c    ; 003d4: v_add_nc_u32_e32 v12, v12, v3
    dd 0x3a1a0886    ; 003d8: v_xor_b32_e32 v13, 6, v4
    dd 0x301a1a84    ; 003dc: v_lshlrev_b32_e32 v13, 4, v13
    dd 0x4a1a070d    ; 003e0: v_add_nc_u32_e32 v13, v13, v3
    dd 0x30080082    ; 003e4: v_lshlrev_b32_e32 v4, 2, v0
    dd 0xbf880f9f    ; 003e8: s_wait_alu depctr_va_vdst(0)
    dd 0xbfc00000    ; 003ec: s_wait_loadcnt 0x0
    dd 0xd7600046, 0x02010107    ; 003f0: v_readlane_b32 s70, v7, 0
    dd 0x7c980224    ; 003f8: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x021c0e46    ; 003fc: v_cndmask_b32_e32 v14, s70, v7, vcc_lo
    dd 0xbec400ff, 0x000000a0    ; 00400: s_mov_b32 s68, 0xa0
    dd 0xd72c000e, 0x0000890e    ; 00408: v_mul_lo_u32 v14, v14, s68
    dd 0xbebd002b    ; 00410: s_mov_b32 s61, s43
    dd 0xbeaa0080    ; 00414: s_mov_b32 s42, 0
    dd 0xbea80080    ; 00418: s_mov_b32 s40, 0
    dd 0xbea90080    ; 0041c: s_mov_b32 s41, 0
    dd 0xbeba0081    ; 00420: s_mov_b32 s58, 1
    dd 0xbfa00034    ; 00424: s_branch 52
    dd 0xbecd0058    ; 00428: s_mov_b32 s77, s88
    dd 0xbece000c    ; 0042c: s_mov_b32 s78, s12
    dd 0xbecf000d    ; 00430: s_mov_b32 s79, s13
    dd 0xbec400ff, 0x80000000    ; 00434: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 0043c: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00440: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0044c: v_nop
    dd 0xbec400ff, 0x00000800    ; 00450: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 00458: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 0045c: s_mov_b32 s68, 0xa000
    dd 0x804e440c    ; 00464: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 00468: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 0046c: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00474: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00478: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00484: v_nop
    dd 0xbec400ff, 0x00001000    ; 00488: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00490: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 00494: s_mov_b32 s68, 0x800
    dd 0x804e440c    ; 0049c: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 004a0: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 004a4: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 004ac: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 004b0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 004bc: v_nop
    dd 0xbec400ff, 0x00001800    ; 004c0: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 004c8: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 004cc: s_mov_b32 s68, 0xa800
    dd 0x804e440c    ; 004d4: s_add_co_u32 s78, s12, s68
    dd 0x824f800d    ; 004d8: s_add_co_ci_u32 s79, s13, 0
    dd 0xbec400ff, 0x80000000    ; 004dc: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 004e4: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 004e8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 004f4: v_nop
    dd 0xbebe0003    ; 004f8: s_mov_b32 s62, s3
    dd 0xbebf0080    ; 004fc: s_mov_b32 s63, 0
    dd 0xbf0a3d3e    ; 00500: s_cmp_lt_u32 s62, s61
    dd 0xbfa10043    ; 00504: s_cbranch_scc0 67
    dd 0xd7600049, 0x02007d07    ; 00508: v_readlane_b32 s73, v7, s62
    dd 0x96491b49    ; 00510: s_mul_i32 s73, s73, s27
    dd 0x80492849    ; 00514: s_add_co_u32 s73, s73, s40
    dd 0x4a8c0a49    ; 00518: v_add_nc_u32_e32 v70, s73, v5
    dd 0xbf880f9f    ; 0051c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000032, 0x00000046    ; 00520: global_load_b128 v[50:53], v70, s[8:9]
    dd 0x8548813e    ; 0052c: s_lshr_b32 s72, s62, 1
    dd 0x8b44813e    ; 00530: s_and_b32 s68, s62, 1
    dd 0x84448244    ; 00534: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 00538: s_xor_b32 s72, s72, s68
    dd 0x8444873e    ; 0053c: s_lshl_b32 s68, s62, 7
    dd 0x36840087    ; 00540: v_and_b32_e32 v66, 7, v0
    dd 0x3a848448    ; 00544: v_xor_b32_e32 v66, s72, v66
    dd 0x30848484    ; 00548: v_lshlrev_b32_e32 v66, 4, v66
    dd 0x4a841f42    ; 0054c: v_add_nc_u32_e32 v66, v66, v15
    dd 0x4a848444    ; 00550: v_add_nc_u32_e32 v66, s68, v66
    dd 0x803e863e    ; 00554: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 00558: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 0055c: s_cmp_lt_u32 s62, s61
    dd 0xbfa1002c    ; 00560: s_cbranch_scc0 44
    dd 0xd7600049, 0x02007d07    ; 00564: v_readlane_b32 s73, v7, s62
    dd 0x96491b49    ; 0056c: s_mul_i32 s73, s73, s27
    dd 0x80492849    ; 00570: s_add_co_u32 s73, s73, s40
    dd 0x4a8e0a49    ; 00574: v_add_nc_u32_e32 v71, s73, v5
    dd 0xbf880f9f    ; 00578: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000036, 0x00000047    ; 0057c: global_load_b128 v[54:57], v71, s[8:9]
    dd 0x8548813e    ; 00588: s_lshr_b32 s72, s62, 1
    dd 0x8b44813e    ; 0058c: s_and_b32 s68, s62, 1
    dd 0x84448244    ; 00590: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 00594: s_xor_b32 s72, s72, s68
    dd 0x8444873e    ; 00598: s_lshl_b32 s68, s62, 7
    dd 0x36860087    ; 0059c: v_and_b32_e32 v67, 7, v0
    dd 0x3a868648    ; 005a0: v_xor_b32_e32 v67, s72, v67
    dd 0x30868684    ; 005a4: v_lshlrev_b32_e32 v67, 4, v67
    dd 0x4a861f43    ; 005a8: v_add_nc_u32_e32 v67, v67, v15
    dd 0x4a868644    ; 005ac: v_add_nc_u32_e32 v67, s68, v67
    dd 0x803e863e    ; 005b0: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 005b4: s_add_co_u32 s63, s63, 1
    dd 0xbf0a3d3e    ; 005b8: s_cmp_lt_u32 s62, s61
    dd 0xbfa10015    ; 005bc: s_cbranch_scc0 21
    dd 0xd7600049, 0x02007d07    ; 005c0: v_readlane_b32 s73, v7, s62
    dd 0x96491b49    ; 005c8: s_mul_i32 s73, s73, s27
    dd 0x80492849    ; 005cc: s_add_co_u32 s73, s73, s40
    dd 0x4a900a49    ; 005d0: v_add_nc_u32_e32 v72, s73, v5
    dd 0xbf880f9f    ; 005d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x0000003a, 0x00000048    ; 005d8: global_load_b128 v[58:61], v72, s[8:9]
    dd 0x8548813e    ; 005e4: s_lshr_b32 s72, s62, 1
    dd 0x8b44813e    ; 005e8: s_and_b32 s68, s62, 1
    dd 0x84448244    ; 005ec: s_lshl_b32 s68, s68, 2
    dd 0x8d484448    ; 005f0: s_xor_b32 s72, s72, s68
    dd 0x8444873e    ; 005f4: s_lshl_b32 s68, s62, 7
    dd 0x36880087    ; 005f8: v_and_b32_e32 v68, 7, v0
    dd 0x3a888848    ; 005fc: v_xor_b32_e32 v68, s72, v68
    dd 0x30888884    ; 00600: v_lshlrev_b32_e32 v68, 4, v68
    dd 0x4a881f44    ; 00604: v_add_nc_u32_e32 v68, v68, v15
    dd 0x4a888844    ; 00608: v_add_nc_u32_e32 v68, s68, v68
    dd 0x803e863e    ; 0060c: s_add_co_u32 s62, s62, 6
    dd 0x803f813f    ; 00610: s_add_co_u32 s63, s63, 1
    dd 0x4a121c29    ; 00614: v_add_nc_u32_e32 v9, s41, v14
    dd 0xbf880f9f    ; 00618: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00a, 0x00000052, 0x00000009    ; 0061c: global_load_b128 v[82:85], v9, s[10:11]
    dd 0xee05000e, 0x00000076, 0x00000004    ; 00628: global_load_b32 v118, v4, s[14:15]
    dd 0xee05000e, 0x00000077, 0x000a0004    ; 00634: global_load_b32 v119, v4, s[14:15] offset:2560
    dd 0xee05000e, 0x00000078, 0x00008004    ; 00640: global_load_b32 v120, v4, s[14:15] offset:128
    dd 0xee05000e, 0x00000079, 0x000a8004    ; 0064c: global_load_b32 v121, v4, s[14:15] offset:2688
    dd 0xee050012, 0x0000007a, 0x00000004    ; 00658: global_load_b32 v122, v4, s[18:19]
    dd 0xee050012, 0x0000007b, 0x000a0004    ; 00664: global_load_b32 v123, v4, s[18:19] offset:2560
    dd 0xee050012, 0x0000007c, 0x00008004    ; 00670: global_load_b32 v124, v4, s[18:19] offset:128
    dd 0xee050012, 0x0000007d, 0x000a8004    ; 0067c: global_load_b32 v125, v4, s[18:19] offset:2688
    dd 0xbf06803a    ; 00688: s_cmp_eq_u32 s58, 0
    dd 0xbfa10003    ; 0068c: s_cbranch_scc0 3
    dd 0xbe804ec1    ; 00690: s_barrier_signal -1
    dd 0xbf94ffff    ; 00694: s_barrier_wait 0xffff
    dd 0xbeba0081    ; 00698: s_mov_b32 s58, 1
    dd 0xbfc00009    ; 0069c: s_wait_loadcnt 0x9
    dd 0xbf880f9f    ; 006a0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a3f80    ; 006a4: s_cmp_lt_u32 0, s63
    dd 0xbfa1000a    ; 006a8: s_cbranch_scc0 10
    dd 0xdb7c0000, 0x00003242    ; 006ac: ds_store_b128 v66, v[50:53]
    dd 0xbf0a3f81    ; 006b4: s_cmp_lt_u32 1, s63
    dd 0xbfa10006    ; 006b8: s_cbranch_scc0 6
    dd 0xdb7c0000, 0x00003643    ; 006bc: ds_store_b128 v67, v[54:57]
    dd 0xbf0a3f82    ; 006c4: s_cmp_lt_u32 2, s63
    dd 0xbfa10002    ; 006c8: s_cbranch_scc0 2
    dd 0xdb7c0000, 0x00003a44    ; 006cc: ds_store_b128 v68, v[58:61]
    dd 0xbfc60000    ; 006d4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 006d8: s_barrier_signal -1
    dd 0xbf94ffff    ; 006dc: s_barrier_wait 0xffff
    dd 0xbfcb0002    ; 006e0: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x3200000a    ; 006e4: ds_load_b128 v[50:53], v10
    dd 0xdbfc0000, 0x3600000b    ; 006ec: ds_load_b128 v[54:57], v11
    dd 0xdbfc0000, 0x3a00000c    ; 006f4: ds_load_b128 v[58:61], v12
    dd 0xdbfc0000, 0x3e00000d    ; 006fc: ds_load_b128 v[62:65], v13
    dd 0xdbfc0000, 0x56000010    ; 00704: ds_load_b128 v[86:89], v16
    dd 0xdbfc0200, 0x5a000010    ; 0070c: ds_load_b128 v[90:93], v16 offset:512
    dd 0xdbfc0800, 0x5e000010    ; 00714: ds_load_b128 v[94:97], v16 offset:2048
    dd 0xdbfc0a00, 0x62000010    ; 0071c: ds_load_b128 v[98:101], v16 offset:2560
    dd 0xbfc60000    ; 00724: s_wait_dscnt 0x0
    dd 0xdbfc0800, 0x4200000a    ; 00728: ds_load_b128 v[66:69], v10 offset:2048
    dd 0xdbfc0800, 0x4600000b    ; 00730: ds_load_b128 v[70:73], v11 offset:2048
    dd 0xdbfc0800, 0x4a00000c    ; 00738: ds_load_b128 v[74:77], v12 offset:2048
    dd 0xdbfc0800, 0x4e00000d    ; 00740: ds_load_b128 v[78:81], v13 offset:2048
    dd 0xdbfc0400, 0x66000010    ; 00748: ds_load_b128 v[102:105], v16 offset:1024
    dd 0xdbfc0600, 0x6a000010    ; 00750: ds_load_b128 v[106:109], v16 offset:1536
    dd 0xdbfc0c00, 0x6e000010    ; 00758: ds_load_b128 v[110:113], v16 offset:3072
    dd 0xdbfc0e00, 0x72000010    ; 00760: ds_load_b128 v[114:117], v16 offset:3584
    dd 0xbfc00006    ; 00768: s_wait_loadcnt 0x6
    dd 0xd6440052, 0x00e2a552    ; 0076c: v_perm_b32 v82, v82, v82, s56
    dd 0xd6440053, 0x00e2a753    ; 00774: v_perm_b32 v83, v83, v83, s56
    dd 0xd6440054, 0x00e2a954    ; 0077c: v_perm_b32 v84, v84, v84, s56
    dd 0xd6440055, 0x00e2ab55    ; 00784: v_perm_b32 v85, v85, v85, s56
    dd 0xd6440076, 0x00e2ed76    ; 0078c: v_perm_b32 v118, v118, v118, s56
    dd 0xd6440077, 0x00e2ef77    ; 00794: v_perm_b32 v119, v119, v119, s56
    dd 0xcc350000, 0x0202ed52, 0xcc334012, 0x044aad32    ; 0079c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:93], v[18:25], v82, v118 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202ef52, 0xcc33401a, 0x046abd32    ; 007ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[94:101], v[26:33], v82, v119 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 007bc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 007c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbecd0058    ; 007c4: s_mov_b32 s77, s88
    dd 0xbece0010    ; 007c8: s_mov_b32 s78, s16
    dd 0xbecf0011    ; 007cc: s_mov_b32 s79, s17
    dd 0xbec400ff, 0x80000000    ; 007d0: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 007d8: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 007dc: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 007e8: v_nop
    dd 0xbec400ff, 0x00000800    ; 007ec: s_mov_b32 s68, 0x800
    dd 0x804d4458    ; 007f4: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a000    ; 007f8: s_mov_b32 s68, 0xa000
    dd 0x804e4410    ; 00800: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00804: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 00808: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00810: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00814: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00820: v_nop
    dd 0xdbfc1000, 0x3200000a    ; 00824: ds_load_b128 v[50:53], v10 offset:4096
    dd 0xdbfc1000, 0x3600000b    ; 0082c: ds_load_b128 v[54:57], v11 offset:4096
    dd 0xdbfc1000, 0x3a00000c    ; 00834: ds_load_b128 v[58:61], v12 offset:4096
    dd 0xdbfc1000, 0x3e00000d    ; 0083c: ds_load_b128 v[62:65], v13 offset:4096
    dd 0xcc350000, 0x0a02ed53, 0xcc334012, 0x044acd42    ; 00844: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[102:109], v[18:25], v83, v118 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02ef53, 0xcc33401a, 0x046add42    ; 00854: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[110:117], v[26:33], v83, v119 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 00864: s_wait_tensorcnt 0x2
    dd 0xdbfc1000, 0x56000010    ; 00868: ds_load_b128 v[86:89], v16 offset:4096
    dd 0xdbfc1200, 0x5a000010    ; 00870: ds_load_b128 v[90:93], v16 offset:4608
    dd 0xdbfc1800, 0x5e000010    ; 00878: ds_load_b128 v[94:97], v16 offset:6144
    dd 0xdbfc1a00, 0x62000010    ; 00880: ds_load_b128 v[98:101], v16 offset:6656
    dd 0xbfc60000    ; 00888: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 0088c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x4200000a    ; 00890: ds_load_b128 v[66:69], v10 offset:6144
    dd 0xdbfc1800, 0x4600000b    ; 00898: ds_load_b128 v[70:73], v11 offset:6144
    dd 0xdbfc1800, 0x4a00000c    ; 008a0: ds_load_b128 v[74:77], v12 offset:6144
    dd 0xdbfc1800, 0x4e00000d    ; 008a8: ds_load_b128 v[78:81], v13 offset:6144
    dd 0xdbfc1400, 0x66000010    ; 008b0: ds_load_b128 v[102:105], v16 offset:5120
    dd 0xdbfc1600, 0x6a000010    ; 008b8: ds_load_b128 v[106:109], v16 offset:5632
    dd 0xdbfc1c00, 0x6e000010    ; 008c0: ds_load_b128 v[110:113], v16 offset:7168
    dd 0xdbfc1e00, 0x72000010    ; 008c8: ds_load_b128 v[114:117], v16 offset:7680
    dd 0xbfc00004    ; 008d0: s_wait_loadcnt 0x4
    dd 0xd6440078, 0x00e2f178    ; 008d4: v_perm_b32 v120, v120, v120, s56
    dd 0xd6440079, 0x00e2f379    ; 008dc: v_perm_b32 v121, v121, v121, s56
    dd 0xcc350000, 0x0202f154, 0xcc334012, 0x044aad32    ; 008e4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:93], v[18:25], v84, v120 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f354, 0xcc33401a, 0x046abd32    ; 008f4: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[94:101], v[26:33], v84, v121 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00904: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00908: s_wait_alu depctr_va_vdst(0)
    dd 0xbec400ff, 0x00001000    ; 0090c: s_mov_b32 s68, 0x1000
    dd 0x804d4458    ; 00914: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x00000800    ; 00918: s_mov_b32 s68, 0x800
    dd 0x804e4410    ; 00920: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 00924: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 00928: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00930: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00934: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00940: v_nop
    dd 0xbec400ff, 0x00001800    ; 00944: s_mov_b32 s68, 0x1800
    dd 0x804d4458    ; 0094c: s_add_co_u32 s77, s88, s68
    dd 0xbec400ff, 0x0000a800    ; 00950: s_mov_b32 s68, 0xa800
    dd 0x804e4410    ; 00958: s_add_co_u32 s78, s16, s68
    dd 0x824f8011    ; 0095c: s_add_co_ci_u32 s79, s17, 0
    dd 0xbec400ff, 0x80000000    ; 00960: s_mov_b32 s68, 0x80000000
    dd 0x8c4f444f    ; 00968: s_or_b32 s79, s79, s68
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 0096c: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00978: v_nop
    dd 0xdbfc0000, 0x3200000a    ; 0097c: ds_load_b128 v[50:53], v10
    dd 0xdbfc0000, 0x3600000b    ; 00984: ds_load_b128 v[54:57], v11
    dd 0xdbfc0000, 0x3a00000c    ; 0098c: ds_load_b128 v[58:61], v12
    dd 0xdbfc0000, 0x3e00000d    ; 00994: ds_load_b128 v[62:65], v13
    dd 0xcc350000, 0x0a02f155, 0xcc334012, 0x044acd42    ; 0099c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[102:109], v[18:25], v85, v120 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f355, 0xcc33401a, 0x046add42    ; 009ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[110:117], v[26:33], v85, v121 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 009bc: s_wait_tensorcnt 0x2
    dd 0xdbfc0000, 0x56000010    ; 009c0: ds_load_b128 v[86:89], v16
    dd 0xdbfc0200, 0x5a000010    ; 009c8: ds_load_b128 v[90:93], v16 offset:512
    dd 0xdbfc0800, 0x5e000010    ; 009d0: ds_load_b128 v[94:97], v16 offset:2048
    dd 0xdbfc0a00, 0x62000010    ; 009d8: ds_load_b128 v[98:101], v16 offset:2560
    dd 0xbfc60000    ; 009e0: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 009e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x4200000a    ; 009e8: ds_load_b128 v[66:69], v10 offset:2048
    dd 0xdbfc0800, 0x4600000b    ; 009f0: ds_load_b128 v[70:73], v11 offset:2048
    dd 0xdbfc0800, 0x4a00000c    ; 009f8: ds_load_b128 v[74:77], v12 offset:2048
    dd 0xdbfc0800, 0x4e00000d    ; 00a00: ds_load_b128 v[78:81], v13 offset:2048
    dd 0xdbfc0400, 0x66000010    ; 00a08: ds_load_b128 v[102:105], v16 offset:1024
    dd 0xdbfc0600, 0x6a000010    ; 00a10: ds_load_b128 v[106:109], v16 offset:1536
    dd 0xdbfc0c00, 0x6e000010    ; 00a18: ds_load_b128 v[110:113], v16 offset:3072
    dd 0xdbfc0e00, 0x72000010    ; 00a20: ds_load_b128 v[114:117], v16 offset:3584
    dd 0xbfc00002    ; 00a28: s_wait_loadcnt 0x2
    dd 0xd644007a, 0x00e2f57a    ; 00a2c: v_perm_b32 v122, v122, v122, s56
    dd 0xd644007b, 0x00e2f77b    ; 00a34: v_perm_b32 v123, v123, v123, s56
    dd 0xcc350000, 0x0202f552, 0xcc334022, 0x048aad32    ; 00a3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:93], v[34:41], v82, v122 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202f752, 0xcc33402a, 0x04aabd32    ; 00a4c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[94:101], v[42:49], v82, v123 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00a5c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00a60: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x3200000a    ; 00a64: ds_load_b128 v[50:53], v10 offset:4096
    dd 0xdbfc1000, 0x3600000b    ; 00a6c: ds_load_b128 v[54:57], v11 offset:4096
    dd 0xdbfc1000, 0x3a00000c    ; 00a74: ds_load_b128 v[58:61], v12 offset:4096
    dd 0xdbfc1000, 0x3e00000d    ; 00a7c: ds_load_b128 v[62:65], v13 offset:4096
    dd 0xcc350000, 0x0a02f553, 0xcc334022, 0x048acd42    ; 00a84: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[102:109], v[34:41], v83, v122 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02f753, 0xcc33402a, 0x04aadd42    ; 00a94: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[110:117], v[42:49], v83, v123 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0000    ; 00aa4: s_wait_tensorcnt 0x0
    dd 0xdbfc1000, 0x56000010    ; 00aa8: ds_load_b128 v[86:89], v16 offset:4096
    dd 0xdbfc1200, 0x5a000010    ; 00ab0: ds_load_b128 v[90:93], v16 offset:4608
    dd 0xdbfc1800, 0x5e000010    ; 00ab8: ds_load_b128 v[94:97], v16 offset:6144
    dd 0xdbfc1a00, 0x62000010    ; 00ac0: ds_load_b128 v[98:101], v16 offset:6656
    dd 0xbfc60000    ; 00ac8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00acc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1800, 0x4200000a    ; 00ad0: ds_load_b128 v[66:69], v10 offset:6144
    dd 0xdbfc1800, 0x4600000b    ; 00ad8: ds_load_b128 v[70:73], v11 offset:6144
    dd 0xdbfc1800, 0x4a00000c    ; 00ae0: ds_load_b128 v[74:77], v12 offset:6144
    dd 0xdbfc1800, 0x4e00000d    ; 00ae8: ds_load_b128 v[78:81], v13 offset:6144
    dd 0xdbfc1400, 0x66000010    ; 00af0: ds_load_b128 v[102:105], v16 offset:5120
    dd 0xdbfc1600, 0x6a000010    ; 00af8: ds_load_b128 v[106:109], v16 offset:5632
    dd 0xdbfc1c00, 0x6e000010    ; 00b00: ds_load_b128 v[110:113], v16 offset:7168
    dd 0xdbfc1e00, 0x72000010    ; 00b08: ds_load_b128 v[114:117], v16 offset:7680
    dd 0xbfc00000    ; 00b10: s_wait_loadcnt 0x0
    dd 0xd644007c, 0x00e2f97c    ; 00b14: v_perm_b32 v124, v124, v124, s56
    dd 0xd644007d, 0x00e2fb7d    ; 00b1c: v_perm_b32 v125, v125, v125, s56
    dd 0xcc350000, 0x0202f954, 0xcc334022, 0x048aad32    ; 00b24: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:93], v[34:41], v84, v124 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xcc350000, 0x0202fb54, 0xcc33402a, 0x04aabd32    ; 00b34: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[94:101], v[42:49], v84, v125 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00b44: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00b48: s_wait_alu depctr_va_vdst(0)
    dd 0xcc350000, 0x0a02f955, 0xcc334022, 0x048acd42    ; 00b4c: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[102:109], v[34:41], v85, v124 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xcc350000, 0x0a02fb55, 0xcc33402a, 0x04aadd42    ; 00b5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[110:117], v[42:49], v85, v125 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbf880f9f    ; 00b6c: s_wait_alu depctr_va_vdst(0)
    dd 0xbfcb0000    ; 00b70: s_wait_tensorcnt 0x0
    dd 0xbfc60000    ; 00b74: s_wait_dscnt 0x0
    dd 0x802a812a    ; 00b78: s_add_co_u32 s42, s42, 1
    dd 0xbf0a8a2a    ; 00b7c: s_cmp_lt_u32 s42, 10
    dd 0xbfa1045f    ; 00b80: s_cbranch_scc0 1119
    dd 0xbec400ff, 0x00000200    ; 00b84: s_mov_b32 s68, 0x200
    dd 0x80284428    ; 00b8c: s_add_co_u32 s40, s40, s68
    dd 0x80299029    ; 00b90: s_add_co_u32 s41, s41, 16
    dd 0xbec400ff, 0x00001000    ; 00b94: s_mov_b32 s68, 0x1000
    dd 0x800c440c    ; 00b9c: s_add_co_u32 s12, s12, s68
    dd 0x820d800d    ; 00ba0: s_add_co_ci_u32 s13, s13, 0
    dd 0x80104410    ; 00ba4: s_add_co_u32 s16, s16, s68
    dd 0x82118011    ; 00ba8: s_add_co_ci_u32 s17, s17, 0
    dd 0xbec400ff, 0x00000100    ; 00bac: s_mov_b32 s68, 0x100
    dd 0x800e440e    ; 00bb4: s_add_co_u32 s14, s14, s68
    dd 0x820f800f    ; 00bb8: s_add_co_ci_u32 s15, s15, 0
    dd 0x80124412    ; 00bbc: s_add_co_u32 s18, s18, s68
    dd 0x82138013    ; 00bc0: s_add_co_ci_u32 s19, s19, 0
    dd 0xbeba0080    ; 00bc4: s_mov_b32 s58, 0
    dd 0xbfa0fe17    ; 00bc8: s_branch 65047
    dd 0xf4006300, 0xf8000070    ; 00bcc: s_load_b256 s[12:19], s[0:1], 0x70
    dd 0xbec500ff, 0xe38e38e4    ; 00bd4: s_mov_b32 s69, 0xe38e38e4
    dd 0x96ac4502    ; 00bdc: s_mul_hi_u32 s44, s2, s69
    dd 0x852c3d2c    ; 00be0: s_lshr_b32 s44, s44, s61
    dd 0x96443c2c    ; 00be4: s_mul_i32 s68, s44, s60
    dd 0x80ae4402    ; 00be8: s_sub_co_u32 s46, s2, s68
    dd 0x844b842c    ; 00bec: s_lshl_b32 s75, s44, 4
    dd 0x80a44b5c    ; 00bf0: s_sub_co_u32 s36, s92, s75
    dd 0xbf0a9024    ; 00bf4: s_cmp_lt_u32 s36, 16
    dd 0x98249024    ; 00bf8: s_cselect_b32 s36, s36, 16
    dd 0x80252c1a    ; 00bfc: s_add_co_u32 s37, s26, s44
    dd 0xbeb800ff, 0x03010200    ; 00c00: s_mov_b32 s56, 0x3010200
    dd 0x96288703    ; 00c08: s_mul_i32 s40, s3, 7
    dd 0x80c48403    ; 00c0c: s_sub_co_u32 s68, s3, 4
    dd 0x96448644    ; 00c10: s_mul_i32 s68, s68, 6
    dd 0x80449c44    ; 00c14: s_add_co_u32 s68, s68, 28
    dd 0xbf0a8403    ; 00c18: s_cmp_lt_u32 s3, 4
    dd 0x98284428    ; 00c1c: s_cselect_b32 s40, s40, s68
    dd 0x300c0282    ; 00c20: v_lshlrev_b32_e32 v6, 2, v1
    dd 0x4a0e024b    ; 00c24: v_add_nc_u32_e32 v7, s75, v1
    dd 0x7e12024b    ; 00c28: v_mov_b32_e32 v9, s75
    dd 0x7c980224    ; 00c2c: v_cmp_gt_u32_e32 vcc_lo, s36, v1
    dd 0x020e0f09    ; 00c30: v_cndmask_b32_e32 v7, v9, v7, vcc_lo
    dd 0x7e1002f2    ; 00c34: v_mov_b32_e32 v8, 1.0
    dd 0x30120484    ; 00c38: v_lshlrev_b32_e32 v9, 4, v2
    dd 0xd72c000a, 0x00003707    ; 00c3c: v_mul_lo_u32 v10, v7, s27
    dd 0x4a14130a    ; 00c44: v_add_nc_u32_e32 v10, v10, v9
    dd 0xbec400ff, 0x000000a0    ; 00c48: s_mov_b32 s68, 0xa0
    dd 0xd72c000b, 0x00008907    ; 00c50: v_mul_lo_u32 v11, v7, s68
    dd 0xd72c0010, 0x00003701    ; 00c58: v_mul_lo_u32 v16, v1, s27
    dd 0x4a201310    ; 00c60: v_add_nc_u32_e32 v16, v16, v9
    dd 0xbec400ff, 0x00014000    ; 00c64: s_mov_b32 s68, 0x14000
    dd 0x4a222044    ; 00c6c: v_add_nc_u32_e32 v17, s68, v16
    dd 0x7e240280    ; 00c70: v_mov_b32_e32 v18, 0
    dd 0x7e260280    ; 00c74: v_mov_b32_e32 v19, 0
    dd 0x7e280280    ; 00c78: v_mov_b32_e32 v20, 0
    dd 0x7e2a0280    ; 00c7c: v_mov_b32_e32 v21, 0
    dd 0x7e2c0280    ; 00c80: v_mov_b32_e32 v22, 0
    dd 0x7e2e0280    ; 00c84: v_mov_b32_e32 v23, 0
    dd 0x7e300280    ; 00c88: v_mov_b32_e32 v24, 0
    dd 0x7e320280    ; 00c8c: v_mov_b32_e32 v25, 0
    dd 0x7e340280    ; 00c90: v_mov_b32_e32 v26, 0
    dd 0x7e360280    ; 00c94: v_mov_b32_e32 v27, 0
    dd 0x7e380280    ; 00c98: v_mov_b32_e32 v28, 0
    dd 0x7e3a0280    ; 00c9c: v_mov_b32_e32 v29, 0
    dd 0x7e3c0280    ; 00ca0: v_mov_b32_e32 v30, 0
    dd 0x7e3e0280    ; 00ca4: v_mov_b32_e32 v31, 0
    dd 0x7e400280    ; 00ca8: v_mov_b32_e32 v32, 0
    dd 0x7e420280    ; 00cac: v_mov_b32_e32 v33, 0
    dd 0x7e440280    ; 00cb0: v_mov_b32_e32 v34, 0
    dd 0x7e460280    ; 00cb4: v_mov_b32_e32 v35, 0
    dd 0x7e480280    ; 00cb8: v_mov_b32_e32 v36, 0
    dd 0x7e4a0280    ; 00cbc: v_mov_b32_e32 v37, 0
    dd 0x7e4c0280    ; 00cc0: v_mov_b32_e32 v38, 0
    dd 0x7e4e0280    ; 00cc4: v_mov_b32_e32 v39, 0
    dd 0x7e500280    ; 00cc8: v_mov_b32_e32 v40, 0
    dd 0x7e520280    ; 00ccc: v_mov_b32_e32 v41, 0
    dd 0x7e540280    ; 00cd0: v_mov_b32_e32 v42, 0
    dd 0x7e560280    ; 00cd4: v_mov_b32_e32 v43, 0
    dd 0x7e580280    ; 00cd8: v_mov_b32_e32 v44, 0
    dd 0x7e5a0280    ; 00cdc: v_mov_b32_e32 v45, 0
    dd 0x7e5c0280    ; 00ce0: v_mov_b32_e32 v46, 0
    dd 0x7e5e0280    ; 00ce4: v_mov_b32_e32 v47, 0
    dd 0x7e600280    ; 00ce8: v_mov_b32_e32 v48, 0
    dd 0x7e620280    ; 00cec: v_mov_b32_e32 v49, 0
    dd 0xbfc70000    ; 00cf0: s_wait_kmcnt 0x0
    dd 0x84488728    ; 00cf4: s_lshl_b32 s72, s40, 7
    dd 0x84498228    ; 00cf8: s_lshl_b32 s73, s40, 2
    dd 0x80084808    ; 00cfc: s_add_co_u32 s8, s8, s72
    dd 0x82098009    ; 00d00: s_add_co_ci_u32 s9, s9, 0
    dd 0x800a490a    ; 00d04: s_add_co_u32 s10, s10, s73
    dd 0x820b800b    ; 00d08: s_add_co_ci_u32 s11, s11, 0
    dd 0xbec400ff, 0x00028000    ; 00d0c: s_mov_b32 s68, 0x28000
    dd 0x9646442e    ; 00d14: s_mul_i32 s70, s46, s68
    dd 0x96c7442e    ; 00d18: s_mul_hi_u32 s71, s46, s68
    dd 0x80464846    ; 00d1c: s_add_co_u32 s70, s70, s72
    dd 0x82478047    ; 00d20: s_add_co_ci_u32 s71, s71, 0
    dd 0x800c460c    ; 00d24: s_add_co_u32 s12, s12, s70
    dd 0x820d470d    ; 00d28: s_add_co_ci_u32 s13, s13, s71
    dd 0x80104610    ; 00d2c: s_add_co_u32 s16, s16, s70
    dd 0x82114711    ; 00d30: s_add_co_ci_u32 s17, s17, s71
    dd 0xbec400ff, 0x000000a0    ; 00d34: s_mov_b32 s68, 0xa0
    dd 0x9646442e    ; 00d3c: s_mul_i32 s70, s46, s68
    dd 0x96c7442e    ; 00d40: s_mul_hi_u32 s71, s46, s68
    dd 0x80464946    ; 00d44: s_add_co_u32 s70, s70, s73
    dd 0x82478047    ; 00d48: s_add_co_ci_u32 s71, s71, 0
    dd 0x800e460e    ; 00d4c: s_add_co_u32 s14, s14, s70
    dd 0x820f470f    ; 00d50: s_add_co_ci_u32 s15, s15, s71
    dd 0x80124612    ; 00d54: s_add_co_u32 s18, s18, s70
    dd 0x82134713    ; 00d58: s_add_co_ci_u32 s19, s19, s71
    dd 0xf4000c07, 0xf8000000    ; 00d5c: s_load_b32 s48, s[14:15], 0x0
    dd 0xf4001409, 0xf8000000    ; 00d64: s_load_b32 s80, s[18:19], 0x0
    dd 0xf4000c47, 0xf8000004    ; 00d6c: s_load_b32 s49, s[14:15], 0x4
    dd 0xf4001449, 0xf8000004    ; 00d74: s_load_b32 s81, s[18:19], 0x4
    dd 0xf4000c87, 0xf8000008    ; 00d7c: s_load_b32 s50, s[14:15], 0x8
    dd 0xf4001489, 0xf8000008    ; 00d84: s_load_b32 s82, s[18:19], 0x8
    dd 0xf4000cc7, 0xf800000c    ; 00d8c: s_load_b32 s51, s[14:15], 0xc
    dd 0xf40014c9, 0xf800000c    ; 00d94: s_load_b32 s83, s[18:19], 0xc
    dd 0xf4000d07, 0xf8000010    ; 00d9c: s_load_b32 s52, s[14:15], 0x10
    dd 0xf4001509, 0xf8000010    ; 00da4: s_load_b32 s84, s[18:19], 0x10
    dd 0xf4000d47, 0xf8000014    ; 00dac: s_load_b32 s53, s[14:15], 0x14
    dd 0xf4001549, 0xf8000014    ; 00db4: s_load_b32 s85, s[18:19], 0x14
    dd 0xbf0a8403    ; 00dbc: s_cmp_lt_u32 s3, 4
    dd 0xbfa10004    ; 00dc0: s_cbranch_scc0 4
    dd 0xf4000d87, 0xf8000018    ; 00dc4: s_load_b32 s54, s[14:15], 0x18
    dd 0xf4001589, 0xf8000018    ; 00dcc: s_load_b32 s86, s[18:19], 0x18
    dd 0xbf880f9f    ; 00dd4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c008, 0x00000032, 0x0000000a    ; 00dd8: global_load_b128 v[50:53], v10, s[8:9]
    dd 0xee05c008, 0x00000036, 0x0000400a    ; 00de4: global_load_b128 v[54:57], v10, s[8:9] offset:64
    dd 0xee05c008, 0x0000003a, 0x0000200a    ; 00df0: global_load_b128 v[58:61], v10, s[8:9] offset:32
    dd 0xee05c008, 0x0000003e, 0x0000600a    ; 00dfc: global_load_b128 v[62:65], v10, s[8:9] offset:96
    dd 0xee05000a, 0x00000052, 0x0000000b    ; 00e08: global_load_b32 v82, v11, s[10:11]
    dd 0xee05c00c, 0x00000056, 0x00000010    ; 00e14: global_load_b128 v[86:89], v16, s[12:13]
    dd 0xee05c00c, 0x0000005a, 0x00004010    ; 00e20: global_load_b128 v[90:93], v16, s[12:13] offset:64
    dd 0xee05c00c, 0x0000005e, 0x00002010    ; 00e2c: global_load_b128 v[94:97], v16, s[12:13] offset:32
    dd 0xee05c00c, 0x00000062, 0x00006010    ; 00e38: global_load_b128 v[98:101], v16, s[12:13] offset:96
    dd 0xee05c00c, 0x00000066, 0x00000011    ; 00e44: global_load_b128 v[102:105], v17, s[12:13]
    dd 0xee05c00c, 0x0000006a, 0x00004011    ; 00e50: global_load_b128 v[106:109], v17, s[12:13] offset:64
    dd 0xee05c00c, 0x0000006e, 0x00002011    ; 00e5c: global_load_b128 v[110:113], v17, s[12:13] offset:32
    dd 0xee05c00c, 0x00000072, 0x00006011    ; 00e68: global_load_b128 v[114:117], v17, s[12:13] offset:96
    dd 0xbfc70000    ; 00e74: s_wait_kmcnt 0x0
    dd 0x7eec0230    ; 00e78: v_mov_b32_e32 v118, s48
    dd 0xd6440076, 0x00e2ed76    ; 00e7c: v_perm_b32 v118, v118, v118, s56
    dd 0x7eee0250    ; 00e84: v_mov_b32_e32 v119, s80
    dd 0xd6440077, 0x00e2ef77    ; 00e88: v_perm_b32 v119, v119, v119, s56
    dd 0xbfc00004    ; 00e90: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 00e94: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202ed52, 0xcc330012, 0x044aad32    ; 00e9c: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:101], v[18:25], v82, v118
    dd 0xbfc00000    ; 00eac: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed52, 0xcc33001a, 0x046acd32    ; 00eb0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[102:117], v[26:33], v82, v118
    dd 0x7ef00231    ; 00ec0: v_mov_b32_e32 v120, s49
    dd 0xd6440078, 0x00e2f178    ; 00ec4: v_perm_b32 v120, v120, v120, s56
    dd 0x7e000000    ; 00ecc: v_nop
    dd 0x7e000000    ; 00ed0: v_nop
    dd 0xbf880f9f    ; 00ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00000010    ; 00ed8: global_load_b128 v[86:89], v16, s[16:17]
    dd 0xee05c010, 0x0000005a, 0x00004010    ; 00ee4: global_load_b128 v[90:93], v16, s[16:17] offset:64
    dd 0xee05c010, 0x0000005e, 0x00002010    ; 00ef0: global_load_b128 v[94:97], v16, s[16:17] offset:32
    dd 0xee05c010, 0x00000062, 0x00006010    ; 00efc: global_load_b128 v[98:101], v16, s[16:17] offset:96
    dd 0xee05c010, 0x00000066, 0x00000011    ; 00f08: global_load_b128 v[102:105], v17, s[16:17]
    dd 0xee05c010, 0x0000006a, 0x00004011    ; 00f14: global_load_b128 v[106:109], v17, s[16:17] offset:64
    dd 0xee05c010, 0x0000006e, 0x00002011    ; 00f20: global_load_b128 v[110:113], v17, s[16:17] offset:32
    dd 0xee05c010, 0x00000072, 0x00006011    ; 00f2c: global_load_b128 v[114:117], v17, s[16:17] offset:96
    dd 0xee05c008, 0x00000042, 0x0000800a    ; 00f38: global_load_b128 v[66:69], v10, s[8:9] offset:128
    dd 0xee05c008, 0x00000046, 0x0000c00a    ; 00f44: global_load_b128 v[70:73], v10, s[8:9] offset:192
    dd 0xee05c008, 0x0000004a, 0x0000a00a    ; 00f50: global_load_b128 v[74:77], v10, s[8:9] offset:160
    dd 0xee05c008, 0x0000004e, 0x0000e00a    ; 00f5c: global_load_b128 v[78:81], v10, s[8:9] offset:224
    dd 0xee05000a, 0x00000053, 0x0000040b    ; 00f68: global_load_b32 v83, v11, s[10:11] offset:4
    dd 0xbfc00009    ; 00f74: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202ef52, 0xcc330022, 0x048aad32    ; 00f78: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:101], v[34:41], v82, v119
    dd 0xbfc00005    ; 00f88: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202ef52, 0xcc33002a, 0x04aacd32    ; 00f8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[102:117], v[42:49], v82, v119
    dd 0x7ef20251    ; 00f9c: v_mov_b32_e32 v121, s81
    dd 0xd6440079, 0x00e2f379    ; 00fa0: v_perm_b32 v121, v121, v121, s56
    dd 0x7e000000    ; 00fa8: v_nop
    dd 0x7e000000    ; 00fac: v_nop
    dd 0xbf880f9f    ; 00fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000056, 0x00008010    ; 00fb4: global_load_b128 v[86:89], v16, s[12:13] offset:128
    dd 0xee05c00c, 0x0000005a, 0x0000c010    ; 00fc0: global_load_b128 v[90:93], v16, s[12:13] offset:192
    dd 0xee05c00c, 0x0000005e, 0x0000a010    ; 00fcc: global_load_b128 v[94:97], v16, s[12:13] offset:160
    dd 0xee05c00c, 0x00000062, 0x0000e010    ; 00fd8: global_load_b128 v[98:101], v16, s[12:13] offset:224
    dd 0xee05c00c, 0x00000066, 0x00008011    ; 00fe4: global_load_b128 v[102:105], v17, s[12:13] offset:128
    dd 0xee05c00c, 0x0000006a, 0x0000c011    ; 00ff0: global_load_b128 v[106:109], v17, s[12:13] offset:192
    dd 0xee05c00c, 0x0000006e, 0x0000a011    ; 00ffc: global_load_b128 v[110:113], v17, s[12:13] offset:160
    dd 0xee05c00c, 0x00000072, 0x0000e011    ; 01008: global_load_b128 v[114:117], v17, s[12:13] offset:224
    dd 0xbfc00004    ; 01014: s_wait_loadcnt 0x4
    dd 0xd6440053, 0x00e2a753    ; 01018: v_perm_b32 v83, v83, v83, s56
    dd 0xcc350000, 0x0202f153, 0xcc330012, 0x044aad42    ; 01020: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[86:101], v[18:25], v83, v120
    dd 0xbfc00000    ; 01030: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202f153, 0xcc33001a, 0x046acd42    ; 01034: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[102:117], v[26:33], v83, v120
    dd 0x7eec0232    ; 01044: v_mov_b32_e32 v118, s50
    dd 0xd6440076, 0x00e2ed76    ; 01048: v_perm_b32 v118, v118, v118, s56
    dd 0x7e000000    ; 01050: v_nop
    dd 0x7e000000    ; 01054: v_nop
    dd 0xbf880f9f    ; 01058: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00008010    ; 0105c: global_load_b128 v[86:89], v16, s[16:17] offset:128
    dd 0xee05c010, 0x0000005a, 0x0000c010    ; 01068: global_load_b128 v[90:93], v16, s[16:17] offset:192
    dd 0xee05c010, 0x0000005e, 0x0000a010    ; 01074: global_load_b128 v[94:97], v16, s[16:17] offset:160
    dd 0xee05c010, 0x00000062, 0x0000e010    ; 01080: global_load_b128 v[98:101], v16, s[16:17] offset:224
    dd 0xee05c010, 0x00000066, 0x00008011    ; 0108c: global_load_b128 v[102:105], v17, s[16:17] offset:128
    dd 0xee05c010, 0x0000006a, 0x0000c011    ; 01098: global_load_b128 v[106:109], v17, s[16:17] offset:192
    dd 0xee05c010, 0x0000006e, 0x0000a011    ; 010a4: global_load_b128 v[110:113], v17, s[16:17] offset:160
    dd 0xee05c010, 0x00000072, 0x0000e011    ; 010b0: global_load_b128 v[114:117], v17, s[16:17] offset:224
    dd 0xee05c008, 0x00000032, 0x0001000a    ; 010bc: global_load_b128 v[50:53], v10, s[8:9] offset:256
    dd 0xee05c008, 0x00000036, 0x0001400a    ; 010c8: global_load_b128 v[54:57], v10, s[8:9] offset:320
    dd 0xee05c008, 0x0000003a, 0x0001200a    ; 010d4: global_load_b128 v[58:61], v10, s[8:9] offset:288
    dd 0xee05c008, 0x0000003e, 0x0001600a    ; 010e0: global_load_b128 v[62:65], v10, s[8:9] offset:352
    dd 0xee05000a, 0x00000052, 0x0000080b    ; 010ec: global_load_b32 v82, v11, s[10:11] offset:8
    dd 0xbfc00009    ; 010f8: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202f353, 0xcc330022, 0x048aad42    ; 010fc: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[86:101], v[34:41], v83, v121
    dd 0xbfc00005    ; 0110c: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202f353, 0xcc33002a, 0x04aacd42    ; 01110: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[102:117], v[42:49], v83, v121
    dd 0x7eee0252    ; 01120: v_mov_b32_e32 v119, s82
    dd 0xd6440077, 0x00e2ef77    ; 01124: v_perm_b32 v119, v119, v119, s56
    dd 0x7e000000    ; 0112c: v_nop
    dd 0x7e000000    ; 01130: v_nop
    dd 0xbf880f9f    ; 01134: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000056, 0x00010010    ; 01138: global_load_b128 v[86:89], v16, s[12:13] offset:256
    dd 0xee05c00c, 0x0000005a, 0x00014010    ; 01144: global_load_b128 v[90:93], v16, s[12:13] offset:320
    dd 0xee05c00c, 0x0000005e, 0x00012010    ; 01150: global_load_b128 v[94:97], v16, s[12:13] offset:288
    dd 0xee05c00c, 0x00000062, 0x00016010    ; 0115c: global_load_b128 v[98:101], v16, s[12:13] offset:352
    dd 0xee05c00c, 0x00000066, 0x00010011    ; 01168: global_load_b128 v[102:105], v17, s[12:13] offset:256
    dd 0xee05c00c, 0x0000006a, 0x00014011    ; 01174: global_load_b128 v[106:109], v17, s[12:13] offset:320
    dd 0xee05c00c, 0x0000006e, 0x00012011    ; 01180: global_load_b128 v[110:113], v17, s[12:13] offset:288
    dd 0xee05c00c, 0x00000072, 0x00016011    ; 0118c: global_load_b128 v[114:117], v17, s[12:13] offset:352
    dd 0xbfc00004    ; 01198: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 0119c: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202ed52, 0xcc330012, 0x044aad32    ; 011a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:101], v[18:25], v82, v118
    dd 0xbfc00000    ; 011b4: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed52, 0xcc33001a, 0x046acd32    ; 011b8: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[102:117], v[26:33], v82, v118
    dd 0x7ef00233    ; 011c8: v_mov_b32_e32 v120, s51
    dd 0xd6440078, 0x00e2f178    ; 011cc: v_perm_b32 v120, v120, v120, s56
    dd 0x7e000000    ; 011d4: v_nop
    dd 0x7e000000    ; 011d8: v_nop
    dd 0xbf880f9f    ; 011dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00010010    ; 011e0: global_load_b128 v[86:89], v16, s[16:17] offset:256
    dd 0xee05c010, 0x0000005a, 0x00014010    ; 011ec: global_load_b128 v[90:93], v16, s[16:17] offset:320
    dd 0xee05c010, 0x0000005e, 0x00012010    ; 011f8: global_load_b128 v[94:97], v16, s[16:17] offset:288
    dd 0xee05c010, 0x00000062, 0x00016010    ; 01204: global_load_b128 v[98:101], v16, s[16:17] offset:352
    dd 0xee05c010, 0x00000066, 0x00010011    ; 01210: global_load_b128 v[102:105], v17, s[16:17] offset:256
    dd 0xee05c010, 0x0000006a, 0x00014011    ; 0121c: global_load_b128 v[106:109], v17, s[16:17] offset:320
    dd 0xee05c010, 0x0000006e, 0x00012011    ; 01228: global_load_b128 v[110:113], v17, s[16:17] offset:288
    dd 0xee05c010, 0x00000072, 0x00016011    ; 01234: global_load_b128 v[114:117], v17, s[16:17] offset:352
    dd 0xee05c008, 0x00000042, 0x0001800a    ; 01240: global_load_b128 v[66:69], v10, s[8:9] offset:384
    dd 0xee05c008, 0x00000046, 0x0001c00a    ; 0124c: global_load_b128 v[70:73], v10, s[8:9] offset:448
    dd 0xee05c008, 0x0000004a, 0x0001a00a    ; 01258: global_load_b128 v[74:77], v10, s[8:9] offset:416
    dd 0xee05c008, 0x0000004e, 0x0001e00a    ; 01264: global_load_b128 v[78:81], v10, s[8:9] offset:480
    dd 0xee05000a, 0x00000053, 0x00000c0b    ; 01270: global_load_b32 v83, v11, s[10:11] offset:12
    dd 0xbfc00009    ; 0127c: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202ef52, 0xcc330022, 0x048aad32    ; 01280: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:101], v[34:41], v82, v119
    dd 0xbfc00005    ; 01290: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202ef52, 0xcc33002a, 0x04aacd32    ; 01294: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[102:117], v[42:49], v82, v119
    dd 0x7ef20253    ; 012a4: v_mov_b32_e32 v121, s83
    dd 0xd6440079, 0x00e2f379    ; 012a8: v_perm_b32 v121, v121, v121, s56
    dd 0x7e000000    ; 012b0: v_nop
    dd 0x7e000000    ; 012b4: v_nop
    dd 0xbf880f9f    ; 012b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000056, 0x00018010    ; 012bc: global_load_b128 v[86:89], v16, s[12:13] offset:384
    dd 0xee05c00c, 0x0000005a, 0x0001c010    ; 012c8: global_load_b128 v[90:93], v16, s[12:13] offset:448
    dd 0xee05c00c, 0x0000005e, 0x0001a010    ; 012d4: global_load_b128 v[94:97], v16, s[12:13] offset:416
    dd 0xee05c00c, 0x00000062, 0x0001e010    ; 012e0: global_load_b128 v[98:101], v16, s[12:13] offset:480
    dd 0xee05c00c, 0x00000066, 0x00018011    ; 012ec: global_load_b128 v[102:105], v17, s[12:13] offset:384
    dd 0xee05c00c, 0x0000006a, 0x0001c011    ; 012f8: global_load_b128 v[106:109], v17, s[12:13] offset:448
    dd 0xee05c00c, 0x0000006e, 0x0001a011    ; 01304: global_load_b128 v[110:113], v17, s[12:13] offset:416
    dd 0xee05c00c, 0x00000072, 0x0001e011    ; 01310: global_load_b128 v[114:117], v17, s[12:13] offset:480
    dd 0xbfc00004    ; 0131c: s_wait_loadcnt 0x4
    dd 0xd6440053, 0x00e2a753    ; 01320: v_perm_b32 v83, v83, v83, s56
    dd 0xcc350000, 0x0202f153, 0xcc330012, 0x044aad42    ; 01328: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[86:101], v[18:25], v83, v120
    dd 0xbfc00000    ; 01338: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202f153, 0xcc33001a, 0x046acd42    ; 0133c: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[102:117], v[26:33], v83, v120
    dd 0x7eec0234    ; 0134c: v_mov_b32_e32 v118, s52
    dd 0xd6440076, 0x00e2ed76    ; 01350: v_perm_b32 v118, v118, v118, s56
    dd 0x7e000000    ; 01358: v_nop
    dd 0x7e000000    ; 0135c: v_nop
    dd 0xbf880f9f    ; 01360: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00018010    ; 01364: global_load_b128 v[86:89], v16, s[16:17] offset:384
    dd 0xee05c010, 0x0000005a, 0x0001c010    ; 01370: global_load_b128 v[90:93], v16, s[16:17] offset:448
    dd 0xee05c010, 0x0000005e, 0x0001a010    ; 0137c: global_load_b128 v[94:97], v16, s[16:17] offset:416
    dd 0xee05c010, 0x00000062, 0x0001e010    ; 01388: global_load_b128 v[98:101], v16, s[16:17] offset:480
    dd 0xee05c010, 0x00000066, 0x00018011    ; 01394: global_load_b128 v[102:105], v17, s[16:17] offset:384
    dd 0xee05c010, 0x0000006a, 0x0001c011    ; 013a0: global_load_b128 v[106:109], v17, s[16:17] offset:448
    dd 0xee05c010, 0x0000006e, 0x0001a011    ; 013ac: global_load_b128 v[110:113], v17, s[16:17] offset:416
    dd 0xee05c010, 0x00000072, 0x0001e011    ; 013b8: global_load_b128 v[114:117], v17, s[16:17] offset:480
    dd 0xee05c008, 0x00000032, 0x0002000a    ; 013c4: global_load_b128 v[50:53], v10, s[8:9] offset:512
    dd 0xee05c008, 0x00000036, 0x0002400a    ; 013d0: global_load_b128 v[54:57], v10, s[8:9] offset:576
    dd 0xee05c008, 0x0000003a, 0x0002200a    ; 013dc: global_load_b128 v[58:61], v10, s[8:9] offset:544
    dd 0xee05c008, 0x0000003e, 0x0002600a    ; 013e8: global_load_b128 v[62:65], v10, s[8:9] offset:608
    dd 0xee05000a, 0x00000052, 0x0000100b    ; 013f4: global_load_b32 v82, v11, s[10:11] offset:16
    dd 0xbfc00009    ; 01400: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202f353, 0xcc330022, 0x048aad42    ; 01404: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[86:101], v[34:41], v83, v121
    dd 0xbfc00005    ; 01414: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202f353, 0xcc33002a, 0x04aacd42    ; 01418: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[102:117], v[42:49], v83, v121
    dd 0x7eee0254    ; 01428: v_mov_b32_e32 v119, s84
    dd 0xd6440077, 0x00e2ef77    ; 0142c: v_perm_b32 v119, v119, v119, s56
    dd 0x7e000000    ; 01434: v_nop
    dd 0x7e000000    ; 01438: v_nop
    dd 0xbf880f9f    ; 0143c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000056, 0x00020010    ; 01440: global_load_b128 v[86:89], v16, s[12:13] offset:512
    dd 0xee05c00c, 0x0000005a, 0x00024010    ; 0144c: global_load_b128 v[90:93], v16, s[12:13] offset:576
    dd 0xee05c00c, 0x0000005e, 0x00022010    ; 01458: global_load_b128 v[94:97], v16, s[12:13] offset:544
    dd 0xee05c00c, 0x00000062, 0x00026010    ; 01464: global_load_b128 v[98:101], v16, s[12:13] offset:608
    dd 0xee05c00c, 0x00000066, 0x00020011    ; 01470: global_load_b128 v[102:105], v17, s[12:13] offset:512
    dd 0xee05c00c, 0x0000006a, 0x00024011    ; 0147c: global_load_b128 v[106:109], v17, s[12:13] offset:576
    dd 0xee05c00c, 0x0000006e, 0x00022011    ; 01488: global_load_b128 v[110:113], v17, s[12:13] offset:544
    dd 0xee05c00c, 0x00000072, 0x00026011    ; 01494: global_load_b128 v[114:117], v17, s[12:13] offset:608
    dd 0xbfc00004    ; 014a0: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 014a4: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202ed52, 0xcc330012, 0x044aad32    ; 014ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:101], v[18:25], v82, v118
    dd 0xbfc00000    ; 014bc: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed52, 0xcc33001a, 0x046acd32    ; 014c0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[102:117], v[26:33], v82, v118
    dd 0x7ef00235    ; 014d0: v_mov_b32_e32 v120, s53
    dd 0xd6440078, 0x00e2f178    ; 014d4: v_perm_b32 v120, v120, v120, s56
    dd 0x7e000000    ; 014dc: v_nop
    dd 0x7e000000    ; 014e0: v_nop
    dd 0xbf880f9f    ; 014e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00020010    ; 014e8: global_load_b128 v[86:89], v16, s[16:17] offset:512
    dd 0xee05c010, 0x0000005a, 0x00024010    ; 014f4: global_load_b128 v[90:93], v16, s[16:17] offset:576
    dd 0xee05c010, 0x0000005e, 0x00022010    ; 01500: global_load_b128 v[94:97], v16, s[16:17] offset:544
    dd 0xee05c010, 0x00000062, 0x00026010    ; 0150c: global_load_b128 v[98:101], v16, s[16:17] offset:608
    dd 0xee05c010, 0x00000066, 0x00020011    ; 01518: global_load_b128 v[102:105], v17, s[16:17] offset:512
    dd 0xee05c010, 0x0000006a, 0x00024011    ; 01524: global_load_b128 v[106:109], v17, s[16:17] offset:576
    dd 0xee05c010, 0x0000006e, 0x00022011    ; 01530: global_load_b128 v[110:113], v17, s[16:17] offset:544
    dd 0xee05c010, 0x00000072, 0x00026011    ; 0153c: global_load_b128 v[114:117], v17, s[16:17] offset:608
    dd 0xee05c008, 0x00000042, 0x0002800a    ; 01548: global_load_b128 v[66:69], v10, s[8:9] offset:640
    dd 0xee05c008, 0x00000046, 0x0002c00a    ; 01554: global_load_b128 v[70:73], v10, s[8:9] offset:704
    dd 0xee05c008, 0x0000004a, 0x0002a00a    ; 01560: global_load_b128 v[74:77], v10, s[8:9] offset:672
    dd 0xee05c008, 0x0000004e, 0x0002e00a    ; 0156c: global_load_b128 v[78:81], v10, s[8:9] offset:736
    dd 0xee05000a, 0x00000053, 0x0000140b    ; 01578: global_load_b32 v83, v11, s[10:11] offset:20
    dd 0xbfc00009    ; 01584: s_wait_loadcnt 0x9
    dd 0xcc350000, 0x0202ef52, 0xcc330022, 0x048aad32    ; 01588: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:101], v[34:41], v82, v119
    dd 0xbfc00005    ; 01598: s_wait_loadcnt 0x5
    dd 0xcc350000, 0x0202ef52, 0xcc33002a, 0x04aacd32    ; 0159c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[102:117], v[42:49], v82, v119
    dd 0x7ef20255    ; 015ac: v_mov_b32_e32 v121, s85
    dd 0xd6440079, 0x00e2f379    ; 015b0: v_perm_b32 v121, v121, v121, s56
    dd 0x7e000000    ; 015b8: v_nop
    dd 0x7e000000    ; 015bc: v_nop
    dd 0xbf880f9f    ; 015c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c00c, 0x00000056, 0x00028010    ; 015c4: global_load_b128 v[86:89], v16, s[12:13] offset:640
    dd 0xee05c00c, 0x0000005a, 0x0002c010    ; 015d0: global_load_b128 v[90:93], v16, s[12:13] offset:704
    dd 0xee05c00c, 0x0000005e, 0x0002a010    ; 015dc: global_load_b128 v[94:97], v16, s[12:13] offset:672
    dd 0xee05c00c, 0x00000062, 0x0002e010    ; 015e8: global_load_b128 v[98:101], v16, s[12:13] offset:736
    dd 0xee05c00c, 0x00000066, 0x00028011    ; 015f4: global_load_b128 v[102:105], v17, s[12:13] offset:640
    dd 0xee05c00c, 0x0000006a, 0x0002c011    ; 01600: global_load_b128 v[106:109], v17, s[12:13] offset:704
    dd 0xee05c00c, 0x0000006e, 0x0002a011    ; 0160c: global_load_b128 v[110:113], v17, s[12:13] offset:672
    dd 0xee05c00c, 0x00000072, 0x0002e011    ; 01618: global_load_b128 v[114:117], v17, s[12:13] offset:736
    dd 0xbfc00004    ; 01624: s_wait_loadcnt 0x4
    dd 0xd6440053, 0x00e2a753    ; 01628: v_perm_b32 v83, v83, v83, s56
    dd 0xcc350000, 0x0202f153, 0xcc330012, 0x044aad42    ; 01630: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[66:81], v[86:101], v[18:25], v83, v120
    dd 0xbfc00000    ; 01640: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202f153, 0xcc33001a, 0x046acd42    ; 01644: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[66:81], v[102:117], v[26:33], v83, v120
    dd 0x7e000000    ; 01654: v_nop
    dd 0x7e000000    ; 01658: v_nop
    dd 0x7e000000    ; 0165c: v_nop
    dd 0x7e000000    ; 01660: v_nop
    dd 0xbf880f9f    ; 01664: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00028010    ; 01668: global_load_b128 v[86:89], v16, s[16:17] offset:640
    dd 0xee05c010, 0x0000005a, 0x0002c010    ; 01674: global_load_b128 v[90:93], v16, s[16:17] offset:704
    dd 0xee05c010, 0x0000005e, 0x0002a010    ; 01680: global_load_b128 v[94:97], v16, s[16:17] offset:672
    dd 0xee05c010, 0x00000062, 0x0002e010    ; 0168c: global_load_b128 v[98:101], v16, s[16:17] offset:736
    dd 0xee05c010, 0x00000066, 0x00028011    ; 01698: global_load_b128 v[102:105], v17, s[16:17] offset:640
    dd 0xee05c010, 0x0000006a, 0x0002c011    ; 016a4: global_load_b128 v[106:109], v17, s[16:17] offset:704
    dd 0xee05c010, 0x0000006e, 0x0002a011    ; 016b0: global_load_b128 v[110:113], v17, s[16:17] offset:672
    dd 0xee05c010, 0x00000072, 0x0002e011    ; 016bc: global_load_b128 v[114:117], v17, s[16:17] offset:736
    dd 0xbfc00004    ; 016c8: s_wait_loadcnt 0x4
    dd 0xcc350000, 0x0202f353, 0xcc330022, 0x048aad42    ; 016cc: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[66:81], v[86:101], v[34:41], v83, v121
    dd 0xbfc00000    ; 016dc: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202f353, 0xcc33002a, 0x04aacd42    ; 016e0: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[66:81], v[102:117], v[42:49], v83, v121
    dd 0x7e000000    ; 016f0: v_nop
    dd 0x7e000000    ; 016f4: v_nop
    dd 0x7e000000    ; 016f8: v_nop
    dd 0x7e000000    ; 016fc: v_nop
    dd 0xbf880f9f    ; 01700: s_wait_alu depctr_va_vdst(0)
    dd 0xbf0a8403    ; 01704: s_cmp_lt_u32 s3, 4
    dd 0xbfa10065    ; 01708: s_cbranch_scc0 101
    dd 0xee05c008, 0x00000032, 0x0003000a    ; 0170c: global_load_b128 v[50:53], v10, s[8:9] offset:768
    dd 0xee05c008, 0x00000036, 0x0003400a    ; 01718: global_load_b128 v[54:57], v10, s[8:9] offset:832
    dd 0xee05c008, 0x0000003a, 0x0003200a    ; 01724: global_load_b128 v[58:61], v10, s[8:9] offset:800
    dd 0xee05c008, 0x0000003e, 0x0003600a    ; 01730: global_load_b128 v[62:65], v10, s[8:9] offset:864
    dd 0xee05000a, 0x00000052, 0x0000180b    ; 0173c: global_load_b32 v82, v11, s[10:11] offset:24
    dd 0xee05c00c, 0x00000056, 0x00030010    ; 01748: global_load_b128 v[86:89], v16, s[12:13] offset:768
    dd 0xee05c00c, 0x0000005a, 0x00034010    ; 01754: global_load_b128 v[90:93], v16, s[12:13] offset:832
    dd 0xee05c00c, 0x0000005e, 0x00032010    ; 01760: global_load_b128 v[94:97], v16, s[12:13] offset:800
    dd 0xee05c00c, 0x00000062, 0x00036010    ; 0176c: global_load_b128 v[98:101], v16, s[12:13] offset:864
    dd 0xee05c00c, 0x00000066, 0x00030011    ; 01778: global_load_b128 v[102:105], v17, s[12:13] offset:768
    dd 0xee05c00c, 0x0000006a, 0x00034011    ; 01784: global_load_b128 v[106:109], v17, s[12:13] offset:832
    dd 0xee05c00c, 0x0000006e, 0x00032011    ; 01790: global_load_b128 v[110:113], v17, s[12:13] offset:800
    dd 0xee05c00c, 0x00000072, 0x00036011    ; 0179c: global_load_b128 v[114:117], v17, s[12:13] offset:864
    dd 0x7eec0236    ; 017a8: v_mov_b32_e32 v118, s54
    dd 0xd6440076, 0x00e2ed76    ; 017ac: v_perm_b32 v118, v118, v118, s56
    dd 0x7eee0256    ; 017b4: v_mov_b32_e32 v119, s86
    dd 0xd6440077, 0x00e2ef77    ; 017b8: v_perm_b32 v119, v119, v119, s56
    dd 0xbfc00004    ; 017c0: s_wait_loadcnt 0x4
    dd 0xd6440052, 0x00e2a552    ; 017c4: v_perm_b32 v82, v82, v82, s56
    dd 0xcc350000, 0x0202ed52, 0xcc330012, 0x044aad32    ; 017cc: v_wmma_scale_f32_16x16x128_f8f6f4 v[18:25], v[50:65], v[86:101], v[18:25], v82, v118
    dd 0xbfc00000    ; 017dc: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ed52, 0xcc33001a, 0x046acd32    ; 017e0: v_wmma_scale_f32_16x16x128_f8f6f4 v[26:33], v[50:65], v[102:117], v[26:33], v82, v118
    dd 0x7e000000    ; 017f0: v_nop
    dd 0x7e000000    ; 017f4: v_nop
    dd 0x7e000000    ; 017f8: v_nop
    dd 0x7e000000    ; 017fc: v_nop
    dd 0xbf880f9f    ; 01800: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c010, 0x00000056, 0x00030010    ; 01804: global_load_b128 v[86:89], v16, s[16:17] offset:768
    dd 0xee05c010, 0x0000005a, 0x00034010    ; 01810: global_load_b128 v[90:93], v16, s[16:17] offset:832
    dd 0xee05c010, 0x0000005e, 0x00032010    ; 0181c: global_load_b128 v[94:97], v16, s[16:17] offset:800
    dd 0xee05c010, 0x00000062, 0x00036010    ; 01828: global_load_b128 v[98:101], v16, s[16:17] offset:864
    dd 0xee05c010, 0x00000066, 0x00030011    ; 01834: global_load_b128 v[102:105], v17, s[16:17] offset:768
    dd 0xee05c010, 0x0000006a, 0x00034011    ; 01840: global_load_b128 v[106:109], v17, s[16:17] offset:832
    dd 0xee05c010, 0x0000006e, 0x00032011    ; 0184c: global_load_b128 v[110:113], v17, s[16:17] offset:800
    dd 0xee05c010, 0x00000072, 0x00036011    ; 01858: global_load_b128 v[114:117], v17, s[16:17] offset:864
    dd 0xbfc00004    ; 01864: s_wait_loadcnt 0x4
    dd 0xcc350000, 0x0202ef52, 0xcc330022, 0x048aad32    ; 01868: v_wmma_scale_f32_16x16x128_f8f6f4 v[34:41], v[50:65], v[86:101], v[34:41], v82, v119
    dd 0xbfc00000    ; 01878: s_wait_loadcnt 0x0
    dd 0xcc350000, 0x0202ef52, 0xcc33002a, 0x04aacd32    ; 0187c: v_wmma_scale_f32_16x16x128_f8f6f4 v[42:49], v[50:65], v[102:117], v[42:49], v82, v119
    dd 0x7e000000    ; 0188c: v_nop
    dd 0x7e000000    ; 01890: v_nop
    dd 0x7e000000    ; 01894: v_nop
    dd 0x7e000000    ; 01898: v_nop
    dd 0xbf880f9f    ; 0189c: s_wait_alu depctr_va_vdst(0)
    dd 0x300a0084    ; 018a0: v_lshlrev_b32_e32 v5, 4, v0
    dd 0xbf068003    ; 018a4: s_cmp_eq_u32 s3, 0
    dd 0xbfa20018    ; 018a8: s_cbranch_scc1 24
    dd 0x80c48103    ; 018ac: s_sub_co_u32 s68, s3, 1
    dd 0x84448c44    ; 018b0: s_lshl_b32 s68, s68, 12
    dd 0x4a120a44    ; 018b4: v_add_nc_u32_e32 v9, s68, v5
    dd 0xbf880f9f    ; 018b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001209    ; 018bc: ds_store_b128 v9, v[18:21]
    dd 0xdb7c0200, 0x00001609    ; 018c4: ds_store_b128 v9, v[22:25] offset:512
    dd 0xdb7c0400, 0x00001a09    ; 018cc: ds_store_b128 v9, v[26:29] offset:1024
    dd 0xdb7c0600, 0x00001e09    ; 018d4: ds_store_b128 v9, v[30:33] offset:1536
    dd 0xdb7c0800, 0x00002209    ; 018dc: ds_store_b128 v9, v[34:37] offset:2048
    dd 0xdb7c0a00, 0x00002609    ; 018e4: ds_store_b128 v9, v[38:41] offset:2560
    dd 0xdb7c0c00, 0x00002a09    ; 018ec: ds_store_b128 v9, v[42:45] offset:3072
    dd 0xdb7c0e00, 0x00002e09    ; 018f4: ds_store_b128 v9, v[46:49] offset:3584
    dd 0xbfc60000    ; 018fc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01900: s_barrier_signal -1
    dd 0xbf94ffff    ; 01904: s_barrier_wait 0xffff
    dd 0xbfa005b0    ; 01908: s_branch 1456
    dd 0xbe804ec1    ; 0190c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01910: s_barrier_wait 0xffff
    dd 0xbf880f9f    ; 01914: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x32000005    ; 01918: ds_load_b128 v[50:53], v5
    dd 0xdbfc0200, 0x36000005    ; 01920: ds_load_b128 v[54:57], v5 offset:512
    dd 0xdbfc0400, 0x3a000005    ; 01928: ds_load_b128 v[58:61], v5 offset:1024
    dd 0xdbfc0600, 0x3e000005    ; 01930: ds_load_b128 v[62:65], v5 offset:1536
    dd 0xdbfc0800, 0x42000005    ; 01938: ds_load_b128 v[66:69], v5 offset:2048
    dd 0xdbfc0a00, 0x46000005    ; 01940: ds_load_b128 v[70:73], v5 offset:2560
    dd 0xdbfc0c00, 0x4a000005    ; 01948: ds_load_b128 v[74:77], v5 offset:3072
    dd 0xdbfc0e00, 0x4e000005    ; 01950: ds_load_b128 v[78:81], v5 offset:3584
    dd 0xbfc60000    ; 01958: s_wait_dscnt 0x0
    dd 0x06246512    ; 0195c: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 01960: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 01964: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 01968: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 0196c: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 01970: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 01974: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 01978: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 0197c: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 01980: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 01984: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 01988: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 0198c: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 01990: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 01994: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 01998: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 0199c: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 019a0: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 019a4: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 019a8: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 019ac: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 019b0: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 019b4: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 019b8: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 019bc: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 019c0: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 019c4: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 019c8: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 019cc: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 019d0: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 019d4: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 019d8: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 019dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x32000005    ; 019e0: ds_load_b128 v[50:53], v5 offset:4096
    dd 0xdbfc1200, 0x36000005    ; 019e8: ds_load_b128 v[54:57], v5 offset:4608
    dd 0xdbfc1400, 0x3a000005    ; 019f0: ds_load_b128 v[58:61], v5 offset:5120
    dd 0xdbfc1600, 0x3e000005    ; 019f8: ds_load_b128 v[62:65], v5 offset:5632
    dd 0xdbfc1800, 0x42000005    ; 01a00: ds_load_b128 v[66:69], v5 offset:6144
    dd 0xdbfc1a00, 0x46000005    ; 01a08: ds_load_b128 v[70:73], v5 offset:6656
    dd 0xdbfc1c00, 0x4a000005    ; 01a10: ds_load_b128 v[74:77], v5 offset:7168
    dd 0xdbfc1e00, 0x4e000005    ; 01a18: ds_load_b128 v[78:81], v5 offset:7680
    dd 0xbfc60000    ; 01a20: s_wait_dscnt 0x0
    dd 0x06246512    ; 01a24: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 01a28: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 01a2c: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 01a30: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 01a34: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 01a38: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 01a3c: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 01a40: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 01a44: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 01a48: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 01a4c: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 01a50: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 01a54: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 01a58: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 01a5c: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 01a60: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 01a64: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 01a68: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 01a6c: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 01a70: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 01a74: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 01a78: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 01a7c: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 01a80: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 01a84: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 01a88: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 01a8c: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 01a90: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 01a94: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 01a98: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 01a9c: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 01aa0: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 01aa4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2000, 0x32000005    ; 01aa8: ds_load_b128 v[50:53], v5 offset:8192
    dd 0xdbfc2200, 0x36000005    ; 01ab0: ds_load_b128 v[54:57], v5 offset:8704
    dd 0xdbfc2400, 0x3a000005    ; 01ab8: ds_load_b128 v[58:61], v5 offset:9216
    dd 0xdbfc2600, 0x3e000005    ; 01ac0: ds_load_b128 v[62:65], v5 offset:9728
    dd 0xdbfc2800, 0x42000005    ; 01ac8: ds_load_b128 v[66:69], v5 offset:10240
    dd 0xdbfc2a00, 0x46000005    ; 01ad0: ds_load_b128 v[70:73], v5 offset:10752
    dd 0xdbfc2c00, 0x4a000005    ; 01ad8: ds_load_b128 v[74:77], v5 offset:11264
    dd 0xdbfc2e00, 0x4e000005    ; 01ae0: ds_load_b128 v[78:81], v5 offset:11776
    dd 0xbfc60000    ; 01ae8: s_wait_dscnt 0x0
    dd 0x06246512    ; 01aec: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 01af0: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 01af4: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 01af8: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 01afc: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 01b00: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 01b04: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 01b08: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 01b0c: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 01b10: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 01b14: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 01b18: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 01b1c: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 01b20: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 01b24: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 01b28: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 01b2c: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 01b30: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 01b34: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 01b38: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 01b3c: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 01b40: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 01b44: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 01b48: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 01b4c: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 01b50: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 01b54: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 01b58: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 01b5c: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 01b60: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 01b64: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 01b68: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 01b6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc3000, 0x32000005    ; 01b70: ds_load_b128 v[50:53], v5 offset:12288
    dd 0xdbfc3200, 0x36000005    ; 01b78: ds_load_b128 v[54:57], v5 offset:12800
    dd 0xdbfc3400, 0x3a000005    ; 01b80: ds_load_b128 v[58:61], v5 offset:13312
    dd 0xdbfc3600, 0x3e000005    ; 01b88: ds_load_b128 v[62:65], v5 offset:13824
    dd 0xdbfc3800, 0x42000005    ; 01b90: ds_load_b128 v[66:69], v5 offset:14336
    dd 0xdbfc3a00, 0x46000005    ; 01b98: ds_load_b128 v[70:73], v5 offset:14848
    dd 0xdbfc3c00, 0x4a000005    ; 01ba0: ds_load_b128 v[74:77], v5 offset:15360
    dd 0xdbfc3e00, 0x4e000005    ; 01ba8: ds_load_b128 v[78:81], v5 offset:15872
    dd 0xbfc60000    ; 01bb0: s_wait_dscnt 0x0
    dd 0x06246512    ; 01bb4: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 01bb8: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 01bbc: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 01bc0: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 01bc4: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 01bc8: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 01bcc: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 01bd0: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 01bd4: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 01bd8: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 01bdc: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 01be0: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 01be4: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 01be8: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 01bec: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 01bf0: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 01bf4: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 01bf8: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 01bfc: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 01c00: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 01c04: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 01c08: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 01c0c: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 01c10: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 01c14: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 01c18: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 01c1c: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 01c20: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 01c24: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 01c28: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 01c2c: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 01c30: v_add_f32_e32 v49, v49, v81
    dd 0xbf880f9f    ; 01c34: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc4000, 0x32000005    ; 01c38: ds_load_b128 v[50:53], v5 offset:16384
    dd 0xdbfc4200, 0x36000005    ; 01c40: ds_load_b128 v[54:57], v5 offset:16896
    dd 0xdbfc4400, 0x3a000005    ; 01c48: ds_load_b128 v[58:61], v5 offset:17408
    dd 0xdbfc4600, 0x3e000005    ; 01c50: ds_load_b128 v[62:65], v5 offset:17920
    dd 0xdbfc4800, 0x42000005    ; 01c58: ds_load_b128 v[66:69], v5 offset:18432
    dd 0xdbfc4a00, 0x46000005    ; 01c60: ds_load_b128 v[70:73], v5 offset:18944
    dd 0xdbfc4c00, 0x4a000005    ; 01c68: ds_load_b128 v[74:77], v5 offset:19456
    dd 0xdbfc4e00, 0x4e000005    ; 01c70: ds_load_b128 v[78:81], v5 offset:19968
    dd 0xbfc60000    ; 01c78: s_wait_dscnt 0x0
    dd 0x06246512    ; 01c7c: v_add_f32_e32 v18, v18, v50
    dd 0x06266713    ; 01c80: v_add_f32_e32 v19, v19, v51
    dd 0x06286914    ; 01c84: v_add_f32_e32 v20, v20, v52
    dd 0x062a6b15    ; 01c88: v_add_f32_e32 v21, v21, v53
    dd 0x062c6d16    ; 01c8c: v_add_f32_e32 v22, v22, v54
    dd 0x062e6f17    ; 01c90: v_add_f32_e32 v23, v23, v55
    dd 0x06307118    ; 01c94: v_add_f32_e32 v24, v24, v56
    dd 0x06327319    ; 01c98: v_add_f32_e32 v25, v25, v57
    dd 0x0634751a    ; 01c9c: v_add_f32_e32 v26, v26, v58
    dd 0x0636771b    ; 01ca0: v_add_f32_e32 v27, v27, v59
    dd 0x0638791c    ; 01ca4: v_add_f32_e32 v28, v28, v60
    dd 0x063a7b1d    ; 01ca8: v_add_f32_e32 v29, v29, v61
    dd 0x063c7d1e    ; 01cac: v_add_f32_e32 v30, v30, v62
    dd 0x063e7f1f    ; 01cb0: v_add_f32_e32 v31, v31, v63
    dd 0x06408120    ; 01cb4: v_add_f32_e32 v32, v32, v64
    dd 0x06428321    ; 01cb8: v_add_f32_e32 v33, v33, v65
    dd 0x06448522    ; 01cbc: v_add_f32_e32 v34, v34, v66
    dd 0x06468723    ; 01cc0: v_add_f32_e32 v35, v35, v67
    dd 0x06488924    ; 01cc4: v_add_f32_e32 v36, v36, v68
    dd 0x064a8b25    ; 01cc8: v_add_f32_e32 v37, v37, v69
    dd 0x064c8d26    ; 01ccc: v_add_f32_e32 v38, v38, v70
    dd 0x064e8f27    ; 01cd0: v_add_f32_e32 v39, v39, v71
    dd 0x06509128    ; 01cd4: v_add_f32_e32 v40, v40, v72
    dd 0x06529329    ; 01cd8: v_add_f32_e32 v41, v41, v73
    dd 0x0654952a    ; 01cdc: v_add_f32_e32 v42, v42, v74
    dd 0x0656972b    ; 01ce0: v_add_f32_e32 v43, v43, v75
    dd 0x0658992c    ; 01ce4: v_add_f32_e32 v44, v44, v76
    dd 0x065a9b2d    ; 01ce8: v_add_f32_e32 v45, v45, v77
    dd 0x065c9d2e    ; 01cec: v_add_f32_e32 v46, v46, v78
    dd 0x065e9f2f    ; 01cf0: v_add_f32_e32 v47, v47, v79
    dd 0x0660a130    ; 01cf4: v_add_f32_e32 v48, v48, v80
    dd 0x0662a331    ; 01cf8: v_add_f32_e32 v49, v49, v81
    dd 0xbfa00000    ; 01cfc: s_branch 0
    dd 0xbebb0024    ; 01d00: s_mov_b32 s59, s36
    dd 0xbebc0025    ; 01d04: s_mov_b32 s60, s37
    dd 0x7ec80280    ; 01d08: v_mov_b32_e32 v100, 0
    dd 0x7eca02ff, 0x00007f7f    ; 01d0c: v_mov_b32_e32 v101, 0x7f7f
    dd 0xbeb90080    ; 01d14: s_mov_b32 s57, 0
    dd 0xbf06912e    ; 01d18: s_cmp_eq_u32 s46, 17
    dd 0xbfa10005    ; 01d1c: s_cbranch_scc0 5
    dd 0xbec400ff, 0x00000240    ; 01d20: s_mov_b32 s68, 0x240
    dd 0xbf06441c    ; 01d28: s_cmp_eq_u32 s28, s68
    dd 0xbfa10001    ; 01d2c: s_cbranch_scc0 1
    dd 0x8b398121    ; 01d30: s_and_b32 s57, s33, 1
    dd 0xbec000ff, 0x41200000    ; 01d34: s_mov_b32 s64, 0x41200000
    dd 0xbec100ff, 0xc1200000    ; 01d3c: s_mov_b32 s65, 0xc1200000
    dd 0xbec200ff, 0xbfb8aa3b    ; 01d44: s_mov_b32 s66, 0xbfb8aa3b
    dd 0xbec300ff, 0x00007fff    ; 01d4c: s_mov_b32 s67, 0x7fff
    dd 0xbec400ff, 0xffff0000    ; 01d54: s_mov_b32 s68, 0xffff0000
    dd 0xbec500ff, 0x7fffffff    ; 01d5c: s_mov_b32 s69, 0x7fffffff
    dd 0xbec600ff, 0x38d1b717    ; 01d64: s_mov_b32 s70, 0x38d1b717
    dd 0xbec700ff, 0x3b124925    ; 01d6c: s_mov_b32 s71, 0x3b124925
    dd 0xbec800ff, 0x007fffff    ; 01d74: s_mov_b32 s72, 0x7fffff
    dd 0xbec900ff, 0x000000fe    ; 01d7c: s_mov_b32 s73, 0xfe
    dd 0xbeca00ff, 0x43e00000    ; 01d84: s_mov_b32 s74, 0x43e00000
    dd 0xbecb00ff, 0xc3e00000    ; 01d8c: s_mov_b32 s75, 0xc3e00000
    dd 0x30c40483    ; 01d94: v_lshlrev_b32_e32 v98, 3, v2
    dd 0xd760004c, 0x02010108    ; 01d98: v_readlane_b32 s76, v8, 0
    dd 0xd760004d, 0x02011108    ; 01da0: v_readlane_b32 s77, v8, 8
    dd 0x7eb6024d    ; 01da8: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 01dac: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 01db0: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a242440    ; 01db4: v_min_num_f32_e32 v18, s64, v18
    dd 0x2a444440    ; 01db8: v_min_num_f32_e32 v34, s64, v34
    dd 0x2c444441    ; 01dbc: v_max_num_f32_e32 v34, s65, v34
    dd 0x10b62442    ; 01dc0: v_mul_f32_e32 v91, s66, v18
    dd 0x7eb64b5b    ; 01dc4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 01dc8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01dcc: v_rcp_f32_e32 v91, v91
    dd 0x1024b712    ; 01dd0: v_mul_f32_e32 v18, v18, v91
    dd 0x10244512    ; 01dd4: v_mul_f32_e32 v18, v18, v34
    dd 0x1024b512    ; 01dd8: v_mul_f32_e32 v18, v18, v90
    dd 0x32b62490    ; 01ddc: v_lshrrev_b32_e32 v91, 16, v18
    dd 0x36b6b681    ; 01de0: v_and_b32_e32 v91, 1, v91
    dd 0x4a242443    ; 01de4: v_add_nc_u32_e32 v18, s67, v18
    dd 0x4a24255b    ; 01de8: v_add_nc_u32_e32 v18, v91, v18
    dd 0x36242444    ; 01dec: v_and_b32_e32 v18, s68, v18
    dd 0x2a343440    ; 01df0: v_min_num_f32_e32 v26, s64, v26
    dd 0x2a545440    ; 01df4: v_min_num_f32_e32 v42, s64, v42
    dd 0x2c545441    ; 01df8: v_max_num_f32_e32 v42, s65, v42
    dd 0x10b63442    ; 01dfc: v_mul_f32_e32 v91, s66, v26
    dd 0x7eb64b5b    ; 01e00: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 01e04: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01e08: v_rcp_f32_e32 v91, v91
    dd 0x1034b71a    ; 01e0c: v_mul_f32_e32 v26, v26, v91
    dd 0x1034551a    ; 01e10: v_mul_f32_e32 v26, v26, v42
    dd 0x1034b51a    ; 01e14: v_mul_f32_e32 v26, v26, v90
    dd 0x32b63490    ; 01e18: v_lshrrev_b32_e32 v91, 16, v26
    dd 0x36b6b681    ; 01e1c: v_and_b32_e32 v91, 1, v91
    dd 0x4a343443    ; 01e20: v_add_nc_u32_e32 v26, s67, v26
    dd 0x4a34355b    ; 01e24: v_add_nc_u32_e32 v26, v91, v26
    dd 0x36343444    ; 01e28: v_and_b32_e32 v26, s68, v26
    dd 0x36b62445    ; 01e2c: v_and_b32_e32 v91, s69, v18
    dd 0x36b83445    ; 01e30: v_and_b32_e32 v92, s69, v26
    dd 0x2cb6b95b    ; 01e34: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 01e38: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 01e40: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 01e48: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 01e50: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 01e58: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 01e5c: v_mul_f32_e32 v93, s71, v93
    dd 0x3284ba97    ; 01e60: v_lshrrev_b32_e32 v66, 23, v93
    dd 0x36baba48    ; 01e64: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 01e68: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8481    ; 01e6c: v_add_nc_u32_e32 v93, 1, v66
    dd 0x0284bb42    ; 01e70: v_cndmask_b32_e32 v66, v66, v93, vcc_lo
    dd 0x7eba0281    ; 01e74: v_mov_b32_e32 v93, 1
    dd 0x7c928481    ; 01e78: v_cmp_lt_u32_e32 vcc_lo, 1, v66
    dd 0x0284855d    ; 01e7c: v_cndmask_b32_e32 v66, v93, v66, vcc_lo
    dd 0x7eba0249    ; 01e80: v_mov_b32_e32 v93, s73
    dd 0x7c928449    ; 01e84: v_cmp_lt_u32_e32 vcc_lo, s73, v66
    dd 0x0284bb42    ; 01e88: v_cndmask_b32_e32 v66, v66, v93, vcc_lo
    dd 0x4cb88449    ; 01e8c: v_sub_nc_u32_e32 v92, s73, v66
    dd 0x30b8b897    ; 01e90: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba255c    ; 01e94: v_mul_f32_e32 v93, v92, v18
    dd 0x2ababa4a    ; 01e98: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01e9c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01ea0: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01ea8: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01eb0: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690032, 0x0202bd5d    ; 01eb8: v_cvt_pk_fp8_f32 v50.l, v93, v94
    dd 0xd7694032, 0x0202c15f    ; 01ec0: v_cvt_pk_fp8_f32 v50.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba355c    ; 01ec8: v_mul_f32_e32 v93, v92, v26
    dd 0x2ababa4a    ; 01ecc: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 01ed0: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 01ed4: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 01edc: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 01ee4: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003a, 0x0202bd5d    ; 01eec: v_cvt_pk_fp8_f32 v58.l, v93, v94
    dd 0xd769403a, 0x0202c15f    ; 01ef4: v_cvt_pk_fp8_f32 v58.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c480    ; 01efc: v_add_nc_u32_e32 v97, 0, v98
    dd 0xd72c004a, 0x00003b61    ; 01f00: v_mul_lo_u32 v74, v97, s29
    dd 0x4a94034a    ; 01f08: v_add_nc_u32_e32 v74, v74, v1
    dd 0xd72c0052, 0x00003d61    ; 01f0c: v_mul_lo_u32 v82, v97, s30
    dd 0xbf0a3b81    ; 01f14: s_cmp_lt_u32 1, s59
    dd 0xbfa102a5    ; 01f18: s_cbranch_scc0 677
    dd 0xd760004c, 0x02010308    ; 01f1c: v_readlane_b32 s76, v8, 1
    dd 0xd760004d, 0x02011308    ; 01f24: v_readlane_b32 s77, v8, 9
    dd 0x7eb6024d    ; 01f2c: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 01f30: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 01f34: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a262640    ; 01f38: v_min_num_f32_e32 v19, s64, v19
    dd 0x2a464640    ; 01f3c: v_min_num_f32_e32 v35, s64, v35
    dd 0x2c464641    ; 01f40: v_max_num_f32_e32 v35, s65, v35
    dd 0x10b62642    ; 01f44: v_mul_f32_e32 v91, s66, v19
    dd 0x7eb64b5b    ; 01f48: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 01f4c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01f50: v_rcp_f32_e32 v91, v91
    dd 0x1026b713    ; 01f54: v_mul_f32_e32 v19, v19, v91
    dd 0x10264713    ; 01f58: v_mul_f32_e32 v19, v19, v35
    dd 0x1026b513    ; 01f5c: v_mul_f32_e32 v19, v19, v90
    dd 0x32b62690    ; 01f60: v_lshrrev_b32_e32 v91, 16, v19
    dd 0x36b6b681    ; 01f64: v_and_b32_e32 v91, 1, v91
    dd 0x4a262643    ; 01f68: v_add_nc_u32_e32 v19, s67, v19
    dd 0x4a26275b    ; 01f6c: v_add_nc_u32_e32 v19, v91, v19
    dd 0x36262644    ; 01f70: v_and_b32_e32 v19, s68, v19
    dd 0x2a363640    ; 01f74: v_min_num_f32_e32 v27, s64, v27
    dd 0x2a565640    ; 01f78: v_min_num_f32_e32 v43, s64, v43
    dd 0x2c565641    ; 01f7c: v_max_num_f32_e32 v43, s65, v43
    dd 0x10b63642    ; 01f80: v_mul_f32_e32 v91, s66, v27
    dd 0x7eb64b5b    ; 01f84: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 01f88: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 01f8c: v_rcp_f32_e32 v91, v91
    dd 0x1036b71b    ; 01f90: v_mul_f32_e32 v27, v27, v91
    dd 0x1036571b    ; 01f94: v_mul_f32_e32 v27, v27, v43
    dd 0x1036b51b    ; 01f98: v_mul_f32_e32 v27, v27, v90
    dd 0x32b63690    ; 01f9c: v_lshrrev_b32_e32 v91, 16, v27
    dd 0x36b6b681    ; 01fa0: v_and_b32_e32 v91, 1, v91
    dd 0x4a363643    ; 01fa4: v_add_nc_u32_e32 v27, s67, v27
    dd 0x4a36375b    ; 01fa8: v_add_nc_u32_e32 v27, v91, v27
    dd 0x36363644    ; 01fac: v_and_b32_e32 v27, s68, v27
    dd 0x36b62645    ; 01fb0: v_and_b32_e32 v91, s69, v19
    dd 0x36b83645    ; 01fb4: v_and_b32_e32 v92, s69, v27
    dd 0x2cb6b95b    ; 01fb8: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 01fbc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 01fc4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 01fcc: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 01fd4: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 01fdc: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 01fe0: v_mul_f32_e32 v93, s71, v93
    dd 0x3286ba97    ; 01fe4: v_lshrrev_b32_e32 v67, 23, v93
    dd 0x36baba48    ; 01fe8: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 01fec: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8681    ; 01ff0: v_add_nc_u32_e32 v93, 1, v67
    dd 0x0286bb43    ; 01ff4: v_cndmask_b32_e32 v67, v67, v93, vcc_lo
    dd 0x7eba0281    ; 01ff8: v_mov_b32_e32 v93, 1
    dd 0x7c928681    ; 01ffc: v_cmp_lt_u32_e32 vcc_lo, 1, v67
    dd 0x0286875d    ; 02000: v_cndmask_b32_e32 v67, v93, v67, vcc_lo
    dd 0x7eba0249    ; 02004: v_mov_b32_e32 v93, s73
    dd 0x7c928649    ; 02008: v_cmp_lt_u32_e32 vcc_lo, s73, v67
    dd 0x0286bb43    ; 0200c: v_cndmask_b32_e32 v67, v67, v93, vcc_lo
    dd 0x4cb88649    ; 02010: v_sub_nc_u32_e32 v92, s73, v67
    dd 0x30b8b897    ; 02014: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba275c    ; 02018: v_mul_f32_e32 v93, v92, v19
    dd 0x2ababa4a    ; 0201c: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 02020: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 02024: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 0202c: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 02034: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690033, 0x0202bd5d    ; 0203c: v_cvt_pk_fp8_f32 v51.l, v93, v94
    dd 0xd7694033, 0x0202c15f    ; 02044: v_cvt_pk_fp8_f32 v51.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba375c    ; 0204c: v_mul_f32_e32 v93, v92, v27
    dd 0x2ababa4a    ; 02050: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 02054: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 02058: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 02060: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 02068: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003b, 0x0202bd5d    ; 02070: v_cvt_pk_fp8_f32 v59.l, v93, v94
    dd 0xd769403b, 0x0202c15f    ; 02078: v_cvt_pk_fp8_f32 v59.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c481    ; 02080: v_add_nc_u32_e32 v97, 1, v98
    dd 0xd72c004b, 0x00003b61    ; 02084: v_mul_lo_u32 v75, v97, s29
    dd 0x4a96034b    ; 0208c: v_add_nc_u32_e32 v75, v75, v1
    dd 0xd72c0053, 0x00003d61    ; 02090: v_mul_lo_u32 v83, v97, s30
    dd 0xbf0a3b82    ; 02098: s_cmp_lt_u32 2, s59
    dd 0xbfa10244    ; 0209c: s_cbranch_scc0 580
    dd 0xd760004c, 0x02010508    ; 020a0: v_readlane_b32 s76, v8, 2
    dd 0xd760004d, 0x02011508    ; 020a8: v_readlane_b32 s77, v8, 10
    dd 0x7eb6024d    ; 020b0: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 020b4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 020b8: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a282840    ; 020bc: v_min_num_f32_e32 v20, s64, v20
    dd 0x2a484840    ; 020c0: v_min_num_f32_e32 v36, s64, v36
    dd 0x2c484841    ; 020c4: v_max_num_f32_e32 v36, s65, v36
    dd 0x10b62842    ; 020c8: v_mul_f32_e32 v91, s66, v20
    dd 0x7eb64b5b    ; 020cc: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 020d0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 020d4: v_rcp_f32_e32 v91, v91
    dd 0x1028b714    ; 020d8: v_mul_f32_e32 v20, v20, v91
    dd 0x10284914    ; 020dc: v_mul_f32_e32 v20, v20, v36
    dd 0x1028b514    ; 020e0: v_mul_f32_e32 v20, v20, v90
    dd 0x32b62890    ; 020e4: v_lshrrev_b32_e32 v91, 16, v20
    dd 0x36b6b681    ; 020e8: v_and_b32_e32 v91, 1, v91
    dd 0x4a282843    ; 020ec: v_add_nc_u32_e32 v20, s67, v20
    dd 0x4a28295b    ; 020f0: v_add_nc_u32_e32 v20, v91, v20
    dd 0x36282844    ; 020f4: v_and_b32_e32 v20, s68, v20
    dd 0x2a383840    ; 020f8: v_min_num_f32_e32 v28, s64, v28
    dd 0x2a585840    ; 020fc: v_min_num_f32_e32 v44, s64, v44
    dd 0x2c585841    ; 02100: v_max_num_f32_e32 v44, s65, v44
    dd 0x10b63842    ; 02104: v_mul_f32_e32 v91, s66, v28
    dd 0x7eb64b5b    ; 02108: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0210c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02110: v_rcp_f32_e32 v91, v91
    dd 0x1038b71c    ; 02114: v_mul_f32_e32 v28, v28, v91
    dd 0x1038591c    ; 02118: v_mul_f32_e32 v28, v28, v44
    dd 0x1038b51c    ; 0211c: v_mul_f32_e32 v28, v28, v90
    dd 0x32b63890    ; 02120: v_lshrrev_b32_e32 v91, 16, v28
    dd 0x36b6b681    ; 02124: v_and_b32_e32 v91, 1, v91
    dd 0x4a383843    ; 02128: v_add_nc_u32_e32 v28, s67, v28
    dd 0x4a38395b    ; 0212c: v_add_nc_u32_e32 v28, v91, v28
    dd 0x36383844    ; 02130: v_and_b32_e32 v28, s68, v28
    dd 0x36b62845    ; 02134: v_and_b32_e32 v91, s69, v20
    dd 0x36b83845    ; 02138: v_and_b32_e32 v92, s69, v28
    dd 0x2cb6b95b    ; 0213c: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 02140: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 02148: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 02150: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 02158: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 02160: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 02164: v_mul_f32_e32 v93, s71, v93
    dd 0x3288ba97    ; 02168: v_lshrrev_b32_e32 v68, 23, v93
    dd 0x36baba48    ; 0216c: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 02170: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8881    ; 02174: v_add_nc_u32_e32 v93, 1, v68
    dd 0x0288bb44    ; 02178: v_cndmask_b32_e32 v68, v68, v93, vcc_lo
    dd 0x7eba0281    ; 0217c: v_mov_b32_e32 v93, 1
    dd 0x7c928881    ; 02180: v_cmp_lt_u32_e32 vcc_lo, 1, v68
    dd 0x0288895d    ; 02184: v_cndmask_b32_e32 v68, v93, v68, vcc_lo
    dd 0x7eba0249    ; 02188: v_mov_b32_e32 v93, s73
    dd 0x7c928849    ; 0218c: v_cmp_lt_u32_e32 vcc_lo, s73, v68
    dd 0x0288bb44    ; 02190: v_cndmask_b32_e32 v68, v68, v93, vcc_lo
    dd 0x4cb88849    ; 02194: v_sub_nc_u32_e32 v92, s73, v68
    dd 0x30b8b897    ; 02198: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba295c    ; 0219c: v_mul_f32_e32 v93, v92, v20
    dd 0x2ababa4a    ; 021a0: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 021a4: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 021a8: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 021b0: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 021b8: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690034, 0x0202bd5d    ; 021c0: v_cvt_pk_fp8_f32 v52.l, v93, v94
    dd 0xd7694034, 0x0202c15f    ; 021c8: v_cvt_pk_fp8_f32 v52.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba395c    ; 021d0: v_mul_f32_e32 v93, v92, v28
    dd 0x2ababa4a    ; 021d4: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 021d8: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 021dc: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 021e4: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 021ec: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003c, 0x0202bd5d    ; 021f4: v_cvt_pk_fp8_f32 v60.l, v93, v94
    dd 0xd769403c, 0x0202c15f    ; 021fc: v_cvt_pk_fp8_f32 v60.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c482    ; 02204: v_add_nc_u32_e32 v97, 2, v98
    dd 0xd72c004c, 0x00003b61    ; 02208: v_mul_lo_u32 v76, v97, s29
    dd 0x4a98034c    ; 02210: v_add_nc_u32_e32 v76, v76, v1
    dd 0xd72c0054, 0x00003d61    ; 02214: v_mul_lo_u32 v84, v97, s30
    dd 0xbf0a3b83    ; 0221c: s_cmp_lt_u32 3, s59
    dd 0xbfa101e3    ; 02220: s_cbranch_scc0 483
    dd 0xd760004c, 0x02010708    ; 02224: v_readlane_b32 s76, v8, 3
    dd 0xd760004d, 0x02011708    ; 0222c: v_readlane_b32 s77, v8, 11
    dd 0x7eb6024d    ; 02234: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 02238: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 0223c: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2a2a40    ; 02240: v_min_num_f32_e32 v21, s64, v21
    dd 0x2a4a4a40    ; 02244: v_min_num_f32_e32 v37, s64, v37
    dd 0x2c4a4a41    ; 02248: v_max_num_f32_e32 v37, s65, v37
    dd 0x10b62a42    ; 0224c: v_mul_f32_e32 v91, s66, v21
    dd 0x7eb64b5b    ; 02250: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 02254: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02258: v_rcp_f32_e32 v91, v91
    dd 0x102ab715    ; 0225c: v_mul_f32_e32 v21, v21, v91
    dd 0x102a4b15    ; 02260: v_mul_f32_e32 v21, v21, v37
    dd 0x102ab515    ; 02264: v_mul_f32_e32 v21, v21, v90
    dd 0x32b62a90    ; 02268: v_lshrrev_b32_e32 v91, 16, v21
    dd 0x36b6b681    ; 0226c: v_and_b32_e32 v91, 1, v91
    dd 0x4a2a2a43    ; 02270: v_add_nc_u32_e32 v21, s67, v21
    dd 0x4a2a2b5b    ; 02274: v_add_nc_u32_e32 v21, v91, v21
    dd 0x362a2a44    ; 02278: v_and_b32_e32 v21, s68, v21
    dd 0x2a3a3a40    ; 0227c: v_min_num_f32_e32 v29, s64, v29
    dd 0x2a5a5a40    ; 02280: v_min_num_f32_e32 v45, s64, v45
    dd 0x2c5a5a41    ; 02284: v_max_num_f32_e32 v45, s65, v45
    dd 0x10b63a42    ; 02288: v_mul_f32_e32 v91, s66, v29
    dd 0x7eb64b5b    ; 0228c: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 02290: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02294: v_rcp_f32_e32 v91, v91
    dd 0x103ab71d    ; 02298: v_mul_f32_e32 v29, v29, v91
    dd 0x103a5b1d    ; 0229c: v_mul_f32_e32 v29, v29, v45
    dd 0x103ab51d    ; 022a0: v_mul_f32_e32 v29, v29, v90
    dd 0x32b63a90    ; 022a4: v_lshrrev_b32_e32 v91, 16, v29
    dd 0x36b6b681    ; 022a8: v_and_b32_e32 v91, 1, v91
    dd 0x4a3a3a43    ; 022ac: v_add_nc_u32_e32 v29, s67, v29
    dd 0x4a3a3b5b    ; 022b0: v_add_nc_u32_e32 v29, v91, v29
    dd 0x363a3a44    ; 022b4: v_and_b32_e32 v29, s68, v29
    dd 0x36b62a45    ; 022b8: v_and_b32_e32 v91, s69, v21
    dd 0x36b83a45    ; 022bc: v_and_b32_e32 v92, s69, v29
    dd 0x2cb6b95b    ; 022c0: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 022c4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 022cc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 022d4: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 022dc: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 022e4: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 022e8: v_mul_f32_e32 v93, s71, v93
    dd 0x328aba97    ; 022ec: v_lshrrev_b32_e32 v69, 23, v93
    dd 0x36baba48    ; 022f0: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 022f4: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8a81    ; 022f8: v_add_nc_u32_e32 v93, 1, v69
    dd 0x028abb45    ; 022fc: v_cndmask_b32_e32 v69, v69, v93, vcc_lo
    dd 0x7eba0281    ; 02300: v_mov_b32_e32 v93, 1
    dd 0x7c928a81    ; 02304: v_cmp_lt_u32_e32 vcc_lo, 1, v69
    dd 0x028a8b5d    ; 02308: v_cndmask_b32_e32 v69, v93, v69, vcc_lo
    dd 0x7eba0249    ; 0230c: v_mov_b32_e32 v93, s73
    dd 0x7c928a49    ; 02310: v_cmp_lt_u32_e32 vcc_lo, s73, v69
    dd 0x028abb45    ; 02314: v_cndmask_b32_e32 v69, v69, v93, vcc_lo
    dd 0x4cb88a49    ; 02318: v_sub_nc_u32_e32 v92, s73, v69
    dd 0x30b8b897    ; 0231c: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2b5c    ; 02320: v_mul_f32_e32 v93, v92, v21
    dd 0x2ababa4a    ; 02324: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 02328: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 0232c: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 02334: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 0233c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690035, 0x0202bd5d    ; 02344: v_cvt_pk_fp8_f32 v53.l, v93, v94
    dd 0xd7694035, 0x0202c15f    ; 0234c: v_cvt_pk_fp8_f32 v53.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3b5c    ; 02354: v_mul_f32_e32 v93, v92, v29
    dd 0x2ababa4a    ; 02358: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 0235c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 02360: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 02368: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 02370: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003d, 0x0202bd5d    ; 02378: v_cvt_pk_fp8_f32 v61.l, v93, v94
    dd 0xd769403d, 0x0202c15f    ; 02380: v_cvt_pk_fp8_f32 v61.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c483    ; 02388: v_add_nc_u32_e32 v97, 3, v98
    dd 0xd72c004d, 0x00003b61    ; 0238c: v_mul_lo_u32 v77, v97, s29
    dd 0x4a9a034d    ; 02394: v_add_nc_u32_e32 v77, v77, v1
    dd 0xd72c0055, 0x00003d61    ; 02398: v_mul_lo_u32 v85, v97, s30
    dd 0xbf0a3b84    ; 023a0: s_cmp_lt_u32 4, s59
    dd 0xbfa10182    ; 023a4: s_cbranch_scc0 386
    dd 0xd760004c, 0x02010908    ; 023a8: v_readlane_b32 s76, v8, 4
    dd 0xd760004d, 0x02011908    ; 023b0: v_readlane_b32 s77, v8, 12
    dd 0x7eb6024d    ; 023b8: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 023bc: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 023c0: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2c2c40    ; 023c4: v_min_num_f32_e32 v22, s64, v22
    dd 0x2a4c4c40    ; 023c8: v_min_num_f32_e32 v38, s64, v38
    dd 0x2c4c4c41    ; 023cc: v_max_num_f32_e32 v38, s65, v38
    dd 0x10b62c42    ; 023d0: v_mul_f32_e32 v91, s66, v22
    dd 0x7eb64b5b    ; 023d4: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 023d8: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 023dc: v_rcp_f32_e32 v91, v91
    dd 0x102cb716    ; 023e0: v_mul_f32_e32 v22, v22, v91
    dd 0x102c4d16    ; 023e4: v_mul_f32_e32 v22, v22, v38
    dd 0x102cb516    ; 023e8: v_mul_f32_e32 v22, v22, v90
    dd 0x32b62c90    ; 023ec: v_lshrrev_b32_e32 v91, 16, v22
    dd 0x36b6b681    ; 023f0: v_and_b32_e32 v91, 1, v91
    dd 0x4a2c2c43    ; 023f4: v_add_nc_u32_e32 v22, s67, v22
    dd 0x4a2c2d5b    ; 023f8: v_add_nc_u32_e32 v22, v91, v22
    dd 0x362c2c44    ; 023fc: v_and_b32_e32 v22, s68, v22
    dd 0x2a3c3c40    ; 02400: v_min_num_f32_e32 v30, s64, v30
    dd 0x2a5c5c40    ; 02404: v_min_num_f32_e32 v46, s64, v46
    dd 0x2c5c5c41    ; 02408: v_max_num_f32_e32 v46, s65, v46
    dd 0x10b63c42    ; 0240c: v_mul_f32_e32 v91, s66, v30
    dd 0x7eb64b5b    ; 02410: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 02414: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02418: v_rcp_f32_e32 v91, v91
    dd 0x103cb71e    ; 0241c: v_mul_f32_e32 v30, v30, v91
    dd 0x103c5d1e    ; 02420: v_mul_f32_e32 v30, v30, v46
    dd 0x103cb51e    ; 02424: v_mul_f32_e32 v30, v30, v90
    dd 0x32b63c90    ; 02428: v_lshrrev_b32_e32 v91, 16, v30
    dd 0x36b6b681    ; 0242c: v_and_b32_e32 v91, 1, v91
    dd 0x4a3c3c43    ; 02430: v_add_nc_u32_e32 v30, s67, v30
    dd 0x4a3c3d5b    ; 02434: v_add_nc_u32_e32 v30, v91, v30
    dd 0x363c3c44    ; 02438: v_and_b32_e32 v30, s68, v30
    dd 0x36b62c45    ; 0243c: v_and_b32_e32 v91, s69, v22
    dd 0x36b83c45    ; 02440: v_and_b32_e32 v92, s69, v30
    dd 0x2cb6b95b    ; 02444: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 02448: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 02450: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 02458: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 02460: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 02468: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 0246c: v_mul_f32_e32 v93, s71, v93
    dd 0x328cba97    ; 02470: v_lshrrev_b32_e32 v70, 23, v93
    dd 0x36baba48    ; 02474: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 02478: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8c81    ; 0247c: v_add_nc_u32_e32 v93, 1, v70
    dd 0x028cbb46    ; 02480: v_cndmask_b32_e32 v70, v70, v93, vcc_lo
    dd 0x7eba0281    ; 02484: v_mov_b32_e32 v93, 1
    dd 0x7c928c81    ; 02488: v_cmp_lt_u32_e32 vcc_lo, 1, v70
    dd 0x028c8d5d    ; 0248c: v_cndmask_b32_e32 v70, v93, v70, vcc_lo
    dd 0x7eba0249    ; 02490: v_mov_b32_e32 v93, s73
    dd 0x7c928c49    ; 02494: v_cmp_lt_u32_e32 vcc_lo, s73, v70
    dd 0x028cbb46    ; 02498: v_cndmask_b32_e32 v70, v70, v93, vcc_lo
    dd 0x4cb88c49    ; 0249c: v_sub_nc_u32_e32 v92, s73, v70
    dd 0x30b8b897    ; 024a0: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2d5c    ; 024a4: v_mul_f32_e32 v93, v92, v22
    dd 0x2ababa4a    ; 024a8: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 024ac: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 024b0: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 024b8: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 024c0: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690036, 0x0202bd5d    ; 024c8: v_cvt_pk_fp8_f32 v54.l, v93, v94
    dd 0xd7694036, 0x0202c15f    ; 024d0: v_cvt_pk_fp8_f32 v54.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3d5c    ; 024d8: v_mul_f32_e32 v93, v92, v30
    dd 0x2ababa4a    ; 024dc: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 024e0: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 024e4: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 024ec: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 024f4: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003e, 0x0202bd5d    ; 024fc: v_cvt_pk_fp8_f32 v62.l, v93, v94
    dd 0xd769403e, 0x0202c15f    ; 02504: v_cvt_pk_fp8_f32 v62.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c484    ; 0250c: v_add_nc_u32_e32 v97, 4, v98
    dd 0xd72c004e, 0x00003b61    ; 02510: v_mul_lo_u32 v78, v97, s29
    dd 0x4a9c034e    ; 02518: v_add_nc_u32_e32 v78, v78, v1
    dd 0xd72c0056, 0x00003d61    ; 0251c: v_mul_lo_u32 v86, v97, s30
    dd 0xbf0a3b85    ; 02524: s_cmp_lt_u32 5, s59
    dd 0xbfa10121    ; 02528: s_cbranch_scc0 289
    dd 0xd760004c, 0x02010b08    ; 0252c: v_readlane_b32 s76, v8, 5
    dd 0xd760004d, 0x02011b08    ; 02534: v_readlane_b32 s77, v8, 13
    dd 0x7eb6024d    ; 0253c: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 02540: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 02544: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a2e2e40    ; 02548: v_min_num_f32_e32 v23, s64, v23
    dd 0x2a4e4e40    ; 0254c: v_min_num_f32_e32 v39, s64, v39
    dd 0x2c4e4e41    ; 02550: v_max_num_f32_e32 v39, s65, v39
    dd 0x10b62e42    ; 02554: v_mul_f32_e32 v91, s66, v23
    dd 0x7eb64b5b    ; 02558: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0255c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02560: v_rcp_f32_e32 v91, v91
    dd 0x102eb717    ; 02564: v_mul_f32_e32 v23, v23, v91
    dd 0x102e4f17    ; 02568: v_mul_f32_e32 v23, v23, v39
    dd 0x102eb517    ; 0256c: v_mul_f32_e32 v23, v23, v90
    dd 0x32b62e90    ; 02570: v_lshrrev_b32_e32 v91, 16, v23
    dd 0x36b6b681    ; 02574: v_and_b32_e32 v91, 1, v91
    dd 0x4a2e2e43    ; 02578: v_add_nc_u32_e32 v23, s67, v23
    dd 0x4a2e2f5b    ; 0257c: v_add_nc_u32_e32 v23, v91, v23
    dd 0x362e2e44    ; 02580: v_and_b32_e32 v23, s68, v23
    dd 0x2a3e3e40    ; 02584: v_min_num_f32_e32 v31, s64, v31
    dd 0x2a5e5e40    ; 02588: v_min_num_f32_e32 v47, s64, v47
    dd 0x2c5e5e41    ; 0258c: v_max_num_f32_e32 v47, s65, v47
    dd 0x10b63e42    ; 02590: v_mul_f32_e32 v91, s66, v31
    dd 0x7eb64b5b    ; 02594: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 02598: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 0259c: v_rcp_f32_e32 v91, v91
    dd 0x103eb71f    ; 025a0: v_mul_f32_e32 v31, v31, v91
    dd 0x103e5f1f    ; 025a4: v_mul_f32_e32 v31, v31, v47
    dd 0x103eb51f    ; 025a8: v_mul_f32_e32 v31, v31, v90
    dd 0x32b63e90    ; 025ac: v_lshrrev_b32_e32 v91, 16, v31
    dd 0x36b6b681    ; 025b0: v_and_b32_e32 v91, 1, v91
    dd 0x4a3e3e43    ; 025b4: v_add_nc_u32_e32 v31, s67, v31
    dd 0x4a3e3f5b    ; 025b8: v_add_nc_u32_e32 v31, v91, v31
    dd 0x363e3e44    ; 025bc: v_and_b32_e32 v31, s68, v31
    dd 0x36b62e45    ; 025c0: v_and_b32_e32 v91, s69, v23
    dd 0x36b83e45    ; 025c4: v_and_b32_e32 v92, s69, v31
    dd 0x2cb6b95b    ; 025c8: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 025cc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 025d4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 025dc: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 025e4: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 025ec: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 025f0: v_mul_f32_e32 v93, s71, v93
    dd 0x328eba97    ; 025f4: v_lshrrev_b32_e32 v71, 23, v93
    dd 0x36baba48    ; 025f8: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 025fc: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba8e81    ; 02600: v_add_nc_u32_e32 v93, 1, v71
    dd 0x028ebb47    ; 02604: v_cndmask_b32_e32 v71, v71, v93, vcc_lo
    dd 0x7eba0281    ; 02608: v_mov_b32_e32 v93, 1
    dd 0x7c928e81    ; 0260c: v_cmp_lt_u32_e32 vcc_lo, 1, v71
    dd 0x028e8f5d    ; 02610: v_cndmask_b32_e32 v71, v93, v71, vcc_lo
    dd 0x7eba0249    ; 02614: v_mov_b32_e32 v93, s73
    dd 0x7c928e49    ; 02618: v_cmp_lt_u32_e32 vcc_lo, s73, v71
    dd 0x028ebb47    ; 0261c: v_cndmask_b32_e32 v71, v71, v93, vcc_lo
    dd 0x4cb88e49    ; 02620: v_sub_nc_u32_e32 v92, s73, v71
    dd 0x30b8b897    ; 02624: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba2f5c    ; 02628: v_mul_f32_e32 v93, v92, v23
    dd 0x2ababa4a    ; 0262c: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 02630: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 02634: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 0263c: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 02644: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690037, 0x0202bd5d    ; 0264c: v_cvt_pk_fp8_f32 v55.l, v93, v94
    dd 0xd7694037, 0x0202c15f    ; 02654: v_cvt_pk_fp8_f32 v55.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba3f5c    ; 0265c: v_mul_f32_e32 v93, v92, v31
    dd 0x2ababa4a    ; 02660: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 02664: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 02668: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 02670: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 02678: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd769003f, 0x0202bd5d    ; 02680: v_cvt_pk_fp8_f32 v63.l, v93, v94
    dd 0xd769403f, 0x0202c15f    ; 02688: v_cvt_pk_fp8_f32 v63.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c485    ; 02690: v_add_nc_u32_e32 v97, 5, v98
    dd 0xd72c004f, 0x00003b61    ; 02694: v_mul_lo_u32 v79, v97, s29
    dd 0x4a9e034f    ; 0269c: v_add_nc_u32_e32 v79, v79, v1
    dd 0xd72c0057, 0x00003d61    ; 026a0: v_mul_lo_u32 v87, v97, s30
    dd 0xbf0a3b86    ; 026a8: s_cmp_lt_u32 6, s59
    dd 0xbfa100c0    ; 026ac: s_cbranch_scc0 192
    dd 0xd760004c, 0x02010d08    ; 026b0: v_readlane_b32 s76, v8, 6
    dd 0xd760004d, 0x02011d08    ; 026b8: v_readlane_b32 s77, v8, 14
    dd 0x7eb6024d    ; 026c0: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 026c4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 026c8: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a303040    ; 026cc: v_min_num_f32_e32 v24, s64, v24
    dd 0x2a505040    ; 026d0: v_min_num_f32_e32 v40, s64, v40
    dd 0x2c505041    ; 026d4: v_max_num_f32_e32 v40, s65, v40
    dd 0x10b63042    ; 026d8: v_mul_f32_e32 v91, s66, v24
    dd 0x7eb64b5b    ; 026dc: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 026e0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 026e4: v_rcp_f32_e32 v91, v91
    dd 0x1030b718    ; 026e8: v_mul_f32_e32 v24, v24, v91
    dd 0x10305118    ; 026ec: v_mul_f32_e32 v24, v24, v40
    dd 0x1030b518    ; 026f0: v_mul_f32_e32 v24, v24, v90
    dd 0x32b63090    ; 026f4: v_lshrrev_b32_e32 v91, 16, v24
    dd 0x36b6b681    ; 026f8: v_and_b32_e32 v91, 1, v91
    dd 0x4a303043    ; 026fc: v_add_nc_u32_e32 v24, s67, v24
    dd 0x4a30315b    ; 02700: v_add_nc_u32_e32 v24, v91, v24
    dd 0x36303044    ; 02704: v_and_b32_e32 v24, s68, v24
    dd 0x2a404040    ; 02708: v_min_num_f32_e32 v32, s64, v32
    dd 0x2a606040    ; 0270c: v_min_num_f32_e32 v48, s64, v48
    dd 0x2c606041    ; 02710: v_max_num_f32_e32 v48, s65, v48
    dd 0x10b64042    ; 02714: v_mul_f32_e32 v91, s66, v32
    dd 0x7eb64b5b    ; 02718: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 0271c: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02720: v_rcp_f32_e32 v91, v91
    dd 0x1040b720    ; 02724: v_mul_f32_e32 v32, v32, v91
    dd 0x10406120    ; 02728: v_mul_f32_e32 v32, v32, v48
    dd 0x1040b520    ; 0272c: v_mul_f32_e32 v32, v32, v90
    dd 0x32b64090    ; 02730: v_lshrrev_b32_e32 v91, 16, v32
    dd 0x36b6b681    ; 02734: v_and_b32_e32 v91, 1, v91
    dd 0x4a404043    ; 02738: v_add_nc_u32_e32 v32, s67, v32
    dd 0x4a40415b    ; 0273c: v_add_nc_u32_e32 v32, v91, v32
    dd 0x36404044    ; 02740: v_and_b32_e32 v32, s68, v32
    dd 0x36b63045    ; 02744: v_and_b32_e32 v91, s69, v24
    dd 0x36b84045    ; 02748: v_and_b32_e32 v92, s69, v32
    dd 0x2cb6b95b    ; 0274c: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 02750: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 02758: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 02760: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 02768: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 02770: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 02774: v_mul_f32_e32 v93, s71, v93
    dd 0x3290ba97    ; 02778: v_lshrrev_b32_e32 v72, 23, v93
    dd 0x36baba48    ; 0277c: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 02780: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba9081    ; 02784: v_add_nc_u32_e32 v93, 1, v72
    dd 0x0290bb48    ; 02788: v_cndmask_b32_e32 v72, v72, v93, vcc_lo
    dd 0x7eba0281    ; 0278c: v_mov_b32_e32 v93, 1
    dd 0x7c929081    ; 02790: v_cmp_lt_u32_e32 vcc_lo, 1, v72
    dd 0x0290915d    ; 02794: v_cndmask_b32_e32 v72, v93, v72, vcc_lo
    dd 0x7eba0249    ; 02798: v_mov_b32_e32 v93, s73
    dd 0x7c929049    ; 0279c: v_cmp_lt_u32_e32 vcc_lo, s73, v72
    dd 0x0290bb48    ; 027a0: v_cndmask_b32_e32 v72, v72, v93, vcc_lo
    dd 0x4cb89049    ; 027a4: v_sub_nc_u32_e32 v92, s73, v72
    dd 0x30b8b897    ; 027a8: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba315c    ; 027ac: v_mul_f32_e32 v93, v92, v24
    dd 0x2ababa4a    ; 027b0: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 027b4: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 027b8: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 027c0: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 027c8: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690038, 0x0202bd5d    ; 027d0: v_cvt_pk_fp8_f32 v56.l, v93, v94
    dd 0xd7694038, 0x0202c15f    ; 027d8: v_cvt_pk_fp8_f32 v56.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba415c    ; 027e0: v_mul_f32_e32 v93, v92, v32
    dd 0x2ababa4a    ; 027e4: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 027e8: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 027ec: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 027f4: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 027fc: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690040, 0x0202bd5d    ; 02804: v_cvt_pk_fp8_f32 v64.l, v93, v94
    dd 0xd7694040, 0x0202c15f    ; 0280c: v_cvt_pk_fp8_f32 v64.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c486    ; 02814: v_add_nc_u32_e32 v97, 6, v98
    dd 0xd72c0050, 0x00003b61    ; 02818: v_mul_lo_u32 v80, v97, s29
    dd 0x4aa00350    ; 02820: v_add_nc_u32_e32 v80, v80, v1
    dd 0xd72c0058, 0x00003d61    ; 02824: v_mul_lo_u32 v88, v97, s30
    dd 0xbf0a3b87    ; 0282c: s_cmp_lt_u32 7, s59
    dd 0xbfa1005f    ; 02830: s_cbranch_scc0 95
    dd 0xd760004c, 0x02010f08    ; 02834: v_readlane_b32 s76, v8, 7
    dd 0xd760004d, 0x02011f08    ; 0283c: v_readlane_b32 s77, v8, 15
    dd 0x7eb6024d    ; 02844: v_mov_b32_e32 v91, s77
    dd 0x7c9a0480    ; 02848: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02b4b64c    ; 0284c: v_cndmask_b32_e32 v90, s76, v91, vcc_lo
    dd 0x2a323240    ; 02850: v_min_num_f32_e32 v25, s64, v25
    dd 0x2a525240    ; 02854: v_min_num_f32_e32 v41, s64, v41
    dd 0x2c525241    ; 02858: v_max_num_f32_e32 v41, s65, v41
    dd 0x10b63242    ; 0285c: v_mul_f32_e32 v91, s66, v25
    dd 0x7eb64b5b    ; 02860: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 02864: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 02868: v_rcp_f32_e32 v91, v91
    dd 0x1032b719    ; 0286c: v_mul_f32_e32 v25, v25, v91
    dd 0x10325319    ; 02870: v_mul_f32_e32 v25, v25, v41
    dd 0x1032b519    ; 02874: v_mul_f32_e32 v25, v25, v90
    dd 0x32b63290    ; 02878: v_lshrrev_b32_e32 v91, 16, v25
    dd 0x36b6b681    ; 0287c: v_and_b32_e32 v91, 1, v91
    dd 0x4a323243    ; 02880: v_add_nc_u32_e32 v25, s67, v25
    dd 0x4a32335b    ; 02884: v_add_nc_u32_e32 v25, v91, v25
    dd 0x36323244    ; 02888: v_and_b32_e32 v25, s68, v25
    dd 0x2a424240    ; 0288c: v_min_num_f32_e32 v33, s64, v33
    dd 0x2a626240    ; 02890: v_min_num_f32_e32 v49, s64, v49
    dd 0x2c626241    ; 02894: v_max_num_f32_e32 v49, s65, v49
    dd 0x10b64242    ; 02898: v_mul_f32_e32 v91, s66, v33
    dd 0x7eb64b5b    ; 0289c: v_exp_f32_e32 v91, v91
    dd 0x06b6b6f2    ; 028a0: v_add_f32_e32 v91, 1.0, v91
    dd 0x7eb6555b    ; 028a4: v_rcp_f32_e32 v91, v91
    dd 0x1042b721    ; 028a8: v_mul_f32_e32 v33, v33, v91
    dd 0x10426321    ; 028ac: v_mul_f32_e32 v33, v33, v49
    dd 0x1042b521    ; 028b0: v_mul_f32_e32 v33, v33, v90
    dd 0x32b64290    ; 028b4: v_lshrrev_b32_e32 v91, 16, v33
    dd 0x36b6b681    ; 028b8: v_and_b32_e32 v91, 1, v91
    dd 0x4a424243    ; 028bc: v_add_nc_u32_e32 v33, s67, v33
    dd 0x4a42435b    ; 028c0: v_add_nc_u32_e32 v33, v91, v33
    dd 0x36424244    ; 028c4: v_and_b32_e32 v33, s68, v33
    dd 0x36b63245    ; 028c8: v_and_b32_e32 v91, s69, v25
    dd 0x36b84245    ; 028cc: v_and_b32_e32 v92, s69, v33
    dd 0x2cb6b95b    ; 028d0: v_max_num_f32_e32 v91, v91, v92
    dd 0x2cb6b6fa, 0xff00b15b    ; 028d4: v_max_num_f32_dpp v91, v91, v91 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff004e5b    ; 028dc: v_max_num_f32_dpp v91, v91, v91 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01645b    ; 028e4: v_max_num_f32_dpp v91, v91, v91 row_xmask:4 row_mask:0xf bank_mask:0xf
    dd 0x2cb6b6fa, 0xff01685b    ; 028ec: v_max_num_f32_dpp v91, v91, v91 row_xmask:8 row_mask:0xf bank_mask:0xf
    dd 0x2cbab646    ; 028f4: v_max_num_f32_e32 v93, s70, v91
    dd 0x10baba47    ; 028f8: v_mul_f32_e32 v93, s71, v93
    dd 0x3292ba97    ; 028fc: v_lshrrev_b32_e32 v73, 23, v93
    dd 0x36baba48    ; 02900: v_and_b32_e32 v93, s72, v93
    dd 0x7c9aba80    ; 02904: v_cmp_ne_u32_e32 vcc_lo, 0, v93
    dd 0x4aba9281    ; 02908: v_add_nc_u32_e32 v93, 1, v73
    dd 0x0292bb49    ; 0290c: v_cndmask_b32_e32 v73, v73, v93, vcc_lo
    dd 0x7eba0281    ; 02910: v_mov_b32_e32 v93, 1
    dd 0x7c929281    ; 02914: v_cmp_lt_u32_e32 vcc_lo, 1, v73
    dd 0x0292935d    ; 02918: v_cndmask_b32_e32 v73, v93, v73, vcc_lo
    dd 0x7eba0249    ; 0291c: v_mov_b32_e32 v93, s73
    dd 0x7c929249    ; 02920: v_cmp_lt_u32_e32 vcc_lo, s73, v73
    dd 0x0292bb49    ; 02924: v_cndmask_b32_e32 v73, v73, v93, vcc_lo
    dd 0x4cb89249    ; 02928: v_sub_nc_u32_e32 v92, s73, v73
    dd 0x30b8b897    ; 0292c: v_lshlrev_b32_e32 v92, 23, v92
    dd 0x10ba335c    ; 02930: v_mul_f32_e32 v93, v92, v25
    dd 0x2ababa4a    ; 02934: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 02938: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 0293c: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 02944: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 0294c: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690039, 0x0202bd5d    ; 02954: v_cvt_pk_fp8_f32 v57.l, v93, v94
    dd 0xd7694039, 0x0202c15f    ; 0295c: v_cvt_pk_fp8_f32 v57.h, v95, v96 op_sel:[0,0,1]
    dd 0x10ba435c    ; 02964: v_mul_f32_e32 v93, v92, v33
    dd 0x2ababa4a    ; 02968: v_min_num_f32_e32 v93, s74, v93
    dd 0x2cbaba4b    ; 0296c: v_max_num_f32_e32 v93, s75, v93
    dd 0x7ebc02fa, 0xff00b15d    ; 02970: v_mov_b32_dpp v94, v93 quad_perm:[1,0,3,2] row_mask:0xf bank_mask:0xf
    dd 0x7ebe02fa, 0xff004e5d    ; 02978: v_mov_b32_dpp v95, v93 quad_perm:[2,3,0,1] row_mask:0xf bank_mask:0xf
    dd 0x7ec002fa, 0xff001b5d    ; 02980: v_mov_b32_dpp v96, v93 quad_perm:[3,2,1,0] row_mask:0xf bank_mask:0xf
    dd 0xd7690041, 0x0202bd5d    ; 02988: v_cvt_pk_fp8_f32 v65.l, v93, v94
    dd 0xd7694041, 0x0202c15f    ; 02990: v_cvt_pk_fp8_f32 v65.h, v95, v96 op_sel:[0,0,1]
    dd 0x4ac2c487    ; 02998: v_add_nc_u32_e32 v97, 7, v98
    dd 0xd72c0051, 0x00003b61    ; 0299c: v_mul_lo_u32 v81, v97, s29
    dd 0x4aa20351    ; 029a4: v_add_nc_u32_e32 v81, v81, v1
    dd 0xd72c0059, 0x00003d61    ; 029a8: v_mul_lo_u32 v89, v97, s30
    dd 0x8450843c    ; 029b0: s_lshl_b32 s80, s60, 4
    dd 0x964c1d50    ; 029b4: s_mul_i32 s76, s80, s29
    dd 0x96cd1d50    ; 029b8: s_mul_hi_u32 s77, s80, s29
    dd 0x964e1e50    ; 029bc: s_mul_i32 s78, s80, s30
    dd 0x96cf1e50    ; 029c0: s_mul_hi_u32 s79, s80, s30
    dd 0x8450852e    ; 029c4: s_lshl_b32 s80, s46, 5
    dd 0x804c504c    ; 029c8: s_add_co_u32 s76, s76, s80
    dd 0x824d804d    ; 029cc: s_add_co_ci_u32 s77, s77, 0
    dd 0x804c164c    ; 029d0: s_add_co_u32 s76, s76, s22
    dd 0x824d174d    ; 029d4: s_add_co_ci_u32 s77, s77, s23
    dd 0x804e2e4e    ; 029d8: s_add_co_u32 s78, s78, s46
    dd 0x824f804f    ; 029dc: s_add_co_ci_u32 s79, s79, 0
    dd 0x804e184e    ; 029e0: s_add_co_u32 s78, s78, s24
    dd 0x824f194f    ; 029e4: s_add_co_ci_u32 s79, s79, s25
    dd 0xbf0a883b    ; 029e8: s_cmp_lt_u32 s59, 8
    dd 0x9850883b    ; 029ec: s_cselect_b32 s80, s59, 8
    dd 0x80d1883b    ; 029f0: s_sub_co_u32 s81, s59, 8
    dd 0xbf0a883b    ; 029f4: s_cmp_lt_u32 s59, 8
    dd 0x98515180    ; 029f8: s_cselect_b32 s81, 0, s81
    dd 0xbf880f9f    ; 029fc: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0x11111111    ; 02a00: s_mov_b32 exec_lo, 0x11111111
    dd 0xbf0a5080    ; 02a08: s_cmp_lt_u32 0, s80
    dd 0xbfa10066    ; 02a0c: s_cbranch_scc0 102
    dd 0xbf068051    ; 02a10: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 02a14: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02a18: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02a1c: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x19000000, 0x0000004a    ; 02a24: global_store_b32 v74, v50, s[76:77]
    dd 0xee06804c, 0x1d000000, 0x0000104a    ; 02a30: global_store_b32 v74, v58, s[76:77] offset:16
    dd 0xbf0a5081    ; 02a3c: s_cmp_lt_u32 1, s80
    dd 0xbfa10059    ; 02a40: s_cbranch_scc0 89
    dd 0xbf068151    ; 02a44: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 02a48: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02a4c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02a50: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x19800000, 0x0000004b    ; 02a58: global_store_b32 v75, v51, s[76:77]
    dd 0xee06804c, 0x1d800000, 0x0000104b    ; 02a64: global_store_b32 v75, v59, s[76:77] offset:16
    dd 0xbf0a5082    ; 02a70: s_cmp_lt_u32 2, s80
    dd 0xbfa1004c    ; 02a74: s_cbranch_scc0 76
    dd 0xbf068251    ; 02a78: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 02a7c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02a80: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02a84: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1a000000, 0x0000004c    ; 02a8c: global_store_b32 v76, v52, s[76:77]
    dd 0xee06804c, 0x1e000000, 0x0000104c    ; 02a98: global_store_b32 v76, v60, s[76:77] offset:16
    dd 0xbf0a5083    ; 02aa4: s_cmp_lt_u32 3, s80
    dd 0xbfa1003f    ; 02aa8: s_cbranch_scc0 63
    dd 0xbf068351    ; 02aac: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 02ab0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02ab4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02ab8: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1a800000, 0x0000004d    ; 02ac0: global_store_b32 v77, v53, s[76:77]
    dd 0xee06804c, 0x1e800000, 0x0000104d    ; 02acc: global_store_b32 v77, v61, s[76:77] offset:16
    dd 0xbf0a5084    ; 02ad8: s_cmp_lt_u32 4, s80
    dd 0xbfa10032    ; 02adc: s_cbranch_scc0 50
    dd 0xbf068451    ; 02ae0: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 02ae4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02ae8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02aec: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1b000000, 0x0000004e    ; 02af4: global_store_b32 v78, v54, s[76:77]
    dd 0xee06804c, 0x1f000000, 0x0000104e    ; 02b00: global_store_b32 v78, v62, s[76:77] offset:16
    dd 0xbf0a5085    ; 02b0c: s_cmp_lt_u32 5, s80
    dd 0xbfa10025    ; 02b10: s_cbranch_scc0 37
    dd 0xbf068551    ; 02b14: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 02b18: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02b1c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02b20: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1b800000, 0x0000004f    ; 02b28: global_store_b32 v79, v55, s[76:77]
    dd 0xee06804c, 0x1f800000, 0x0000104f    ; 02b34: global_store_b32 v79, v63, s[76:77] offset:16
    dd 0xbf0a5086    ; 02b40: s_cmp_lt_u32 6, s80
    dd 0xbfa10018    ; 02b44: s_cbranch_scc0 24
    dd 0xbf068651    ; 02b48: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 02b4c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02b50: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02b54: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1c000000, 0x00000050    ; 02b5c: global_store_b32 v80, v56, s[76:77]
    dd 0xee06804c, 0x20000000, 0x00001050    ; 02b68: global_store_b32 v80, v64, s[76:77] offset:16
    dd 0xbf0a5087    ; 02b74: s_cmp_lt_u32 7, s80
    dd 0xbfa1000b    ; 02b78: s_cbranch_scc0 11
    dd 0xbf068751    ; 02b7c: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 02b80: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02b84: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00001111    ; 02b88: s_mov_b32 exec_lo, 0x1111
    dd 0xee06804c, 0x1c800000, 0x00000051    ; 02b90: global_store_b32 v81, v57, s[76:77]
    dd 0xee06804c, 0x20800000, 0x00001051    ; 02b9c: global_store_b32 v81, v65, s[76:77] offset:16
    dd 0xbfc50000    ; 02ba8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00010001    ; 02bac: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 02bb4: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 02bb8: s_cbranch_scc0 78
    dd 0xbf068051    ; 02bbc: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 02bc0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02bc4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02bc8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x21000000, 0x00000052    ; 02bd0: global_store_b8 v82, v66, s[78:79]
    dd 0xbf0a5081    ; 02bdc: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 02be0: s_cbranch_scc0 68
    dd 0xbf068151    ; 02be4: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 02be8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02bec: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02bf0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x21800000, 0x00000053    ; 02bf8: global_store_b8 v83, v67, s[78:79]
    dd 0xbf0a5082    ; 02c04: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 02c08: s_cbranch_scc0 58
    dd 0xbf068251    ; 02c0c: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 02c10: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02c14: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02c18: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x22000000, 0x00000054    ; 02c20: global_store_b8 v84, v68, s[78:79]
    dd 0xbf0a5083    ; 02c2c: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 02c30: s_cbranch_scc0 48
    dd 0xbf068351    ; 02c34: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 02c38: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02c3c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02c40: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x22800000, 0x00000055    ; 02c48: global_store_b8 v85, v69, s[78:79]
    dd 0xbf0a5084    ; 02c54: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 02c58: s_cbranch_scc0 38
    dd 0xbf068451    ; 02c5c: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 02c60: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02c64: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02c68: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x23000000, 0x00000056    ; 02c70: global_store_b8 v86, v70, s[78:79]
    dd 0xbf0a5085    ; 02c7c: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 02c80: s_cbranch_scc0 28
    dd 0xbf068551    ; 02c84: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 02c88: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02c8c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02c90: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x23800000, 0x00000057    ; 02c98: global_store_b8 v87, v71, s[78:79]
    dd 0xbf0a5086    ; 02ca4: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 02ca8: s_cbranch_scc0 18
    dd 0xbf068651    ; 02cac: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 02cb0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02cb4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02cb8: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x24000000, 0x00000058    ; 02cc0: global_store_b8 v88, v72, s[78:79]
    dd 0xbf0a5087    ; 02ccc: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 02cd0: s_cbranch_scc0 8
    dd 0xbf068751    ; 02cd4: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 02cd8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02cdc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02ce0: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06004e, 0x24800000, 0x00000059    ; 02ce8: global_store_b8 v89, v73, s[78:79]
    dd 0xbfc50000    ; 02cf4: s_wait_xcnt 0x0
    dd 0xbf068039    ; 02cf8: s_cmp_eq_u32 s57, 0
    dd 0xbfa200b2    ; 02cfc: s_cbranch_scc1 178
    dd 0xbefe00ff, 0x00010001    ; 02d00: s_mov_b32 exec_lo, 0x10001
    dd 0xbf0a5080    ; 02d08: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 02d0c: s_cbranch_scc0 78
    dd 0xbf068051    ; 02d10: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 02d14: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02d18: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02d1c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000152    ; 02d24: global_store_b16 v82, v101, s[78:79] offset:1
    dd 0xbf0a5081    ; 02d30: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 02d34: s_cbranch_scc0 68
    dd 0xbf068151    ; 02d38: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 02d3c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02d40: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02d44: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000153    ; 02d4c: global_store_b16 v83, v101, s[78:79] offset:1
    dd 0xbf0a5082    ; 02d58: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 02d5c: s_cbranch_scc0 58
    dd 0xbf068251    ; 02d60: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 02d64: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02d68: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02d6c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000154    ; 02d74: global_store_b16 v84, v101, s[78:79] offset:1
    dd 0xbf0a5083    ; 02d80: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 02d84: s_cbranch_scc0 48
    dd 0xbf068351    ; 02d88: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 02d8c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02d90: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02d94: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000155    ; 02d9c: global_store_b16 v85, v101, s[78:79] offset:1
    dd 0xbf0a5084    ; 02da8: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 02dac: s_cbranch_scc0 38
    dd 0xbf068451    ; 02db0: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 02db4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02db8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02dbc: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000156    ; 02dc4: global_store_b16 v86, v101, s[78:79] offset:1
    dd 0xbf0a5085    ; 02dd0: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 02dd4: s_cbranch_scc0 28
    dd 0xbf068551    ; 02dd8: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 02ddc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02de0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02de4: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000157    ; 02dec: global_store_b16 v87, v101, s[78:79] offset:1
    dd 0xbf0a5086    ; 02df8: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 02dfc: s_cbranch_scc0 18
    dd 0xbf068651    ; 02e00: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 02e04: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02e08: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02e0c: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000158    ; 02e14: global_store_b16 v88, v101, s[78:79] offset:1
    dd 0xbf0a5087    ; 02e20: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 02e24: s_cbranch_scc0 8
    dd 0xbf068751    ; 02e28: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 02e2c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02e30: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x00000001    ; 02e34: s_mov_b32 exec_lo, lit(0x1)
    dd 0xee06404e, 0x32800000, 0x00000159    ; 02e3c: global_store_b16 v89, v101, s[78:79] offset:1
    dd 0xbfc50000    ; 02e48: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 02e4c: s_mov_b32 exec_lo, -1
    dd 0xbf88ff83    ; 02e50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4ccc0306    ; 02e54: v_sub_nc_u32_e32 v102, v6, v1
    dd 0x4a94cd4a    ; 02e58: v_add_nc_u32_e32 v74, v74, v102
    dd 0x4a96cd4b    ; 02e5c: v_add_nc_u32_e32 v75, v75, v102
    dd 0x4a98cd4c    ; 02e60: v_add_nc_u32_e32 v76, v76, v102
    dd 0x4a9acd4d    ; 02e64: v_add_nc_u32_e32 v77, v77, v102
    dd 0x4a9ccd4e    ; 02e68: v_add_nc_u32_e32 v78, v78, v102
    dd 0x4a9ecd4f    ; 02e6c: v_add_nc_u32_e32 v79, v79, v102
    dd 0x4aa0cd50    ; 02e70: v_add_nc_u32_e32 v80, v80, v102
    dd 0x4aa2cd51    ; 02e74: v_add_nc_u32_e32 v81, v81, v102
    dd 0xbf880f9f    ; 02e78: s_wait_alu depctr_va_vdst(0)
    dd 0xbefe00ff, 0xffffffff    ; 02e7c: s_mov_b32 exec_lo, lit(0xffffffff)
    dd 0xbf0a5080    ; 02e84: s_cmp_lt_u32 0, s80
    dd 0xbfa1004e    ; 02e88: s_cbranch_scc0 78
    dd 0xbf068051    ; 02e8c: s_cmp_eq_u32 s81, 0
    dd 0xbfa10003    ; 02e90: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02e94: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02e98: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204a    ; 02ea0: global_store_b32 v74, v100, s[76:77] offset:32
    dd 0xbf0a5081    ; 02eac: s_cmp_lt_u32 1, s80
    dd 0xbfa10044    ; 02eb0: s_cbranch_scc0 68
    dd 0xbf068151    ; 02eb4: s_cmp_eq_u32 s81, 1
    dd 0xbfa10003    ; 02eb8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02ebc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02ec0: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204b    ; 02ec8: global_store_b32 v75, v100, s[76:77] offset:32
    dd 0xbf0a5082    ; 02ed4: s_cmp_lt_u32 2, s80
    dd 0xbfa1003a    ; 02ed8: s_cbranch_scc0 58
    dd 0xbf068251    ; 02edc: s_cmp_eq_u32 s81, 2
    dd 0xbfa10003    ; 02ee0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02ee4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02ee8: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204c    ; 02ef0: global_store_b32 v76, v100, s[76:77] offset:32
    dd 0xbf0a5083    ; 02efc: s_cmp_lt_u32 3, s80
    dd 0xbfa10030    ; 02f00: s_cbranch_scc0 48
    dd 0xbf068351    ; 02f04: s_cmp_eq_u32 s81, 3
    dd 0xbfa10003    ; 02f08: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02f0c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02f10: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204d    ; 02f18: global_store_b32 v77, v100, s[76:77] offset:32
    dd 0xbf0a5084    ; 02f24: s_cmp_lt_u32 4, s80
    dd 0xbfa10026    ; 02f28: s_cbranch_scc0 38
    dd 0xbf068451    ; 02f2c: s_cmp_eq_u32 s81, 4
    dd 0xbfa10003    ; 02f30: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02f34: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02f38: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204e    ; 02f40: global_store_b32 v78, v100, s[76:77] offset:32
    dd 0xbf0a5085    ; 02f4c: s_cmp_lt_u32 5, s80
    dd 0xbfa1001c    ; 02f50: s_cbranch_scc0 28
    dd 0xbf068551    ; 02f54: s_cmp_eq_u32 s81, 5
    dd 0xbfa10003    ; 02f58: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02f5c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02f60: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x0000204f    ; 02f68: global_store_b32 v79, v100, s[76:77] offset:32
    dd 0xbf0a5086    ; 02f74: s_cmp_lt_u32 6, s80
    dd 0xbfa10012    ; 02f78: s_cbranch_scc0 18
    dd 0xbf068651    ; 02f7c: s_cmp_eq_u32 s81, 6
    dd 0xbfa10003    ; 02f80: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02f84: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02f88: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x00002050    ; 02f90: global_store_b32 v80, v100, s[76:77] offset:32
    dd 0xbf0a5087    ; 02f9c: s_cmp_lt_u32 7, s80
    dd 0xbfa10008    ; 02fa0: s_cbranch_scc0 8
    dd 0xbf068751    ; 02fa4: s_cmp_eq_u32 s81, 7
    dd 0xbfa10003    ; 02fa8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02fac: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02fb0: s_mov_b32 exec_lo, 0xffff
    dd 0xee06804c, 0x32000000, 0x00002051    ; 02fb8: global_store_b32 v81, v100, s[76:77] offset:32
    dd 0xbfc50000    ; 02fc4: s_wait_xcnt 0x0
    dd 0xbefe00c1    ; 02fc8: s_mov_b32 exec_lo, -1
    dd 0xbfc10000    ; 02fcc: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 02fd0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02fd4: s_endpgm
