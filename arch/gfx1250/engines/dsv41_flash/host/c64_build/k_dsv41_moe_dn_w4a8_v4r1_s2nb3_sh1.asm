; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Expert down projection with the shared expert added.
; LDS 71680 B, kernarg 224 B, code 10052 B.
bits 64

    db 0x00, 0x18, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xe0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x04, 0x00, 0x00
    db 0x06, 0x00, 0x0f, 0xe0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xbed00180    ; 00000: s_mov_b64 s[80:81], 0
    dd 0x7e000000    ; 00004: v_nop
    dd 0xee174050, 0x00040000, 0x00000000    ; 00008: global_prefetch_b8 v0, s[80:81] scope:SCOPE_SE
    dd 0xbe820075    ; 00014: s_mov_b32 s2, ttmp9
    dd 0xf4006200, 0xf8000000    ; 00018: s_load_b256 s[8:15], s[0:1], 0x0
    dd 0xf4006400, 0xf8000020    ; 00020: s_load_b256 s[16:23], s[0:1], 0x20
    dd 0xf4004600, 0xf8000040    ; 00028: s_load_b128 s[24:27], s[0:1], 0x40
    dd 0xf4004700, 0xf8000050    ; 00030: s_load_b128 s[28:31], s[0:1], 0x50
    dd 0xf4002880, 0xf80000c0    ; 00038: s_load_b64 s[34:35], s[0:1], 0xc0
    dd 0xbfc50000    ; 00040: s_wait_xcnt 0x0
    dd 0xbfc70000    ; 00044: s_wait_kmcnt 0x0
    dd 0x7e060500    ; 00048: v_readfirstlane_b32 s3, v0
    dd 0x85038503    ; 0004c: s_lshr_b32 s3, s3, 5
    dd 0xbf88ff83    ; 00050: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3600009f    ; 00054: v_and_b32_e32 v0, 31, v0
    dd 0xbf068023    ; 00058: s_cmp_eq_u32 s35, 0
    dd 0xbfa109b7    ; 0005c: s_cbranch_scc0 2487
    dd 0xbf06941d    ; 00060: s_cmp_eq_u32 s29, 20
    dd 0xbfa109b5    ; 00064: s_cbranch_scc0 2485
    dd 0xbec800ff, 0x00000140    ; 00068: s_mov_b32 s72, 0x140
    dd 0xbf06481c    ; 00070: s_cmp_eq_u32 s28, s72
    dd 0xbfa109b1    ; 00074: s_cbranch_scc0 2481
    dd 0xbf06821b    ; 00078: s_cmp_eq_u32 s27, 2
    dd 0xbfa20004    ; 0007c: s_cbranch_scc1 4
    dd 0xbf06801b    ; 00080: s_cmp_eq_u32 s27, 0
    dd 0xbfa109ad    ; 00084: s_cbranch_scc0 2477
    dd 0xbf068022    ; 00088: s_cmp_eq_u32 s34, 0
    dd 0xbfa109ab    ; 0008c: s_cbranch_scc0 2475
    dd 0xbec20014    ; 00090: s_mov_b32 s66, s20
    dd 0xbf10801e    ; 00094: s_cmp_eq_u64 s[30:31], 0
    dd 0xbfa20005    ; 00098: s_cbranch_scc1 5
    dd 0xf440050f, 0xf8000000    ; 0009c: s_load_b32 s20, s[30:31], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 000a4: s_wait_kmcnt 0x0
    dd 0xbf0a1442    ; 000a8: s_cmp_lt_u32 s66, s20
    dd 0xbfa209a3    ; 000ac: s_cbranch_scc1 2467
    dd 0xbf06c114    ; 000b0: s_cmp_eq_u32 s20, -1
    dd 0xbfa209a1    ; 000b4: s_cbranch_scc1 2465
    dd 0xbf068014    ; 000b8: s_cmp_eq_u32 s20, 0
    dd 0xbfa2099f    ; 000bc: s_cbranch_scc1 2463
    dd 0x85208915    ; 000c0: s_lshr_b32 s32, s21, 9
    dd 0xbf068020    ; 000c4: s_cmp_eq_u32 s32, 0
    dd 0xbfa2099c    ; 000c8: s_cbranch_scc1 2460
    dd 0xbf068a20    ; 000cc: s_cmp_eq_u32 s32, 10
    dd 0xbfa10007    ; 000d0: s_cbranch_scc0 7
    dd 0xbec800ff, 0xcccccccd    ; 000d4: s_mov_b32 s72, 0xcccccccd
    dd 0x969e4802    ; 000dc: s_mul_hi_u32 s30, s2, s72
    dd 0x851e831e    ; 000e0: s_lshr_b32 s30, s30, 3
    dd 0x9648201e    ; 000e4: s_mul_i32 s72, s30, s32
    dd 0x809f4802    ; 000e8: s_sub_co_u32 s31, s2, s72
    dd 0xbfa00007    ; 000ec: s_branch 7
    dd 0xbe9e0080    ; 000f0: s_mov_b32 s30, 0
    dd 0xbe9f0002    ; 000f4: s_mov_b32 s31, s2
    dd 0xbf0a201f    ; 000f8: s_cmp_lt_u32 s31, s32
    dd 0xbfa20003    ; 000fc: s_cbranch_scc1 3
    dd 0x809f201f    ; 00100: s_sub_co_u32 s31, s31, s32
    dd 0x801e811e    ; 00104: s_add_co_u32 s30, s30, 1
    dd 0xbfa0fffb    ; 00108: s_branch 65531
    dd 0x80448f22    ; 0010c: s_add_co_u32 s68, s34, 15
    dd 0x85448444    ; 00110: s_lshr_b32 s68, s68, 4
    dd 0xbf0a441e    ; 00114: s_cmp_lt_u32 s30, s68
    dd 0xbfa20532    ; 00118: s_cbranch_scc1 1330
    dd 0x809e441e    ; 0011c: s_sub_co_u32 s30, s30, s68
    dd 0xbf0a141e    ; 00120: s_cmp_lt_u32 s30, s20
    dd 0xbfa10985    ; 00124: s_cbranch_scc0 2437
    dd 0xbec300ff, 0x000000d0    ; 00128: s_mov_b32 s67, 0xd0
    dd 0x9649431e    ; 00130: s_mul_i32 s73, s30, s67
    dd 0x96ca431e    ; 00134: s_mul_hi_u32 s74, s30, s67
    dd 0x80644910    ; 00138: s_add_co_u32 s100, s16, s73
    dd 0x82654a11    ; 0013c: s_add_co_ci_u32 s101, s17, s74
    dd 0xf4005232, 0xf8000000    ; 00140: s_load_b128 s[72:75], s[100:101], 0x0
    dd 0xbfc70000    ; 00148: s_wait_kmcnt 0x0
    dd 0xbea10048    ; 0014c: s_mov_b32 s33, s72
    dd 0xbeda0049    ; 00150: s_mov_b32 s90, s73
    dd 0xbede004a    ; 00154: s_mov_b32 s94, s74
    dd 0xbf06805a    ; 00158: s_cmp_eq_u32 s90, 0
    dd 0xbfa20977    ; 0015c: s_cbranch_scc1 2423
    dd 0xbf06821b    ; 00160: s_cmp_eq_u32 s27, 2
    dd 0xbfa20003    ; 00164: s_cbranch_scc1 3
    dd 0xf4008c32, 0xf8000090    ; 00168: s_load_b512 s[48:63], s[100:101], 0x90
    dd 0xbfa00002    ; 00170: s_branch 2
    dd 0xf4008c32, 0xf8000010    ; 00174: s_load_b512 s[48:63], s[100:101], 0x10
    dd 0x8445891f    ; 0017c: s_lshl_b32 s69, s31, 9
    dd 0x84488603    ; 00180: s_lshl_b32 s72, s3, 6
    dd 0x80454845    ; 00184: s_add_co_u32 s69, s69, s72
    dd 0x96481921    ; 00188: s_mul_i32 s72, s33, s25
    dd 0x96c91921    ; 0018c: s_mul_hi_u32 s73, s33, s25
    dd 0x964a1c45    ; 00190: s_mul_i32 s74, s69, s28
    dd 0x80484a48    ; 00194: s_add_co_u32 s72, s72, s74
    dd 0x82498049    ; 00198: s_add_co_ci_u32 s73, s73, 0
    dd 0x800c480c    ; 0019c: s_add_co_u32 s12, s12, s72
    dd 0x820d490d    ; 001a0: s_add_co_ci_u32 s13, s13, s73
    dd 0x96481a21    ; 001a4: s_mul_i32 s72, s33, s26
    dd 0x96c91a21    ; 001a8: s_mul_hi_u32 s73, s33, s26
    dd 0x964a1d45    ; 001ac: s_mul_i32 s74, s69, s29
    dd 0x80484a48    ; 001b0: s_add_co_u32 s72, s72, s74
    dd 0x82498049    ; 001b4: s_add_co_ci_u32 s73, s73, 0
    dd 0x8026480e    ; 001b8: s_add_co_u32 s38, s14, s72
    dd 0x8227490f    ; 001bc: s_add_co_ci_u32 s39, s15, s73
    dd 0x8446841c    ; 001c0: s_lshl_b32 s70, s28, 4
    dd 0xbea4000c    ; 001c4: s_mov_b32 s36, s12
    dd 0xbea5000d    ; 001c8: s_mov_b32 s37, s13
    dd 0x80284624    ; 001cc: s_add_co_u32 s40, s36, s70
    dd 0x82298025    ; 001d0: s_add_co_ci_u32 s41, s37, 0
    dd 0x802c4628    ; 001d4: s_add_co_u32 s44, s40, s70
    dd 0x822d8029    ; 001d8: s_add_co_ci_u32 s45, s41, 0
    dd 0x8040462c    ; 001dc: s_add_co_u32 s64, s44, s70
    dd 0x8241802d    ; 001e0: s_add_co_ci_u32 s65, s45, 0
    dd 0xbecc0081    ; 001e4: s_mov_b32 s76, 1
    dd 0xbed000ff, 0x00020000    ; 001e8: s_mov_b32 s80, 0x20000
    dd 0xbed100ff, 0x02000000    ; 001f0: s_mov_b32 s81, 0x2000000
    dd 0xbed200ff, 0x00010000    ; 001f8: s_mov_b32 s82, 0x10000
    dd 0xbed300ff, 0x02000000    ; 00200: s_mov_b32 s83, 0x2000000
    dd 0xbed40081    ; 00208: s_mov_b32 s84, 1
    dd 0xbed500ff, 0x00000200    ; 0020c: s_mov_b32 s85, 0x200
    dd 0xbed600ff, 0x00010000    ; 00214: s_mov_b32 s86, 0x10000
    dd 0xbed70080    ; 0021c: s_mov_b32 s87, 0
    dd 0xbec800ff, 0x00000500    ; 00220: s_mov_b32 s72, 0x500
    dd 0x96594803    ; 00228: s_mul_i32 s89, s3, s72
    dd 0xbec800ff, 0x00003000    ; 0022c: s_mov_b32 s72, 0x3000
    dd 0x80594859    ; 00234: s_add_co_u32 s89, s89, s72
    dd 0xbec800ff, 0x00001800    ; 00238: s_mov_b32 s72, 0x1800
    dd 0x96584803    ; 00240: s_mul_i32 s88, s3, s72
    dd 0xbec800ff, 0x00005800    ; 00244: s_mov_b32 s72, 0x5800
    dd 0x80584858    ; 0024c: s_add_co_u32 s88, s88, s72
    dd 0xbecd0058    ; 00250: s_mov_b32 s77, s88
    dd 0xbece0024    ; 00254: s_mov_b32 s78, s36
    dd 0xbecf0025    ; 00258: s_mov_b32 s79, s37
    dd 0xbec800ff, 0x80000000    ; 0025c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00264: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00268: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00274: v_nop
    dd 0xbec800ff, 0x00000800    ; 00278: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00280: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00000800    ; 00284: s_mov_b32 s72, 0x800
    dd 0x804e4824    ; 0028c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00290: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00294: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0029c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002a0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002ac: v_nop
    dd 0xbec800ff, 0x00001000    ; 002b0: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 002b8: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00001000    ; 002bc: s_mov_b32 s72, 0x1000
    dd 0x804e4824    ; 002c4: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 002c8: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 002cc: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 002d4: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002d8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002e4: v_nop
    dd 0x3602008f    ; 002e8: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 002ec: v_lshrrev_b32_e32 v2, 4, v0
    dd 0x8b048303    ; 002f0: s_and_b32 s4, s3, 3
    dd 0x85058203    ; 002f4: s_lshr_b32 s5, s3, 2
    dd 0x84498204    ; 002f8: s_lshl_b32 s73, s4, 2
    dd 0x32380083    ; 002fc: v_lshrrev_b32_e32 v28, 3, v0
    dd 0x4a383849    ; 00300: v_add_nc_u32_e32 v28, s73, v28
    dd 0x363c0087    ; 00304: v_and_b32_e32 v30, 7, v0
    dd 0x303c3c84    ; 00308: v_lshlrev_b32_e32 v30, 4, v30
    dd 0xbeca00ff, 0x00000090    ; 0030c: s_mov_b32 s74, 0x90
    dd 0xd72c000e, 0x0000951c    ; 00314: v_mul_lo_u32 v14, v28, s74
    dd 0x4a1c3d0e    ; 0031c: v_add_nc_u32_e32 v14, v14, v30
    dd 0xbecb00ff, 0x00000900    ; 00320: s_mov_b32 s75, 0x900
    dd 0x964b4b05    ; 00328: s_mul_i32 s75, s5, s75
    dd 0x4a1c1c4b    ; 0032c: v_add_nc_u32_e32 v14, s75, v14
    dd 0x84498104    ; 00330: s_lshl_b32 s73, s4, 1
    dd 0x4a1e0449    ; 00334: v_add_nc_u32_e32 v15, s73, v2
    dd 0x7e3e0284    ; 00338: v_mov_b32_e32 v31, 4
    dd 0x7c921e84    ; 0033c: v_cmp_lt_u32_e32 vcc_lo, 4, v15
    dd 0x023e3f0f    ; 00340: v_cndmask_b32_e32 v31, v15, v31, vcc_lo
    dd 0x303e3e82    ; 00344: v_lshlrev_b32_e32 v31, 2, v31
    dd 0x300e1e86    ; 00348: v_lshlrev_b32_e32 v7, 6, v15
    dd 0x303a0282    ; 0034c: v_lshlrev_b32_e32 v29, 2, v1
    dd 0x4a0e3b07    ; 00350: v_add_nc_u32_e32 v7, v7, v29
    dd 0xbea000ff, 0x03010200    ; 00354: s_mov_b32 s32, 0x3010200
    dd 0xbf06805a    ; 0035c: s_cmp_eq_u32 s90, 0
    dd 0xbfa2002b    ; 00360: s_cbranch_scc1 43
    dd 0x8448845e    ; 00364: s_lshl_b32 s72, s94, 4
    dd 0x96491748    ; 00368: s_mul_i32 s73, s72, s23
    dd 0x96ca1748    ; 0036c: s_mul_hi_u32 s74, s72, s23
    dd 0x80064908    ; 00370: s_add_co_u32 s6, s8, s73
    dd 0x82074a09    ; 00374: s_add_co_ci_u32 s7, s9, s74
    dd 0x96491848    ; 00378: s_mul_i32 s73, s72, s24
    dd 0x96ca1848    ; 0037c: s_mul_hi_u32 s74, s72, s24
    dd 0x8000490a    ; 00380: s_add_co_u32 s0, s10, s73
    dd 0x82014a0b    ; 00384: s_add_co_ci_u32 s1, s11, s74
    dd 0x80c8815a    ; 00388: s_sub_co_u32 s72, s90, 1
    dd 0x7e3a0248    ; 0038c: v_mov_b32_e32 v29, s72
    dd 0x7c923848    ; 00390: v_cmp_lt_u32_e32 vcc_lo, s72, v28
    dd 0x023a3b1c    ; 00394: v_cndmask_b32_e32 v29, v28, v29, vcc_lo
    dd 0x844a8705    ; 00398: s_lshl_b32 s74, s5, 7
    dd 0xd72c000d, 0x00002f1d    ; 0039c: v_mul_lo_u32 v13, v29, s23
    dd 0x4a1a3d0d    ; 003a4: v_add_nc_u32_e32 v13, v13, v30
    dd 0x4a1a1a4a    ; 003a8: v_add_nc_u32_e32 v13, s74, v13
    dd 0xbf880f9f    ; 003ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c006, 0x00000010, 0x0000000d    ; 003b0: global_load_b128 v[16:19], v13, s[6:7]
    dd 0xee05c006, 0x00000014, 0x0001000d    ; 003bc: global_load_b128 v[20:23], v13, s[6:7] offset:256
    dd 0xbf0a8403    ; 003c8: s_cmp_lt_u32 s3, 4
    dd 0xbfa10004    ; 003cc: s_cbranch_scc0 4
    dd 0xee05c006, 0x00000018, 0x0002000d    ; 003d0: global_load_b128 v[24:27], v13, s[6:7] offset:512
    dd 0xbfa0000c    ; 003dc: s_branch 12
    dd 0xbf0a8703    ; 003e0: s_cmp_lt_u32 s3, 7
    dd 0xbfa1000a    ; 003e4: s_cbranch_scc0 10
    dd 0x7e3a0248    ; 003e8: v_mov_b32_e32 v29, s72
    dd 0x7c920248    ; 003ec: v_cmp_lt_u32_e32 vcc_lo, s72, v1
    dd 0x023a3b01    ; 003f0: v_cndmask_b32_e32 v29, v1, v29, vcc_lo
    dd 0xd72c000f, 0x0000311d    ; 003f4: v_mul_lo_u32 v15, v29, s24
    dd 0x4a1e3f0f    ; 003fc: v_add_nc_u32_e32 v15, v15, v31
    dd 0xbf880f9f    ; 00400: s_wait_alu depctr_va_vdst(0)
    dd 0xee050000, 0x0000000c, 0x0000000f    ; 00404: global_load_b32 v12, v15, s[0:1]
    dd 0x30060084    ; 00410: v_lshlrev_b32_e32 v3, 4, v0
    dd 0x30140083    ; 00414: v_lshlrev_b32_e32 v10, 3, v0
    dd 0xbf880f9f    ; 00418: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c026, 0x00400060, 0x00000003    ; 0041c: global_load_b128 v[96:99], v3, s[38:39] th:TH_LOAD_NT_RT
    dd 0xee05c026, 0x00400064, 0x00020003    ; 00428: global_load_b128 v[100:103], v3, s[38:39] offset:512 th:TH_LOAD_NT_RT
    dd 0xee054026, 0x00400068, 0x0004000a    ; 00434: global_load_b64 v[104:105], v10, s[38:39] offset:1024 th:TH_LOAD_NT_RT
    dd 0x4a100658    ; 00440: v_add_nc_u32_e32 v8, s88, v3
    dd 0x4a160659    ; 00444: v_add_nc_u32_e32 v11, s89, v3
    dd 0x30080082    ; 00448: v_lshlrev_b32_e32 v4, 2, v0
    dd 0x4a080859    ; 0044c: v_add_nc_u32_e32 v4, s89, v4
    dd 0x300c0282    ; 00450: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbeca00ff, 0x00000090    ; 00454: s_mov_b32 s74, 0x90
    dd 0xd72c0005, 0x00009501    ; 0045c: v_mul_lo_u32 v5, v1, s74
    dd 0x30380484    ; 00464: v_lshlrev_b32_e32 v28, 4, v2
    dd 0x4a0a3905    ; 00468: v_add_nc_u32_e32 v5, v5, v28
    dd 0x7e800280    ; 0046c: v_mov_b32_e32 v64, 0
    dd 0x7e820280    ; 00470: v_mov_b32_e32 v65, 0
    dd 0x7e840280    ; 00474: v_mov_b32_e32 v66, 0
    dd 0x7e860280    ; 00478: v_mov_b32_e32 v67, 0
    dd 0x7e880280    ; 0047c: v_mov_b32_e32 v68, 0
    dd 0x7e8a0280    ; 00480: v_mov_b32_e32 v69, 0
    dd 0x7e8c0280    ; 00484: v_mov_b32_e32 v70, 0
    dd 0x7e8e0280    ; 00488: v_mov_b32_e32 v71, 0
    dd 0x7e900280    ; 0048c: v_mov_b32_e32 v72, 0
    dd 0x7e920280    ; 00490: v_mov_b32_e32 v73, 0
    dd 0x7e940280    ; 00494: v_mov_b32_e32 v74, 0
    dd 0x7e960280    ; 00498: v_mov_b32_e32 v75, 0
    dd 0x7e980280    ; 0049c: v_mov_b32_e32 v76, 0
    dd 0x7e9a0280    ; 004a0: v_mov_b32_e32 v77, 0
    dd 0x7e9c0280    ; 004a4: v_mov_b32_e32 v78, 0
    dd 0x7e9e0280    ; 004a8: v_mov_b32_e32 v79, 0
    dd 0x7ea00280    ; 004ac: v_mov_b32_e32 v80, 0
    dd 0x7ea20280    ; 004b0: v_mov_b32_e32 v81, 0
    dd 0x7ea40280    ; 004b4: v_mov_b32_e32 v82, 0
    dd 0x7ea60280    ; 004b8: v_mov_b32_e32 v83, 0
    dd 0x7ea80280    ; 004bc: v_mov_b32_e32 v84, 0
    dd 0x7eaa0280    ; 004c0: v_mov_b32_e32 v85, 0
    dd 0x7eac0280    ; 004c4: v_mov_b32_e32 v86, 0
    dd 0x7eae0280    ; 004c8: v_mov_b32_e32 v87, 0
    dd 0x7eb00280    ; 004cc: v_mov_b32_e32 v88, 0
    dd 0x7eb20280    ; 004d0: v_mov_b32_e32 v89, 0
    dd 0x7eb40280    ; 004d4: v_mov_b32_e32 v90, 0
    dd 0x7eb60280    ; 004d8: v_mov_b32_e32 v91, 0
    dd 0x7eb80280    ; 004dc: v_mov_b32_e32 v92, 0
    dd 0x7eba0280    ; 004e0: v_mov_b32_e32 v93, 0
    dd 0x7ebc0280    ; 004e4: v_mov_b32_e32 v94, 0
    dd 0x7ebe0280    ; 004e8: v_mov_b32_e32 v95, 0
    dd 0xbfc00003    ; 004ec: s_wait_loadcnt 0x3
    dd 0xbf06805a    ; 004f0: s_cmp_eq_u32 s90, 0
    dd 0xbfa20011    ; 004f4: s_cbranch_scc1 17
    dd 0xbf880f9f    ; 004f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000100e    ; 004fc: ds_store_b128 v14, v[16:19]
    dd 0xdb7c1200, 0x0000140e    ; 00504: ds_store_b128 v14, v[20:23] offset:4608
    dd 0xbf0a8403    ; 0050c: s_cmp_lt_u32 s3, 4
    dd 0xbfa10003    ; 00510: s_cbranch_scc0 3
    dd 0xdb7c2400, 0x0000180e    ; 00514: ds_store_b128 v14, v[24:27] offset:9216
    dd 0xbfa00007    ; 0051c: s_branch 7
    dd 0xbf0a8703    ; 00520: s_cmp_lt_u32 s3, 7
    dd 0xbfa10005    ; 00524: s_cbranch_scc0 5
    dd 0xd644000c, 0x0082190c    ; 00528: v_perm_b32 v12, v12, v12, s32
    dd 0xbf880f9f    ; 00530: s_wait_alu depctr_va_vdst(0)
    dd 0xd8342d00, 0x00000c07    ; 00534: ds_store_b32 v7, v12 offset:11520
    dd 0xbfc60000    ; 0053c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00540: s_barrier_signal -1
    dd 0xbf94ffff    ; 00544: s_barrier_wait 0xffff
    dd 0xbfc00000    ; 00548: s_wait_loadcnt 0x0
    dd 0x4a141459    ; 0054c: v_add_nc_u32_e32 v10, s89, v10
    dd 0xd6440060, 0x0082c160    ; 00550: v_perm_b32 v96, v96, v96, s32
    dd 0xd6440061, 0x0082c361    ; 00558: v_perm_b32 v97, v97, v97, s32
    dd 0xd6440062, 0x0082c562    ; 00560: v_perm_b32 v98, v98, v98, s32
    dd 0xd6440063, 0x0082c763    ; 00568: v_perm_b32 v99, v99, v99, s32
    dd 0xd6440064, 0x0082c964    ; 00570: v_perm_b32 v100, v100, v100, s32
    dd 0xd6440065, 0x0082cb65    ; 00578: v_perm_b32 v101, v101, v101, s32
    dd 0xd6440066, 0x0082cd66    ; 00580: v_perm_b32 v102, v102, v102, s32
    dd 0xd6440067, 0x0082cf67    ; 00588: v_perm_b32 v103, v103, v103, s32
    dd 0xd6440068, 0x0082d168    ; 00590: v_perm_b32 v104, v104, v104, s32
    dd 0xd6440069, 0x0082d369    ; 00598: v_perm_b32 v105, v105, v105, s32
    dd 0xbf880f9f    ; 005a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000600b    ; 005a4: ds_store_b128 v11, v[96:99]
    dd 0xdb7c0200, 0x0000640b    ; 005ac: ds_store_b128 v11, v[100:103] offset:512
    dd 0xd9340400, 0x0000680a    ; 005b4: ds_store_b64 v10, v[104:105] offset:1024
    dd 0xbfcb0002    ; 005bc: s_wait_tensorcnt 0x2
    dd 0xbfc60000    ; 005c0: s_wait_dscnt 0x0
    dd 0xdbfc0000, 0x10000005    ; 005c4: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 005cc: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 005d4: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 005dc: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 005e4: ds_load_b32 v7, v6 offset:11520
    dd 0xdbfc0000, 0x20000008    ; 005ec: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 005f4: ds_load_b128 v[36:39], v8 offset:512
    dd 0xd8d80000, 0x60000004    ; 005fc: ds_load_b32 v96, v4
    dd 0xbfc60000    ; 00604: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00608: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x30000005    ; 0060c: ds_load_b128 v[48:51], v5 offset:2304
    dd 0xdbfc0940, 0x34000005    ; 00614: ds_load_b128 v[52:55], v5 offset:2368
    dd 0xdbfc0920, 0x38000005    ; 0061c: ds_load_b128 v[56:59], v5 offset:2336
    dd 0xdbfc0960, 0x3c000005    ; 00624: ds_load_b128 v[60:63], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 0062c: ds_load_b32 v9, v6 offset:11584
    dd 0xdbfc0400, 0x28000008    ; 00634: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 0063c: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c107, 0xcc334040, 0x05024110    ; 00644: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00654: v_nop
    dd 0x7e000000    ; 00658: v_nop
    dd 0x7e000000    ; 0065c: v_nop
    dd 0x7e000000    ; 00660: v_nop
    dd 0xbfc60000    ; 00664: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00668: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00001800    ; 0066c: s_mov_b32 s72, 0x1800
    dd 0x804e4824    ; 00674: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00678: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0067c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00684: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00688: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00694: v_nop
    dd 0xbf880f9f    ; 00698: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 0069c: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 006a4: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 006ac: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 006b4: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 006bc: ds_load_b32 v7, v6 offset:11648
    dd 0xd8d80080, 0x61000004    ; 006c4: ds_load_b32 v97, v4 offset:128
    dd 0xcc350000, 0x0a02c109, 0xcc334040, 0x05025130    ; 006cc: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[48:63], v[40:47], v[64:71], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 006dc: v_nop
    dd 0x7e000000    ; 006e0: v_nop
    dd 0x7e000000    ; 006e4: v_nop
    dd 0x7e000000    ; 006e8: v_nop
    dd 0xbfcb0002    ; 006ec: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 006f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 006f4: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 006fc: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 00704: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00708: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x30000005    ; 0070c: ds_load_b128 v[48:51], v5 offset:6912
    dd 0xdbfc1b40, 0x34000005    ; 00714: ds_load_b128 v[52:55], v5 offset:6976
    dd 0xdbfc1b20, 0x38000005    ; 0071c: ds_load_b128 v[56:59], v5 offset:6944
    dd 0xdbfc1b60, 0x3c000005    ; 00724: ds_load_b128 v[60:63], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 0072c: ds_load_b32 v9, v6 offset:11712
    dd 0xdbfc0c00, 0x28000008    ; 00734: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 0073c: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c307, 0xcc334040, 0x05024110    ; 00744: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00754: v_nop
    dd 0x7e000000    ; 00758: v_nop
    dd 0x7e000000    ; 0075c: v_nop
    dd 0x7e000000    ; 00760: v_nop
    dd 0xbfc60000    ; 00764: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00000800    ; 00768: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00770: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00002000    ; 00774: s_mov_b32 s72, 0x2000
    dd 0x804e4824    ; 0077c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00780: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00784: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0078c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00790: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0079c: v_nop
    dd 0xbf880f9f    ; 007a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 007a4: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 007ac: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 007b4: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 007bc: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 007c4: ds_load_b32 v7, v6 offset:11776
    dd 0xd8d80100, 0x60000004    ; 007cc: ds_load_b32 v96, v4 offset:256
    dd 0xcc350000, 0x0a02c309, 0xcc334040, 0x05025130    ; 007d4: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[48:63], v[40:47], v[64:71], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 007e4: v_nop
    dd 0x7e000000    ; 007e8: v_nop
    dd 0x7e000000    ; 007ec: v_nop
    dd 0x7e000000    ; 007f0: v_nop
    dd 0xbfcb0002    ; 007f4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 007f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 007fc: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00804: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 0080c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00810: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x30000005    ; 00814: ds_load_b128 v[48:51], v5
    dd 0xdbfc0040, 0x34000005    ; 0081c: ds_load_b128 v[52:55], v5 offset:64
    dd 0xdbfc0020, 0x38000005    ; 00824: ds_load_b128 v[56:59], v5 offset:32
    dd 0xdbfc0060, 0x3c000005    ; 0082c: ds_load_b128 v[60:63], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 00834: ds_load_b32 v9, v6 offset:11520
    dd 0xdbfc1400, 0x28000008    ; 0083c: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00844: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c107, 0xcc334040, 0x05024110    ; 0084c: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 0085c: v_nop
    dd 0x7e000000    ; 00860: v_nop
    dd 0x7e000000    ; 00864: v_nop
    dd 0x7e000000    ; 00868: v_nop
    dd 0xbfc60000    ; 0086c: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00001000    ; 00870: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00878: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00002800    ; 0087c: s_mov_b32 s72, 0x2800
    dd 0x804e4824    ; 00884: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00888: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0088c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00894: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00898: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 008a4: v_nop
    dd 0xbf880f9f    ; 008a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 008ac: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 008b4: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 008bc: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 008c4: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 008cc: ds_load_b32 v7, v6 offset:11584
    dd 0xd8d80180, 0x61000004    ; 008d4: ds_load_b32 v97, v4 offset:384
    dd 0xcc350000, 0x0a02c109, 0xcc334048, 0x05225130    ; 008dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 008ec: v_nop
    dd 0x7e000000    ; 008f0: v_nop
    dd 0x7e000000    ; 008f4: v_nop
    dd 0x7e000000    ; 008f8: v_nop
    dd 0xbfcb0002    ; 008fc: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00900: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00904: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 0090c: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00914: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00918: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x30000005    ; 0091c: ds_load_b128 v[48:51], v5 offset:4608
    dd 0xdbfc1240, 0x34000005    ; 00924: ds_load_b128 v[52:55], v5 offset:4672
    dd 0xdbfc1220, 0x38000005    ; 0092c: ds_load_b128 v[56:59], v5 offset:4640
    dd 0xdbfc1260, 0x3c000005    ; 00934: ds_load_b128 v[60:63], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 0093c: ds_load_b32 v9, v6 offset:11648
    dd 0xdbfc0400, 0x28000008    ; 00944: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 0094c: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c307, 0xcc334048, 0x05224110    ; 00954: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:39], v[72:79], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00964: v_nop
    dd 0x7e000000    ; 00968: v_nop
    dd 0x7e000000    ; 0096c: v_nop
    dd 0x7e000000    ; 00970: v_nop
    dd 0xbfc60000    ; 00974: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00978: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00003000    ; 0097c: s_mov_b32 s72, 0x3000
    dd 0x804e4824    ; 00984: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00988: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0098c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00994: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00998: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 009a4: v_nop
    dd 0xbf880f9f    ; 009a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 009ac: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 009b4: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 009bc: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 009c4: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 009cc: ds_load_b32 v7, v6 offset:11712
    dd 0xd8d80200, 0x60000004    ; 009d4: ds_load_b32 v96, v4 offset:512
    dd 0xcc350000, 0x0a02c309, 0xcc334048, 0x05225130    ; 009dc: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 009ec: v_nop
    dd 0x7e000000    ; 009f0: v_nop
    dd 0x7e000000    ; 009f4: v_nop
    dd 0x7e000000    ; 009f8: v_nop
    dd 0xbfcb0002    ; 009fc: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00a00: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 00a04: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 00a0c: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 00a14: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00a18: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x30000005    ; 00a1c: ds_load_b128 v[48:51], v5 offset:9216
    dd 0xdbfc2440, 0x34000005    ; 00a24: ds_load_b128 v[52:55], v5 offset:9280
    dd 0xdbfc2420, 0x38000005    ; 00a2c: ds_load_b128 v[56:59], v5 offset:9248
    dd 0xdbfc2460, 0x3c000005    ; 00a34: ds_load_b128 v[60:63], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 00a3c: ds_load_b32 v9, v6 offset:11776
    dd 0xdbfc0c00, 0x28000008    ; 00a44: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 00a4c: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c107, 0xcc334048, 0x05224110    ; 00a54: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:39], v[72:79], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00a64: v_nop
    dd 0x7e000000    ; 00a68: v_nop
    dd 0x7e000000    ; 00a6c: v_nop
    dd 0x7e000000    ; 00a70: v_nop
    dd 0xbfc60000    ; 00a74: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00000800    ; 00a78: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00a80: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00003800    ; 00a84: s_mov_b32 s72, 0x3800
    dd 0x804e4824    ; 00a8c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00a90: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00a94: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00a9c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00aa0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00aac: v_nop
    dd 0xbf880f9f    ; 00ab0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x10000005    ; 00ab4: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 00abc: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 00ac4: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 00acc: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 00ad4: ds_load_b32 v7, v6 offset:11520
    dd 0xd8d80280, 0x61000004    ; 00adc: ds_load_b32 v97, v4 offset:640
    dd 0xcc350000, 0x0a02c109, 0xcc334048, 0x05225130    ; 00ae4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00af4: v_nop
    dd 0x7e000000    ; 00af8: v_nop
    dd 0x7e000000    ; 00afc: v_nop
    dd 0x7e000000    ; 00b00: v_nop
    dd 0xbfcb0002    ; 00b04: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00b08: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 00b0c: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00b14: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 00b1c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00b20: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x30000005    ; 00b24: ds_load_b128 v[48:51], v5 offset:2304
    dd 0xdbfc0940, 0x34000005    ; 00b2c: ds_load_b128 v[52:55], v5 offset:2368
    dd 0xdbfc0920, 0x38000005    ; 00b34: ds_load_b128 v[56:59], v5 offset:2336
    dd 0xdbfc0960, 0x3c000005    ; 00b3c: ds_load_b128 v[60:63], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 00b44: ds_load_b32 v9, v6 offset:11584
    dd 0xdbfc1400, 0x28000008    ; 00b4c: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00b54: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c307, 0xcc334050, 0x05424110    ; 00b5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00b6c: v_nop
    dd 0x7e000000    ; 00b70: v_nop
    dd 0x7e000000    ; 00b74: v_nop
    dd 0x7e000000    ; 00b78: v_nop
    dd 0xbfc60000    ; 00b7c: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00001000    ; 00b80: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00b88: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00004000    ; 00b8c: s_mov_b32 s72, 0x4000
    dd 0x804e4824    ; 00b94: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00b98: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00b9c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00ba4: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00ba8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00bb4: v_nop
    dd 0xbf880f9f    ; 00bb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 00bbc: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 00bc4: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 00bcc: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 00bd4: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 00bdc: ds_load_b32 v7, v6 offset:11648
    dd 0xd8d80300, 0x60000004    ; 00be4: ds_load_b32 v96, v4 offset:768
    dd 0xcc350000, 0x0a02c309, 0xcc334050, 0x05425130    ; 00bec: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[48:63], v[40:47], v[80:87], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00bfc: v_nop
    dd 0x7e000000    ; 00c00: v_nop
    dd 0x7e000000    ; 00c04: v_nop
    dd 0x7e000000    ; 00c08: v_nop
    dd 0xbfcb0002    ; 00c0c: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00c10: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00c14: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 00c1c: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00c24: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00c28: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x30000005    ; 00c2c: ds_load_b128 v[48:51], v5 offset:6912
    dd 0xdbfc1b40, 0x34000005    ; 00c34: ds_load_b128 v[52:55], v5 offset:6976
    dd 0xdbfc1b20, 0x38000005    ; 00c3c: ds_load_b128 v[56:59], v5 offset:6944
    dd 0xdbfc1b60, 0x3c000005    ; 00c44: ds_load_b128 v[60:63], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 00c4c: ds_load_b32 v9, v6 offset:11712
    dd 0xdbfc0400, 0x28000008    ; 00c54: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00c5c: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c107, 0xcc334050, 0x05424110    ; 00c64: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00c74: v_nop
    dd 0x7e000000    ; 00c78: v_nop
    dd 0x7e000000    ; 00c7c: v_nop
    dd 0x7e000000    ; 00c80: v_nop
    dd 0xbfc60000    ; 00c84: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00c88: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00004800    ; 00c8c: s_mov_b32 s72, 0x4800
    dd 0x804e4824    ; 00c94: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00c98: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00c9c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00ca4: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00ca8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00cb4: v_nop
    dd 0xbf880f9f    ; 00cb8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 00cbc: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 00cc4: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 00ccc: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 00cd4: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 00cdc: ds_load_b32 v7, v6 offset:11776
    dd 0xd8d80380, 0x61000004    ; 00ce4: ds_load_b32 v97, v4 offset:896
    dd 0xcc350000, 0x0a02c109, 0xcc334050, 0x05425130    ; 00cec: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[48:63], v[40:47], v[80:87], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00cfc: v_nop
    dd 0x7e000000    ; 00d00: v_nop
    dd 0x7e000000    ; 00d04: v_nop
    dd 0x7e000000    ; 00d08: v_nop
    dd 0xbfcb0002    ; 00d0c: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00d10: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 00d14: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 00d1c: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 00d24: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00d28: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x30000005    ; 00d2c: ds_load_b128 v[48:51], v5
    dd 0xdbfc0040, 0x34000005    ; 00d34: ds_load_b128 v[52:55], v5 offset:64
    dd 0xdbfc0020, 0x38000005    ; 00d3c: ds_load_b128 v[56:59], v5 offset:32
    dd 0xdbfc0060, 0x3c000005    ; 00d44: ds_load_b128 v[60:63], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 00d4c: ds_load_b32 v9, v6 offset:11520
    dd 0xdbfc0c00, 0x28000008    ; 00d54: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 00d5c: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c307, 0xcc334050, 0x05424110    ; 00d64: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00d74: v_nop
    dd 0x7e000000    ; 00d78: v_nop
    dd 0x7e000000    ; 00d7c: v_nop
    dd 0x7e000000    ; 00d80: v_nop
    dd 0xbfc60000    ; 00d84: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00d88: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 00d8c: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 00d94: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 00d9c: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 00da4: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 00dac: ds_load_b32 v7, v6 offset:11584
    dd 0xd8d80400, 0x60000004    ; 00db4: ds_load_b32 v96, v4 offset:1024
    dd 0xcc350000, 0x0a02c309, 0xcc334058, 0x05625130    ; 00dbc: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00dcc: v_nop
    dd 0x7e000000    ; 00dd0: v_nop
    dd 0x7e000000    ; 00dd4: v_nop
    dd 0x7e000000    ; 00dd8: v_nop
    dd 0xbfcb0001    ; 00ddc: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 00de0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 00de4: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00dec: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 00df4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00df8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x30000005    ; 00dfc: ds_load_b128 v[48:51], v5 offset:4608
    dd 0xdbfc1240, 0x34000005    ; 00e04: ds_load_b128 v[52:55], v5 offset:4672
    dd 0xdbfc1220, 0x38000005    ; 00e0c: ds_load_b128 v[56:59], v5 offset:4640
    dd 0xdbfc1260, 0x3c000005    ; 00e14: ds_load_b128 v[60:63], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 00e1c: ds_load_b32 v9, v6 offset:11648
    dd 0xdbfc1400, 0x28000008    ; 00e24: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00e2c: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c107, 0xcc334058, 0x05624110    ; 00e34: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:39], v[88:95], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00e44: v_nop
    dd 0x7e000000    ; 00e48: v_nop
    dd 0x7e000000    ; 00e4c: v_nop
    dd 0x7e000000    ; 00e50: v_nop
    dd 0xbfc60000    ; 00e54: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00e58: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 00e5c: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 00e64: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 00e6c: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 00e74: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 00e7c: ds_load_b32 v7, v6 offset:11712
    dd 0xd8d80480, 0x61000004    ; 00e84: ds_load_b32 v97, v4 offset:1152
    dd 0xcc350000, 0x0a02c109, 0xcc334058, 0x05625130    ; 00e8c: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00e9c: v_nop
    dd 0x7e000000    ; 00ea0: v_nop
    dd 0x7e000000    ; 00ea4: v_nop
    dd 0x7e000000    ; 00ea8: v_nop
    dd 0xbfcb0000    ; 00eac: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 00eb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00eb4: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 00ebc: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00ec4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00ec8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x30000005    ; 00ecc: ds_load_b128 v[48:51], v5 offset:9216
    dd 0xdbfc2440, 0x34000005    ; 00ed4: ds_load_b128 v[52:55], v5 offset:9280
    dd 0xdbfc2420, 0x38000005    ; 00edc: ds_load_b128 v[56:59], v5 offset:9248
    dd 0xdbfc2460, 0x3c000005    ; 00ee4: ds_load_b128 v[60:63], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 00eec: ds_load_b32 v9, v6 offset:11776
    dd 0xdbfc0400, 0x28000008    ; 00ef4: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00efc: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c307, 0xcc334058, 0x05624110    ; 00f04: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:39], v[88:95], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00f14: v_nop
    dd 0x7e000000    ; 00f18: v_nop
    dd 0x7e000000    ; 00f1c: v_nop
    dd 0x7e000000    ; 00f20: v_nop
    dd 0xbfc60000    ; 00f24: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0a02c309, 0xcc334058, 0x05625130    ; 00f28: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00f38: v_nop
    dd 0x7e000000    ; 00f3c: v_nop
    dd 0x7e000000    ; 00f40: v_nop
    dd 0x7e000000    ; 00f44: v_nop
    dd 0xbfcb0000    ; 00f48: s_wait_tensorcnt 0x0
    dd 0xbfc70000    ; 00f4c: s_wait_kmcnt 0x0
    dd 0x4a180245    ; 00f50: v_add_nc_u32_e32 v12, s69, v1
    dd 0xbf0a885a    ; 00f54: s_cmp_lt_u32 s90, 8
    dd 0x9844885a    ; 00f58: s_cselect_b32 s68, s90, 8
    dd 0x80c6885a    ; 00f5c: s_sub_co_u32 s70, s90, 8
    dd 0xbf0a885a    ; 00f60: s_cmp_lt_u32 s90, 8
    dd 0x98464680    ; 00f64: s_cselect_b32 s70, 0, s70
    dd 0x7c940480    ; 00f68: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf06821b    ; 00f6c: s_cmp_eq_u32 s27, 2
    dd 0xbfa200ce    ; 00f70: s_cbranch_scc1 206
    dd 0xbf068046    ; 00f74: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 00f78: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 00f7c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0230    ; 00f84: v_mov_b32_e32 v15, s48
    dd 0x021e1e38    ; 00f88: v_cndmask_b32_e32 v15, s56, v15, vcc_lo
    dd 0xd72c0010, 0x00002b0f    ; 00f8c: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 00f94: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 00f98: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 00f9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x20000000, 0x00000010    ; 00fa0: global_store_b32 v16, v64, s[18:19]
    dd 0xee068012, 0x24000000, 0x00004010    ; 00fac: global_store_b32 v16, v72, s[18:19] offset:64
    dd 0xee068012, 0x28000000, 0x00008010    ; 00fb8: global_store_b32 v16, v80, s[18:19] offset:128
    dd 0xee068012, 0x2c000000, 0x0000c010    ; 00fc4: global_store_b32 v16, v88, s[18:19] offset:192
    dd 0xbf0a4481    ; 00fd0: s_cmp_lt_u32 1, s68
    dd 0xbfa105d8    ; 00fd4: s_cbranch_scc0 1496
    dd 0xbf068146    ; 00fd8: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 00fdc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 00fe0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 00fe4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0231    ; 00fec: v_mov_b32_e32 v15, s49
    dd 0x021e1e39    ; 00ff0: v_cndmask_b32_e32 v15, s57, v15, vcc_lo
    dd 0xd72c0011, 0x00002b0f    ; 00ff4: v_mul_lo_u32 v17, v15, s21
    dd 0x4a221911    ; 00ffc: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 01000: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 01004: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x20800000, 0x00000011    ; 01008: global_store_b32 v17, v65, s[18:19]
    dd 0xee068012, 0x24800000, 0x00004011    ; 01014: global_store_b32 v17, v73, s[18:19] offset:64
    dd 0xee068012, 0x28800000, 0x00008011    ; 01020: global_store_b32 v17, v81, s[18:19] offset:128
    dd 0xee068012, 0x2c800000, 0x0000c011    ; 0102c: global_store_b32 v17, v89, s[18:19] offset:192
    dd 0xbf0a4482    ; 01038: s_cmp_lt_u32 2, s68
    dd 0xbfa105be    ; 0103c: s_cbranch_scc0 1470
    dd 0xbf068246    ; 01040: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 01044: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01048: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0104c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0232    ; 01054: v_mov_b32_e32 v15, s50
    dd 0x021e1e3a    ; 01058: v_cndmask_b32_e32 v15, s58, v15, vcc_lo
    dd 0xd72c0012, 0x00002b0f    ; 0105c: v_mul_lo_u32 v18, v15, s21
    dd 0x4a241912    ; 01064: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 01068: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 0106c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x21000000, 0x00000012    ; 01070: global_store_b32 v18, v66, s[18:19]
    dd 0xee068012, 0x25000000, 0x00004012    ; 0107c: global_store_b32 v18, v74, s[18:19] offset:64
    dd 0xee068012, 0x29000000, 0x00008012    ; 01088: global_store_b32 v18, v82, s[18:19] offset:128
    dd 0xee068012, 0x2d000000, 0x0000c012    ; 01094: global_store_b32 v18, v90, s[18:19] offset:192
    dd 0xbf0a4483    ; 010a0: s_cmp_lt_u32 3, s68
    dd 0xbfa105a4    ; 010a4: s_cbranch_scc0 1444
    dd 0xbf068346    ; 010a8: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 010ac: s_cbranch_scc0 3
    dd 0xbfc50000    ; 010b0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 010b4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0233    ; 010bc: v_mov_b32_e32 v15, s51
    dd 0x021e1e3b    ; 010c0: v_cndmask_b32_e32 v15, s59, v15, vcc_lo
    dd 0xd72c0013, 0x00002b0f    ; 010c4: v_mul_lo_u32 v19, v15, s21
    dd 0x4a261913    ; 010cc: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 010d0: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 010d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x21800000, 0x00000013    ; 010d8: global_store_b32 v19, v67, s[18:19]
    dd 0xee068012, 0x25800000, 0x00004013    ; 010e4: global_store_b32 v19, v75, s[18:19] offset:64
    dd 0xee068012, 0x29800000, 0x00008013    ; 010f0: global_store_b32 v19, v83, s[18:19] offset:128
    dd 0xee068012, 0x2d800000, 0x0000c013    ; 010fc: global_store_b32 v19, v91, s[18:19] offset:192
    dd 0xbf0a4484    ; 01108: s_cmp_lt_u32 4, s68
    dd 0xbfa1058a    ; 0110c: s_cbranch_scc0 1418
    dd 0xbf068446    ; 01110: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 01114: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01118: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0111c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0234    ; 01124: v_mov_b32_e32 v15, s52
    dd 0x021e1e3c    ; 01128: v_cndmask_b32_e32 v15, s60, v15, vcc_lo
    dd 0xd72c0014, 0x00002b0f    ; 0112c: v_mul_lo_u32 v20, v15, s21
    dd 0x4a281914    ; 01134: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 01138: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 0113c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x22000000, 0x00000014    ; 01140: global_store_b32 v20, v68, s[18:19]
    dd 0xee068012, 0x26000000, 0x00004014    ; 0114c: global_store_b32 v20, v76, s[18:19] offset:64
    dd 0xee068012, 0x2a000000, 0x00008014    ; 01158: global_store_b32 v20, v84, s[18:19] offset:128
    dd 0xee068012, 0x2e000000, 0x0000c014    ; 01164: global_store_b32 v20, v92, s[18:19] offset:192
    dd 0xbf0a4485    ; 01170: s_cmp_lt_u32 5, s68
    dd 0xbfa10570    ; 01174: s_cbranch_scc0 1392
    dd 0xbf068546    ; 01178: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 0117c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01180: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01184: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0235    ; 0118c: v_mov_b32_e32 v15, s53
    dd 0x021e1e3d    ; 01190: v_cndmask_b32_e32 v15, s61, v15, vcc_lo
    dd 0xd72c0015, 0x00002b0f    ; 01194: v_mul_lo_u32 v21, v15, s21
    dd 0x4a2a1915    ; 0119c: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 011a0: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 011a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x22800000, 0x00000015    ; 011a8: global_store_b32 v21, v69, s[18:19]
    dd 0xee068012, 0x26800000, 0x00004015    ; 011b4: global_store_b32 v21, v77, s[18:19] offset:64
    dd 0xee068012, 0x2a800000, 0x00008015    ; 011c0: global_store_b32 v21, v85, s[18:19] offset:128
    dd 0xee068012, 0x2e800000, 0x0000c015    ; 011cc: global_store_b32 v21, v93, s[18:19] offset:192
    dd 0xbf0a4486    ; 011d8: s_cmp_lt_u32 6, s68
    dd 0xbfa10556    ; 011dc: s_cbranch_scc0 1366
    dd 0xbf068646    ; 011e0: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 011e4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 011e8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 011ec: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0236    ; 011f4: v_mov_b32_e32 v15, s54
    dd 0x021e1e3e    ; 011f8: v_cndmask_b32_e32 v15, s62, v15, vcc_lo
    dd 0xd72c0016, 0x00002b0f    ; 011fc: v_mul_lo_u32 v22, v15, s21
    dd 0x4a2c1916    ; 01204: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 01208: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 0120c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x23000000, 0x00000016    ; 01210: global_store_b32 v22, v70, s[18:19]
    dd 0xee068012, 0x27000000, 0x00004016    ; 0121c: global_store_b32 v22, v78, s[18:19] offset:64
    dd 0xee068012, 0x2b000000, 0x00008016    ; 01228: global_store_b32 v22, v86, s[18:19] offset:128
    dd 0xee068012, 0x2f000000, 0x0000c016    ; 01234: global_store_b32 v22, v94, s[18:19] offset:192
    dd 0xbf0a4487    ; 01240: s_cmp_lt_u32 7, s68
    dd 0xbfa1053c    ; 01244: s_cbranch_scc0 1340
    dd 0xbf068746    ; 01248: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 0124c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01250: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01254: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0237    ; 0125c: v_mov_b32_e32 v15, s55
    dd 0x021e1e3f    ; 01260: v_cndmask_b32_e32 v15, s63, v15, vcc_lo
    dd 0xd72c0017, 0x00002b0f    ; 01264: v_mul_lo_u32 v23, v15, s21
    dd 0x4a2e1917    ; 0126c: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 01270: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 01274: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x23800000, 0x00000017    ; 01278: global_store_b32 v23, v71, s[18:19]
    dd 0xee068012, 0x27800000, 0x00004017    ; 01284: global_store_b32 v23, v79, s[18:19] offset:64
    dd 0xee068012, 0x2b800000, 0x00008017    ; 01290: global_store_b32 v23, v87, s[18:19] offset:128
    dd 0xee068012, 0x2f800000, 0x0000c017    ; 0129c: global_store_b32 v23, v95, s[18:19] offset:192
    dd 0xbfa00523    ; 012a8: s_branch 1315
    dd 0xbf068046    ; 012ac: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 012b0: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 012b4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0230    ; 012bc: v_mov_b32_e32 v15, s48
    dd 0x021e1e38    ; 012c0: v_cndmask_b32_e32 v15, s56, v15, vcc_lo
    dd 0xd72c0010, 0x00002b0f    ; 012c4: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 012cc: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 012d0: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 012d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20080000, 0x00000010    ; 012d8: global_atomic_add_f32 v16, v64, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24080000, 0x00004010    ; 012e4: global_atomic_add_f32 v16, v72, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28080000, 0x00008010    ; 012f0: global_atomic_add_f32 v16, v80, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c080000, 0x0000c010    ; 012fc: global_atomic_add_f32 v16, v88, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4481    ; 01308: s_cmp_lt_u32 1, s68
    dd 0xbfa1050a    ; 0130c: s_cbranch_scc0 1290
    dd 0xbf068146    ; 01310: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 01314: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01318: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0131c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0231    ; 01324: v_mov_b32_e32 v15, s49
    dd 0x021e1e39    ; 01328: v_cndmask_b32_e32 v15, s57, v15, vcc_lo
    dd 0xd72c0011, 0x00002b0f    ; 0132c: v_mul_lo_u32 v17, v15, s21
    dd 0x4a221911    ; 01334: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 01338: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 0133c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20880000, 0x00000011    ; 01340: global_atomic_add_f32 v17, v65, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24880000, 0x00004011    ; 0134c: global_atomic_add_f32 v17, v73, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28880000, 0x00008011    ; 01358: global_atomic_add_f32 v17, v81, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c880000, 0x0000c011    ; 01364: global_atomic_add_f32 v17, v89, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4482    ; 01370: s_cmp_lt_u32 2, s68
    dd 0xbfa104f0    ; 01374: s_cbranch_scc0 1264
    dd 0xbf068246    ; 01378: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 0137c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01380: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01384: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0232    ; 0138c: v_mov_b32_e32 v15, s50
    dd 0x021e1e3a    ; 01390: v_cndmask_b32_e32 v15, s58, v15, vcc_lo
    dd 0xd72c0012, 0x00002b0f    ; 01394: v_mul_lo_u32 v18, v15, s21
    dd 0x4a241912    ; 0139c: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 013a0: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 013a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21080000, 0x00000012    ; 013a8: global_atomic_add_f32 v18, v66, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25080000, 0x00004012    ; 013b4: global_atomic_add_f32 v18, v74, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29080000, 0x00008012    ; 013c0: global_atomic_add_f32 v18, v82, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d080000, 0x0000c012    ; 013cc: global_atomic_add_f32 v18, v90, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4483    ; 013d8: s_cmp_lt_u32 3, s68
    dd 0xbfa104d6    ; 013dc: s_cbranch_scc0 1238
    dd 0xbf068346    ; 013e0: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 013e4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 013e8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 013ec: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0233    ; 013f4: v_mov_b32_e32 v15, s51
    dd 0x021e1e3b    ; 013f8: v_cndmask_b32_e32 v15, s59, v15, vcc_lo
    dd 0xd72c0013, 0x00002b0f    ; 013fc: v_mul_lo_u32 v19, v15, s21
    dd 0x4a261913    ; 01404: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 01408: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 0140c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21880000, 0x00000013    ; 01410: global_atomic_add_f32 v19, v67, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25880000, 0x00004013    ; 0141c: global_atomic_add_f32 v19, v75, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29880000, 0x00008013    ; 01428: global_atomic_add_f32 v19, v83, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d880000, 0x0000c013    ; 01434: global_atomic_add_f32 v19, v91, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4484    ; 01440: s_cmp_lt_u32 4, s68
    dd 0xbfa104bc    ; 01444: s_cbranch_scc0 1212
    dd 0xbf068446    ; 01448: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 0144c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01450: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01454: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0234    ; 0145c: v_mov_b32_e32 v15, s52
    dd 0x021e1e3c    ; 01460: v_cndmask_b32_e32 v15, s60, v15, vcc_lo
    dd 0xd72c0014, 0x00002b0f    ; 01464: v_mul_lo_u32 v20, v15, s21
    dd 0x4a281914    ; 0146c: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 01470: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 01474: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22080000, 0x00000014    ; 01478: global_atomic_add_f32 v20, v68, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26080000, 0x00004014    ; 01484: global_atomic_add_f32 v20, v76, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a080000, 0x00008014    ; 01490: global_atomic_add_f32 v20, v84, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e080000, 0x0000c014    ; 0149c: global_atomic_add_f32 v20, v92, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4485    ; 014a8: s_cmp_lt_u32 5, s68
    dd 0xbfa104a2    ; 014ac: s_cbranch_scc0 1186
    dd 0xbf068546    ; 014b0: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 014b4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 014b8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 014bc: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0235    ; 014c4: v_mov_b32_e32 v15, s53
    dd 0x021e1e3d    ; 014c8: v_cndmask_b32_e32 v15, s61, v15, vcc_lo
    dd 0xd72c0015, 0x00002b0f    ; 014cc: v_mul_lo_u32 v21, v15, s21
    dd 0x4a2a1915    ; 014d4: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 014d8: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 014dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22880000, 0x00000015    ; 014e0: global_atomic_add_f32 v21, v69, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26880000, 0x00004015    ; 014ec: global_atomic_add_f32 v21, v77, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a880000, 0x00008015    ; 014f8: global_atomic_add_f32 v21, v85, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e880000, 0x0000c015    ; 01504: global_atomic_add_f32 v21, v93, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4486    ; 01510: s_cmp_lt_u32 6, s68
    dd 0xbfa10488    ; 01514: s_cbranch_scc0 1160
    dd 0xbf068646    ; 01518: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 0151c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01520: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01524: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0236    ; 0152c: v_mov_b32_e32 v15, s54
    dd 0x021e1e3e    ; 01530: v_cndmask_b32_e32 v15, s62, v15, vcc_lo
    dd 0xd72c0016, 0x00002b0f    ; 01534: v_mul_lo_u32 v22, v15, s21
    dd 0x4a2c1916    ; 0153c: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 01540: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 01544: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23080000, 0x00000016    ; 01548: global_atomic_add_f32 v22, v70, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27080000, 0x00004016    ; 01554: global_atomic_add_f32 v22, v78, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b080000, 0x00008016    ; 01560: global_atomic_add_f32 v22, v86, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f080000, 0x0000c016    ; 0156c: global_atomic_add_f32 v22, v94, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4487    ; 01578: s_cmp_lt_u32 7, s68
    dd 0xbfa1046e    ; 0157c: s_cbranch_scc0 1134
    dd 0xbf068746    ; 01580: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 01584: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01588: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0158c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0237    ; 01594: v_mov_b32_e32 v15, s55
    dd 0x021e1e3f    ; 01598: v_cndmask_b32_e32 v15, s63, v15, vcc_lo
    dd 0xd72c0017, 0x00002b0f    ; 0159c: v_mul_lo_u32 v23, v15, s21
    dd 0x4a2e1917    ; 015a4: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 015a8: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 015ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23880000, 0x00000017    ; 015b0: global_atomic_add_f32 v23, v71, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27880000, 0x00004017    ; 015bc: global_atomic_add_f32 v23, v79, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b880000, 0x00008017    ; 015c8: global_atomic_add_f32 v23, v87, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f880000, 0x0000c017    ; 015d4: global_atomic_add_f32 v23, v95, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbfa00455    ; 015e0: s_branch 1109
    dd 0xf4004300, 0xf80000b0    ; 015e4: s_load_b128 s[12:15], s[0:1], 0xb0
    dd 0xf4004900, 0xf80000c8    ; 015ec: s_load_b128 s[36:39], s[0:1], 0xc8
    dd 0xbfc70000    ; 015f4: s_wait_kmcnt 0x0
    dd 0xbf10800c    ; 015f8: s_cmp_eq_u64 s[12:13], 0
    dd 0xbfa2044f    ; 015fc: s_cbranch_scc1 1103
    dd 0xbf10800e    ; 01600: s_cmp_eq_u64 s[14:15], 0
    dd 0xbfa2044d    ; 01604: s_cbranch_scc1 1101
    dd 0x8442801e    ; 01608: s_lshl_b32 s66, s30, 0
    dd 0xbf108024    ; 0160c: s_cmp_eq_u64 s[36:37], 0
    dd 0xbfa20007    ; 01610: s_cbranch_scc1 7
    dd 0xbf108026    ; 01614: s_cmp_eq_u64 s[38:39], 0
    dd 0xbfa20448    ; 01618: s_cbranch_scc1 1096
    dd 0xbe880024    ; 0161c: s_mov_b32 s8, s36
    dd 0xbe890025    ; 01620: s_mov_b32 s9, s37
    dd 0xbe8a0026    ; 01624: s_mov_b32 s10, s38
    dd 0xbe8b0027    ; 01628: s_mov_b32 s11, s39
    dd 0xbfa00001    ; 0162c: s_branch 1
    dd 0x80421442    ; 01630: s_add_co_u32 s66, s66, s20
    dd 0x8464841e    ; 01634: s_lshl_b32 s100, s30, 4
    dd 0xbec80064    ; 01638: s_mov_b32 s72, s100
    dd 0xbede0042    ; 0163c: s_mov_b32 s94, s66
    dd 0x80c94822    ; 01640: s_sub_co_u32 s73, s34, s72
    dd 0xbf0a2248    ; 01644: s_cmp_lt_u32 s72, s34
    dd 0x98498049    ; 01648: s_cselect_b32 s73, s73, 0
    dd 0xbf0a9049    ; 0164c: s_cmp_lt_u32 s73, 16
    dd 0x985a9049    ; 01650: s_cselect_b32 s90, s73, 16
    dd 0x8445891f    ; 01654: s_lshl_b32 s69, s31, 9
    dd 0x84488603    ; 01658: s_lshl_b32 s72, s3, 6
    dd 0x80454845    ; 0165c: s_add_co_u32 s69, s69, s72
    dd 0xbec600ff, 0x00000280    ; 01660: s_mov_b32 s70, 0x280
    dd 0x96484645    ; 01668: s_mul_i32 s72, s69, s70
    dd 0x96c94645    ; 0166c: s_mul_hi_u32 s73, s69, s70
    dd 0x800c480c    ; 01670: s_add_co_u32 s12, s12, s72
    dd 0x820d490d    ; 01674: s_add_co_ci_u32 s13, s13, s73
    dd 0x85488545    ; 01678: s_lshr_b32 s72, s69, 5
    dd 0x96499448    ; 0167c: s_mul_i32 s73, s72, 20
    dd 0x800e490e    ; 01680: s_add_co_u32 s14, s14, s73
    dd 0x820f800f    ; 01684: s_add_co_ci_u32 s15, s15, 0
    dd 0xf4000c07, 0xf8000000    ; 01688: s_load_b32 s48, s[14:15], 0x0
    dd 0xf4000c47, 0xf8000004    ; 01690: s_load_b32 s49, s[14:15], 0x4
    dd 0xf4000c87, 0xf8000008    ; 01698: s_load_b32 s50, s[14:15], 0x8
    dd 0xf4000cc7, 0xf800000c    ; 016a0: s_load_b32 s51, s[14:15], 0xc
    dd 0xf4000d07, 0xf8000010    ; 016a8: s_load_b32 s52, s[14:15], 0x10
    dd 0xf4000d47, 0xf8000014    ; 016b0: s_load_b32 s53, s[14:15], 0x14
    dd 0xf4000d87, 0xf8000018    ; 016b8: s_load_b32 s54, s[14:15], 0x18
    dd 0xf4000dc7, 0xf800001c    ; 016c0: s_load_b32 s55, s[14:15], 0x1c
    dd 0xf4000e07, 0xf8000020    ; 016c8: s_load_b32 s56, s[14:15], 0x20
    dd 0xf4000e47, 0xf8000024    ; 016d0: s_load_b32 s57, s[14:15], 0x24
    dd 0xbec600ff, 0x00002800    ; 016d8: s_mov_b32 s70, 0x2800
    dd 0xbea4000c    ; 016e0: s_mov_b32 s36, s12
    dd 0xbea5000d    ; 016e4: s_mov_b32 s37, s13
    dd 0x80284624    ; 016e8: s_add_co_u32 s40, s36, s70
    dd 0x82298025    ; 016ec: s_add_co_ci_u32 s41, s37, 0
    dd 0x802c4628    ; 016f0: s_add_co_u32 s44, s40, s70
    dd 0x822d8029    ; 016f4: s_add_co_ci_u32 s45, s41, 0
    dd 0x8040462c    ; 016f8: s_add_co_u32 s64, s44, s70
    dd 0x8241802d    ; 016fc: s_add_co_ci_u32 s65, s45, 0
    dd 0x3602008f    ; 01700: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 01704: v_lshrrev_b32_e32 v2, 4, v0
    dd 0x8b048303    ; 01708: s_and_b32 s4, s3, 3
    dd 0x85058203    ; 0170c: s_lshr_b32 s5, s3, 2
    dd 0x84498204    ; 01710: s_lshl_b32 s73, s4, 2
    dd 0x32380083    ; 01714: v_lshrrev_b32_e32 v28, 3, v0
    dd 0x4a383849    ; 01718: v_add_nc_u32_e32 v28, s73, v28
    dd 0x363c0087    ; 0171c: v_and_b32_e32 v30, 7, v0
    dd 0x303c3c84    ; 01720: v_lshlrev_b32_e32 v30, 4, v30
    dd 0xbeca00ff, 0x00000090    ; 01724: s_mov_b32 s74, 0x90
    dd 0xd72c000e, 0x0000951c    ; 0172c: v_mul_lo_u32 v14, v28, s74
    dd 0x4a1c3d0e    ; 01734: v_add_nc_u32_e32 v14, v14, v30
    dd 0xbecb00ff, 0x00000900    ; 01738: s_mov_b32 s75, 0x900
    dd 0x964b4b05    ; 01740: s_mul_i32 s75, s5, s75
    dd 0x4a1c1c4b    ; 01744: v_add_nc_u32_e32 v14, s75, v14
    dd 0x84498104    ; 01748: s_lshl_b32 s73, s4, 1
    dd 0x4a1e0449    ; 0174c: v_add_nc_u32_e32 v15, s73, v2
    dd 0x7e3e0284    ; 01750: v_mov_b32_e32 v31, 4
    dd 0x7c921e84    ; 01754: v_cmp_lt_u32_e32 vcc_lo, 4, v15
    dd 0x023e3f0f    ; 01758: v_cndmask_b32_e32 v31, v15, v31, vcc_lo
    dd 0x303e3e82    ; 0175c: v_lshlrev_b32_e32 v31, 2, v31
    dd 0x300e1e86    ; 01760: v_lshlrev_b32_e32 v7, 6, v15
    dd 0x303a0282    ; 01764: v_lshlrev_b32_e32 v29, 2, v1
    dd 0x4a0e3b07    ; 01768: v_add_nc_u32_e32 v7, v7, v29
    dd 0xbea000ff, 0x03010200    ; 0176c: s_mov_b32 s32, 0x3010200
    dd 0xbf06805a    ; 01774: s_cmp_eq_u32 s90, 0
    dd 0xbfa2002b    ; 01778: s_cbranch_scc1 43
    dd 0x8448845e    ; 0177c: s_lshl_b32 s72, s94, 4
    dd 0x96491748    ; 01780: s_mul_i32 s73, s72, s23
    dd 0x96ca1748    ; 01784: s_mul_hi_u32 s74, s72, s23
    dd 0x80064908    ; 01788: s_add_co_u32 s6, s8, s73
    dd 0x82074a09    ; 0178c: s_add_co_ci_u32 s7, s9, s74
    dd 0x96491848    ; 01790: s_mul_i32 s73, s72, s24
    dd 0x96ca1848    ; 01794: s_mul_hi_u32 s74, s72, s24
    dd 0x8000490a    ; 01798: s_add_co_u32 s0, s10, s73
    dd 0x82014a0b    ; 0179c: s_add_co_ci_u32 s1, s11, s74
    dd 0x80c8815a    ; 017a0: s_sub_co_u32 s72, s90, 1
    dd 0x7e3a0248    ; 017a4: v_mov_b32_e32 v29, s72
    dd 0x7c923848    ; 017a8: v_cmp_lt_u32_e32 vcc_lo, s72, v28
    dd 0x023a3b1c    ; 017ac: v_cndmask_b32_e32 v29, v28, v29, vcc_lo
    dd 0x844a8705    ; 017b0: s_lshl_b32 s74, s5, 7
    dd 0xd72c000d, 0x00002f1d    ; 017b4: v_mul_lo_u32 v13, v29, s23
    dd 0x4a1a3d0d    ; 017bc: v_add_nc_u32_e32 v13, v13, v30
    dd 0x4a1a1a4a    ; 017c0: v_add_nc_u32_e32 v13, s74, v13
    dd 0xbf880f9f    ; 017c4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c006, 0x00000010, 0x0000000d    ; 017c8: global_load_b128 v[16:19], v13, s[6:7]
    dd 0xee05c006, 0x00000014, 0x0001000d    ; 017d4: global_load_b128 v[20:23], v13, s[6:7] offset:256
    dd 0xbf0a8403    ; 017e0: s_cmp_lt_u32 s3, 4
    dd 0xbfa10004    ; 017e4: s_cbranch_scc0 4
    dd 0xee05c006, 0x00000018, 0x0002000d    ; 017e8: global_load_b128 v[24:27], v13, s[6:7] offset:512
    dd 0xbfa0000c    ; 017f4: s_branch 12
    dd 0xbf0a8703    ; 017f8: s_cmp_lt_u32 s3, 7
    dd 0xbfa1000a    ; 017fc: s_cbranch_scc0 10
    dd 0x7e3a0248    ; 01800: v_mov_b32_e32 v29, s72
    dd 0x7c920248    ; 01804: v_cmp_lt_u32_e32 vcc_lo, s72, v1
    dd 0x023a3b01    ; 01808: v_cndmask_b32_e32 v29, v1, v29, vcc_lo
    dd 0xd72c000f, 0x0000311d    ; 0180c: v_mul_lo_u32 v15, v29, s24
    dd 0x4a1e3f0f    ; 01814: v_add_nc_u32_e32 v15, v15, v31
    dd 0xbf880f9f    ; 01818: s_wait_alu depctr_va_vdst(0)
    dd 0xee050000, 0x0000000c, 0x0000000f    ; 0181c: global_load_b32 v12, v15, s[0:1]
    dd 0xbfc00000    ; 01828: s_wait_loadcnt 0x0
    dd 0xbf06805a    ; 0182c: s_cmp_eq_u32 s90, 0
    dd 0xbfa20011    ; 01830: s_cbranch_scc1 17
    dd 0xbf880f9f    ; 01834: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000100e    ; 01838: ds_store_b128 v14, v[16:19]
    dd 0xdb7c1200, 0x0000140e    ; 01840: ds_store_b128 v14, v[20:23] offset:4608
    dd 0xbf0a8403    ; 01848: s_cmp_lt_u32 s3, 4
    dd 0xbfa10003    ; 0184c: s_cbranch_scc0 3
    dd 0xdb7c2400, 0x0000180e    ; 01850: ds_store_b128 v14, v[24:27] offset:9216
    dd 0xbfa00007    ; 01858: s_branch 7
    dd 0xbf0a8703    ; 0185c: s_cmp_lt_u32 s3, 7
    dd 0xbfa10005    ; 01860: s_cbranch_scc0 5
    dd 0xd644000c, 0x0082190c    ; 01864: v_perm_b32 v12, v12, v12, s32
    dd 0xbf880f9f    ; 0186c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8342d00, 0x00000c07    ; 01870: ds_store_b32 v7, v12 offset:11520
    dd 0xbfc60000    ; 01878: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0187c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01880: s_barrier_wait 0xffff
    dd 0x300c0282    ; 01884: v_lshlrev_b32_e32 v6, 2, v1
    dd 0x30160483    ; 01888: v_lshlrev_b32_e32 v11, 3, v2
    dd 0x4a180245    ; 0188c: v_add_nc_u32_e32 v12, s69, v1
    dd 0x30380484    ; 01890: v_lshlrev_b32_e32 v28, 4, v2
    dd 0xbeca00ff, 0x00000090    ; 01894: s_mov_b32 s74, 0x90
    dd 0xd72c0005, 0x00009501    ; 0189c: v_mul_lo_u32 v5, v1, s74
    dd 0x4a0a3905    ; 018a4: v_add_nc_u32_e32 v5, v5, v28
    dd 0xbeca00ff, 0x00000280    ; 018a8: s_mov_b32 s74, 0x280
    dd 0xd72c0008, 0x00009501    ; 018b0: v_mul_lo_u32 v8, v1, s74
    dd 0x4a103908    ; 018b8: v_add_nc_u32_e32 v8, v8, v28
    dd 0xbf880f9f    ; 018bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000020, 0x00000008    ; 018c0: global_load_b128 v[32:35], v8, s[36:37]
    dd 0xee05c024, 0x00000024, 0x00004008    ; 018cc: global_load_b128 v[36:39], v8, s[36:37] offset:64
    dd 0xee05c024, 0x00000028, 0x00002008    ; 018d8: global_load_b128 v[40:43], v8, s[36:37] offset:32
    dd 0xee05c024, 0x0000002c, 0x00006008    ; 018e4: global_load_b128 v[44:47], v8, s[36:37] offset:96
    dd 0xbfc70000    ; 018f0: s_wait_kmcnt 0x0
    dd 0x7ec00230    ; 018f4: v_mov_b32_e32 v96, s48
    dd 0xd6440060, 0x0082c160    ; 018f8: v_perm_b32 v96, v96, v96, s32
    dd 0x7ec20231    ; 01900: v_mov_b32_e32 v97, s49
    dd 0xd6440061, 0x0082c361    ; 01904: v_perm_b32 v97, v97, v97, s32
    dd 0x7ec40232    ; 0190c: v_mov_b32_e32 v98, s50
    dd 0xd6440062, 0x0082c562    ; 01910: v_perm_b32 v98, v98, v98, s32
    dd 0x7ec60233    ; 01918: v_mov_b32_e32 v99, s51
    dd 0xd6440063, 0x0082c763    ; 0191c: v_perm_b32 v99, v99, v99, s32
    dd 0x7ec80234    ; 01924: v_mov_b32_e32 v100, s52
    dd 0xd6440064, 0x0082c964    ; 01928: v_perm_b32 v100, v100, v100, s32
    dd 0x7eca0235    ; 01930: v_mov_b32_e32 v101, s53
    dd 0xd6440065, 0x0082cb65    ; 01934: v_perm_b32 v101, v101, v101, s32
    dd 0x7ecc0236    ; 0193c: v_mov_b32_e32 v102, s54
    dd 0xd6440066, 0x0082cd66    ; 01940: v_perm_b32 v102, v102, v102, s32
    dd 0x7ece0237    ; 01948: v_mov_b32_e32 v103, s55
    dd 0xd6440067, 0x0082cf67    ; 0194c: v_perm_b32 v103, v103, v103, s32
    dd 0x7ed00238    ; 01954: v_mov_b32_e32 v104, s56
    dd 0xd6440068, 0x0082d168    ; 01958: v_perm_b32 v104, v104, v104, s32
    dd 0x7ed20239    ; 01960: v_mov_b32_e32 v105, s57
    dd 0xd6440069, 0x0082d369    ; 01964: v_perm_b32 v105, v105, v105, s32
    dd 0x7e800280    ; 0196c: v_mov_b32_e32 v64, 0
    dd 0x7e820280    ; 01970: v_mov_b32_e32 v65, 0
    dd 0x7e840280    ; 01974: v_mov_b32_e32 v66, 0
    dd 0x7e860280    ; 01978: v_mov_b32_e32 v67, 0
    dd 0x7e880280    ; 0197c: v_mov_b32_e32 v68, 0
    dd 0x7e8a0280    ; 01980: v_mov_b32_e32 v69, 0
    dd 0x7e8c0280    ; 01984: v_mov_b32_e32 v70, 0
    dd 0x7e8e0280    ; 01988: v_mov_b32_e32 v71, 0
    dd 0x7e900280    ; 0198c: v_mov_b32_e32 v72, 0
    dd 0x7e920280    ; 01990: v_mov_b32_e32 v73, 0
    dd 0x7e940280    ; 01994: v_mov_b32_e32 v74, 0
    dd 0x7e960280    ; 01998: v_mov_b32_e32 v75, 0
    dd 0x7e980280    ; 0199c: v_mov_b32_e32 v76, 0
    dd 0x7e9a0280    ; 019a0: v_mov_b32_e32 v77, 0
    dd 0x7e9c0280    ; 019a4: v_mov_b32_e32 v78, 0
    dd 0x7e9e0280    ; 019a8: v_mov_b32_e32 v79, 0
    dd 0x7ea00280    ; 019ac: v_mov_b32_e32 v80, 0
    dd 0x7ea20280    ; 019b0: v_mov_b32_e32 v81, 0
    dd 0x7ea40280    ; 019b4: v_mov_b32_e32 v82, 0
    dd 0x7ea60280    ; 019b8: v_mov_b32_e32 v83, 0
    dd 0x7ea80280    ; 019bc: v_mov_b32_e32 v84, 0
    dd 0x7eaa0280    ; 019c0: v_mov_b32_e32 v85, 0
    dd 0x7eac0280    ; 019c4: v_mov_b32_e32 v86, 0
    dd 0x7eae0280    ; 019c8: v_mov_b32_e32 v87, 0
    dd 0x7eb00280    ; 019cc: v_mov_b32_e32 v88, 0
    dd 0x7eb20280    ; 019d0: v_mov_b32_e32 v89, 0
    dd 0x7eb40280    ; 019d4: v_mov_b32_e32 v90, 0
    dd 0x7eb60280    ; 019d8: v_mov_b32_e32 v91, 0
    dd 0x7eb80280    ; 019dc: v_mov_b32_e32 v92, 0
    dd 0x7eba0280    ; 019e0: v_mov_b32_e32 v93, 0
    dd 0x7ebc0280    ; 019e4: v_mov_b32_e32 v94, 0
    dd 0x7ebe0280    ; 019e8: v_mov_b32_e32 v95, 0
    dd 0xbfc00000    ; 019ec: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 019f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000030, 0x00008008    ; 019f4: global_load_b128 v[48:51], v8, s[36:37] offset:128
    dd 0xee05c024, 0x00000034, 0x0000c008    ; 01a00: global_load_b128 v[52:55], v8, s[36:37] offset:192
    dd 0xee05c024, 0x00000038, 0x0000a008    ; 01a0c: global_load_b128 v[56:59], v8, s[36:37] offset:160
    dd 0xee05c024, 0x0000003c, 0x0000e008    ; 01a18: global_load_b128 v[60:63], v8, s[36:37] offset:224
    dd 0xdbfc0000, 0x10000005    ; 01a24: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 01a2c: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 01a34: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 01a3c: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 01a44: ds_load_b32 v7, v6 offset:11520
    dd 0xbfc60000    ; 01a4c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c107, 0xcc330040, 0x05024110    ; 01a50: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:47], v[64:71], v7, v96
    dd 0x7e000000    ; 01a60: v_nop
    dd 0x7e000000    ; 01a64: v_nop
    dd 0x7e000000    ; 01a68: v_nop
    dd 0x7e000000    ; 01a6c: v_nop
    dd 0xbfc00000    ; 01a70: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01a74: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000020, 0x00010008    ; 01a78: global_load_b128 v[32:35], v8, s[36:37] offset:256
    dd 0xee05c024, 0x00000024, 0x00014008    ; 01a84: global_load_b128 v[36:39], v8, s[36:37] offset:320
    dd 0xee05c024, 0x00000028, 0x00012008    ; 01a90: global_load_b128 v[40:43], v8, s[36:37] offset:288
    dd 0xee05c024, 0x0000002c, 0x00016008    ; 01a9c: global_load_b128 v[44:47], v8, s[36:37] offset:352
    dd 0xdbfc0900, 0x10000005    ; 01aa8: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 01ab0: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 01ab8: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 01ac0: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 01ac8: ds_load_b32 v7, v6 offset:11584
    dd 0xbfc60000    ; 01ad0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c307, 0xcc330040, 0x05026110    ; 01ad4: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[48:63], v[64:71], v7, v97
    dd 0x7e000000    ; 01ae4: v_nop
    dd 0x7e000000    ; 01ae8: v_nop
    dd 0x7e000000    ; 01aec: v_nop
    dd 0x7e000000    ; 01af0: v_nop
    dd 0xbfc00000    ; 01af4: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01af8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000030, 0x00018008    ; 01afc: global_load_b128 v[48:51], v8, s[36:37] offset:384
    dd 0xee05c024, 0x00000034, 0x0001c008    ; 01b08: global_load_b128 v[52:55], v8, s[36:37] offset:448
    dd 0xee05c024, 0x00000038, 0x0001a008    ; 01b14: global_load_b128 v[56:59], v8, s[36:37] offset:416
    dd 0xee05c024, 0x0000003c, 0x0001e008    ; 01b20: global_load_b128 v[60:63], v8, s[36:37] offset:480
    dd 0xdbfc1200, 0x10000005    ; 01b2c: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 01b34: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 01b3c: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 01b44: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 01b4c: ds_load_b32 v7, v6 offset:11648
    dd 0xbfc60000    ; 01b54: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c507, 0xcc330040, 0x05024110    ; 01b58: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:47], v[64:71], v7, v98
    dd 0x7e000000    ; 01b68: v_nop
    dd 0x7e000000    ; 01b6c: v_nop
    dd 0x7e000000    ; 01b70: v_nop
    dd 0x7e000000    ; 01b74: v_nop
    dd 0xbfc00000    ; 01b78: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000020, 0x00020008    ; 01b80: global_load_b128 v[32:35], v8, s[36:37] offset:512
    dd 0xee05c024, 0x00000024, 0x00024008    ; 01b8c: global_load_b128 v[36:39], v8, s[36:37] offset:576
    dd 0xee05c024, 0x00000028, 0x00022008    ; 01b98: global_load_b128 v[40:43], v8, s[36:37] offset:544
    dd 0xee05c024, 0x0000002c, 0x00026008    ; 01ba4: global_load_b128 v[44:47], v8, s[36:37] offset:608
    dd 0xdbfc1b00, 0x10000005    ; 01bb0: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 01bb8: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 01bc0: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 01bc8: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 01bd0: ds_load_b32 v7, v6 offset:11712
    dd 0xbfc60000    ; 01bd8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c707, 0xcc330040, 0x05026110    ; 01bdc: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[48:63], v[64:71], v7, v99
    dd 0x7e000000    ; 01bec: v_nop
    dd 0x7e000000    ; 01bf0: v_nop
    dd 0x7e000000    ; 01bf4: v_nop
    dd 0x7e000000    ; 01bf8: v_nop
    dd 0xbfc00000    ; 01bfc: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01c00: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000030, 0x00000008    ; 01c04: global_load_b128 v[48:51], v8, s[40:41]
    dd 0xee05c028, 0x00000034, 0x00004008    ; 01c10: global_load_b128 v[52:55], v8, s[40:41] offset:64
    dd 0xee05c028, 0x00000038, 0x00002008    ; 01c1c: global_load_b128 v[56:59], v8, s[40:41] offset:32
    dd 0xee05c028, 0x0000003c, 0x00006008    ; 01c28: global_load_b128 v[60:63], v8, s[40:41] offset:96
    dd 0xdbfc2400, 0x10000005    ; 01c34: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 01c3c: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 01c44: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 01c4c: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 01c54: ds_load_b32 v7, v6 offset:11776
    dd 0xbfc60000    ; 01c5c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c907, 0xcc330040, 0x05024110    ; 01c60: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:47], v[64:71], v7, v100
    dd 0x7e000000    ; 01c70: v_nop
    dd 0x7e000000    ; 01c74: v_nop
    dd 0x7e000000    ; 01c78: v_nop
    dd 0x7e000000    ; 01c7c: v_nop
    dd 0xbfc00000    ; 01c80: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01c84: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000020, 0x00008008    ; 01c88: global_load_b128 v[32:35], v8, s[40:41] offset:128
    dd 0xee05c028, 0x00000024, 0x0000c008    ; 01c94: global_load_b128 v[36:39], v8, s[40:41] offset:192
    dd 0xee05c028, 0x00000028, 0x0000a008    ; 01ca0: global_load_b128 v[40:43], v8, s[40:41] offset:160
    dd 0xee05c028, 0x0000002c, 0x0000e008    ; 01cac: global_load_b128 v[44:47], v8, s[40:41] offset:224
    dd 0xdbfc0000, 0x10000005    ; 01cb8: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 01cc0: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 01cc8: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 01cd0: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 01cd8: ds_load_b32 v7, v6 offset:11520
    dd 0xbfc60000    ; 01ce0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c107, 0xcc330048, 0x05226110    ; 01ce4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[48:63], v[72:79], v7, v96
    dd 0x7e000000    ; 01cf4: v_nop
    dd 0x7e000000    ; 01cf8: v_nop
    dd 0x7e000000    ; 01cfc: v_nop
    dd 0x7e000000    ; 01d00: v_nop
    dd 0xbfc00000    ; 01d04: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01d08: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000030, 0x00010008    ; 01d0c: global_load_b128 v[48:51], v8, s[40:41] offset:256
    dd 0xee05c028, 0x00000034, 0x00014008    ; 01d18: global_load_b128 v[52:55], v8, s[40:41] offset:320
    dd 0xee05c028, 0x00000038, 0x00012008    ; 01d24: global_load_b128 v[56:59], v8, s[40:41] offset:288
    dd 0xee05c028, 0x0000003c, 0x00016008    ; 01d30: global_load_b128 v[60:63], v8, s[40:41] offset:352
    dd 0xdbfc0900, 0x10000005    ; 01d3c: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 01d44: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 01d4c: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 01d54: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 01d5c: ds_load_b32 v7, v6 offset:11584
    dd 0xbfc60000    ; 01d64: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c307, 0xcc330048, 0x05224110    ; 01d68: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:47], v[72:79], v7, v97
    dd 0x7e000000    ; 01d78: v_nop
    dd 0x7e000000    ; 01d7c: v_nop
    dd 0x7e000000    ; 01d80: v_nop
    dd 0x7e000000    ; 01d84: v_nop
    dd 0xbfc00000    ; 01d88: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01d8c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000020, 0x00018008    ; 01d90: global_load_b128 v[32:35], v8, s[40:41] offset:384
    dd 0xee05c028, 0x00000024, 0x0001c008    ; 01d9c: global_load_b128 v[36:39], v8, s[40:41] offset:448
    dd 0xee05c028, 0x00000028, 0x0001a008    ; 01da8: global_load_b128 v[40:43], v8, s[40:41] offset:416
    dd 0xee05c028, 0x0000002c, 0x0001e008    ; 01db4: global_load_b128 v[44:47], v8, s[40:41] offset:480
    dd 0xdbfc1200, 0x10000005    ; 01dc0: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 01dc8: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 01dd0: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 01dd8: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 01de0: ds_load_b32 v7, v6 offset:11648
    dd 0xbfc60000    ; 01de8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c507, 0xcc330048, 0x05226110    ; 01dec: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[48:63], v[72:79], v7, v98
    dd 0x7e000000    ; 01dfc: v_nop
    dd 0x7e000000    ; 01e00: v_nop
    dd 0x7e000000    ; 01e04: v_nop
    dd 0x7e000000    ; 01e08: v_nop
    dd 0xbfc00000    ; 01e0c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01e10: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000030, 0x00020008    ; 01e14: global_load_b128 v[48:51], v8, s[40:41] offset:512
    dd 0xee05c028, 0x00000034, 0x00024008    ; 01e20: global_load_b128 v[52:55], v8, s[40:41] offset:576
    dd 0xee05c028, 0x00000038, 0x00022008    ; 01e2c: global_load_b128 v[56:59], v8, s[40:41] offset:544
    dd 0xee05c028, 0x0000003c, 0x00026008    ; 01e38: global_load_b128 v[60:63], v8, s[40:41] offset:608
    dd 0xdbfc1b00, 0x10000005    ; 01e44: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 01e4c: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 01e54: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 01e5c: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 01e64: ds_load_b32 v7, v6 offset:11712
    dd 0xbfc60000    ; 01e6c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c707, 0xcc330048, 0x05224110    ; 01e70: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:47], v[72:79], v7, v99
    dd 0x7e000000    ; 01e80: v_nop
    dd 0x7e000000    ; 01e84: v_nop
    dd 0x7e000000    ; 01e88: v_nop
    dd 0x7e000000    ; 01e8c: v_nop
    dd 0xbfc00000    ; 01e90: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01e94: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000020, 0x00000008    ; 01e98: global_load_b128 v[32:35], v8, s[44:45]
    dd 0xee05c02c, 0x00000024, 0x00004008    ; 01ea4: global_load_b128 v[36:39], v8, s[44:45] offset:64
    dd 0xee05c02c, 0x00000028, 0x00002008    ; 01eb0: global_load_b128 v[40:43], v8, s[44:45] offset:32
    dd 0xee05c02c, 0x0000002c, 0x00006008    ; 01ebc: global_load_b128 v[44:47], v8, s[44:45] offset:96
    dd 0xdbfc2400, 0x10000005    ; 01ec8: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 01ed0: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 01ed8: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 01ee0: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 01ee8: ds_load_b32 v7, v6 offset:11776
    dd 0xbfc60000    ; 01ef0: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202c907, 0xcc330048, 0x05226110    ; 01ef4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[48:63], v[72:79], v7, v100
    dd 0x7e000000    ; 01f04: v_nop
    dd 0x7e000000    ; 01f08: v_nop
    dd 0x7e000000    ; 01f0c: v_nop
    dd 0x7e000000    ; 01f10: v_nop
    dd 0xbfc00000    ; 01f14: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01f18: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000030, 0x00008008    ; 01f1c: global_load_b128 v[48:51], v8, s[44:45] offset:128
    dd 0xee05c02c, 0x00000034, 0x0000c008    ; 01f28: global_load_b128 v[52:55], v8, s[44:45] offset:192
    dd 0xee05c02c, 0x00000038, 0x0000a008    ; 01f34: global_load_b128 v[56:59], v8, s[44:45] offset:160
    dd 0xee05c02c, 0x0000003c, 0x0000e008    ; 01f40: global_load_b128 v[60:63], v8, s[44:45] offset:224
    dd 0xdbfc0000, 0x10000005    ; 01f4c: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 01f54: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 01f5c: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 01f64: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 01f6c: ds_load_b32 v7, v6 offset:11520
    dd 0xbfc60000    ; 01f74: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cb07, 0xcc330050, 0x05424110    ; 01f78: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:47], v[80:87], v7, v101
    dd 0x7e000000    ; 01f88: v_nop
    dd 0x7e000000    ; 01f8c: v_nop
    dd 0x7e000000    ; 01f90: v_nop
    dd 0x7e000000    ; 01f94: v_nop
    dd 0xbfc00000    ; 01f98: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 01f9c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000020, 0x00010008    ; 01fa0: global_load_b128 v[32:35], v8, s[44:45] offset:256
    dd 0xee05c02c, 0x00000024, 0x00014008    ; 01fac: global_load_b128 v[36:39], v8, s[44:45] offset:320
    dd 0xee05c02c, 0x00000028, 0x00012008    ; 01fb8: global_load_b128 v[40:43], v8, s[44:45] offset:288
    dd 0xee05c02c, 0x0000002c, 0x00016008    ; 01fc4: global_load_b128 v[44:47], v8, s[44:45] offset:352
    dd 0xdbfc0900, 0x10000005    ; 01fd0: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 01fd8: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 01fe0: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 01fe8: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 01ff0: ds_load_b32 v7, v6 offset:11584
    dd 0xbfc60000    ; 01ff8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cd07, 0xcc330050, 0x05426110    ; 01ffc: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[48:63], v[80:87], v7, v102
    dd 0x7e000000    ; 0200c: v_nop
    dd 0x7e000000    ; 02010: v_nop
    dd 0x7e000000    ; 02014: v_nop
    dd 0x7e000000    ; 02018: v_nop
    dd 0xbfc00000    ; 0201c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 02020: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000030, 0x00018008    ; 02024: global_load_b128 v[48:51], v8, s[44:45] offset:384
    dd 0xee05c02c, 0x00000034, 0x0001c008    ; 02030: global_load_b128 v[52:55], v8, s[44:45] offset:448
    dd 0xee05c02c, 0x00000038, 0x0001a008    ; 0203c: global_load_b128 v[56:59], v8, s[44:45] offset:416
    dd 0xee05c02c, 0x0000003c, 0x0001e008    ; 02048: global_load_b128 v[60:63], v8, s[44:45] offset:480
    dd 0xdbfc1200, 0x10000005    ; 02054: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 0205c: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 02064: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 0206c: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 02074: ds_load_b32 v7, v6 offset:11648
    dd 0xbfc60000    ; 0207c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cf07, 0xcc330050, 0x05424110    ; 02080: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:47], v[80:87], v7, v103
    dd 0x7e000000    ; 02090: v_nop
    dd 0x7e000000    ; 02094: v_nop
    dd 0x7e000000    ; 02098: v_nop
    dd 0x7e000000    ; 0209c: v_nop
    dd 0xbfc00000    ; 020a0: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 020a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000020, 0x00020008    ; 020a8: global_load_b128 v[32:35], v8, s[44:45] offset:512
    dd 0xee05c02c, 0x00000024, 0x00024008    ; 020b4: global_load_b128 v[36:39], v8, s[44:45] offset:576
    dd 0xee05c02c, 0x00000028, 0x00022008    ; 020c0: global_load_b128 v[40:43], v8, s[44:45] offset:544
    dd 0xee05c02c, 0x0000002c, 0x00026008    ; 020cc: global_load_b128 v[44:47], v8, s[44:45] offset:608
    dd 0xdbfc1b00, 0x10000005    ; 020d8: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 020e0: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 020e8: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 020f0: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 020f8: ds_load_b32 v7, v6 offset:11712
    dd 0xbfc60000    ; 02100: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d107, 0xcc330050, 0x05426110    ; 02104: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[48:63], v[80:87], v7, v104
    dd 0x7e000000    ; 02114: v_nop
    dd 0x7e000000    ; 02118: v_nop
    dd 0x7e000000    ; 0211c: v_nop
    dd 0x7e000000    ; 02120: v_nop
    dd 0xbfc00000    ; 02124: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 02128: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000030, 0x00000008    ; 0212c: global_load_b128 v[48:51], v8, s[64:65]
    dd 0xee05c040, 0x00000034, 0x00004008    ; 02138: global_load_b128 v[52:55], v8, s[64:65] offset:64
    dd 0xee05c040, 0x00000038, 0x00002008    ; 02144: global_load_b128 v[56:59], v8, s[64:65] offset:32
    dd 0xee05c040, 0x0000003c, 0x00006008    ; 02150: global_load_b128 v[60:63], v8, s[64:65] offset:96
    dd 0xdbfc2400, 0x10000005    ; 0215c: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 02164: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 0216c: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 02174: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 0217c: ds_load_b32 v7, v6 offset:11776
    dd 0xbfc60000    ; 02184: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d307, 0xcc330050, 0x05424110    ; 02188: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:47], v[80:87], v7, v105
    dd 0x7e000000    ; 02198: v_nop
    dd 0x7e000000    ; 0219c: v_nop
    dd 0x7e000000    ; 021a0: v_nop
    dd 0x7e000000    ; 021a4: v_nop
    dd 0xbfc00000    ; 021a8: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 021ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000020, 0x00008008    ; 021b0: global_load_b128 v[32:35], v8, s[64:65] offset:128
    dd 0xee05c040, 0x00000024, 0x0000c008    ; 021bc: global_load_b128 v[36:39], v8, s[64:65] offset:192
    dd 0xee05c040, 0x00000028, 0x0000a008    ; 021c8: global_load_b128 v[40:43], v8, s[64:65] offset:160
    dd 0xee05c040, 0x0000002c, 0x0000e008    ; 021d4: global_load_b128 v[44:47], v8, s[64:65] offset:224
    dd 0xdbfc0000, 0x10000005    ; 021e0: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 021e8: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 021f0: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 021f8: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 02200: ds_load_b32 v7, v6 offset:11520
    dd 0xbfc60000    ; 02208: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cb07, 0xcc330058, 0x05626110    ; 0220c: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[48:63], v[88:95], v7, v101
    dd 0x7e000000    ; 0221c: v_nop
    dd 0x7e000000    ; 02220: v_nop
    dd 0x7e000000    ; 02224: v_nop
    dd 0x7e000000    ; 02228: v_nop
    dd 0xbfc00000    ; 0222c: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 02230: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000030, 0x00010008    ; 02234: global_load_b128 v[48:51], v8, s[64:65] offset:256
    dd 0xee05c040, 0x00000034, 0x00014008    ; 02240: global_load_b128 v[52:55], v8, s[64:65] offset:320
    dd 0xee05c040, 0x00000038, 0x00012008    ; 0224c: global_load_b128 v[56:59], v8, s[64:65] offset:288
    dd 0xee05c040, 0x0000003c, 0x00016008    ; 02258: global_load_b128 v[60:63], v8, s[64:65] offset:352
    dd 0xdbfc0900, 0x10000005    ; 02264: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 0226c: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 02274: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 0227c: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 02284: ds_load_b32 v7, v6 offset:11584
    dd 0xbfc60000    ; 0228c: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cd07, 0xcc330058, 0x05624110    ; 02290: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:47], v[88:95], v7, v102
    dd 0x7e000000    ; 022a0: v_nop
    dd 0x7e000000    ; 022a4: v_nop
    dd 0x7e000000    ; 022a8: v_nop
    dd 0x7e000000    ; 022ac: v_nop
    dd 0xbfc00000    ; 022b0: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 022b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000020, 0x00018008    ; 022b8: global_load_b128 v[32:35], v8, s[64:65] offset:384
    dd 0xee05c040, 0x00000024, 0x0001c008    ; 022c4: global_load_b128 v[36:39], v8, s[64:65] offset:448
    dd 0xee05c040, 0x00000028, 0x0001a008    ; 022d0: global_load_b128 v[40:43], v8, s[64:65] offset:416
    dd 0xee05c040, 0x0000002c, 0x0001e008    ; 022dc: global_load_b128 v[44:47], v8, s[64:65] offset:480
    dd 0xdbfc1200, 0x10000005    ; 022e8: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 022f0: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 022f8: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 02300: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 02308: ds_load_b32 v7, v6 offset:11648
    dd 0xbfc60000    ; 02310: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202cf07, 0xcc330058, 0x05626110    ; 02314: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[48:63], v[88:95], v7, v103
    dd 0x7e000000    ; 02324: v_nop
    dd 0x7e000000    ; 02328: v_nop
    dd 0x7e000000    ; 0232c: v_nop
    dd 0x7e000000    ; 02330: v_nop
    dd 0xbfc00000    ; 02334: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 02338: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000030, 0x00020008    ; 0233c: global_load_b128 v[48:51], v8, s[64:65] offset:512
    dd 0xee05c040, 0x00000034, 0x00024008    ; 02348: global_load_b128 v[52:55], v8, s[64:65] offset:576
    dd 0xee05c040, 0x00000038, 0x00022008    ; 02354: global_load_b128 v[56:59], v8, s[64:65] offset:544
    dd 0xee05c040, 0x0000003c, 0x00026008    ; 02360: global_load_b128 v[60:63], v8, s[64:65] offset:608
    dd 0xdbfc1b00, 0x10000005    ; 0236c: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 02374: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 0237c: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 02384: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 0238c: ds_load_b32 v7, v6 offset:11712
    dd 0xbfc60000    ; 02394: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d107, 0xcc330058, 0x05624110    ; 02398: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:47], v[88:95], v7, v104
    dd 0x7e000000    ; 023a8: v_nop
    dd 0x7e000000    ; 023ac: v_nop
    dd 0x7e000000    ; 023b0: v_nop
    dd 0x7e000000    ; 023b4: v_nop
    dd 0xbfc00000    ; 023b8: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 023bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 023c0: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 023c8: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 023d0: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 023d8: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 023e0: ds_load_b32 v7, v6 offset:11776
    dd 0xbfc60000    ; 023e8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0202d307, 0xcc330058, 0x05626110    ; 023ec: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[48:63], v[88:95], v7, v105
    dd 0x7e000000    ; 023fc: v_nop
    dd 0x7e000000    ; 02400: v_nop
    dd 0x7e000000    ; 02404: v_nop
    dd 0x7e000000    ; 02408: v_nop
    dd 0x4a1e1664    ; 0240c: v_add_nc_u32_e32 v15, s100, v11
    dd 0xbf0a885a    ; 02410: s_cmp_lt_u32 s90, 8
    dd 0x9844885a    ; 02414: s_cselect_b32 s68, s90, 8
    dd 0x80c6885a    ; 02418: s_sub_co_u32 s70, s90, 8
    dd 0xbf0a885a    ; 0241c: s_cmp_lt_u32 s90, 8
    dd 0x98464680    ; 02420: s_cselect_b32 s70, 0, s70
    dd 0xbf068046    ; 02424: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 02428: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 0242c: s_mov_b32 exec_lo, 0xffff
    dd 0xd72c0010, 0x00002b0f    ; 02434: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 0243c: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 02440: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 02444: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20080000, 0x00000010    ; 02448: global_atomic_add_f32 v16, v64, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24080000, 0x00004010    ; 02454: global_atomic_add_f32 v16, v72, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28080000, 0x00008010    ; 02460: global_atomic_add_f32 v16, v80, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c080000, 0x0000c010    ; 0246c: global_atomic_add_f32 v16, v88, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4481    ; 02478: s_cmp_lt_u32 1, s68
    dd 0xbfa100ae    ; 0247c: s_cbranch_scc0 174
    dd 0xbf068146    ; 02480: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 02484: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02488: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0248c: s_mov_b32 exec_lo, 0xffff
    dd 0x4a221e81    ; 02494: v_add_nc_u32_e32 v17, 1, v15
    dd 0xd72c0011, 0x00002b11    ; 02498: v_mul_lo_u32 v17, v17, s21
    dd 0x4a221911    ; 024a0: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 024a4: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 024a8: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20880000, 0x00000011    ; 024ac: global_atomic_add_f32 v17, v65, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24880000, 0x00004011    ; 024b8: global_atomic_add_f32 v17, v73, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28880000, 0x00008011    ; 024c4: global_atomic_add_f32 v17, v81, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c880000, 0x0000c011    ; 024d0: global_atomic_add_f32 v17, v89, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4482    ; 024dc: s_cmp_lt_u32 2, s68
    dd 0xbfa10095    ; 024e0: s_cbranch_scc0 149
    dd 0xbf068246    ; 024e4: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 024e8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 024ec: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 024f0: s_mov_b32 exec_lo, 0xffff
    dd 0x4a241e82    ; 024f8: v_add_nc_u32_e32 v18, 2, v15
    dd 0xd72c0012, 0x00002b12    ; 024fc: v_mul_lo_u32 v18, v18, s21
    dd 0x4a241912    ; 02504: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 02508: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 0250c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21080000, 0x00000012    ; 02510: global_atomic_add_f32 v18, v66, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25080000, 0x00004012    ; 0251c: global_atomic_add_f32 v18, v74, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29080000, 0x00008012    ; 02528: global_atomic_add_f32 v18, v82, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d080000, 0x0000c012    ; 02534: global_atomic_add_f32 v18, v90, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4483    ; 02540: s_cmp_lt_u32 3, s68
    dd 0xbfa1007c    ; 02544: s_cbranch_scc0 124
    dd 0xbf068346    ; 02548: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 0254c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02550: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02554: s_mov_b32 exec_lo, 0xffff
    dd 0x4a261e83    ; 0255c: v_add_nc_u32_e32 v19, 3, v15
    dd 0xd72c0013, 0x00002b13    ; 02560: v_mul_lo_u32 v19, v19, s21
    dd 0x4a261913    ; 02568: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 0256c: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 02570: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21880000, 0x00000013    ; 02574: global_atomic_add_f32 v19, v67, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25880000, 0x00004013    ; 02580: global_atomic_add_f32 v19, v75, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29880000, 0x00008013    ; 0258c: global_atomic_add_f32 v19, v83, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d880000, 0x0000c013    ; 02598: global_atomic_add_f32 v19, v91, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4484    ; 025a4: s_cmp_lt_u32 4, s68
    dd 0xbfa10063    ; 025a8: s_cbranch_scc0 99
    dd 0xbf068446    ; 025ac: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 025b0: s_cbranch_scc0 3
    dd 0xbfc50000    ; 025b4: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 025b8: s_mov_b32 exec_lo, 0xffff
    dd 0x4a281e84    ; 025c0: v_add_nc_u32_e32 v20, 4, v15
    dd 0xd72c0014, 0x00002b14    ; 025c4: v_mul_lo_u32 v20, v20, s21
    dd 0x4a281914    ; 025cc: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 025d0: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 025d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22080000, 0x00000014    ; 025d8: global_atomic_add_f32 v20, v68, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26080000, 0x00004014    ; 025e4: global_atomic_add_f32 v20, v76, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a080000, 0x00008014    ; 025f0: global_atomic_add_f32 v20, v84, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e080000, 0x0000c014    ; 025fc: global_atomic_add_f32 v20, v92, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4485    ; 02608: s_cmp_lt_u32 5, s68
    dd 0xbfa1004a    ; 0260c: s_cbranch_scc0 74
    dd 0xbf068546    ; 02610: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 02614: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02618: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0261c: s_mov_b32 exec_lo, 0xffff
    dd 0x4a2a1e85    ; 02624: v_add_nc_u32_e32 v21, 5, v15
    dd 0xd72c0015, 0x00002b15    ; 02628: v_mul_lo_u32 v21, v21, s21
    dd 0x4a2a1915    ; 02630: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 02634: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 02638: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22880000, 0x00000015    ; 0263c: global_atomic_add_f32 v21, v69, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26880000, 0x00004015    ; 02648: global_atomic_add_f32 v21, v77, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a880000, 0x00008015    ; 02654: global_atomic_add_f32 v21, v85, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e880000, 0x0000c015    ; 02660: global_atomic_add_f32 v21, v93, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4486    ; 0266c: s_cmp_lt_u32 6, s68
    dd 0xbfa10031    ; 02670: s_cbranch_scc0 49
    dd 0xbf068646    ; 02674: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 02678: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0267c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02680: s_mov_b32 exec_lo, 0xffff
    dd 0x4a2c1e86    ; 02688: v_add_nc_u32_e32 v22, 6, v15
    dd 0xd72c0016, 0x00002b16    ; 0268c: v_mul_lo_u32 v22, v22, s21
    dd 0x4a2c1916    ; 02694: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 02698: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 0269c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23080000, 0x00000016    ; 026a0: global_atomic_add_f32 v22, v70, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27080000, 0x00004016    ; 026ac: global_atomic_add_f32 v22, v78, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b080000, 0x00008016    ; 026b8: global_atomic_add_f32 v22, v86, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f080000, 0x0000c016    ; 026c4: global_atomic_add_f32 v22, v94, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4487    ; 026d0: s_cmp_lt_u32 7, s68
    dd 0xbfa10018    ; 026d4: s_cbranch_scc0 24
    dd 0xbf068746    ; 026d8: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 026dc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 026e0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 026e4: s_mov_b32 exec_lo, 0xffff
    dd 0x4a2e1e87    ; 026ec: v_add_nc_u32_e32 v23, 7, v15
    dd 0xd72c0017, 0x00002b17    ; 026f0: v_mul_lo_u32 v23, v23, s21
    dd 0x4a2e1917    ; 026f8: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 026fc: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 02700: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23880000, 0x00000017    ; 02704: global_atomic_add_f32 v23, v71, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27880000, 0x00004017    ; 02710: global_atomic_add_f32 v23, v79, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b880000, 0x00008017    ; 0271c: global_atomic_add_f32 v23, v87, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f880000, 0x0000c017    ; 02728: global_atomic_add_f32 v23, v95, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbfa00000    ; 02734: s_branch 0
    dd 0xbfc10000    ; 02738: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 0273c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02740: s_endpgm
