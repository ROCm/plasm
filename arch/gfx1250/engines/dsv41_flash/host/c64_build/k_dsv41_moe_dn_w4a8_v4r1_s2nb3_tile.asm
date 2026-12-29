; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Expert down projection, four workgroups a compute unit, three buffers.
; LDS 71680 B, kernarg 176 B, code 5576 B.
bits 64

    db 0x00, 0x18, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xb0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xc0, 0x02, 0x00, 0x00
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
    dd 0xbfc50000    ; 00038: s_wait_xcnt 0x0
    dd 0xbfc70000    ; 0003c: s_wait_kmcnt 0x0
    dd 0x7e060500    ; 00040: v_readfirstlane_b32 s3, v0
    dd 0x85038503    ; 00044: s_lshr_b32 s3, s3, 5
    dd 0xbf88ff83    ; 00048: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3600009f    ; 0004c: v_and_b32_e32 v0, 31, v0
    dd 0xbf06941d    ; 00050: s_cmp_eq_u32 s29, 20
    dd 0xbfa1055a    ; 00054: s_cbranch_scc0 1370
    dd 0xbec800ff, 0x00000140    ; 00058: s_mov_b32 s72, 0x140
    dd 0xbf06481c    ; 00060: s_cmp_eq_u32 s28, s72
    dd 0xbfa10556    ; 00064: s_cbranch_scc0 1366
    dd 0xbf06801b    ; 00068: s_cmp_eq_u32 s27, 0
    dd 0xbfa20002    ; 0006c: s_cbranch_scc1 2
    dd 0xbf06821b    ; 00070: s_cmp_eq_u32 s27, 2
    dd 0xbfa10552    ; 00074: s_cbranch_scc0 1362
    dd 0xbec20014    ; 00078: s_mov_b32 s66, s20
    dd 0xbf10801e    ; 0007c: s_cmp_eq_u64 s[30:31], 0
    dd 0xbfa20005    ; 00080: s_cbranch_scc1 5
    dd 0xf440050f, 0xf8000000    ; 00084: s_load_b32 s20, s[30:31], 0x0 scope:SCOPE_DEV
    dd 0xbfc70000    ; 0008c: s_wait_kmcnt 0x0
    dd 0xbf0a1442    ; 00090: s_cmp_lt_u32 s66, s20
    dd 0xbfa2054a    ; 00094: s_cbranch_scc1 1354
    dd 0xbf06c114    ; 00098: s_cmp_eq_u32 s20, -1
    dd 0xbfa20548    ; 0009c: s_cbranch_scc1 1352
    dd 0xbf068014    ; 000a0: s_cmp_eq_u32 s20, 0
    dd 0xbfa20546    ; 000a4: s_cbranch_scc1 1350
    dd 0x85208915    ; 000a8: s_lshr_b32 s32, s21, 9
    dd 0xbf068020    ; 000ac: s_cmp_eq_u32 s32, 0
    dd 0xbfa20543    ; 000b0: s_cbranch_scc1 1347
    dd 0xbf068a20    ; 000b4: s_cmp_eq_u32 s32, 10
    dd 0xbfa10007    ; 000b8: s_cbranch_scc0 7
    dd 0xbec800ff, 0xcccccccd    ; 000bc: s_mov_b32 s72, 0xcccccccd
    dd 0x969e4802    ; 000c4: s_mul_hi_u32 s30, s2, s72
    dd 0x851e831e    ; 000c8: s_lshr_b32 s30, s30, 3
    dd 0x9648201e    ; 000cc: s_mul_i32 s72, s30, s32
    dd 0x809f4802    ; 000d0: s_sub_co_u32 s31, s2, s72
    dd 0xbfa00007    ; 000d4: s_branch 7
    dd 0xbe9e0080    ; 000d8: s_mov_b32 s30, 0
    dd 0xbe9f0002    ; 000dc: s_mov_b32 s31, s2
    dd 0xbf0a201f    ; 000e0: s_cmp_lt_u32 s31, s32
    dd 0xbfa20003    ; 000e4: s_cbranch_scc1 3
    dd 0x809f201f    ; 000e8: s_sub_co_u32 s31, s31, s32
    dd 0x801e811e    ; 000ec: s_add_co_u32 s30, s30, 1
    dd 0xbfa0fffb    ; 000f0: s_branch 65531
    dd 0xbf0a141e    ; 000f4: s_cmp_lt_u32 s30, s20
    dd 0xbfa10531    ; 000f8: s_cbranch_scc0 1329
    dd 0xbec300ff, 0x000000d0    ; 000fc: s_mov_b32 s67, 0xd0
    dd 0x9649431e    ; 00104: s_mul_i32 s73, s30, s67
    dd 0x96ca431e    ; 00108: s_mul_hi_u32 s74, s30, s67
    dd 0x80644910    ; 0010c: s_add_co_u32 s100, s16, s73
    dd 0x82654a11    ; 00110: s_add_co_ci_u32 s101, s17, s74
    dd 0xf4005232, 0xf8000000    ; 00114: s_load_b128 s[72:75], s[100:101], 0x0
    dd 0xbfc70000    ; 0011c: s_wait_kmcnt 0x0
    dd 0xbea10048    ; 00120: s_mov_b32 s33, s72
    dd 0xbeda0049    ; 00124: s_mov_b32 s90, s73
    dd 0xbede004a    ; 00128: s_mov_b32 s94, s74
    dd 0xbf06805a    ; 0012c: s_cmp_eq_u32 s90, 0
    dd 0xbfa20523    ; 00130: s_cbranch_scc1 1315
    dd 0xbee20081    ; 00134: s_mov_b32 s98, 1
    dd 0xbf06821b    ; 00138: s_cmp_eq_u32 s27, 2
    dd 0xbfa20003    ; 0013c: s_cbranch_scc1 3
    dd 0xf4008c32, 0xf8000090    ; 00140: s_load_b512 s[48:63], s[100:101], 0x90
    dd 0xbfa00002    ; 00148: s_branch 2
    dd 0xf4008c32, 0xf8000010    ; 0014c: s_load_b512 s[48:63], s[100:101], 0x10
    dd 0x8445891f    ; 00154: s_lshl_b32 s69, s31, 9
    dd 0x84488603    ; 00158: s_lshl_b32 s72, s3, 6
    dd 0x80454845    ; 0015c: s_add_co_u32 s69, s69, s72
    dd 0x96481921    ; 00160: s_mul_i32 s72, s33, s25
    dd 0x96c91921    ; 00164: s_mul_hi_u32 s73, s33, s25
    dd 0x964a1c45    ; 00168: s_mul_i32 s74, s69, s28
    dd 0x80484a48    ; 0016c: s_add_co_u32 s72, s72, s74
    dd 0x82498049    ; 00170: s_add_co_ci_u32 s73, s73, 0
    dd 0x800c480c    ; 00174: s_add_co_u32 s12, s12, s72
    dd 0x820d490d    ; 00178: s_add_co_ci_u32 s13, s13, s73
    dd 0x96481a21    ; 0017c: s_mul_i32 s72, s33, s26
    dd 0x96c91a21    ; 00180: s_mul_hi_u32 s73, s33, s26
    dd 0x964a1d45    ; 00184: s_mul_i32 s74, s69, s29
    dd 0x80484a48    ; 00188: s_add_co_u32 s72, s72, s74
    dd 0x82498049    ; 0018c: s_add_co_ci_u32 s73, s73, 0
    dd 0x8026480e    ; 00190: s_add_co_u32 s38, s14, s72
    dd 0x8227490f    ; 00194: s_add_co_ci_u32 s39, s15, s73
    dd 0x8446841c    ; 00198: s_lshl_b32 s70, s28, 4
    dd 0xbea4000c    ; 0019c: s_mov_b32 s36, s12
    dd 0xbea5000d    ; 001a0: s_mov_b32 s37, s13
    dd 0x80284624    ; 001a4: s_add_co_u32 s40, s36, s70
    dd 0x82298025    ; 001a8: s_add_co_ci_u32 s41, s37, 0
    dd 0x802c4628    ; 001ac: s_add_co_u32 s44, s40, s70
    dd 0x822d8029    ; 001b0: s_add_co_ci_u32 s45, s41, 0
    dd 0x8040462c    ; 001b4: s_add_co_u32 s64, s44, s70
    dd 0x8241802d    ; 001b8: s_add_co_ci_u32 s65, s45, 0
    dd 0xbecc0081    ; 001bc: s_mov_b32 s76, 1
    dd 0xbed000ff, 0x00020000    ; 001c0: s_mov_b32 s80, 0x20000
    dd 0xbed100ff, 0x02000000    ; 001c8: s_mov_b32 s81, 0x2000000
    dd 0xbed200ff, 0x00010000    ; 001d0: s_mov_b32 s82, 0x10000
    dd 0xbed300ff, 0x02000000    ; 001d8: s_mov_b32 s83, 0x2000000
    dd 0xbed40081    ; 001e0: s_mov_b32 s84, 1
    dd 0xbed500ff, 0x00000200    ; 001e4: s_mov_b32 s85, 0x200
    dd 0xbed600ff, 0x00010000    ; 001ec: s_mov_b32 s86, 0x10000
    dd 0xbed70080    ; 001f4: s_mov_b32 s87, 0
    dd 0xbec800ff, 0x00000500    ; 001f8: s_mov_b32 s72, 0x500
    dd 0x96594803    ; 00200: s_mul_i32 s89, s3, s72
    dd 0xbec800ff, 0x00003000    ; 00204: s_mov_b32 s72, 0x3000
    dd 0x80594859    ; 0020c: s_add_co_u32 s89, s89, s72
    dd 0xbec800ff, 0x00001800    ; 00210: s_mov_b32 s72, 0x1800
    dd 0x96584803    ; 00218: s_mul_i32 s88, s3, s72
    dd 0xbec800ff, 0x00005800    ; 0021c: s_mov_b32 s72, 0x5800
    dd 0x80584858    ; 00224: s_add_co_u32 s88, s88, s72
    dd 0xbecd0058    ; 00228: s_mov_b32 s77, s88
    dd 0xbece0024    ; 0022c: s_mov_b32 s78, s36
    dd 0xbecf0025    ; 00230: s_mov_b32 s79, s37
    dd 0xbec800ff, 0x80000000    ; 00234: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0023c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00240: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0024c: v_nop
    dd 0xbec800ff, 0x00000800    ; 00250: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00258: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00000800    ; 0025c: s_mov_b32 s72, 0x800
    dd 0x804e4824    ; 00264: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00268: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0026c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00274: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00278: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00284: v_nop
    dd 0xbec800ff, 0x00001000    ; 00288: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00290: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00001000    ; 00294: s_mov_b32 s72, 0x1000
    dd 0x804e4824    ; 0029c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 002a0: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 002a4: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 002ac: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 002b0: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 002bc: v_nop
    dd 0x3602008f    ; 002c0: v_and_b32_e32 v1, 15, v0
    dd 0x32040084    ; 002c4: v_lshrrev_b32_e32 v2, 4, v0
    dd 0x8b048303    ; 002c8: s_and_b32 s4, s3, 3
    dd 0x85058203    ; 002cc: s_lshr_b32 s5, s3, 2
    dd 0x84498204    ; 002d0: s_lshl_b32 s73, s4, 2
    dd 0x32380083    ; 002d4: v_lshrrev_b32_e32 v28, 3, v0
    dd 0x4a383849    ; 002d8: v_add_nc_u32_e32 v28, s73, v28
    dd 0x363c0087    ; 002dc: v_and_b32_e32 v30, 7, v0
    dd 0x303c3c84    ; 002e0: v_lshlrev_b32_e32 v30, 4, v30
    dd 0xbeca00ff, 0x00000090    ; 002e4: s_mov_b32 s74, 0x90
    dd 0xd72c000e, 0x0000951c    ; 002ec: v_mul_lo_u32 v14, v28, s74
    dd 0x4a1c3d0e    ; 002f4: v_add_nc_u32_e32 v14, v14, v30
    dd 0xbecb00ff, 0x00000900    ; 002f8: s_mov_b32 s75, 0x900
    dd 0x964b4b05    ; 00300: s_mul_i32 s75, s5, s75
    dd 0x4a1c1c4b    ; 00304: v_add_nc_u32_e32 v14, s75, v14
    dd 0x84498104    ; 00308: s_lshl_b32 s73, s4, 1
    dd 0x4a1e0449    ; 0030c: v_add_nc_u32_e32 v15, s73, v2
    dd 0x7e3e0284    ; 00310: v_mov_b32_e32 v31, 4
    dd 0x7c921e84    ; 00314: v_cmp_lt_u32_e32 vcc_lo, 4, v15
    dd 0x023e3f0f    ; 00318: v_cndmask_b32_e32 v31, v15, v31, vcc_lo
    dd 0x303e3e82    ; 0031c: v_lshlrev_b32_e32 v31, 2, v31
    dd 0x300e1e86    ; 00320: v_lshlrev_b32_e32 v7, 6, v15
    dd 0x303a0282    ; 00324: v_lshlrev_b32_e32 v29, 2, v1
    dd 0x4a0e3b07    ; 00328: v_add_nc_u32_e32 v7, v7, v29
    dd 0xbea000ff, 0x03010200    ; 0032c: s_mov_b32 s32, 0x3010200
    dd 0xbf06805a    ; 00334: s_cmp_eq_u32 s90, 0
    dd 0xbfa2002b    ; 00338: s_cbranch_scc1 43
    dd 0x8448845e    ; 0033c: s_lshl_b32 s72, s94, 4
    dd 0x96491748    ; 00340: s_mul_i32 s73, s72, s23
    dd 0x96ca1748    ; 00344: s_mul_hi_u32 s74, s72, s23
    dd 0x80064908    ; 00348: s_add_co_u32 s6, s8, s73
    dd 0x82074a09    ; 0034c: s_add_co_ci_u32 s7, s9, s74
    dd 0x96491848    ; 00350: s_mul_i32 s73, s72, s24
    dd 0x96ca1848    ; 00354: s_mul_hi_u32 s74, s72, s24
    dd 0x8000490a    ; 00358: s_add_co_u32 s0, s10, s73
    dd 0x82014a0b    ; 0035c: s_add_co_ci_u32 s1, s11, s74
    dd 0x80c8815a    ; 00360: s_sub_co_u32 s72, s90, 1
    dd 0x7e3a0248    ; 00364: v_mov_b32_e32 v29, s72
    dd 0x7c923848    ; 00368: v_cmp_lt_u32_e32 vcc_lo, s72, v28
    dd 0x023a3b1c    ; 0036c: v_cndmask_b32_e32 v29, v28, v29, vcc_lo
    dd 0x844a8705    ; 00370: s_lshl_b32 s74, s5, 7
    dd 0xd72c000d, 0x00002f1d    ; 00374: v_mul_lo_u32 v13, v29, s23
    dd 0x4a1a3d0d    ; 0037c: v_add_nc_u32_e32 v13, v13, v30
    dd 0x4a1a1a4a    ; 00380: v_add_nc_u32_e32 v13, s74, v13
    dd 0xbf880f9f    ; 00384: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c006, 0x00000010, 0x0000000d    ; 00388: global_load_b128 v[16:19], v13, s[6:7]
    dd 0xee05c006, 0x00000014, 0x0001000d    ; 00394: global_load_b128 v[20:23], v13, s[6:7] offset:256
    dd 0xbf0a8403    ; 003a0: s_cmp_lt_u32 s3, 4
    dd 0xbfa10004    ; 003a4: s_cbranch_scc0 4
    dd 0xee05c006, 0x00000018, 0x0002000d    ; 003a8: global_load_b128 v[24:27], v13, s[6:7] offset:512
    dd 0xbfa0000c    ; 003b4: s_branch 12
    dd 0xbf0a8703    ; 003b8: s_cmp_lt_u32 s3, 7
    dd 0xbfa1000a    ; 003bc: s_cbranch_scc0 10
    dd 0x7e3a0248    ; 003c0: v_mov_b32_e32 v29, s72
    dd 0x7c920248    ; 003c4: v_cmp_lt_u32_e32 vcc_lo, s72, v1
    dd 0x023a3b01    ; 003c8: v_cndmask_b32_e32 v29, v1, v29, vcc_lo
    dd 0xd72c000f, 0x0000311d    ; 003cc: v_mul_lo_u32 v15, v29, s24
    dd 0x4a1e3f0f    ; 003d4: v_add_nc_u32_e32 v15, v15, v31
    dd 0xbf880f9f    ; 003d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee050000, 0x0000000c, 0x0000000f    ; 003dc: global_load_b32 v12, v15, s[0:1]
    dd 0x30060084    ; 003e8: v_lshlrev_b32_e32 v3, 4, v0
    dd 0x30140083    ; 003ec: v_lshlrev_b32_e32 v10, 3, v0
    dd 0xbf880f9f    ; 003f0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c026, 0x00400060, 0x00000003    ; 003f4: global_load_b128 v[96:99], v3, s[38:39] th:TH_LOAD_NT_RT
    dd 0xee05c026, 0x00400064, 0x00020003    ; 00400: global_load_b128 v[100:103], v3, s[38:39] offset:512 th:TH_LOAD_NT_RT
    dd 0xee054026, 0x00400068, 0x0004000a    ; 0040c: global_load_b64 v[104:105], v10, s[38:39] offset:1024 th:TH_LOAD_NT_RT
    dd 0x4a100658    ; 00418: v_add_nc_u32_e32 v8, s88, v3
    dd 0x4a160659    ; 0041c: v_add_nc_u32_e32 v11, s89, v3
    dd 0x30080082    ; 00420: v_lshlrev_b32_e32 v4, 2, v0
    dd 0x4a080859    ; 00424: v_add_nc_u32_e32 v4, s89, v4
    dd 0x300c0282    ; 00428: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbeca00ff, 0x00000090    ; 0042c: s_mov_b32 s74, 0x90
    dd 0xd72c0005, 0x00009501    ; 00434: v_mul_lo_u32 v5, v1, s74
    dd 0x30380484    ; 0043c: v_lshlrev_b32_e32 v28, 4, v2
    dd 0x4a0a3905    ; 00440: v_add_nc_u32_e32 v5, v5, v28
    dd 0x7e800280    ; 00444: v_mov_b32_e32 v64, 0
    dd 0x7e820280    ; 00448: v_mov_b32_e32 v65, 0
    dd 0x7e840280    ; 0044c: v_mov_b32_e32 v66, 0
    dd 0x7e860280    ; 00450: v_mov_b32_e32 v67, 0
    dd 0x7e880280    ; 00454: v_mov_b32_e32 v68, 0
    dd 0x7e8a0280    ; 00458: v_mov_b32_e32 v69, 0
    dd 0x7e8c0280    ; 0045c: v_mov_b32_e32 v70, 0
    dd 0x7e8e0280    ; 00460: v_mov_b32_e32 v71, 0
    dd 0x7e900280    ; 00464: v_mov_b32_e32 v72, 0
    dd 0x7e920280    ; 00468: v_mov_b32_e32 v73, 0
    dd 0x7e940280    ; 0046c: v_mov_b32_e32 v74, 0
    dd 0x7e960280    ; 00470: v_mov_b32_e32 v75, 0
    dd 0x7e980280    ; 00474: v_mov_b32_e32 v76, 0
    dd 0x7e9a0280    ; 00478: v_mov_b32_e32 v77, 0
    dd 0x7e9c0280    ; 0047c: v_mov_b32_e32 v78, 0
    dd 0x7e9e0280    ; 00480: v_mov_b32_e32 v79, 0
    dd 0x7ea00280    ; 00484: v_mov_b32_e32 v80, 0
    dd 0x7ea20280    ; 00488: v_mov_b32_e32 v81, 0
    dd 0x7ea40280    ; 0048c: v_mov_b32_e32 v82, 0
    dd 0x7ea60280    ; 00490: v_mov_b32_e32 v83, 0
    dd 0x7ea80280    ; 00494: v_mov_b32_e32 v84, 0
    dd 0x7eaa0280    ; 00498: v_mov_b32_e32 v85, 0
    dd 0x7eac0280    ; 0049c: v_mov_b32_e32 v86, 0
    dd 0x7eae0280    ; 004a0: v_mov_b32_e32 v87, 0
    dd 0x7eb00280    ; 004a4: v_mov_b32_e32 v88, 0
    dd 0x7eb20280    ; 004a8: v_mov_b32_e32 v89, 0
    dd 0x7eb40280    ; 004ac: v_mov_b32_e32 v90, 0
    dd 0x7eb60280    ; 004b0: v_mov_b32_e32 v91, 0
    dd 0x7eb80280    ; 004b4: v_mov_b32_e32 v92, 0
    dd 0x7eba0280    ; 004b8: v_mov_b32_e32 v93, 0
    dd 0x7ebc0280    ; 004bc: v_mov_b32_e32 v94, 0
    dd 0x7ebe0280    ; 004c0: v_mov_b32_e32 v95, 0
    dd 0xbfc00003    ; 004c4: s_wait_loadcnt 0x3
    dd 0xbf06805a    ; 004c8: s_cmp_eq_u32 s90, 0
    dd 0xbfa20011    ; 004cc: s_cbranch_scc1 17
    dd 0xbf880f9f    ; 004d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000100e    ; 004d4: ds_store_b128 v14, v[16:19]
    dd 0xdb7c1200, 0x0000140e    ; 004dc: ds_store_b128 v14, v[20:23] offset:4608
    dd 0xbf0a8403    ; 004e4: s_cmp_lt_u32 s3, 4
    dd 0xbfa10003    ; 004e8: s_cbranch_scc0 3
    dd 0xdb7c2400, 0x0000180e    ; 004ec: ds_store_b128 v14, v[24:27] offset:9216
    dd 0xbfa00007    ; 004f4: s_branch 7
    dd 0xbf0a8703    ; 004f8: s_cmp_lt_u32 s3, 7
    dd 0xbfa10005    ; 004fc: s_cbranch_scc0 5
    dd 0xd644000c, 0x0082190c    ; 00500: v_perm_b32 v12, v12, v12, s32
    dd 0xbf880f9f    ; 00508: s_wait_alu depctr_va_vdst(0)
    dd 0xd8342d00, 0x00000c07    ; 0050c: ds_store_b32 v7, v12 offset:11520
    dd 0xbfc60000    ; 00514: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00518: s_barrier_signal -1
    dd 0xbf94ffff    ; 0051c: s_barrier_wait 0xffff
    dd 0xbfc00000    ; 00520: s_wait_loadcnt 0x0
    dd 0x4a141459    ; 00524: v_add_nc_u32_e32 v10, s89, v10
    dd 0xd6440060, 0x0082c160    ; 00528: v_perm_b32 v96, v96, v96, s32
    dd 0xd6440061, 0x0082c361    ; 00530: v_perm_b32 v97, v97, v97, s32
    dd 0xd6440062, 0x0082c562    ; 00538: v_perm_b32 v98, v98, v98, s32
    dd 0xd6440063, 0x0082c763    ; 00540: v_perm_b32 v99, v99, v99, s32
    dd 0xd6440064, 0x0082c964    ; 00548: v_perm_b32 v100, v100, v100, s32
    dd 0xd6440065, 0x0082cb65    ; 00550: v_perm_b32 v101, v101, v101, s32
    dd 0xd6440066, 0x0082cd66    ; 00558: v_perm_b32 v102, v102, v102, s32
    dd 0xd6440067, 0x0082cf67    ; 00560: v_perm_b32 v103, v103, v103, s32
    dd 0xd6440068, 0x0082d168    ; 00568: v_perm_b32 v104, v104, v104, s32
    dd 0xd6440069, 0x0082d369    ; 00570: v_perm_b32 v105, v105, v105, s32
    dd 0xbf880f9f    ; 00578: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x0000600b    ; 0057c: ds_store_b128 v11, v[96:99]
    dd 0xdb7c0200, 0x0000640b    ; 00584: ds_store_b128 v11, v[100:103] offset:512
    dd 0xd9340400, 0x0000680a    ; 0058c: ds_store_b64 v10, v[104:105] offset:1024
    dd 0xbfcb0002    ; 00594: s_wait_tensorcnt 0x2
    dd 0xbfc60000    ; 00598: s_wait_dscnt 0x0
    dd 0xdbfc0000, 0x10000005    ; 0059c: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 005a4: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 005ac: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 005b4: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 005bc: ds_load_b32 v7, v6 offset:11520
    dd 0xdbfc0000, 0x20000008    ; 005c4: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 005cc: ds_load_b128 v[36:39], v8 offset:512
    dd 0xd8d80000, 0x60000004    ; 005d4: ds_load_b32 v96, v4
    dd 0xbfc60000    ; 005dc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 005e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x30000005    ; 005e4: ds_load_b128 v[48:51], v5 offset:2304
    dd 0xdbfc0940, 0x34000005    ; 005ec: ds_load_b128 v[52:55], v5 offset:2368
    dd 0xdbfc0920, 0x38000005    ; 005f4: ds_load_b128 v[56:59], v5 offset:2336
    dd 0xdbfc0960, 0x3c000005    ; 005fc: ds_load_b128 v[60:63], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 00604: ds_load_b32 v9, v6 offset:11584
    dd 0xdbfc0400, 0x28000008    ; 0060c: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00614: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c107, 0xcc334040, 0x05024110    ; 0061c: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 0062c: v_nop
    dd 0x7e000000    ; 00630: v_nop
    dd 0x7e000000    ; 00634: v_nop
    dd 0x7e000000    ; 00638: v_nop
    dd 0xbfc60000    ; 0063c: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00640: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00001800    ; 00644: s_mov_b32 s72, 0x1800
    dd 0x804e4824    ; 0064c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00650: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00654: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0065c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00660: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0066c: v_nop
    dd 0xbf880f9f    ; 00670: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 00674: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 0067c: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 00684: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 0068c: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 00694: ds_load_b32 v7, v6 offset:11648
    dd 0xd8d80080, 0x61000004    ; 0069c: ds_load_b32 v97, v4 offset:128
    dd 0xcc350000, 0x0a02c109, 0xcc334040, 0x05025130    ; 006a4: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[48:63], v[40:47], v[64:71], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 006b4: v_nop
    dd 0x7e000000    ; 006b8: v_nop
    dd 0x7e000000    ; 006bc: v_nop
    dd 0x7e000000    ; 006c0: v_nop
    dd 0xbfcb0002    ; 006c4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 006c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 006cc: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 006d4: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 006dc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 006e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x30000005    ; 006e4: ds_load_b128 v[48:51], v5 offset:6912
    dd 0xdbfc1b40, 0x34000005    ; 006ec: ds_load_b128 v[52:55], v5 offset:6976
    dd 0xdbfc1b20, 0x38000005    ; 006f4: ds_load_b128 v[56:59], v5 offset:6944
    dd 0xdbfc1b60, 0x3c000005    ; 006fc: ds_load_b128 v[60:63], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 00704: ds_load_b32 v9, v6 offset:11712
    dd 0xdbfc0c00, 0x28000008    ; 0070c: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 00714: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c307, 0xcc334040, 0x05024110    ; 0071c: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 0072c: v_nop
    dd 0x7e000000    ; 00730: v_nop
    dd 0x7e000000    ; 00734: v_nop
    dd 0x7e000000    ; 00738: v_nop
    dd 0xbfc60000    ; 0073c: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00000800    ; 00740: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00748: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00002000    ; 0074c: s_mov_b32 s72, 0x2000
    dd 0x804e4824    ; 00754: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00758: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 0075c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00764: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00768: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00774: v_nop
    dd 0xbf880f9f    ; 00778: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 0077c: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 00784: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 0078c: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 00794: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 0079c: ds_load_b32 v7, v6 offset:11776
    dd 0xd8d80100, 0x60000004    ; 007a4: ds_load_b32 v96, v4 offset:256
    dd 0xcc350000, 0x0a02c309, 0xcc334040, 0x05025130    ; 007ac: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[48:63], v[40:47], v[64:71], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 007bc: v_nop
    dd 0x7e000000    ; 007c0: v_nop
    dd 0x7e000000    ; 007c4: v_nop
    dd 0x7e000000    ; 007c8: v_nop
    dd 0xbfcb0002    ; 007cc: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 007d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 007d4: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 007dc: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 007e4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 007e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x30000005    ; 007ec: ds_load_b128 v[48:51], v5
    dd 0xdbfc0040, 0x34000005    ; 007f4: ds_load_b128 v[52:55], v5 offset:64
    dd 0xdbfc0020, 0x38000005    ; 007fc: ds_load_b128 v[56:59], v5 offset:32
    dd 0xdbfc0060, 0x3c000005    ; 00804: ds_load_b128 v[60:63], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 0080c: ds_load_b32 v9, v6 offset:11520
    dd 0xdbfc1400, 0x28000008    ; 00814: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 0081c: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c107, 0xcc334040, 0x05024110    ; 00824: v_wmma_scale_f32_16x16x128_f8f6f4 v[64:71], v[16:31], v[32:39], v[64:71], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00834: v_nop
    dd 0x7e000000    ; 00838: v_nop
    dd 0x7e000000    ; 0083c: v_nop
    dd 0x7e000000    ; 00840: v_nop
    dd 0xbfc60000    ; 00844: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00001000    ; 00848: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00850: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00002800    ; 00854: s_mov_b32 s72, 0x2800
    dd 0x804e4824    ; 0085c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00860: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00864: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0086c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00870: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0087c: v_nop
    dd 0xbf880f9f    ; 00880: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 00884: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 0088c: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 00894: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 0089c: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 008a4: ds_load_b32 v7, v6 offset:11584
    dd 0xd8d80180, 0x61000004    ; 008ac: ds_load_b32 v97, v4 offset:384
    dd 0xcc350000, 0x0a02c109, 0xcc334048, 0x05225130    ; 008b4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 008c4: v_nop
    dd 0x7e000000    ; 008c8: v_nop
    dd 0x7e000000    ; 008cc: v_nop
    dd 0x7e000000    ; 008d0: v_nop
    dd 0xbfcb0002    ; 008d4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 008d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 008dc: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 008e4: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 008ec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 008f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x30000005    ; 008f4: ds_load_b128 v[48:51], v5 offset:4608
    dd 0xdbfc1240, 0x34000005    ; 008fc: ds_load_b128 v[52:55], v5 offset:4672
    dd 0xdbfc1220, 0x38000005    ; 00904: ds_load_b128 v[56:59], v5 offset:4640
    dd 0xdbfc1260, 0x3c000005    ; 0090c: ds_load_b128 v[60:63], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 00914: ds_load_b32 v9, v6 offset:11648
    dd 0xdbfc0400, 0x28000008    ; 0091c: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00924: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c307, 0xcc334048, 0x05224110    ; 0092c: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:39], v[72:79], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 0093c: v_nop
    dd 0x7e000000    ; 00940: v_nop
    dd 0x7e000000    ; 00944: v_nop
    dd 0x7e000000    ; 00948: v_nop
    dd 0xbfc60000    ; 0094c: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00950: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00003000    ; 00954: s_mov_b32 s72, 0x3000
    dd 0x804e4824    ; 0095c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00960: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00964: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 0096c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00970: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 0097c: v_nop
    dd 0xbf880f9f    ; 00980: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 00984: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 0098c: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 00994: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 0099c: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 009a4: ds_load_b32 v7, v6 offset:11712
    dd 0xd8d80200, 0x60000004    ; 009ac: ds_load_b32 v96, v4 offset:512
    dd 0xcc350000, 0x0a02c309, 0xcc334048, 0x05225130    ; 009b4: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 009c4: v_nop
    dd 0x7e000000    ; 009c8: v_nop
    dd 0x7e000000    ; 009cc: v_nop
    dd 0x7e000000    ; 009d0: v_nop
    dd 0xbfcb0002    ; 009d4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 009d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 009dc: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 009e4: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 009ec: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 009f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x30000005    ; 009f4: ds_load_b128 v[48:51], v5 offset:9216
    dd 0xdbfc2440, 0x34000005    ; 009fc: ds_load_b128 v[52:55], v5 offset:9280
    dd 0xdbfc2420, 0x38000005    ; 00a04: ds_load_b128 v[56:59], v5 offset:9248
    dd 0xdbfc2460, 0x3c000005    ; 00a0c: ds_load_b128 v[60:63], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 00a14: ds_load_b32 v9, v6 offset:11776
    dd 0xdbfc0c00, 0x28000008    ; 00a1c: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 00a24: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c107, 0xcc334048, 0x05224110    ; 00a2c: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[16:31], v[32:39], v[72:79], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00a3c: v_nop
    dd 0x7e000000    ; 00a40: v_nop
    dd 0x7e000000    ; 00a44: v_nop
    dd 0x7e000000    ; 00a48: v_nop
    dd 0xbfc60000    ; 00a4c: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00000800    ; 00a50: s_mov_b32 s72, 0x800
    dd 0x804d4858    ; 00a58: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00003800    ; 00a5c: s_mov_b32 s72, 0x3800
    dd 0x804e4824    ; 00a64: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00a68: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00a6c: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00a74: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00a78: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00a84: v_nop
    dd 0xbf880f9f    ; 00a88: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x10000005    ; 00a8c: ds_load_b128 v[16:19], v5
    dd 0xdbfc0040, 0x14000005    ; 00a94: ds_load_b128 v[20:23], v5 offset:64
    dd 0xdbfc0020, 0x18000005    ; 00a9c: ds_load_b128 v[24:27], v5 offset:32
    dd 0xdbfc0060, 0x1c000005    ; 00aa4: ds_load_b128 v[28:31], v5 offset:96
    dd 0xd8d82d00, 0x07000006    ; 00aac: ds_load_b32 v7, v6 offset:11520
    dd 0xd8d80280, 0x61000004    ; 00ab4: ds_load_b32 v97, v4 offset:640
    dd 0xcc350000, 0x0a02c109, 0xcc334048, 0x05225130    ; 00abc: v_wmma_scale_f32_16x16x128_f8f6f4 v[72:79], v[48:63], v[40:47], v[72:79], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00acc: v_nop
    dd 0x7e000000    ; 00ad0: v_nop
    dd 0x7e000000    ; 00ad4: v_nop
    dd 0x7e000000    ; 00ad8: v_nop
    dd 0xbfcb0002    ; 00adc: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00ae0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 00ae4: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00aec: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 00af4: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00af8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x30000005    ; 00afc: ds_load_b128 v[48:51], v5 offset:2304
    dd 0xdbfc0940, 0x34000005    ; 00b04: ds_load_b128 v[52:55], v5 offset:2368
    dd 0xdbfc0920, 0x38000005    ; 00b0c: ds_load_b128 v[56:59], v5 offset:2336
    dd 0xdbfc0960, 0x3c000005    ; 00b14: ds_load_b128 v[60:63], v5 offset:2400
    dd 0xd8d82d40, 0x09000006    ; 00b1c: ds_load_b32 v9, v6 offset:11584
    dd 0xdbfc1400, 0x28000008    ; 00b24: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00b2c: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c307, 0xcc334050, 0x05424110    ; 00b34: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00b44: v_nop
    dd 0x7e000000    ; 00b48: v_nop
    dd 0x7e000000    ; 00b4c: v_nop
    dd 0x7e000000    ; 00b50: v_nop
    dd 0xbfc60000    ; 00b54: s_wait_dscnt 0x0
    dd 0xbec800ff, 0x00001000    ; 00b58: s_mov_b32 s72, 0x1000
    dd 0x804d4858    ; 00b60: s_add_co_u32 s77, s88, s72
    dd 0xbec800ff, 0x00004000    ; 00b64: s_mov_b32 s72, 0x4000
    dd 0x804e4824    ; 00b6c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00b70: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00b74: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00b7c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00b80: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00b8c: v_nop
    dd 0xbf880f9f    ; 00b90: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x10000005    ; 00b94: ds_load_b128 v[16:19], v5 offset:4608
    dd 0xdbfc1240, 0x14000005    ; 00b9c: ds_load_b128 v[20:23], v5 offset:4672
    dd 0xdbfc1220, 0x18000005    ; 00ba4: ds_load_b128 v[24:27], v5 offset:4640
    dd 0xdbfc1260, 0x1c000005    ; 00bac: ds_load_b128 v[28:31], v5 offset:4704
    dd 0xd8d82d80, 0x07000006    ; 00bb4: ds_load_b32 v7, v6 offset:11648
    dd 0xd8d80300, 0x60000004    ; 00bbc: ds_load_b32 v96, v4 offset:768
    dd 0xcc350000, 0x0a02c309, 0xcc334050, 0x05425130    ; 00bc4: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[48:63], v[40:47], v[80:87], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00bd4: v_nop
    dd 0x7e000000    ; 00bd8: v_nop
    dd 0x7e000000    ; 00bdc: v_nop
    dd 0x7e000000    ; 00be0: v_nop
    dd 0xbfcb0002    ; 00be4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00be8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00bec: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 00bf4: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00bfc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00c00: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x30000005    ; 00c04: ds_load_b128 v[48:51], v5 offset:6912
    dd 0xdbfc1b40, 0x34000005    ; 00c0c: ds_load_b128 v[52:55], v5 offset:6976
    dd 0xdbfc1b20, 0x38000005    ; 00c14: ds_load_b128 v[56:59], v5 offset:6944
    dd 0xdbfc1b60, 0x3c000005    ; 00c1c: ds_load_b128 v[60:63], v5 offset:7008
    dd 0xd8d82dc0, 0x09000006    ; 00c24: ds_load_b32 v9, v6 offset:11712
    dd 0xdbfc0400, 0x28000008    ; 00c2c: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00c34: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c107, 0xcc334050, 0x05424110    ; 00c3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00c4c: v_nop
    dd 0x7e000000    ; 00c50: v_nop
    dd 0x7e000000    ; 00c54: v_nop
    dd 0x7e000000    ; 00c58: v_nop
    dd 0xbfc60000    ; 00c5c: s_wait_dscnt 0x0
    dd 0xbecd0058    ; 00c60: s_mov_b32 s77, s88
    dd 0xbec800ff, 0x00004800    ; 00c64: s_mov_b32 s72, 0x4800
    dd 0x804e4824    ; 00c6c: s_add_co_u32 s78, s36, s72
    dd 0x824f8025    ; 00c70: s_add_co_ci_u32 s79, s37, 0
    dd 0xbec800ff, 0x80000000    ; 00c74: s_mov_b32 s72, 0x80000000
    dd 0x8c4f484f    ; 00c7c: s_or_b32 s79, s79, s72
    dd 0xd0710001, 0x7c100000, 0x7c7c504c    ; 00c80: tensor_load_to_lds s[76:79], s[80:87] th:TH_LOAD_NT
    dd 0x7e000000    ; 00c8c: v_nop
    dd 0xbf880f9f    ; 00c90: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x10000005    ; 00c94: ds_load_b128 v[16:19], v5 offset:9216
    dd 0xdbfc2440, 0x14000005    ; 00c9c: ds_load_b128 v[20:23], v5 offset:9280
    dd 0xdbfc2420, 0x18000005    ; 00ca4: ds_load_b128 v[24:27], v5 offset:9248
    dd 0xdbfc2460, 0x1c000005    ; 00cac: ds_load_b128 v[28:31], v5 offset:9312
    dd 0xd8d82e00, 0x07000006    ; 00cb4: ds_load_b32 v7, v6 offset:11776
    dd 0xd8d80380, 0x61000004    ; 00cbc: ds_load_b32 v97, v4 offset:896
    dd 0xcc350000, 0x0a02c109, 0xcc334050, 0x05425130    ; 00cc4: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[48:63], v[40:47], v[80:87], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00cd4: v_nop
    dd 0x7e000000    ; 00cd8: v_nop
    dd 0x7e000000    ; 00cdc: v_nop
    dd 0x7e000000    ; 00ce0: v_nop
    dd 0xbfcb0002    ; 00ce4: s_wait_tensorcnt 0x2
    dd 0xbf880f9f    ; 00ce8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0800, 0x20000008    ; 00cec: ds_load_b128 v[32:35], v8 offset:2048
    dd 0xdbfc0a00, 0x24000008    ; 00cf4: ds_load_b128 v[36:39], v8 offset:2560
    dd 0xbfc60000    ; 00cfc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00d00: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x30000005    ; 00d04: ds_load_b128 v[48:51], v5
    dd 0xdbfc0040, 0x34000005    ; 00d0c: ds_load_b128 v[52:55], v5 offset:64
    dd 0xdbfc0020, 0x38000005    ; 00d14: ds_load_b128 v[56:59], v5 offset:32
    dd 0xdbfc0060, 0x3c000005    ; 00d1c: ds_load_b128 v[60:63], v5 offset:96
    dd 0xd8d82d00, 0x09000006    ; 00d24: ds_load_b32 v9, v6 offset:11520
    dd 0xdbfc0c00, 0x28000008    ; 00d2c: ds_load_b128 v[40:43], v8 offset:3072
    dd 0xdbfc0e00, 0x2c000008    ; 00d34: ds_load_b128 v[44:47], v8 offset:3584
    dd 0xcc350000, 0x0202c307, 0xcc334050, 0x05424110    ; 00d3c: v_wmma_scale_f32_16x16x128_f8f6f4 v[80:87], v[16:31], v[32:39], v[80:87], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00d4c: v_nop
    dd 0x7e000000    ; 00d50: v_nop
    dd 0x7e000000    ; 00d54: v_nop
    dd 0x7e000000    ; 00d58: v_nop
    dd 0xbfc60000    ; 00d5c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00d60: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0900, 0x10000005    ; 00d64: ds_load_b128 v[16:19], v5 offset:2304
    dd 0xdbfc0940, 0x14000005    ; 00d6c: ds_load_b128 v[20:23], v5 offset:2368
    dd 0xdbfc0920, 0x18000005    ; 00d74: ds_load_b128 v[24:27], v5 offset:2336
    dd 0xdbfc0960, 0x1c000005    ; 00d7c: ds_load_b128 v[28:31], v5 offset:2400
    dd 0xd8d82d40, 0x07000006    ; 00d84: ds_load_b32 v7, v6 offset:11584
    dd 0xd8d80400, 0x60000004    ; 00d8c: ds_load_b32 v96, v4 offset:1024
    dd 0xcc350000, 0x0a02c309, 0xcc334058, 0x05625130    ; 00d94: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00da4: v_nop
    dd 0x7e000000    ; 00da8: v_nop
    dd 0x7e000000    ; 00dac: v_nop
    dd 0x7e000000    ; 00db0: v_nop
    dd 0xbfcb0001    ; 00db4: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 00db8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1000, 0x20000008    ; 00dbc: ds_load_b128 v[32:35], v8 offset:4096
    dd 0xdbfc1200, 0x24000008    ; 00dc4: ds_load_b128 v[36:39], v8 offset:4608
    dd 0xbfc60000    ; 00dcc: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00dd0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1200, 0x30000005    ; 00dd4: ds_load_b128 v[48:51], v5 offset:4608
    dd 0xdbfc1240, 0x34000005    ; 00ddc: ds_load_b128 v[52:55], v5 offset:4672
    dd 0xdbfc1220, 0x38000005    ; 00de4: ds_load_b128 v[56:59], v5 offset:4640
    dd 0xdbfc1260, 0x3c000005    ; 00dec: ds_load_b128 v[60:63], v5 offset:4704
    dd 0xd8d82d80, 0x09000006    ; 00df4: ds_load_b32 v9, v6 offset:11648
    dd 0xdbfc1400, 0x28000008    ; 00dfc: ds_load_b128 v[40:43], v8 offset:5120
    dd 0xdbfc1600, 0x2c000008    ; 00e04: ds_load_b128 v[44:47], v8 offset:5632
    dd 0xcc350000, 0x0202c107, 0xcc334058, 0x05624110    ; 00e0c: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:39], v[88:95], v7, v96 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00e1c: v_nop
    dd 0x7e000000    ; 00e20: v_nop
    dd 0x7e000000    ; 00e24: v_nop
    dd 0x7e000000    ; 00e28: v_nop
    dd 0xbfc60000    ; 00e2c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00e30: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc1b00, 0x10000005    ; 00e34: ds_load_b128 v[16:19], v5 offset:6912
    dd 0xdbfc1b40, 0x14000005    ; 00e3c: ds_load_b128 v[20:23], v5 offset:6976
    dd 0xdbfc1b20, 0x18000005    ; 00e44: ds_load_b128 v[24:27], v5 offset:6944
    dd 0xdbfc1b60, 0x1c000005    ; 00e4c: ds_load_b128 v[28:31], v5 offset:7008
    dd 0xd8d82dc0, 0x07000006    ; 00e54: ds_load_b32 v7, v6 offset:11712
    dd 0xd8d80480, 0x61000004    ; 00e5c: ds_load_b32 v97, v4 offset:1152
    dd 0xcc350000, 0x0a02c109, 0xcc334058, 0x05625130    ; 00e64: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v96 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00e74: v_nop
    dd 0x7e000000    ; 00e78: v_nop
    dd 0x7e000000    ; 00e7c: v_nop
    dd 0x7e000000    ; 00e80: v_nop
    dd 0xbfcb0000    ; 00e84: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 00e88: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc0000, 0x20000008    ; 00e8c: ds_load_b128 v[32:35], v8
    dd 0xdbfc0200, 0x24000008    ; 00e94: ds_load_b128 v[36:39], v8 offset:512
    dd 0xbfc60000    ; 00e9c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 00ea0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x30000005    ; 00ea4: ds_load_b128 v[48:51], v5 offset:9216
    dd 0xdbfc2440, 0x34000005    ; 00eac: ds_load_b128 v[52:55], v5 offset:9280
    dd 0xdbfc2420, 0x38000005    ; 00eb4: ds_load_b128 v[56:59], v5 offset:9248
    dd 0xdbfc2460, 0x3c000005    ; 00ebc: ds_load_b128 v[60:63], v5 offset:9312
    dd 0xd8d82e00, 0x09000006    ; 00ec4: ds_load_b32 v9, v6 offset:11776
    dd 0xdbfc0400, 0x28000008    ; 00ecc: ds_load_b128 v[40:43], v8 offset:1024
    dd 0xdbfc0600, 0x2c000008    ; 00ed4: ds_load_b128 v[44:47], v8 offset:1536
    dd 0xcc350000, 0x0202c307, 0xcc334058, 0x05624110    ; 00edc: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[16:31], v[32:39], v[88:95], v7, v97 matrix_b_fmt:MATRIX_FMT_FP4
    dd 0x7e000000    ; 00eec: v_nop
    dd 0x7e000000    ; 00ef0: v_nop
    dd 0x7e000000    ; 00ef4: v_nop
    dd 0x7e000000    ; 00ef8: v_nop
    dd 0xbfc60000    ; 00efc: s_wait_dscnt 0x0
    dd 0xcc350000, 0x0a02c309, 0xcc334058, 0x05625130    ; 00f00: v_wmma_scale_f32_16x16x128_f8f6f4 v[88:95], v[48:63], v[40:47], v[88:95], v9, v97 matrix_b_fmt:MATRIX_FMT_FP4 matrix_b_scale:MATRIX_SCALE_ROW1
    dd 0x7e000000    ; 00f10: v_nop
    dd 0x7e000000    ; 00f14: v_nop
    dd 0x7e000000    ; 00f18: v_nop
    dd 0x7e000000    ; 00f1c: v_nop
    dd 0xbfcb0000    ; 00f20: s_wait_tensorcnt 0x0
    dd 0xbfc70000    ; 00f24: s_wait_kmcnt 0x0
    dd 0x4a180245    ; 00f28: v_add_nc_u32_e32 v12, s69, v1
    dd 0xbf0a885a    ; 00f2c: s_cmp_lt_u32 s90, 8
    dd 0x9844885a    ; 00f30: s_cselect_b32 s68, s90, 8
    dd 0x80c6885a    ; 00f34: s_sub_co_u32 s70, s90, 8
    dd 0xbf0a885a    ; 00f38: s_cmp_lt_u32 s90, 8
    dd 0x98464680    ; 00f3c: s_cselect_b32 s70, 0, s70
    dd 0x7c940480    ; 00f40: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf06821b    ; 00f44: s_cmp_eq_u32 s27, 2
    dd 0xbfa200ce    ; 00f48: s_cbranch_scc1 206
    dd 0xbf068046    ; 00f4c: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 00f50: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 00f54: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0230    ; 00f5c: v_mov_b32_e32 v15, s48
    dd 0x021e1e38    ; 00f60: v_cndmask_b32_e32 v15, s56, v15, vcc_lo
    dd 0xd72c0010, 0x00002b0f    ; 00f64: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 00f6c: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 00f70: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 00f74: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x20000000, 0x00000010    ; 00f78: global_store_b32 v16, v64, s[18:19]
    dd 0xee068012, 0x24000000, 0x00004010    ; 00f84: global_store_b32 v16, v72, s[18:19] offset:64
    dd 0xee068012, 0x28000000, 0x00008010    ; 00f90: global_store_b32 v16, v80, s[18:19] offset:128
    dd 0xee068012, 0x2c000000, 0x0000c010    ; 00f9c: global_store_b32 v16, v88, s[18:19] offset:192
    dd 0xbf0a4481    ; 00fa8: s_cmp_lt_u32 1, s68
    dd 0xbfa10183    ; 00fac: s_cbranch_scc0 387
    dd 0xbf068146    ; 00fb0: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 00fb4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 00fb8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 00fbc: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0231    ; 00fc4: v_mov_b32_e32 v15, s49
    dd 0x021e1e39    ; 00fc8: v_cndmask_b32_e32 v15, s57, v15, vcc_lo
    dd 0xd72c0011, 0x00002b0f    ; 00fcc: v_mul_lo_u32 v17, v15, s21
    dd 0x4a221911    ; 00fd4: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 00fd8: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 00fdc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x20800000, 0x00000011    ; 00fe0: global_store_b32 v17, v65, s[18:19]
    dd 0xee068012, 0x24800000, 0x00004011    ; 00fec: global_store_b32 v17, v73, s[18:19] offset:64
    dd 0xee068012, 0x28800000, 0x00008011    ; 00ff8: global_store_b32 v17, v81, s[18:19] offset:128
    dd 0xee068012, 0x2c800000, 0x0000c011    ; 01004: global_store_b32 v17, v89, s[18:19] offset:192
    dd 0xbf0a4482    ; 01010: s_cmp_lt_u32 2, s68
    dd 0xbfa10169    ; 01014: s_cbranch_scc0 361
    dd 0xbf068246    ; 01018: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 0101c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01020: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01024: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0232    ; 0102c: v_mov_b32_e32 v15, s50
    dd 0x021e1e3a    ; 01030: v_cndmask_b32_e32 v15, s58, v15, vcc_lo
    dd 0xd72c0012, 0x00002b0f    ; 01034: v_mul_lo_u32 v18, v15, s21
    dd 0x4a241912    ; 0103c: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 01040: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 01044: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x21000000, 0x00000012    ; 01048: global_store_b32 v18, v66, s[18:19]
    dd 0xee068012, 0x25000000, 0x00004012    ; 01054: global_store_b32 v18, v74, s[18:19] offset:64
    dd 0xee068012, 0x29000000, 0x00008012    ; 01060: global_store_b32 v18, v82, s[18:19] offset:128
    dd 0xee068012, 0x2d000000, 0x0000c012    ; 0106c: global_store_b32 v18, v90, s[18:19] offset:192
    dd 0xbf0a4483    ; 01078: s_cmp_lt_u32 3, s68
    dd 0xbfa1014f    ; 0107c: s_cbranch_scc0 335
    dd 0xbf068346    ; 01080: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 01084: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01088: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0108c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0233    ; 01094: v_mov_b32_e32 v15, s51
    dd 0x021e1e3b    ; 01098: v_cndmask_b32_e32 v15, s59, v15, vcc_lo
    dd 0xd72c0013, 0x00002b0f    ; 0109c: v_mul_lo_u32 v19, v15, s21
    dd 0x4a261913    ; 010a4: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 010a8: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 010ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x21800000, 0x00000013    ; 010b0: global_store_b32 v19, v67, s[18:19]
    dd 0xee068012, 0x25800000, 0x00004013    ; 010bc: global_store_b32 v19, v75, s[18:19] offset:64
    dd 0xee068012, 0x29800000, 0x00008013    ; 010c8: global_store_b32 v19, v83, s[18:19] offset:128
    dd 0xee068012, 0x2d800000, 0x0000c013    ; 010d4: global_store_b32 v19, v91, s[18:19] offset:192
    dd 0xbf0a4484    ; 010e0: s_cmp_lt_u32 4, s68
    dd 0xbfa10135    ; 010e4: s_cbranch_scc0 309
    dd 0xbf068446    ; 010e8: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 010ec: s_cbranch_scc0 3
    dd 0xbfc50000    ; 010f0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 010f4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0234    ; 010fc: v_mov_b32_e32 v15, s52
    dd 0x021e1e3c    ; 01100: v_cndmask_b32_e32 v15, s60, v15, vcc_lo
    dd 0xd72c0014, 0x00002b0f    ; 01104: v_mul_lo_u32 v20, v15, s21
    dd 0x4a281914    ; 0110c: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 01110: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 01114: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x22000000, 0x00000014    ; 01118: global_store_b32 v20, v68, s[18:19]
    dd 0xee068012, 0x26000000, 0x00004014    ; 01124: global_store_b32 v20, v76, s[18:19] offset:64
    dd 0xee068012, 0x2a000000, 0x00008014    ; 01130: global_store_b32 v20, v84, s[18:19] offset:128
    dd 0xee068012, 0x2e000000, 0x0000c014    ; 0113c: global_store_b32 v20, v92, s[18:19] offset:192
    dd 0xbf0a4485    ; 01148: s_cmp_lt_u32 5, s68
    dd 0xbfa1011b    ; 0114c: s_cbranch_scc0 283
    dd 0xbf068546    ; 01150: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 01154: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01158: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0115c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0235    ; 01164: v_mov_b32_e32 v15, s53
    dd 0x021e1e3d    ; 01168: v_cndmask_b32_e32 v15, s61, v15, vcc_lo
    dd 0xd72c0015, 0x00002b0f    ; 0116c: v_mul_lo_u32 v21, v15, s21
    dd 0x4a2a1915    ; 01174: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 01178: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 0117c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x22800000, 0x00000015    ; 01180: global_store_b32 v21, v69, s[18:19]
    dd 0xee068012, 0x26800000, 0x00004015    ; 0118c: global_store_b32 v21, v77, s[18:19] offset:64
    dd 0xee068012, 0x2a800000, 0x00008015    ; 01198: global_store_b32 v21, v85, s[18:19] offset:128
    dd 0xee068012, 0x2e800000, 0x0000c015    ; 011a4: global_store_b32 v21, v93, s[18:19] offset:192
    dd 0xbf0a4486    ; 011b0: s_cmp_lt_u32 6, s68
    dd 0xbfa10101    ; 011b4: s_cbranch_scc0 257
    dd 0xbf068646    ; 011b8: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 011bc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 011c0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 011c4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0236    ; 011cc: v_mov_b32_e32 v15, s54
    dd 0x021e1e3e    ; 011d0: v_cndmask_b32_e32 v15, s62, v15, vcc_lo
    dd 0xd72c0016, 0x00002b0f    ; 011d4: v_mul_lo_u32 v22, v15, s21
    dd 0x4a2c1916    ; 011dc: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 011e0: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 011e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x23000000, 0x00000016    ; 011e8: global_store_b32 v22, v70, s[18:19]
    dd 0xee068012, 0x27000000, 0x00004016    ; 011f4: global_store_b32 v22, v78, s[18:19] offset:64
    dd 0xee068012, 0x2b000000, 0x00008016    ; 01200: global_store_b32 v22, v86, s[18:19] offset:128
    dd 0xee068012, 0x2f000000, 0x0000c016    ; 0120c: global_store_b32 v22, v94, s[18:19] offset:192
    dd 0xbf0a4487    ; 01218: s_cmp_lt_u32 7, s68
    dd 0xbfa100e7    ; 0121c: s_cbranch_scc0 231
    dd 0xbf068746    ; 01220: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 01224: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01228: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0122c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0237    ; 01234: v_mov_b32_e32 v15, s55
    dd 0x021e1e3f    ; 01238: v_cndmask_b32_e32 v15, s63, v15, vcc_lo
    dd 0xd72c0017, 0x00002b0f    ; 0123c: v_mul_lo_u32 v23, v15, s21
    dd 0x4a2e1917    ; 01244: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 01248: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 0124c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068012, 0x23800000, 0x00000017    ; 01250: global_store_b32 v23, v71, s[18:19]
    dd 0xee068012, 0x27800000, 0x00004017    ; 0125c: global_store_b32 v23, v79, s[18:19] offset:64
    dd 0xee068012, 0x2b800000, 0x00008017    ; 01268: global_store_b32 v23, v87, s[18:19] offset:128
    dd 0xee068012, 0x2f800000, 0x0000c017    ; 01274: global_store_b32 v23, v95, s[18:19] offset:192
    dd 0xbfa000ce    ; 01280: s_branch 206
    dd 0xbf068046    ; 01284: s_cmp_eq_u32 s70, 0
    dd 0xbfa10002    ; 01288: s_cbranch_scc0 2
    dd 0xbefe00ff, 0x0000ffff    ; 0128c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0230    ; 01294: v_mov_b32_e32 v15, s48
    dd 0x021e1e38    ; 01298: v_cndmask_b32_e32 v15, s56, v15, vcc_lo
    dd 0xd72c0010, 0x00002b0f    ; 0129c: v_mul_lo_u32 v16, v15, s21
    dd 0x4a201910    ; 012a4: v_add_nc_u32_e32 v16, v16, v12
    dd 0x30202082    ; 012a8: v_lshlrev_b32_e32 v16, 2, v16
    dd 0xbf880f9f    ; 012ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20080000, 0x00000010    ; 012b0: global_atomic_add_f32 v16, v64, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24080000, 0x00004010    ; 012bc: global_atomic_add_f32 v16, v72, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28080000, 0x00008010    ; 012c8: global_atomic_add_f32 v16, v80, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c080000, 0x0000c010    ; 012d4: global_atomic_add_f32 v16, v88, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4481    ; 012e0: s_cmp_lt_u32 1, s68
    dd 0xbfa100b5    ; 012e4: s_cbranch_scc0 181
    dd 0xbf068146    ; 012e8: s_cmp_eq_u32 s70, 1
    dd 0xbfa10003    ; 012ec: s_cbranch_scc0 3
    dd 0xbfc50000    ; 012f0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 012f4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0231    ; 012fc: v_mov_b32_e32 v15, s49
    dd 0x021e1e39    ; 01300: v_cndmask_b32_e32 v15, s57, v15, vcc_lo
    dd 0xd72c0011, 0x00002b0f    ; 01304: v_mul_lo_u32 v17, v15, s21
    dd 0x4a221911    ; 0130c: v_add_nc_u32_e32 v17, v17, v12
    dd 0x30222282    ; 01310: v_lshlrev_b32_e32 v17, 2, v17
    dd 0xbf880f9f    ; 01314: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x20880000, 0x00000011    ; 01318: global_atomic_add_f32 v17, v65, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x24880000, 0x00004011    ; 01324: global_atomic_add_f32 v17, v73, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x28880000, 0x00008011    ; 01330: global_atomic_add_f32 v17, v81, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2c880000, 0x0000c011    ; 0133c: global_atomic_add_f32 v17, v89, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4482    ; 01348: s_cmp_lt_u32 2, s68
    dd 0xbfa1009b    ; 0134c: s_cbranch_scc0 155
    dd 0xbf068246    ; 01350: s_cmp_eq_u32 s70, 2
    dd 0xbfa10003    ; 01354: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01358: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0135c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0232    ; 01364: v_mov_b32_e32 v15, s50
    dd 0x021e1e3a    ; 01368: v_cndmask_b32_e32 v15, s58, v15, vcc_lo
    dd 0xd72c0012, 0x00002b0f    ; 0136c: v_mul_lo_u32 v18, v15, s21
    dd 0x4a241912    ; 01374: v_add_nc_u32_e32 v18, v18, v12
    dd 0x30242482    ; 01378: v_lshlrev_b32_e32 v18, 2, v18
    dd 0xbf880f9f    ; 0137c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21080000, 0x00000012    ; 01380: global_atomic_add_f32 v18, v66, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25080000, 0x00004012    ; 0138c: global_atomic_add_f32 v18, v74, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29080000, 0x00008012    ; 01398: global_atomic_add_f32 v18, v82, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d080000, 0x0000c012    ; 013a4: global_atomic_add_f32 v18, v90, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4483    ; 013b0: s_cmp_lt_u32 3, s68
    dd 0xbfa10081    ; 013b4: s_cbranch_scc0 129
    dd 0xbf068346    ; 013b8: s_cmp_eq_u32 s70, 3
    dd 0xbfa10003    ; 013bc: s_cbranch_scc0 3
    dd 0xbfc50000    ; 013c0: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 013c4: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0233    ; 013cc: v_mov_b32_e32 v15, s51
    dd 0x021e1e3b    ; 013d0: v_cndmask_b32_e32 v15, s59, v15, vcc_lo
    dd 0xd72c0013, 0x00002b0f    ; 013d4: v_mul_lo_u32 v19, v15, s21
    dd 0x4a261913    ; 013dc: v_add_nc_u32_e32 v19, v19, v12
    dd 0x30262682    ; 013e0: v_lshlrev_b32_e32 v19, 2, v19
    dd 0xbf880f9f    ; 013e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x21880000, 0x00000013    ; 013e8: global_atomic_add_f32 v19, v67, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x25880000, 0x00004013    ; 013f4: global_atomic_add_f32 v19, v75, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x29880000, 0x00008013    ; 01400: global_atomic_add_f32 v19, v83, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2d880000, 0x0000c013    ; 0140c: global_atomic_add_f32 v19, v91, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4484    ; 01418: s_cmp_lt_u32 4, s68
    dd 0xbfa10067    ; 0141c: s_cbranch_scc0 103
    dd 0xbf068446    ; 01420: s_cmp_eq_u32 s70, 4
    dd 0xbfa10003    ; 01424: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01428: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 0142c: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0234    ; 01434: v_mov_b32_e32 v15, s52
    dd 0x021e1e3c    ; 01438: v_cndmask_b32_e32 v15, s60, v15, vcc_lo
    dd 0xd72c0014, 0x00002b0f    ; 0143c: v_mul_lo_u32 v20, v15, s21
    dd 0x4a281914    ; 01444: v_add_nc_u32_e32 v20, v20, v12
    dd 0x30282882    ; 01448: v_lshlrev_b32_e32 v20, 2, v20
    dd 0xbf880f9f    ; 0144c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22080000, 0x00000014    ; 01450: global_atomic_add_f32 v20, v68, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26080000, 0x00004014    ; 0145c: global_atomic_add_f32 v20, v76, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a080000, 0x00008014    ; 01468: global_atomic_add_f32 v20, v84, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e080000, 0x0000c014    ; 01474: global_atomic_add_f32 v20, v92, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4485    ; 01480: s_cmp_lt_u32 5, s68
    dd 0xbfa1004d    ; 01484: s_cbranch_scc0 77
    dd 0xbf068546    ; 01488: s_cmp_eq_u32 s70, 5
    dd 0xbfa10003    ; 0148c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01490: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01494: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0235    ; 0149c: v_mov_b32_e32 v15, s53
    dd 0x021e1e3d    ; 014a0: v_cndmask_b32_e32 v15, s61, v15, vcc_lo
    dd 0xd72c0015, 0x00002b0f    ; 014a4: v_mul_lo_u32 v21, v15, s21
    dd 0x4a2a1915    ; 014ac: v_add_nc_u32_e32 v21, v21, v12
    dd 0x302a2a82    ; 014b0: v_lshlrev_b32_e32 v21, 2, v21
    dd 0xbf880f9f    ; 014b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x22880000, 0x00000015    ; 014b8: global_atomic_add_f32 v21, v69, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x26880000, 0x00004015    ; 014c4: global_atomic_add_f32 v21, v77, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2a880000, 0x00008015    ; 014d0: global_atomic_add_f32 v21, v85, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2e880000, 0x0000c015    ; 014dc: global_atomic_add_f32 v21, v93, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4486    ; 014e8: s_cmp_lt_u32 6, s68
    dd 0xbfa10033    ; 014ec: s_cbranch_scc0 51
    dd 0xbf068646    ; 014f0: s_cmp_eq_u32 s70, 6
    dd 0xbfa10003    ; 014f4: s_cbranch_scc0 3
    dd 0xbfc50000    ; 014f8: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 014fc: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0236    ; 01504: v_mov_b32_e32 v15, s54
    dd 0x021e1e3e    ; 01508: v_cndmask_b32_e32 v15, s62, v15, vcc_lo
    dd 0xd72c0016, 0x00002b0f    ; 0150c: v_mul_lo_u32 v22, v15, s21
    dd 0x4a2c1916    ; 01514: v_add_nc_u32_e32 v22, v22, v12
    dd 0x302c2c82    ; 01518: v_lshlrev_b32_e32 v22, 2, v22
    dd 0xbf880f9f    ; 0151c: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23080000, 0x00000016    ; 01520: global_atomic_add_f32 v22, v70, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27080000, 0x00004016    ; 0152c: global_atomic_add_f32 v22, v78, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b080000, 0x00008016    ; 01538: global_atomic_add_f32 v22, v86, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f080000, 0x0000c016    ; 01544: global_atomic_add_f32 v22, v94, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbf0a4487    ; 01550: s_cmp_lt_u32 7, s68
    dd 0xbfa10019    ; 01554: s_cbranch_scc0 25
    dd 0xbf068746    ; 01558: s_cmp_eq_u32 s70, 7
    dd 0xbfa10003    ; 0155c: s_cbranch_scc0 3
    dd 0xbfc50000    ; 01560: s_wait_xcnt 0x0
    dd 0xbefe00ff, 0x0000ffff    ; 01564: s_mov_b32 exec_lo, 0xffff
    dd 0x7e1e0237    ; 0156c: v_mov_b32_e32 v15, s55
    dd 0x021e1e3f    ; 01570: v_cndmask_b32_e32 v15, s63, v15, vcc_lo
    dd 0xd72c0017, 0x00002b0f    ; 01574: v_mul_lo_u32 v23, v15, s21
    dd 0x4a2e1917    ; 0157c: v_add_nc_u32_e32 v23, v23, v12
    dd 0x302e2e82    ; 01580: v_lshlrev_b32_e32 v23, 2, v23
    dd 0xbf880f9f    ; 01584: s_wait_alu depctr_va_vdst(0)
    dd 0xee158012, 0x23880000, 0x00000017    ; 01588: global_atomic_add_f32 v23, v71, s[18:19] scope:SCOPE_DEV
    dd 0xee158012, 0x27880000, 0x00004017    ; 01594: global_atomic_add_f32 v23, v79, s[18:19] offset:64 scope:SCOPE_DEV
    dd 0xee158012, 0x2b880000, 0x00008017    ; 015a0: global_atomic_add_f32 v23, v87, s[18:19] offset:128 scope:SCOPE_DEV
    dd 0xee158012, 0x2f880000, 0x0000c017    ; 015ac: global_atomic_add_f32 v23, v95, s[18:19] offset:192 scope:SCOPE_DEV
    dd 0xbfa00000    ; 015b8: s_branch 0
    dd 0xbfc10000    ; 015bc: s_wait_storecnt 0x0
    dd 0xbfb60003    ; 015c0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 015c4: s_endpgm
