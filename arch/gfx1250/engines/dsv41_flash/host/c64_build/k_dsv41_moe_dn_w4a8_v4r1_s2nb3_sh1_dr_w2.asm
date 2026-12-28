; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Expert down projection with the shared expert added, second drain order.
; LDS 71680 B, kernarg 224 B, code 9508 B.
bits 64

    db 0x00, 0x18, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xe0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb0, 0x04, 0x00, 0x00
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
    dd 0xbfa1092f    ; 0005c: s_cbranch_scc0 2351
    dd 0xbf06941d    ; 00060: s_cmp_eq_u32 s29, 20
    dd 0xbfa1092d    ; 00064: s_cbranch_scc0 2349
    dd 0xbec800ff, 0x00000140    ; 00068: s_mov_b32 s72, 0x140
    dd 0xbf06481c    ; 00070: s_cmp_eq_u32 s28, s72
    dd 0xbfa10929    ; 00074: s_cbranch_scc0 2345
    dd 0xbf06821b    ; 00078: s_cmp_eq_u32 s27, 2
    dd 0xbfa20004    ; 0007c: s_cbranch_scc1 4
    dd 0xbf06801b    ; 00080: s_cmp_eq_u32 s27, 0
    dd 0xbfa10925    ; 00084: s_cbranch_scc0 2341
    dd 0xbf068022    ; 00088: s_cmp_eq_u32 s34, 0
    dd 0xbfa10923    ; 0008c: s_cbranch_scc0 2339
    dd 0xbec20014    ; 00090: s_mov_b32 s66, s20
    dd 0xbf10801e    ; 00094: s_cmp_eq_u64 s[30:31], 0
    dd 0xbfa20005    ; 00098: s_cbranch_scc1 5
    dd 0xf440050f, 0xf8000000    ; 0009c: s_load_b32 s20, s[30:31], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 000a4: s_wait_kmcnt 0x0
    dd 0xbf0a1442    ; 000a8: s_cmp_lt_u32 s66, s20
    dd 0xbfa2091b    ; 000ac: s_cbranch_scc1 2331
    dd 0xbf06c114    ; 000b0: s_cmp_eq_u32 s20, -1
    dd 0xbfa20919    ; 000b4: s_cbranch_scc1 2329
    dd 0xbf068014    ; 000b8: s_cmp_eq_u32 s20, 0
    dd 0xbfa20917    ; 000bc: s_cbranch_scc1 2327
    dd 0x85208915    ; 000c0: s_lshr_b32 s32, s21, 9
    dd 0xbf068020    ; 000c4: s_cmp_eq_u32 s32, 0
    dd 0xbfa20914    ; 000c8: s_cbranch_scc1 2324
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
    dd 0xbfa204e6    ; 00118: s_cbranch_scc1 1254
    dd 0x809e441e    ; 0011c: s_sub_co_u32 s30, s30, s68
    dd 0xbf0a141e    ; 00120: s_cmp_lt_u32 s30, s20
    dd 0xbfa108fd    ; 00124: s_cbranch_scc0 2301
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
    dd 0xbfa208ef    ; 0015c: s_cbranch_scc1 2287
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
    dd 0xbfc60000    ; 00654: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00658: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00001800    ; 0065c: s_mov_b32 s72, 0x1800
    dd 0x804e4824    ; 00664: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00668: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0066c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00674: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00678: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00684: v_nop
    dd 0xbf880f9f    ; 00688: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 0068c: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 00694: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 0069c: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 006a4: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 006ac: ds_load_b32 v7, v6 offset:11648
    dd 0xd8d80080, 0x61000004    ; 006b4: ds_load_b32 v97, v4 offset:128
    dd 0xcc350000, 0x0a02c109, 0xcc334040, 0x05025130    ; 006bc: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[48:63], v[40:47], v[64:71], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 006cc: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 006d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 006d4: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 006dc: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 006e4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 006e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x30000005    ; 006ec: ds_load_b128 v[48:51], v5 offset:6912
    dd 0xdbfc1b40, 0x34000005    ; 006f4: ds_load_b128 v[52:55], v5 offset:6976
    dd 0xdbfc1b20, 0x38000005    ; 006fc: ds_load_b128 v[56:59], v5 offset:6944
    dd 0xdbfc1b60, 0x3c000005    ; 00704: ds_load_b128 v[60:63], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 0070c: ds_load_b32 v9, v6 offset:11712
    dd 0xdbfc0c00, 0x28000008    ; 00714: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 0071c: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c307, 0xcc334040, 0x05024110    ; 00724: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00734: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00000800    ; 00738: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00740: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00002000    ; 00744: s_mov_b32 s72, 0x2000
    dd 0x804e4824    ; 0074c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00750: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00754: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0075c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00760: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0076c: v_nop
    dd 0xbf880f9f    ; 00770: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 00774: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 0077c: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 00784: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 0078c: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 00794: ds_load_b32 v7, v6 offset:11776
    dd 0xd8d80100, 0x60000004    ; 0079c: ds_load_b32 v96, v4 offset:256
    dd 0xcc350000, 0x0a02c309, 0xcc334040, 0x05025130    ; 007a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[48:63], v[40:47], v[64:71], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 007b4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 007b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 007bc: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 007c4: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 007cc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 007d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x30000005    ; 007d4: ds_load_b128 v[48:51], v5
    dd 0xdbfc0040, 0x34000005    ; 007dc: ds_load_b128 v[52:55], v5 offset:64
    dd 0xdbfc0020, 0x38000005    ; 007e4: ds_load_b128 v[56:59], v5 offset:32
    dd 0xdbfc0060, 0x3c000005    ; 007ec: ds_load_b128 v[60:63], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 007f4: ds_load_b32 v9, v6 offset:11520
    dd 0xdbfc1400, 0x28000008    ; 007fc: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00804: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c107, 0xcc334040, 0x05024110    ; 0080c: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 0081c: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00001000    ; 00820: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00828: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00002800    ; 0082c: s_mov_b32 s72, 0x2800
    dd 0x804e4824    ; 00834: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00838: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0083c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00844: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00848: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00854: v_nop
    dd 0xbf880f9f    ; 00858: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 0085c: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 00864: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 0086c: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 00874: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 0087c: ds_load_b32 v7, v6 offset:11584
    dd 0xd8d80180, 0x61000004    ; 00884: ds_load_b32 v97, v4 offset:384
    dd 0xcc350000, 0x0a02c109, 0xcc334048, 0x05225130    ; 0088c: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 0089c: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 008a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 008a4: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 008ac: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 008b4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 008b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x30000005    ; 008bc: ds_load_b128 v[48:51], v5 offset:4608
    dd 0xdbfc1240, 0x34000005    ; 008c4: ds_load_b128 v[52:55], v5 offset:4672
    dd 0xdbfc1220, 0x38000005    ; 008cc: ds_load_b128 v[56:59], v5 offset:4640
    dd 0xdbfc1260, 0x3c000005    ; 008d4: ds_load_b128 v[60:63], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 008dc: ds_load_b32 v9, v6 offset:11648
    dd 0xdbfc0400, 0x28000008    ; 008e4: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 008ec: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c307, 0xcc334048, 0x05224110    ; 008f4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:39], v[72:79], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00904: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00908: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00003000    ; 0090c: s_mov_b32 s72, 0x3000
    dd 0x804e4824    ; 00914: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00918: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0091c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00924: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00928: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00934: v_nop
    dd 0xbf880f9f    ; 00938: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 0093c: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 00944: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 0094c: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 00954: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 0095c: ds_load_b32 v7, v6 offset:11712
    dd 0xd8d80200, 0x60000004    ; 00964: ds_load_b32 v96, v4 offset:512
    dd 0xcc350000, 0x0a02c309, 0xcc334048, 0x05225130    ; 0096c: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 0097c: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00980: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 00984: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 0098c: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 00994: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00998: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x30000005    ; 0099c: ds_load_b128 v[48:51], v5 offset:9216
    dd 0xdbfc2440, 0x34000005    ; 009a4: ds_load_b128 v[52:55], v5 offset:9280
    dd 0xdbfc2420, 0x38000005    ; 009ac: ds_load_b128 v[56:59], v5 offset:9248
    dd 0xdbfc2460, 0x3c000005    ; 009b4: ds_load_b128 v[60:63], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 009bc: ds_load_b32 v9, v6 offset:11776
    dd 0xdbfc0c00, 0x28000008    ; 009c4: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 009cc: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c107, 0xcc334048, 0x05224110    ; 009d4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:39], v[72:79], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 009e4: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00000800    ; 009e8: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 009f0: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00003800    ; 009f4: s_mov_b32 s72, 0x3800
    dd 0x804e4824    ; 009fc: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00a00: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00a04: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00a0c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00a10: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a1c: v_nop
    dd 0xbf880f9f    ; 00a20: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x10000005    ; 00a24: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 00a2c: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 00a34: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 00a3c: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 00a44: ds_load_b32 v7, v6 offset:11520
    dd 0xd8d80280, 0x61000004    ; 00a4c: ds_load_b32 v97, v4 offset:640
    dd 0xcc350000, 0x0a02c109, 0xcc334048, 0x05225130    ; 00a54: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 00a64: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00a68: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 00a6c: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00a74: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 00a7c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00a80: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x30000005    ; 00a84: ds_load_b128 v[48:51], v5 offset:2304
    dd 0xdbfc0940, 0x34000005    ; 00a8c: ds_load_b128 v[52:55], v5 offset:2368
    dd 0xdbfc0920, 0x38000005    ; 00a94: ds_load_b128 v[56:59], v5 offset:2336
    dd 0xdbfc0960, 0x3c000005    ; 00a9c: ds_load_b128 v[60:63], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 00aa4: ds_load_b32 v9, v6 offset:11584
    dd 0xdbfc1400, 0x28000008    ; 00aac: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00ab4: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c307, 0xcc334050, 0x05424110    ; 00abc: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00acc: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00001000    ; 00ad0: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00ad8: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00004000    ; 00adc: s_mov_b32 s72, 0x4000
    dd 0x804e4824    ; 00ae4: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00ae8: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00aec: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00af4: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00af8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00b04: v_nop
    dd 0xbf880f9f    ; 00b08: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 00b0c: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 00b14: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 00b1c: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 00b24: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 00b2c: ds_load_b32 v7, v6 offset:11648
    dd 0xd8d80300, 0x60000004    ; 00b34: ds_load_b32 v96, v4 offset:768
    dd 0xcc350000, 0x0a02c309, 0xcc334050, 0x05425130    ; 00b3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[48:63], v[40:47], v[80:87], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 00b4c: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00b50: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00b54: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 00b5c: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00b64: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00b68: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x30000005    ; 00b6c: ds_load_b128 v[48:51], v5 offset:6912
    dd 0xdbfc1b40, 0x34000005    ; 00b74: ds_load_b128 v[52:55], v5 offset:6976
    dd 0xdbfc1b20, 0x38000005    ; 00b7c: ds_load_b128 v[56:59], v5 offset:6944
    dd 0xdbfc1b60, 0x3c000005    ; 00b84: ds_load_b128 v[60:63], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 00b8c: ds_load_b32 v9, v6 offset:11712
    dd 0xdbfc0400, 0x28000008    ; 00b94: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00b9c: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c107, 0xcc334050, 0x05424110    ; 00ba4: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00bb4: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00bb8: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00004800    ; 00bbc: s_mov_b32 s72, 0x4800
    dd 0x804e4824    ; 00bc4: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00bc8: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00bcc: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00bd4: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00bd8: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00be4: v_nop
    dd 0xbf880f9f    ; 00be8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 00bec: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 00bf4: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 00bfc: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 00c04: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 00c0c: ds_load_b32 v7, v6 offset:11776
    dd 0xd8d80380, 0x61000004    ; 00c14: ds_load_b32 v97, v4 offset:896
    dd 0xcc350000, 0x0a02c109, 0xcc334050, 0x05425130    ; 00c1c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[48:63], v[40:47], v[80:87], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0002    ; 00c2c: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00c30: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 00c34: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 00c3c: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 00c44: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00c48: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x30000005    ; 00c4c: ds_load_b128 v[48:51], v5
    dd 0xdbfc0040, 0x34000005    ; 00c54: ds_load_b128 v[52:55], v5 offset:64
    dd 0xdbfc0020, 0x38000005    ; 00c5c: ds_load_b128 v[56:59], v5 offset:32
    dd 0xdbfc0060, 0x3c000005    ; 00c64: ds_load_b128 v[60:63], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 00c6c: ds_load_b32 v9, v6 offset:11520
    dd 0xdbfc0c00, 0x28000008    ; 00c74: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 00c7c: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c307, 0xcc334050, 0x05424110    ; 00c84: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00c94: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00c98: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 00c9c: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 00ca4: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 00cac: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 00cb4: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 00cbc: ds_load_b32 v7, v6 offset:11584
    dd 0xd8d80400, 0x60000004    ; 00cc4: ds_load_b32 v96, v4 offset:1024
    dd 0xcc350000, 0x0a02c309, 0xcc334058, 0x05625130    ; 00ccc: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0001    ; 00cdc: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 00ce0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 00ce4: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00cec: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 00cf4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00cf8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x30000005    ; 00cfc: ds_load_b128 v[48:51], v5 offset:4608
    dd 0xdbfc1240, 0x34000005    ; 00d04: ds_load_b128 v[52:55], v5 offset:4672
    dd 0xdbfc1220, 0x38000005    ; 00d0c: ds_load_b128 v[56:59], v5 offset:4640
    dd 0xdbfc1260, 0x3c000005    ; 00d14: ds_load_b128 v[60:63], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 00d1c: ds_load_b32 v9, v6 offset:11648
    dd 0xdbfc1400, 0x28000008    ; 00d24: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00d2c: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c107, 0xcc334058, 0x05624110    ; 00d34: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:39], v[88:95], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00d44: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00d48: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 00d4c: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 00d54: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 00d5c: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 00d64: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 00d6c: ds_load_b32 v7, v6 offset:11712
    dd 0xd8d80480, 0x61000004    ; 00d74: ds_load_b32 v97, v4 offset:1152
    dd 0xcc350000, 0x0a02c109, 0xcc334058, 0x05625130    ; 00d7c: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0xbfcb0000    ; 00d8c: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 00d90: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00d94: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 00d9c: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00da4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00da8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x30000005    ; 00dac: ds_load_b128 v[48:51], v5 offset:9216
    dd 0xdbfc2440, 0x34000005    ; 00db4: ds_load_b128 v[52:55], v5 offset:9280
    dd 0xdbfc2420, 0x38000005    ; 00dbc: ds_load_b128 v[56:59], v5 offset:9248
    dd 0xdbfc2460, 0x3c000005    ; 00dc4: ds_load_b128 v[60:63], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 00dcc: ds_load_b32 v9, v6 offset:11776
    dd 0xdbfc0400, 0x28000008    ; 00dd4: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00ddc: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c307, 0xcc334058, 0x05624110    ; 00de4: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:39], v[88:95], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0xbfc60000    ; 00df4: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0a02c309, 0xcc334058, 0x05625130    ; 00df8: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00e08: v_nop
    dd 0x7e000000    ; 00e0c: v_nop
    dd 0x7e000000    ; 00e10: v_nop
    dd 0x7e000000    ; 00e14: v_nop
    dd 0xbfcb0000    ; 00e18: s_wait_tensorcnt 0x0
    dd 0xbfc70000    ; 00e1c: s_wait_kmcnt 0x0
    dd 0x4a180245    ; 00e20: v_add_nc_u32_e32 v12, s69, v1
    dd 0xbf0a885a    ; 00e24: s_cmp_lt_u32 s90, 8
    dd 0x9844885a    ; 00e28: s_cselect_b32 s68, s90, 8
    dd 0x80c6885a    ; 00e2c: s_sub_co_u32 s70, s90, 8
    dd 0xbf0a885a    ; 00e30: s_cmp_lt_u32 s90, 8
    dd 0x98464680    ; 00e34: s_cselect_b32 s70, 0, s70
    dd 0x7c940480    ; 00e38: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf06821b    ; 00e3c: s_cmp_eq_u32 s27, 2
    dd 0xbfa200ce    ; 00e40: s_cbranch_scc1 206
    dd 0xbf068046    ; 00e44: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 00e48: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 00e4c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0230    ; 00e54: v_mov_b32_e32 v15, s48
    dd 0x021e1e38    ; 00e58: v_cndmask_b32_e32 v15, s56, v15, vcc_lo
    dd 0xd72c0010, 0x00002b0f    ; 00e5c: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 00e64: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 00e68: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 00e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x20000000, 0x00000010    ; 00e70: global_store_b32 v16, v64, s[18:19]
    dd 0xee068012, 0x24000000, 0x00004010    ; 00e7c: global_store_b32 v16, v72, s[18:19] offset:64
    dd 0xee068012, 0x28000000, 0x00008010    ; 00e88: global_store_b32 v16, v80, s[18:19] offset:128
    dd 0xee068012, 0x2c000000, 0x0000c010    ; 00e94: global_store_b32 v16, v88, s[18:19] offset:192
    dd 0xbf0a4481    ; 00ea0: s_cmp_lt_u32 1, s68
    dd 0xbfa1059c    ; 00ea4: s_cbranch_scc0 1436
    dd 0xbf068146    ; 00ea8: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 00eac: s_cbranch_scc0 3
    dd 0xbfc50000    ; 00eb0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 00eb4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0231    ; 00ebc: v_mov_b32_e32 v15, s49
    dd 0x021e1e39    ; 00ec0: v_cndmask_b32_e32 v15, s57, v15, vcc_lo
    dd 0xd72c0011, 0x00002b0f    ; 00ec4: v_mul_lo_u32 v17, v15, s21
    dd 0x4a221911    ; 00ecc: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 00ed0: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 00ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x20800000, 0x00000011    ; 00ed8: global_store_b32 v17, v65, s[18:19]
    dd 0xee068012, 0x24800000, 0x00004011    ; 00ee4: global_store_b32 v17, v73, s[18:19] offset:64
    dd 0xee068012, 0x28800000, 0x00008011    ; 00ef0: global_store_b32 v17, v81, s[18:19] offset:128
    dd 0xee068012, 0x2c800000, 0x0000c011    ; 00efc: global_store_b32 v17, v89, s[18:19] offset:192
    dd 0xbf0a4482    ; 00f08: s_cmp_lt_u32 2, s68
    dd 0xbfa10582    ; 00f0c: s_cbranch_scc0 1410
    dd 0xbf068246    ; 00f10: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 00f14: s_cbranch_scc0 3
    dd 0xbfc50000    ; 00f18: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 00f1c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0232    ; 00f24: v_mov_b32_e32 v15, s50
    dd 0x021e1e3a    ; 00f28: v_cndmask_b32_e32 v15, s58, v15, vcc_lo
    dd 0xd72c0012, 0x00002b0f    ; 00f2c: v_mul_lo_u32 v18, v15, s21
    dd 0x4a241912    ; 00f34: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 00f38: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 00f3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x21000000, 0x00000012    ; 00f40: global_store_b32 v18, v66, s[18:19]
    dd 0xee068012, 0x25000000, 0x00004012    ; 00f4c: global_store_b32 v18, v74, s[18:19] offset:64
    dd 0xee068012, 0x29000000, 0x00008012    ; 00f58: global_store_b32 v18, v82, s[18:19] offset:128
    dd 0xee068012, 0x2d000000, 0x0000c012    ; 00f64: global_store_b32 v18, v90, s[18:19] offset:192
    dd 0xbf0a4483    ; 00f70: s_cmp_lt_u32 3, s68
    dd 0xbfa10568    ; 00f74: s_cbranch_scc0 1384
    dd 0xbf068346    ; 00f78: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 00f7c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 00f80: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 00f84: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0233    ; 00f8c: v_mov_b32_e32 v15, s51
    dd 0x021e1e3b    ; 00f90: v_cndmask_b32_e32 v15, s59, v15, vcc_lo
    dd 0xd72c0013, 0x00002b0f    ; 00f94: v_mul_lo_u32 v19, v15, s21
    dd 0x4a261913    ; 00f9c: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 00fa0: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 00fa4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x21800000, 0x00000013    ; 00fa8: global_store_b32 v19, v67, s[18:19]
    dd 0xee068012, 0x25800000, 0x00004013    ; 00fb4: global_store_b32 v19, v75, s[18:19] offset:64
    dd 0xee068012, 0x29800000, 0x00008013    ; 00fc0: global_store_b32 v19, v83, s[18:19] offset:128
    dd 0xee068012, 0x2d800000, 0x0000c013    ; 00fcc: global_store_b32 v19, v91, s[18:19] offset:192
    dd 0xbf0a4484    ; 00fd8: s_cmp_lt_u32 4, s68
    dd 0xbfa1054e    ; 00fdc: s_cbranch_scc0 1358
    dd 0xbf068446    ; 00fe0: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 00fe4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 00fe8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 00fec: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0234    ; 00ff4: v_mov_b32_e32 v15, s52
    dd 0x021e1e3c    ; 00ff8: v_cndmask_b32_e32 v15, s60, v15, vcc_lo
    dd 0xd72c0014, 0x00002b0f    ; 00ffc: v_mul_lo_u32 v20, v15, s21
    dd 0x4a281914    ; 01004: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 01008: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 0100c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x22000000, 0x00000014    ; 01010: global_store_b32 v20, v68, s[18:19]
    dd 0xee068012, 0x26000000, 0x00004014    ; 0101c: global_store_b32 v20, v76, s[18:19] offset:64
    dd 0xee068012, 0x2a000000, 0x00008014    ; 01028: global_store_b32 v20, v84, s[18:19] offset:128
    dd 0xee068012, 0x2e000000, 0x0000c014    ; 01034: global_store_b32 v20, v92, s[18:19] offset:192
    dd 0xbf0a4485    ; 01040: s_cmp_lt_u32 5, s68
    dd 0xbfa10534    ; 01044: s_cbranch_scc0 1332
    dd 0xbf068546    ; 01048: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 0104c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01050: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01054: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0235    ; 0105c: v_mov_b32_e32 v15, s53
    dd 0x021e1e3d    ; 01060: v_cndmask_b32_e32 v15, s61, v15, vcc_lo
    dd 0xd72c0015, 0x00002b0f    ; 01064: v_mul_lo_u32 v21, v15, s21
    dd 0x4a2a1915    ; 0106c: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 01070: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 01074: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x22800000, 0x00000015    ; 01078: global_store_b32 v21, v69, s[18:19]
    dd 0xee068012, 0x26800000, 0x00004015    ; 01084: global_store_b32 v21, v77, s[18:19] offset:64
    dd 0xee068012, 0x2a800000, 0x00008015    ; 01090: global_store_b32 v21, v85, s[18:19] offset:128
    dd 0xee068012, 0x2e800000, 0x0000c015    ; 0109c: global_store_b32 v21, v93, s[18:19] offset:192
    dd 0xbf0a4486    ; 010a8: s_cmp_lt_u32 6, s68
    dd 0xbfa1051a    ; 010ac: s_cbranch_scc0 1306
    dd 0xbf068646    ; 010b0: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 010b4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 010b8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 010bc: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0236    ; 010c4: v_mov_b32_e32 v15, s54
    dd 0x021e1e3e    ; 010c8: v_cndmask_b32_e32 v15, s62, v15, vcc_lo
    dd 0xd72c0016, 0x00002b0f    ; 010cc: v_mul_lo_u32 v22, v15, s21
    dd 0x4a2c1916    ; 010d4: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 010d8: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 010dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x23000000, 0x00000016    ; 010e0: global_store_b32 v22, v70, s[18:19]
    dd 0xee068012, 0x27000000, 0x00004016    ; 010ec: global_store_b32 v22, v78, s[18:19] offset:64
    dd 0xee068012, 0x2b000000, 0x00008016    ; 010f8: global_store_b32 v22, v86, s[18:19] offset:128
    dd 0xee068012, 0x2f000000, 0x0000c016    ; 01104: global_store_b32 v22, v94, s[18:19] offset:192
    dd 0xbf0a4487    ; 01110: s_cmp_lt_u32 7, s68
    dd 0xbfa10500    ; 01114: s_cbranch_scc0 1280
    dd 0xbf068746    ; 01118: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 0111c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01120: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01124: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0237    ; 0112c: v_mov_b32_e32 v15, s55
    dd 0x021e1e3f    ; 01130: v_cndmask_b32_e32 v15, s63, v15, vcc_lo
    dd 0xd72c0017, 0x00002b0f    ; 01134: v_mul_lo_u32 v23, v15, s21
    dd 0x4a2e1917    ; 0113c: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 01140: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 01144: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x23800000, 0x00000017    ; 01148: global_store_b32 v23, v71, s[18:19]
    dd 0xee068012, 0x27800000, 0x00004017    ; 01154: global_store_b32 v23, v79, s[18:19] offset:64
    dd 0xee068012, 0x2b800000, 0x00008017    ; 01160: global_store_b32 v23, v87, s[18:19] offset:128
    dd 0xee068012, 0x2f800000, 0x0000c017    ; 0116c: global_store_b32 v23, v95, s[18:19] offset:192
    dd 0xbfa004e7    ; 01178: s_branch 1255
    dd 0xbf068046    ; 0117c: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 01180: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 01184: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0230    ; 0118c: v_mov_b32_e32 v15, s48
    dd 0x021e1e38    ; 01190: v_cndmask_b32_e32 v15, s56, v15, vcc_lo
    dd 0xd72c0010, 0x00002b0f    ; 01194: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 0119c: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 011a0: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 011a4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20080000, 0x00000010    ; 011a8: global_atomic_add_f32 v16, v64, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24080000, 0x00004010    ; 011b4: global_atomic_add_f32 v16, v72, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28080000, 0x00008010    ; 011c0: global_atomic_add_f32 v16, v80, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c080000, 0x0000c010    ; 011cc: global_atomic_add_f32 v16, v88, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4481    ; 011d8: s_cmp_lt_u32 1, s68
    dd 0xbfa104ce    ; 011dc: s_cbranch_scc0 1230
    dd 0xbf068146    ; 011e0: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 011e4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 011e8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 011ec: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0231    ; 011f4: v_mov_b32_e32 v15, s49
    dd 0x021e1e39    ; 011f8: v_cndmask_b32_e32 v15, s57, v15, vcc_lo
    dd 0xd72c0011, 0x00002b0f    ; 011fc: v_mul_lo_u32 v17, v15, s21
    dd 0x4a221911    ; 01204: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 01208: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 0120c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20880000, 0x00000011    ; 01210: global_atomic_add_f32 v17, v65, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24880000, 0x00004011    ; 0121c: global_atomic_add_f32 v17, v73, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28880000, 0x00008011    ; 01228: global_atomic_add_f32 v17, v81, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c880000, 0x0000c011    ; 01234: global_atomic_add_f32 v17, v89, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4482    ; 01240: s_cmp_lt_u32 2, s68
    dd 0xbfa104b4    ; 01244: s_cbranch_scc0 1204
    dd 0xbf068246    ; 01248: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 0124c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01250: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01254: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0232    ; 0125c: v_mov_b32_e32 v15, s50
    dd 0x021e1e3a    ; 01260: v_cndmask_b32_e32 v15, s58, v15, vcc_lo
    dd 0xd72c0012, 0x00002b0f    ; 01264: v_mul_lo_u32 v18, v15, s21
    dd 0x4a241912    ; 0126c: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 01270: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 01274: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21080000, 0x00000012    ; 01278: global_atomic_add_f32 v18, v66, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25080000, 0x00004012    ; 01284: global_atomic_add_f32 v18, v74, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29080000, 0x00008012    ; 01290: global_atomic_add_f32 v18, v82, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d080000, 0x0000c012    ; 0129c: global_atomic_add_f32 v18, v90, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4483    ; 012a8: s_cmp_lt_u32 3, s68
    dd 0xbfa1049a    ; 012ac: s_cbranch_scc0 1178
    dd 0xbf068346    ; 012b0: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 012b4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 012b8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 012bc: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0233    ; 012c4: v_mov_b32_e32 v15, s51
    dd 0x021e1e3b    ; 012c8: v_cndmask_b32_e32 v15, s59, v15, vcc_lo
    dd 0xd72c0013, 0x00002b0f    ; 012cc: v_mul_lo_u32 v19, v15, s21
    dd 0x4a261913    ; 012d4: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 012d8: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 012dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21880000, 0x00000013    ; 012e0: global_atomic_add_f32 v19, v67, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25880000, 0x00004013    ; 012ec: global_atomic_add_f32 v19, v75, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29880000, 0x00008013    ; 012f8: global_atomic_add_f32 v19, v83, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d880000, 0x0000c013    ; 01304: global_atomic_add_f32 v19, v91, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4484    ; 01310: s_cmp_lt_u32 4, s68
    dd 0xbfa10480    ; 01314: s_cbranch_scc0 1152
    dd 0xbf068446    ; 01318: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 0131c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01320: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01324: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0234    ; 0132c: v_mov_b32_e32 v15, s52
    dd 0x021e1e3c    ; 01330: v_cndmask_b32_e32 v15, s60, v15, vcc_lo
    dd 0xd72c0014, 0x00002b0f    ; 01334: v_mul_lo_u32 v20, v15, s21
    dd 0x4a281914    ; 0133c: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 01340: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 01344: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22080000, 0x00000014    ; 01348: global_atomic_add_f32 v20, v68, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26080000, 0x00004014    ; 01354: global_atomic_add_f32 v20, v76, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a080000, 0x00008014    ; 01360: global_atomic_add_f32 v20, v84, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e080000, 0x0000c014    ; 0136c: global_atomic_add_f32 v20, v92, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4485    ; 01378: s_cmp_lt_u32 5, s68
    dd 0xbfa10466    ; 0137c: s_cbranch_scc0 1126
    dd 0xbf068546    ; 01380: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 01384: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01388: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0138c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0235    ; 01394: v_mov_b32_e32 v15, s53
    dd 0x021e1e3d    ; 01398: v_cndmask_b32_e32 v15, s61, v15, vcc_lo
    dd 0xd72c0015, 0x00002b0f    ; 0139c: v_mul_lo_u32 v21, v15, s21
    dd 0x4a2a1915    ; 013a4: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 013a8: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 013ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22880000, 0x00000015    ; 013b0: global_atomic_add_f32 v21, v69, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26880000, 0x00004015    ; 013bc: global_atomic_add_f32 v21, v77, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a880000, 0x00008015    ; 013c8: global_atomic_add_f32 v21, v85, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e880000, 0x0000c015    ; 013d4: global_atomic_add_f32 v21, v93, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4486    ; 013e0: s_cmp_lt_u32 6, s68
    dd 0xbfa1044c    ; 013e4: s_cbranch_scc0 1100
    dd 0xbf068646    ; 013e8: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 013ec: s_cbranch_scc0 3
    dd 0xbfc50000    ; 013f0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 013f4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0236    ; 013fc: v_mov_b32_e32 v15, s54
    dd 0x021e1e3e    ; 01400: v_cndmask_b32_e32 v15, s62, v15, vcc_lo
    dd 0xd72c0016, 0x00002b0f    ; 01404: v_mul_lo_u32 v22, v15, s21
    dd 0x4a2c1916    ; 0140c: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 01410: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 01414: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23080000, 0x00000016    ; 01418: global_atomic_add_f32 v22, v70, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27080000, 0x00004016    ; 01424: global_atomic_add_f32 v22, v78, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b080000, 0x00008016    ; 01430: global_atomic_add_f32 v22, v86, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f080000, 0x0000c016    ; 0143c: global_atomic_add_f32 v22, v94, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4487    ; 01448: s_cmp_lt_u32 7, s68
    dd 0xbfa10432    ; 0144c: s_cbranch_scc0 1074
    dd 0xbf068746    ; 01450: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 01454: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01458: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0145c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0237    ; 01464: v_mov_b32_e32 v15, s55
    dd 0x021e1e3f    ; 01468: v_cndmask_b32_e32 v15, s63, v15, vcc_lo
    dd 0xd72c0017, 0x00002b0f    ; 0146c: v_mul_lo_u32 v23, v15, s21
    dd 0x4a2e1917    ; 01474: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 01478: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 0147c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23880000, 0x00000017    ; 01480: global_atomic_add_f32 v23, v71, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27880000, 0x00004017    ; 0148c: global_atomic_add_f32 v23, v79, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b880000, 0x00008017    ; 01498: global_atomic_add_f32 v23, v87, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f880000, 0x0000c017    ; 014a4: global_atomic_add_f32 v23, v95, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbfa00419    ; 014b0: s_branch 1049
    dd 0xf4004300, 0xf80000b0    ; 014b4: s_load_b128 s[12:15], s[0:1], 0xb0
    dd 0xf4004900, 0xf80000c8    ; 014bc: s_load_b128 s[36:39], s[0:1], 0xc8
    dd 0xbfc70000    ; 014c4: s_wait_kmcnt 0x0
    dd 0xbf10800c    ; 014c8: s_cmp_eq_u64 s[12:13], 0
    dd 0xbfa20413    ; 014cc: s_cbranch_scc1 1043
    dd 0xbf10800e    ; 014d0: s_cmp_eq_u64 s[14:15], 0
    dd 0xbfa20411    ; 014d4: s_cbranch_scc1 1041
    dd 0x8442801e    ; 014d8: s_lshl_b32 s66, s30, 0
    dd 0xbf108024    ; 014dc: s_cmp_eq_u64 s[36:37], 0
    dd 0xbfa20007    ; 014e0: s_cbranch_scc1 7
    dd 0xbf108026    ; 014e4: s_cmp_eq_u64 s[38:39], 0
    dd 0xbfa2040c    ; 014e8: s_cbranch_scc1 1036
    dd 0xbe880024    ; 014ec: s_mov_b32 s8, s36
    dd 0xbe890025    ; 014f0: s_mov_b32 s9, s37
    dd 0xbe8a0026    ; 014f4: s_mov_b32 s10, s38
    dd 0xbe8b0027    ; 014f8: s_mov_b32 s11, s39
    dd 0xbfa00001    ; 014fc: s_branch 1
    dd 0x80421442    ; 01500: s_add_co_u32 s66, s66, s20
    dd 0x8464841e    ; 01504: s_lshl_b32 s100, s30, 4
    dd 0xbec80064    ; 01508: s_mov_b32 s72, s100
    dd 0xbede0042    ; 0150c: s_mov_b32 s94, s66
    dd 0x80c94822    ; 01510: s_sub_co_u32 s73, s34, s72
    dd 0xbf0a2248    ; 01514: s_cmp_lt_u32 s72, s34
    dd 0x98498049    ; 01518: s_cselect_b32 s73, s73, 0
    dd 0xbf0a9049    ; 0151c: s_cmp_lt_u32 s73, 16
    dd 0x985a9049    ; 01520: s_cselect_b32 s90, s73, 16
    dd 0x8445891f    ; 01524: s_lshl_b32 s69, s31, 9
    dd 0x84488603    ; 01528: s_lshl_b32 s72, s3, 6
    dd 0x80454845    ; 0152c: s_add_co_u32 s69, s69, s72
    dd 0xbec600ff, 0x00000280    ; 01530: s_mov_b32 s70, 0x280
    dd 0x96484645    ; 01538: s_mul_i32 s72, s69, s70
    dd 0x96c94645    ; 0153c: s_mul_hi_u32 s73, s69, s70
    dd 0x800c480c    ; 01540: s_add_co_u32 s12, s12, s72
    dd 0x820d490d    ; 01544: s_add_co_ci_u32 s13, s13, s73
    dd 0x85488545    ; 01548: s_lshr_b32 s72, s69, 5
    dd 0x96499448    ; 0154c: s_mul_i32 s73, s72, 20
    dd 0x800e490e    ; 01550: s_add_co_u32 s14, s14, s73
    dd 0x820f800f    ; 01554: s_add_co_ci_u32 s15, s15, 0
    dd 0xf4000c07, 0xf8000000    ; 01558: s_load_b32 s48, s[14:15], 0x0
    dd 0xf4000c47, 0xf8000004    ; 01560: s_load_b32 s49, s[14:15], 0x4
    dd 0xf4000c87, 0xf8000008    ; 01568: s_load_b32 s50, s[14:15], 0x8
    dd 0xf4000cc7, 0xf800000c    ; 01570: s_load_b32 s51, s[14:15], 0xc
    dd 0xf4000d07, 0xf8000010    ; 01578: s_load_b32 s52, s[14:15], 0x10
    dd 0xf4000d47, 0xf8000014    ; 01580: s_load_b32 s53, s[14:15], 0x14
    dd 0xf4000d87, 0xf8000018    ; 01588: s_load_b32 s54, s[14:15], 0x18
    dd 0xf4000dc7, 0xf800001c    ; 01590: s_load_b32 s55, s[14:15], 0x1c
    dd 0xf4000e07, 0xf8000020    ; 01598: s_load_b32 s56, s[14:15], 0x20
    dd 0xf4000e47, 0xf8000024    ; 015a0: s_load_b32 s57, s[14:15], 0x24
    dd 0xbec600ff, 0x00002800    ; 015a8: s_mov_b32 s70, 0x2800
    dd 0xbea4000c    ; 015b0: s_mov_b32 s36, s12
    dd 0xbea5000d    ; 015b4: s_mov_b32 s37, s13
    dd 0x80284624    ; 015b8: s_add_co_u32 s40, s36, s70
    dd 0x82298025    ; 015bc: s_add_co_ci_u32 s41, s37, 0
    dd 0x802c4628    ; 015c0: s_add_co_u32 s44, s40, s70
    dd 0x822d8029    ; 015c4: s_add_co_ci_u32 s45, s41, 0
    dd 0x8040462c    ; 015c8: s_add_co_u32 s64, s44, s70
    dd 0x8241802d    ; 015cc: s_add_co_ci_u32 s65, s45, 0
    dd 0x3602008f    ; 015d0: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 015d4: v_lshrrev_b32_e32 v2, 4, v0
    dd 0x8b048303    ; 015d8: s_and_b32 s4, s3, 3
    dd 0x85058203    ; 015dc: s_lshr_b32 s5, s3, 2
    dd 0x84498204    ; 015e0: s_lshl_b32 s73, s4, 2
    dd 0x32380083    ; 015e4: v_lshrrev_b32_e32 v28, 3, v0
    dd 0x4a383849    ; 015e8: v_add_nc_u32_e32 v28, s73, v28
    dd 0x363c0087    ; 015ec: v_and_b32_e32 v30, 7, v0
    dd 0x303c3c84    ; 015f0: v_lshlrev_b32_e32 v30, 4, v30
    dd 0xbeca00ff, 0x00000090    ; 015f4: s_mov_b32 s74, 0x90
    dd 0xd72c000e, 0x0000951c    ; 015fc: v_mul_lo_u32 v14, v28, s74
    dd 0x4a1c3d0e    ; 01604: v_add_nc_u32_e32 v14, v14, v30
    dd 0xbecb00ff, 0x00000900    ; 01608: s_mov_b32 s75, 0x900
    dd 0x964b4b05    ; 01610: s_mul_i32 s75, s5, s75
    dd 0x4a1c1c4b    ; 01614: v_add_nc_u32_e32 v14, s75, v14
    dd 0x84498104    ; 01618: s_lshl_b32 s73, s4, 1
    dd 0x4a1e0449    ; 0161c: v_add_nc_u32_e32 v15, s73, v2
    dd 0x7e3e0284    ; 01620: v_mov_b32_e32 v31, 4
    dd 0x7c921e84    ; 01624: v_cmp_lt_u32_e32 vcc_lo, 4, v15
    dd 0x023e3f0f    ; 01628: v_cndmask_b32_e32 v31, v15, v31, vcc_lo
    dd 0x303e3e82    ; 0162c: v_lshlrev_b32_e32 v31, 2, v31
    dd 0x300e1e86    ; 01630: v_lshlrev_b32_e32 v7, 6, v15
    dd 0x303a0282    ; 01634: v_lshlrev_b32_e32 v29, 2, v1
    dd 0x4a0e3b07    ; 01638: v_add_nc_u32_e32 v7, v7, v29
    dd 0xbea000ff, 0x03010200    ; 0163c: s_mov_b32 s32, 0x3010200
    dd 0xbf06805a    ; 01644: s_cmp_eq_u32 s90, 0
    dd 0xbfa2002b    ; 01648: s_cbranch_scc1 43
    dd 0x8448845e    ; 0164c: s_lshl_b32 s72, s94, 4
    dd 0x96491748    ; 01650: s_mul_i32 s73, s72, s23
    dd 0x96ca1748    ; 01654: s_mul_hi_u32 s74, s72, s23
    dd 0x80064908    ; 01658: s_add_co_u32 s6, s8, s73
    dd 0x82074a09    ; 0165c: s_add_co_ci_u32 s7, s9, s74
    dd 0x96491848    ; 01660: s_mul_i32 s73, s72, s24
    dd 0x96ca1848    ; 01664: s_mul_hi_u32 s74, s72, s24
    dd 0x8000490a    ; 01668: s_add_co_u32 s0, s10, s73
    dd 0x82014a0b    ; 0166c: s_add_co_ci_u32 s1, s11, s74
    dd 0x80c8815a    ; 01670: s_sub_co_u32 s72, s90, 1
    dd 0x7e3a0248    ; 01674: v_mov_b32_e32 v29, s72
    dd 0x7c923848    ; 01678: v_cmp_lt_u32_e32 vcc_lo, s72, v28
    dd 0x023a3b1c    ; 0167c: v_cndmask_b32_e32 v29, v28, v29, vcc_lo
    dd 0x844a8705    ; 01680: s_lshl_b32 s74, s5, 7
    dd 0xd72c000d, 0x00002f1d    ; 01684: v_mul_lo_u32 v13, v29, s23
    dd 0x4a1a3d0d    ; 0168c: v_add_nc_u32_e32 v13, v13, v30
    dd 0x4a1a1a4a    ; 01690: v_add_nc_u32_e32 v13, s74, v13
    dd 0xbf880f9f    ; 01694: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c006, 0x00000010, 0x0000000d    ; 01698: global_load_b128 v[16:19], v13, s[6:7]
    dd 0xee05c006, 0x00000014, 0x0001000d    ; 016a4: global_load_b128 v[20:23], v13, s[6:7] offset:256
    dd 0xbf0a8403    ; 016b0: s_cmp_lt_u32 s3, 4
    dd 0xbfa10004    ; 016b4: s_cbranch_scc0 4
    dd 0xee05c006, 0x00000018, 0x0002000d    ; 016b8: global_load_b128 v[24:27], v13, s[6:7] offset:512
    dd 0xbfa0000c    ; 016c4: s_branch 12
    dd 0xbf0a8703    ; 016c8: s_cmp_lt_u32 s3, 7
    dd 0xbfa1000a    ; 016cc: s_cbranch_scc0 10
    dd 0x7e3a0248    ; 016d0: v_mov_b32_e32 v29, s72
    dd 0x7c920248    ; 016d4: v_cmp_lt_u32_e32 vcc_lo, s72, v1
    dd 0x023a3b01    ; 016d8: v_cndmask_b32_e32 v29, v1, v29, vcc_lo
    dd 0xd72c000f, 0x0000311d    ; 016dc: v_mul_lo_u32 v15, v29, s24
    dd 0x4a1e3f0f    ; 016e4: v_add_nc_u32_e32 v15, v15, v31
    dd 0xbf880f9f    ; 016e8: s_wait_alu depctr_va_vdst(0)
    dd 0xee050000, 0x0000000c, 0x0000000f    ; 016ec: global_load_b32 v12, v15, s[0:1]
    dd 0xbfc00000    ; 016f8: s_wait_loadcnt 0x0
    dd 0xbf06805a    ; 016fc: s_cmp_eq_u32 s90, 0
    dd 0xbfa20011    ; 01700: s_cbranch_scc1 17
    dd 0xbf880f9f    ; 01704: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000100e    ; 01708: ds_store_b128 v14, v[16:19]
    dd 0xdb7c1200, 0x0000140e    ; 01710: ds_store_b128 v14, v[20:23] offset:4608
    dd 0xbf0a8403    ; 01718: s_cmp_lt_u32 s3, 4
    dd 0xbfa10003    ; 0171c: s_cbranch_scc0 3
    dd 0xdb7c2400, 0x0000180e    ; 01720: ds_store_b128 v14, v[24:27] offset:9216
    dd 0xbfa00007    ; 01728: s_branch 7
    dd 0xbf0a8703    ; 0172c: s_cmp_lt_u32 s3, 7
    dd 0xbfa10005    ; 01730: s_cbranch_scc0 5
    dd 0xd644000c, 0x0082190c    ; 01734: v_perm_b32 v12, v12, v12, s32
    dd 0xbf880f9f    ; 0173c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8342d00, 0x00000c07    ; 01740: ds_store_b32 v7, v12 offset:11520
    dd 0xbfc60000    ; 01748: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0174c: s_barrier_signal -1
    dd 0xbf94ffff    ; 01750: s_barrier_wait 0xffff
    dd 0x300c0282    ; 01754: v_lshlrev_b32_e32 v6, 2, v1
    dd 0x30160483    ; 01758: v_lshlrev_b32_e32 v11, 3, v2
    dd 0x4a180245    ; 0175c: v_add_nc_u32_e32 v12, s69, v1
    dd 0x30380484    ; 01760: v_lshlrev_b32_e32 v28, 4, v2
    dd 0xbeca00ff, 0x00000090    ; 01764: s_mov_b32 s74, 0x90
    dd 0xd72c0005, 0x00009501    ; 0176c: v_mul_lo_u32 v5, v1, s74
    dd 0x4a0a3905    ; 01774: v_add_nc_u32_e32 v5, v5, v28
    dd 0xbeca00ff, 0x00000280    ; 01778: s_mov_b32 s74, 0x280
    dd 0xd72c0008, 0x00009501    ; 01780: v_mul_lo_u32 v8, v1, s74
    dd 0x4a103908    ; 01788: v_add_nc_u32_e32 v8, v8, v28
    dd 0xbf880f9f    ; 0178c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000020, 0x00000008    ; 01790: global_load_b128 v[32:35], v8, s[36:37]
    dd 0xee05c024, 0x00000024, 0x00004008    ; 0179c: global_load_b128 v[36:39], v8, s[36:37] offset:64
    dd 0xee05c024, 0x00000028, 0x00002008    ; 017a8: global_load_b128 v[40:43], v8, s[36:37] offset:32
    dd 0xee05c024, 0x0000002c, 0x00006008    ; 017b4: global_load_b128 v[44:47], v8, s[36:37] offset:96
    dd 0xee05c024, 0x00000030, 0x00008008    ; 017c0: global_load_b128 v[48:51], v8, s[36:37] offset:128
    dd 0xee05c024, 0x00000034, 0x0000c008    ; 017cc: global_load_b128 v[52:55], v8, s[36:37] offset:192
    dd 0xee05c024, 0x00000038, 0x0000a008    ; 017d8: global_load_b128 v[56:59], v8, s[36:37] offset:160
    dd 0xee05c024, 0x0000003c, 0x0000e008    ; 017e4: global_load_b128 v[60:63], v8, s[36:37] offset:224
    dd 0xdbfc0000, 0x10000005    ; 017f0: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 017f8: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 01800: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 01808: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 01810: ds_load_b32 v7, v6 offset:11520
    dd 0xbfc70000    ; 01818: s_wait_kmcnt 0x0
    dd 0x7e000230    ; 0181c: v_mov_b32_e32 v0, s48
    dd 0xd6440000, 0x00820100    ; 01820: v_perm_b32 v0, v0, v0, s32
    dd 0x7e020231    ; 01828: v_mov_b32_e32 v1, s49
    dd 0xd6440001, 0x00820301    ; 0182c: v_perm_b32 v1, v1, v1, s32
    dd 0x7e040232    ; 01834: v_mov_b32_e32 v2, s50
    dd 0xd6440002, 0x00820502    ; 01838: v_perm_b32 v2, v2, v2, s32
    dd 0x7e060233    ; 01840: v_mov_b32_e32 v3, s51
    dd 0xd6440003, 0x00820703    ; 01844: v_perm_b32 v3, v3, v3, s32
    dd 0x7e080234    ; 0184c: v_mov_b32_e32 v4, s52
    dd 0xd6440004, 0x00820904    ; 01850: v_perm_b32 v4, v4, v4, s32
    dd 0x7e140235    ; 01858: v_mov_b32_e32 v10, s53
    dd 0xd644000a, 0x0082150a    ; 0185c: v_perm_b32 v10, v10, v10, s32
    dd 0x7e1a0236    ; 01864: v_mov_b32_e32 v13, s54
    dd 0xd644000d, 0x00821b0d    ; 01868: v_perm_b32 v13, v13, v13, s32
    dd 0x7e1c0237    ; 01870: v_mov_b32_e32 v14, s55
    dd 0xd644000e, 0x00821d0e    ; 01874: v_perm_b32 v14, v14, v14, s32
    dd 0x7e1e0238    ; 0187c: v_mov_b32_e32 v15, s56
    dd 0xd644000f, 0x00821f0f    ; 01880: v_perm_b32 v15, v15, v15, s32
    dd 0x7e800280    ; 01888: v_mov_b32_e32 v64, 0
    dd 0x7e820280    ; 0188c: v_mov_b32_e32 v65, 0
    dd 0x7e840280    ; 01890: v_mov_b32_e32 v66, 0
    dd 0x7e860280    ; 01894: v_mov_b32_e32 v67, 0
    dd 0x7e880280    ; 01898: v_mov_b32_e32 v68, 0
    dd 0x7e8a0280    ; 0189c: v_mov_b32_e32 v69, 0
    dd 0x7e8c0280    ; 018a0: v_mov_b32_e32 v70, 0
    dd 0x7e8e0280    ; 018a4: v_mov_b32_e32 v71, 0
    dd 0x7e900280    ; 018a8: v_mov_b32_e32 v72, 0
    dd 0x7e920280    ; 018ac: v_mov_b32_e32 v73, 0
    dd 0x7e940280    ; 018b0: v_mov_b32_e32 v74, 0
    dd 0x7e960280    ; 018b4: v_mov_b32_e32 v75, 0
    dd 0x7e980280    ; 018b8: v_mov_b32_e32 v76, 0
    dd 0x7e9a0280    ; 018bc: v_mov_b32_e32 v77, 0
    dd 0x7e9c0280    ; 018c0: v_mov_b32_e32 v78, 0
    dd 0x7e9e0280    ; 018c4: v_mov_b32_e32 v79, 0
    dd 0x7ea00280    ; 018c8: v_mov_b32_e32 v80, 0
    dd 0x7ea20280    ; 018cc: v_mov_b32_e32 v81, 0
    dd 0x7ea40280    ; 018d0: v_mov_b32_e32 v82, 0
    dd 0x7ea60280    ; 018d4: v_mov_b32_e32 v83, 0
    dd 0x7ea80280    ; 018d8: v_mov_b32_e32 v84, 0
    dd 0x7eaa0280    ; 018dc: v_mov_b32_e32 v85, 0
    dd 0x7eac0280    ; 018e0: v_mov_b32_e32 v86, 0
    dd 0x7eae0280    ; 018e4: v_mov_b32_e32 v87, 0
    dd 0x7eb00280    ; 018e8: v_mov_b32_e32 v88, 0
    dd 0x7eb20280    ; 018ec: v_mov_b32_e32 v89, 0
    dd 0x7eb40280    ; 018f0: v_mov_b32_e32 v90, 0
    dd 0x7eb60280    ; 018f4: v_mov_b32_e32 v91, 0
    dd 0x7eb80280    ; 018f8: v_mov_b32_e32 v92, 0
    dd 0x7eba0280    ; 018fc: v_mov_b32_e32 v93, 0
    dd 0x7ebc0280    ; 01900: v_mov_b32_e32 v94, 0
    dd 0x7ebe0280    ; 01904: v_mov_b32_e32 v95, 0
    dd 0xbfc00004    ; 01908: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 0190c: s_wait_dscnt 0x0
    dd 0xdbfc0900, 0x60000005    ; 01910: ds_load_b128 v[96:99], v5 offset:2304
    dd 0xdbfc0940, 0x64000005    ; 01918: ds_load_b128 v[100:103], v5 offset:2368
    dd 0xdbfc0920, 0x68000005    ; 01920: ds_load_b128 v[104:107], v5 offset:2336
    dd 0xdbfc0960, 0x6c000005    ; 01928: ds_load_b128 v[108:111], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 01930: ds_load_b32 v9, v6 offset:11584
    dd 0xcc350000, 0x02020107, 0xcc330040, 0x05024110    ; 01938: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:47], v[64:71], v7, v0
    dd 0xbf880f9f    ; 01948: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000020, 0x00010008    ; 0194c: global_load_b128 v[32:35], v8, s[36:37] offset:256
    dd 0xee05c024, 0x00000024, 0x00014008    ; 01958: global_load_b128 v[36:39], v8, s[36:37] offset:320
    dd 0xee05c024, 0x00000028, 0x00012008    ; 01964: global_load_b128 v[40:43], v8, s[36:37] offset:288
    dd 0xee05c024, 0x0000002c, 0x00016008    ; 01970: global_load_b128 v[44:47], v8, s[36:37] offset:352
    dd 0xbfc00004    ; 0197c: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01980: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01984: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 01988: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 01990: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 01998: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 019a0: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 019a8: ds_load_b32 v7, v6 offset:11648
    dd 0xcc350000, 0x02020309, 0xcc330040, 0x05026160    ; 019b0: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[48:63], v[64:71], v9, v1
    dd 0xbf880f9f    ; 019c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000030, 0x00018008    ; 019c4: global_load_b128 v[48:51], v8, s[36:37] offset:384
    dd 0xee05c024, 0x00000034, 0x0001c008    ; 019d0: global_load_b128 v[52:55], v8, s[36:37] offset:448
    dd 0xee05c024, 0x00000038, 0x0001a008    ; 019dc: global_load_b128 v[56:59], v8, s[36:37] offset:416
    dd 0xee05c024, 0x0000003c, 0x0001e008    ; 019e8: global_load_b128 v[60:63], v8, s[36:37] offset:480
    dd 0xbfc00004    ; 019f4: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 019f8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 019fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x60000005    ; 01a00: ds_load_b128 v[96:99], v5 offset:6912
    dd 0xdbfc1b40, 0x64000005    ; 01a08: ds_load_b128 v[100:103], v5 offset:6976
    dd 0xdbfc1b20, 0x68000005    ; 01a10: ds_load_b128 v[104:107], v5 offset:6944
    dd 0xdbfc1b60, 0x6c000005    ; 01a18: ds_load_b128 v[108:111], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 01a20: ds_load_b32 v9, v6 offset:11712
    dd 0xcc350000, 0x02020507, 0xcc330040, 0x05024110    ; 01a28: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:47], v[64:71], v7, v2
    dd 0xbf880f9f    ; 01a38: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c024, 0x00000020, 0x00020008    ; 01a3c: global_load_b128 v[32:35], v8, s[36:37] offset:512
    dd 0xee05c024, 0x00000024, 0x00024008    ; 01a48: global_load_b128 v[36:39], v8, s[36:37] offset:576
    dd 0xee05c024, 0x00000028, 0x00022008    ; 01a54: global_load_b128 v[40:43], v8, s[36:37] offset:544
    dd 0xee05c024, 0x0000002c, 0x00026008    ; 01a60: global_load_b128 v[44:47], v8, s[36:37] offset:608
    dd 0xbfc00004    ; 01a6c: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01a70: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01a74: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 01a78: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 01a80: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 01a88: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 01a90: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 01a98: ds_load_b32 v7, v6 offset:11776
    dd 0xcc350000, 0x02020709, 0xcc330040, 0x05026160    ; 01aa0: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[96:111], v[48:63], v[64:71], v9, v3
    dd 0xbf880f9f    ; 01ab0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000030, 0x00000008    ; 01ab4: global_load_b128 v[48:51], v8, s[40:41]
    dd 0xee05c028, 0x00000034, 0x00004008    ; 01ac0: global_load_b128 v[52:55], v8, s[40:41] offset:64
    dd 0xee05c028, 0x00000038, 0x00002008    ; 01acc: global_load_b128 v[56:59], v8, s[40:41] offset:32
    dd 0xee05c028, 0x0000003c, 0x00006008    ; 01ad8: global_load_b128 v[60:63], v8, s[40:41] offset:96
    dd 0xbfc00004    ; 01ae4: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01ae8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01aec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x60000005    ; 01af0: ds_load_b128 v[96:99], v5
    dd 0xdbfc0040, 0x64000005    ; 01af8: ds_load_b128 v[100:103], v5 offset:64
    dd 0xdbfc0020, 0x68000005    ; 01b00: ds_load_b128 v[104:107], v5 offset:32
    dd 0xdbfc0060, 0x6c000005    ; 01b08: ds_load_b128 v[108:111], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 01b10: ds_load_b32 v9, v6 offset:11520
    dd 0xcc350000, 0x02020907, 0xcc330040, 0x05024110    ; 01b18: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:47], v[64:71], v7, v4
    dd 0xbf880f9f    ; 01b28: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000020, 0x00008008    ; 01b2c: global_load_b128 v[32:35], v8, s[40:41] offset:128
    dd 0xee05c028, 0x00000024, 0x0000c008    ; 01b38: global_load_b128 v[36:39], v8, s[40:41] offset:192
    dd 0xee05c028, 0x00000028, 0x0000a008    ; 01b44: global_load_b128 v[40:43], v8, s[40:41] offset:160
    dd 0xee05c028, 0x0000002c, 0x0000e008    ; 01b50: global_load_b128 v[44:47], v8, s[40:41] offset:224
    dd 0xbfc00004    ; 01b5c: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01b60: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01b64: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 01b68: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 01b70: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 01b78: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 01b80: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 01b88: ds_load_b32 v7, v6 offset:11584
    dd 0xcc350000, 0x02020109, 0xcc330048, 0x05226160    ; 01b90: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[48:63], v[72:79], v9, v0
    dd 0xbf880f9f    ; 01ba0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000030, 0x00010008    ; 01ba4: global_load_b128 v[48:51], v8, s[40:41] offset:256
    dd 0xee05c028, 0x00000034, 0x00014008    ; 01bb0: global_load_b128 v[52:55], v8, s[40:41] offset:320
    dd 0xee05c028, 0x00000038, 0x00012008    ; 01bbc: global_load_b128 v[56:59], v8, s[40:41] offset:288
    dd 0xee05c028, 0x0000003c, 0x00016008    ; 01bc8: global_load_b128 v[60:63], v8, s[40:41] offset:352
    dd 0xbfc00004    ; 01bd4: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01bd8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01bdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x60000005    ; 01be0: ds_load_b128 v[96:99], v5 offset:4608
    dd 0xdbfc1240, 0x64000005    ; 01be8: ds_load_b128 v[100:103], v5 offset:4672
    dd 0xdbfc1220, 0x68000005    ; 01bf0: ds_load_b128 v[104:107], v5 offset:4640
    dd 0xdbfc1260, 0x6c000005    ; 01bf8: ds_load_b128 v[108:111], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 01c00: ds_load_b32 v9, v6 offset:11648
    dd 0xcc350000, 0x02020307, 0xcc330048, 0x05224110    ; 01c08: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:47], v[72:79], v7, v1
    dd 0xbf880f9f    ; 01c18: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000020, 0x00018008    ; 01c1c: global_load_b128 v[32:35], v8, s[40:41] offset:384
    dd 0xee05c028, 0x00000024, 0x0001c008    ; 01c28: global_load_b128 v[36:39], v8, s[40:41] offset:448
    dd 0xee05c028, 0x00000028, 0x0001a008    ; 01c34: global_load_b128 v[40:43], v8, s[40:41] offset:416
    dd 0xee05c028, 0x0000002c, 0x0001e008    ; 01c40: global_load_b128 v[44:47], v8, s[40:41] offset:480
    dd 0xbfc00004    ; 01c4c: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01c50: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01c54: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 01c58: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 01c60: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 01c68: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 01c70: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 01c78: ds_load_b32 v7, v6 offset:11712
    dd 0xcc350000, 0x02020509, 0xcc330048, 0x05226160    ; 01c80: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[48:63], v[72:79], v9, v2
    dd 0xbf880f9f    ; 01c90: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c028, 0x00000030, 0x00020008    ; 01c94: global_load_b128 v[48:51], v8, s[40:41] offset:512
    dd 0xee05c028, 0x00000034, 0x00024008    ; 01ca0: global_load_b128 v[52:55], v8, s[40:41] offset:576
    dd 0xee05c028, 0x00000038, 0x00022008    ; 01cac: global_load_b128 v[56:59], v8, s[40:41] offset:544
    dd 0xee05c028, 0x0000003c, 0x00026008    ; 01cb8: global_load_b128 v[60:63], v8, s[40:41] offset:608
    dd 0xbfc00004    ; 01cc4: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01cc8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x60000005    ; 01cd0: ds_load_b128 v[96:99], v5 offset:9216
    dd 0xdbfc2440, 0x64000005    ; 01cd8: ds_load_b128 v[100:103], v5 offset:9280
    dd 0xdbfc2420, 0x68000005    ; 01ce0: ds_load_b128 v[104:107], v5 offset:9248
    dd 0xdbfc2460, 0x6c000005    ; 01ce8: ds_load_b128 v[108:111], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 01cf0: ds_load_b32 v9, v6 offset:11776
    dd 0xcc350000, 0x02020707, 0xcc330048, 0x05224110    ; 01cf8: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:47], v[72:79], v7, v3
    dd 0xbf880f9f    ; 01d08: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000020, 0x00000008    ; 01d0c: global_load_b128 v[32:35], v8, s[44:45]
    dd 0xee05c02c, 0x00000024, 0x00004008    ; 01d18: global_load_b128 v[36:39], v8, s[44:45] offset:64
    dd 0xee05c02c, 0x00000028, 0x00002008    ; 01d24: global_load_b128 v[40:43], v8, s[44:45] offset:32
    dd 0xee05c02c, 0x0000002c, 0x00006008    ; 01d30: global_load_b128 v[44:47], v8, s[44:45] offset:96
    dd 0xbfc00004    ; 01d3c: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01d40: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01d44: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x10000005    ; 01d48: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 01d50: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 01d58: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 01d60: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 01d68: ds_load_b32 v7, v6 offset:11520
    dd 0xcc350000, 0x02020909, 0xcc330048, 0x05226160    ; 01d70: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[96:111], v[48:63], v[72:79], v9, v4
    dd 0xbf880f9f    ; 01d80: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000030, 0x00008008    ; 01d84: global_load_b128 v[48:51], v8, s[44:45] offset:128
    dd 0xee05c02c, 0x00000034, 0x0000c008    ; 01d90: global_load_b128 v[52:55], v8, s[44:45] offset:192
    dd 0xee05c02c, 0x00000038, 0x0000a008    ; 01d9c: global_load_b128 v[56:59], v8, s[44:45] offset:160
    dd 0xee05c02c, 0x0000003c, 0x0000e008    ; 01da8: global_load_b128 v[60:63], v8, s[44:45] offset:224
    dd 0xbfc00004    ; 01db4: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01db8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01dbc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x60000005    ; 01dc0: ds_load_b128 v[96:99], v5 offset:2304
    dd 0xdbfc0940, 0x64000005    ; 01dc8: ds_load_b128 v[100:103], v5 offset:2368
    dd 0xdbfc0920, 0x68000005    ; 01dd0: ds_load_b128 v[104:107], v5 offset:2336
    dd 0xdbfc0960, 0x6c000005    ; 01dd8: ds_load_b128 v[108:111], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 01de0: ds_load_b32 v9, v6 offset:11584
    dd 0xcc350000, 0x02021507, 0xcc330050, 0x05424110    ; 01de8: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:47], v[80:87], v7, v10
    dd 0xbf880f9f    ; 01df8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000020, 0x00010008    ; 01dfc: global_load_b128 v[32:35], v8, s[44:45] offset:256
    dd 0xee05c02c, 0x00000024, 0x00014008    ; 01e08: global_load_b128 v[36:39], v8, s[44:45] offset:320
    dd 0xee05c02c, 0x00000028, 0x00012008    ; 01e14: global_load_b128 v[40:43], v8, s[44:45] offset:288
    dd 0xee05c02c, 0x0000002c, 0x00016008    ; 01e20: global_load_b128 v[44:47], v8, s[44:45] offset:352
    dd 0xbfc00004    ; 01e2c: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01e30: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01e34: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 01e38: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 01e40: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 01e48: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 01e50: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 01e58: ds_load_b32 v7, v6 offset:11648
    dd 0xcc350000, 0x02021b09, 0xcc330050, 0x05426160    ; 01e60: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[96:111], v[48:63], v[80:87], v9, v13
    dd 0xbf880f9f    ; 01e70: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000030, 0x00018008    ; 01e74: global_load_b128 v[48:51], v8, s[44:45] offset:384
    dd 0xee05c02c, 0x00000034, 0x0001c008    ; 01e80: global_load_b128 v[52:55], v8, s[44:45] offset:448
    dd 0xee05c02c, 0x00000038, 0x0001a008    ; 01e8c: global_load_b128 v[56:59], v8, s[44:45] offset:416
    dd 0xee05c02c, 0x0000003c, 0x0001e008    ; 01e98: global_load_b128 v[60:63], v8, s[44:45] offset:480
    dd 0xbfc00004    ; 01ea4: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01ea8: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01eac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x60000005    ; 01eb0: ds_load_b128 v[96:99], v5 offset:6912
    dd 0xdbfc1b40, 0x64000005    ; 01eb8: ds_load_b128 v[100:103], v5 offset:6976
    dd 0xdbfc1b20, 0x68000005    ; 01ec0: ds_load_b128 v[104:107], v5 offset:6944
    dd 0xdbfc1b60, 0x6c000005    ; 01ec8: ds_load_b128 v[108:111], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 01ed0: ds_load_b32 v9, v6 offset:11712
    dd 0xcc350000, 0x02021d07, 0xcc330050, 0x05424110    ; 01ed8: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:47], v[80:87], v7, v14
    dd 0xbf880f9f    ; 01ee8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c02c, 0x00000020, 0x00020008    ; 01eec: global_load_b128 v[32:35], v8, s[44:45] offset:512
    dd 0xee05c02c, 0x00000024, 0x00024008    ; 01ef8: global_load_b128 v[36:39], v8, s[44:45] offset:576
    dd 0xee05c02c, 0x00000028, 0x00022008    ; 01f04: global_load_b128 v[40:43], v8, s[44:45] offset:544
    dd 0xee05c02c, 0x0000002c, 0x00026008    ; 01f10: global_load_b128 v[44:47], v8, s[44:45] offset:608
    dd 0x7e000239    ; 01f1c: v_mov_b32_e32 v0, s57
    dd 0xd6440000, 0x00820100    ; 01f20: v_perm_b32 v0, v0, v0, s32
    dd 0xbfc00004    ; 01f28: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01f2c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01f30: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 01f34: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 01f3c: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 01f44: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 01f4c: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 01f54: ds_load_b32 v7, v6 offset:11776
    dd 0xcc350000, 0x02021f09, 0xcc330050, 0x05426160    ; 01f5c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[96:111], v[48:63], v[80:87], v9, v15
    dd 0xbf880f9f    ; 01f6c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000030, 0x00000008    ; 01f70: global_load_b128 v[48:51], v8, s[64:65]
    dd 0xee05c040, 0x00000034, 0x00004008    ; 01f7c: global_load_b128 v[52:55], v8, s[64:65] offset:64
    dd 0xee05c040, 0x00000038, 0x00002008    ; 01f88: global_load_b128 v[56:59], v8, s[64:65] offset:32
    dd 0xee05c040, 0x0000003c, 0x00006008    ; 01f94: global_load_b128 v[60:63], v8, s[64:65] offset:96
    dd 0xbfc00004    ; 01fa0: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 01fa4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 01fa8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x60000005    ; 01fac: ds_load_b128 v[96:99], v5
    dd 0xdbfc0040, 0x64000005    ; 01fb4: ds_load_b128 v[100:103], v5 offset:64
    dd 0xdbfc0020, 0x68000005    ; 01fbc: ds_load_b128 v[104:107], v5 offset:32
    dd 0xdbfc0060, 0x6c000005    ; 01fc4: ds_load_b128 v[108:111], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 01fcc: ds_load_b32 v9, v6 offset:11520
    dd 0xcc350000, 0x02020107, 0xcc330050, 0x05424110    ; 01fd4: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:47], v[80:87], v7, v0
    dd 0xbf880f9f    ; 01fe4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000020, 0x00008008    ; 01fe8: global_load_b128 v[32:35], v8, s[64:65] offset:128
    dd 0xee05c040, 0x00000024, 0x0000c008    ; 01ff4: global_load_b128 v[36:39], v8, s[64:65] offset:192
    dd 0xee05c040, 0x00000028, 0x0000a008    ; 02000: global_load_b128 v[40:43], v8, s[64:65] offset:160
    dd 0xee05c040, 0x0000002c, 0x0000e008    ; 0200c: global_load_b128 v[44:47], v8, s[64:65] offset:224
    dd 0xbfc00004    ; 02018: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 0201c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02020: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 02024: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 0202c: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 02034: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 0203c: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 02044: ds_load_b32 v7, v6 offset:11584
    dd 0xcc350000, 0x02021509, 0xcc330058, 0x05626160    ; 0204c: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[96:111], v[48:63], v[88:95], v9, v10
    dd 0xbf880f9f    ; 0205c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000030, 0x00010008    ; 02060: global_load_b128 v[48:51], v8, s[64:65] offset:256
    dd 0xee05c040, 0x00000034, 0x00014008    ; 0206c: global_load_b128 v[52:55], v8, s[64:65] offset:320
    dd 0xee05c040, 0x00000038, 0x00012008    ; 02078: global_load_b128 v[56:59], v8, s[64:65] offset:288
    dd 0xee05c040, 0x0000003c, 0x00016008    ; 02084: global_load_b128 v[60:63], v8, s[64:65] offset:352
    dd 0xbfc00004    ; 02090: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 02094: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02098: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x60000005    ; 0209c: ds_load_b128 v[96:99], v5 offset:4608
    dd 0xdbfc1240, 0x64000005    ; 020a4: ds_load_b128 v[100:103], v5 offset:4672
    dd 0xdbfc1220, 0x68000005    ; 020ac: ds_load_b128 v[104:107], v5 offset:4640
    dd 0xdbfc1260, 0x6c000005    ; 020b4: ds_load_b128 v[108:111], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 020bc: ds_load_b32 v9, v6 offset:11648
    dd 0xcc350000, 0x02021b07, 0xcc330058, 0x05624110    ; 020c4: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:47], v[88:95], v7, v13
    dd 0xbf880f9f    ; 020d4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000020, 0x00018008    ; 020d8: global_load_b128 v[32:35], v8, s[64:65] offset:384
    dd 0xee05c040, 0x00000024, 0x0001c008    ; 020e4: global_load_b128 v[36:39], v8, s[64:65] offset:448
    dd 0xee05c040, 0x00000028, 0x0001a008    ; 020f0: global_load_b128 v[40:43], v8, s[64:65] offset:416
    dd 0xee05c040, 0x0000002c, 0x0001e008    ; 020fc: global_load_b128 v[44:47], v8, s[64:65] offset:480
    dd 0xbfc00004    ; 02108: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 0210c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02110: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 02114: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 0211c: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 02124: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 0212c: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 02134: ds_load_b32 v7, v6 offset:11712
    dd 0xcc350000, 0x02021d09, 0xcc330058, 0x05626160    ; 0213c: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[96:111], v[48:63], v[88:95], v9, v14
    dd 0xbf880f9f    ; 0214c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c040, 0x00000030, 0x00020008    ; 02150: global_load_b128 v[48:51], v8, s[64:65] offset:512
    dd 0xee05c040, 0x00000034, 0x00024008    ; 0215c: global_load_b128 v[52:55], v8, s[64:65] offset:576
    dd 0xee05c040, 0x00000038, 0x00022008    ; 02168: global_load_b128 v[56:59], v8, s[64:65] offset:544
    dd 0xee05c040, 0x0000003c, 0x00026008    ; 02174: global_load_b128 v[60:63], v8, s[64:65] offset:608
    dd 0xbfc00004    ; 02180: s_wait_loadcnt 0x4
    dd 0xbfc60000    ; 02184: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 02188: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x60000005    ; 0218c: ds_load_b128 v[96:99], v5 offset:9216
    dd 0xdbfc2440, 0x64000005    ; 02194: ds_load_b128 v[100:103], v5 offset:9280
    dd 0xdbfc2420, 0x68000005    ; 0219c: ds_load_b128 v[104:107], v5 offset:9248
    dd 0xdbfc2460, 0x6c000005    ; 021a4: ds_load_b128 v[108:111], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 021ac: ds_load_b32 v9, v6 offset:11776
    dd 0xcc350000, 0x02021f07, 0xcc330058, 0x05624110    ; 021b4: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:47], v[88:95], v7, v15
    dd 0xbfc00000    ; 021c4: s_wait_loadcnt 0x0
    dd 0xbfc60000    ; 021c8: s_wait_dscnt 0x0
    dd 0xcc350000, 0x02020109, 0xcc330058, 0x05626160    ; 021cc: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[96:111], v[48:63], v[88:95], v9, v0
    dd 0x7e000000    ; 021dc: v_nop
    dd 0x7e000000    ; 021e0: v_nop
    dd 0x7e000000    ; 021e4: v_nop
    dd 0x7e000000    ; 021e8: v_nop
    dd 0x4a1e1664    ; 021ec: v_add_nc_u32_e32 v15, s100, v11
    dd 0xbf0a885a    ; 021f0: s_cmp_lt_u32 s90, 8
    dd 0x9844885a    ; 021f4: s_cselect_b32 s68, s90, 8
    dd 0x80c6885a    ; 021f8: s_sub_co_u32 s70, s90, 8
    dd 0xbf0a885a    ; 021fc: s_cmp_lt_u32 s90, 8
    dd 0x98464680    ; 02200: s_cselect_b32 s70, 0, s70
    dd 0xbf068046    ; 02204: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 02208: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 0220c: s_mov_b32 exec_lo, 0xffff
    dd 0xd72c0010, 0x00002b0f    ; 02214: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 0221c: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 02220: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 02224: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20080000, 0x00000010    ; 02228: global_atomic_add_f32 v16, v64, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24080000, 0x00004010    ; 02234: global_atomic_add_f32 v16, v72, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28080000, 0x00008010    ; 02240: global_atomic_add_f32 v16, v80, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c080000, 0x0000c010    ; 0224c: global_atomic_add_f32 v16, v88, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4481    ; 02258: s_cmp_lt_u32 1, s68
    dd 0xbfa100ae    ; 0225c: s_cbranch_scc0 174
    dd 0xbf068146    ; 02260: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 02264: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02268: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0226c: s_mov_b32 exec_lo, 0xffff
    dd 0x4a221e81    ; 02274: v_add_nc_u32_e32 v17, 1, v15
    dd 0xd72c0011, 0x00002b11    ; 02278: v_mul_lo_u32 v17, v17, s21
    dd 0x4a221911    ; 02280: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 02284: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 02288: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20880000, 0x00000011    ; 0228c: global_atomic_add_f32 v17, v65, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24880000, 0x00004011    ; 02298: global_atomic_add_f32 v17, v73, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28880000, 0x00008011    ; 022a4: global_atomic_add_f32 v17, v81, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c880000, 0x0000c011    ; 022b0: global_atomic_add_f32 v17, v89, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4482    ; 022bc: s_cmp_lt_u32 2, s68
    dd 0xbfa10095    ; 022c0: s_cbranch_scc0 149
    dd 0xbf068246    ; 022c4: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 022c8: s_cbranch_scc0 3
    dd 0xbfc50000    ; 022cc: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 022d0: s_mov_b32 exec_lo, 0xffff
    dd 0x4a241e82    ; 022d8: v_add_nc_u32_e32 v18, 2, v15
    dd 0xd72c0012, 0x00002b12    ; 022dc: v_mul_lo_u32 v18, v18, s21
    dd 0x4a241912    ; 022e4: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 022e8: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 022ec: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21080000, 0x00000012    ; 022f0: global_atomic_add_f32 v18, v66, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25080000, 0x00004012    ; 022fc: global_atomic_add_f32 v18, v74, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29080000, 0x00008012    ; 02308: global_atomic_add_f32 v18, v82, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d080000, 0x0000c012    ; 02314: global_atomic_add_f32 v18, v90, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4483    ; 02320: s_cmp_lt_u32 3, s68
    dd 0xbfa1007c    ; 02324: s_cbranch_scc0 124
    dd 0xbf068346    ; 02328: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 0232c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02330: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02334: s_mov_b32 exec_lo, 0xffff
    dd 0x4a261e83    ; 0233c: v_add_nc_u32_e32 v19, 3, v15
    dd 0xd72c0013, 0x00002b13    ; 02340: v_mul_lo_u32 v19, v19, s21
    dd 0x4a261913    ; 02348: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 0234c: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 02350: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21880000, 0x00000013    ; 02354: global_atomic_add_f32 v19, v67, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25880000, 0x00004013    ; 02360: global_atomic_add_f32 v19, v75, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29880000, 0x00008013    ; 0236c: global_atomic_add_f32 v19, v83, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d880000, 0x0000c013    ; 02378: global_atomic_add_f32 v19, v91, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4484    ; 02384: s_cmp_lt_u32 4, s68
    dd 0xbfa10063    ; 02388: s_cbranch_scc0 99
    dd 0xbf068446    ; 0238c: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 02390: s_cbranch_scc0 3
    dd 0xbfc50000    ; 02394: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02398: s_mov_b32 exec_lo, 0xffff
    dd 0x4a281e84    ; 023a0: v_add_nc_u32_e32 v20, 4, v15
    dd 0xd72c0014, 0x00002b14    ; 023a4: v_mul_lo_u32 v20, v20, s21
    dd 0x4a281914    ; 023ac: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 023b0: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 023b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22080000, 0x00000014    ; 023b8: global_atomic_add_f32 v20, v68, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26080000, 0x00004014    ; 023c4: global_atomic_add_f32 v20, v76, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a080000, 0x00008014    ; 023d0: global_atomic_add_f32 v20, v84, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e080000, 0x0000c014    ; 023dc: global_atomic_add_f32 v20, v92, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4485    ; 023e8: s_cmp_lt_u32 5, s68
    dd 0xbfa1004a    ; 023ec: s_cbranch_scc0 74
    dd 0xbf068546    ; 023f0: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 023f4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 023f8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 023fc: s_mov_b32 exec_lo, 0xffff
    dd 0x4a2a1e85    ; 02404: v_add_nc_u32_e32 v21, 5, v15
    dd 0xd72c0015, 0x00002b15    ; 02408: v_mul_lo_u32 v21, v21, s21
    dd 0x4a2a1915    ; 02410: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 02414: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 02418: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22880000, 0x00000015    ; 0241c: global_atomic_add_f32 v21, v69, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26880000, 0x00004015    ; 02428: global_atomic_add_f32 v21, v77, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a880000, 0x00008015    ; 02434: global_atomic_add_f32 v21, v85, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e880000, 0x0000c015    ; 02440: global_atomic_add_f32 v21, v93, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4486    ; 0244c: s_cmp_lt_u32 6, s68
    dd 0xbfa10031    ; 02450: s_cbranch_scc0 49
    dd 0xbf068646    ; 02454: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 02458: s_cbranch_scc0 3
    dd 0xbfc50000    ; 0245c: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 02460: s_mov_b32 exec_lo, 0xffff
    dd 0x4a2c1e86    ; 02468: v_add_nc_u32_e32 v22, 6, v15
    dd 0xd72c0016, 0x00002b16    ; 0246c: v_mul_lo_u32 v22, v22, s21
    dd 0x4a2c1916    ; 02474: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 02478: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 0247c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23080000, 0x00000016    ; 02480: global_atomic_add_f32 v22, v70, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27080000, 0x00004016    ; 0248c: global_atomic_add_f32 v22, v78, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b080000, 0x00008016    ; 02498: global_atomic_add_f32 v22, v86, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f080000, 0x0000c016    ; 024a4: global_atomic_add_f32 v22, v94, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4487    ; 024b0: s_cmp_lt_u32 7, s68
    dd 0xbfa10018    ; 024b4: s_cbranch_scc0 24
    dd 0xbf068746    ; 024b8: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 024bc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 024c0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 024c4: s_mov_b32 exec_lo, 0xffff
    dd 0x4a2e1e87    ; 024cc: v_add_nc_u32_e32 v23, 7, v15
    dd 0xd72c0017, 0x00002b17    ; 024d0: v_mul_lo_u32 v23, v23, s21
    dd 0x4a2e1917    ; 024d8: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 024dc: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 024e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23880000, 0x00000017    ; 024e4: global_atomic_add_f32 v23, v71, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27880000, 0x00004017    ; 024f0: global_atomic_add_f32 v23, v79, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b880000, 0x00008017    ; 024fc: global_atomic_add_f32 v23, v87, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f880000, 0x0000c017    ; 02508: global_atomic_add_f32 v23, v95, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbfa00000    ; 02514: s_branch 0
    dd 0xbfc10000    ; 02518: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 0251c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 02520: s_endpgm
