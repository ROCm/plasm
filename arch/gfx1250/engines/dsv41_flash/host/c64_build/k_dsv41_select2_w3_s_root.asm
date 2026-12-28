; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Index select, last launch, also for rows with no more keys than winners.
; LDS 20864 B, kernarg 24 B, code 39632 B.
bits 64

    db 0x80, 0x51, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x04, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xf4102000, 0xf8000000    ; 00024: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0x9302ff72, 0x0004000c    ; 0002c: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x8b038f72    ; 00034: s_and_b32 s3, ttmp6, 15
    dd 0x81028102    ; 00038: s_add_co_i32 s2, s2, 1
    dd 0xb884199c    ; 0003c: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96020275    ; 00040: s_mul_i32 s2, ttmp9, s2
    dd 0x7e1a0500    ; 00044: v_readfirstlane_b32 s13, v0
    dd 0x81020203    ; 00048: s_add_co_i32 s2, s3, s2
    dd 0xbf068004    ; 0004c: s_cmp_eq_u32 s4, 0
    dd 0xbe830080    ; 00050: s_mov_b32 s3, 0
    dd 0x98020275    ; 00054: s_cselect_b32 s2, ttmp9, s2
    dd 0xbf870009    ; 00058: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84828702    ; 0005c: s_lshl_b64 s[2:3], s[2:3], 7
    dd 0xbfc70000    ; 00060: s_wait_kmcnt 0x0
    dd 0xa9800200    ; 00064: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf850002    ; 00068: s_clause 0x2
    dd 0xf4004f00, 0xf8000038    ; 0006c: s_load_b128 s[60:63], s[0:1], 0x38
    dd 0xf4004700, 0xf8000020    ; 00074: s_load_b128 s[28:31], s[0:1], 0x20
    dd 0xf4006500, 0xf8000000    ; 0007c: s_load_b256 s[20:27], s[0:1], 0x0
    dd 0xbfc70000    ; 00084: s_wait_kmcnt 0x0
    dd 0xbf083d3c    ; 00088: s_cmp_gt_u32 s60, s61
    dd 0xbfa106c8    ; 0008c: s_cbranch_scc0 1736
    dd 0xbf850001    ; 00090: s_clause 0x1
    dd 0xf4002080, 0xf8000030    ; 00094: s_load_b64 s[2:3], s[0:1], 0x30
    dd 0xf4000140, 0xf8000048    ; 0009c: s_load_b32 s5, s[0:1], 0x48
    dd 0xbe8a003d    ; 000a4: s_mov_b32 s10, s61
    dd 0xbfc50000    ; 000a8: s_wait_xcnt 0x0
    dd 0xbe80007e    ; 000ac: s_mov_b32 s0, exec_lo
    dd 0x7d9800c0    ; 000b0: v_cmpx_gt_u32_e32 64, v0
    dd 0xca220080, 0x02000082    ; 000b4: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 2, v0
    dd 0xbf880f9f    ; 000bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd834003c, 0x00000201    ; 000c0: ds_store_b32 v1, v2 offset:60
    dd 0x8c7e007e    ; 000c8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd44a0000, 0x02020080    ; 000cc: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbe812000    ; 000d4: s_and_saveexec_b32 s1, s0
    dd 0xbfa50009    ; 000d8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 000dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 000e0: v_mov_b32_e32 v1, 0
    dd 0x7e043a80    ; 000e4: v_mov_b64_e32 v[2:3], 0
    dd 0xbf881f9f    ; 000e8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340020, 0x00000101    ; 000ec: ds_store_b32 v1, v1 offset:32
    dd 0xbf880f9f    ; 000f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340028, 0x00000201    ; 000f8: ds_store_b64 v1, v[2:3] offset:40
    dd 0x8c7e017e    ; 00100: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 00104: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220080, 0x03440082    ; 00108: v_dual_mov_b32 v3, 0 :: v_dual_lshlrev_b32 v68, 2, v0
    dd 0xbe81007e    ; 00110: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 00114: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000344    ; 00118: ds_store_b32 v68, v3 offset:4416
    dd 0xd8341544, 0x00000344    ; 00120: ds_store_b32 v68, v3 offset:5444
    dd 0xd8341948, 0x00000344    ; 00128: ds_store_b32 v68, v3 offset:6472
    dd 0xd8341d4c, 0x00000344    ; 00130: ds_store_b32 v68, v3 offset:7500
    dd 0xd8342150, 0x00000344    ; 00138: ds_store_b32 v68, v3 offset:8528
    dd 0xd8342554, 0x00000344    ; 00140: ds_store_b32 v68, v3 offset:9556
    dd 0xd8342958, 0x00000344    ; 00148: ds_store_b32 v68, v3 offset:10584
    dd 0xd8342d5c, 0x00000344    ; 00150: ds_store_b32 v68, v3 offset:11612
    dd 0xd8343160, 0x00000344    ; 00158: ds_store_b32 v68, v3 offset:12640
    dd 0xd8343564, 0x00000344    ; 00160: ds_store_b32 v68, v3 offset:13668
    dd 0xd8343968, 0x00000344    ; 00168: ds_store_b32 v68, v3 offset:14696
    dd 0xd8343d6c, 0x00000344    ; 00170: ds_store_b32 v68, v3 offset:15724
    dd 0xd8344170, 0x00000344    ; 00178: ds_store_b32 v68, v3 offset:16752
    dd 0xd8344574, 0x00000344    ; 00180: ds_store_b32 v68, v3 offset:17780
    dd 0xd8344978, 0x00000344    ; 00188: ds_store_b32 v68, v3 offset:18808
    dd 0xd8344d7c, 0x00000344    ; 00190: ds_store_b32 v68, v3 offset:19836
    dd 0xbfc60000    ; 00198: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0019c: s_barrier_signal -1
    dd 0xbf94ffff    ; 001a0: s_barrier_wait 0xffff
    dd 0x7d98003f    ; 001a4: v_cmpx_gt_u32_e32 s63, v0
    dd 0xbfa50025    ; 001a8: s_cbranch_execz 37
    dd 0xee05401e, 0x00010004, 0x00000800    ; 001ac: global_load_b64 v[4:5], v0, s[30:31] offset:8 scale_offset
    dd 0xbe84007e    ; 001b8: s_mov_b32 s4, exec_lo
    dd 0xbfc00000    ; 001bc: s_wait_loadcnt 0x0
    dd 0x7dba0880    ; 001c0: v_cmpx_ne_u64_e32 0, v[4:5]
    dd 0x8d04047e    ; 001c4: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa5000f    ; 001c8: s_cbranch_execz 15
    dd 0x30040083    ; 001cc: v_lshlrev_b32_e32 v2, 3, v0
    dd 0x7e0c3a80    ; 001d0: v_mov_b64_e32 v[6:7], 0
    dd 0x360208ff, 0x7fffffff    ; 001d4: v_and_b32_e32 v1, 0x7fffffff, v4
    dd 0xbf870003    ; 001dc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x5010041e    ; 001e0: v_add_nc_u64_e32 v[8:9], s[30:31], v[2:3]
    dd 0x7e040280    ; 001e4: v_mov_b32_e32 v2, 0
    dd 0xbf880f9f    ; 001e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834003c, 0x00000144    ; 001ec: ds_store_b32 v68, v1 offset:60
    dd 0xee06c07c, 0x03000000, 0x00000808    ; 001f4: global_store_b64 v[8:9], v[6:7], off offset:8
    dd 0xd8200028, 0x00000502    ; 00200: ds_max_u32 v2, v5 offset:40
    dd 0xbfc50000    ; 00208: s_wait_xcnt 0x0
    dd 0xbe843004    ; 0020c: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa5000b    ; 00210: s_cbranch_execz 11
    dd 0xbf88ff83    ; 00214: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 00218: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbf870001    ; 00220: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940280    ; 00224: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x8b7e6a7e    ; 00228: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xca100081, 0x01020080    ; 0022c: v_dual_mov_b32 v1, 1 :: v_dual_mov_b32 v2, 0
    dd 0xbf880f9f    ; 00234: s_wait_alu depctr_va_vdst(0)
    dd 0xd828002c, 0x00000102    ; 00238: ds_or_b32 v2, v1 offset:44
    dd 0x8c7e017e    ; 00240: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 00244: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00248: s_barrier_signal -1
    dd 0x8121c13c    ; 0024c: s_add_co_i32 s33, s60, -1
    dd 0xbf0d803e    ; 00250: s_bitcmp1_b32 s62, 0
    dd 0x368a009f    ; 00254: v_and_b32_e32 v69, 31, v0
    dd 0x980cc121    ; 00258: s_cselect_b32 s12, s33, -1
    dd 0xbfc70000    ; 0025c: s_wait_kmcnt 0x0
    dd 0x8407053f    ; 00260: s_lshl_b32 s7, s63, s5
    dd 0x3698008f    ; 00264: v_and_b32_e32 v76, 15, v0
    dd 0xbea40080    ; 00268: s_mov_b32 s36, 0
    dd 0xbf94ffff    ; 0026c: s_barrier_wait 0xffff
    dd 0xbf88ff83    ; 00270: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd9d80028, 0x02000003    ; 00274: ds_load_b64 v[2:3], v3 offset:40
    dd 0xbfc60000    ; 0027c: s_wait_dscnt 0x0
    dd 0x7e020503    ; 00280: v_readfirstlane_b32 s1, v3
    dd 0x7e0c0502    ; 00284: v_readfirstlane_b32 s6, v2
    dd 0xbf078001    ; 00288: s_cmp_lg_u32 s1, 0
    dd 0x981280c1    ; 0028c: s_cselect_b32 s18, -1, 0
    dd 0xbf870009    ; 00290: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a127e    ; 00294: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa4071b    ; 00298: s_cbranch_vccnz 1819
    dd 0xbea50024    ; 0029c: s_mov_b32 s37, s36
    dd 0xbea60024    ; 002a0: s_mov_b32 s38, s36
    dd 0xbea70024    ; 002a4: s_mov_b32 s39, s36
    dd 0xbea80024    ; 002a8: s_mov_b32 s40, s36
    dd 0xbea90024    ; 002ac: s_mov_b32 s41, s36
    dd 0xbeaa0024    ; 002b0: s_mov_b32 s42, s36
    dd 0xbeab0024    ; 002b4: s_mov_b32 s43, s36
    dd 0xbeac0024    ; 002b8: s_mov_b32 s44, s36
    dd 0xbead0024    ; 002bc: s_mov_b32 s45, s36
    dd 0xbeae0024    ; 002c0: s_mov_b32 s46, s36
    dd 0xbeaf0024    ; 002c4: s_mov_b32 s47, s36
    dd 0xbeb00024    ; 002c8: s_mov_b32 s48, s36
    dd 0xbeb10024    ; 002cc: s_mov_b32 s49, s36
    dd 0xbeb20024    ; 002d0: s_mov_b32 s50, s36
    dd 0xbeb30024    ; 002d4: s_mov_b32 s51, s36
    dd 0xbeb40024    ; 002d8: s_mov_b32 s52, s36
    dd 0xbeb50024    ; 002dc: s_mov_b32 s53, s36
    dd 0xbeb60024    ; 002e0: s_mov_b32 s54, s36
    dd 0xbeb70024    ; 002e4: s_mov_b32 s55, s36
    dd 0xbeb80024    ; 002e8: s_mov_b32 s56, s36
    dd 0xbeb90024    ; 002ec: s_mov_b32 s57, s36
    dd 0xbeba0024    ; 002f0: s_mov_b32 s58, s36
    dd 0xbebb0024    ; 002f4: s_mov_b32 s59, s36
    dd 0x7e483a24    ; 002f8: v_mov_b64_e32 v[36:37], s[36:37]
    dd 0x7e4c3a26    ; 002fc: v_mov_b64_e32 v[38:39], s[38:39]
    dd 0x7e503a28    ; 00300: v_mov_b64_e32 v[40:41], s[40:41]
    dd 0x7e543a2a    ; 00304: v_mov_b64_e32 v[42:43], s[42:43]
    dd 0x7e583a2c    ; 00308: v_mov_b64_e32 v[44:45], s[44:45]
    dd 0x7e5c3a2e    ; 0030c: v_mov_b64_e32 v[46:47], s[46:47]
    dd 0x7e603a30    ; 00310: v_mov_b64_e32 v[48:49], s[48:49]
    dd 0x7e643a32    ; 00314: v_mov_b64_e32 v[50:51], s[50:51]
    dd 0x7e683a34    ; 00318: v_mov_b64_e32 v[52:53], s[52:53]
    dd 0x7e6c3a36    ; 0031c: v_mov_b64_e32 v[54:55], s[54:55]
    dd 0x7e703a38    ; 00320: v_mov_b64_e32 v[56:57], s[56:57]
    dd 0x7e743a3a    ; 00324: v_mov_b64_e32 v[58:59], s[58:59]
    dd 0xb78701ff    ; 00328: s_addk_co_i32 s7, 0x1ff
    dd 0x7e783a3c    ; 0032c: v_mov_b64_e32 v[60:61], s[60:61]
    dd 0x7e7c3a3e    ; 00330: v_mov_b64_e32 v[62:63], s[62:63]
    dd 0x7e803a40    ; 00334: v_mov_b64_e32 v[64:65], s[64:65]
    dd 0x7e843a42    ; 00338: v_mov_b64_e32 v[66:67], s[66:67]
    dd 0x7e083b24    ; 0033c: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0x7e0c3b26    ; 00340: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 00344: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 00348: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 0034c: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 00350: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 00354: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 00358: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 0035c: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 00360: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 00364: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 00368: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x85048907    ; 0036c: s_lshr_b32 s4, s7, 9
    dd 0x30020081    ; 00370: v_lshlrev_b32_e32 v1, 1, v0
    dd 0x9801c180    ; 00374: s_cselect_b32 s1, 0, -1
    dd 0x7e383b3c    ; 00378: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x8b6a017e    ; 0037c: s_and_b32 vcc_lo, exec_lo, s1
    dd 0x7e3c3b3e    ; 00380: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 00384: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0x7e443b42    ; 00388: v_mov_b64_e32 v[34:35], v[66:67]
    dd 0xbfa40074    ; 0038c: s_cbranch_vccnz 116
    dd 0xcf448083, 0x00010080, 0x06000002    ; 00390: v_dual_lshlrev_b32 v2, 3, v1 :: v_dual_mov_b32 v6, 0
    dd 0xbf068104    ; 0039c: s_cmp_eq_u32 s4, 1
    dd 0xbf880f9f    ; 003a0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00000002    ; 003a4: global_load_b128 v[28:31], v2, s[2:3]
    dd 0xca100106, 0x07080106    ; 003b0: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xca100106, 0x090a0106    ; 003b8: v_dual_mov_b32 v9, v6 :: v_dual_mov_b32 v10, v6
    dd 0xca100106, 0x0b0c0106    ; 003c0: v_dual_mov_b32 v11, v6 :: v_dual_mov_b32 v12, v6
    dd 0xca100106, 0x0d0e0106    ; 003c8: v_dual_mov_b32 v13, v6 :: v_dual_mov_b32 v14, v6
    dd 0xca100106, 0x0f100106    ; 003d0: v_dual_mov_b32 v15, v6 :: v_dual_mov_b32 v16, v6
    dd 0xca100106, 0x11120106    ; 003d8: v_dual_mov_b32 v17, v6 :: v_dual_mov_b32 v18, v6
    dd 0xca100106, 0x13140106    ; 003e0: v_dual_mov_b32 v19, v6 :: v_dual_mov_b32 v20, v6
    dd 0xca100106, 0x15160106    ; 003e8: v_dual_mov_b32 v21, v6 :: v_dual_mov_b32 v22, v6
    dd 0xca100106, 0x17180106    ; 003f0: v_dual_mov_b32 v23, v6 :: v_dual_mov_b32 v24, v6
    dd 0xca100106, 0x191a0106    ; 003f8: v_dual_mov_b32 v25, v6 :: v_dual_mov_b32 v26, v6
    dd 0xca100106, 0x1b260106    ; 00400: v_dual_mov_b32 v27, v6 :: v_dual_mov_b32 v38, v6
    dd 0xca100106, 0x27280106    ; 00408: v_dual_mov_b32 v39, v6 :: v_dual_mov_b32 v40, v6
    dd 0xca100106, 0x292a0106    ; 00410: v_dual_mov_b32 v41, v6 :: v_dual_mov_b32 v42, v6
    dd 0xca100106, 0x2b2c0106    ; 00418: v_dual_mov_b32 v43, v6 :: v_dual_mov_b32 v44, v6
    dd 0xca100106, 0x2d2e0106    ; 00420: v_dual_mov_b32 v45, v6 :: v_dual_mov_b32 v46, v6
    dd 0xca100106, 0x2f300106    ; 00428: v_dual_mov_b32 v47, v6 :: v_dual_mov_b32 v48, v6
    dd 0xca100106, 0x31320106    ; 00430: v_dual_mov_b32 v49, v6 :: v_dual_mov_b32 v50, v6
    dd 0xca100106, 0x33340106    ; 00438: v_dual_mov_b32 v51, v6 :: v_dual_mov_b32 v52, v6
    dd 0xca100106, 0x35360106    ; 00440: v_dual_mov_b32 v53, v6 :: v_dual_mov_b32 v54, v6
    dd 0xca100106, 0x37380106    ; 00448: v_dual_mov_b32 v55, v6 :: v_dual_mov_b32 v56, v6
    dd 0xca100106, 0x393a0106    ; 00450: v_dual_mov_b32 v57, v6 :: v_dual_mov_b32 v58, v6
    dd 0xbfc00000    ; 00458: s_wait_loadcnt 0x0
    dd 0xca100106, 0x3b04011c    ; 0045c: v_dual_mov_b32 v59, v6 :: v_dual_mov_b32 v4, v28
    dd 0xca10011e, 0x0524011d    ; 00464: v_dual_mov_b32 v5, v30 :: v_dual_mov_b32 v36, v29
    dd 0x7e4a031f    ; 0046c: v_mov_b32_e32 v37, v31
    dd 0xbfa2003b    ; 00470: s_cbranch_scc1 59
    dd 0xbf88ff83    ; 00474: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100106, 0x03080106    ; 00478: v_dual_mov_b32 v3, v6 :: v_dual_mov_b32 v8, v6
    dd 0xca100106, 0x090a0106    ; 00480: v_dual_mov_b32 v9, v6 :: v_dual_mov_b32 v10, v6
    dd 0xca100106, 0x0b0c0106    ; 00488: v_dual_mov_b32 v11, v6 :: v_dual_mov_b32 v12, v6
    dd 0xbf870003    ; 00490: s_delay_alu instid0(VALU_DEP_3)
    dd 0x50040402    ; 00494: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xca100106, 0x0d0e0106    ; 00498: v_dual_mov_b32 v13, v6 :: v_dual_mov_b32 v14, v6
    dd 0xca100106, 0x0f100106    ; 004a0: v_dual_mov_b32 v15, v6 :: v_dual_mov_b32 v16, v6
    dd 0xca100106, 0x11120106    ; 004a8: v_dual_mov_b32 v17, v6 :: v_dual_mov_b32 v18, v6
    dd 0xbf883f9f    ; 004b0: s_wait_alu depctr_va_vdst(3)
    dd 0xee05c07c, 0x0000003c, 0x00100002    ; 004b4: global_load_b128 v[60:63], v[2:3], off offset:4096
    dd 0xca100106, 0x13140106    ; 004c0: v_dual_mov_b32 v19, v6 :: v_dual_mov_b32 v20, v6
    dd 0xca100106, 0x15160106    ; 004c8: v_dual_mov_b32 v21, v6 :: v_dual_mov_b32 v22, v6
    dd 0xca100106, 0x17180106    ; 004d0: v_dual_mov_b32 v23, v6 :: v_dual_mov_b32 v24, v6
    dd 0xca100106, 0x191a0106    ; 004d8: v_dual_mov_b32 v25, v6 :: v_dual_mov_b32 v26, v6
    dd 0xca100106, 0x1b280106    ; 004e0: v_dual_mov_b32 v27, v6 :: v_dual_mov_b32 v40, v6
    dd 0xca100106, 0x292a0106    ; 004e8: v_dual_mov_b32 v41, v6 :: v_dual_mov_b32 v42, v6
    dd 0xca100106, 0x2b2c0106    ; 004f0: v_dual_mov_b32 v43, v6 :: v_dual_mov_b32 v44, v6
    dd 0xca100106, 0x2d2e0106    ; 004f8: v_dual_mov_b32 v45, v6 :: v_dual_mov_b32 v46, v6
    dd 0xca100106, 0x2f300106    ; 00500: v_dual_mov_b32 v47, v6 :: v_dual_mov_b32 v48, v6
    dd 0xca100106, 0x31320106    ; 00508: v_dual_mov_b32 v49, v6 :: v_dual_mov_b32 v50, v6
    dd 0xca100106, 0x33340106    ; 00510: v_dual_mov_b32 v51, v6 :: v_dual_mov_b32 v52, v6
    dd 0xca100106, 0x35360106    ; 00518: v_dual_mov_b32 v53, v6 :: v_dual_mov_b32 v54, v6
    dd 0xca100106, 0x37380106    ; 00520: v_dual_mov_b32 v55, v6 :: v_dual_mov_b32 v56, v6
    dd 0xca100106, 0x393a0106    ; 00528: v_dual_mov_b32 v57, v6 :: v_dual_mov_b32 v58, v6
    dd 0xca100106, 0x3b04011c    ; 00530: v_dual_mov_b32 v59, v6 :: v_dual_mov_b32 v4, v28
    dd 0xcf20811e, 0x0000011f, 0x25000005    ; 00538: v_dual_mov_b32 v5, v30 :: v_dual_mov_b32 v37, v31
    dd 0xbfc00000    ; 00544: s_wait_loadcnt 0x0
    dd 0xca10011d, 0x2406013e    ; 00548: v_dual_mov_b32 v36, v29 :: v_dual_mov_b32 v7, v62
    dd 0xcf20813c, 0x0000013d, 0x26000006    ; 00550: v_dual_mov_b32 v6, v60 :: v_dual_mov_b32 v38, v61
    dd 0x7e4e033f    ; 0055c: v_mov_b32_e32 v39, v63
    dd 0xbf08ff07, 0x000005ff    ; 00560: s_cmp_gt_u32 s7, 0x5ff
    dd 0x980f80c1    ; 00568: s_cselect_b32 s15, -1, 0
    dd 0xbf0aff07, 0x00000600    ; 0056c: s_cmp_lt_u32 s7, 0x600
    dd 0xbfa2001f    ; 00574: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 00578: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 0057c: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00000800    ; 00580: s_cmp_lt_u32 s7, 0x800
    dd 0xbf880f9f    ; 00588: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00200002    ; 0058c: global_load_b128 v[28:31], v2, s[2:3] offset:8192
    dd 0xbfc00000    ; 00598: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x0808011e    ; 0059c: v_dual_mov_b32 v8, v28 :: v_dual_mov_b32 v9, v30
    dd 0xca10011d, 0x2828011f    ; 005a4: v_dual_mov_b32 v40, v29 :: v_dual_mov_b32 v41, v31
    dd 0xbfa20011    ; 005ac: s_cbranch_scc1 17
    dd 0xca100080, 0x0308011c    ; 005b0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v8, v28
    dd 0xca10011e, 0x0928011d    ; 005b8: v_dual_mov_b32 v9, v30 :: v_dual_mov_b32 v40, v29
    dd 0xbf88ff83    ; 005c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 005c4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 005c8: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 005cc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00300002    ; 005d0: global_load_b128 v[32:35], v[2:3], off offset:12288
    dd 0xbfc00000    ; 005dc: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x290a0120    ; 005e0: v_dual_mov_b32 v41, v31 :: v_dual_mov_b32 v10, v32
    dd 0xca100122, 0x0b2a0121    ; 005e8: v_dual_mov_b32 v11, v34 :: v_dual_mov_b32 v42, v33
    dd 0x7e560323    ; 005f0: v_mov_b32_e32 v43, v35
    dd 0xbf08ff07, 0x000009ff    ; 005f4: s_cmp_gt_u32 s7, 0x9ff
    dd 0x980e80c1    ; 005fc: s_cselect_b32 s14, -1, 0
    dd 0xbf0aff07, 0x00000a00    ; 00600: s_cmp_lt_u32 s7, 0xa00
    dd 0xbfa2001f    ; 00608: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 0060c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 00610: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00000c00    ; 00614: s_cmp_lt_u32 s7, 0xc00
    dd 0xbf880f9f    ; 0061c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00400002    ; 00620: global_load_b128 v[28:31], v2, s[2:3] offset:16384
    dd 0xbfc00000    ; 0062c: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x0c0c011e    ; 00630: v_dual_mov_b32 v12, v28 :: v_dual_mov_b32 v13, v30
    dd 0xca10011d, 0x2c2c011f    ; 00638: v_dual_mov_b32 v44, v29 :: v_dual_mov_b32 v45, v31
    dd 0xbfa20011    ; 00640: s_cbranch_scc1 17
    dd 0xca100080, 0x030c011c    ; 00644: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v12, v28
    dd 0xca10011e, 0x0d2c011d    ; 0064c: v_dual_mov_b32 v13, v30 :: v_dual_mov_b32 v44, v29
    dd 0xbf88ff83    ; 00654: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 00658: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 0065c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 00660: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00500002    ; 00664: global_load_b128 v[32:35], v[2:3], off offset:20480
    dd 0xbfc00000    ; 00670: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x2d0e0120    ; 00674: v_dual_mov_b32 v45, v31 :: v_dual_mov_b32 v14, v32
    dd 0xca100122, 0x0f2e0121    ; 0067c: v_dual_mov_b32 v15, v34 :: v_dual_mov_b32 v46, v33
    dd 0x7e5e0323    ; 00684: v_mov_b32_e32 v47, v35
    dd 0xbf08ff07, 0x00000dff    ; 00688: s_cmp_gt_u32 s7, 0xdff
    dd 0x980b80c1    ; 00690: s_cselect_b32 s11, -1, 0
    dd 0xbf0aff07, 0x00000e00    ; 00694: s_cmp_lt_u32 s7, 0xe00
    dd 0xbfa2001f    ; 0069c: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 006a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 006a4: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00001000    ; 006a8: s_cmp_lt_u32 s7, 0x1000
    dd 0xbf880f9f    ; 006b0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00600002    ; 006b4: global_load_b128 v[28:31], v2, s[2:3] offset:24576
    dd 0xbfc00000    ; 006c0: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x1010011e    ; 006c4: v_dual_mov_b32 v16, v28 :: v_dual_mov_b32 v17, v30
    dd 0xca10011d, 0x3030011f    ; 006cc: v_dual_mov_b32 v48, v29 :: v_dual_mov_b32 v49, v31
    dd 0xbfa20011    ; 006d4: s_cbranch_scc1 17
    dd 0xca100080, 0x0310011c    ; 006d8: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v16, v28
    dd 0xca10011e, 0x1130011d    ; 006e0: v_dual_mov_b32 v17, v30 :: v_dual_mov_b32 v48, v29
    dd 0xbf88ff83    ; 006e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 006ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 006f0: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 006f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00700002    ; 006f8: global_load_b128 v[32:35], v[2:3], off offset:28672
    dd 0xbfc00000    ; 00704: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x31120120    ; 00708: v_dual_mov_b32 v49, v31 :: v_dual_mov_b32 v18, v32
    dd 0xca100122, 0x13320121    ; 00710: v_dual_mov_b32 v19, v34 :: v_dual_mov_b32 v50, v33
    dd 0x7e660323    ; 00718: v_mov_b32_e32 v51, v35
    dd 0xbf08ff07, 0x000011ff    ; 0071c: s_cmp_gt_u32 s7, 0x11ff
    dd 0x980980c1    ; 00724: s_cselect_b32 s9, -1, 0
    dd 0xbf0aff07, 0x00001200    ; 00728: s_cmp_lt_u32 s7, 0x1200
    dd 0xbfa2001f    ; 00730: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 00734: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 00738: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00001400    ; 0073c: s_cmp_lt_u32 s7, 0x1400
    dd 0xbf880f9f    ; 00744: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00800002    ; 00748: global_load_b128 v[28:31], v2, s[2:3] offset:32768
    dd 0xbfc00000    ; 00754: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x1414011e    ; 00758: v_dual_mov_b32 v20, v28 :: v_dual_mov_b32 v21, v30
    dd 0xca10011d, 0x3434011f    ; 00760: v_dual_mov_b32 v52, v29 :: v_dual_mov_b32 v53, v31
    dd 0xbfa20011    ; 00768: s_cbranch_scc1 17
    dd 0xca100080, 0x0314011c    ; 0076c: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v20, v28
    dd 0xca10011e, 0x1534011d    ; 00774: v_dual_mov_b32 v21, v30 :: v_dual_mov_b32 v52, v29
    dd 0xbf88ff83    ; 0077c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 00780: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 00784: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 00788: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00900002    ; 0078c: global_load_b128 v[32:35], v[2:3], off offset:36864
    dd 0xbfc00000    ; 00798: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x35160120    ; 0079c: v_dual_mov_b32 v53, v31 :: v_dual_mov_b32 v22, v32
    dd 0xca100122, 0x17360121    ; 007a4: v_dual_mov_b32 v23, v34 :: v_dual_mov_b32 v54, v33
    dd 0x7e6e0323    ; 007ac: v_mov_b32_e32 v55, v35
    dd 0xbf08ff07, 0x000015ff    ; 007b0: s_cmp_gt_u32 s7, 0x15ff
    dd 0x980880c1    ; 007b8: s_cselect_b32 s8, -1, 0
    dd 0xbf0aff07, 0x00001600    ; 007bc: s_cmp_lt_u32 s7, 0x1600
    dd 0xbfa2001f    ; 007c4: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 007c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 007cc: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00001800    ; 007d0: s_cmp_lt_u32 s7, 0x1800
    dd 0xbf880f9f    ; 007d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00a00002    ; 007dc: global_load_b128 v[28:31], v2, s[2:3] offset:40960
    dd 0xbfc00000    ; 007e8: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x1818011e    ; 007ec: v_dual_mov_b32 v24, v28 :: v_dual_mov_b32 v25, v30
    dd 0xca10011d, 0x3838011f    ; 007f4: v_dual_mov_b32 v56, v29 :: v_dual_mov_b32 v57, v31
    dd 0xbfa20011    ; 007fc: s_cbranch_scc1 17
    dd 0xca100080, 0x0318011c    ; 00800: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v24, v28
    dd 0xca10011e, 0x1938011d    ; 00808: v_dual_mov_b32 v25, v30 :: v_dual_mov_b32 v56, v29
    dd 0xbf88ff83    ; 00810: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 00814: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 00818: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 0081c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00b00002    ; 00820: global_load_b128 v[32:35], v[2:3], off offset:45056
    dd 0xbfc00000    ; 0082c: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x391a0120    ; 00830: v_dual_mov_b32 v57, v31 :: v_dual_mov_b32 v26, v32
    dd 0xca100122, 0x1b3a0121    ; 00838: v_dual_mov_b32 v27, v34 :: v_dual_mov_b32 v58, v33
    dd 0x7e760323    ; 00840: v_mov_b32_e32 v59, v35
    dd 0x840205c1    ; 00844: s_lshl_b32 s2, -1, s5
    dd 0x8b6a017e    ; 00848: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbe821e02    ; 0084c: s_not_b32 s2, s2
    dd 0xbfa40033    ; 00850: s_cbranch_vccnz 51
    dd 0xbf88ff83    ; 00854: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552005, 0x00010002, 0x03400102    ; 00858: v_dual_lshrrev_b32 v2, s5, v1 :: v_dual_bitop2_b32 v3, s2, v1 bitop3:0x40
    dd 0xbf870001    ; 00864: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf452082, 0x00020081, 0x1c540302    ; 00868: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0xbf880f9f    ; 00874: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00878: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00880: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00884: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00888: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00890: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00894: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01250080, 0x246a2425    ; 00898: v_dual_cndmask_b32 v37, 0, v37, s1 :: v_dual_cndmask_b32 v36, 0, v36, vcc_lo
    dd 0xcf249080, 0x6a040080, 0x05010504    ; 008a4: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s1
    dd 0xbf068104    ; 008b0: s_cmp_eq_u32 s4, 1
    dd 0xbfa2001a    ; 008b4: s_cbranch_scc1 26
    dd 0xbf88ff83    ; 008b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000200    ; 008bc: v_or_b32_e32 v2, 0x200, v1
    dd 0xd6340103, 0x1bfc0501, 0x00000200    ; 008c4: v_bitop3_b32 v3, v1, s2, 0x200 bitop3:0xc8
    dd 0xbf870091    ; 008d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 008d4: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 008e0: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 008e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 008e8: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 008f0: s_wait_dscnt 0x0
    dd 0x7c920503    ; 008f4: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 008f8: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00900: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00904: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01270080, 0x266a2627    ; 00908: v_dual_cndmask_b32 v39, 0, v39, s1 :: v_dual_cndmask_b32 v38, 0, v38, vcc_lo
    dd 0xcf249080, 0x6a060080, 0x07010706    ; 00914: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_cndmask_b32 v7, 0, v7, s1
    dd 0x8b017e0f    ; 00920: s_and_b32 s1, s15, exec_lo
    dd 0xbfa10035    ; 00924: s_cbranch_scc0 53
    dd 0xbf88ff83    ; 00928: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000400    ; 0092c: v_or_b32_e32 v2, 0x400, v1
    dd 0xd634011c, 0x1bfc0501, 0x00000400    ; 00934: v_bitop3_b32 v28, v1, s2, 0x400 bitop3:0xc8
    dd 0xbf870091    ; 00940: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1d541c03    ; 00944: v_dual_lshrrev_b32 v3, s5, v2 :: v_dual_bitop2_b32 v29, 1, v28 bitop3:0x54
    dd 0x30060682    ; 00950: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf880f9f    ; 00954: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00958: ds_load_b32 v3, v3 offset:60
    dd 0xbfc60000    ; 00960: s_wait_dscnt 0x0
    dd 0x7c92071c    ; 00964: v_cmp_lt_u32_e32 vcc_lo, v28, v3
    dd 0xd4490001, 0x0202071d    ; 00968: v_cmp_lt_u32_e64 s1, v29, v3
    dd 0x8c6a6a01    ; 00970: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01290080, 0x286a2829    ; 00978: v_dual_cndmask_b32 v41, 0, v41, s1 :: v_dual_cndmask_b32 v40, 0, v40, vcc_lo
    dd 0xcf249080, 0x6a080080, 0x09010908    ; 00984: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s1
    dd 0xbf0aff07, 0x00000800    ; 00990: s_cmp_lt_u32 s7, 0x800
    dd 0xbfa20018    ; 00998: s_cbranch_scc1 24
    dd 0x4a0404ff, 0x00000200    ; 0099c: v_add_nc_u32_e32 v2, 0x200, v2
    dd 0xbf88ff83    ; 009a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 009a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32060405    ; 009ac: v_lshrrev_b32_e32 v3, s5, v2
    dd 0xcf452082, 0x00030002, 0x02400203    ; 009b0: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xbf880f9f    ; 009bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 009c0: ds_load_b32 v3, v3 offset:60
    dd 0x38380481    ; 009c8: v_or_b32_e32 v28, 1, v2
    dd 0xbfc60000    ; 009cc: s_wait_dscnt 0x0
    dd 0x7c920702    ; 009d0: v_cmp_lt_u32_e32 vcc_lo, v2, v3
    dd 0xbf8704a2    ; 009d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4490001, 0x0202071c    ; 009d8: v_cmp_lt_u32_e64 s1, v28, v3
    dd 0x8c6a6a01    ; 009e0: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xcf249080, 0x012b0080, 0x2a6a2a2b    ; 009e4: v_dual_cndmask_b32 v43, 0, v43, s1 :: v_dual_cndmask_b32 v42, 0, v42, vcc_lo
    dd 0xcf249080, 0x010b0080, 0x0a6a0a0b    ; 009f0: v_dual_cndmask_b32 v11, 0, v11, s1 :: v_dual_cndmask_b32 v10, 0, v10, vcc_lo
    dd 0x8b017e0e    ; 009fc: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10037    ; 00a00: s_cbranch_scc0 55
    dd 0xbf88ff83    ; 00a04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000800    ; 00a08: v_or_b32_e32 v2, 0x800, v1
    dd 0xd6340103, 0x1bfc0501, 0x00000800    ; 00a10: v_bitop3_b32 v3, v1, s2, 0x800 bitop3:0xc8
    dd 0xbf870091    ; 00a1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00a20: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00a2c: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00a30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00a34: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00a3c: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00a40: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00a44: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00a4c: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00a50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x012d0080, 0x2c6a2c2d    ; 00a54: v_dual_cndmask_b32 v45, 0, v45, s1 :: v_dual_cndmask_b32 v44, 0, v44, vcc_lo
    dd 0xcf249080, 0x6a0c0080, 0x0d010d0c    ; 00a60: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_cndmask_b32 v13, 0, v13, s1
    dd 0xbf0aff07, 0x00000c00    ; 00a6c: s_cmp_lt_u32 s7, 0xc00
    dd 0xbfa2001a    ; 00a74: s_cbranch_scc1 26
    dd 0xbf88ff83    ; 00a78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000a00    ; 00a7c: v_or_b32_e32 v2, 0xa00, v1
    dd 0xd6340103, 0x1bfc0501, 0x00000a00    ; 00a84: v_bitop3_b32 v3, v1, s2, 0xa00 bitop3:0xc8
    dd 0xbf870091    ; 00a90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00a94: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00aa0: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00aa4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00aa8: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00ab0: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00ab4: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00ab8: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00ac0: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00ac4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x012f0080, 0x2e6a2e2f    ; 00ac8: v_dual_cndmask_b32 v47, 0, v47, s1 :: v_dual_cndmask_b32 v46, 0, v46, vcc_lo
    dd 0xcf249080, 0x6a0e0080, 0x0f010f0e    ; 00ad4: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_cndmask_b32 v15, 0, v15, s1
    dd 0x8b017e0b    ; 00ae0: s_and_b32 s1, s11, exec_lo
    dd 0xbfa10035    ; 00ae4: s_cbranch_scc0 53
    dd 0xbf88ff83    ; 00ae8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000c00    ; 00aec: v_or_b32_e32 v2, 0xc00, v1
    dd 0xd634011c, 0x1bfc0501, 0x00000c00    ; 00af4: v_bitop3_b32 v28, v1, s2, 0xc00 bitop3:0xc8
    dd 0xbf870091    ; 00b00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1d541c03    ; 00b04: v_dual_lshrrev_b32 v3, s5, v2 :: v_dual_bitop2_b32 v29, 1, v28 bitop3:0x54
    dd 0x30060682    ; 00b10: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf880f9f    ; 00b14: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00b18: ds_load_b32 v3, v3 offset:60
    dd 0xbfc60000    ; 00b20: s_wait_dscnt 0x0
    dd 0x7c92071c    ; 00b24: v_cmp_lt_u32_e32 vcc_lo, v28, v3
    dd 0xd4490001, 0x0202071d    ; 00b28: v_cmp_lt_u32_e64 s1, v29, v3
    dd 0x8c6a6a01    ; 00b30: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00b34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01310080, 0x306a3031    ; 00b38: v_dual_cndmask_b32 v49, 0, v49, s1 :: v_dual_cndmask_b32 v48, 0, v48, vcc_lo
    dd 0xcf249080, 0x6a100080, 0x11011110    ; 00b44: v_dual_cndmask_b32 v16, 0, v16, vcc_lo :: v_dual_cndmask_b32 v17, 0, v17, s1
    dd 0xbf0aff07, 0x00001000    ; 00b50: s_cmp_lt_u32 s7, 0x1000
    dd 0xbfa20018    ; 00b58: s_cbranch_scc1 24
    dd 0x4a0404ff, 0x00000200    ; 00b5c: v_add_nc_u32_e32 v2, 0x200, v2
    dd 0xbf88ff83    ; 00b64: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 00b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32060405    ; 00b6c: v_lshrrev_b32_e32 v3, s5, v2
    dd 0xcf452082, 0x00030002, 0x02400203    ; 00b70: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xbf880f9f    ; 00b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00b80: ds_load_b32 v3, v3 offset:60
    dd 0x38380481    ; 00b88: v_or_b32_e32 v28, 1, v2
    dd 0xbfc60000    ; 00b8c: s_wait_dscnt 0x0
    dd 0x7c920702    ; 00b90: v_cmp_lt_u32_e32 vcc_lo, v2, v3
    dd 0xbf8704a2    ; 00b94: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4490001, 0x0202071c    ; 00b98: v_cmp_lt_u32_e64 s1, v28, v3
    dd 0x8c6a6a01    ; 00ba0: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xcf249080, 0x01330080, 0x326a3233    ; 00ba4: v_dual_cndmask_b32 v51, 0, v51, s1 :: v_dual_cndmask_b32 v50, 0, v50, vcc_lo
    dd 0xcf249080, 0x01130080, 0x126a1213    ; 00bb0: v_dual_cndmask_b32 v19, 0, v19, s1 :: v_dual_cndmask_b32 v18, 0, v18, vcc_lo
    dd 0x8b017e09    ; 00bbc: s_and_b32 s1, s9, exec_lo
    dd 0xbfa10037    ; 00bc0: s_cbranch_scc0 55
    dd 0xbf88ff83    ; 00bc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00001000    ; 00bc8: v_or_b32_e32 v2, 0x1000, v1
    dd 0xd6340103, 0x1bfc0501, 0x00001000    ; 00bd0: v_bitop3_b32 v3, v1, s2, 0x1000 bitop3:0xc8
    dd 0xbf870091    ; 00bdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00be0: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00bec: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00bf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00bf4: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00bfc: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00c00: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00c04: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00c0c: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00c10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01350080, 0x346a3435    ; 00c14: v_dual_cndmask_b32 v53, 0, v53, s1 :: v_dual_cndmask_b32 v52, 0, v52, vcc_lo
    dd 0xcf249080, 0x6a140080, 0x15011514    ; 00c20: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_cndmask_b32 v21, 0, v21, s1
    dd 0xbf0aff07, 0x00001400    ; 00c2c: s_cmp_lt_u32 s7, 0x1400
    dd 0xbfa2001a    ; 00c34: s_cbranch_scc1 26
    dd 0xbf88ff83    ; 00c38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00001200    ; 00c3c: v_or_b32_e32 v2, 0x1200, v1
    dd 0xd6340103, 0x1bfc0501, 0x00001200    ; 00c44: v_bitop3_b32 v3, v1, s2, 0x1200 bitop3:0xc8
    dd 0xbf870091    ; 00c50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00c54: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00c60: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00c64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00c68: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00c70: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00c74: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00c78: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00c80: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00c84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01370080, 0x366a3637    ; 00c88: v_dual_cndmask_b32 v55, 0, v55, s1 :: v_dual_cndmask_b32 v54, 0, v54, vcc_lo
    dd 0xcf249080, 0x6a160080, 0x17011716    ; 00c94: v_dual_cndmask_b32 v22, 0, v22, vcc_lo :: v_dual_cndmask_b32 v23, 0, v23, s1
    dd 0x8b017e08    ; 00ca0: s_and_b32 s1, s8, exec_lo
    dd 0xbfa10035    ; 00ca4: s_cbranch_scc0 53
    dd 0xbf88ff83    ; 00ca8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00001400    ; 00cac: v_or_b32_e32 v2, 0x1400, v1
    dd 0xd6340101, 0x1bfc0501, 0x00001400    ; 00cb4: v_bitop3_b32 v1, v1, s2, 0x1400 bitop3:0xc8
    dd 0xbf870091    ; 00cc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540103    ; 00cc4: v_dual_lshrrev_b32 v3, s5, v2 :: v_dual_bitop2_b32 v28, 1, v1 bitop3:0x54
    dd 0x30060682    ; 00cd0: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf880f9f    ; 00cd4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00cd8: ds_load_b32 v3, v3 offset:60
    dd 0xbfc60000    ; 00ce0: s_wait_dscnt 0x0
    dd 0x7c920701    ; 00ce4: v_cmp_lt_u32_e32 vcc_lo, v1, v3
    dd 0xd4490001, 0x0202071c    ; 00ce8: v_cmp_lt_u32_e64 s1, v28, v3
    dd 0x8c6a6a01    ; 00cf0: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00cf4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01390080, 0x386a3839    ; 00cf8: v_dual_cndmask_b32 v57, 0, v57, s1 :: v_dual_cndmask_b32 v56, 0, v56, vcc_lo
    dd 0xcf249080, 0x6a180080, 0x19011918    ; 00d04: v_dual_cndmask_b32 v24, 0, v24, vcc_lo :: v_dual_cndmask_b32 v25, 0, v25, s1
    dd 0xbf0aff07, 0x00001800    ; 00d10: s_cmp_lt_u32 s7, 0x1800
    dd 0xbfa20018    ; 00d18: s_cbranch_scc1 24
    dd 0x4a0204ff, 0x00000200    ; 00d1c: v_add_nc_u32_e32 v1, 0x200, v2
    dd 0xbf870091    ; 00d24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32040205    ; 00d28: v_lshrrev_b32_e32 v2, s5, v1
    dd 0xcf452082, 0x00020002, 0x01400102    ; 00d2c: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_bitop2_b32 v1, s2, v1 bitop3:0x40
    dd 0xbf880f9f    ; 00d38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00d3c: ds_load_b32 v2, v2 offset:60
    dd 0xbf88ff87    ; 00d44: s_wait_alu depctr_vm_vsrc(1)
    dd 0x38060281    ; 00d48: v_or_b32_e32 v3, 1, v1
    dd 0xbfc60000    ; 00d4c: s_wait_dscnt 0x0
    dd 0x7c920501    ; 00d50: v_cmp_lt_u32_e32 vcc_lo, v1, v2
    dd 0xbf8704a2    ; 00d54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4490001, 0x02020503    ; 00d58: v_cmp_lt_u32_e64 s1, v3, v2
    dd 0x8c6a6a01    ; 00d60: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xcf249080, 0x013b0080, 0x3a6a3a3b    ; 00d64: v_dual_cndmask_b32 v59, 0, v59, s1 :: v_dual_cndmask_b32 v58, 0, v58, vcc_lo
    dd 0xcf249080, 0x011b0080, 0x1a6a1a1b    ; 00d70: v_dual_cndmask_b32 v27, 0, v27, s1 :: v_dual_cndmask_b32 v26, 0, v26, vcc_lo
    dd 0x8aa38106    ; 00d7c: s_max_u32 s35, s6, 1
    dd 0xbf068004    ; 00d80: s_cmp_eq_u32 s4, 0
    dd 0x982280c1    ; 00d84: s_cselect_b32 s34, -1, 0
    dd 0xbf870009    ; 00d88: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a227e    ; 00d8c: s_and_b32 vcc_lo, exec_lo, s34
    dd 0xbfa41020    ; 00d90: s_cbranch_vccnz 4128
    dd 0x7c960a23    ; 00d94: v_cmp_le_u32_e32 vcc_lo, s35, v5
    dd 0x020a0a80    ; 00d98: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c960823    ; 00d9c: v_cmp_le_u32_e32 vcc_lo, s35, v4
    dd 0x02080880    ; 00da0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c9a4a0c    ; 00da4: v_cmp_ne_u32_e32 vcc_lo, s12, v37
    dd 0xbf8701c4    ; 00da8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x02020a80    ; 00dac: v_cndmask_b32_e32 v1, 0, v5, vcc_lo
    dd 0x7c960c23    ; 00db0: v_cmp_le_u32_e32 vcc_lo, s35, v6
    dd 0x020c0c80    ; 00db4: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0xbf88ff83    ; 00db8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28040304    ; 00dbc: v_max_u32_e32 v2, v4, v1
    dd 0x7c94480c    ; 00dc0: v_cmp_eq_u32_e32 vcc_lo, s12, v36
    dd 0xbf870122    ; 00dc4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00dc8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c944c0c    ; 00dcc: v_cmp_eq_u32_e32 vcc_lo, s12, v38
    dd 0x28040d01    ; 00dd0: v_max_u32_e32 v2, v1, v6
    dd 0xbf870141    ; 00dd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00dd8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c960e23    ; 00ddc: v_cmp_le_u32_e32 vcc_lo, s35, v7
    dd 0x020e0e80    ; 00de0: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c944e0c    ; 00de4: v_cmp_eq_u32_e32 vcc_lo, s12, v39
    dd 0x28040f01    ; 00de8: v_max_u32_e32 v2, v1, v7
    dd 0xbf870001    ; 00dec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x02020302    ; 00df0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088204    ; 00df4: s_cmp_gt_u32 s4, 2
    dd 0x981380c1    ; 00df8: s_cselect_b32 s19, -1, 0
    dd 0xbf0a8304    ; 00dfc: s_cmp_lt_u32 s4, 3
    dd 0xbfa20019    ; 00e00: s_cbranch_scc1 25
    dd 0x7c961023    ; 00e04: v_cmp_le_u32_e32 vcc_lo, s35, v8
    dd 0x02101080    ; 00e08: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c961223    ; 00e0c: v_cmp_le_u32_e32 vcc_lo, s35, v9
    dd 0x02121280    ; 00e10: v_cndmask_b32_e32 v9, 0, v9, vcc_lo
    dd 0xbf88ff83    ; 00e14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 00e18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041101    ; 00e1c: v_max_u32_e32 v2, v1, v8
    dd 0x7c94500c    ; 00e20: v_cmp_eq_u32_e32 vcc_lo, s12, v40
    dd 0x02020302    ; 00e24: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961423    ; 00e28: v_cmp_le_u32_e32 vcc_lo, s35, v10
    dd 0x02141480    ; 00e2c: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf870123    ; 00e30: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041301    ; 00e34: v_max_u32_e32 v2, v1, v9
    dd 0x7c94520c    ; 00e38: v_cmp_eq_u32_e32 vcc_lo, s12, v41
    dd 0x02020302    ; 00e3c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c94540c    ; 00e40: v_cmp_eq_u32_e32 vcc_lo, s12, v42
    dd 0xbf870092    ; 00e44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041501    ; 00e48: v_max_u32_e32 v2, v1, v10
    dd 0x02020302    ; 00e4c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961623    ; 00e50: v_cmp_le_u32_e32 vcc_lo, s35, v11
    dd 0x02161680    ; 00e54: v_cndmask_b32_e32 v11, 0, v11, vcc_lo
    dd 0x7c94560c    ; 00e58: v_cmp_eq_u32_e32 vcc_lo, s12, v43
    dd 0xbf870092    ; 00e5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041701    ; 00e60: v_max_u32_e32 v2, v1, v11
    dd 0x02020302    ; 00e64: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088404    ; 00e68: s_cmp_gt_u32 s4, 4
    dd 0x981180c1    ; 00e6c: s_cselect_b32 s17, -1, 0
    dd 0xbf0a8504    ; 00e70: s_cmp_lt_u32 s4, 5
    dd 0xbfa103c6    ; 00e74: s_cbranch_scc0 966
    dd 0xbf088604    ; 00e78: s_cmp_gt_u32 s4, 6
    dd 0x981080c1    ; 00e7c: s_cselect_b32 s16, -1, 0
    dd 0xbf0a8704    ; 00e80: s_cmp_lt_u32 s4, 7
    dd 0xbfa103df    ; 00e84: s_cbranch_scc0 991
    dd 0xbf088804    ; 00e88: s_cmp_gt_u32 s4, 8
    dd 0x980f80c1    ; 00e8c: s_cselect_b32 s15, -1, 0
    dd 0xbf0a8904    ; 00e90: s_cmp_lt_u32 s4, 9
    dd 0xbfa103f8    ; 00e94: s_cbranch_scc0 1016
    dd 0xbf088a04    ; 00e98: s_cmp_gt_u32 s4, 10
    dd 0x980e80c1    ; 00e9c: s_cselect_b32 s14, -1, 0
    dd 0xbf0a8b04    ; 00ea0: s_cmp_lt_u32 s4, 11
    dd 0xbfa20019    ; 00ea4: s_cbranch_scc1 25
    dd 0x7c963023    ; 00ea8: v_cmp_le_u32_e32 vcc_lo, s35, v24
    dd 0x02303080    ; 00eac: v_cndmask_b32_e32 v24, 0, v24, vcc_lo
    dd 0x7c963223    ; 00eb0: v_cmp_le_u32_e32 vcc_lo, s35, v25
    dd 0x02323280    ; 00eb4: v_cndmask_b32_e32 v25, 0, v25, vcc_lo
    dd 0xbf88ff83    ; 00eb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 00ebc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28043101    ; 00ec0: v_max_u32_e32 v2, v1, v24
    dd 0x7c94700c    ; 00ec4: v_cmp_eq_u32_e32 vcc_lo, s12, v56
    dd 0x02020302    ; 00ec8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c963423    ; 00ecc: v_cmp_le_u32_e32 vcc_lo, s35, v26
    dd 0x02343480    ; 00ed0: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0xbf870123    ; 00ed4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28043301    ; 00ed8: v_max_u32_e32 v2, v1, v25
    dd 0x7c94720c    ; 00edc: v_cmp_eq_u32_e32 vcc_lo, s12, v57
    dd 0x02020302    ; 00ee0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c94740c    ; 00ee4: v_cmp_eq_u32_e32 vcc_lo, s12, v58
    dd 0xbf870092    ; 00ee8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28043501    ; 00eec: v_max_u32_e32 v2, v1, v26
    dd 0x02020302    ; 00ef0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c963623    ; 00ef4: v_cmp_le_u32_e32 vcc_lo, s35, v27
    dd 0x02363680    ; 00ef8: v_cndmask_b32_e32 v27, 0, v27, vcc_lo
    dd 0x7c94760c    ; 00efc: v_cmp_eq_u32_e32 vcc_lo, s12, v59
    dd 0xbf870092    ; 00f00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28043701    ; 00f04: v_max_u32_e32 v2, v1, v27
    dd 0x02020302    ; 00f08: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x308c8a82    ; 00f0c: v_lshlrev_b32_e32 v70, 2, v69
    dd 0xd44a0001, 0x02028a80    ; 00f10: v_cmp_eq_u32_e64 s1, 0, v69
    dd 0xbe880080    ; 00f18: s_mov_b32 s8, 0
    dd 0x3a8e8cc0    ; 00f1c: v_xor_b32_e32 v71, 64, v70
    dd 0x3a908ca0    ; 00f20: v_xor_b32_e32 v72, 32, v70
    dd 0x3a928c90    ; 00f24: v_xor_b32_e32 v73, 16, v70
    dd 0x3a948c88    ; 00f28: v_xor_b32_e32 v74, 8, v70
    dd 0x3a968c84    ; 00f2c: v_xor_b32_e32 v75, 4, v70
    dd 0xbf880f83    ; 00f30: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x02000147    ; 00f34: ds_bpermute_b32 v2, v71, v1
    dd 0xbfc60000    ; 00f3c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f44: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x02000148    ; 00f4c: ds_bpermute_b32 v2, v72, v1
    dd 0xbfc60000    ; 00f54: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f5c: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f60: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x02000149    ; 00f64: ds_bpermute_b32 v2, v73, v1
    dd 0xbfc60000    ; 00f6c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f74: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0200014a    ; 00f7c: ds_bpermute_b32 v2, v74, v1
    dd 0xbfc60000    ; 00f84: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f8c: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0200014b    ; 00f94: ds_bpermute_b32 v2, v75, v1
    dd 0xbe822001    ; 00f9c: s_and_saveexec_b32 s2, s1
    dd 0xbfa50007    ; 00fa0: s_cbranch_execz 7
    dd 0xbfc60000    ; 00fa4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00fa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00fac: v_max_u32_e32 v1, v1, v2
    dd 0x7e040280    ; 00fb0: v_mov_b32_e32 v2, 0
    dd 0xbf880f9f    ; 00fb4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8200020, 0x00000102    ; 00fb8: ds_max_u32 v2, v1 offset:32
    dd 0x8c7e027e    ; 00fc0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 00fc4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00fc8: s_barrier_signal -1
    dd 0x7e060280    ; 00fcc: v_mov_b32_e32 v3, 0
    dd 0xbf07c10c    ; 00fd0: s_cmp_lg_u32 s12, -1
    dd 0xbe8200c1    ; 00fd4: s_mov_b32 s2, -1
    dd 0x828b803d    ; 00fd8: s_sub_co_ci_u32 s11, s61, 0
    dd 0xbf94ffff    ; 00fdc: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 00fe0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8d80020, 0x01000003    ; 00fe4: ds_load_b32 v1, v3 offset:32
    dd 0xbfc60000    ; 00fec: s_wait_dscnt 0x0
    dd 0x7e480501    ; 00ff0: v_readfirstlane_b32 s36, v1
    dd 0xbf0a2324    ; 00ff4: s_cmp_lt_u32 s36, s35
    dd 0xbfa203c0    ; 00ff8: s_cbranch_scc1 960
    dd 0x30020082    ; 00ffc: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x163898ff, 0x00000404    ; 01000: v_mul_u32_u24_e32 v28, 0x404, v76
    dd 0xd44c0002, 0x02028a82    ; 01008: v_cmp_gt_u32_e64 s2, 2, v69
    dd 0xd44c0003, 0x02028a84    ; 01010: v_cmp_gt_u32_e64 s3, 4, v69
    dd 0xd44c0004, 0x02028a88    ; 01018: v_cmp_gt_u32_e64 s4, 8, v69
    dd 0x4a0402ff, 0x0000007c    ; 01020: v_add_nc_u32_e32 v2, 0x7c, v1
    dd 0xd44c0005, 0x02028a90    ; 01028: v_cmp_gt_u32_e64 s5, 16, v69
    dd 0xd44a0006, 0x02028a9f    ; 01030: v_cmp_eq_u32_e64 s6, 31, v69
    dd 0xd44a0007, 0x020200ff, 0x000000ff    ; 01038: v_cmp_eq_u32_e64 s7, 0xff, v0
    dd 0xbe8800ff, 0x0000007c    ; 01044: s_mov_b32 s8, 0x7c
    dd 0xbf870259    ; 0104c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0xcf212081, 0x00000008, 0x1d400222    ; 01050: v_dual_mov_b32 v34, 1 :: v_dual_bitop2_b32 v29, s8, v2 bitop3:0x40
    dd 0x4a3c02ff, 0x00000078    ; 0105c: v_add_nc_u32_e32 v30, 0x78, v1
    dd 0x4a3e02ff, 0x00000070    ; 01064: v_add_nc_u32_e32 v31, 0x70, v1
    dd 0xca2000c1, 0x232002ff, 0x00000060    ; 0106c: v_dual_mov_b32 v35, -1 :: v_dual_add_nc_u32 v32, 0x60, v1
    dd 0xd6340521, 0x8bfd8101, 0x0000007c    ; 01078: v_bitop3_b32 v33, v1, 64, 0x7c bitop3:0x6c
    dd 0x363c3cff, 0x0000007c    ; 01084: v_and_b32_e32 v30, 0x7c, v30
    dd 0xbf870214    ; 0108c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x363e3eff, 0x0000007c    ; 01090: v_and_b32_e32 v31, 0x7c, v31
    dd 0x364040ff, 0x0000007c    ; 01098: v_and_b32_e32 v32, 0x7c, v32
    dd 0xbfa00030    ; 010a0: s_branch 48
    dd 0x8c7e087e    ; 010a4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 010a8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 010ac: s_barrier_signal -1
    dd 0xbf94ffff    ; 010b0: s_barrier_wait 0xffff
    dd 0xbf883f83    ; 010b4: s_wait_alu depctr_va_vdst(3) depctr_vm_vsrc(0)
    dd 0xd8d80034, 0x01000003    ; 010b8: ds_load_b32 v1, v3 offset:52
    dd 0xbfc60000    ; 010c0: s_wait_dscnt 0x0
    dd 0x7e100501    ; 010c4: v_readfirstlane_b32 s8, v1
    dd 0xbf06c108    ; 010c8: s_cmp_eq_u32 s8, -1
    dd 0xbfa2001f    ; 010cc: s_cbranch_scc1 31
    dd 0xbf882f9f    ; 010d0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbf80030, 0x3c000003    ; 010d4: ds_load_b96 v[60:62], v3 offset:48
    dd 0x840b25c1    ; 010dc: s_lshl_b32 s11, -1, s37
    dd 0xbfc60000    ; 010e0: s_wait_dscnt 0x0
    dd 0x7e12053c    ; 010e4: v_readfirstlane_b32 s9, v60
    dd 0x84092509    ; 010e8: s_lshl_b32 s9, s9, s37
    dd 0xbf870009    ; 010ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81a40924    ; 010f0: s_sub_co_i32 s36, s36, s9
    dd 0xbe891e0b    ; 010f4: s_not_b32 s9, s11
    dd 0x818b2324    ; 010f8: s_sub_co_i32 s11, s36, s35
    dd 0x81a60924    ; 010fc: s_sub_co_i32 s38, s36, s9
    dd 0xbf08090b    ; 01100: s_cmp_gt_u32 s11, s9
    dd 0x7e16053e    ; 01104: v_readfirstlane_b32 s11, v62
    dd 0x98232326    ; 01108: s_cselect_b32 s35, s38, s35
    dd 0xbf08ff08, 0x00000200    ; 0110c: s_cmp_gt_u32 s8, 0x200
    dd 0x982680c1    ; 01114: s_cselect_b32 s38, -1, 0
    dd 0xbf0aff08, 0x00000201    ; 01118: s_cmp_lt_u32 s8, 0x201
    dd 0x980980c1    ; 01120: s_cselect_b32 s9, -1, 0
    dd 0xbf068025    ; 01124: s_cmp_eq_u32 s37, 0
    dd 0x982580c1    ; 01128: s_cselect_b32 s37, -1, 0
    dd 0xbf8704a9    ; 0112c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8c092509    ; 01130: s_or_b32 s9, s9, s37
    dd 0x8b252526    ; 01134: s_and_b32 s37, s38, s37
    dd 0x8c262509    ; 01138: s_or_b32 s38, s9, s37
    dd 0xbf870009    ; 0113c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b267e26    ; 01140: s_and_b32 s38, s38, exec_lo
    dd 0xbfa10007    ; 01144: s_cbranch_scc0 7
    dd 0xbfa00369    ; 01148: s_branch 873
    dd 0xbe8900c1    ; 0114c: s_mov_b32 s9, -1
    dd 0xbea500c1    ; 01150: s_mov_b32 s37, -1
    dd 0xbf870499    ; 01154: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c262509    ; 01158: s_or_b32 s38, s9, s37
    dd 0x8b267e26    ; 0115c: s_and_b32 s38, s38, exec_lo
    dd 0xbfa20363    ; 01160: s_cbranch_scc1 867
    dd 0x81882324    ; 01164: s_sub_co_i32 s8, s36, s35
    dd 0xbf870499    ; 01168: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe890a08    ; 0116c: s_clz_i32_u32 s9, s8
    dd 0x81890998    ; 01170: s_sub_co_i32 s9, 24, s9
    dd 0xbf08ff08, 0x000000ff    ; 01174: s_cmp_gt_u32 s8, 0xff
    dd 0x98258009    ; 0117c: s_cselect_b32 s37, s9, 0
    dd 0x8b6a227e    ; 01180: s_and_b32 vcc_lo, exec_lo, s34
    dd 0xbfa40043    ; 01184: s_cbranch_vccnz 67
    dd 0x7c960823    ; 01188: v_cmp_le_u32_e32 vcc_lo, s35, v4
    dd 0xd44e0008, 0x02020824    ; 0118c: v_cmp_ge_u32_e64 s8, s36, v4
    dd 0x8b09086a    ; 01194: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01198: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0119c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50008    ; 011a0: s_cbranch_execz 8
    dd 0x4c020824    ; 011a4: v_sub_nc_u32_e32 v1, s36, v4
    dd 0xbf870091    ; 011a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 011ac: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 011b0: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 011b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 011bc: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 011c4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960a23    ; 011c8: v_cmp_le_u32_e32 vcc_lo, s35, v5
    dd 0xd44e0008, 0x02020a24    ; 011cc: v_cmp_ge_u32_e64 s8, s36, v5
    dd 0x8b09086a    ; 011d4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 011d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 011dc: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 011e0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 011e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c020a24    ; 011e8: v_sub_nc_u32_e32 v1, s36, v5
    dd 0xbf870091    ; 011ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 011f0: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 011f4: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 011fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01200: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01208: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960c23    ; 0120c: v_cmp_le_u32_e32 vcc_lo, s35, v6
    dd 0xd44e0008, 0x02020c24    ; 01210: v_cmp_ge_u32_e64 s8, s36, v6
    dd 0x8b09086a    ; 01218: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0121c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01220: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01224: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01228: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c020c24    ; 0122c: v_sub_nc_u32_e32 v1, s36, v6
    dd 0xbf870091    ; 01230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01234: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01238: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01240: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01244: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0124c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960e23    ; 01250: v_cmp_le_u32_e32 vcc_lo, s35, v7
    dd 0xd44e0008, 0x02020e24    ; 01254: v_cmp_ge_u32_e64 s8, s36, v7
    dd 0x8b09086a    ; 0125c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01260: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01264: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01268: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0126c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c020e24    ; 01270: v_sub_nc_u32_e32 v1, s36, v7
    dd 0xbf870091    ; 01274: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01278: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 0127c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01284: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01288: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01290: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 01294: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e13    ; 01298: s_and_b32 s8, s19, exec_lo
    dd 0xbfa20009    ; 0129c: s_cbranch_scc1 9
    dd 0x8b087e11    ; 012a0: s_and_b32 s8, s17, exec_lo
    dd 0xbfa2004e    ; 012a4: s_cbranch_scc1 78
    dd 0x8b087e10    ; 012a8: s_and_b32 s8, s16, exec_lo
    dd 0xbfa20093    ; 012ac: s_cbranch_scc1 147
    dd 0x8b087e0f    ; 012b0: s_and_b32 s8, s15, exec_lo
    dd 0xbfa200d8    ; 012b4: s_cbranch_scc1 216
    dd 0x8b087e0e    ; 012b8: s_and_b32 s8, s14, exec_lo
    dd 0xbfa2011d    ; 012bc: s_cbranch_scc1 285
    dd 0xbfa00160    ; 012c0: s_branch 352
    dd 0x7c961023    ; 012c4: v_cmp_le_u32_e32 vcc_lo, s35, v8
    dd 0xd44e0008, 0x02021024    ; 012c8: v_cmp_ge_u32_e64 s8, s36, v8
    dd 0x8b09086a    ; 012d0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 012d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 012d8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 012dc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 012e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021024    ; 012e4: v_sub_nc_u32_e32 v1, s36, v8
    dd 0xbf870091    ; 012e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 012ec: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 012f0: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 012f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 012fc: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01304: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961223    ; 01308: v_cmp_le_u32_e32 vcc_lo, s35, v9
    dd 0xd44e0008, 0x02021224    ; 0130c: v_cmp_ge_u32_e64 s8, s36, v9
    dd 0x8b09086a    ; 01314: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01318: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0131c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01320: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01324: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021224    ; 01328: v_sub_nc_u32_e32 v1, s36, v9
    dd 0xbf870091    ; 0132c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01330: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01334: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 0133c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01340: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01348: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961423    ; 0134c: v_cmp_le_u32_e32 vcc_lo, s35, v10
    dd 0xd44e0008, 0x02021424    ; 01350: v_cmp_ge_u32_e64 s8, s36, v10
    dd 0x8b09086a    ; 01358: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0135c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01360: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01364: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01368: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021424    ; 0136c: v_sub_nc_u32_e32 v1, s36, v10
    dd 0xbf870091    ; 01370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01374: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01378: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01380: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01384: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0138c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961623    ; 01390: v_cmp_le_u32_e32 vcc_lo, s35, v11
    dd 0xd44e0008, 0x02021624    ; 01394: v_cmp_ge_u32_e64 s8, s36, v11
    dd 0x8b09086a    ; 0139c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 013a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 013a4: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 013a8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 013ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021624    ; 013b0: v_sub_nc_u32_e32 v1, s36, v11
    dd 0xbf870091    ; 013b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 013b8: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 013bc: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 013c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 013c8: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 013d0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 013d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e11    ; 013d8: s_and_b32 s8, s17, exec_lo
    dd 0xbfa1ffb2    ; 013dc: s_cbranch_scc0 65458
    dd 0x7c961823    ; 013e0: v_cmp_le_u32_e32 vcc_lo, s35, v12
    dd 0xd44e0008, 0x02021824    ; 013e4: v_cmp_ge_u32_e64 s8, s36, v12
    dd 0x8b09086a    ; 013ec: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 013f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 013f4: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 013f8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 013fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021824    ; 01400: v_sub_nc_u32_e32 v1, s36, v12
    dd 0xbf870091    ; 01404: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01408: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 0140c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01414: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01418: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01420: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961a23    ; 01424: v_cmp_le_u32_e32 vcc_lo, s35, v13
    dd 0xd44e0008, 0x02021a24    ; 01428: v_cmp_ge_u32_e64 s8, s36, v13
    dd 0x8b09086a    ; 01430: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01434: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01438: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 0143c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01440: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021a24    ; 01444: v_sub_nc_u32_e32 v1, s36, v13
    dd 0xbf870091    ; 01448: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 0144c: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01450: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01458: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0145c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01464: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961c23    ; 01468: v_cmp_le_u32_e32 vcc_lo, s35, v14
    dd 0xd44e0008, 0x02021c24    ; 0146c: v_cmp_ge_u32_e64 s8, s36, v14
    dd 0x8b09086a    ; 01474: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01478: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0147c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01480: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01484: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021c24    ; 01488: v_sub_nc_u32_e32 v1, s36, v14
    dd 0xbf870091    ; 0148c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01490: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01494: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 0149c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 014a0: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 014a8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961e23    ; 014ac: v_cmp_le_u32_e32 vcc_lo, s35, v15
    dd 0xd44e0008, 0x02021e24    ; 014b0: v_cmp_ge_u32_e64 s8, s36, v15
    dd 0x8b09086a    ; 014b8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 014bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 014c0: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 014c4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 014c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021e24    ; 014cc: v_sub_nc_u32_e32 v1, s36, v15
    dd 0xbf870091    ; 014d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 014d4: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 014d8: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 014e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 014e4: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 014ec: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 014f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e10    ; 014f4: s_and_b32 s8, s16, exec_lo
    dd 0xbfa1ff6d    ; 014f8: s_cbranch_scc0 65389
    dd 0x7c962023    ; 014fc: v_cmp_le_u32_e32 vcc_lo, s35, v16
    dd 0xd44e0008, 0x02022024    ; 01500: v_cmp_ge_u32_e64 s8, s36, v16
    dd 0x8b09086a    ; 01508: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0150c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01510: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01514: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01518: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022024    ; 0151c: v_sub_nc_u32_e32 v1, s36, v16
    dd 0xbf870091    ; 01520: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01524: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01528: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01530: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01534: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0153c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962223    ; 01540: v_cmp_le_u32_e32 vcc_lo, s35, v17
    dd 0xd44e0008, 0x02022224    ; 01544: v_cmp_ge_u32_e64 s8, s36, v17
    dd 0x8b09086a    ; 0154c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01550: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01554: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01558: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0155c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022224    ; 01560: v_sub_nc_u32_e32 v1, s36, v17
    dd 0xbf870091    ; 01564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01568: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 0156c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01574: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01578: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01580: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962423    ; 01584: v_cmp_le_u32_e32 vcc_lo, s35, v18
    dd 0xd44e0008, 0x02022424    ; 01588: v_cmp_ge_u32_e64 s8, s36, v18
    dd 0x8b09086a    ; 01590: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01594: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01598: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 0159c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 015a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022424    ; 015a4: v_sub_nc_u32_e32 v1, s36, v18
    dd 0xbf870091    ; 015a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 015ac: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 015b0: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 015b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 015bc: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 015c4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962623    ; 015c8: v_cmp_le_u32_e32 vcc_lo, s35, v19
    dd 0xd44e0008, 0x02022624    ; 015cc: v_cmp_ge_u32_e64 s8, s36, v19
    dd 0x8b09086a    ; 015d4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 015d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 015dc: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 015e0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 015e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022624    ; 015e8: v_sub_nc_u32_e32 v1, s36, v19
    dd 0xbf870091    ; 015ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 015f0: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 015f4: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 015fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01600: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01608: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 0160c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e0f    ; 01610: s_and_b32 s8, s15, exec_lo
    dd 0xbfa1ff28    ; 01614: s_cbranch_scc0 65320
    dd 0x7c962823    ; 01618: v_cmp_le_u32_e32 vcc_lo, s35, v20
    dd 0xd44e0008, 0x02022824    ; 0161c: v_cmp_ge_u32_e64 s8, s36, v20
    dd 0x8b09086a    ; 01624: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01628: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0162c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01630: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01634: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022824    ; 01638: v_sub_nc_u32_e32 v1, s36, v20
    dd 0xbf870091    ; 0163c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01640: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01644: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 0164c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01650: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01658: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962a23    ; 0165c: v_cmp_le_u32_e32 vcc_lo, s35, v21
    dd 0xd44e0008, 0x02022a24    ; 01660: v_cmp_ge_u32_e64 s8, s36, v21
    dd 0x8b09086a    ; 01668: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0166c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01670: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01674: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01678: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022a24    ; 0167c: v_sub_nc_u32_e32 v1, s36, v21
    dd 0xbf870091    ; 01680: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01684: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01688: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01690: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01694: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0169c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962c23    ; 016a0: v_cmp_le_u32_e32 vcc_lo, s35, v22
    dd 0xd44e0008, 0x02022c24    ; 016a4: v_cmp_ge_u32_e64 s8, s36, v22
    dd 0x8b09086a    ; 016ac: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 016b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 016b4: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 016b8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 016bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022c24    ; 016c0: v_sub_nc_u32_e32 v1, s36, v22
    dd 0xbf870091    ; 016c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 016c8: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 016cc: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 016d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 016d8: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 016e0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962e23    ; 016e4: v_cmp_le_u32_e32 vcc_lo, s35, v23
    dd 0xd44e0008, 0x02022e24    ; 016e8: v_cmp_ge_u32_e64 s8, s36, v23
    dd 0x8b09086a    ; 016f0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 016f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 016f8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 016fc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01700: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022e24    ; 01704: v_sub_nc_u32_e32 v1, s36, v23
    dd 0xbf870091    ; 01708: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 0170c: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01710: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01718: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0171c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01724: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 01728: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e0e    ; 0172c: s_and_b32 s8, s14, exec_lo
    dd 0xbfa10044    ; 01730: s_cbranch_scc0 68
    dd 0x7c963023    ; 01734: v_cmp_le_u32_e32 vcc_lo, s35, v24
    dd 0xd44e0008, 0x02023024    ; 01738: v_cmp_ge_u32_e64 s8, s36, v24
    dd 0x8b09086a    ; 01740: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01744: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01748: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 0174c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01750: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023024    ; 01754: v_sub_nc_u32_e32 v1, s36, v24
    dd 0xbf870091    ; 01758: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 0175c: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 01760: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01768: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0176c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01774: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963223    ; 01778: v_cmp_le_u32_e32 vcc_lo, s35, v25
    dd 0xd44e0008, 0x02023224    ; 0177c: v_cmp_ge_u32_e64 s8, s36, v25
    dd 0x8b09086a    ; 01784: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01788: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0178c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01790: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01794: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023224    ; 01798: v_sub_nc_u32_e32 v1, s36, v25
    dd 0xbf870091    ; 0179c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 017a0: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 017a4: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 017ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 017b0: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 017b8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963423    ; 017bc: v_cmp_le_u32_e32 vcc_lo, s35, v26
    dd 0xd44e0008, 0x02023424    ; 017c0: v_cmp_ge_u32_e64 s8, s36, v26
    dd 0x8b09086a    ; 017c8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 017cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 017d0: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 017d4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 017d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023424    ; 017dc: v_sub_nc_u32_e32 v1, s36, v26
    dd 0xbf870091    ; 017e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 017e4: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 017e8: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 017f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 017f4: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 017fc: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963623    ; 01800: v_cmp_le_u32_e32 vcc_lo, s35, v27
    dd 0xd44e0008, 0x02023624    ; 01804: v_cmp_ge_u32_e64 s8, s36, v27
    dd 0x8b09086a    ; 0180c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01810: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01814: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01818: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0181c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023624    ; 01820: v_sub_nc_u32_e32 v1, s36, v27
    dd 0xbf870091    ; 01824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020225    ; 01828: v_lshrrev_b32_e32 v1, s37, v1
    dd 0xd6460001, 0x04710501    ; 0182c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01834: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01838: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01840: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 01844: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01848: s_barrier_signal -1
    dd 0x7e100500    ; 0184c: v_readfirstlane_b32 s8, v0
    dd 0x85098508    ; 01850: s_lshr_b32 s9, s8, 5
    dd 0xbf94ffff    ; 01854: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 01858: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81140, 0x01000044    ; 0185c: ds_load_b32 v1, v68 offset:4416
    dd 0xd8d81544, 0x02000044    ; 01864: ds_load_b32 v2, v68 offset:5444
    dd 0xd8d81948, 0x3c000044    ; 0186c: ds_load_b32 v60, v68 offset:6472
    dd 0xd8d81d4c, 0x3d000044    ; 01874: ds_load_b32 v61, v68 offset:7500
    dd 0xd8d82150, 0x3e000044    ; 0187c: ds_load_b32 v62, v68 offset:8528
    dd 0xd8d82554, 0x3f000044    ; 01884: ds_load_b32 v63, v68 offset:9556
    dd 0xd8d82958, 0x40000044    ; 0188c: ds_load_b32 v64, v68 offset:10584
    dd 0xd8d82d5c, 0x41000044    ; 01894: ds_load_b32 v65, v68 offset:11612
    dd 0xbfc60006    ; 0189c: s_wait_dscnt 0x6
    dd 0x4a020302    ; 018a0: v_add_nc_u32_e32 v1, v2, v1
    dd 0xbf880f9f    ; 018a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83160, 0x02000044    ; 018a8: ds_load_b32 v2, v68 offset:12640
    dd 0xd8d83564, 0x42000044    ; 018b0: ds_load_b32 v66, v68 offset:13668
    dd 0xbfc60006    ; 018b8: s_wait_dscnt 0x6
    dd 0xd6550001, 0x04f6033c    ; 018bc: v_add3_u32 v1, v60, v1, v61
    dd 0xbf880f9f    ; 018c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83968, 0x3c000044    ; 018c8: ds_load_b32 v60, v68 offset:14696
    dd 0xd8d83d6c, 0x3d000044    ; 018d0: ds_load_b32 v61, v68 offset:15724
    dd 0xbfc60006    ; 018d8: s_wait_dscnt 0x6
    dd 0xd6550001, 0x04fe033e    ; 018dc: v_add3_u32 v1, v62, v1, v63
    dd 0xbf880f9f    ; 018e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84170, 0x3e000044    ; 018e8: ds_load_b32 v62, v68 offset:16752
    dd 0xd8d84574, 0x3f000044    ; 018f0: ds_load_b32 v63, v68 offset:17780
    dd 0xd8d84978, 0x43000044    ; 018f8: ds_load_b32 v67, v68 offset:18808
    dd 0xd8d84d7c, 0x4d000044    ; 01900: ds_load_b32 v77, v68 offset:19836
    dd 0xd8341140, 0x00000344    ; 01908: ds_store_b32 v68, v3 offset:4416
    dd 0xd8341544, 0x00000344    ; 01910: ds_store_b32 v68, v3 offset:5444
    dd 0xd8341948, 0x00000344    ; 01918: ds_store_b32 v68, v3 offset:6472
    dd 0xd8341d4c, 0x00000344    ; 01920: ds_store_b32 v68, v3 offset:7500
    dd 0xd8342150, 0x00000344    ; 01928: ds_store_b32 v68, v3 offset:8528
    dd 0xd8342554, 0x00000344    ; 01930: ds_store_b32 v68, v3 offset:9556
    dd 0xd8342958, 0x00000344    ; 01938: ds_store_b32 v68, v3 offset:10584
    dd 0xd8342d5c, 0x00000344    ; 01940: ds_store_b32 v68, v3 offset:11612
    dd 0xd8343160, 0x00000344    ; 01948: ds_store_b32 v68, v3 offset:12640
    dd 0xd8343564, 0x00000344    ; 01950: ds_store_b32 v68, v3 offset:13668
    dd 0xd8343968, 0x00000344    ; 01958: ds_store_b32 v68, v3 offset:14696
    dd 0xd8343d6c, 0x00000344    ; 01960: ds_store_b32 v68, v3 offset:15724
    dd 0xd8344170, 0x00000344    ; 01968: ds_store_b32 v68, v3 offset:16752
    dd 0xd8344574, 0x00000344    ; 01970: ds_store_b32 v68, v3 offset:17780
    dd 0xd8344978, 0x00000344    ; 01978: ds_store_b32 v68, v3 offset:18808
    dd 0xd8344d7c, 0x00000344    ; 01980: ds_store_b32 v68, v3 offset:19836
    dd 0xbfc60018    ; 01988: s_wait_dscnt 0x18
    dd 0xd6550001, 0x05060340    ; 0198c: v_add3_u32 v1, v64, v1, v65
    dd 0xbfc60016    ; 01994: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 01998: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x050a0302    ; 0199c: v_add3_u32 v1, v2, v1, v66
    dd 0xbfc60014    ; 019a4: s_wait_dscnt 0x14
    dd 0xd6550001, 0x04f6033c    ; 019a8: v_add3_u32 v1, v60, v1, v61
    dd 0xbfc60012    ; 019b0: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 019b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x04fe033e    ; 019b8: v_add3_u32 v1, v62, v1, v63
    dd 0xbfc60010    ; 019c0: s_wait_dscnt 0x10
    dd 0xd6550001, 0x05360343    ; 019c4: v_add3_u32 v1, v67, v1, v77
    dd 0xbf880f9f    ; 019cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0200011d    ; 019d0: ds_bpermute_b32 v2, v29, v1
    dd 0xbfc60000    ; 019d8: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00050102    ; 019dc: v_cndmask_b32_e64 v2, v2, 0, s1
    dd 0xbf870001    ; 019e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a040302    ; 019e8: v_add_nc_u32_e32 v2, v2, v1
    dd 0xbf880f9f    ; 019ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c00021e    ; 019f0: ds_bpermute_b32 v60, v30, v2
    dd 0xbfc60000    ; 019f8: s_wait_dscnt 0x0
    dd 0xd501003c, 0x0009013c    ; 019fc: v_cndmask_b32_e64 v60, v60, 0, s2
    dd 0xbf88ff83    ; 01a04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a0c: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbf880f9f    ; 01a10: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c00021f    ; 01a14: ds_bpermute_b32 v60, v31, v2
    dd 0xbfc60000    ; 01a1c: s_wait_dscnt 0x0
    dd 0xd501003c, 0x000d013c    ; 01a20: v_cndmask_b32_e64 v60, v60, 0, s3
    dd 0xbf88ff83    ; 01a28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a30: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbf880f9f    ; 01a34: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c000220    ; 01a38: ds_bpermute_b32 v60, v32, v2
    dd 0xbfc60000    ; 01a40: s_wait_dscnt 0x0
    dd 0xd501003c, 0x0011013c    ; 01a44: v_cndmask_b32_e64 v60, v60, 0, s4
    dd 0xbf88ff83    ; 01a4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a54: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbf880f9f    ; 01a58: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c000221    ; 01a5c: ds_bpermute_b32 v60, v33, v2
    dd 0xbfc60000    ; 01a64: s_wait_dscnt 0x0
    dd 0xd501003c, 0x0015013c    ; 01a68: v_cndmask_b32_e64 v60, v60, 0, s5
    dd 0xbf88ff83    ; 01a70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a78: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbea62006    ; 01a7c: s_and_saveexec_b32 s38, s6
    dd 0x84278209    ; 01a80: s_lshl_b32 s39, s9, 2
    dd 0xbf870009    ; 01a84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e780227    ; 01a88: v_mov_b32_e32 v60, s39
    dd 0xbf880f9f    ; 01a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000023c    ; 01a90: ds_store_b32 v60, v2
    dd 0x8c7e267e    ; 01a98: s_or_b32 exec_lo, exec_lo, s38
    dd 0xbfc60000    ; 01a9c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01aa0: s_barrier_signal -1
    dd 0xbf078009    ; 01aa4: s_cmp_lg_u32 s9, 0
    dd 0x986a80c1    ; 01aa8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 01aac: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 01ab0: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 01ab4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x3c000003    ; 01ab8: ds_load_b128 v[60:63], v3
    dd 0xdbf80010, 0x40000003    ; 01ac0: ds_load_b96 v[64:66], v3 offset:16
    dd 0xbfc60001    ; 01ac8: s_wait_dscnt 0x1
    dd 0x02787880    ; 01acc: v_cndmask_b32_e32 v60, 0, v60, vcc_lo
    dd 0x986a80c1    ; 01ad0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 01ad4: s_cmp_gt_u32 s8, 0x5f
    dd 0x027a7a80    ; 01adc: v_cndmask_b32_e32 v61, 0, v61, vcc_lo
    dd 0x986a80c1    ; 01ae0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 01ae4: s_cmp_gt_u32 s8, 0x7f
    dd 0x027c7c80    ; 01aec: v_cndmask_b32_e32 v62, 0, v62, vcc_lo
    dd 0x986a80c1    ; 01af0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca607e80, 0x3d3c793d    ; 01af4: v_dual_cndmask_b32 v61, 0, v63 :: v_dual_add_nc_u32 v60, v61, v60
    dd 0xbf08ff08, 0x0000009f    ; 01afc: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 01b04: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 01b08: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 01b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf40913c, 0x003e0080, 0x3e6a403c    ; 01b10: v_dual_add_nc_u32 v60, v60, v62 :: v_dual_cndmask_b32 v62, 0, v64, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 01b1c: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 01b24: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a787b3c    ; 01b28: v_add_nc_u32_e32 v60, v60, v61
    dd 0x027a8280    ; 01b2c: v_cndmask_b32_e32 v61, 0, v65, vcc_lo
    dd 0xbf08ff08, 0x000000df    ; 01b30: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 01b38: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 01b3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a787d3c    ; 01b40: v_add_nc_u32_e32 v60, v60, v62
    dd 0xcf250080, 0x6a42013c, 0x3c003d3e    ; 01b44: v_dual_cndmask_b32 v62, 0, v66, vcc_lo :: v_dual_add_nc_u32 v60, v60, v61
    dd 0xbf870091    ; 01b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655003c, 0x040a7d3c    ; 01b54: v_add3_u32 v60, v60, v62, v2
    dd 0x4c04033c    ; 01b5c: v_sub_nc_u32_e32 v2, v60, v1
    dd 0xd44b0009, 0x0202780b    ; 01b60: v_cmp_le_u32_e64 s9, s11, v60
    dd 0x7c98780b    ; 01b68: v_cmp_gt_u32_e32 vcc_lo, s11, v60
    dd 0xbf8704a3    ; 01b6c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0008, 0x0202040b    ; 01b70: v_cmp_gt_u32_e64 s8, s11, v2
    dd 0x8b090809    ; 01b78: s_and_b32 s9, s9, s8
    dd 0xbe882009    ; 01b7c: s_and_saveexec_b32 s8, s9
    dd 0x4c04040b    ; 01b80: v_sub_nc_u32_e32 v2, s11, v2
    dd 0xbf880f9f    ; 01b84: s_wait_alu depctr_va_vdst(0)
    dd 0xdb780030, 0x00000003    ; 01b88: ds_store_b96 v3, v[0:2] offset:48
    dd 0x8c7e087e    ; 01b90: s_or_b32 exec_lo, exec_lo, s8
    dd 0x8b096a07    ; 01b94: s_and_b32 s9, s7, vcc_lo
    dd 0xbf870009    ; 01b98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01b9c: s_and_saveexec_b32 s8, s9
    dd 0xbfa5fd40    ; 01ba0: s_cbranch_execz 64832
    dd 0xd8340034, 0x00002303    ; 01ba4: ds_store_b32 v3, v35 offset:52
    dd 0xbfa0fd3d    ; 01bac: s_branch 64829
    dd 0xbe80007e    ; 01bb0: s_mov_b32 s0, exec_lo
    dd 0x7d98003d    ; 01bb4: v_cmpx_gt_u32_e32 s61, v0
    dd 0xbfa51e08    ; 01bb8: s_cbranch_execz 7688
    dd 0xbf0c833e    ; 01bbc: s_bitcmp0_b32 s62, 3
    dd 0xcf455082, 0x00000081, 0x01000002    ; 01bc0: v_dual_lshlrev_b32 v2, 2, v0 :: v_dual_lshrrev_b32 v1, 1, v0
    dd 0x98018384    ; 01bcc: s_cselect_b32 s1, 4, 3
    dd 0x7e060280    ; 01bd0: v_mov_b32_e32 v3, 0
    dd 0x840001c1    ; 01bd4: s_lshl_b32 s0, -1, s1
    dd 0xbe870080    ; 01bd8: s_mov_b32 s7, 0
    dd 0xbe821e00    ; 01bdc: s_not_b32 s2, s0
    dd 0xbf0c813e    ; 01be0: s_bitcmp0_b32 s62, 1
    dd 0x360c02ff, 0x0000007c    ; 01be4: v_and_b32_e32 v6, 0x7c, v1
    dd 0xcf212103, 0x00000087, 0x01400007    ; 01bec: v_dual_mov_b32 v7, v3 :: v_dual_bitop2_b32 v1, 7, v0 bitop3:0x40
    dd 0x980380c1    ; 01bf8: s_cselect_b32 s3, -1, 0
    dd 0xbf108018    ; 01bfc: s_cmp_eq_u64 s[24:25], 0
    dd 0x5008041a    ; 01c00: v_add_nc_u64_e32 v[4:5], s[26:27], v[2:3]
    dd 0x980480c1    ; 01c04: s_cselect_b32 s4, -1, 0
    dd 0xbf0c823e    ; 01c08: s_bitcmp0_b32 s62, 2
    dd 0x500c0c16    ; 01c0c: v_add_nc_u64_e32 v[6:7], s[22:23], v[6:7]
    dd 0x980580c1    ; 01c10: s_cselect_b32 s5, -1, 0
    dd 0xbf10801a    ; 01c14: s_cmp_eq_u64 s[26:27], 0
    dd 0x50100418    ; 01c18: v_add_nc_u64_e32 v[8:9], s[24:25], v[2:3]
    dd 0x980680c1    ; 01c1c: s_cselect_b32 s6, -1, 0
    dd 0xbf06803c    ; 01c20: s_cmp_eq_u32 s60, 0
    dd 0x980880c1    ; 01c24: s_cselect_b32 s8, -1, 0
    dd 0xbfa0000f    ; 01c28: s_branch 15
    dd 0x8c7e097e    ; 01c2c: s_or_b32 exec_lo, exec_lo, s9
    dd 0x4a0000ff, 0x00000100    ; 01c30: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0xbf88ff83    ; 01c38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500808ff, 0x00000400    ; 01c3c: v_add_nc_u64_e32 v[4:5], 0x400, v[4:5]
    dd 0x500c0cff, 0x00000080    ; 01c44: v_add_nc_u64_e32 v[6:7], 0x80, v[6:7]
    dd 0x501010ff, 0x00000400    ; 01c4c: v_add_nc_u64_e32 v[8:9], 0x400, v[8:9]
    dd 0x7c96003d    ; 01c54: v_cmp_le_u32_e32 vcc_lo, s61, v0
    dd 0x8c07076a    ; 01c58: s_or_b32 s7, vcc_lo, s7
    dd 0xbf870009    ; 01c5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e077e    ; 01c60: s_and_not1_b32 exec_lo, exec_lo, s7
    dd 0xbfa51ddd    ; 01c64: s_cbranch_execz 7645
    dd 0x7c96003c    ; 01c68: v_cmp_le_u32_e32 vcc_lo, s60, v0
    dd 0xd44c0000, 0x0202003c    ; 01c6c: v_cmp_gt_u32_e64 s0, s60, v0
    dd 0xd5010002, 0x01a90100    ; 01c74: v_cndmask_b32_e64 v2, v0, 0, vcc_lo
    dd 0xd501000a, 0x01a98300    ; 01c7c: v_cndmask_b32_e64 v10, v0, -1, vcc_lo
    dd 0x8f0a036a    ; 01c84: s_nor_b32 s10, vcc_lo, s3
    dd 0xbf870009    ; 01c88: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe89200a    ; 01c8c: s_and_saveexec_b32 s9, s10
    dd 0xbfa50009    ; 01c90: s_cbranch_execz 9
    dd 0xbf881f9f    ; 01c94: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000002, 0x00000006    ; 01c98: global_load_b32 v2, v[6:7], off
    dd 0xbfc00000    ; 01ca4: s_wait_loadcnt 0x0
    dd 0xd6560002, 0x04050702    ; 01ca8: v_lshl_or_b32 v2, v2, 3, v1
    dd 0xbf870001    ; 01cb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e140302    ; 01cb4: v_mov_b32_e32 v10, v2
    dd 0xbfc50000    ; 01cb8: s_wait_xcnt 0x0
    dd 0x8c7e097e    ; 01cbc: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf870009    ; 01cc0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a047e    ; 01cc4: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa40004    ; 01cc8: s_cbranch_vccnz 4
    dd 0xbf880f9f    ; 01ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05000000, 0x00000008    ; 01cd0: global_store_b32 v[8:9], v10, off
    dd 0x8b6a057e    ; 01cdc: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa30010    ; 01ce0: s_cbranch_vccz 16
    dd 0x8b6a067e    ; 01ce4: s_and_b32 vcc_lo, exec_lo, s6
    dd 0xbfa4ffd1    ; 01ce8: s_cbranch_vccnz 65489
    dd 0x8b6a087e    ; 01cec: s_and_b32 vcc_lo, exec_lo, s8
    dd 0xbfa40021    ; 01cf0: s_cbranch_vccnz 33
    dd 0xbf88ff83    ; 01cf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552081, 0x00020081, 0x0240020a    ; 01cf8: v_dual_lshrrev_b32 v10, 1, v2 :: v_dual_bitop2_b32 v2, 1, v2 bitop3:0x40
    dd 0xbf880f9f    ; 01d04: s_wait_alu depctr_va_vdst(0)
    dd 0xee05001c, 0x0001000a, 0x0000000a    ; 01d08: global_load_b32 v10, v10, s[28:29] scale_offset
    dd 0xbfc00000    ; 01d14: s_wait_loadcnt 0x0
    dd 0xd6560002, 0x0409030a    ; 01d18: v_lshl_or_b32 v2, v10, 1, v2
    dd 0xbfa00016    ; 01d20: s_branch 22
    dd 0xbe892000    ; 01d24: s_and_saveexec_b32 s9, s0
    dd 0xbfa5ffc0    ; 01d28: s_cbranch_execz 65472
    dd 0xbf88ff83    ; 01d2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552001, 0x000a0002, 0x0a400a02    ; 01d30: v_dual_lshrrev_b32 v2, s1, v10 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbf870001    ; 01d3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000c, 0x00710502    ; 01d40: v_lshl_add_u64 v[12:13], v[2:3], 2, s[28:29]
    dd 0xbf880f9f    ; 01d48: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000002, 0x0000000c    ; 01d4c: global_load_b32 v2, v[12:13], off
    dd 0xbfc00000    ; 01d58: s_wait_loadcnt 0x0
    dd 0xd6460002, 0x04280302    ; 01d5c: v_lshl_add_u32 v2, v2, s1, v10
    dd 0xbf880f9f    ; 01d64: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000004    ; 01d68: global_store_b32 v[4:5], v2, off
    dd 0xbfa0ffad    ; 01d74: s_branch 65453
    dd 0x7e040280    ; 01d78: v_mov_b32_e32 v2, 0
    dd 0xbf880f9f    ; 01d7c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x01000000, 0x00000004    ; 01d80: global_store_b32 v[4:5], v2, off
    dd 0xbfa0ffa8    ; 01d8c: s_branch 65448
    dd 0x7c961823    ; 01d90: v_cmp_le_u32_e32 vcc_lo, s35, v12
    dd 0x02181880    ; 01d94: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0x7c961a23    ; 01d98: v_cmp_le_u32_e32 vcc_lo, s35, v13
    dd 0x021a1a80    ; 01d9c: v_cndmask_b32_e32 v13, 0, v13, vcc_lo
    dd 0xbf88ff83    ; 01da0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 01da4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041901    ; 01da8: v_max_u32_e32 v2, v1, v12
    dd 0x7c94580c    ; 01dac: v_cmp_eq_u32_e32 vcc_lo, s12, v44
    dd 0x02020302    ; 01db0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961c23    ; 01db4: v_cmp_le_u32_e32 vcc_lo, s35, v14
    dd 0x021c1c80    ; 01db8: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0xbf870123    ; 01dbc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041b01    ; 01dc0: v_max_u32_e32 v2, v1, v13
    dd 0x7c945a0c    ; 01dc4: v_cmp_eq_u32_e32 vcc_lo, s12, v45
    dd 0x02020302    ; 01dc8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c945c0c    ; 01dcc: v_cmp_eq_u32_e32 vcc_lo, s12, v46
    dd 0xbf870092    ; 01dd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041d01    ; 01dd4: v_max_u32_e32 v2, v1, v14
    dd 0x02020302    ; 01dd8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961e23    ; 01ddc: v_cmp_le_u32_e32 vcc_lo, s35, v15
    dd 0x021e1e80    ; 01de0: v_cndmask_b32_e32 v15, 0, v15, vcc_lo
    dd 0x7c945e0c    ; 01de4: v_cmp_eq_u32_e32 vcc_lo, s12, v47
    dd 0xbf870092    ; 01de8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041f01    ; 01dec: v_max_u32_e32 v2, v1, v15
    dd 0x02020302    ; 01df0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088604    ; 01df4: s_cmp_gt_u32 s4, 6
    dd 0x981080c1    ; 01df8: s_cselect_b32 s16, -1, 0
    dd 0xbf0a8704    ; 01dfc: s_cmp_lt_u32 s4, 7
    dd 0xbfa2fc21    ; 01e00: s_cbranch_scc1 64545
    dd 0x7c962023    ; 01e04: v_cmp_le_u32_e32 vcc_lo, s35, v16
    dd 0x02202080    ; 01e08: v_cndmask_b32_e32 v16, 0, v16, vcc_lo
    dd 0x7c962223    ; 01e0c: v_cmp_le_u32_e32 vcc_lo, s35, v17
    dd 0x02222280    ; 01e10: v_cndmask_b32_e32 v17, 0, v17, vcc_lo
    dd 0xbf88ff83    ; 01e14: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 01e18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042101    ; 01e1c: v_max_u32_e32 v2, v1, v16
    dd 0x7c94600c    ; 01e20: v_cmp_eq_u32_e32 vcc_lo, s12, v48
    dd 0x02020302    ; 01e24: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962423    ; 01e28: v_cmp_le_u32_e32 vcc_lo, s35, v18
    dd 0x02242480    ; 01e2c: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0xbf870123    ; 01e30: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042301    ; 01e34: v_max_u32_e32 v2, v1, v17
    dd 0x7c94620c    ; 01e38: v_cmp_eq_u32_e32 vcc_lo, s12, v49
    dd 0x02020302    ; 01e3c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c94640c    ; 01e40: v_cmp_eq_u32_e32 vcc_lo, s12, v50
    dd 0xbf870092    ; 01e44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042501    ; 01e48: v_max_u32_e32 v2, v1, v18
    dd 0x02020302    ; 01e4c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962623    ; 01e50: v_cmp_le_u32_e32 vcc_lo, s35, v19
    dd 0x02262680    ; 01e54: v_cndmask_b32_e32 v19, 0, v19, vcc_lo
    dd 0x7c94660c    ; 01e58: v_cmp_eq_u32_e32 vcc_lo, s12, v51
    dd 0xbf870092    ; 01e5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042701    ; 01e60: v_max_u32_e32 v2, v1, v19
    dd 0x02020302    ; 01e64: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088804    ; 01e68: s_cmp_gt_u32 s4, 8
    dd 0x980f80c1    ; 01e6c: s_cselect_b32 s15, -1, 0
    dd 0xbf0a8904    ; 01e70: s_cmp_lt_u32 s4, 9
    dd 0xbfa2fc08    ; 01e74: s_cbranch_scc1 64520
    dd 0x7c962823    ; 01e78: v_cmp_le_u32_e32 vcc_lo, s35, v20
    dd 0x02282880    ; 01e7c: v_cndmask_b32_e32 v20, 0, v20, vcc_lo
    dd 0x7c962a23    ; 01e80: v_cmp_le_u32_e32 vcc_lo, s35, v21
    dd 0x022a2a80    ; 01e84: v_cndmask_b32_e32 v21, 0, v21, vcc_lo
    dd 0xbf88ff83    ; 01e88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 01e8c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042901    ; 01e90: v_max_u32_e32 v2, v1, v20
    dd 0x7c94680c    ; 01e94: v_cmp_eq_u32_e32 vcc_lo, s12, v52
    dd 0x02020302    ; 01e98: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962c23    ; 01e9c: v_cmp_le_u32_e32 vcc_lo, s35, v22
    dd 0x022c2c80    ; 01ea0: v_cndmask_b32_e32 v22, 0, v22, vcc_lo
    dd 0xbf870123    ; 01ea4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042b01    ; 01ea8: v_max_u32_e32 v2, v1, v21
    dd 0x7c946a0c    ; 01eac: v_cmp_eq_u32_e32 vcc_lo, s12, v53
    dd 0x02020302    ; 01eb0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c946c0c    ; 01eb4: v_cmp_eq_u32_e32 vcc_lo, s12, v54
    dd 0xbf870092    ; 01eb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042d01    ; 01ebc: v_max_u32_e32 v2, v1, v22
    dd 0x02020302    ; 01ec0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962e23    ; 01ec4: v_cmp_le_u32_e32 vcc_lo, s35, v23
    dd 0x022e2e80    ; 01ec8: v_cndmask_b32_e32 v23, 0, v23, vcc_lo
    dd 0x7c946e0c    ; 01ecc: v_cmp_eq_u32_e32 vcc_lo, s12, v55
    dd 0xbf870092    ; 01ed0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042f01    ; 01ed4: v_max_u32_e32 v2, v1, v23
    dd 0x02020302    ; 01ed8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088a04    ; 01edc: s_cmp_gt_u32 s4, 10
    dd 0x980e80c1    ; 01ee0: s_cselect_b32 s14, -1, 0
    dd 0xbf0a8b04    ; 01ee4: s_cmp_lt_u32 s4, 11
    dd 0xbfa1fbef    ; 01ee8: s_cbranch_scc0 64495
    dd 0xbfa0fc07    ; 01eec: s_branch 64519
    dd 0x8d02c109    ; 01ef0: s_xor_b32 s2, s9, -1
    dd 0xbf870009    ; 01ef4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c022502    ; 01ef8: s_or_b32 s2, s2, s37
    dd 0xbf870009    ; 01efc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 01f00: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa309fb    ; 01f04: s_cbranch_vccz 2555
    dd 0xbe812000    ; 01f08: s_and_saveexec_b32 s1, s0
    dd 0xbfa5000f    ; 01f0c: s_cbranch_execz 15
    dd 0xf400208f, 0xf8000000    ; 01f10: s_load_b64 s[2:3], s[30:31], 0x0
    dd 0x8b00127e    ; 01f18: s_and_b32 s0, exec_lo, s18
    dd 0x98848081    ; 01f1c: s_cselect_b64 s[4:5], 1, 0
    dd 0x7e020280    ; 01f20: v_mov_b32_e32 v1, 0
    dd 0xbfc70000    ; 01f24: s_wait_kmcnt 0x0
    dd 0x81038103    ; 01f28: s_add_co_i32 s3, s3, 1
    dd 0xbf870009    ; 01f2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c820402    ; 01f30: s_or_b64 s[2:3], s[2:3], s[4:5]
    dd 0xbf88ff83    ; 01f34: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a02    ; 01f38: v_mov_b64_e32 v[2:3], s[2:3]
    dd 0xbf880f9f    ; 01f3c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c01e, 0x01000000, 0x00000001    ; 01f40: global_store_b64 v1, v[2:3], s[30:31]
    dd 0xbfc50000    ; 01f4c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01f50: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 01f54: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200080, 0x230288ff, 0x0000007c    ; 01f58: v_dual_mov_b32 v35, 0 :: v_dual_add_nc_u32 v2, 0x7c, v68
    dd 0x30020085    ; 01f64: v_lshlrev_b32_e32 v1, 5, v0
    dd 0xca200081, 0x2c0288ff, 0x00000078    ; 01f68: v_dual_mov_b32 v44, 1 :: v_dual_add_nc_u32 v3, 0x78, v68
    dd 0xbf880f9f    ; 01f74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002344    ; 01f78: ds_store_b32 v68, v35 offset:4416
    dd 0xd8341544, 0x00002344    ; 01f80: ds_store_b32 v68, v35 offset:5444
    dd 0xd8341948, 0x00002344    ; 01f88: ds_store_b32 v68, v35 offset:6472
    dd 0xd8341d4c, 0x00002344    ; 01f90: ds_store_b32 v68, v35 offset:7500
    dd 0xd8342150, 0x00002344    ; 01f98: ds_store_b32 v68, v35 offset:8528
    dd 0xd8342554, 0x00002344    ; 01fa0: ds_store_b32 v68, v35 offset:9556
    dd 0xd8342958, 0x00002344    ; 01fa8: ds_store_b32 v68, v35 offset:10584
    dd 0xd8342d5c, 0x00002344    ; 01fb0: ds_store_b32 v68, v35 offset:11612
    dd 0xd8343160, 0x00002344    ; 01fb8: ds_store_b32 v68, v35 offset:12640
    dd 0xd8343564, 0x00002344    ; 01fc0: ds_store_b32 v68, v35 offset:13668
    dd 0xd8343968, 0x00002344    ; 01fc8: ds_store_b32 v68, v35 offset:14696
    dd 0xd8343d6c, 0x00002344    ; 01fd0: ds_store_b32 v68, v35 offset:15724
    dd 0xd8344170, 0x00002344    ; 01fd8: ds_store_b32 v68, v35 offset:16752
    dd 0xd8344574, 0x00002344    ; 01fe0: ds_store_b32 v68, v35 offset:17780
    dd 0xd8344978, 0x00002344    ; 01fe8: ds_store_b32 v68, v35 offset:18808
    dd 0xd8344d7c, 0x00002344    ; 01ff0: ds_store_b32 v68, v35 offset:19836
    dd 0xbfc60000    ; 01ff8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01ffc: s_barrier_signal -1
    dd 0x364c04ff, 0x0000007c    ; 02000: v_and_b32_e32 v38, 0x7c, v2
    dd 0x4a0488ff, 0x00000070    ; 02008: v_add_nc_u32_e32 v2, 0x70, v68
    dd 0x4a0888ff, 0x00000060    ; 02010: v_add_nc_u32_e32 v4, 0x60, v68
    dd 0x164298ff, 0x00000404    ; 02018: v_mul_u32_u24_e32 v33, 0x404, v76
    dd 0xd44a0000, 0x02028a80    ; 02020: v_cmp_eq_u32_e64 s0, 0, v69
    dd 0x364e06ff, 0x0000007c    ; 02028: v_and_b32_e32 v39, 0x7c, v3
    dd 0xd44c0001, 0x02028a82    ; 02030: v_cmp_gt_u32_e64 s1, 2, v69
    dd 0x365004ff, 0x0000007c    ; 02038: v_and_b32_e32 v40, 0x7c, v2
    dd 0xd44c0002, 0x02028a84    ; 02040: v_cmp_gt_u32_e64 s2, 4, v69
    dd 0x365208ff, 0x0000007c    ; 02048: v_and_b32_e32 v41, 0x7c, v4
    dd 0xd44c0003, 0x02028a88    ; 02050: v_cmp_gt_u32_e64 s3, 8, v69
    dd 0xd634052a, 0x8bfd8144, 0x0000007c    ; 02058: v_bitop3_b32 v42, v68, 64, 0x7c bitop3:0x6c
    dd 0xd44c0004, 0x02028a90    ; 02064: v_cmp_gt_u32_e64 s4, 16, v69
    dd 0xd44a0005, 0x02028a9f    ; 0206c: v_cmp_eq_u32_e64 s5, 31, v69
    dd 0x3a5600ff, 0x000000ff    ; 02074: v_xor_b32_e32 v43, 0xff, v0
    dd 0x8b08c421    ; 0207c: s_and_b32 s8, s33, -4
    dd 0xbe890080    ; 02080: s_mov_b32 s9, 0
    dd 0xbe8b0080    ; 02084: s_mov_b32 s11, 0
    dd 0xbe8d0080    ; 02088: s_mov_b32 s13, 0
    dd 0xbe8e0080    ; 0208c: s_mov_b32 s14, 0
    dd 0xbe900080    ; 02090: s_mov_b32 s16, 0
    dd 0xbf94ffff    ; 02094: s_barrier_wait 0xffff
    dd 0xbfa00010    ; 02098: s_branch 16
    dd 0x8c7e067e    ; 0209c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 020a0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 020a4: s_barrier_signal -1
    dd 0x85060fff, 0xff000000    ; 020a8: s_lshr_b32 s6, 0xff000000, s15
    dd 0x81098109    ; 020b0: s_add_co_i32 s9, s9, 1
    dd 0x8c0e060e    ; 020b4: s_or_b32 s14, s14, s6
    dd 0xbf94ffff    ; 020b8: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 020bc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbf80030, 0x02000023    ; 020c0: ds_load_b96 v[2:4], v35 offset:48
    dd 0xbfc60000    ; 020c8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 020cc: s_barrier_signal -1
    dd 0x7e200502    ; 020d0: v_readfirstlane_b32 s16, v2
    dd 0x7e140504    ; 020d4: v_readfirstlane_b32 s10, v4
    dd 0xbf94ffff    ; 020d8: s_barrier_wait 0xffff
    dd 0x89868309    ; 020dc: s_min_u32 s6, s9, 3
    dd 0xbe930080    ; 020e0: s_mov_b32 s19, 0
    dd 0x840f8306    ; 020e4: s_lshl_b32 s15, s6, 3
    dd 0xbf870009    ; 020e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d11980f    ; 020ec: s_xor_b32 s17, s15, 24
    dd 0xbf068409    ; 020f0: s_cmp_eq_u32 s9, 4
    dd 0x981280c1    ; 020f4: s_cselect_b32 s18, -1, 0
    dd 0xbfa0000a    ; 020f8: s_branch 10
    dd 0x8c7e1f7e    ; 020fc: s_or_b32 exec_lo, exec_lo, s31
    dd 0xbfc60000    ; 02100: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02104: s_barrier_signal -1
    dd 0x810b0b1e    ; 02108: s_add_co_i32 s11, s30, s11
    dd 0x810d0d07    ; 0210c: s_add_co_i32 s13, s7, s13
    dd 0xbf94ffff    ; 02110: s_barrier_wait 0xffff
    dd 0xb7932000    ; 02114: s_addk_co_i32 s19, 0x2000
    dd 0xbf870009    ; 02118: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a3c13    ; 0211c: s_cmp_lt_u32 s19, s60
    dd 0xbfa1084a    ; 02120: s_cbranch_scc0 2122
    dd 0x4a5a0213    ; 02124: v_add_nc_u32_e32 v45, s19, v1
    dd 0xbe86007e    ; 02128: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 0212c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x26445a08    ; 02130: v_min_u32_e32 v34, s8, v45
    dd 0x38685a84    ; 02134: v_or_b32_e32 v52, 4, v45
    dd 0x38665a88    ; 02138: v_or_b32_e32 v51, 8, v45
    dd 0x38645a8c    ; 0213c: v_or_b32_e32 v50, 12, v45
    dd 0x38625a90    ; 02140: v_or_b32_e32 v49, 16, v45
    dd 0xd6520024, 0x00510522    ; 02144: v_lshl_add_u64 v[36:37], v[34:35], 2, s[20:21]
    dd 0x26446808    ; 0214c: v_min_u32_e32 v34, s8, v52
    dd 0x38605a94    ; 02150: v_or_b32_e32 v48, 20, v45
    dd 0x385e5a98    ; 02154: v_or_b32_e32 v47, 24, v45
    dd 0x385c5a9c    ; 02158: v_or_b32_e32 v46, 28, v45
    dd 0xbf88ff83    ; 0215c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6520002, 0x00510522    ; 02160: v_lshl_add_u64 v[2:3], v[34:35], 2, s[20:21]
    dd 0x26446608    ; 02168: v_min_u32_e32 v34, s8, v51
    dd 0xbf886f9f    ; 0216c: s_wait_alu depctr_va_vdst(6)
    dd 0xee05807c, 0x0000001e, 0x00000424    ; 02170: global_load_b96 v[30:32], v[36:37], off offset:4
    dd 0xbf881f9f    ; 0217c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x0000001a, 0x00000002    ; 02180: global_load_b128 v[26:29], v[2:3], off
    dd 0xd6520036, 0x00510522    ; 0218c: v_lshl_add_u64 v[54:55], v[34:35], 2, s[20:21]
    dd 0x26446408    ; 02194: v_min_u32_e32 v34, s8, v50
    dd 0xbf8700a1    ; 02198: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6520038, 0x00510522    ; 0219c: v_lshl_add_u64 v[56:57], v[34:35], 2, s[20:21]
    dd 0x26446208    ; 021a4: v_min_u32_e32 v34, s8, v49
    dd 0xd652003a, 0x00510522    ; 021a8: v_lshl_add_u64 v[58:59], v[34:35], 2, s[20:21]
    dd 0x26446008    ; 021b0: v_min_u32_e32 v34, s8, v48
    dd 0xbf8700a1    ; 021b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd652003c, 0x00510522    ; 021b8: v_lshl_add_u64 v[60:61], v[34:35], 2, s[20:21]
    dd 0x26445e08    ; 021c0: v_min_u32_e32 v34, s8, v47
    dd 0xd652003e, 0x00510522    ; 021c4: v_lshl_add_u64 v[62:63], v[34:35], 2, s[20:21]
    dd 0x26445c08    ; 021cc: v_min_u32_e32 v34, s8, v46
    dd 0xbf870001    ; 021d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520040, 0x00510522    ; 021d4: v_lshl_add_u64 v[64:65], v[34:35], 2, s[20:21]
    dd 0xbf88af9f    ; 021dc: s_wait_alu depctr_va_vdst(10)
    dd 0xee05c07c, 0x00000016, 0x00000036    ; 021e0: global_load_b128 v[22:25], v[54:55], off
    dd 0xbf888f9f    ; 021ec: s_wait_alu depctr_va_vdst(8)
    dd 0xee05c07c, 0x00000012, 0x00000038    ; 021f0: global_load_b128 v[18:21], v[56:57], off
    dd 0xbf886f9f    ; 021fc: s_wait_alu depctr_va_vdst(6)
    dd 0xee05c07c, 0x0000000e, 0x0000003a    ; 02200: global_load_b128 v[14:17], v[58:59], off
    dd 0xbf884f9f    ; 0220c: s_wait_alu depctr_va_vdst(4)
    dd 0xee05c07c, 0x0000000a, 0x0000003c    ; 02210: global_load_b128 v[10:13], v[60:61], off
    dd 0xbf882f9f    ; 0221c: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c07c, 0x00000006, 0x0000003e    ; 02220: global_load_b128 v[6:9], v[62:63], off
    dd 0xbf880f83    ; 0222c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05c07c, 0x00000002, 0x00000040    ; 02230: global_load_b128 v[2:5], v[64:65], off
    dd 0x7e4402ff, 0xff800000    ; 0223c: v_mov_b32_e32 v34, 0xff800000
    dd 0xbfc50000    ; 02244: s_wait_xcnt 0x0
    dd 0x7d9a5a0c    ; 02248: v_cmpx_ne_u32_e32 s12, v45
    dd 0xbfa50012    ; 0224c: s_cbranch_execz 18
    dd 0xbf881f9f    ; 02250: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000022, 0x00000024    ; 02254: global_load_b32 v34, v[36:37], off
    dd 0xbfc00000    ; 02260: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 02264: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02268: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364844ff, 0x7fffffff    ; 0226c: v_and_b32_e32 v36, 0x7fffffff, v34
    dd 0xbf8700a1    ; 02274: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a4880    ; 02278: v_cmp_ne_u32_e32 vcc_lo, 0, v36
    dd 0x02444480    ; 0227c: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c8244c1    ; 02280: v_cmp_lt_i32_e32 vcc_lo, -1, v34
    dd 0xd5010024, 0x01a9fec1, 0x80000000    ; 02284: v_cndmask_b32_e64 v36, -1, 0x80000000, vcc_lo
    dd 0xbf870001    ; 02290: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3a444524    ; 02294: v_xor_b32_e32 v34, v36, v34
    dd 0x8c7e067e    ; 02298: s_or_b32 exec_lo, exec_lo, s6
    dd 0xd44c0006, 0x02025a3c    ; 0229c: v_cmp_gt_u32_e64 s6, s60, v45
    dd 0x8b6a127e    ; 022a4: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000a    ; 022a8: s_cbranch_vccz 10
    dd 0x7c924410    ; 022ac: v_cmp_lt_u32_e32 vcc_lo, s16, v34
    dd 0xd44a0007, 0x02024410    ; 022b0: v_cmp_eq_u32_e64 s7, s16, v34
    dd 0x8b1e6a06    ; 022b8: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 022bc: s_and_b32 s6, s6, s7
    dd 0xd5010022, 0x00790280    ; 022c0: v_cndmask_b32_e64 v34, 0, 1, s30
    dd 0xd5010024, 0x00190280    ; 022c8: v_cndmask_b32_e64 v36, 0, 1, s6
    dd 0xbfa00015    ; 022d0: s_branch 21
    dd 0x3648440e    ; 022d4: v_and_b32_e32 v36, s14, v34
    dd 0xbf8704a1    ; 022d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c944810    ; 022dc: v_cmp_eq_u32_e32 vcc_lo, s16, v36
    dd 0x8b076a06    ; 022e0: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 022e4: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 022e8: s_cbranch_execz 10
    dd 0x32444411    ; 022ec: v_lshrrev_b32_e32 v34, s17, v34
    dd 0xbf870091    ; 022f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340122, 0x8489ff22, 0x000000ff    ; 022f4: v_bitop3_b32 v34, v34, 0xff, v34 bitop3:0xc
    dd 0xd6460022, 0x04850522    ; 02300: v_lshl_add_u32 v34, v34, 2, v33
    dd 0xbf880f9f    ; 02308: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c22    ; 0230c: ds_add_u32 v34, v44 offset:4416
    dd 0x8c7e067e    ; 02314: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02318: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208080, 0x00000080, 0x24000022    ; 0231c: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v36, 0
    dd 0xbfc00007    ; 02328: s_wait_loadcnt 0x7
    dd 0x364a3cff, 0x7fffffff    ; 0232c: v_and_b32_e32 v37, 0x7fffffff, v30
    dd 0x386a5a81    ; 02334: v_or_b32_e32 v53, 1, v45
    dd 0xbf870112    ; 02338: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a4a80    ; 0233c: v_cmp_ne_u32_e32 vcc_lo, 0, v37
    dd 0xd44c0006, 0x02026a3c    ; 02340: v_cmp_gt_u32_e64 s6, s60, v53
    dd 0x023c3c80    ; 02348: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0xbf870131    ; 0234c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c823cc1    ; 02350: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xd5010025, 0x01a9fec1, 0x80000000    ; 02354: v_cndmask_b32_e64 v37, -1, 0x80000000, vcc_lo
    dd 0x7c9a6a0c    ; 02360: v_cmp_ne_u32_e32 vcc_lo, s12, v53
    dd 0x3a3c3d25    ; 02364: v_xor_b32_e32 v30, v37, v30
    dd 0xbf870001    ; 02368: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 0236c: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a127e    ; 02374: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 02378: s_cbranch_vccz 14
    dd 0xbf870001    ; 0237c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c10    ; 02380: v_cmp_lt_u32_e32 vcc_lo, s16, v30
    dd 0xd44a0007, 0x02023c10    ; 02384: v_cmp_eq_u32_e64 s7, s16, v30
    dd 0x8b1e6a06    ; 0238c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02390: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x00790480    ; 02394: v_cndmask_b32_e64 v30, 0, 2, s30
    dd 0xd5010025, 0x00190480    ; 0239c: v_cndmask_b32_e64 v37, 0, 2, s6
    dd 0xbf870112    ; 023a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 023a8: v_or_b32_e32 v34, v34, v30
    dd 0x38484b24    ; 023ac: v_or_b32_e32 v36, v36, v37
    dd 0xbfa00012    ; 023b0: s_branch 18
    dd 0xbf870091    ; 023b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x364a3c0e    ; 023b8: v_and_b32_e32 v37, s14, v30
    dd 0x7c944a10    ; 023bc: v_cmp_eq_u32_e32 vcc_lo, s16, v37
    dd 0x8b076a06    ; 023c0: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 023c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 023c8: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 023cc: s_cbranch_execz 10
    dd 0x323c3c11    ; 023d0: v_lshrrev_b32_e32 v30, s17, v30
    dd 0xbf870091    ; 023d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 023d8: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x0485051e    ; 023e4: v_lshl_add_u32 v30, v30, 2, v33
    dd 0xbf880f9f    ; 023ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1e    ; 023f0: ds_add_u32 v30, v44 offset:4416
    dd 0x8c7e067e    ; 023f8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 023fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c3eff, 0x7fffffff    ; 02400: v_and_b32_e32 v30, 0x7fffffff, v31
    dd 0x384a5a82    ; 02408: v_or_b32_e32 v37, 2, v45
    dd 0xbf870112    ; 0240c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a3c80    ; 02410: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xd44c0006, 0x02024a3c    ; 02414: v_cmp_gt_u32_e64 s6, s60, v37
    dd 0x023c3e80    ; 0241c: v_cndmask_b32_e32 v30, 0, v31, vcc_lo
    dd 0xbf870131    ; 02420: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c823cc1    ; 02424: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xd501001f, 0x01a9fec1, 0x80000000    ; 02428: v_cndmask_b32_e64 v31, -1, 0x80000000, vcc_lo
    dd 0x7c9a4a0c    ; 02434: v_cmp_ne_u32_e32 vcc_lo, s12, v37
    dd 0x3a3c3d1f    ; 02438: v_xor_b32_e32 v30, v31, v30
    dd 0xbf870001    ; 0243c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 02440: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a127e    ; 02448: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 0244c: s_cbranch_vccz 14
    dd 0xbf870001    ; 02450: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c10    ; 02454: v_cmp_lt_u32_e32 vcc_lo, s16, v30
    dd 0xd44a0007, 0x02023c10    ; 02458: v_cmp_eq_u32_e64 s7, s16, v30
    dd 0x8b1e6a06    ; 02460: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02464: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x00790880    ; 02468: v_cndmask_b32_e64 v30, 0, 4, s30
    dd 0xd501001f, 0x00190880    ; 02470: v_cndmask_b32_e64 v31, 0, 4, s6
    dd 0xbf870112    ; 02478: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 0247c: v_or_b32_e32 v34, v34, v30
    dd 0x38483f24    ; 02480: v_or_b32_e32 v36, v36, v31
    dd 0xbfa00012    ; 02484: s_branch 18
    dd 0xbf870091    ; 02488: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e3c0e    ; 0248c: v_and_b32_e32 v31, s14, v30
    dd 0x7c943e10    ; 02490: v_cmp_eq_u32_e32 vcc_lo, s16, v31
    dd 0x8b076a06    ; 02494: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02498: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0249c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 024a0: s_cbranch_execz 10
    dd 0x323c3c11    ; 024a4: v_lshrrev_b32_e32 v30, s17, v30
    dd 0xbf870091    ; 024a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 024ac: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x0485051e    ; 024b8: v_lshl_add_u32 v30, v30, 2, v33
    dd 0xbf880f9f    ; 024c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1e    ; 024c4: ds_add_u32 v30, v44 offset:4416
    dd 0x8c7e067e    ; 024cc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 024d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c40ff, 0x7fffffff    ; 024d4: v_and_b32_e32 v30, 0x7fffffff, v32
    dd 0xbf8700a1    ; 024dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3c80    ; 024e0: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xcf252080, 0x6a200083, 0x20542d1e    ; 024e4: v_dual_cndmask_b32 v30, 0, v32, vcc_lo :: v_dual_bitop2_b32 v32, 3, v45 bitop3:0x54
    dd 0x7c823cc1    ; 024f0: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xbf870132    ; 024f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202403c    ; 024f8: v_cmp_gt_u32_e64 s6, s60, v32
    dd 0xd501001f, 0x01a9fec1, 0x80000000    ; 02500: v_cndmask_b32_e64 v31, -1, 0x80000000, vcc_lo
    dd 0x7c9a400c    ; 0250c: v_cmp_ne_u32_e32 vcc_lo, s12, v32
    dd 0x3a3c3d1f    ; 02510: v_xor_b32_e32 v30, v31, v30
    dd 0xbf870001    ; 02514: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 02518: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a127e    ; 02520: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 02524: s_cbranch_vccz 14
    dd 0xbf870001    ; 02528: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c10    ; 0252c: v_cmp_lt_u32_e32 vcc_lo, s16, v30
    dd 0xd44a0007, 0x02023c10    ; 02530: v_cmp_eq_u32_e64 s7, s16, v30
    dd 0x8b1e6a06    ; 02538: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 0253c: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x00791080    ; 02540: v_cndmask_b32_e64 v30, 0, 8, s30
    dd 0xd501001f, 0x00191080    ; 02548: v_cndmask_b32_e64 v31, 0, 8, s6
    dd 0xbf870112    ; 02550: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 02554: v_or_b32_e32 v34, v34, v30
    dd 0x38483f24    ; 02558: v_or_b32_e32 v36, v36, v31
    dd 0xbfa00012    ; 0255c: s_branch 18
    dd 0xbf870091    ; 02560: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e3c0e    ; 02564: v_and_b32_e32 v31, s14, v30
    dd 0x7c943e10    ; 02568: v_cmp_eq_u32_e32 vcc_lo, s16, v31
    dd 0x8b076a06    ; 0256c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02570: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02574: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02578: s_cbranch_execz 10
    dd 0x323c3c11    ; 0257c: v_lshrrev_b32_e32 v30, s17, v30
    dd 0xbf870091    ; 02580: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 02584: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x0485051e    ; 02590: v_lshl_add_u32 v30, v30, 2, v33
    dd 0xbf880f9f    ; 02598: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1e    ; 0259c: ds_add_u32 v30, v44 offset:4416
    dd 0x8c7e067e    ; 025a4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00006    ; 025a8: s_wait_loadcnt 0x6
    dd 0xbf88ff83    ; 025ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c34ff, 0x7fffffff    ; 025b0: v_and_b32_e32 v30, 0x7fffffff, v26
    dd 0xd44c0006, 0x0202683c    ; 025b8: v_cmp_gt_u32_e64 s6, s60, v52
    dd 0xbf8700a2    ; 025c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3c80    ; 025c4: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0x02343480    ; 025c8: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c8234c1    ; 025cc: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001e, 0x01a9fec1, 0x80000000    ; 025d0: v_cndmask_b32_e64 v30, -1, 0x80000000, vcc_lo
    dd 0x7c9a680c    ; 025dc: v_cmp_ne_u32_e32 vcc_lo, s12, v52
    dd 0xbf870092    ; 025e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a34351e    ; 025e4: v_xor_b32_e32 v26, v30, v26
    dd 0x023434ff, 0xff800000    ; 025e8: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a127e    ; 025f0: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 025f4: s_cbranch_vccz 14
    dd 0xbf870001    ; 025f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923410    ; 025fc: v_cmp_lt_u32_e32 vcc_lo, s16, v26
    dd 0xd44a0007, 0x02023410    ; 02600: v_cmp_eq_u32_e64 s7, s16, v26
    dd 0x8b1e6a06    ; 02608: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 0260c: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x00792080    ; 02610: v_cndmask_b32_e64 v26, 0, 16, s30
    dd 0xd501001e, 0x00192080    ; 02618: v_cndmask_b32_e64 v30, 0, 16, s6
    dd 0xbf870112    ; 02620: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 02624: v_or_b32_e32 v34, v34, v26
    dd 0x38483d24    ; 02628: v_or_b32_e32 v36, v36, v30
    dd 0xbfa00012    ; 0262c: s_branch 18
    dd 0xbf870091    ; 02630: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363c340e    ; 02634: v_and_b32_e32 v30, s14, v26
    dd 0x7c943c10    ; 02638: v_cmp_eq_u32_e32 vcc_lo, s16, v30
    dd 0x8b076a06    ; 0263c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02640: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02644: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02648: s_cbranch_execz 10
    dd 0x32343411    ; 0264c: v_lshrrev_b32_e32 v26, s17, v26
    dd 0xbf870091    ; 02650: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 02654: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 02660: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 02668: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 0266c: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 02674: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02678: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363436ff, 0x7fffffff    ; 0267c: v_and_b32_e32 v26, 0x7fffffff, v27
    dd 0x383c5a85    ; 02684: v_or_b32_e32 v30, 5, v45
    dd 0xbf870112    ; 02688: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a3480    ; 0268c: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0xd44c0006, 0x02023c3c    ; 02690: v_cmp_gt_u32_e64 s6, s60, v30
    dd 0x02343680    ; 02698: v_cndmask_b32_e32 v26, 0, v27, vcc_lo
    dd 0xbf870131    ; 0269c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8234c1    ; 026a0: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 026a4: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0x7c9a3c0c    ; 026b0: v_cmp_ne_u32_e32 vcc_lo, s12, v30
    dd 0x3a34351b    ; 026b4: v_xor_b32_e32 v26, v27, v26
    dd 0xbf870001    ; 026b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023434ff, 0xff800000    ; 026bc: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a127e    ; 026c4: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 026c8: s_cbranch_vccz 14
    dd 0xbf870001    ; 026cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923410    ; 026d0: v_cmp_lt_u32_e32 vcc_lo, s16, v26
    dd 0xd44a0007, 0x02023410    ; 026d4: v_cmp_eq_u32_e64 s7, s16, v26
    dd 0x8b1e6a06    ; 026dc: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 026e0: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x00794080    ; 026e4: v_cndmask_b32_e64 v26, 0, 32, s30
    dd 0xd501001b, 0x00194080    ; 026ec: v_cndmask_b32_e64 v27, 0, 32, s6
    dd 0xbf870112    ; 026f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 026f8: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 026fc: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00012    ; 02700: s_branch 18
    dd 0xbf870091    ; 02704: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3636340e    ; 02708: v_and_b32_e32 v27, s14, v26
    dd 0x7c943610    ; 0270c: v_cmp_eq_u32_e32 vcc_lo, s16, v27
    dd 0x8b076a06    ; 02710: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02714: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02718: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 0271c: s_cbranch_execz 10
    dd 0x32343411    ; 02720: v_lshrrev_b32_e32 v26, s17, v26
    dd 0xbf870091    ; 02724: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 02728: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 02734: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 0273c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 02740: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 02748: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 0274c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363438ff, 0x7fffffff    ; 02750: v_and_b32_e32 v26, 0x7fffffff, v28
    dd 0xbf8700a1    ; 02758: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 0275c: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0xcf252080, 0x6a1c0086, 0x1c542d1a    ; 02760: v_dual_cndmask_b32 v26, 0, v28, vcc_lo :: v_dual_bitop2_b32 v28, 6, v45 bitop3:0x54
    dd 0x7c8234c1    ; 0276c: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xbf870132    ; 02770: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202383c    ; 02774: v_cmp_gt_u32_e64 s6, s60, v28
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 0277c: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0x7c9a380c    ; 02788: v_cmp_ne_u32_e32 vcc_lo, s12, v28
    dd 0x3a34351b    ; 0278c: v_xor_b32_e32 v26, v27, v26
    dd 0xbf870001    ; 02790: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023434ff, 0xff800000    ; 02794: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a127e    ; 0279c: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 027a0: s_cbranch_vccz 14
    dd 0xbf870001    ; 027a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923410    ; 027a8: v_cmp_lt_u32_e32 vcc_lo, s16, v26
    dd 0xd44a0007, 0x02023410    ; 027ac: v_cmp_eq_u32_e64 s7, s16, v26
    dd 0x8b1e6a06    ; 027b4: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 027b8: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x00798080    ; 027bc: v_cndmask_b32_e64 v26, 0, 64, s30
    dd 0xd501001b, 0x00198080    ; 027c4: v_cndmask_b32_e64 v27, 0, 64, s6
    dd 0xbf870112    ; 027cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 027d0: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 027d4: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00012    ; 027d8: s_branch 18
    dd 0xbf870091    ; 027dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3636340e    ; 027e0: v_and_b32_e32 v27, s14, v26
    dd 0x7c943610    ; 027e4: v_cmp_eq_u32_e32 vcc_lo, s16, v27
    dd 0x8b076a06    ; 027e8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 027ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 027f0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 027f4: s_cbranch_execz 10
    dd 0x32343411    ; 027f8: v_lshrrev_b32_e32 v26, s17, v26
    dd 0xbf870091    ; 027fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 02800: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 0280c: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 02814: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 02818: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 02820: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02824: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36343aff, 0x7fffffff    ; 02828: v_and_b32_e32 v26, 0x7fffffff, v29
    dd 0xbf8700a1    ; 02830: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 02834: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0x02343a80    ; 02838: v_cndmask_b32_e32 v26, 0, v29, vcc_lo
    dd 0x7c8234c1    ; 0283c: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 02840: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 0284c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a34351b    ; 02850: v_xor_b32_e32 v26, v27, v26
    dd 0x38385a87    ; 02854: v_or_b32_e32 v28, 7, v45
    dd 0x7c9a380c    ; 02858: v_cmp_ne_u32_e32 vcc_lo, s12, v28
    dd 0xbf870003    ; 0285c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x023434ff, 0xff800000    ; 02860: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0xd44c0006, 0x0202383c    ; 02868: v_cmp_gt_u32_e64 s6, s60, v28
    dd 0x8b6a127e    ; 02870: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000f    ; 02874: s_cbranch_vccz 15
    dd 0x7c923410    ; 02878: v_cmp_lt_u32_e32 vcc_lo, s16, v26
    dd 0xd44a0007, 0x02023410    ; 0287c: v_cmp_eq_u32_e64 s7, s16, v26
    dd 0x8b1e6a06    ; 02884: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02888: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x0079fe80, 0x00000080    ; 0288c: v_cndmask_b32_e64 v26, 0, 0x80, s30
    dd 0xd501001b, 0x0019fe80, 0x00000080    ; 02898: v_cndmask_b32_e64 v27, 0, 0x80, s6
    dd 0xbf870112    ; 028a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 028a8: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 028ac: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00011    ; 028b0: s_branch 17
    dd 0x3636340e    ; 028b4: v_and_b32_e32 v27, s14, v26
    dd 0xbf8704a1    ; 028b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c943610    ; 028bc: v_cmp_eq_u32_e32 vcc_lo, s16, v27
    dd 0x8b076a06    ; 028c0: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 028c4: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 028c8: s_cbranch_execz 10
    dd 0x32343411    ; 028cc: v_lshrrev_b32_e32 v26, s17, v26
    dd 0xbf870091    ; 028d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 028d4: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 028e0: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 028e8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 028ec: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 028f4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00005    ; 028f8: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 028fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36342cff, 0x7fffffff    ; 02900: v_and_b32_e32 v26, 0x7fffffff, v22
    dd 0xd44c0006, 0x0202663c    ; 02908: v_cmp_gt_u32_e64 s6, s60, v51
    dd 0xbf8700a2    ; 02910: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 02914: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0x022c2c80    ; 02918: v_cndmask_b32_e32 v22, 0, v22, vcc_lo
    dd 0x7c822cc1    ; 0291c: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd501001a, 0x01a9fec1, 0x80000000    ; 02920: v_cndmask_b32_e64 v26, -1, 0x80000000, vcc_lo
    dd 0x7c9a660c    ; 0292c: v_cmp_ne_u32_e32 vcc_lo, s12, v51
    dd 0xbf870092    ; 02930: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a2c2d1a    ; 02934: v_xor_b32_e32 v22, v26, v22
    dd 0x022c2cff, 0xff800000    ; 02938: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a127e    ; 02940: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 02944: s_cbranch_vccz 16
    dd 0xbf870001    ; 02948: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c10    ; 0294c: v_cmp_lt_u32_e32 vcc_lo, s16, v22
    dd 0xd44a0007, 0x02022c10    ; 02950: v_cmp_eq_u32_e64 s7, s16, v22
    dd 0x8b1e6a06    ; 02958: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 0295c: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x0079fe80, 0x00000100    ; 02960: v_cndmask_b32_e64 v22, 0, 0x100, s30
    dd 0xd501001a, 0x0019fe80, 0x00000100    ; 0296c: v_cndmask_b32_e64 v26, 0, 0x100, s6
    dd 0xbf870112    ; 02978: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 0297c: v_or_b32_e32 v34, v34, v22
    dd 0x38483524    ; 02980: v_or_b32_e32 v36, v36, v26
    dd 0xbfa00012    ; 02984: s_branch 18
    dd 0xbf870091    ; 02988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36342c0e    ; 0298c: v_and_b32_e32 v26, s14, v22
    dd 0x7c943410    ; 02990: v_cmp_eq_u32_e32 vcc_lo, s16, v26
    dd 0x8b076a06    ; 02994: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02998: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0299c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 029a0: s_cbranch_execz 10
    dd 0x322c2c11    ; 029a4: v_lshrrev_b32_e32 v22, s17, v22
    dd 0xbf870091    ; 029a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 029ac: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 029b8: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 029c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 029c4: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 029cc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 029d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c2eff, 0x7fffffff    ; 029d4: v_and_b32_e32 v22, 0x7fffffff, v23
    dd 0x38345a89    ; 029dc: v_or_b32_e32 v26, 9, v45
    dd 0xbf870112    ; 029e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a2c80    ; 029e4: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0xd44c0006, 0x0202343c    ; 029e8: v_cmp_gt_u32_e64 s6, s60, v26
    dd 0x022c2e80    ; 029f0: v_cndmask_b32_e32 v22, 0, v23, vcc_lo
    dd 0xbf870131    ; 029f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c822cc1    ; 029f8: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 029fc: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0x7c9a340c    ; 02a08: v_cmp_ne_u32_e32 vcc_lo, s12, v26
    dd 0x3a2c2d17    ; 02a0c: v_xor_b32_e32 v22, v23, v22
    dd 0xbf870001    ; 02a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022c2cff, 0xff800000    ; 02a14: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a127e    ; 02a1c: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 02a20: s_cbranch_vccz 16
    dd 0xbf870001    ; 02a24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c10    ; 02a28: v_cmp_lt_u32_e32 vcc_lo, s16, v22
    dd 0xd44a0007, 0x02022c10    ; 02a2c: v_cmp_eq_u32_e64 s7, s16, v22
    dd 0x8b1e6a06    ; 02a34: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02a38: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x0079fe80, 0x00000200    ; 02a3c: v_cndmask_b32_e64 v22, 0, 0x200, s30
    dd 0xd5010017, 0x0019fe80, 0x00000200    ; 02a48: v_cndmask_b32_e64 v23, 0, 0x200, s6
    dd 0xbf870112    ; 02a54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02a58: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 02a5c: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00012    ; 02a60: s_branch 18
    dd 0xbf870091    ; 02a64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362e2c0e    ; 02a68: v_and_b32_e32 v23, s14, v22
    dd 0x7c942e10    ; 02a6c: v_cmp_eq_u32_e32 vcc_lo, s16, v23
    dd 0x8b076a06    ; 02a70: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02a74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02a78: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02a7c: s_cbranch_execz 10
    dd 0x322c2c11    ; 02a80: v_lshrrev_b32_e32 v22, s17, v22
    dd 0xbf870091    ; 02a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 02a88: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 02a94: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 02a9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 02aa0: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 02aa8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02aac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c30ff, 0x7fffffff    ; 02ab0: v_and_b32_e32 v22, 0x7fffffff, v24
    dd 0xbf8700a1    ; 02ab8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 02abc: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0xcf252080, 0x6a18008a, 0x18542d16    ; 02ac0: v_dual_cndmask_b32 v22, 0, v24, vcc_lo :: v_dual_bitop2_b32 v24, 10, v45 bitop3:0x54
    dd 0x7c822cc1    ; 02acc: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xbf870132    ; 02ad0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202303c    ; 02ad4: v_cmp_gt_u32_e64 s6, s60, v24
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 02adc: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0x7c9a300c    ; 02ae8: v_cmp_ne_u32_e32 vcc_lo, s12, v24
    dd 0x3a2c2d17    ; 02aec: v_xor_b32_e32 v22, v23, v22
    dd 0xbf870001    ; 02af0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022c2cff, 0xff800000    ; 02af4: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a127e    ; 02afc: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 02b00: s_cbranch_vccz 16
    dd 0xbf870001    ; 02b04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c10    ; 02b08: v_cmp_lt_u32_e32 vcc_lo, s16, v22
    dd 0xd44a0007, 0x02022c10    ; 02b0c: v_cmp_eq_u32_e64 s7, s16, v22
    dd 0x8b1e6a06    ; 02b14: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02b18: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x0079fe80, 0x00000400    ; 02b1c: v_cndmask_b32_e64 v22, 0, 0x400, s30
    dd 0xd5010017, 0x0019fe80, 0x00000400    ; 02b28: v_cndmask_b32_e64 v23, 0, 0x400, s6
    dd 0xbf870112    ; 02b34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02b38: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 02b3c: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00012    ; 02b40: s_branch 18
    dd 0xbf870091    ; 02b44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362e2c0e    ; 02b48: v_and_b32_e32 v23, s14, v22
    dd 0x7c942e10    ; 02b4c: v_cmp_eq_u32_e32 vcc_lo, s16, v23
    dd 0x8b076a06    ; 02b50: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02b54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02b58: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02b5c: s_cbranch_execz 10
    dd 0x322c2c11    ; 02b60: v_lshrrev_b32_e32 v22, s17, v22
    dd 0xbf870091    ; 02b64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 02b68: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 02b74: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 02b7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 02b80: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 02b88: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02b8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c32ff, 0x7fffffff    ; 02b90: v_and_b32_e32 v22, 0x7fffffff, v25
    dd 0xbf8700a1    ; 02b98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 02b9c: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x022c3280    ; 02ba0: v_cndmask_b32_e32 v22, 0, v25, vcc_lo
    dd 0x7c822cc1    ; 02ba4: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 02ba8: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a2c2d17    ; 02bb8: v_xor_b32_e32 v22, v23, v22
    dd 0x38305a8b    ; 02bbc: v_or_b32_e32 v24, 11, v45
    dd 0x7c9a300c    ; 02bc0: v_cmp_ne_u32_e32 vcc_lo, s12, v24
    dd 0xbf870003    ; 02bc4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x022c2cff, 0xff800000    ; 02bc8: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0xd44c0006, 0x0202303c    ; 02bd0: v_cmp_gt_u32_e64 s6, s60, v24
    dd 0x8b6a127e    ; 02bd8: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000f    ; 02bdc: s_cbranch_vccz 15
    dd 0x7c922c10    ; 02be0: v_cmp_lt_u32_e32 vcc_lo, s16, v22
    dd 0xd44a0007, 0x02022c10    ; 02be4: v_cmp_eq_u32_e64 s7, s16, v22
    dd 0x8b1e6a06    ; 02bec: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02bf0: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x0079fe80, 0x00000800    ; 02bf4: v_cndmask_b32_e64 v22, 0, 0x800, s30
    dd 0xd5010017, 0x0019fe80, 0x00000800    ; 02c00: v_cndmask_b32_e64 v23, 0, 0x800, s6
    dd 0xbf870112    ; 02c0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02c10: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 02c14: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00011    ; 02c18: s_branch 17
    dd 0x362e2c0e    ; 02c1c: v_and_b32_e32 v23, s14, v22
    dd 0xbf8704a1    ; 02c20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c942e10    ; 02c24: v_cmp_eq_u32_e32 vcc_lo, s16, v23
    dd 0x8b076a06    ; 02c28: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02c2c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02c30: s_cbranch_execz 10
    dd 0x322c2c11    ; 02c34: v_lshrrev_b32_e32 v22, s17, v22
    dd 0xbf870091    ; 02c38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 02c3c: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 02c48: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 02c50: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 02c54: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 02c5c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00004    ; 02c60: s_wait_loadcnt 0x4
    dd 0xbf88ff83    ; 02c64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c24ff, 0x7fffffff    ; 02c68: v_and_b32_e32 v22, 0x7fffffff, v18
    dd 0xd44c0006, 0x0202643c    ; 02c70: v_cmp_gt_u32_e64 s6, s60, v50
    dd 0xbf8700a2    ; 02c78: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 02c7c: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x02242480    ; 02c80: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c8224c1    ; 02c84: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010016, 0x01a9fec1, 0x80000000    ; 02c88: v_cndmask_b32_e64 v22, -1, 0x80000000, vcc_lo
    dd 0x7c9a640c    ; 02c94: v_cmp_ne_u32_e32 vcc_lo, s12, v50
    dd 0xbf870092    ; 02c98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a242516    ; 02c9c: v_xor_b32_e32 v18, v22, v18
    dd 0x022424ff, 0xff800000    ; 02ca0: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a127e    ; 02ca8: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 02cac: s_cbranch_vccz 16
    dd 0xbf870001    ; 02cb0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922410    ; 02cb4: v_cmp_lt_u32_e32 vcc_lo, s16, v18
    dd 0xd44a0007, 0x02022410    ; 02cb8: v_cmp_eq_u32_e64 s7, s16, v18
    dd 0x8b1e6a06    ; 02cc0: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02cc4: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x0079fe80, 0x00001000    ; 02cc8: v_cndmask_b32_e64 v18, 0, 0x1000, s30
    dd 0xd5010016, 0x0019fe80, 0x00001000    ; 02cd4: v_cndmask_b32_e64 v22, 0, 0x1000, s6
    dd 0xbf870112    ; 02ce0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02ce4: v_or_b32_e32 v34, v34, v18
    dd 0x38482d24    ; 02ce8: v_or_b32_e32 v36, v36, v22
    dd 0xbfa00012    ; 02cec: s_branch 18
    dd 0xbf870091    ; 02cf0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362c240e    ; 02cf4: v_and_b32_e32 v22, s14, v18
    dd 0x7c942c10    ; 02cf8: v_cmp_eq_u32_e32 vcc_lo, s16, v22
    dd 0x8b076a06    ; 02cfc: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02d00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02d04: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02d08: s_cbranch_execz 10
    dd 0x32242411    ; 02d0c: v_lshrrev_b32_e32 v18, s17, v18
    dd 0xbf870091    ; 02d10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02d14: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02d20: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02d28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02d2c: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02d34: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02d38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362426ff, 0x7fffffff    ; 02d3c: v_and_b32_e32 v18, 0x7fffffff, v19
    dd 0x382c5a8d    ; 02d44: v_or_b32_e32 v22, 13, v45
    dd 0xbf870112    ; 02d48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a2480    ; 02d4c: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0xd44c0006, 0x02022c3c    ; 02d50: v_cmp_gt_u32_e64 s6, s60, v22
    dd 0x02242680    ; 02d58: v_cndmask_b32_e32 v18, 0, v19, vcc_lo
    dd 0xbf870131    ; 02d5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8224c1    ; 02d60: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02d64: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0x7c9a2c0c    ; 02d70: v_cmp_ne_u32_e32 vcc_lo, s12, v22
    dd 0x3a242513    ; 02d74: v_xor_b32_e32 v18, v19, v18
    dd 0xbf870001    ; 02d78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022424ff, 0xff800000    ; 02d7c: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a127e    ; 02d84: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 02d88: s_cbranch_vccz 16
    dd 0xbf870001    ; 02d8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922410    ; 02d90: v_cmp_lt_u32_e32 vcc_lo, s16, v18
    dd 0xd44a0007, 0x02022410    ; 02d94: v_cmp_eq_u32_e64 s7, s16, v18
    dd 0x8b1e6a06    ; 02d9c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02da0: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x0079fe80, 0x00002000    ; 02da4: v_cndmask_b32_e64 v18, 0, 0x2000, s30
    dd 0xd5010013, 0x0019fe80, 0x00002000    ; 02db0: v_cndmask_b32_e64 v19, 0, 0x2000, s6
    dd 0xbf870112    ; 02dbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02dc0: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02dc4: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00012    ; 02dc8: s_branch 18
    dd 0xbf870091    ; 02dcc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3626240e    ; 02dd0: v_and_b32_e32 v19, s14, v18
    dd 0x7c942610    ; 02dd4: v_cmp_eq_u32_e32 vcc_lo, s16, v19
    dd 0x8b076a06    ; 02dd8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02ddc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02de0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02de4: s_cbranch_execz 10
    dd 0x32242411    ; 02de8: v_lshrrev_b32_e32 v18, s17, v18
    dd 0xbf870091    ; 02dec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02df0: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02dfc: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02e04: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02e08: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02e10: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02e14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362428ff, 0x7fffffff    ; 02e18: v_and_b32_e32 v18, 0x7fffffff, v20
    dd 0xbf8700a1    ; 02e20: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02e24: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0xcf252080, 0x6a14008e, 0x14542d12    ; 02e28: v_dual_cndmask_b32 v18, 0, v20, vcc_lo :: v_dual_bitop2_b32 v20, 14, v45 bitop3:0x54
    dd 0x7c8224c1    ; 02e34: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xbf870132    ; 02e38: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202283c    ; 02e3c: v_cmp_gt_u32_e64 s6, s60, v20
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02e44: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0x7c9a280c    ; 02e50: v_cmp_ne_u32_e32 vcc_lo, s12, v20
    dd 0x3a242513    ; 02e54: v_xor_b32_e32 v18, v19, v18
    dd 0xbf870001    ; 02e58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022424ff, 0xff800000    ; 02e5c: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a127e    ; 02e64: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 02e68: s_cbranch_vccz 16
    dd 0xbf870001    ; 02e6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922410    ; 02e70: v_cmp_lt_u32_e32 vcc_lo, s16, v18
    dd 0xd44a0007, 0x02022410    ; 02e74: v_cmp_eq_u32_e64 s7, s16, v18
    dd 0x8b1e6a06    ; 02e7c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02e80: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x0079fe80, 0x00004000    ; 02e84: v_cndmask_b32_e64 v18, 0, 0x4000, s30
    dd 0xd5010013, 0x0019fe80, 0x00004000    ; 02e90: v_cndmask_b32_e64 v19, 0, 0x4000, s6
    dd 0xbf870112    ; 02e9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02ea0: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02ea4: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00012    ; 02ea8: s_branch 18
    dd 0xbf870091    ; 02eac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3626240e    ; 02eb0: v_and_b32_e32 v19, s14, v18
    dd 0x7c942610    ; 02eb4: v_cmp_eq_u32_e32 vcc_lo, s16, v19
    dd 0x8b076a06    ; 02eb8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02ebc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02ec0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02ec4: s_cbranch_execz 10
    dd 0x32242411    ; 02ec8: v_lshrrev_b32_e32 v18, s17, v18
    dd 0xbf870091    ; 02ecc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02ed0: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02edc: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02ee4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02ee8: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02ef0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02ef4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36242aff, 0x7fffffff    ; 02ef8: v_and_b32_e32 v18, 0x7fffffff, v21
    dd 0xbf8700a1    ; 02f00: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02f04: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0x02242a80    ; 02f08: v_cndmask_b32_e32 v18, 0, v21, vcc_lo
    dd 0x7c8224c1    ; 02f0c: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02f10: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02f1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a242513    ; 02f20: v_xor_b32_e32 v18, v19, v18
    dd 0x38285a8f    ; 02f24: v_or_b32_e32 v20, 15, v45
    dd 0x7c9a280c    ; 02f28: v_cmp_ne_u32_e32 vcc_lo, s12, v20
    dd 0xbf870003    ; 02f2c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x022424ff, 0xff800000    ; 02f30: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0xd44c0006, 0x0202283c    ; 02f38: v_cmp_gt_u32_e64 s6, s60, v20
    dd 0x8b6a127e    ; 02f40: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000f    ; 02f44: s_cbranch_vccz 15
    dd 0x7c922410    ; 02f48: v_cmp_lt_u32_e32 vcc_lo, s16, v18
    dd 0xd44a0007, 0x02022410    ; 02f4c: v_cmp_eq_u32_e64 s7, s16, v18
    dd 0x8b1e6a06    ; 02f54: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 02f58: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x0079fe80, 0x00008000    ; 02f5c: v_cndmask_b32_e64 v18, 0, 0x8000, s30
    dd 0xd5010013, 0x0019fe80, 0x00008000    ; 02f68: v_cndmask_b32_e64 v19, 0, 0x8000, s6
    dd 0xbf870112    ; 02f74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02f78: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02f7c: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00011    ; 02f80: s_branch 17
    dd 0x3626240e    ; 02f84: v_and_b32_e32 v19, s14, v18
    dd 0xbf8704a1    ; 02f88: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c942610    ; 02f8c: v_cmp_eq_u32_e32 vcc_lo, s16, v19
    dd 0x8b076a06    ; 02f90: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02f94: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02f98: s_cbranch_execz 10
    dd 0x32242411    ; 02f9c: v_lshrrev_b32_e32 v18, s17, v18
    dd 0xbf870091    ; 02fa0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02fa4: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02fb0: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02fb8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02fbc: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02fc4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00003    ; 02fc8: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 02fcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36241cff, 0x7fffffff    ; 02fd0: v_and_b32_e32 v18, 0x7fffffff, v14
    dd 0xd44c0006, 0x0202623c    ; 02fd8: v_cmp_gt_u32_e64 s6, s60, v49
    dd 0xbf8700a2    ; 02fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02fe4: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0x021c1c80    ; 02fe8: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0x7c821cc1    ; 02fec: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd5010012, 0x01a9fec1, 0x80000000    ; 02ff0: v_cndmask_b32_e64 v18, -1, 0x80000000, vcc_lo
    dd 0x7c9a620c    ; 02ffc: v_cmp_ne_u32_e32 vcc_lo, s12, v49
    dd 0xbf870092    ; 03000: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a1c1d12    ; 03004: v_xor_b32_e32 v14, v18, v14
    dd 0x021c1cff, 0xff800000    ; 03008: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a127e    ; 03010: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 03014: s_cbranch_vccz 16
    dd 0xbf870001    ; 03018: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c10    ; 0301c: v_cmp_lt_u32_e32 vcc_lo, s16, v14
    dd 0xd44a0007, 0x02021c10    ; 03020: v_cmp_eq_u32_e64 s7, s16, v14
    dd 0x8b1e6a06    ; 03028: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 0302c: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x0079fe80, 0x00010000    ; 03030: v_cndmask_b32_e64 v14, 0, 0x10000, s30
    dd 0xd5010012, 0x0019fe80, 0x00010000    ; 0303c: v_cndmask_b32_e64 v18, 0, 0x10000, s6
    dd 0xbf870112    ; 03048: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 0304c: v_or_b32_e32 v34, v34, v14
    dd 0x38482524    ; 03050: v_or_b32_e32 v36, v36, v18
    dd 0xbfa00012    ; 03054: s_branch 18
    dd 0xbf870091    ; 03058: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36241c0e    ; 0305c: v_and_b32_e32 v18, s14, v14
    dd 0x7c942410    ; 03060: v_cmp_eq_u32_e32 vcc_lo, s16, v18
    dd 0x8b076a06    ; 03064: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03068: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0306c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03070: s_cbranch_execz 10
    dd 0x321c1c11    ; 03074: v_lshrrev_b32_e32 v14, s17, v14
    dd 0xbf870091    ; 03078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 0307c: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 03088: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 03090: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 03094: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 0309c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 030a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c1eff, 0x7fffffff    ; 030a4: v_and_b32_e32 v14, 0x7fffffff, v15
    dd 0x38245a91    ; 030ac: v_or_b32_e32 v18, 17, v45
    dd 0xbf870112    ; 030b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a1c80    ; 030b4: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0xd44c0006, 0x0202243c    ; 030b8: v_cmp_gt_u32_e64 s6, s60, v18
    dd 0x021c1e80    ; 030c0: v_cndmask_b32_e32 v14, 0, v15, vcc_lo
    dd 0xbf870131    ; 030c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c821cc1    ; 030c8: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 030cc: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0x7c9a240c    ; 030d8: v_cmp_ne_u32_e32 vcc_lo, s12, v18
    dd 0x3a1c1d0f    ; 030dc: v_xor_b32_e32 v14, v15, v14
    dd 0xbf870001    ; 030e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021c1cff, 0xff800000    ; 030e4: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a127e    ; 030ec: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 030f0: s_cbranch_vccz 16
    dd 0xbf870001    ; 030f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c10    ; 030f8: v_cmp_lt_u32_e32 vcc_lo, s16, v14
    dd 0xd44a0007, 0x02021c10    ; 030fc: v_cmp_eq_u32_e64 s7, s16, v14
    dd 0x8b1e6a06    ; 03104: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03108: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x0079fe80, 0x00020000    ; 0310c: v_cndmask_b32_e64 v14, 0, 0x20000, s30
    dd 0xd501000f, 0x0019fe80, 0x00020000    ; 03118: v_cndmask_b32_e64 v15, 0, 0x20000, s6
    dd 0xbf870112    ; 03124: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 03128: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 0312c: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00012    ; 03130: s_branch 18
    dd 0xbf870091    ; 03134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1c0e    ; 03138: v_and_b32_e32 v15, s14, v14
    dd 0x7c941e10    ; 0313c: v_cmp_eq_u32_e32 vcc_lo, s16, v15
    dd 0x8b076a06    ; 03140: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03148: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 0314c: s_cbranch_execz 10
    dd 0x321c1c11    ; 03150: v_lshrrev_b32_e32 v14, s17, v14
    dd 0xbf870091    ; 03154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 03158: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 03164: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 0316c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 03170: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 03178: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 0317c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c20ff, 0x7fffffff    ; 03180: v_and_b32_e32 v14, 0x7fffffff, v16
    dd 0xbf8700a1    ; 03188: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 0318c: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0xcf252080, 0x6a100092, 0x10542d0e    ; 03190: v_dual_cndmask_b32 v14, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, 18, v45 bitop3:0x54
    dd 0x7c821cc1    ; 0319c: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xbf870132    ; 031a0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202203c    ; 031a4: v_cmp_gt_u32_e64 s6, s60, v16
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 031ac: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0x7c9a200c    ; 031b8: v_cmp_ne_u32_e32 vcc_lo, s12, v16
    dd 0x3a1c1d0f    ; 031bc: v_xor_b32_e32 v14, v15, v14
    dd 0xbf870001    ; 031c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021c1cff, 0xff800000    ; 031c4: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a127e    ; 031cc: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 031d0: s_cbranch_vccz 16
    dd 0xbf870001    ; 031d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c10    ; 031d8: v_cmp_lt_u32_e32 vcc_lo, s16, v14
    dd 0xd44a0007, 0x02021c10    ; 031dc: v_cmp_eq_u32_e64 s7, s16, v14
    dd 0x8b1e6a06    ; 031e4: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 031e8: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x0079fe80, 0x00040000    ; 031ec: v_cndmask_b32_e64 v14, 0, 0x40000, s30
    dd 0xd501000f, 0x0019fe80, 0x00040000    ; 031f8: v_cndmask_b32_e64 v15, 0, 0x40000, s6
    dd 0xbf870112    ; 03204: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 03208: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 0320c: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00012    ; 03210: s_branch 18
    dd 0xbf870091    ; 03214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1c0e    ; 03218: v_and_b32_e32 v15, s14, v14
    dd 0x7c941e10    ; 0321c: v_cmp_eq_u32_e32 vcc_lo, s16, v15
    dd 0x8b076a06    ; 03220: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03224: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03228: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 0322c: s_cbranch_execz 10
    dd 0x321c1c11    ; 03230: v_lshrrev_b32_e32 v14, s17, v14
    dd 0xbf870091    ; 03234: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 03238: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 03244: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 0324c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 03250: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 03258: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 0325c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c22ff, 0x7fffffff    ; 03260: v_and_b32_e32 v14, 0x7fffffff, v17
    dd 0xbf8700a1    ; 03268: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 0326c: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0x021c2280    ; 03270: v_cndmask_b32_e32 v14, 0, v17, vcc_lo
    dd 0x7c821cc1    ; 03274: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 03278: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 03284: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a1c1d0f    ; 03288: v_xor_b32_e32 v14, v15, v14
    dd 0x38205a93    ; 0328c: v_or_b32_e32 v16, 19, v45
    dd 0x7c9a200c    ; 03290: v_cmp_ne_u32_e32 vcc_lo, s12, v16
    dd 0xbf870003    ; 03294: s_delay_alu instid0(VALU_DEP_3)
    dd 0x021c1cff, 0xff800000    ; 03298: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0xd44c0006, 0x0202203c    ; 032a0: v_cmp_gt_u32_e64 s6, s60, v16
    dd 0x8b6a127e    ; 032a8: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000f    ; 032ac: s_cbranch_vccz 15
    dd 0x7c921c10    ; 032b0: v_cmp_lt_u32_e32 vcc_lo, s16, v14
    dd 0xd44a0007, 0x02021c10    ; 032b4: v_cmp_eq_u32_e64 s7, s16, v14
    dd 0x8b1e6a06    ; 032bc: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 032c0: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x0079fe80, 0x00080000    ; 032c4: v_cndmask_b32_e64 v14, 0, 0x80000, s30
    dd 0xd501000f, 0x0019fe80, 0x00080000    ; 032d0: v_cndmask_b32_e64 v15, 0, 0x80000, s6
    dd 0xbf870112    ; 032dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 032e0: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 032e4: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00011    ; 032e8: s_branch 17
    dd 0x361e1c0e    ; 032ec: v_and_b32_e32 v15, s14, v14
    dd 0xbf8704a1    ; 032f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c941e10    ; 032f4: v_cmp_eq_u32_e32 vcc_lo, s16, v15
    dd 0x8b076a06    ; 032f8: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 032fc: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03300: s_cbranch_execz 10
    dd 0x321c1c11    ; 03304: v_lshrrev_b32_e32 v14, s17, v14
    dd 0xbf870091    ; 03308: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 0330c: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 03318: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 03320: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 03324: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 0332c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00002    ; 03330: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 03334: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c14ff, 0x7fffffff    ; 03338: v_and_b32_e32 v14, 0x7fffffff, v10
    dd 0xd44c0006, 0x0202603c    ; 03340: v_cmp_gt_u32_e64 s6, s60, v48
    dd 0xbf8700a2    ; 03348: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 0334c: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0x02141480    ; 03350: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c8214c1    ; 03354: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000e, 0x01a9fec1, 0x80000000    ; 03358: v_cndmask_b32_e64 v14, -1, 0x80000000, vcc_lo
    dd 0x7c9a600c    ; 03364: v_cmp_ne_u32_e32 vcc_lo, s12, v48
    dd 0xbf870092    ; 03368: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a14150e    ; 0336c: v_xor_b32_e32 v10, v14, v10
    dd 0x021414ff, 0xff800000    ; 03370: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a127e    ; 03378: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 0337c: s_cbranch_vccz 16
    dd 0xbf870001    ; 03380: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921410    ; 03384: v_cmp_lt_u32_e32 vcc_lo, s16, v10
    dd 0xd44a0007, 0x02021410    ; 03388: v_cmp_eq_u32_e64 s7, s16, v10
    dd 0x8b1e6a06    ; 03390: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03394: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x0079fe80, 0x00100000    ; 03398: v_cndmask_b32_e64 v10, 0, 0x100000, s30
    dd 0xd501000e, 0x0019fe80, 0x00100000    ; 033a4: v_cndmask_b32_e64 v14, 0, 0x100000, s6
    dd 0xbf870112    ; 033b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 033b4: v_or_b32_e32 v34, v34, v10
    dd 0x38481d24    ; 033b8: v_or_b32_e32 v36, v36, v14
    dd 0xbfa00012    ; 033bc: s_branch 18
    dd 0xbf870091    ; 033c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361c140e    ; 033c4: v_and_b32_e32 v14, s14, v10
    dd 0x7c941c10    ; 033c8: v_cmp_eq_u32_e32 vcc_lo, s16, v14
    dd 0x8b076a06    ; 033cc: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 033d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 033d4: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 033d8: s_cbranch_execz 10
    dd 0x32141411    ; 033dc: v_lshrrev_b32_e32 v10, s17, v10
    dd 0xbf870091    ; 033e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 033e4: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 033f0: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 033f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 033fc: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 03404: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03408: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361416ff, 0x7fffffff    ; 0340c: v_and_b32_e32 v10, 0x7fffffff, v11
    dd 0x381c5a95    ; 03414: v_or_b32_e32 v14, 21, v45
    dd 0xbf870112    ; 03418: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a1480    ; 0341c: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xd44c0006, 0x02021c3c    ; 03420: v_cmp_gt_u32_e64 s6, s60, v14
    dd 0x02141680    ; 03428: v_cndmask_b32_e32 v10, 0, v11, vcc_lo
    dd 0xbf870131    ; 0342c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8214c1    ; 03430: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 03434: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0x7c9a1c0c    ; 03440: v_cmp_ne_u32_e32 vcc_lo, s12, v14
    dd 0x3a14150b    ; 03444: v_xor_b32_e32 v10, v11, v10
    dd 0xbf870001    ; 03448: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021414ff, 0xff800000    ; 0344c: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a127e    ; 03454: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 03458: s_cbranch_vccz 16
    dd 0xbf870001    ; 0345c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921410    ; 03460: v_cmp_lt_u32_e32 vcc_lo, s16, v10
    dd 0xd44a0007, 0x02021410    ; 03464: v_cmp_eq_u32_e64 s7, s16, v10
    dd 0x8b1e6a06    ; 0346c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03470: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x0079fe80, 0x00200000    ; 03474: v_cndmask_b32_e64 v10, 0, 0x200000, s30
    dd 0xd501000b, 0x0019fe80, 0x00200000    ; 03480: v_cndmask_b32_e64 v11, 0, 0x200000, s6
    dd 0xbf870112    ; 0348c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 03490: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 03494: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00012    ; 03498: s_branch 18
    dd 0xbf870091    ; 0349c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3616140e    ; 034a0: v_and_b32_e32 v11, s14, v10
    dd 0x7c941610    ; 034a4: v_cmp_eq_u32_e32 vcc_lo, s16, v11
    dd 0x8b076a06    ; 034a8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 034ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 034b0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 034b4: s_cbranch_execz 10
    dd 0x32141411    ; 034b8: v_lshrrev_b32_e32 v10, s17, v10
    dd 0xbf870091    ; 034bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 034c0: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 034cc: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 034d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 034d8: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 034e0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 034e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361418ff, 0x7fffffff    ; 034e8: v_and_b32_e32 v10, 0x7fffffff, v12
    dd 0xbf8700a1    ; 034f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 034f4: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xcf252080, 0x6a0c0096, 0x0c542d0a    ; 034f8: v_dual_cndmask_b32 v10, 0, v12, vcc_lo :: v_dual_bitop2_b32 v12, 22, v45 bitop3:0x54
    dd 0x7c8214c1    ; 03504: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xbf870132    ; 03508: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202183c    ; 0350c: v_cmp_gt_u32_e64 s6, s60, v12
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 03514: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0x7c9a180c    ; 03520: v_cmp_ne_u32_e32 vcc_lo, s12, v12
    dd 0x3a14150b    ; 03524: v_xor_b32_e32 v10, v11, v10
    dd 0xbf870001    ; 03528: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021414ff, 0xff800000    ; 0352c: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a127e    ; 03534: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 03538: s_cbranch_vccz 16
    dd 0xbf870001    ; 0353c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921410    ; 03540: v_cmp_lt_u32_e32 vcc_lo, s16, v10
    dd 0xd44a0007, 0x02021410    ; 03544: v_cmp_eq_u32_e64 s7, s16, v10
    dd 0x8b1e6a06    ; 0354c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03550: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x0079fe80, 0x00400000    ; 03554: v_cndmask_b32_e64 v10, 0, 0x400000, s30
    dd 0xd501000b, 0x0019fe80, 0x00400000    ; 03560: v_cndmask_b32_e64 v11, 0, 0x400000, s6
    dd 0xbf870112    ; 0356c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 03570: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 03574: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00012    ; 03578: s_branch 18
    dd 0xbf870091    ; 0357c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3616140e    ; 03580: v_and_b32_e32 v11, s14, v10
    dd 0x7c941610    ; 03584: v_cmp_eq_u32_e32 vcc_lo, s16, v11
    dd 0x8b076a06    ; 03588: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0358c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03590: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03594: s_cbranch_execz 10
    dd 0x32141411    ; 03598: v_lshrrev_b32_e32 v10, s17, v10
    dd 0xbf870091    ; 0359c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 035a0: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 035ac: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 035b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 035b8: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 035c0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 035c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36141aff, 0x7fffffff    ; 035c8: v_and_b32_e32 v10, 0x7fffffff, v13
    dd 0xbf8700a1    ; 035d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 035d4: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0x02141a80    ; 035d8: v_cndmask_b32_e32 v10, 0, v13, vcc_lo
    dd 0x7c8214c1    ; 035dc: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 035e0: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 035ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a14150b    ; 035f0: v_xor_b32_e32 v10, v11, v10
    dd 0x38185a97    ; 035f4: v_or_b32_e32 v12, 23, v45
    dd 0x7c9a180c    ; 035f8: v_cmp_ne_u32_e32 vcc_lo, s12, v12
    dd 0xbf870003    ; 035fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x021414ff, 0xff800000    ; 03600: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0xd44c0006, 0x0202183c    ; 03608: v_cmp_gt_u32_e64 s6, s60, v12
    dd 0x8b6a127e    ; 03610: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000f    ; 03614: s_cbranch_vccz 15
    dd 0x7c921410    ; 03618: v_cmp_lt_u32_e32 vcc_lo, s16, v10
    dd 0xd44a0007, 0x02021410    ; 0361c: v_cmp_eq_u32_e64 s7, s16, v10
    dd 0x8b1e6a06    ; 03624: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03628: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x0079fe80, 0x00800000    ; 0362c: v_cndmask_b32_e64 v10, 0, 0x800000, s30
    dd 0xd501000b, 0x0019fe80, 0x00800000    ; 03638: v_cndmask_b32_e64 v11, 0, 0x800000, s6
    dd 0xbf870112    ; 03644: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 03648: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 0364c: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00011    ; 03650: s_branch 17
    dd 0x3616140e    ; 03654: v_and_b32_e32 v11, s14, v10
    dd 0xbf8704a1    ; 03658: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c941610    ; 0365c: v_cmp_eq_u32_e32 vcc_lo, s16, v11
    dd 0x8b076a06    ; 03660: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 03664: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03668: s_cbranch_execz 10
    dd 0x32141411    ; 0366c: v_lshrrev_b32_e32 v10, s17, v10
    dd 0xbf870091    ; 03670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 03674: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 03680: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 03688: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 0368c: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 03694: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00001    ; 03698: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 0369c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36140cff, 0x7fffffff    ; 036a0: v_and_b32_e32 v10, 0x7fffffff, v6
    dd 0xd44c0006, 0x02025e3c    ; 036a8: v_cmp_gt_u32_e64 s6, s60, v47
    dd 0xbf8700a2    ; 036b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 036b4: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0x020c0c80    ; 036b8: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820cc1    ; 036bc: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd501000a, 0x01a9fec1, 0x80000000    ; 036c0: v_cndmask_b32_e64 v10, -1, 0x80000000, vcc_lo
    dd 0x7c9a5e0c    ; 036cc: v_cmp_ne_u32_e32 vcc_lo, s12, v47
    dd 0xbf870092    ; 036d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a0c0d0a    ; 036d4: v_xor_b32_e32 v6, v10, v6
    dd 0x020c0cff, 0xff800000    ; 036d8: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a127e    ; 036e0: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 036e4: s_cbranch_vccz 16
    dd 0xbf870001    ; 036e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c10    ; 036ec: v_cmp_lt_u32_e32 vcc_lo, s16, v6
    dd 0xd44a0007, 0x02020c10    ; 036f0: v_cmp_eq_u32_e64 s7, s16, v6
    dd 0x8b1e6a06    ; 036f8: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 036fc: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x0079fe80, 0x01000000    ; 03700: v_cndmask_b32_e64 v6, 0, 0x1000000, s30
    dd 0xd501000a, 0x0019fe80, 0x01000000    ; 0370c: v_cndmask_b32_e64 v10, 0, 0x1000000, s6
    dd 0xbf870112    ; 03718: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 0371c: v_or_b32_e32 v34, v34, v6
    dd 0x38481524    ; 03720: v_or_b32_e32 v36, v36, v10
    dd 0xbfa00012    ; 03724: s_branch 18
    dd 0xbf870091    ; 03728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36140c0e    ; 0372c: v_and_b32_e32 v10, s14, v6
    dd 0x7c941410    ; 03730: v_cmp_eq_u32_e32 vcc_lo, s16, v10
    dd 0x8b076a06    ; 03734: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03738: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0373c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03740: s_cbranch_execz 10
    dd 0x320c0c11    ; 03744: v_lshrrev_b32_e32 v6, s17, v6
    dd 0xbf870091    ; 03748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 0374c: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03758: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 03760: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 03764: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 0376c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03770: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c0eff, 0x7fffffff    ; 03774: v_and_b32_e32 v6, 0x7fffffff, v7
    dd 0x38145a99    ; 0377c: v_or_b32_e32 v10, 25, v45
    dd 0xbf870112    ; 03780: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a0c80    ; 03784: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0xd44c0006, 0x0202143c    ; 03788: v_cmp_gt_u32_e64 s6, s60, v10
    dd 0x020c0e80    ; 03790: v_cndmask_b32_e32 v6, 0, v7, vcc_lo
    dd 0xbf870131    ; 03794: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c820cc1    ; 03798: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 0379c: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0x7c9a140c    ; 037a8: v_cmp_ne_u32_e32 vcc_lo, s12, v10
    dd 0x3a0c0d07    ; 037ac: v_xor_b32_e32 v6, v7, v6
    dd 0xbf870001    ; 037b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020c0cff, 0xff800000    ; 037b4: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a127e    ; 037bc: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 037c0: s_cbranch_vccz 16
    dd 0xbf870001    ; 037c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c10    ; 037c8: v_cmp_lt_u32_e32 vcc_lo, s16, v6
    dd 0xd44a0007, 0x02020c10    ; 037cc: v_cmp_eq_u32_e64 s7, s16, v6
    dd 0x8b1e6a06    ; 037d4: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 037d8: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x0079fe80, 0x02000000    ; 037dc: v_cndmask_b32_e64 v6, 0, 0x2000000, s30
    dd 0xd5010007, 0x0019fe80, 0x02000000    ; 037e8: v_cndmask_b32_e64 v7, 0, 0x2000000, s6
    dd 0xbf870112    ; 037f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 037f8: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 037fc: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00012    ; 03800: s_branch 18
    dd 0xbf870091    ; 03804: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e0c0e    ; 03808: v_and_b32_e32 v7, s14, v6
    dd 0x7c940e10    ; 0380c: v_cmp_eq_u32_e32 vcc_lo, s16, v7
    dd 0x8b076a06    ; 03810: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03814: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03818: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 0381c: s_cbranch_execz 10
    dd 0x320c0c11    ; 03820: v_lshrrev_b32_e32 v6, s17, v6
    dd 0xbf870091    ; 03824: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 03828: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03834: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 0383c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 03840: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 03848: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 0384c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c10ff, 0x7fffffff    ; 03850: v_and_b32_e32 v6, 0x7fffffff, v8
    dd 0xbf8700a1    ; 03858: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 0385c: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0xcf252080, 0x6a08009a, 0x08542d06    ; 03860: v_dual_cndmask_b32 v6, 0, v8, vcc_lo :: v_dual_bitop2_b32 v8, 26, v45 bitop3:0x54
    dd 0x7c820cc1    ; 0386c: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xbf870132    ; 03870: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202103c    ; 03874: v_cmp_gt_u32_e64 s6, s60, v8
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 0387c: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0x7c9a100c    ; 03888: v_cmp_ne_u32_e32 vcc_lo, s12, v8
    dd 0x3a0c0d07    ; 0388c: v_xor_b32_e32 v6, v7, v6
    dd 0xbf870001    ; 03890: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020c0cff, 0xff800000    ; 03894: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a127e    ; 0389c: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 038a0: s_cbranch_vccz 16
    dd 0xbf870001    ; 038a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c10    ; 038a8: v_cmp_lt_u32_e32 vcc_lo, s16, v6
    dd 0xd44a0007, 0x02020c10    ; 038ac: v_cmp_eq_u32_e64 s7, s16, v6
    dd 0x8b1e6a06    ; 038b4: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 038b8: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x0079fe80, 0x04000000    ; 038bc: v_cndmask_b32_e64 v6, 0, 0x4000000, s30
    dd 0xd5010007, 0x0019fe80, 0x04000000    ; 038c8: v_cndmask_b32_e64 v7, 0, 0x4000000, s6
    dd 0xbf870112    ; 038d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 038d8: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 038dc: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00012    ; 038e0: s_branch 18
    dd 0xbf870091    ; 038e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e0c0e    ; 038e8: v_and_b32_e32 v7, s14, v6
    dd 0x7c940e10    ; 038ec: v_cmp_eq_u32_e32 vcc_lo, s16, v7
    dd 0x8b076a06    ; 038f0: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 038f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 038f8: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 038fc: s_cbranch_execz 10
    dd 0x320c0c11    ; 03900: v_lshrrev_b32_e32 v6, s17, v6
    dd 0xbf870091    ; 03904: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 03908: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03914: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 0391c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 03920: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 03928: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 0392c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c12ff, 0x7fffffff    ; 03930: v_and_b32_e32 v6, 0x7fffffff, v9
    dd 0xbf8700a1    ; 03938: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 0393c: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0x020c1280    ; 03940: v_cndmask_b32_e32 v6, 0, v9, vcc_lo
    dd 0x7c820cc1    ; 03944: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 03948: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 03954: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a0c0d07    ; 03958: v_xor_b32_e32 v6, v7, v6
    dd 0x38105a9b    ; 0395c: v_or_b32_e32 v8, 27, v45
    dd 0x7c9a100c    ; 03960: v_cmp_ne_u32_e32 vcc_lo, s12, v8
    dd 0xbf870003    ; 03964: s_delay_alu instid0(VALU_DEP_3)
    dd 0x020c0cff, 0xff800000    ; 03968: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0xd44c0006, 0x0202103c    ; 03970: v_cmp_gt_u32_e64 s6, s60, v8
    dd 0x8b6a127e    ; 03978: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000f    ; 0397c: s_cbranch_vccz 15
    dd 0x7c920c10    ; 03980: v_cmp_lt_u32_e32 vcc_lo, s16, v6
    dd 0xd44a0007, 0x02020c10    ; 03984: v_cmp_eq_u32_e64 s7, s16, v6
    dd 0x8b1e6a06    ; 0398c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03990: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x0079fe80, 0x08000000    ; 03994: v_cndmask_b32_e64 v6, 0, 0x8000000, s30
    dd 0xd5010007, 0x0019fe80, 0x08000000    ; 039a0: v_cndmask_b32_e64 v7, 0, 0x8000000, s6
    dd 0xbf870112    ; 039ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 039b0: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 039b4: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00011    ; 039b8: s_branch 17
    dd 0x360e0c0e    ; 039bc: v_and_b32_e32 v7, s14, v6
    dd 0xbf8704a1    ; 039c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e10    ; 039c4: v_cmp_eq_u32_e32 vcc_lo, s16, v7
    dd 0x8b076a06    ; 039c8: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 039cc: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 039d0: s_cbranch_execz 10
    dd 0x320c0c11    ; 039d4: v_lshrrev_b32_e32 v6, s17, v6
    dd 0xbf870091    ; 039d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 039dc: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 039e8: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 039f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 039f4: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 039fc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00000    ; 03a00: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 03a04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c04ff, 0x7fffffff    ; 03a08: v_and_b32_e32 v6, 0x7fffffff, v2
    dd 0xd44c0006, 0x02025c3c    ; 03a10: v_cmp_gt_u32_e64 s6, s60, v46
    dd 0xbf8700a2    ; 03a18: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 03a1c: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0x02040480    ; 03a20: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8204c1    ; 03a24: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010006, 0x01a9fec1, 0x80000000    ; 03a28: v_cndmask_b32_e64 v6, -1, 0x80000000, vcc_lo
    dd 0x7c9a5c0c    ; 03a34: v_cmp_ne_u32_e32 vcc_lo, s12, v46
    dd 0xbf870092    ; 03a38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a040506    ; 03a3c: v_xor_b32_e32 v2, v6, v2
    dd 0x020404ff, 0xff800000    ; 03a40: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a127e    ; 03a48: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 03a4c: s_cbranch_vccz 16
    dd 0xbf870001    ; 03a50: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920410    ; 03a54: v_cmp_lt_u32_e32 vcc_lo, s16, v2
    dd 0xd44a0007, 0x02020410    ; 03a58: v_cmp_eq_u32_e64 s7, s16, v2
    dd 0x8b1e6a06    ; 03a60: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03a64: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x0079fe80, 0x10000000    ; 03a68: v_cndmask_b32_e64 v2, 0, 0x10000000, s30
    dd 0xd5010006, 0x0019fe80, 0x10000000    ; 03a74: v_cndmask_b32_e64 v6, 0, 0x10000000, s6
    dd 0xbf870112    ; 03a80: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 03a84: v_or_b32_e32 v34, v34, v2
    dd 0x38480d24    ; 03a88: v_or_b32_e32 v36, v36, v6
    dd 0xbfa00012    ; 03a8c: s_branch 18
    dd 0xbf870091    ; 03a90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360c040e    ; 03a94: v_and_b32_e32 v6, s14, v2
    dd 0x7c940c10    ; 03a98: v_cmp_eq_u32_e32 vcc_lo, s16, v6
    dd 0x8b076a06    ; 03a9c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03aa0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03aa4: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03aa8: s_cbranch_execz 10
    dd 0x32040411    ; 03aac: v_lshrrev_b32_e32 v2, s17, v2
    dd 0xbf870091    ; 03ab0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 03ab4: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 03ac0: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 03ac8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 03acc: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 03ad4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03ad8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360406ff, 0x7fffffff    ; 03adc: v_and_b32_e32 v2, 0x7fffffff, v3
    dd 0x380c5a9d    ; 03ae4: v_or_b32_e32 v6, 29, v45
    dd 0xbf870112    ; 03ae8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a0480    ; 03aec: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xd44c0006, 0x02020c3c    ; 03af0: v_cmp_gt_u32_e64 s6, s60, v6
    dd 0x02040680    ; 03af8: v_cndmask_b32_e32 v2, 0, v3, vcc_lo
    dd 0xbf870131    ; 03afc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8204c1    ; 03b00: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 03b04: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0x7c9a0c0c    ; 03b10: v_cmp_ne_u32_e32 vcc_lo, s12, v6
    dd 0x3a040503    ; 03b14: v_xor_b32_e32 v2, v3, v2
    dd 0xbf870001    ; 03b18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020404ff, 0xff800000    ; 03b1c: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a127e    ; 03b24: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30010    ; 03b28: s_cbranch_vccz 16
    dd 0xbf870001    ; 03b2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920410    ; 03b30: v_cmp_lt_u32_e32 vcc_lo, s16, v2
    dd 0xd44a0007, 0x02020410    ; 03b34: v_cmp_eq_u32_e64 s7, s16, v2
    dd 0x8b1e6a06    ; 03b3c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03b40: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x0079fe80, 0x20000000    ; 03b44: v_cndmask_b32_e64 v2, 0, 0x20000000, s30
    dd 0xd5010003, 0x0019fe80, 0x20000000    ; 03b50: v_cndmask_b32_e64 v3, 0, 0x20000000, s6
    dd 0xbf870112    ; 03b5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 03b60: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 03b64: v_or_b32_e32 v36, v36, v3
    dd 0xbfa00012    ; 03b68: s_branch 18
    dd 0xbf870091    ; 03b6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606040e    ; 03b70: v_and_b32_e32 v3, s14, v2
    dd 0x7c940610    ; 03b74: v_cmp_eq_u32_e32 vcc_lo, s16, v3
    dd 0x8b076a06    ; 03b78: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03b7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03b80: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03b84: s_cbranch_execz 10
    dd 0x32040411    ; 03b88: v_lshrrev_b32_e32 v2, s17, v2
    dd 0xbf870091    ; 03b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 03b90: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 03b9c: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 03ba4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 03ba8: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 03bb0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03bb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360408ff, 0x7fffffff    ; 03bb8: v_and_b32_e32 v2, 0x7fffffff, v4
    dd 0xbf8700a1    ; 03bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0480    ; 03bc4: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xcf252080, 0x6a04009e, 0x04542d02    ; 03bc8: v_dual_cndmask_b32 v2, 0, v4, vcc_lo :: v_dual_bitop2_b32 v4, 30, v45 bitop3:0x54
    dd 0x7c8204c1    ; 03bd4: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xbf870132    ; 03bd8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202083c    ; 03bdc: v_cmp_gt_u32_e64 s6, s60, v4
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 03be4: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0x7c9a080c    ; 03bf0: v_cmp_ne_u32_e32 vcc_lo, s12, v4
    dd 0x3a040503    ; 03bf4: v_xor_b32_e32 v2, v3, v2
    dd 0xbf870001    ; 03bf8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020404ff, 0xff800000    ; 03bfc: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a127e    ; 03c04: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa3000e    ; 03c08: s_cbranch_vccz 14
    dd 0xbf870001    ; 03c0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920410    ; 03c10: v_cmp_lt_u32_e32 vcc_lo, s16, v2
    dd 0xd44a0007, 0x02020410    ; 03c14: v_cmp_eq_u32_e64 s7, s16, v2
    dd 0x8b1e6a06    ; 03c1c: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03c20: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x0079e880    ; 03c24: v_cndmask_b32_e64 v2, 0, 2.0, s30
    dd 0xd5010003, 0x0019e880    ; 03c2c: v_cndmask_b32_e64 v3, 0, 2.0, s6
    dd 0xbf870112    ; 03c34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 03c38: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 03c3c: v_or_b32_e32 v36, v36, v3
    dd 0xbfa00012    ; 03c40: s_branch 18
    dd 0xbf870091    ; 03c44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606040e    ; 03c48: v_and_b32_e32 v3, s14, v2
    dd 0x7c940610    ; 03c4c: v_cmp_eq_u32_e32 vcc_lo, s16, v3
    dd 0x8b076a06    ; 03c50: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03c54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03c58: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03c5c: s_cbranch_execz 10
    dd 0x32040411    ; 03c60: v_lshrrev_b32_e32 v2, s17, v2
    dd 0xbf870091    ; 03c64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 03c68: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 03c74: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 03c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 03c80: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 03c88: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03c8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36040aff, 0x7fffffff    ; 03c90: v_and_b32_e32 v2, 0x7fffffff, v5
    dd 0xbf8700a1    ; 03c98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0480    ; 03c9c: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02040a80    ; 03ca0: v_cndmask_b32_e32 v2, 0, v5, vcc_lo
    dd 0x7c8204c1    ; 03ca4: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 03ca8: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 03cb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a040503    ; 03cb8: v_xor_b32_e32 v2, v3, v2
    dd 0x38085a9f    ; 03cbc: v_or_b32_e32 v4, 31, v45
    dd 0x7c9a080c    ; 03cc0: v_cmp_ne_u32_e32 vcc_lo, s12, v4
    dd 0xbf870003    ; 03cc4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x020404ff, 0xff800000    ; 03cc8: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0xd44c0006, 0x0202083c    ; 03cd0: v_cmp_gt_u32_e64 s6, s60, v4
    dd 0x8b6a127e    ; 03cd8: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa30011    ; 03cdc: s_cbranch_vccz 17
    dd 0x7c920410    ; 03ce0: v_cmp_lt_u32_e32 vcc_lo, s16, v2
    dd 0xd44a0007, 0x02020410    ; 03ce4: v_cmp_eq_u32_e64 s7, s16, v2
    dd 0x8b1e6a06    ; 03cec: s_and_b32 s30, s6, vcc_lo
    dd 0x8b060706    ; 03cf0: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x0079fe80, 0x80000000    ; 03cf4: v_cndmask_b32_e64 v2, 0, 0x80000000, s30
    dd 0xd5010003, 0x0019fe80, 0x80000000    ; 03d00: v_cndmask_b32_e64 v3, 0, 0x80000000, s6
    dd 0xbf870112    ; 03d0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 03d10: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 03d14: v_or_b32_e32 v36, v36, v3
    dd 0x8b06127e    ; 03d18: s_and_b32 s6, exec_lo, s18
    dd 0xbfa1f8fd    ; 03d1c: s_cbranch_scc0 63741
    dd 0xbfa00014    ; 03d20: s_branch 20
    dd 0x3606040e    ; 03d24: v_and_b32_e32 v3, s14, v2
    dd 0xbf8704a1    ; 03d28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940610    ; 03d2c: v_cmp_eq_u32_e32 vcc_lo, s16, v3
    dd 0x8b076a06    ; 03d30: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 03d34: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03d38: s_cbranch_execz 10
    dd 0x32040411    ; 03d3c: v_lshrrev_b32_e32 v2, s17, v2
    dd 0xbf870091    ; 03d40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 03d44: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 03d50: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 03d58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 03d5c: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 03d64: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 03d68: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b06127e    ; 03d6c: s_and_b32 s6, exec_lo, s18
    dd 0xbfa1f8e8    ; 03d70: s_cbranch_scc0 63720
    dd 0xbf870001    ; 03d74: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0007, 0x02010124    ; 03d78: v_bcnt_u32_b32 v7, v36, 0
    dd 0x7e0c0500    ; 03d80: v_readfirstlane_b32 s6, v0
    dd 0xbf881f83    ; 03d84: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x02000726    ; 03d88: ds_bpermute_b32 v2, v38, v7
    dd 0x85078506    ; 03d90: s_lshr_b32 s7, s6, 5
    dd 0xbfc60000    ; 03d94: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00010102    ; 03d98: v_cndmask_b32_e64 v2, v2, 0, s0
    dd 0xbf8700d1    ; 03da0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd71e0004, 0x02020524    ; 03da4: v_bcnt_u32_b32 v4, v36, v2
    dd 0xbf880f9f    ; 03dac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000427    ; 03db0: ds_bpermute_b32 v3, v39, v4
    dd 0xbfc60000    ; 03db8: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00050103    ; 03dbc: v_cndmask_b32_e64 v3, v3, 0, s1
    dd 0x4a0a0903    ; 03dc4: v_add_nc_u32_e32 v5, v3, v4
    dd 0xbf880f83    ; 03dc8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x04000528    ; 03dcc: ds_bpermute_b32 v4, v40, v5
    dd 0xbfc60000    ; 03dd4: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00090104    ; 03dd8: v_cndmask_b32_e64 v4, v4, 0, s2
    dd 0xbf8700d1    ; 03de0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a0c0b04    ; 03de4: v_add_nc_u32_e32 v6, v4, v5
    dd 0xbf880f83    ; 03de8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x05000629    ; 03dec: ds_bpermute_b32 v5, v41, v6
    dd 0xbfc60000    ; 03df4: s_wait_dscnt 0x0
    dd 0xd5010005, 0x000d0105    ; 03df8: v_cndmask_b32_e64 v5, v5, 0, s3
    dd 0x4a100d05    ; 03e00: v_add_nc_u32_e32 v8, v5, v6
    dd 0xbf880f83    ; 03e04: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0600082a    ; 03e08: ds_bpermute_b32 v6, v42, v8
    dd 0xbfc60000    ; 03e10: s_wait_dscnt 0x0
    dd 0xd5010006, 0x00110106    ; 03e14: v_cndmask_b32_e64 v6, v6, 0, s4
    dd 0xbf88ff83    ; 03e1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03e20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a101106    ; 03e24: v_add_nc_u32_e32 v8, v6, v8
    dd 0xbe9e2005    ; 03e28: s_and_saveexec_b32 s30, s5
    dd 0x841f8207    ; 03e2c: s_lshl_b32 s31, s7, 2
    dd 0xbf870009    ; 03e30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e12021f    ; 03e34: v_mov_b32_e32 v9, s31
    dd 0xbf880f9f    ; 03e38: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000809    ; 03e3c: ds_store_b32 v9, v8
    dd 0x8c7e1e7e    ; 03e44: s_or_b32 exec_lo, exec_lo, s30
    dd 0xbfc60000    ; 03e48: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03e4c: s_barrier_signal -1
    dd 0xbf078007    ; 03e50: s_cmp_lg_u32 s7, 0
    dd 0x986a80c1    ; 03e54: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf06    ; 03e58: s_cmp_gt_u32 s6, 63
    dd 0xbf94ffff    ; 03e5c: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x0e000023    ; 03e60: ds_load_b128 v[14:17], v35
    dd 0xdbfc0010, 0x12000023    ; 03e68: ds_load_b128 v[18:21], v35 offset:16
    dd 0xbfc60001    ; 03e70: s_wait_dscnt 0x1
    dd 0xbf88ff8b    ; 03e74: s_wait_alu depctr_vm_vsrc(2)
    dd 0x02121c80    ; 03e78: v_cndmask_b32_e32 v9, 0, v14, vcc_lo
    dd 0x986a80c1    ; 03e7c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 03e80: s_cmp_gt_u32 s6, 0x5f
    dd 0x02141e80    ; 03e88: v_cndmask_b32_e32 v10, 0, v15, vcc_lo
    dd 0x986a80c1    ; 03e8c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca602080, 0x0b0c120d    ; 03e90: v_dual_cndmask_b32 v11, 0, v16 :: v_dual_add_nc_u32 v12, s13, v9
    dd 0xbf08ff06, 0x0000007f    ; 03e98: s_cmp_gt_u32 s6, 0x7f
    dd 0x4a1c1d0f    ; 03ea0: v_add_nc_u32_e32 v14, v15, v14
    dd 0x986a80c1    ; 03ea4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf8700c2    ; 03ea8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca602280, 0x0c0c150c    ; 03eac: v_dual_cndmask_b32 v12, 0, v17 :: v_dual_add_nc_u32 v13, v12, v10
    dd 0xbf08ff06, 0x0000009f    ; 03eb4: s_cmp_gt_u32 s6, 0x9f
    dd 0x986a80c1    ; 03ebc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 03ec0: s_wait_dscnt 0x0
    dd 0xca602480, 0x0d16170d    ; 03ec4: v_dual_cndmask_b32 v13, 0, v18 :: v_dual_add_nc_u32 v22, v13, v11
    dd 0xbf08ff06, 0x000000bf    ; 03ecc: s_cmp_gt_u32 s6, 0xbf
    dd 0x986a80c1    ; 03ed4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870141    ; 03ed8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x4a1e1916    ; 03edc: v_add_nc_u32_e32 v15, v22, v12
    dd 0xbf08ff06, 0x000000df    ; 03ee0: s_cmp_gt_u32 s6, 0xdf
    dd 0xcf40910e, 0x00100080, 0x0e6a1310    ; 03ee8: v_dual_add_nc_u32 v16, v14, v16 :: v_dual_cndmask_b32 v14, 0, v19, vcc_lo
    dd 0x986a80c1    ; 03ef4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca602880, 0x0f161b0f    ; 03ef8: v_dual_cndmask_b32 v15, 0, v20 :: v_dual_add_nc_u32 v22, v15, v13
    dd 0xbf8701a2    ; 03f00: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x4a202310    ; 03f04: v_add_nc_u32_e32 v16, v16, v17
    dd 0x7c9a4880    ; 03f08: v_cmp_ne_u32_e32 vcc_lo, 0, v36
    dd 0x4a221d16    ; 03f0c: v_add_nc_u32_e32 v17, v22, v14
    dd 0xbf870091    ; 03f10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410110, 0x00120111, 0x11000f10    ; 03f14: v_dual_add_nc_u32 v16, v16, v18 :: v_dual_add_nc_u32 v17, v17, v15
    dd 0x4c0e0f11    ; 03f20: v_sub_nc_u32_e32 v7, v17, v7
    dd 0xbf870091    ; 03f24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410110, 0x00130107, 0x07000810    ; 03f28: v_dual_add_nc_u32 v16, v16, v19 :: v_dual_add_nc_u32 v7, v7, v8
    dd 0x4a202910    ; 03f34: v_add_nc_u32_e32 v16, v16, v20
    dd 0xbf870112    ; 03f38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x02020e0a    ; 03f3c: v_cmp_gt_u32_e64 s6, s10, v7
    dd 0x4a102b10    ; 03f44: v_add_nc_u32_e32 v8, v16, v21
    dd 0x8b06066a    ; 03f48: s_and_b32 s6, vcc_lo, s6
    dd 0xbf870001    ; 03f4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0e0508    ; 03f50: v_readfirstlane_b32 s7, v8
    dd 0xbe9e2006    ; 03f54: s_and_saveexec_b32 s30, s6
    dd 0xbfa50027    ; 03f58: s_cbranch_execz 39
    dd 0x4a0e1f0a    ; 03f5c: v_add_nc_u32_e32 v7, v10, v15
    dd 0xbe9f0080    ; 03f60: s_mov_b32 s31, 0
    dd 0xbf870091    ; 03f64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1d07    ; 03f68: v_add_nc_u32_e32 v7, v7, v14
    dd 0x4a0e1b07    ; 03f6c: v_add_nc_u32_e32 v7, v7, v13
    dd 0xbf870091    ; 03f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1907    ; 03f74: v_add_nc_u32_e32 v7, v7, v12
    dd 0x4a0e1707    ; 03f78: v_add_nc_u32_e32 v7, v7, v11
    dd 0xbf870091    ; 03f7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1307    ; 03f80: v_add_nc_u32_e32 v7, v7, v9
    dd 0x4a0e0e81    ; 03f84: v_add_nc_u32_e32 v7, 1, v7
    dd 0xbf870091    ; 03f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x040a0d07    ; 03f8c: v_add3_u32 v2, v7, v6, v2
    dd 0xd6550002, 0x04120702    ; 03f94: v_add3_u32 v2, v2, v3, v4
    dd 0xbf870001    ; 03f9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550002, 0x00360b02    ; 03fa0: v_add3_u32 v2, v2, v5, s13
    dd 0xcf510080, 0x002400c1, 0x04002403    ; 03fa8: v_dual_sub_nc_u32 v3, 0, v36 :: v_dual_add_nc_u32 v4, -1, v36
    dd 0xbf8701a2    ; 03fb4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7c96040a    ; 03fb8: v_cmp_le_u32_e32 vcc_lo, s10, v2
    dd 0x4a040481    ; 03fbc: v_add_nc_u32_e32 v2, 1, v2
    dd 0xd6570022, 0x048a0724    ; 03fc0: v_and_or_b32 v34, v36, v3, v34
    dd 0xbf870094    ; 03fc8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36484904    ; 03fcc: v_and_b32_e32 v36, v4, v36
    dd 0xd44a0006, 0x02024880    ; 03fd0: v_cmp_eq_u32_e64 s6, 0, v36
    dd 0x8c066a06    ; 03fd8: s_or_b32 s6, s6, vcc_lo
    dd 0xbf870499    ; 03fdc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b06067e    ; 03fe0: s_and_b32 s6, exec_lo, s6
    dd 0x8c1f1f06    ; 03fe4: s_or_b32 s31, s6, s31
    dd 0xbf870009    ; 03fe8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e1f7e    ; 03fec: s_and_not1_b32 exec_lo, exec_lo, s31
    dd 0xbfa6ffed    ; 03ff0: s_cbranch_execnz 65517
    dd 0x8c7e1f7e    ; 03ff4: s_or_b32 exec_lo, exec_lo, s31
    dd 0xbf870009    ; 03ff8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e1e7e    ; 03ffc: s_or_b32 exec_lo, exec_lo, s30
    dd 0xd71e000a, 0x02010122    ; 04000: v_bcnt_u32_b32 v10, v34, 0
    dd 0xbe804ec1    ; 04008: s_barrier_signal -1
    dd 0x7e0c0500    ; 0400c: v_readfirstlane_b32 s6, v0
    dd 0xbf881f9f    ; 04010: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x02000a26    ; 04014: ds_bpermute_b32 v2, v38, v10
    dd 0x85228506    ; 0401c: s_lshr_b32 s34, s6, 5
    dd 0xbf94ffff    ; 04020: s_barrier_wait 0xffff
    dd 0xbfc60000    ; 04024: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00010102    ; 04028: v_cndmask_b32_e64 v2, v2, 0, s0
    dd 0xbf870001    ; 04030: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0002, 0x02020522    ; 04034: v_bcnt_u32_b32 v2, v34, v2
    dd 0xbf880f9f    ; 0403c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000227    ; 04040: ds_bpermute_b32 v3, v39, v2
    dd 0xbfc60000    ; 04048: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00050103    ; 0404c: v_cndmask_b32_e64 v3, v3, 0, s1
    dd 0xbf88ff83    ; 04054: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04058: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a040503    ; 0405c: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 04060: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000228    ; 04064: ds_bpermute_b32 v3, v40, v2
    dd 0xbfc60000    ; 0406c: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00090103    ; 04070: v_cndmask_b32_e64 v3, v3, 0, s2
    dd 0xbf88ff83    ; 04078: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0407c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a040503    ; 04080: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 04084: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000229    ; 04088: ds_bpermute_b32 v3, v41, v2
    dd 0xbfc60000    ; 04090: s_wait_dscnt 0x0
    dd 0xd5010003, 0x000d0103    ; 04094: v_cndmask_b32_e64 v3, v3, 0, s3
    dd 0xbf88ff83    ; 0409c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700d1    ; 040a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a040503    ; 040a4: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 040a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0300022a    ; 040ac: ds_bpermute_b32 v3, v42, v2
    dd 0xbfc60000    ; 040b4: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00110103    ; 040b8: v_cndmask_b32_e64 v3, v3, 0, s4
    dd 0x4a160503    ; 040c0: v_add_nc_u32_e32 v11, v3, v2
    dd 0xbe9e2005    ; 040c4: s_and_saveexec_b32 s30, s5
    dd 0x841f8222    ; 040c8: s_lshl_b32 s31, s34, 2
    dd 0xbf88ff83    ; 040cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e04021f    ; 040d0: v_mov_b32_e32 v2, s31
    dd 0xbf880f9f    ; 040d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000b02    ; 040d8: ds_store_b32 v2, v11
    dd 0x8c7e1e7e    ; 040e0: s_or_b32 exec_lo, exec_lo, s30
    dd 0xbfc60000    ; 040e4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 040e8: s_barrier_signal -1
    dd 0xbe9f007e    ; 040ec: s_mov_b32 s31, exec_lo
    dd 0xbf94ffff    ; 040f0: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x06000023    ; 040f4: ds_load_b128 v[6:9], v35
    dd 0xbf880f87    ; 040fc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xdbfc0010, 0x02000023    ; 04100: ds_load_b128 v[2:5], v35 offset:16
    dd 0xbfc60001    ; 04108: s_wait_dscnt 0x1
    dd 0x4a180d07    ; 0410c: v_add_nc_u32_e32 v12, v7, v6
    dd 0xbf870091    ; 04110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18110c    ; 04114: v_add_nc_u32_e32 v12, v12, v8
    dd 0x4a18130c    ; 04118: v_add_nc_u32_e32 v12, v12, v9
    dd 0xbfc60000    ; 0411c: s_wait_dscnt 0x0
    dd 0xbf870091    ; 04120: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18050c    ; 04124: v_add_nc_u32_e32 v12, v12, v2
    dd 0x4a18070c    ; 04128: v_add_nc_u32_e32 v12, v12, v3
    dd 0xbf870091    ; 0412c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18090c    ; 04130: v_add_nc_u32_e32 v12, v12, v4
    dd 0x4a0a0b0c    ; 04134: v_add_nc_u32_e32 v5, v12, v5
    dd 0xbf870001    ; 04138: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e3c0505    ; 0413c: v_readfirstlane_b32 s30, v5
    dd 0x7d9a4480    ; 04140: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5f7ed    ; 04144: s_cbranch_execz 63469
    dd 0xbf08bf06    ; 04148: s_cmp_gt_u32 s6, 63
    dd 0x986a80c1    ; 0414c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf078022    ; 04150: s_cmp_lg_u32 s34, 0
    dd 0x020a0e80    ; 04154: v_cndmask_b32_e32 v5, 0, v7, vcc_lo
    dd 0x986a80c1    ; 04158: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 0415c: s_cmp_gt_u32 s6, 0x5f
    dd 0x020c0c80    ; 04164: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x986a80c1    ; 04168: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000007f    ; 0416c: s_cmp_gt_u32 s6, 0x7f
    dd 0x020e1080    ; 04174: v_cndmask_b32_e32 v7, 0, v8, vcc_lo
    dd 0x986a80c1    ; 04178: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a0c0c0b    ; 0417c: v_add_nc_u32_e32 v6, s11, v6
    dd 0xbf08ff06, 0x0000009f    ; 04180: s_cmp_gt_u32 s6, 0x9f
    dd 0xbf870141    ; 04188: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x4a0a0b06    ; 0418c: v_add_nc_u32_e32 v5, v6, v5
    dd 0x020c1280    ; 04190: v_cndmask_b32_e32 v6, 0, v9, vcc_lo
    dd 0x986a80c1    ; 04194: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x000000bf    ; 04198: s_cmp_gt_u32 s6, 0xbf
    dd 0xca600480, 0x02040f05    ; 041a0: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_add_nc_u32 v5, v5, v7
    dd 0x986a80c1    ; 041a8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x000000df    ; 041ac: s_cmp_gt_u32 s6, 0xdf
    dd 0xbe860080    ; 041b4: s_mov_b32 s6, 0
    dd 0xbf870001    ; 041b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf250080, 0x6a030105, 0x05000603    ; 041bc: v_dual_cndmask_b32 v3, 0, v3, vcc_lo :: v_dual_add_nc_u32 v5, v5, v6
    dd 0x986a80c1    ; 041c8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 041cc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf250080, 0x6a040105, 0x02000204    ; 041d0: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf870091    ; 041dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040702    ; 041e0: v_add_nc_u32_e32 v2, v2, v3
    dd 0x4a040902    ; 041e4: v_add_nc_u32_e32 v2, v2, v4
    dd 0xbf870091    ; 041e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c041502    ; 041ec: v_sub_nc_u32_e32 v2, v2, v10
    dd 0x4a041702    ; 041f0: v_add_nc_u32_e32 v2, v2, v11
    dd 0xbf88ff83    ; 041f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e087522    ; 041f8: v_ctz_i32_b32_e32 v4, v34
    dd 0xbf870091    ; 041fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4120c1, 0x00220104, 0x04542d03    ; 04200: v_dual_add_nc_u32 v3, -1, v34 :: v_dual_bitop2_b32 v4, v4, v45 bitop3:0x54
    dd 0x36444503    ; 0420c: v_and_b32_e32 v34, v3, v34
    dd 0x360604ff, 0x000007ff    ; 04210: v_and_b32_e32 v3, 0x7ff, v2
    dd 0xbf870191    ; 04218: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf411081, 0x00020082, 0x03000302    ; 0421c: v_dual_add_nc_u32 v2, 1, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0x7c944480    ; 04228: v_cmp_eq_u32_e32 vcc_lo, 0, v34
    dd 0xbf881f9f    ; 0422c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341140, 0x00000403    ; 04230: ds_store_b32 v3, v4 offset:4416
    dd 0x8c06066a    ; 04238: s_or_b32 s6, vcc_lo, s6
    dd 0xbf870009    ; 0423c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e067e    ; 04240: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffeb    ; 04244: s_cbranch_execnz 65515
    dd 0xbfa0f7ac    ; 04248: s_branch 63404
    dd 0x8b6a127e    ; 0424c: s_and_b32 vcc_lo, exec_lo, s18
    dd 0xbfa400d6    ; 04250: s_cbranch_vccnz 214
    dd 0xbfc60000    ; 04254: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04258: s_barrier_signal -1
    dd 0x7e0c0500    ; 0425c: v_readfirstlane_b32 s6, v0
    dd 0x85078506    ; 04260: s_lshr_b32 s7, s6, 5
    dd 0xbf94ffff    ; 04264: s_barrier_wait 0xffff
    dd 0xbf882f83    ; 04268: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xd8d81140, 0x02000044    ; 0426c: ds_load_b32 v2, v68 offset:4416
    dd 0xbf881f9f    ; 04274: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d81544, 0x03000044    ; 04278: ds_load_b32 v3, v68 offset:5444
    dd 0xd8d81948, 0x04000044    ; 04280: ds_load_b32 v4, v68 offset:6472
    dd 0xd8d81d4c, 0x05000044    ; 04288: ds_load_b32 v5, v68 offset:7500
    dd 0xd8d82150, 0x06000044    ; 04290: ds_load_b32 v6, v68 offset:8528
    dd 0xd8d82554, 0x07000044    ; 04298: ds_load_b32 v7, v68 offset:9556
    dd 0xd8d82958, 0x08000044    ; 042a0: ds_load_b32 v8, v68 offset:10584
    dd 0xd8d82d5c, 0x09000044    ; 042a8: ds_load_b32 v9, v68 offset:11612
    dd 0xbfc60006    ; 042b0: s_wait_dscnt 0x6
    dd 0x4a040503    ; 042b4: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 042b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83160, 0x03000044    ; 042bc: ds_load_b32 v3, v68 offset:12640
    dd 0xd8d83564, 0x0a000044    ; 042c4: ds_load_b32 v10, v68 offset:13668
    dd 0xbfc60006    ; 042cc: s_wait_dscnt 0x6
    dd 0xd6550002, 0x04160902    ; 042d0: v_add3_u32 v2, v2, v4, v5
    dd 0xbf880f9f    ; 042d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83968, 0x04000044    ; 042dc: ds_load_b32 v4, v68 offset:14696
    dd 0xd8d83d6c, 0x05000044    ; 042e4: ds_load_b32 v5, v68 offset:15724
    dd 0xbfc60006    ; 042ec: s_wait_dscnt 0x6
    dd 0xd6550002, 0x041e0d02    ; 042f0: v_add3_u32 v2, v2, v6, v7
    dd 0xbf880f9f    ; 042f8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84170, 0x06000044    ; 042fc: ds_load_b32 v6, v68 offset:16752
    dd 0xd8d84574, 0x07000044    ; 04304: ds_load_b32 v7, v68 offset:17780
    dd 0xd8d84978, 0x0b000044    ; 0430c: ds_load_b32 v11, v68 offset:18808
    dd 0xd8d84d7c, 0x0c000044    ; 04314: ds_load_b32 v12, v68 offset:19836
    dd 0xd8341140, 0x00002344    ; 0431c: ds_store_b32 v68, v35 offset:4416
    dd 0xd8341544, 0x00002344    ; 04324: ds_store_b32 v68, v35 offset:5444
    dd 0xd8341948, 0x00002344    ; 0432c: ds_store_b32 v68, v35 offset:6472
    dd 0xd8341d4c, 0x00002344    ; 04334: ds_store_b32 v68, v35 offset:7500
    dd 0xd8342150, 0x00002344    ; 0433c: ds_store_b32 v68, v35 offset:8528
    dd 0xd8342554, 0x00002344    ; 04344: ds_store_b32 v68, v35 offset:9556
    dd 0xd8342958, 0x00002344    ; 0434c: ds_store_b32 v68, v35 offset:10584
    dd 0xd8342d5c, 0x00002344    ; 04354: ds_store_b32 v68, v35 offset:11612
    dd 0xd8343160, 0x00002344    ; 0435c: ds_store_b32 v68, v35 offset:12640
    dd 0xd8343564, 0x00002344    ; 04364: ds_store_b32 v68, v35 offset:13668
    dd 0xd8343968, 0x00002344    ; 0436c: ds_store_b32 v68, v35 offset:14696
    dd 0xd8343d6c, 0x00002344    ; 04374: ds_store_b32 v68, v35 offset:15724
    dd 0xd8344170, 0x00002344    ; 0437c: ds_store_b32 v68, v35 offset:16752
    dd 0xd8344574, 0x00002344    ; 04384: ds_store_b32 v68, v35 offset:17780
    dd 0xd8344978, 0x00002344    ; 0438c: ds_store_b32 v68, v35 offset:18808
    dd 0xd8344d7c, 0x00002344    ; 04394: ds_store_b32 v68, v35 offset:19836
    dd 0xbfc60018    ; 0439c: s_wait_dscnt 0x18
    dd 0xd6550002, 0x04261102    ; 043a0: v_add3_u32 v2, v2, v8, v9
    dd 0xbfc60016    ; 043a8: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 043ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x042a0702    ; 043b0: v_add3_u32 v2, v2, v3, v10
    dd 0xbfc60014    ; 043b8: s_wait_dscnt 0x14
    dd 0xd6550002, 0x04160902    ; 043bc: v_add3_u32 v2, v2, v4, v5
    dd 0xbfc60012    ; 043c4: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 043c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x041e0d02    ; 043cc: v_add3_u32 v2, v2, v6, v7
    dd 0xbfc60010    ; 043d4: s_wait_dscnt 0x10
    dd 0xd6550002, 0x04321702    ; 043d8: v_add3_u32 v2, v2, v11, v12
    dd 0xbf880f9f    ; 043e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000226    ; 043e4: ds_bpermute_b32 v3, v38, v2
    dd 0xbfc60000    ; 043ec: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00010103    ; 043f0: v_cndmask_b32_e64 v3, v3, 0, s0
    dd 0xbf870001    ; 043f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060503    ; 043fc: v_add_nc_u32_e32 v3, v3, v2
    dd 0xbf880f9f    ; 04400: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000327    ; 04404: ds_bpermute_b32 v4, v39, v3
    dd 0xbfc60000    ; 0440c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00050104    ; 04410: v_cndmask_b32_e64 v4, v4, 0, s1
    dd 0xbf88ff83    ; 04418: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0441c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 04420: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbf880f9f    ; 04424: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000328    ; 04428: ds_bpermute_b32 v4, v40, v3
    dd 0xbfc60000    ; 04430: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00090104    ; 04434: v_cndmask_b32_e64 v4, v4, 0, s2
    dd 0xbf88ff83    ; 0443c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04440: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 04444: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbf880f9f    ; 04448: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000329    ; 0444c: ds_bpermute_b32 v4, v41, v3
    dd 0xbfc60000    ; 04454: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000d0104    ; 04458: v_cndmask_b32_e64 v4, v4, 0, s3
    dd 0xbf88ff83    ; 04460: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04464: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 04468: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbf880f9f    ; 0446c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0400032a    ; 04470: ds_bpermute_b32 v4, v42, v3
    dd 0xbfc60000    ; 04478: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00110104    ; 0447c: v_cndmask_b32_e64 v4, v4, 0, s4
    dd 0xbf88ff83    ; 04484: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04488: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 0448c: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbe922005    ; 04490: s_and_saveexec_b32 s18, s5
    dd 0x84138207    ; 04494: s_lshl_b32 s19, s7, 2
    dd 0xbf870009    ; 04498: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e080213    ; 0449c: v_mov_b32_e32 v4, s19
    dd 0xbf880f9f    ; 044a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000304    ; 044a4: ds_store_b32 v4, v3
    dd 0x8c7e127e    ; 044ac: s_or_b32 exec_lo, exec_lo, s18
    dd 0xbfc60000    ; 044b0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 044b4: s_barrier_signal -1
    dd 0xbf078007    ; 044b8: s_cmp_lg_u32 s7, 0
    dd 0x986a80c1    ; 044bc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf06    ; 044c0: s_cmp_gt_u32 s6, 63
    dd 0xbf94ffff    ; 044c4: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 044c8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x04000023    ; 044cc: ds_load_b128 v[4:7], v35
    dd 0xdbf80010, 0x08000023    ; 044d4: ds_load_b96 v[8:10], v35 offset:16
    dd 0xbfc60001    ; 044dc: s_wait_dscnt 0x1
    dd 0x02080880    ; 044e0: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x986a80c1    ; 044e4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 044e8: s_cmp_gt_u32 s6, 0x5f
    dd 0x020a0a80    ; 044f0: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x986a80c1    ; 044f4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000007f    ; 044f8: s_cmp_gt_u32 s6, 0x7f
    dd 0x020c0c80    ; 04500: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x986a80c1    ; 04504: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca600e80, 0x05040905    ; 04508: v_dual_cndmask_b32 v5, 0, v7 :: v_dual_add_nc_u32 v4, v5, v4
    dd 0xbf08ff06, 0x0000009f    ; 04510: s_cmp_gt_u32 s6, 0x9f
    dd 0x986a80c1    ; 04518: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 0451c: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 04520: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf409104, 0x00060080, 0x066a0804    ; 04524: v_dual_add_nc_u32 v4, v4, v6 :: v_dual_cndmask_b32 v6, 0, v8, vcc_lo
    dd 0xbf08ff06, 0x000000bf    ; 04530: s_cmp_gt_u32 s6, 0xbf
    dd 0x986a80c1    ; 04538: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a080b04    ; 0453c: v_add_nc_u32_e32 v4, v4, v5
    dd 0x020a1280    ; 04540: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0xbf08ff06, 0x000000df    ; 04544: s_cmp_gt_u32 s6, 0xdf
    dd 0x986a80c1    ; 0454c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 04550: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080d04    ; 04554: v_add_nc_u32_e32 v4, v4, v6
    dd 0xcf250080, 0x6a0a0104, 0x04000506    ; 04558: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_add_nc_u32 v4, v4, v5
    dd 0xbf870091    ; 04564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550003, 0x040e0d04    ; 04568: v_add3_u32 v3, v4, v6, v3
    dd 0x4c040503    ; 04570: v_sub_nc_u32_e32 v2, v3, v2
    dd 0xd44b0006, 0x0202060a    ; 04574: v_cmp_le_u32_e64 s6, s10, v3
    dd 0xbf8704a2    ; 0457c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040a    ; 04580: v_cmp_gt_u32_e32 vcc_lo, s10, v2
    dd 0x8b076a06    ; 04584: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 04588: s_and_saveexec_b32 s6, s7
    dd 0xbfa5f6c3    ; 0458c: s_cbranch_execz 63171
    dd 0xd6560003, 0x0040232b    ; 04590: v_lshl_or_b32 v3, v43, s17, s16
    dd 0x4c04040a    ; 04598: v_sub_nc_u32_e32 v2, s10, v2
    dd 0xbf880f9f    ; 0459c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380e0c, 0x00020323    ; 045a0: ds_store_2addr_b32 v35, v3, v2 offset0:12 offset1:14
    dd 0xbfa0f6bc    ; 045a8: s_branch 63164
    dd 0xbe80007e    ; 045ac: s_mov_b32 s0, exec_lo
    dd 0x7d98003d    ; 045b0: v_cmpx_gt_u32_e32 s61, v0
    dd 0xbfa51389    ; 045b4: s_cbranch_execz 5001
    dd 0xbf108018    ; 045b8: s_cmp_eq_u64 s[24:25], 0
    dd 0xcf208080, 0x00000144, 0x01000045    ; 045bc: v_dual_mov_b32 v69, 0 :: v_dual_mov_b32 v1, v68
    dd 0x980080c1    ; 045c8: s_cselect_b32 s0, -1, 0
    dd 0xbf0c813e    ; 045cc: s_bitcmp0_b32 s62, 1
    dd 0xbe830080    ; 045d0: s_mov_b32 s3, 0
    dd 0x980180c1    ; 045d4: s_cselect_b32 s1, -1, 0
    dd 0xbf0c833e    ; 045d8: s_bitcmp0_b32 s62, 3
    dd 0xbf88ff83    ; 045dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x5004881a    ; 045e0: v_add_nc_u64_e32 v[2:3], s[26:27], v[68:69]
    dd 0x98028384    ; 045e4: s_cselect_b32 s2, 4, 3
    dd 0xbf0d823e    ; 045e8: s_bitcmp1_b32 s62, 2
    dd 0x50088818    ; 045ec: v_add_nc_u64_e32 v[4:5], s[24:25], v[68:69]
    dd 0x98028102    ; 045f0: s_cselect_b32 s2, s2, 1
    dd 0xbf870499    ; 045f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x840402c1    ; 045f8: s_lshl_b32 s4, -1, s2
    dd 0xbe841e04    ; 045fc: s_not_b32 s4, s4
    dd 0xbfa00021    ; 04600: s_branch 33
    dd 0xbf88ff83    ; 04604: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870241    ; 04608: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552002, 0x00060004, 0x06400644    ; 0460c: v_dual_lshrrev_b32 v68, s2, v6 :: v_dual_bitop2_b32 v6, s4, v6 bitop3:0x40
    dd 0x4a0000ff, 0x00000100    ; 04618: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0x500808ff, 0x00000400    ; 04620: v_add_nc_u64_e32 v[4:5], 0x400, v[4:5]
    dd 0x4a0202ff, 0x00000400    ; 04628: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd6520008, 0x00710544    ; 04630: v_lshl_add_u64 v[8:9], v[68:69], 2, s[28:29]
    dd 0xbf870004    ; 04638: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7c96003d    ; 0463c: v_cmp_le_u32_e32 vcc_lo, s61, v0
    dd 0xbf881f9f    ; 04640: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000007, 0x00000008    ; 04644: global_load_b32 v7, v[8:9], off
    dd 0x8c03036a    ; 04650: s_or_b32 s3, vcc_lo, s3
    dd 0xbfc00000    ; 04654: s_wait_loadcnt 0x0
    dd 0xd6460006, 0x04180507    ; 04658: v_lshl_add_u32 v6, v7, s2, v6
    dd 0xbf880f9f    ; 04660: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00000002    ; 04664: global_store_b32 v[2:3], v6, off
    dd 0xbfc50000    ; 04670: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04674: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500404ff, 0x00000400    ; 04678: v_add_nc_u64_e32 v[2:3], 0x400, v[2:3]
    dd 0x917e037e    ; 04680: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa51355    ; 04684: s_cbranch_execz 4949
    dd 0xbf882f9f    ; 04688: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d81140, 0x06000001    ; 0468c: ds_load_b32 v6, v1 offset:4416
    dd 0x8b6a017e    ; 04694: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfc60000    ; 04698: s_wait_dscnt 0x0
    dd 0x260c0c21    ; 0469c: v_min_u32_e32 v6, s33, v6
    dd 0xbfa4000d    ; 046a0: s_cbranch_vccnz 13
    dd 0xbf870091    ; 046a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552081, 0x00060087, 0x06400607    ; 046a8: v_dual_lshrrev_b32 v7, 1, v6 :: v_dual_bitop2_b32 v6, 7, v6 bitop3:0x40
    dd 0x360e0eff, 0x7ffffffc    ; 046b4: v_and_b32_e32 v7, 0x7ffffffc, v7
    dd 0xbf880f9f    ; 046bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee050016, 0x00000007, 0x00000007    ; 046c0: global_load_b32 v7, v7, s[22:23]
    dd 0xbfc00000    ; 046cc: s_wait_loadcnt 0x0
    dd 0xd6560006, 0x04190707    ; 046d0: v_lshl_or_b32 v6, v7, 3, v6
    dd 0x8b6a007e    ; 046d8: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa4ffc9    ; 046dc: s_cbranch_vccnz 65481
    dd 0xbf880f9f    ; 046e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00000004    ; 046e4: global_store_b32 v[4:5], v6, off
    dd 0xbfa0ffc4    ; 046f0: s_branch 65476
    dd 0x8b6a227e    ; 046f4: s_and_b32 vcc_lo, exec_lo, s34
    dd 0xbfa408fc    ; 046f8: s_cbranch_vccnz 2300
    dd 0x7c9c0824    ; 046fc: v_cmp_ge_u32_e32 vcc_lo, s36, v4
    dd 0xd44b0000, 0x02020823    ; 04700: v_cmp_le_u32_e64 s0, s35, v4
    dd 0xd44e0002, 0x02020a24    ; 04708: v_cmp_ge_u32_e64 s2, s36, v5
    dd 0xd44b0003, 0x02020a23    ; 04710: v_cmp_le_u32_e64 s3, s35, v5
    dd 0xd4490004, 0x02020824    ; 04718: v_cmp_lt_u32_e64 s4, s36, v4
    dd 0x8b006a00    ; 04720: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c0c24    ; 04724: v_cmp_ge_u32_e32 vcc_lo, s36, v6
    dd 0xbf88ff83    ; 04728: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x00010280    ; 0472c: v_cndmask_b32_e64 v3, 0, 1, s0
    dd 0x8b000203    ; 04734: s_and_b32 s0, s3, s2
    dd 0xd5010001, 0x00110280    ; 04738: v_cndmask_b32_e64 v1, 0, 1, s4
    dd 0xd501001c, 0x00010480    ; 04740: v_cndmask_b32_e64 v28, 0, 2, s0
    dd 0xd44b0000, 0x02020c23    ; 04748: v_cmp_le_u32_e64 s0, s35, v6
    dd 0xd5010002, 0x00090082    ; 04750: v_cndmask_b32_e64 v2, 2, 0, s2
    dd 0xd44e0002, 0x02020e24    ; 04758: v_cmp_ge_u32_e64 s2, s36, v7
    dd 0xd44b0003, 0x02020e23    ; 04760: v_cmp_le_u32_e64 s3, s35, v7
    dd 0x8b006a00    ; 04768: s_and_b32 s0, s0, vcc_lo
    dd 0x38020302    ; 0476c: v_or_b32_e32 v1, v2, v1
    dd 0x3804071c    ; 04770: v_or_b32_e32 v2, v28, v3
    dd 0xd501001c, 0x00010880    ; 04774: v_cndmask_b32_e64 v28, 0, 4, s0
    dd 0x8b000203    ; 0477c: s_and_b32 s0, s3, s2
    dd 0xd5010003, 0x01a90084    ; 04780: v_cndmask_b32_e64 v3, 4, 0, vcc_lo
    dd 0xd501001d, 0x00090088    ; 04788: v_cndmask_b32_e64 v29, 8, 0, s2
    dd 0xd501001e, 0x00011080    ; 04790: v_cndmask_b32_e64 v30, 0, 8, s0
    dd 0xbf870112    ; 04798: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x04760303    ; 0479c: v_or3_b32 v3, v3, v1, v29
    dd 0xd6580002, 0x047a051c    ; 047a4: v_or3_b32 v2, v28, v2, v30
    dd 0x8b007e13    ; 047ac: s_and_b32 s0, s19, exec_lo
    dd 0xbfa1002e    ; 047b0: s_cbranch_scc0 46
    dd 0x7c961023    ; 047b4: v_cmp_le_u32_e32 vcc_lo, s35, v8
    dd 0xd44e0000, 0x02021024    ; 047b8: v_cmp_ge_u32_e64 s0, s36, v8
    dd 0xd44e0002, 0x02021224    ; 047c0: v_cmp_ge_u32_e64 s2, s36, v9
    dd 0xd44b0003, 0x02021223    ; 047c8: v_cmp_le_u32_e64 s3, s35, v9
    dd 0xbf870003    ; 047d0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x00010090    ; 047d4: v_cndmask_b32_e64 v1, 16, 0, s0
    dd 0x8b00006a    ; 047dc: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c1424    ; 047e0: v_cmp_ge_u32_e32 vcc_lo, s36, v10
    dd 0xd501001c, 0x00012080    ; 047e4: v_cndmask_b32_e64 v28, 0, 16, s0
    dd 0xd44b0000, 0x02021423    ; 047ec: v_cmp_le_u32_e64 s0, s35, v10
    dd 0xd501001d, 0x000900a0    ; 047f4: v_cndmask_b32_e64 v29, 32, 0, s2
    dd 0x8b020203    ; 047fc: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900c0    ; 04800: v_cndmask_b32_e64 v31, 64, 0, vcc_lo
    dd 0xd501001e, 0x00094080    ; 04808: v_cndmask_b32_e64 v30, 0, 32, s2
    dd 0x8b006a00    ; 04810: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c1624    ; 04814: v_cmp_ge_u32_e32 vcc_lo, s36, v11
    dd 0xd5010020, 0x00018080    ; 04818: v_cndmask_b32_e64 v32, 0, 64, s0
    dd 0xd44b0000, 0x02021623    ; 04820: v_cmp_le_u32_e64 s0, s35, v11
    dd 0xd6580001, 0x047e3b01    ; 04828: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00000080    ; 04830: v_cndmask_b32_e64 v29, 0x80, 0, vcc_lo
    dd 0xbf8704a4    ; 0483c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04840: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04848: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00000080    ; 0484c: v_cndmask_b32_e64 v30, 0, 0x80, s0
    dd 0xbf870113    ; 04858: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 0485c: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04864: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e11    ; 0486c: s_and_b32 s0, s17, exec_lo
    dd 0xbfa2016e    ; 04870: s_cbranch_scc1 366
    dd 0x8b007e10    ; 04874: s_and_b32 s0, s16, exec_lo
    dd 0xbfa201a2    ; 04878: s_cbranch_scc1 418
    dd 0x8b007e0f    ; 0487c: s_and_b32 s0, s15, exec_lo
    dd 0xbfa201d6    ; 04880: s_cbranch_scc1 470
    dd 0x8b007e0e    ; 04884: s_and_b32 s0, s14, exec_lo
    dd 0xbfa10034    ; 04888: s_cbranch_scc0 52
    dd 0x7c963023    ; 0488c: v_cmp_le_u32_e32 vcc_lo, s35, v24
    dd 0xd44e0000, 0x02023024    ; 04890: v_cmp_ge_u32_e64 s0, s36, v24
    dd 0xd44e0002, 0x02023224    ; 04898: v_cmp_ge_u32_e64 s2, s36, v25
    dd 0xd44b0003, 0x02023223    ; 048a0: v_cmp_le_u32_e64 s3, s35, v25
    dd 0xbf870003    ; 048a8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00100000    ; 048ac: v_cndmask_b32_e64 v1, 0x100000, 0, s0
    dd 0x8b00006a    ; 048b8: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c3424    ; 048bc: v_cmp_ge_u32_e32 vcc_lo, s36, v26
    dd 0xd501001c, 0x0001fe80, 0x00100000    ; 048c0: v_cndmask_b32_e64 v28, 0, 0x100000, s0
    dd 0xd44b0000, 0x02023423    ; 048cc: v_cmp_le_u32_e64 s0, s35, v26
    dd 0xd501001d, 0x000900ff, 0x00200000    ; 048d4: v_cndmask_b32_e64 v29, 0x200000, 0, s2
    dd 0x8b020203    ; 048e0: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00400000    ; 048e4: v_cndmask_b32_e64 v31, 0x400000, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00200000    ; 048f0: v_cndmask_b32_e64 v30, 0, 0x200000, s2
    dd 0x8b006a00    ; 048fc: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c3624    ; 04900: v_cmp_ge_u32_e32 vcc_lo, s36, v27
    dd 0xd5010020, 0x0001fe80, 0x00400000    ; 04904: v_cndmask_b32_e64 v32, 0, 0x400000, s0
    dd 0xd44b0000, 0x02023623    ; 04910: v_cmp_le_u32_e64 s0, s35, v27
    dd 0xd6580001, 0x047e3b01    ; 04918: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00800000    ; 04920: v_cndmask_b32_e64 v29, 0x800000, 0, vcc_lo
    dd 0xbf8704a4    ; 0492c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04930: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04938: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00800000    ; 0493c: v_cndmask_b32_e64 v30, 0, 0x800000, s0
    dd 0xbf870113    ; 04948: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 0494c: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04954: v_or3_b32 v2, v28, v30, v2
    dd 0x30020082    ; 0495c: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbf870193    ; 04960: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd71e001c, 0x02010103    ; 04964: v_bcnt_u32_b32 v28, v3, 0
    dd 0xd71e001d, 0x02010102    ; 0496c: v_bcnt_u32_b32 v29, v2, 0
    dd 0x7c928a81    ; 04974: v_cmp_lt_u32_e32 vcc_lo, 1, v69
    dd 0xbe82007e    ; 04978: s_mov_b32 s2, exec_lo
    dd 0xbf8700a2    ; 0497c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd656001c, 0x0471211d    ; 04980: v_lshl_or_b32 v28, v29, 16, v28
    dd 0x4a3c02ff, 0x0000007c    ; 04988: v_add_nc_u32_e32 v30, 0x7c, v1
    dd 0x363a3cff, 0x0000007c    ; 04990: v_and_b32_e32 v29, 0x7c, v30
    dd 0x4a3c02ff, 0x00000078    ; 04998: v_add_nc_u32_e32 v30, 0x78, v1
    dd 0xbf881f9f    ; 049a0: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1d001c1d    ; 049a4: ds_bpermute_b32 v29, v29, v28
    dd 0x363c3cff, 0x0000007c    ; 049ac: v_and_b32_e32 v30, 0x7c, v30
    dd 0xbfc60000    ; 049b4: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 049b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501001d, 0x0005011d    ; 049bc: v_cndmask_b32_e64 v29, v29, 0, s1
    dd 0x7e020500    ; 049c4: v_readfirstlane_b32 s1, v0
    dd 0xbf870002    ; 049c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a3a391d    ; 049cc: v_add_nc_u32_e32 v29, v29, v28
    dd 0x85008501    ; 049d0: s_lshr_b32 s0, s1, 5
    dd 0xbf880f9f    ; 049d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1e    ; 049d8: ds_bpermute_b32 v30, v30, v29
    dd 0xbfc60000    ; 049e0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 049e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca603c80, 0x1e1e02ff, 0x00000070    ; 049e8: v_dual_cndmask_b32 v30, 0, v30 :: v_dual_add_nc_u32 v31, 0x70, v1
    dd 0xbf8701a1    ; 049f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363e3eff, 0x0000007c    ; 049f8: v_and_b32_e32 v31, 0x7c, v31
    dd 0x7c928a83    ; 04a00: v_cmp_lt_u32_e32 vcc_lo, 3, v69
    dd 0x4a3a3b1e    ; 04a04: v_add_nc_u32_e32 v29, v30, v29
    dd 0xbf880f9f    ; 04a08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1f    ; 04a0c: ds_bpermute_b32 v30, v31, v29
    dd 0xbfc60000    ; 04a14: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04a18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca603c80, 0x1e1e02ff, 0x00000060    ; 04a1c: v_dual_cndmask_b32 v30, 0, v30 :: v_dual_add_nc_u32 v31, 0x60, v1
    dd 0xbf8701a1    ; 04a28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363e3eff, 0x0000007c    ; 04a2c: v_and_b32_e32 v31, 0x7c, v31
    dd 0x7c928a87    ; 04a34: v_cmp_lt_u32_e32 vcc_lo, 7, v69
    dd 0x4a3a3b1e    ; 04a38: v_add_nc_u32_e32 v29, v30, v29
    dd 0xbf880f9f    ; 04a3c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1f    ; 04a40: ds_bpermute_b32 v30, v31, v29
    dd 0xbf88ff83    ; 04a48: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd634051f, 0x8bfd8101, 0x0000007c    ; 04a4c: v_bitop3_b32 v31, v1, 64, 0x7c bitop3:0x6c
    dd 0xbfc60000    ; 04a58: s_wait_dscnt 0x0
    dd 0x023c3c80    ; 04a5c: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0x7c928a8f    ; 04a60: v_cmp_lt_u32_e32 vcc_lo, 15, v69
    dd 0xbf870002    ; 04a64: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a3a3b1e    ; 04a68: v_add_nc_u32_e32 v29, v30, v29
    dd 0xbf880f9f    ; 04a6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1f    ; 04a70: ds_bpermute_b32 v30, v31, v29
    dd 0xbfc60000    ; 04a78: s_wait_dscnt 0x0
    dd 0x023c3c80    ; 04a7c: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0xbf88ff83    ; 04a80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04a84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a3a3b1e    ; 04a88: v_add_nc_u32_e32 v29, v30, v29
    dd 0x7d948a9f    ; 04a8c: v_cmpx_eq_u32_e32 31, v69
    dd 0x8d02027e    ; 04a90: s_xor_b32 s2, exec_lo, s2
    dd 0x84038200    ; 04a94: s_lshl_b32 s3, s0, 2
    dd 0xbf870009    ; 04a98: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e3c0203    ; 04a9c: v_mov_b32_e32 v30, s3
    dd 0xbf880f9f    ; 04aa0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001d1e    ; 04aa4: ds_store_b32 v30, v29
    dd 0x8c7e027e    ; 04aac: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04ab0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04ab4: s_barrier_signal -1
    dd 0x7e440280    ; 04ab8: v_mov_b32_e32 v34, 0
    dd 0xbf078000    ; 04abc: s_cmp_lg_u32 s0, 0
    dd 0x986a80c1    ; 04ac0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf01    ; 04ac4: s_cmp_gt_u32 s1, 63
    dd 0x980080c1    ; 04ac8: s_cselect_b32 s0, -1, 0
    dd 0xbf08ff01, 0x0000005f    ; 04acc: s_cmp_gt_u32 s1, 0x5f
    dd 0xbf94ffff    ; 04ad4: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 04ad8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x1e000022    ; 04adc: ds_load_b128 v[30:33], v34
    dd 0xdbfc0010, 0x3c000022    ; 04ae4: ds_load_b128 v[60:63], v34 offset:16
    dd 0xbfc60001    ; 04aec: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 04af0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x6a1e0080, 0x23001f22    ; 04af4: v_dual_cndmask_b32 v34, 0, v30, vcc_lo :: v_dual_cndmask_b32 v35, 0, v31, s0
    dd 0x986a80c1    ; 04b00: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff01, 0x0000007f    ; 04b04: s_cmp_gt_u32 s1, 0x7f
    dd 0x02804080    ; 04b0c: v_cndmask_b32_e32 v64, 0, v32, vcc_lo
    dd 0x986a80c1    ; 04b10: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a444523    ; 04b14: v_add_nc_u32_e32 v34, v35, v34
    dd 0xbf08ff01, 0x0000009f    ; 04b18: s_cmp_gt_u32 s1, 0x9f
    dd 0xca604280, 0x231e3d1f    ; 04b20: v_dual_cndmask_b32 v35, 0, v33 :: v_dual_add_nc_u32 v30, v31, v30
    dd 0x986a80c1    ; 04b28: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf8704d2    ; 04b2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x4a3e8122    ; 04b30: v_add_nc_u32_e32 v31, v34, v64
    dd 0xbf08ff01, 0x000000bf    ; 04b34: s_cmp_gt_u32 s1, 0xbf
    dd 0xbfc60000    ; 04b3c: s_wait_dscnt 0x0
    dd 0x02447880    ; 04b40: v_cndmask_b32_e32 v34, 0, v60, vcc_lo
    dd 0x986a80c1    ; 04b44: s_cselect_b32 vcc_lo, -1, 0
    dd 0xcf40911e, 0x00200080, 0x206a3d1e    ; 04b48: v_dual_add_nc_u32 v30, v30, v32 :: v_dual_cndmask_b32 v32, 0, v61, vcc_lo
    dd 0x4a3e471f    ; 04b54: v_add_nc_u32_e32 v31, v31, v35
    dd 0xbf08ff01, 0x000000df    ; 04b58: s_cmp_gt_u32 s1, 0xdf
    dd 0x986a80c1    ; 04b60: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870131    ; 04b64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf41011f, 0x0022011e, 0x1e00211f    ; 04b68: v_dual_add_nc_u32 v31, v31, v34 :: v_dual_add_nc_u32 v30, v30, v33
    dd 0x02427c80    ; 04b74: v_cndmask_b32_e32 v33, 0, v62, vcc_lo
    dd 0x8b6a227e    ; 04b78: s_and_b32 vcc_lo, exec_lo, s34
    dd 0x4a3e411f    ; 04b7c: v_add_nc_u32_e32 v31, v31, v32
    dd 0xbf870091    ; 04b80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf41011e, 0x003c011f, 0x1f00211e    ; 04b84: v_dual_add_nc_u32 v30, v30, v60 :: v_dual_add_nc_u32 v31, v31, v33
    dd 0xcf41411e, 0x003d011f, 0x1c001c1e    ; 04b90: v_dual_add_nc_u32 v30, v30, v61 :: v_dual_sub_nc_u32 v28, v31, v28
    dd 0xbf870001    ; 04b9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf41011e, 0x003e011c, 0x1c001d1e    ; 04ba0: v_dual_add_nc_u32 v30, v30, v62 :: v_dual_add_nc_u32 v28, v28, v29
    dd 0xbe8000ff, 0x0000ffff    ; 04bac: s_mov_b32 s0, 0xffff
    dd 0xbf870481    ; 04bb4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf41211e, 0x003f0000, 0x1d401c1e    ; 04bb8: v_dual_add_nc_u32 v30, v30, v63 :: v_dual_bitop2_b32 v29, s0, v28 bitop3:0x40
    dd 0xbf870001    ; 04bc4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e00051e    ; 04bc8: v_readfirstlane_b32 s0, v30
    dd 0x32383890    ; 04bcc: v_lshrrev_b32_e32 v28, 16, v28
    dd 0xbfa40084    ; 04bd0: s_cbranch_vccnz 132
    dd 0x363c0681    ; 04bd4: v_and_b32_e32 v30, 1, v3
    dd 0xbf8704a1    ; 04bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c943c81    ; 04bdc: v_cmp_eq_u32_e32 vcc_lo, 1, v30
    dd 0xbe81206a    ; 04be0: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04be4: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x1e001d1f    ; 04be8: v_dual_lshlrev_b32 v31, 2, v29 :: v_dual_add_nc_u32 v30, 1, v29
    dd 0xbf880f9f    ; 04bf4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x0000241f    ; 04bf8: ds_store_b32 v31, v36 offset:4416
    dd 0xbe813001    ; 04c00: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 04c04: s_cbranch_execz 19
    dd 0x363c0481    ; 04c08: v_and_b32_e32 v30, 1, v2
    dd 0xbe82007e    ; 04c0c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04c10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d943c81    ; 04c14: v_cmpx_eq_u32_e32 1, v30
    dd 0xbfa5000b    ; 04c18: s_cbranch_execz 11
    dd 0xbf88ff83    ; 04c1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200104, 0x1f203881    ; 04c20: v_dual_mov_b32 v31, v4 :: v_dual_add_nc_u32 v32, 1, v28
    dd 0x7e3c6f24    ; 04c28: v_not_b32_e32 v30, v36
    dd 0xbf870002    ; 04c2c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0120, 0x1c000004    ; 04c30: v_dual_lshlrev_b32 v4, 3, v28 :: v_dual_mov_b32 v28, v32
    dd 0xbf880f9f    ; 04c3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00001e04    ; 04c40: ds_store_b64 v4, v[30:31] offset:320
    dd 0x8c7e027e    ; 04c48: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04c4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e3c031d    ; 04c50: v_mov_b32_e32 v30, v29
    dd 0x8c7e017e    ; 04c54: s_or_b32 exec_lo, exec_lo, s1
    dd 0x36080682    ; 04c58: v_and_b32_e32 v4, 2, v3
    dd 0xbf8704a1    ; 04c5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 04c60: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 04c64: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04c68: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001e0081, 0x04001e1d    ; 04c6c: v_dual_lshlrev_b32 v29, 2, v30 :: v_dual_add_nc_u32 v4, 1, v30
    dd 0xbf880f9f    ; 04c78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x0000251d    ; 04c7c: ds_store_b32 v29, v37 offset:4416
    dd 0xbe813001    ; 04c84: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 04c88: s_cbranch_execz 18
    dd 0x36080482    ; 04c8c: v_and_b32_e32 v4, 2, v2
    dd 0xbe82007e    ; 04c90: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04c94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04c98: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 04c9c: s_cbranch_execz 10
    dd 0xbf88ff83    ; 04ca0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x1f001c1d    ; 04ca4: v_dual_add_nc_u32 v29, 1, v28 :: v_dual_lshlrev_b32 v31, 3, v28
    dd 0x7e086f25    ; 04cb0: v_not_b32_e32 v4, v37
    dd 0xbf870002    ; 04cb4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e38031d    ; 04cb8: v_mov_b32_e32 v28, v29
    dd 0xbf881f9f    ; 04cbc: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x0000041f    ; 04cc0: ds_store_b64 v31, v[4:5] offset:320
    dd 0x8c7e027e    ; 04cc8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04ccc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e08031e    ; 04cd0: v_mov_b32_e32 v4, v30
    dd 0x8c7e017e    ; 04cd4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a0684    ; 04cd8: v_and_b32_e32 v5, 4, v3
    dd 0xbf8704a1    ; 04cdc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 04ce0: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 04ce4: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04ce8: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 04cec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x0500041d    ; 04cf0: v_dual_lshlrev_b32 v29, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 04cfc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x0000261d    ; 04d00: ds_store_b32 v29, v38 offset:4416
    dd 0xbe813001    ; 04d08: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 04d0c: s_cbranch_execz 19
    dd 0x360a0484    ; 04d10: v_and_b32_e32 v5, 4, v2
    dd 0xbe82007e    ; 04d14: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04d18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 04d1c: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 04d20: s_cbranch_execz 12
    dd 0xbf88ff83    ; 04d24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408081, 0x001c0106, 0x1f000005    ; 04d28: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v31, v6
    dd 0x7e3c6f26    ; 04d34: v_not_b32_e32 v30, v38
    dd 0xbf870002    ; 04d38: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000006    ; 04d3c: v_dual_lshlrev_b32 v6, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 04d48: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00001e06    ; 04d4c: ds_store_b64 v6, v[30:31] offset:320
    dd 0x8c7e027e    ; 04d54: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 04d58: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 04d5c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x36080688    ; 04d60: v_and_b32_e32 v4, 8, v3
    dd 0xbe81007e    ; 04d64: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04d68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04d6c: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 04d70: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 04d74: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 04d78: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 04d84: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002704    ; 04d88: ds_store_b32 v4, v39 offset:4416
    dd 0xbe813001    ; 04d90: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 04d94: s_cbranch_execz 18
    dd 0xbf88ff83    ; 04d98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36080488    ; 04d9c: v_and_b32_e32 v4, 8, v2
    dd 0xbe82007e    ; 04da0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04da4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04da8: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 04dac: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x1d001c04    ; 04db0: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v29, 3, v28
    dd 0x7e0c6f27    ; 04dbc: v_not_b32_e32 v6, v39
    dd 0xbf870002    ; 04dc0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 04dc4: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 04dc8: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x0000061d    ; 04dcc: ds_store_b64 v29, v[6:7] offset:320
    dd 0x8c7e027e    ; 04dd4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04dd8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e3a0305    ; 04ddc: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 04de0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 04de4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e13    ; 04de8: s_and_b32 s1, s19, exec_lo
    dd 0xbfa200b2    ; 04dec: s_cbranch_scc1 178
    dd 0x8b017e11    ; 04df0: s_and_b32 s1, s17, exec_lo
    dd 0xbfa20137    ; 04df4: s_cbranch_scc1 311
    dd 0x8b017e10    ; 04df8: s_and_b32 s1, s16, exec_lo
    dd 0xbfa201c2    ; 04dfc: s_cbranch_scc1 450
    dd 0x8b017e0f    ; 04e00: s_and_b32 s1, s15, exec_lo
    dd 0xbfa2024d    ; 04e04: s_cbranch_scc1 589
    dd 0x8b017e0e    ; 04e08: s_and_b32 s1, s14, exec_lo
    dd 0xbfa202d8    ; 04e0c: s_cbranch_scc1 728
    dd 0xbfa0035a    ; 04e10: s_branch 858
    dd 0x7e020280    ; 04e14: v_mov_b32_e32 v1, 0
    dd 0xbf088204    ; 04e18: s_cmp_gt_u32 s4, 2
    dd 0x981380c1    ; 04e1c: s_cselect_b32 s19, -1, 0
    dd 0xbf0a8304    ; 04e20: s_cmp_lt_u32 s4, 3
    dd 0xbfa1eff7    ; 04e24: s_cbranch_scc0 61431
    dd 0xbfa0f00f    ; 04e28: s_branch 61455
    dd 0x7c961823    ; 04e2c: v_cmp_le_u32_e32 vcc_lo, s35, v12
    dd 0xd44e0000, 0x02021824    ; 04e30: v_cmp_ge_u32_e64 s0, s36, v12
    dd 0xd44e0002, 0x02021a24    ; 04e38: v_cmp_ge_u32_e64 s2, s36, v13
    dd 0xd44b0003, 0x02021a23    ; 04e40: v_cmp_le_u32_e64 s3, s35, v13
    dd 0xbf870003    ; 04e48: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00000100    ; 04e4c: v_cndmask_b32_e64 v1, 0x100, 0, s0
    dd 0x8b00006a    ; 04e58: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c1c24    ; 04e5c: v_cmp_ge_u32_e32 vcc_lo, s36, v14
    dd 0xd501001c, 0x0001fe80, 0x00000100    ; 04e60: v_cndmask_b32_e64 v28, 0, 0x100, s0
    dd 0xd44b0000, 0x02021c23    ; 04e6c: v_cmp_le_u32_e64 s0, s35, v14
    dd 0xd501001d, 0x000900ff, 0x00000200    ; 04e74: v_cndmask_b32_e64 v29, 0x200, 0, s2
    dd 0x8b020203    ; 04e80: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00000400    ; 04e84: v_cndmask_b32_e64 v31, 0x400, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00000200    ; 04e90: v_cndmask_b32_e64 v30, 0, 0x200, s2
    dd 0x8b006a00    ; 04e9c: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c1e24    ; 04ea0: v_cmp_ge_u32_e32 vcc_lo, s36, v15
    dd 0xd5010020, 0x0001fe80, 0x00000400    ; 04ea4: v_cndmask_b32_e64 v32, 0, 0x400, s0
    dd 0xd44b0000, 0x02021e23    ; 04eb0: v_cmp_le_u32_e64 s0, s35, v15
    dd 0xd6580001, 0x047e3b01    ; 04eb8: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00000800    ; 04ec0: v_cndmask_b32_e64 v29, 0x800, 0, vcc_lo
    dd 0xbf8704a4    ; 04ecc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04ed0: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04ed8: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00000800    ; 04edc: v_cndmask_b32_e64 v30, 0, 0x800, s0
    dd 0xbf870113    ; 04ee8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04eec: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04ef4: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e10    ; 04efc: s_and_b32 s0, s16, exec_lo
    dd 0xbfa1fe5e    ; 04f00: s_cbranch_scc0 65118
    dd 0x7c962023    ; 04f04: v_cmp_le_u32_e32 vcc_lo, s35, v16
    dd 0xd44e0000, 0x02022024    ; 04f08: v_cmp_ge_u32_e64 s0, s36, v16
    dd 0xd44e0002, 0x02022224    ; 04f10: v_cmp_ge_u32_e64 s2, s36, v17
    dd 0xd44b0003, 0x02022223    ; 04f18: v_cmp_le_u32_e64 s3, s35, v17
    dd 0xbf870003    ; 04f20: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00001000    ; 04f24: v_cndmask_b32_e64 v1, 0x1000, 0, s0
    dd 0x8b00006a    ; 04f30: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c2424    ; 04f34: v_cmp_ge_u32_e32 vcc_lo, s36, v18
    dd 0xd501001c, 0x0001fe80, 0x00001000    ; 04f38: v_cndmask_b32_e64 v28, 0, 0x1000, s0
    dd 0xd44b0000, 0x02022423    ; 04f44: v_cmp_le_u32_e64 s0, s35, v18
    dd 0xd501001d, 0x000900ff, 0x00002000    ; 04f4c: v_cndmask_b32_e64 v29, 0x2000, 0, s2
    dd 0x8b020203    ; 04f58: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00004000    ; 04f5c: v_cndmask_b32_e64 v31, 0x4000, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00002000    ; 04f68: v_cndmask_b32_e64 v30, 0, 0x2000, s2
    dd 0x8b006a00    ; 04f74: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c2624    ; 04f78: v_cmp_ge_u32_e32 vcc_lo, s36, v19
    dd 0xd5010020, 0x0001fe80, 0x00004000    ; 04f7c: v_cndmask_b32_e64 v32, 0, 0x4000, s0
    dd 0xd44b0000, 0x02022623    ; 04f88: v_cmp_le_u32_e64 s0, s35, v19
    dd 0xd6580001, 0x047e3b01    ; 04f90: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00008000    ; 04f98: v_cndmask_b32_e64 v29, 0x8000, 0, vcc_lo
    dd 0xbf8704a4    ; 04fa4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04fa8: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04fb0: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00008000    ; 04fb4: v_cndmask_b32_e64 v30, 0, 0x8000, s0
    dd 0xbf870113    ; 04fc0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04fc4: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04fcc: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e0f    ; 04fd4: s_and_b32 s0, s15, exec_lo
    dd 0xbfa1fe2a    ; 04fd8: s_cbranch_scc0 65066
    dd 0x7c962823    ; 04fdc: v_cmp_le_u32_e32 vcc_lo, s35, v20
    dd 0xd44e0000, 0x02022824    ; 04fe0: v_cmp_ge_u32_e64 s0, s36, v20
    dd 0xd44e0002, 0x02022a24    ; 04fe8: v_cmp_ge_u32_e64 s2, s36, v21
    dd 0xd44b0003, 0x02022a23    ; 04ff0: v_cmp_le_u32_e64 s3, s35, v21
    dd 0xbf870003    ; 04ff8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00010000    ; 04ffc: v_cndmask_b32_e64 v1, 0x10000, 0, s0
    dd 0x8b00006a    ; 05008: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c2c24    ; 0500c: v_cmp_ge_u32_e32 vcc_lo, s36, v22
    dd 0xd501001c, 0x0001fe80, 0x00010000    ; 05010: v_cndmask_b32_e64 v28, 0, 0x10000, s0
    dd 0xd44b0000, 0x02022c23    ; 0501c: v_cmp_le_u32_e64 s0, s35, v22
    dd 0xd501001d, 0x000900ff, 0x00020000    ; 05024: v_cndmask_b32_e64 v29, 0x20000, 0, s2
    dd 0x8b020203    ; 05030: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00040000    ; 05034: v_cndmask_b32_e64 v31, 0x40000, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00020000    ; 05040: v_cndmask_b32_e64 v30, 0, 0x20000, s2
    dd 0x8b006a00    ; 0504c: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c2e24    ; 05050: v_cmp_ge_u32_e32 vcc_lo, s36, v23
    dd 0xd5010020, 0x0001fe80, 0x00040000    ; 05054: v_cndmask_b32_e64 v32, 0, 0x40000, s0
    dd 0xd44b0000, 0x02022e23    ; 05060: v_cmp_le_u32_e64 s0, s35, v23
    dd 0xd6580001, 0x047e3b01    ; 05068: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00080000    ; 05070: v_cndmask_b32_e64 v29, 0x80000, 0, vcc_lo
    dd 0xbf8704a4    ; 0507c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 05080: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 05088: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00080000    ; 0508c: v_cndmask_b32_e64 v30, 0, 0x80000, s0
    dd 0xbf870113    ; 05098: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 0509c: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 050a4: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e0e    ; 050ac: s_and_b32 s0, s14, exec_lo
    dd 0xbfa2fdf6    ; 050b0: s_cbranch_scc1 65014
    dd 0xbfa0fe29    ; 050b4: s_branch 65065
    dd 0xbf88ff83    ; 050b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36080690    ; 050bc: v_and_b32_e32 v4, 16, v3
    dd 0xbe81007e    ; 050c0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 050c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 050c8: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 050cc: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 050d0: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 050dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002804    ; 050e0: ds_store_b32 v4, v40 offset:4416
    dd 0xbe813001    ; 050e8: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 050ec: s_cbranch_execz 18
    dd 0xbf88ff83    ; 050f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36080490    ; 050f4: v_and_b32_e32 v4, 16, v2
    dd 0xbe82007e    ; 050f8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 050fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05100: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05104: s_cbranch_execz 9
    dd 0xca200108, 0x05063881    ; 05108: v_dual_mov_b32 v5, v8 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f28    ; 05110: v_not_b32_e32 v4, v40
    dd 0xbf870002    ; 05114: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 05118: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 05120: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 05124: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 0512c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05130: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 05134: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 05138: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 0513c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806a0    ; 05140: v_and_b32_e32 v4, 32, v3
    dd 0xbf8704a1    ; 05144: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 05148: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 0514c: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05150: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 05154: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 05160: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002906    ; 05164: ds_store_b32 v6, v41 offset:4416
    dd 0xbe813001    ; 0516c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50011    ; 05170: s_cbranch_execz 17
    dd 0x360804a0    ; 05174: v_and_b32_e32 v4, 32, v2
    dd 0xbe82007e    ; 05178: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0517c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05180: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 05184: s_cbranch_execz 10
    dd 0xbf88ff83    ; 05188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 0518c: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e106f29    ; 05198: v_not_b32_e32 v8, v41
    dd 0xbf870002    ; 0519c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 051a0: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 051a4: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000806    ; 051a8: ds_store_b64 v6, v[8:9] offset:320
    dd 0x8c7e027e    ; 051b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 051b4: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 051b8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06c0    ; 051bc: v_and_b32_e32 v5, 64, v3
    dd 0xbf8704a1    ; 051c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 051c4: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 051c8: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 051cc: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 051d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 051d4: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 051e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002a06    ; 051e4: ds_store_b32 v6, v42 offset:4416
    dd 0xbe813001    ; 051ec: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 051f0: s_cbranch_execz 19
    dd 0x360a04c0    ; 051f4: v_and_b32_e32 v5, 64, v2
    dd 0xbe82007e    ; 051f8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 051fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 05200: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 05204: s_cbranch_execz 12
    dd 0xcf408081, 0x001c010a, 0x07000005    ; 05208: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v10
    dd 0xbf88ff83    ; 05214: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f2a    ; 05218: v_not_b32_e32 v6, v42
    dd 0xbf870002    ; 0521c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 05220: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 0522c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 05230: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 05238: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 0523c: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 05240: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00000080    ; 05244: v_and_b32_e32 v4, 0x80, v3
    dd 0xbe81007e    ; 0524c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05250: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05254: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05258: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 0525c: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 05268: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002b04    ; 0526c: ds_store_b32 v4, v43 offset:4416
    dd 0xbe813001    ; 05274: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05278: s_cbranch_execz 18
    dd 0xbf88ff83    ; 0527c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00000080    ; 05280: v_and_b32_e32 v4, 0x80, v2
    dd 0xbe82007e    ; 05288: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0528c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05290: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05294: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05298: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e146f2b    ; 052a4: v_not_b32_e32 v10, v43
    dd 0xbf870002    ; 052a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 052ac: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 052b0: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000a06    ; 052b4: ds_store_b64 v6, v[10:11] offset:320
    dd 0x8c7e027e    ; 052bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 052c0: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 052c4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 052c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e11    ; 052cc: s_and_b32 s1, s17, exec_lo
    dd 0xbfa1fec9    ; 052d0: s_cbranch_scc0 65225
    dd 0xbf88ff83    ; 052d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00000100    ; 052d8: v_and_b32_e32 v4, 0x100, v3
    dd 0xbe81007e    ; 052e0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 052e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 052e8: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 052ec: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 052f0: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 052fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002c04    ; 05300: ds_store_b32 v4, v44 offset:4416
    dd 0xbe813001    ; 05308: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 0530c: s_cbranch_execz 19
    dd 0xbf88ff83    ; 05310: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00000100    ; 05314: v_and_b32_e32 v4, 0x100, v2
    dd 0xbe82007e    ; 0531c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05320: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05324: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05328: s_cbranch_execz 9
    dd 0xca20010c, 0x05063881    ; 0532c: v_dual_mov_b32 v5, v12 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f2c    ; 05334: v_not_b32_e32 v4, v44
    dd 0xbf870002    ; 05338: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 0533c: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 05344: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 05348: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 05350: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05354: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 05358: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 0535c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 05360: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00000200    ; 05364: v_and_b32_e32 v4, 0x200, v3
    dd 0xbf8704a1    ; 0536c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 05370: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 05374: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05378: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 0537c: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 05388: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002d06    ; 0538c: ds_store_b32 v6, v45 offset:4416
    dd 0xbe813001    ; 05394: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05398: s_cbranch_execz 18
    dd 0x360804ff, 0x00000200    ; 0539c: v_and_b32_e32 v4, 0x200, v2
    dd 0xbe82007e    ; 053a4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 053a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 053ac: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 053b0: s_cbranch_execz 10
    dd 0xbf88ff83    ; 053b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 053b8: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e186f2d    ; 053c4: v_not_b32_e32 v12, v45
    dd 0xbf870002    ; 053c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 053cc: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 053d0: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000c06    ; 053d4: ds_store_b64 v6, v[12:13] offset:320
    dd 0x8c7e027e    ; 053dc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 053e0: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 053e4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00000400    ; 053e8: v_and_b32_e32 v5, 0x400, v3
    dd 0xbf8704a1    ; 053f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 053f4: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 053f8: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 053fc: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 05400: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 05404: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 05410: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002e06    ; 05414: ds_store_b32 v6, v46 offset:4416
    dd 0xbe813001    ; 0541c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 05420: s_cbranch_execz 20
    dd 0x360a04ff, 0x00000400    ; 05424: v_and_b32_e32 v5, 0x400, v2
    dd 0xbe82007e    ; 0542c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05430: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 05434: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 05438: s_cbranch_execz 12
    dd 0xcf408081, 0x001c010e, 0x07000005    ; 0543c: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v14
    dd 0xbf88ff83    ; 05448: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f2e    ; 0544c: v_not_b32_e32 v6, v46
    dd 0xbf870002    ; 05450: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 05454: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 05460: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 05464: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 0546c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 05470: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 05474: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00000800    ; 05478: v_and_b32_e32 v4, 0x800, v3
    dd 0xbe81007e    ; 05480: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05484: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05488: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 0548c: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 05490: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 0549c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002f04    ; 054a0: ds_store_b32 v4, v47 offset:4416
    dd 0xbe813001    ; 054a8: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 054ac: s_cbranch_execz 18
    dd 0xbf88ff83    ; 054b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00000800    ; 054b4: v_and_b32_e32 v4, 0x800, v2
    dd 0xbe82007e    ; 054bc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 054c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 054c4: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 054c8: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 054cc: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e1c6f2f    ; 054d8: v_not_b32_e32 v14, v47
    dd 0xbf870002    ; 054dc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 054e0: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 054e4: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000e06    ; 054e8: ds_store_b64 v6, v[14:15] offset:320
    dd 0x8c7e027e    ; 054f0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 054f4: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 054f8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 054fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e10    ; 05500: s_and_b32 s1, s16, exec_lo
    dd 0xbfa1fe3e    ; 05504: s_cbranch_scc0 65086
    dd 0xbf88ff83    ; 05508: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00001000    ; 0550c: v_and_b32_e32 v4, 0x1000, v3
    dd 0xbe81007e    ; 05514: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05518: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 0551c: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05520: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 05524: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 05530: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003004    ; 05534: ds_store_b32 v4, v48 offset:4416
    dd 0xbe813001    ; 0553c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 05540: s_cbranch_execz 19
    dd 0xbf88ff83    ; 05544: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00001000    ; 05548: v_and_b32_e32 v4, 0x1000, v2
    dd 0xbe82007e    ; 05550: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05554: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05558: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 0555c: s_cbranch_execz 9
    dd 0xca200110, 0x05063881    ; 05560: v_dual_mov_b32 v5, v16 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f30    ; 05568: v_not_b32_e32 v4, v48
    dd 0xbf870002    ; 0556c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 05570: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 05578: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 0557c: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 05584: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05588: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 0558c: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 05590: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 05594: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00002000    ; 05598: v_and_b32_e32 v4, 0x2000, v3
    dd 0xbf8704a1    ; 055a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 055a4: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 055a8: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 055ac: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 055b0: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 055bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003106    ; 055c0: ds_store_b32 v6, v49 offset:4416
    dd 0xbe813001    ; 055c8: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 055cc: s_cbranch_execz 18
    dd 0x360804ff, 0x00002000    ; 055d0: v_and_b32_e32 v4, 0x2000, v2
    dd 0xbe82007e    ; 055d8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 055dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 055e0: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 055e4: s_cbranch_execz 10
    dd 0xbf88ff83    ; 055e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 055ec: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e206f31    ; 055f8: v_not_b32_e32 v16, v49
    dd 0xbf870002    ; 055fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05600: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05604: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001006    ; 05608: ds_store_b64 v6, v[16:17] offset:320
    dd 0x8c7e027e    ; 05610: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 05614: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 05618: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00004000    ; 0561c: v_and_b32_e32 v5, 0x4000, v3
    dd 0xbf8704a1    ; 05624: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 05628: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 0562c: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05630: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 05634: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 05638: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 05644: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003206    ; 05648: ds_store_b32 v6, v50 offset:4416
    dd 0xbe813001    ; 05650: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 05654: s_cbranch_execz 20
    dd 0x360a04ff, 0x00004000    ; 05658: v_and_b32_e32 v5, 0x4000, v2
    dd 0xbe82007e    ; 05660: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05664: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 05668: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 0566c: s_cbranch_execz 12
    dd 0xcf408081, 0x001c0112, 0x07000005    ; 05670: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v18
    dd 0xbf88ff83    ; 0567c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f32    ; 05680: v_not_b32_e32 v6, v50
    dd 0xbf870002    ; 05684: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 05688: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 05694: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 05698: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 056a0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 056a4: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 056a8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00008000    ; 056ac: v_and_b32_e32 v4, 0x8000, v3
    dd 0xbe81007e    ; 056b4: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 056b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 056bc: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 056c0: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 056c4: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 056d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003304    ; 056d4: ds_store_b32 v4, v51 offset:4416
    dd 0xbe813001    ; 056dc: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 056e0: s_cbranch_execz 18
    dd 0xbf88ff83    ; 056e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00008000    ; 056e8: v_and_b32_e32 v4, 0x8000, v2
    dd 0xbe82007e    ; 056f0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 056f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 056f8: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 056fc: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05700: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e246f33    ; 0570c: v_not_b32_e32 v18, v51
    dd 0xbf870002    ; 05710: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05714: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05718: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001206    ; 0571c: ds_store_b64 v6, v[18:19] offset:320
    dd 0x8c7e027e    ; 05724: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 05728: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 0572c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 05730: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e0f    ; 05734: s_and_b32 s1, s15, exec_lo
    dd 0xbfa1fdb3    ; 05738: s_cbranch_scc0 64947
    dd 0xbf88ff83    ; 0573c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00010000    ; 05740: v_and_b32_e32 v4, 0x10000, v3
    dd 0xbe81007e    ; 05748: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0574c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05750: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05754: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 05758: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 05764: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003404    ; 05768: ds_store_b32 v4, v52 offset:4416
    dd 0xbe813001    ; 05770: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 05774: s_cbranch_execz 19
    dd 0xbf88ff83    ; 05778: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00010000    ; 0577c: v_and_b32_e32 v4, 0x10000, v2
    dd 0xbe82007e    ; 05784: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05788: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 0578c: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05790: s_cbranch_execz 9
    dd 0xca200114, 0x05063881    ; 05794: v_dual_mov_b32 v5, v20 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f34    ; 0579c: v_not_b32_e32 v4, v52
    dd 0xbf870002    ; 057a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 057a4: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 057ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 057b0: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 057b8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 057bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 057c0: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 057c4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 057c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00020000    ; 057cc: v_and_b32_e32 v4, 0x20000, v3
    dd 0xbf8704a1    ; 057d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 057d8: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 057dc: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 057e0: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 057e4: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 057f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003506    ; 057f4: ds_store_b32 v6, v53 offset:4416
    dd 0xbe813001    ; 057fc: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05800: s_cbranch_execz 18
    dd 0x360804ff, 0x00020000    ; 05804: v_and_b32_e32 v4, 0x20000, v2
    dd 0xbe82007e    ; 0580c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05810: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05814: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 05818: s_cbranch_execz 10
    dd 0xbf88ff83    ; 0581c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05820: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e286f35    ; 0582c: v_not_b32_e32 v20, v53
    dd 0xbf870002    ; 05830: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05834: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05838: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001406    ; 0583c: ds_store_b64 v6, v[20:21] offset:320
    dd 0x8c7e027e    ; 05844: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 05848: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 0584c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00040000    ; 05850: v_and_b32_e32 v5, 0x40000, v3
    dd 0xbf8704a1    ; 05858: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 0585c: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 05860: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05864: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 05868: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 0586c: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 05878: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003606    ; 0587c: ds_store_b32 v6, v54 offset:4416
    dd 0xbe813001    ; 05884: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 05888: s_cbranch_execz 20
    dd 0x360a04ff, 0x00040000    ; 0588c: v_and_b32_e32 v5, 0x40000, v2
    dd 0xbe82007e    ; 05894: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05898: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 0589c: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 058a0: s_cbranch_execz 12
    dd 0xcf408081, 0x001c0116, 0x07000005    ; 058a4: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v22
    dd 0xbf88ff83    ; 058b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f36    ; 058b4: v_not_b32_e32 v6, v54
    dd 0xbf870002    ; 058b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 058bc: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 058c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 058cc: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 058d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 058d8: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 058dc: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00080000    ; 058e0: v_and_b32_e32 v4, 0x80000, v3
    dd 0xbe81007e    ; 058e8: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 058ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 058f0: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 058f4: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 058f8: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 05904: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003704    ; 05908: ds_store_b32 v4, v55 offset:4416
    dd 0xbe813001    ; 05910: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05914: s_cbranch_execz 18
    dd 0xbf88ff83    ; 05918: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00080000    ; 0591c: v_and_b32_e32 v4, 0x80000, v2
    dd 0xbe82007e    ; 05924: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05928: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 0592c: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05930: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05934: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e2c6f37    ; 05940: v_not_b32_e32 v22, v55
    dd 0xbf870002    ; 05944: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05948: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 0594c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001606    ; 05950: ds_store_b64 v6, v[22:23] offset:320
    dd 0x8c7e027e    ; 05958: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 0595c: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 05960: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 05964: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e0e    ; 05968: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10083    ; 0596c: s_cbranch_scc0 131
    dd 0xbf88ff83    ; 05970: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00100000    ; 05974: v_and_b32_e32 v4, 0x100000, v3
    dd 0xbe81007e    ; 0597c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05980: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05984: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05988: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 0598c: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 05998: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003804    ; 0599c: ds_store_b32 v4, v56 offset:4416
    dd 0xbe813001    ; 059a4: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 059a8: s_cbranch_execz 19
    dd 0xbf88ff83    ; 059ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00100000    ; 059b0: v_and_b32_e32 v4, 0x100000, v2
    dd 0xbe82007e    ; 059b8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 059bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 059c0: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 059c4: s_cbranch_execz 9
    dd 0xca200118, 0x05063881    ; 059c8: v_dual_mov_b32 v5, v24 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f38    ; 059d0: v_not_b32_e32 v4, v56
    dd 0xbf870002    ; 059d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 059d8: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 059e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 059e4: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 059ec: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 059f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 059f4: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 059f8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 059fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00200000    ; 05a00: v_and_b32_e32 v4, 0x200000, v3
    dd 0xbf8704a1    ; 05a08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 05a0c: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 05a10: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05a14: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 05a18: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 05a24: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003906    ; 05a28: ds_store_b32 v6, v57 offset:4416
    dd 0xbe813001    ; 05a30: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05a34: s_cbranch_execz 18
    dd 0x360804ff, 0x00200000    ; 05a38: v_and_b32_e32 v4, 0x200000, v2
    dd 0xbe82007e    ; 05a40: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05a44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05a48: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 05a4c: s_cbranch_execz 10
    dd 0xbf88ff83    ; 05a50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05a54: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e306f39    ; 05a60: v_not_b32_e32 v24, v57
    dd 0xbf870002    ; 05a64: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05a68: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05a6c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001806    ; 05a70: ds_store_b64 v6, v[24:25] offset:320
    dd 0x8c7e027e    ; 05a78: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 05a7c: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 05a80: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00400000    ; 05a84: v_and_b32_e32 v5, 0x400000, v3
    dd 0xbf8704a1    ; 05a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 05a90: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 05a94: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05a98: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 05a9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 05aa0: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 05aac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003a06    ; 05ab0: ds_store_b32 v6, v58 offset:4416
    dd 0xbe813001    ; 05ab8: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 05abc: s_cbranch_execz 20
    dd 0x360a04ff, 0x00400000    ; 05ac0: v_and_b32_e32 v5, 0x400000, v2
    dd 0xbe82007e    ; 05ac8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05acc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 05ad0: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 05ad4: s_cbranch_execz 12
    dd 0xcf408081, 0x001c011a, 0x07000005    ; 05ad8: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v26
    dd 0xbf88ff83    ; 05ae4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f3a    ; 05ae8: v_not_b32_e32 v6, v58
    dd 0xbf870002    ; 05aec: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 05af0: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 05afc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 05b00: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 05b08: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 05b0c: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 05b10: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360606ff, 0x00800000    ; 05b14: v_and_b32_e32 v3, 0x800000, v3
    dd 0xbe81007e    ; 05b1c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05b20: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0680    ; 05b24: v_cmpx_ne_u32_e32 0, v3
    dd 0x8d01017e    ; 05b28: s_xor_b32 s1, exec_lo, s1
    dd 0x30040a82    ; 05b2c: v_lshlrev_b32_e32 v2, 2, v5
    dd 0xbf880f9f    ; 05b30: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003b02    ; 05b34: ds_store_b32 v2, v59 offset:4416
    dd 0xbe813001    ; 05b3c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa5000c    ; 05b40: s_cbranch_execz 12
    dd 0xbf88ff83    ; 05b44: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360404ff, 0x00800000    ; 05b48: v_and_b32_e32 v2, 0x800000, v2
    dd 0xbe82007e    ; 05b50: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05b54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 05b58: v_cmpx_ne_u32_e32 0, v2
    dd 0x7e346f3b    ; 05b5c: v_not_b32_e32 v26, v59
    dd 0x30043883    ; 05b60: v_lshlrev_b32_e32 v2, 3, v28
    dd 0xbf880f9f    ; 05b64: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00001a02    ; 05b68: ds_store_b64 v2, v[26:27] offset:320
    dd 0x8c7e027e    ; 05b70: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05b74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e017e    ; 05b78: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05b7c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05b80: s_barrier_signal -1
    dd 0x8b0cff00, 0x0000ffff    ; 05b84: s_and_b32 s12, s0, 0xffff
    dd 0xbf060b08    ; 05b8c: s_cmp_eq_u32 s8, s11
    dd 0xbf94ffff    ; 05b90: s_barrier_wait 0xffff
    dd 0xbfa1001f    ; 05b94: s_cbranch_scc0 31
    dd 0xbe80007e    ; 05b98: s_mov_b32 s0, exec_lo
    dd 0x7d98000b    ; 05b9c: v_cmpx_gt_u32_e32 s11, v0
    dd 0xbfa509af    ; 05ba0: s_cbranch_execz 2479
    dd 0xd6460001, 0x0405040c    ; 05ba4: v_lshl_add_u32 v1, s12, 2, v1
    dd 0xbf88ff83    ; 05bac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220100, 0x03020083    ; 05bb0: v_dual_mov_b32 v3, v0 :: v_dual_lshlrev_b32 v2, 3, v0
    dd 0xbe810080    ; 05bb8: s_mov_b32 s1, 0
    dd 0xbf880f9f    ; 05bbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80140, 0x04000002    ; 05bc0: ds_load_b32 v4, v2 offset:320
    dd 0x4a0606ff, 0x00000100    ; 05bc8: v_add_nc_u32_e32 v3, 0x100, v3
    dd 0xbf88ff83    ; 05bd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0404ff, 0x00000800    ; 05bd4: v_add_nc_u32_e32 v2, 0x800, v2
    dd 0xbf870002    ; 05bdc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7c96060b    ; 05be0: v_cmp_le_u32_e32 vcc_lo, s11, v3
    dd 0x8c01016a    ; 05be4: s_or_b32 s1, vcc_lo, s1
    dd 0xbfc60000    ; 05be8: s_wait_dscnt 0x0
    dd 0x7e086f04    ; 05bec: v_not_b32_e32 v4, v4
    dd 0xbf880f9f    ; 05bf0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000401    ; 05bf4: ds_store_b32 v1, v4 offset:4416
    dd 0xbf88ff83    ; 05bfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0202ff, 0x00000400    ; 05c00: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0x917e017e    ; 05c08: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffeb    ; 05c0c: s_cbranch_execnz 65515
    dd 0xbfa00993    ; 05c10: s_branch 2451
    dd 0xbf08c008    ; 05c14: s_cmp_gt_u32 s8, 64
    dd 0xbfa203ba    ; 05c18: s_cbranch_scc1 954
    dd 0x7c988a08    ; 05c1c: v_cmp_gt_u32_e32 vcc_lo, s8, v69
    dd 0xbf0aa00d    ; 05c20: s_cmp_lt_u32 s13, 32
    dd 0xbf88ff83    ; 05c24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a80    ; 05c28: v_mov_b64_e32 v[2:3], 0
    dd 0x7e083a80    ; 05c2c: v_mov_b64_e32 v[4:5], 0
    dd 0x980a80c1    ; 05c30: s_cselect_b32 s10, -1, 0
    dd 0xbf870499    ; 05c34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b016a0a    ; 05c38: s_and_b32 s1, s10, vcc_lo
    dd 0xbe802001    ; 05c3c: s_and_saveexec_b32 s0, s1
    dd 0x30028a83    ; 05c40: v_lshlrev_b32_e32 v1, 3, v69
    dd 0xbf880f9f    ; 05c44: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x04000001    ; 05c48: ds_load_b64 v[4:5], v1 offset:320
    dd 0x8c7e007e    ; 05c50: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 05c54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e0a    ; 05c58: s_and_b32 s0, s10, exec_lo
    dd 0xbfa1000b    ; 05c5c: s_cbranch_scc0 11
    dd 0x7e043a80    ; 05c60: v_mov_b64_e32 v[2:3], 0
    dd 0xbf88ff83    ; 05c64: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38028aa0    ; 05c68: v_or_b32_e32 v1, 32, v69
    dd 0xbe80007e    ; 05c6c: s_mov_b32 s0, exec_lo
    dd 0xbf870001    ; 05c70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d980208    ; 05c74: v_cmpx_gt_u32_e32 s8, v1
    dd 0x30028a83    ; 05c78: v_lshlrev_b32_e32 v1, 3, v69
    dd 0xbf880f9f    ; 05c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80240, 0x02000001    ; 05c80: ds_load_b64 v[2:3], v1 offset:576
    dd 0x8c7e007e    ; 05c88: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 05c8c: s_wait_dscnt 0x0
    dd 0xbf880f9f    ; 05c90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600044b    ; 05c94: ds_bpermute_b32 v6, v75, v4
    dd 0xdacc0000, 0x0700054b    ; 05c9c: ds_bpermute_b32 v7, v75, v5
    dd 0xdacc0000, 0x0800024b    ; 05ca4: ds_bpermute_b32 v8, v75, v2
    dd 0xdacc0000, 0x0900034b    ; 05cac: ds_bpermute_b32 v9, v75, v3
    dd 0xbfc60002    ; 05cb4: s_wait_dscnt 0x2
    dd 0xd4590000, 0x02020d04    ; 05cb8: v_cmp_lt_u64_e64 s0, v[4:5], v[6:7]
    dd 0xd45c0002, 0x02020d04    ; 05cc0: v_cmp_gt_u64_e64 s2, v[4:5], v[6:7]
    dd 0xbfc60000    ; 05cc8: s_wait_dscnt 0x0
    dd 0xd4590003, 0x02021102    ; 05ccc: v_cmp_lt_u64_e64 s3, v[2:3], v[8:9]
    dd 0x36140082    ; 05cd4: v_and_b32_e32 v10, 2, v0
    dd 0xbf88ff93    ; 05cd8: s_wait_alu depctr_vm_vsrc(4)
    dd 0x36020081    ; 05cdc: v_and_b32_e32 v1, 1, v0
    dd 0xd45c0004, 0x02021102    ; 05ce0: v_cmp_gt_u64_e64 s4, v[2:3], v[8:9]
    dd 0xbf88ff8f    ; 05ce8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf249106, 0x00040106, 0x0402040b    ; 05cec: v_dual_cndmask_b32 v11, v6, v4, s0 :: v_dual_cndmask_b32 v4, v6, v4, s2
    dd 0xd5010006, 0x000e0508    ; 05cf8: v_cndmask_b32_e64 v6, v8, v2, s3
    dd 0x7c9a1480    ; 05d00: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xd501000c, 0x00020b07    ; 05d04: v_cndmask_b32_e64 v12, v7, v5, s0
    dd 0xd44a0001, 0x02020280    ; 05d0c: v_cmp_eq_u32_e64 s1, 0, v1
    dd 0xbf88ff8b    ; 05d14: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x02050108, 0x07040205    ; 05d18: v_dual_cndmask_b32 v5, v7, v5, s2 :: v_dual_cndmask_b32 v7, v8, v2, s4
    dd 0xcf249109, 0x03030109, 0x09040308    ; 05d24: v_dual_cndmask_b32 v8, v9, v3, s3 :: v_dual_cndmask_b32 v9, v9, v3, s4
    dd 0x8d00016a    ; 05d30: s_xor_b32 s0, vcc_lo, s1
    dd 0xd44a0003, 0x02021480    ; 05d34: v_cmp_eq_u32_e64 s3, 0, v10
    dd 0xbf88ff83    ; 05d3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249105, 0x000c0104, 0x02000b03    ; 05d40: v_dual_cndmask_b32 v3, v5, v12, s0 :: v_dual_cndmask_b32 v2, v4, v11, s0
    dd 0xcf249109, 0x00080107, 0x04000605    ; 05d4c: v_dual_cndmask_b32 v5, v9, v8, s0 :: v_dual_cndmask_b32 v4, v7, v6, s0
    dd 0xbf880f9f    ; 05d58: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 05d5c: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 05d64: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 05d6c: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 05d74: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 05d7c: s_wait_dscnt 0x2
    dd 0xd4590002, 0x02020d02    ; 05d80: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0x36160084    ; 05d88: v_and_b32_e32 v11, 4, v0
    dd 0xd45c0004, 0x02020d02    ; 05d8c: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05d94: s_wait_dscnt 0x0
    dd 0xd4590005, 0x02021104    ; 05d98: v_cmp_lt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xd45c0006, 0x02021104    ; 05da0: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd501000a, 0x000a0506    ; 05da8: v_cndmask_b32_e64 v10, v6, v2, s2
    dd 0xd44d0000, 0x02021680    ; 05db0: v_cmp_ne_u32_e64 s0, 0, v11
    dd 0xbf88ff8b    ; 05db8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870154    ; 05dbc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x04020108, 0x06050402    ; 05dc0: v_dual_cndmask_b32 v2, v6, v2, s4 :: v_dual_cndmask_b32 v6, v8, v4, s5
    dd 0xcf249107, 0x02030107, 0x0304030c    ; 05dcc: v_dual_cndmask_b32 v12, v7, v3, s2 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0x8d020300    ; 05dd8: s_xor_b32 s2, s0, s3
    dd 0xbf88ff83    ; 05ddc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x06040109, 0x07050504    ; 05de0: v_dual_cndmask_b32 v4, v8, v4, s6 :: v_dual_cndmask_b32 v7, v9, v5, s5
    dd 0xcf249109, 0x06050103, 0x03020c05    ; 05dec: v_dual_cndmask_b32 v5, v9, v5, s6 :: v_dual_cndmask_b32 v3, v3, v12, s2
    dd 0xbf870001    ; 05df8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249102, 0x020a0105, 0x05020702    ; 05dfc: v_dual_cndmask_b32 v2, v2, v10, s2 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xbf880f9f    ; 05e08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 05e0c: ds_bpermute_b32 v7, v75, v3
    dd 0xd5010004, 0x000a0d04    ; 05e14: v_cndmask_b32_e64 v4, v4, v6, s2
    dd 0xbf880f9f    ; 05e1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 05e20: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 05e28: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60001    ; 05e30: s_wait_dscnt 0x1
    dd 0xd4590002, 0x02020d02    ; 05e34: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 05e3c: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbf870002    ; 05e44: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd501000c, 0x000a0707    ; 05e48: v_cndmask_b32_e64 v12, v7, v3, s2
    dd 0xdacc0000, 0x0800044b    ; 05e50: ds_bpermute_b32 v8, v75, v4
    dd 0xbf88ff8b    ; 05e58: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249106, 0x02020106, 0x0204020a    ; 05e5c: v_dual_cndmask_b32 v10, v6, v2, s2 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0x8d020100    ; 05e68: s_xor_b32 s2, s0, s1
    dd 0xd5010003, 0x00120707    ; 05e6c: v_cndmask_b32_e64 v3, v7, v3, s4
    dd 0xd44a0004, 0x02021680    ; 05e74: v_cmp_eq_u32_e64 s4, 0, v11
    dd 0xbf8700d2    ; 05e7c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a1903    ; 05e80: v_cndmask_b32_e64 v3, v3, v12, s2
    dd 0xbfc60000    ; 05e88: s_wait_dscnt 0x0
    dd 0xd4590005, 0x02021104    ; 05e8c: v_cmp_lt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xd45c0006, 0x02021104    ; 05e94: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xbf88ff83    ; 05e9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x05040108, 0x04060406    ; 05ea0: v_dual_cndmask_b32 v6, v8, v4, s5 :: v_dual_cndmask_b32 v4, v8, v4, s6
    dd 0xcf249109, 0x05050109, 0x05060507    ; 05eac: v_dual_cndmask_b32 v7, v9, v5, s5 :: v_dual_cndmask_b32 v5, v9, v5, s6
    dd 0xcf252102, 0x020a0088, 0x0a400002    ; 05eb8: v_dual_cndmask_b32 v2, v2, v10, s2 :: v_dual_bitop2_b32 v10, 8, v0 bitop3:0x40
    dd 0xbf870002    ; 05ec4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x02060105, 0x05020704    ; 05ec8: v_dual_cndmask_b32 v4, v4, v6, s2 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xbf880f9f    ; 05ed4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000249    ; 05ed8: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x07000349    ; 05ee0: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x08000449    ; 05ee8: ds_bpermute_b32 v8, v73, v4
    dd 0xd44d0002, 0x02021480    ; 05ef0: v_cmp_ne_u32_e64 s2, 0, v10
    dd 0xdacc0000, 0x09000549    ; 05ef8: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 05f00: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 05f04: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 05f0c: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05f14: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 05f18: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 05f20: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 05f28: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 05f2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020a    ; 05f30: v_dual_cndmask_b32 v10, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030108, 0x0607040b    ; 05f3c: v_dual_cndmask_b32 v11, v7, v3, s5 :: v_dual_cndmask_b32 v6, v8, v4, s7
    dd 0xbf88ff87    ; 05f48: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 05f4c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 05f50: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 05f5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 05f60: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050402    ; 05f6c: s_xor_b32 s5, s2, s4
    dd 0xbf870482    ; 05f70: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050b0102, 0x02050a03    ; 05f74: v_dual_cndmask_b32 v3, v3, v11, s5 :: v_dual_cndmask_b32 v2, v2, v10, s5
    dd 0xbf870002    ; 05f80: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 05f84: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xbf880f9f    ; 05f90: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 05f94: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 05f9c: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 05fa4: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 05fac: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 05fb4: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 05fb8: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 05fc0: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05fc8: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 05fcc: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 05fd4: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 05fdc: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 05fe0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020a    ; 05fe4: v_dual_cndmask_b32 v10, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249108, 0x07040107, 0x0b050306    ; 05ff0: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v11, v7, v3, s5
    dd 0xbf88ff83    ; 05ffc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 06000: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 06004: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249109, 0x07050109, 0x05080507    ; 06010: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050302    ; 0601c: s_xor_b32 s5, s2, s3
    dd 0xbf870482    ; 06020: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050b0102, 0x02050a03    ; 06024: v_dual_cndmask_b32 v3, v3, v11, s5 :: v_dual_cndmask_b32 v2, v2, v10, s5
    dd 0xbf870002    ; 06030: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 06034: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xbf880f9f    ; 06040: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06044: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 0604c: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 06054: ds_bpermute_b32 v9, v75, v5
    dd 0xdacc0000, 0x0800044b    ; 0605c: ds_bpermute_b32 v8, v75, v4
    dd 0xbfc60002    ; 06064: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 06068: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 06070: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06078: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 0607c: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 06084: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0608c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06090: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020a    ; 06094: v_dual_cndmask_b32 v10, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249108, 0x07040107, 0x0b050306    ; 060a0: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v11, v7, v3, s5
    dd 0xbf88ff83    ; 060ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 060b0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 060b4: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249109, 0x07050109, 0x05080507    ; 060c0: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050102    ; 060cc: s_xor_b32 s5, s2, s1
    dd 0xbf870482    ; 060d0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050b0102, 0x02050a03    ; 060d4: v_dual_cndmask_b32 v3, v3, v11, s5 :: v_dual_cndmask_b32 v2, v2, v10, s5
    dd 0xbf870002    ; 060e0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 060e4: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xd4490005, 0x02028a8f    ; 060f0: v_cmp_lt_u32_e64 s5, 15, v69
    dd 0xbf880f9f    ; 060f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 060fc: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 06104: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 0610c: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 06114: ds_bpermute_b32 v8, v72, v4
    dd 0x8d040405    ; 0611c: s_xor_b32 s4, s5, s4
    dd 0x8d030305    ; 06120: s_xor_b32 s3, s5, s3
    dd 0xbfc60002    ; 06124: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 06128: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06130: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06138: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 0613c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06144: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0614c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06150: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020a    ; 06154: v_dual_cndmask_b32 v10, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0b060306    ; 06160: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v11, v7, v3, s6
    dd 0xbf88ff83    ; 0616c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 06170: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06174: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06180: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d060502    ; 0618c: s_xor_b32 s6, s2, s5
    dd 0xbf870482    ; 06190: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf24910b, 0x0603010a, 0x02060203    ; 06194: v_dual_cndmask_b32 v3, v11, v3, s6 :: v_dual_cndmask_b32 v2, v10, v2, s6
    dd 0xbf870002    ; 061a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x06050106, 0x04060405    ; 061a4: v_dual_cndmask_b32 v5, v7, v5, s6 :: v_dual_cndmask_b32 v4, v6, v4, s6
    dd 0xbf880f9f    ; 061b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 061b4: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 061bc: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 061c4: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 061cc: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 061d4: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 061d8: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 061e0: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 061e8: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 061ec: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 061f4: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 061fc: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06200: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020a    ; 06204: v_dual_cndmask_b32 v10, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0b060306    ; 06210: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v11, v7, v3, s6
    dd 0xbf88ff83    ; 0621c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 06220: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06224: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06230: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0xcf249102, 0x040a0103, 0x03040b02    ; 0623c: v_dual_cndmask_b32 v2, v2, v10, s4 :: v_dual_cndmask_b32 v3, v3, v11, s4
    dd 0xbf870002    ; 06248: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x04060105, 0x05040704    ; 0624c: v_dual_cndmask_b32 v4, v4, v6, s4 :: v_dual_cndmask_b32 v5, v5, v7, s4
    dd 0xbf880f9f    ; 06258: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024a    ; 0625c: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0700034a    ; 06264: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 0626c: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 06274: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 0627c: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 06280: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 06288: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06290: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 06294: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 0629c: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 062a4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 062a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0206020a    ; 062ac: v_dual_cndmask_b32 v10, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x04030108, 0x0607040b    ; 062b8: v_dual_cndmask_b32 v11, v7, v3, s4 :: v_dual_cndmask_b32 v6, v8, v4, s7
    dd 0xbf88ff87    ; 062c4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870133    ; 062c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 062cc: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 062d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 062dc: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249102, 0x030a0103, 0x03030b02    ; 062e8: v_dual_cndmask_b32 v2, v2, v10, s3 :: v_dual_cndmask_b32 v3, v3, v11, s3
    dd 0xbf870002    ; 062f4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x03060105, 0x05030704    ; 062f8: v_dual_cndmask_b32 v4, v4, v6, s3 :: v_dual_cndmask_b32 v5, v5, v7, s3
    dd 0xbf880f9f    ; 06304: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 06308: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 06310: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800044b    ; 06318: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 06320: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 06328: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 0632c: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 06334: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0633c: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 06340: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 06348: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 06350: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 06354: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020a    ; 06358: v_dual_cndmask_b32 v10, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030108, 0x0606040b    ; 06364: v_dual_cndmask_b32 v11, v7, v3, s3 :: v_dual_cndmask_b32 v6, v8, v4, s6
    dd 0xbf88ff87    ; 06370: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 06374: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x04030108, 0x04070403    ; 06378: v_dual_cndmask_b32 v3, v7, v3, s4 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 06384: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070507    ; 06388: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d030105    ; 06394: s_xor_b32 s3, s5, s1
    dd 0xbf870482    ; 06398: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030b0102, 0x02030a03    ; 0639c: v_dual_cndmask_b32 v3, v3, v11, s3 :: v_dual_cndmask_b32 v2, v2, v10, s3
    dd 0xbf870002    ; 063a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 063ac: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf880f9f    ; 063b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000347    ; 063bc: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x06000247    ; 063c4: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x09000547    ; 063cc: ds_bpermute_b32 v9, v71, v5
    dd 0xdacc0000, 0x08000447    ; 063d4: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60002    ; 063dc: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 063e0: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 063e8: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 063f0: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 063f4: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 063fc: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06404: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 06408: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020a    ; 0640c: v_dual_cndmask_b32 v10, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 06418: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff83    ; 06424: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 06428: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070508    ; 06434: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xbf870193    ; 06440: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd5010003, 0x00160706    ; 06444: v_cndmask_b32_e64 v3, v6, v3, s5
    dd 0xcf24910a, 0x05020107, 0x04050402    ; 0644c: v_dual_cndmask_b32 v2, v10, v2, s5 :: v_dual_cndmask_b32 v4, v7, v4, s5
    dd 0xbf870003    ; 06458: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010005, 0x00160b08    ; 0645c: v_cndmask_b32_e64 v5, v8, v5, s5
    dd 0xbf880f9f    ; 06464: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 06468: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 06470: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x08000448    ; 06478: ds_bpermute_b32 v8, v72, v4
    dd 0xdacc0000, 0x09000548    ; 06480: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60002    ; 06488: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 0648c: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 06494: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0649c: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 064a0: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 064a8: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 064b0: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 064b4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020a    ; 064b8: v_dual_cndmask_b32 v10, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 064c4: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff87    ; 064d0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 064d4: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 064e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070508    ; 064e4: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xd5010003, 0x000a0706    ; 064f0: v_cndmask_b32_e64 v3, v6, v3, s2
    dd 0xbf870193    ; 064f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf24910a, 0x02020107, 0x04020402    ; 064fc: v_dual_cndmask_b32 v2, v10, v2, s2 :: v_dual_cndmask_b32 v4, v7, v4, s2
    dd 0xd5010005, 0x000a0b08    ; 06508: v_cndmask_b32_e64 v5, v8, v5, s2
    dd 0xbf880f9f    ; 06510: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 06514: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 0651c: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x08000449    ; 06524: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 0652c: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 06534: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06538: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 06540: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06548: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 0654c: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 06554: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0655c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 06560: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020a    ; 06564: v_dual_cndmask_b32 v10, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 06570: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff87    ; 0657c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 06580: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 0658c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070508    ; 06590: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xd5010003, 0x00020706    ; 0659c: v_cndmask_b32_e64 v3, v6, v3, s0
    dd 0xbf870193    ; 065a4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf24910a, 0x00020107, 0x04000402    ; 065a8: v_dual_cndmask_b32 v2, v10, v2, s0 :: v_dual_cndmask_b32 v4, v7, v4, s0
    dd 0xd5010005, 0x00020b08    ; 065b4: v_cndmask_b32_e64 v5, v8, v5, s0
    dd 0xbf880f9f    ; 065bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 065c0: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 065c8: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0800044a    ; 065d0: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 065d8: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 065e0: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 065e4: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 065ec: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 065f4: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 065f8: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 06600: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06608: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 0660c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020a    ; 06610: v_dual_cndmask_b32 v10, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 0661c: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff87    ; 06628: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 0662c: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 06638: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070508    ; 0663c: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x02060706    ; 06648: v_cndmask_b32_e32 v3, v6, v3, vcc_lo
    dd 0xbf870193    ; 0664c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf24910a, 0x6a020107, 0x046a0402    ; 06650: v_dual_cndmask_b32 v2, v10, v2, vcc_lo :: v_dual_cndmask_b32 v4, v7, v4, vcc_lo
    dd 0x020a0b08    ; 0665c: v_cndmask_b32_e32 v5, v8, v5, vcc_lo
    dd 0xbf880f9f    ; 06660: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06664: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 0666c: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0800044b    ; 06674: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 0667c: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 06684: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06688: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 06690: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06698: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 0669c: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 066a4: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 066ac: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870123    ; 066b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x03020106, 0x0204020a    ; 066b4: v_dual_cndmask_b32 v10, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xbf88ff87    ; 066c0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070406    ; 066c4: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249107, 0x03030107, 0x03040308    ; 066d0: v_dual_cndmask_b32 v8, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff83    ; 066dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070507    ; 066e0: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xd5010002, 0x00061502    ; 066ec: v_cndmask_b32_e64 v2, v2, v10, s1
    dd 0xbf870193    ; 066f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249104, 0x01060103, 0x03010804    ; 066f8: v_dual_cndmask_b32 v4, v4, v6, s1 :: v_dual_cndmask_b32 v3, v3, v8, s1
    dd 0xd5010005, 0x00060f05    ; 06704: v_cndmask_b32_e64 v5, v5, v7, s1
    dd 0xbf870121    ; 0670c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd45c0001, 0x02020902    ; 06710: v_cmp_gt_u64_e64 s1, v[2:3], v[4:5]
    dd 0xd4590003, 0x02020902    ; 06718: v_cmp_lt_u64_e64 s3, v[2:3], v[4:5]
    dd 0xcf249105, 0x01030104, 0x06010207    ; 06720: v_dual_cndmask_b32 v7, v5, v3, s1 :: v_dual_cndmask_b32 v6, v4, v2, s1
    dd 0xbf870002    ; 0672c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03030104, 0x02030203    ; 06730: v_dual_cndmask_b32 v3, v5, v3, s3 :: v_dual_cndmask_b32 v2, v4, v2, s3
    dd 0xbf880f9f    ; 0673c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000747    ; 06740: ds_bpermute_b32 v5, v71, v7
    dd 0xdacc0000, 0x04000647    ; 06748: ds_bpermute_b32 v4, v71, v6
    dd 0xdacc0000, 0x09000347    ; 06750: ds_bpermute_b32 v9, v71, v3
    dd 0xdacc0000, 0x08000247    ; 06758: ds_bpermute_b32 v8, v71, v2
    dd 0xbfc60002    ; 06760: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020906    ; 06764: v_cmp_lt_u64_e64 s1, v[6:7], v[4:5]
    dd 0xd45c0003, 0x02020906    ; 0676c: v_cmp_gt_u64_e64 s3, v[6:7], v[4:5]
    dd 0xbfc60000    ; 06774: s_wait_dscnt 0x0
    dd 0xd4590004, 0x02021102    ; 06778: v_cmp_lt_u64_e64 s4, v[2:3], v[8:9]
    dd 0xd45c0006, 0x02021102    ; 06780: v_cmp_gt_u64_e64 s6, v[2:3], v[8:9]
    dd 0xbf8701a3    ; 06788: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf249104, 0x01060104, 0x0403060a    ; 0678c: v_dual_cndmask_b32 v10, v4, v6, s1 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf88ff8b    ; 06798: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249108, 0x04020105, 0x0b010706    ; 0679c: v_dual_cndmask_b32 v6, v8, v2, s4 :: v_dual_cndmask_b32 v11, v5, v7, s1
    dd 0xbf870133    ; 067a8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf249105, 0x03070108, 0x07060205    ; 067ac: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v7, v8, v2, s6
    dd 0xbf88ff83    ; 067b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249104, 0x050a0109, 0x08040302    ; 067bc: v_dual_cndmask_b32 v2, v4, v10, s5 :: v_dual_cndmask_b32 v8, v9, v3, s4
    dd 0xcf249109, 0x06030107, 0x04050609    ; 067c8: v_dual_cndmask_b32 v9, v9, v3, s6 :: v_dual_cndmask_b32 v4, v7, v6, s5
    dd 0xbf880f9f    ; 067d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000248    ; 067d8: ds_bpermute_b32 v6, v72, v2
    dd 0xd5010003, 0x00161705    ; 067e0: v_cndmask_b32_e64 v3, v5, v11, s5
    dd 0xbf880f9f    ; 067e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 067ec: ds_bpermute_b32 v7, v72, v3
    dd 0xbfc60000    ; 067f4: s_wait_dscnt 0x0
    dd 0xd4590001, 0x02020d02    ; 067f8: v_cmp_lt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xbf870001    ; 06800: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd501000a, 0x00060506    ; 06804: v_cndmask_b32_e64 v10, v6, v2, s1
    dd 0xd45c0003, 0x02020d02    ; 0680c: v_cmp_gt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd5010005, 0x00161109    ; 06814: v_cndmask_b32_e64 v5, v9, v8, s5
    dd 0xbf880f9f    ; 0681c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000448    ; 06820: ds_bpermute_b32 v8, v72, v4
    dd 0xbf88ff8b    ; 06828: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x01030106, 0x0203020b    ; 0682c: v_dual_cndmask_b32 v11, v7, v3, s1 :: v_dual_cndmask_b32 v2, v6, v2, s3
    dd 0xdacc0000, 0x09000548    ; 06838: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60000    ; 06840: s_wait_dscnt 0x0
    dd 0xd4590004, 0x02021104    ; 06844: v_cmp_lt_u64_e64 s4, v[4:5], v[8:9]
    dd 0xd45c0005, 0x02021104    ; 0684c: v_cmp_gt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06854: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x03030102, 0x02020a03    ; 06858: v_dual_cndmask_b32 v3, v7, v3, s3 :: v_dual_cndmask_b32 v2, v2, v10, s2
    dd 0xbf8701a3    ; 06864: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf249109, 0x04050108, 0x06040407    ; 06868: v_dual_cndmask_b32 v7, v9, v5, s4 :: v_dual_cndmask_b32 v6, v8, v4, s4
    dd 0xbf88ff83    ; 06874: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x05040109, 0x05050504    ; 06878: v_dual_cndmask_b32 v4, v8, v4, s5 :: v_dual_cndmask_b32 v5, v9, v5, s5
    dd 0xbf870111    ; 06884: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249103, 0x020b0104, 0x04020603    ; 06888: v_dual_cndmask_b32 v3, v3, v11, s2 :: v_dual_cndmask_b32 v4, v4, v6, s2
    dd 0xd5010005, 0x000a0f05    ; 06894: v_cndmask_b32_e64 v5, v5, v7, s2
    dd 0xbf880f9f    ; 0689c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000249    ; 068a0: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x07000349    ; 068a8: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x08000449    ; 068b0: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 068b8: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 068c0: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020d02    ; 068c4: v_cmp_lt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xd45c0002, 0x02020d02    ; 068cc: v_cmp_gt_u64_e64 s2, v[2:3], v[6:7]
    dd 0xbfc60000    ; 068d4: s_wait_dscnt 0x0
    dd 0xd4590003, 0x02021104    ; 068d8: v_cmp_lt_u64_e64 s3, v[4:5], v[8:9]
    dd 0xd45c0004, 0x02021104    ; 068e0: v_cmp_gt_u64_e64 s4, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 068e8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 068ec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x01020106, 0x0202020a    ; 068f0: v_dual_cndmask_b32 v10, v6, v2, s1 :: v_dual_cndmask_b32 v2, v6, v2, s2
    dd 0xcf249107, 0x01030108, 0x0603040b    ; 068fc: v_dual_cndmask_b32 v11, v7, v3, s1 :: v_dual_cndmask_b32 v6, v8, v4, s3
    dd 0xbf88ff87    ; 06908: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870193    ; 0690c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249107, 0x02030108, 0x04040403    ; 06910: v_dual_cndmask_b32 v3, v7, v3, s2 :: v_dual_cndmask_b32 v4, v8, v4, s4
    dd 0xcf249102, 0x000a0109, 0x07030502    ; 0691c: v_dual_cndmask_b32 v2, v2, v10, s0 :: v_dual_cndmask_b32 v7, v9, v5, s3
    dd 0xbf88ff83    ; 06928: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870192    ; 0692c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249109, 0x04050103, 0x03000b05    ; 06930: v_dual_cndmask_b32 v5, v9, v5, s4 :: v_dual_cndmask_b32 v3, v3, v11, s0
    dd 0xd5010004, 0x00020d04    ; 0693c: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 06944: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024a    ; 06948: ds_bpermute_b32 v6, v74, v2
    dd 0xd5010005, 0x00020f05    ; 06950: v_cndmask_b32_e64 v5, v5, v7, s0
    dd 0xbf880f9f    ; 06958: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 0695c: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 06964: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 0696c: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 06974: s_wait_dscnt 0x2
    dd 0xd4590000, 0x02020d02    ; 06978: v_cmp_lt_u64_e64 s0, v[2:3], v[6:7]
    dd 0xd45c0001, 0x02020d02    ; 06980: v_cmp_gt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06988: s_wait_dscnt 0x0
    dd 0xd4590002, 0x02021104    ; 0698c: v_cmp_lt_u64_e64 s2, v[4:5], v[8:9]
    dd 0xd45c0003, 0x02021104    ; 06994: v_cmp_gt_u64_e64 s3, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 0699c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870123    ; 069a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x00020106, 0x0201020a    ; 069a4: v_dual_cndmask_b32 v10, v6, v2, s0 :: v_dual_cndmask_b32 v2, v6, v2, s1
    dd 0xbf88ff87    ; 069b0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x02040108, 0x0403040b    ; 069b4: v_dual_cndmask_b32 v11, v8, v4, s2 :: v_dual_cndmask_b32 v4, v8, v4, s3
    dd 0xcf249107, 0x00030107, 0x03010308    ; 069c0: v_dual_cndmask_b32 v8, v7, v3, s0 :: v_dual_cndmask_b32 v3, v7, v3, s1
    dd 0xbf88ff83    ; 069cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x02050109, 0x0503050c    ; 069d0: v_dual_cndmask_b32 v12, v9, v5, s2 :: v_dual_cndmask_b32 v5, v9, v5, s3
    dd 0xbf870193    ; 069dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249102, 0x6a0a0104, 0x026a0b06    ; 069e0: v_dual_cndmask_b32 v6, v2, v10, vcc_lo :: v_dual_cndmask_b32 v2, v4, v11, vcc_lo
    dd 0x020e1103    ; 069ec: v_cndmask_b32_e32 v7, v3, v8, vcc_lo
    dd 0x8b007e0a    ; 069f0: s_and_b32 s0, s10, exec_lo
    dd 0xbf870003    ; 069f4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02061905    ; 069f8: v_cndmask_b32_e32 v3, v5, v12, vcc_lo
    dd 0xbf880f9f    ; 069fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800064b    ; 06a00: ds_bpermute_b32 v8, v75, v6
    dd 0xdacc0000, 0x0400024b    ; 06a08: ds_bpermute_b32 v4, v75, v2
    dd 0xdacc0000, 0x0900074b    ; 06a10: ds_bpermute_b32 v9, v75, v7
    dd 0xdacc0000, 0x0500034b    ; 06a18: ds_bpermute_b32 v5, v75, v3
    dd 0xbfa10610    ; 06a20: s_cbranch_scc0 1552
    dd 0xbe81007e    ; 06a24: s_mov_b32 s1, exec_lo
    dd 0x7c940281    ; 06a28: v_cmp_eq_u32_e32 vcc_lo, 1, v1
    dd 0x7d988a0b    ; 06a2c: v_cmpx_gt_u32_e32 s11, v69
    dd 0xbfa50013    ; 06a30: s_cbranch_execz 19
    dd 0xbfc60001    ; 06a34: s_wait_dscnt 0x1
    dd 0xd4590000, 0x02021106    ; 06a38: v_cmp_lt_u64_e64 s0, v[6:7], v[8:9]
    dd 0xbf8700b1    ; 06a40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x00020d08    ; 06a44: v_cndmask_b32_e64 v1, v8, v6, s0
    dd 0xd45c0000, 0x02021106    ; 06a4c: v_cmp_gt_u64_e64 s0, v[6:7], v[8:9]
    dd 0xbf88ff8f    ; 06a54: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd5010006, 0x00020d08    ; 06a58: v_cndmask_b32_e64 v6, v8, v6, s0
    dd 0xbf870121    ; 06a60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020306    ; 06a64: v_cndmask_b32_e32 v1, v6, v1, vcc_lo
    dd 0xd6460006, 0x0519040c    ; 06a68: v_lshl_add_u32 v6, s12, 2, v70
    dd 0x7e026f01    ; 06a70: v_not_b32_e32 v1, v1
    dd 0xbf880f9f    ; 06a74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000106    ; 06a78: ds_store_b32 v6, v1 offset:4416
    dd 0x8c7e017e    ; 06a80: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 06a84: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38028aa0    ; 06a88: v_or_b32_e32 v1, 32, v69
    dd 0xbe81007e    ; 06a8c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 06a90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d98020b    ; 06a94: v_cmpx_gt_u32_e32 s11, v1
    dd 0xbfa50012    ; 06a98: s_cbranch_execz 18
    dd 0xbfc60000    ; 06a9c: s_wait_dscnt 0x0
    dd 0xd4590000, 0x02020902    ; 06aa0: v_cmp_lt_u64_e64 s0, v[2:3], v[4:5]
    dd 0xbf8700a1    ; 06aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x00020504    ; 06aac: v_cndmask_b32_e64 v1, v4, v2, s0
    dd 0xd45c0000, 0x02020902    ; 06ab4: v_cmp_gt_u64_e64 s0, v[2:3], v[4:5]
    dd 0xd5010002, 0x00020504    ; 06abc: v_cndmask_b32_e64 v2, v4, v2, s0
    dd 0xbf870121    ; 06ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 06ac8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xd6460002, 0x0519040c    ; 06acc: v_lshl_add_u32 v2, s12, 2, v70
    dd 0x7e026f01    ; 06ad4: v_not_b32_e32 v1, v1
    dd 0xbf880f9f    ; 06ad8: s_wait_alu depctr_va_vdst(0)
    dd 0xd83411c0, 0x00000102    ; 06adc: ds_store_b32 v2, v1 offset:4544
    dd 0x8c7e017e    ; 06ae4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa005de    ; 06ae8: s_branch 1502
    dd 0xbf88ff83    ; 06aec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x03020080    ; 06af0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v2, 0
    dd 0x8b007e13    ; 06af8: s_and_b32 s0, s19, exec_lo
    dd 0xbfa2f72d    ; 06afc: s_cbranch_scc1 63277
    dd 0xbfa0f75a    ; 06b00: s_branch 63322
    dd 0xbf08ff08, 0x00000100    ; 06b04: s_cmp_gt_u32 s8, 0x100
    dd 0xb0000200    ; 06b0c: s_movk_i32 s0, 0x200
    dd 0xbf870009    ; 06b10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x9800ff00, 0x00000100    ; 06b14: s_cselect_b32 s0, s0, 0x100
    dd 0xbf08ff08, 0x00000080    ; 06b1c: s_cmp_gt_u32 s8, 0x80
    dd 0x980dff00, 0x00000080    ; 06b24: s_cselect_b32 s13, s0, 0x80
    dd 0xbe80007e    ; 06b2c: s_mov_b32 s0, exec_lo
    dd 0x7d98000d    ; 06b30: v_cmpx_gt_u32_e32 s13, v0
    dd 0xbfa50019    ; 06b34: s_cbranch_execz 25
    dd 0xbf88ff83    ; 06b38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a80    ; 06b3c: v_mov_b64_e32 v[2:3], 0
    dd 0xca220100, 0x05040083    ; 06b40: v_dual_mov_b32 v5, v0 :: v_dual_lshlrev_b32 v4, 3, v0
    dd 0xbe810080    ; 06b48: s_mov_b32 s1, 0
    dd 0xbfa0000b    ; 06b4c: s_branch 11
    dd 0x8c7e027e    ; 06b50: s_or_b32 exec_lo, exec_lo, s2
    dd 0x4a0a0aff, 0x00000100    ; 06b54: v_add_nc_u32_e32 v5, 0x100, v5
    dd 0xbf88ff83    ; 06b5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0808ff, 0x00000800    ; 06b60: v_add_nc_u32_e32 v4, 0x800, v4
    dd 0xbf8704a2    ; 06b68: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c960a0d    ; 06b6c: v_cmp_le_u32_e32 vcc_lo, s13, v5
    dd 0x8c01016a    ; 06b70: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 06b74: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa50008    ; 06b78: s_cbranch_execz 8
    dd 0xbe82007e    ; 06b7c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 06b80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d960a08    ; 06b84: v_cmpx_le_u32_e32 s8, v5
    dd 0xbfa5fff1    ; 06b88: s_cbranch_execz 65521
    dd 0xbf881f9f    ; 06b8c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000204    ; 06b90: ds_store_b64 v4, v[2:3] offset:320
    dd 0xbfa0ffed    ; 06b98: s_branch 65517
    dd 0x8c7e007e    ; 06b9c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 06ba0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06ba4: s_barrier_signal -1
    dd 0x7e000500    ; 06ba8: v_readfirstlane_b32 s0, v0
    dd 0x8501860d    ; 06bac: s_lshr_b32 s1, s13, 6
    dd 0xbf88ff83    ; 06bb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30148a83    ; 06bb4: v_lshlrev_b32_e32 v10, 3, v69
    dd 0x85008500    ; 06bb8: s_lshr_b32 s0, s0, 5
    dd 0xbf870009    ; 06bbc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a0100    ; 06bc0: s_cmp_lt_u32 s0, s1
    dd 0x980e80c1    ; 06bc4: s_cselect_b32 s14, -1, 0
    dd 0x840f8600    ; 06bc8: s_lshl_b32 s15, s0, 6
    dd 0xbf090100    ; 06bcc: s_cmp_ge_u32 s0, s1
    dd 0xbf94ffff    ; 06bd0: s_barrier_wait 0xffff
    dd 0xbfa20006    ; 06bd4: s_cbranch_scc1 6
    dd 0xd6460002, 0x0429060f    ; 06bd8: v_lshl_add_u32 v2, s15, 3, v10
    dd 0xbf880f9f    ; 06be0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc4828, 0x02000002    ; 06be4: ds_load_2addr_b64 v[2:5], v2 offset0:40 offset1:72
    dd 0xbfa00002    ; 06bec: s_branch 2
    dd 0x7e043a80    ; 06bf0: v_mov_b64_e32 v[2:3], 0
    dd 0x7e083a80    ; 06bf4: v_mov_b64_e32 v[4:5], 0
    dd 0xbfc60000    ; 06bf8: s_wait_dscnt 0x0
    dd 0xbf881f9f    ; 06bfc: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600024b    ; 06c00: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 06c08: ds_bpermute_b32 v7, v75, v3
    dd 0xbf880f9f    ; 06c10: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800044b    ; 06c14: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 06c1c: ds_bpermute_b32 v9, v75, v5
    dd 0xbf0d8000    ; 06c24: s_bitcmp1_b32 s0, 0
    dd 0x986a80c1    ; 06c28: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60002    ; 06c2c: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020d02    ; 06c30: v_cmp_lt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xd45c0002, 0x02020d02    ; 06c38: v_cmp_gt_u64_e64 s2, v[2:3], v[6:7]
    dd 0x36160082    ; 06c40: v_and_b32_e32 v11, 2, v0
    dd 0x36180081    ; 06c44: v_and_b32_e32 v12, 1, v0
    dd 0xbfc60000    ; 06c48: s_wait_dscnt 0x0
    dd 0xd4590003, 0x02021104    ; 06c4c: v_cmp_lt_u64_e64 s3, v[4:5], v[8:9]
    dd 0xd45c0005, 0x02021104    ; 06c54: v_cmp_gt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xd501000d, 0x00060506    ; 06c5c: v_cndmask_b32_e64 v13, v6, v2, s1
    dd 0xd44d0000, 0x02021680    ; 06c64: v_cmp_ne_u32_e64 s0, 0, v11
    dd 0xbf88ff8f    ; 06c6c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd5010002, 0x000a0506    ; 06c70: v_cndmask_b32_e64 v2, v6, v2, s2
    dd 0xd44a0004, 0x02021880    ; 06c78: v_cmp_eq_u32_e64 s4, 0, v12
    dd 0xcf249108, 0x03040107, 0x0e010306    ; 06c80: v_dual_cndmask_b32 v6, v8, v4, s3 :: v_dual_cndmask_b32 v14, v7, v3, s1
    dd 0xbf88ff87    ; 06c8c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249107, 0x02030108, 0x04050403    ; 06c90: v_dual_cndmask_b32 v3, v7, v3, s2 :: v_dual_cndmask_b32 v4, v8, v4, s5
    dd 0x8d010400    ; 06c9c: s_xor_b32 s1, s0, s4
    dd 0xbf88ff83    ; 06ca0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x03050109, 0x05050507    ; 06ca4: v_dual_cndmask_b32 v7, v9, v5, s3 :: v_dual_cndmask_b32 v5, v9, v5, s5
    dd 0xbf870232    ; 06cb0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf249103, 0x010e0102, 0x02010d03    ; 06cb4: v_dual_cndmask_b32 v3, v3, v14, s1 :: v_dual_cndmask_b32 v2, v2, v13, s1
    dd 0xd5010004, 0x00060d04    ; 06cc0: v_cndmask_b32_e64 v4, v4, v6, s1
    dd 0xd44a0005, 0x02021680    ; 06cc8: v_cmp_eq_u32_e64 s5, 0, v11
    dd 0xd5010005, 0x00060f05    ; 06cd0: v_cndmask_b32_e64 v5, v5, v7, s1
    dd 0xbf880f9f    ; 06cd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 06cdc: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 06ce4: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0800044a    ; 06cec: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 06cf4: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 06cfc: s_wait_dscnt 0x2
    dd 0xd4590002, 0x02020d02    ; 06d00: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0x361a0084    ; 06d08: v_and_b32_e32 v13, 4, v0
    dd 0xd45c0003, 0x02020d02    ; 06d0c: v_cmp_gt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06d14: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 06d18: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 06d20: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd501000b, 0x000a0506    ; 06d28: v_cndmask_b32_e64 v11, v6, v2, s2
    dd 0xd44d0001, 0x02021a80    ; 06d30: v_cmp_ne_u32_e64 s1, 0, v13
    dd 0xbf88ff8b    ; 06d38: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870004    ; 06d3c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249106, 0x03020108, 0x06060402    ; 06d40: v_dual_cndmask_b32 v2, v6, v2, s3 :: v_dual_cndmask_b32 v6, v8, v4, s6
    dd 0xcf249107, 0x02030107, 0x0303030e    ; 06d4c: v_dual_cndmask_b32 v14, v7, v3, s2 :: v_dual_cndmask_b32 v3, v7, v3, s3
    dd 0x8d020501    ; 06d58: s_xor_b32 s2, s1, s5
    dd 0xbf88ff87    ; 06d5c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040109, 0x07060504    ; 06d60: v_dual_cndmask_b32 v4, v8, v4, s7 :: v_dual_cndmask_b32 v7, v9, v5, s6
    dd 0xbf88ff83    ; 06d6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050103, 0x03020e05    ; 06d70: v_dual_cndmask_b32 v5, v9, v5, s7 :: v_dual_cndmask_b32 v3, v3, v14, s2
    dd 0xbf870002    ; 06d7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249102, 0x020b0104, 0x04020602    ; 06d80: v_dual_cndmask_b32 v2, v2, v11, s2 :: v_dual_cndmask_b32 v4, v4, v6, s2
    dd 0xbf880f9f    ; 06d8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 06d90: ds_bpermute_b32 v6, v75, v2
    dd 0xd5010005, 0x000a0f05    ; 06d98: v_cndmask_b32_e64 v5, v5, v7, s2
    dd 0xbf880f9f    ; 06da0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06da4: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800044b    ; 06dac: ds_bpermute_b32 v8, v75, v4
    dd 0xbfc60001    ; 06db4: s_wait_dscnt 0x1
    dd 0xd4590002, 0x02020d02    ; 06db8: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0xd45c0003, 0x02020d02    ; 06dc0: v_cmp_gt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xbf870002    ; 06dc8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd501000b, 0x000a0506    ; 06dcc: v_cndmask_b32_e64 v11, v6, v2, s2
    dd 0xdacc0000, 0x0900054b    ; 06dd4: ds_bpermute_b32 v9, v75, v5
    dd 0xbf88ff8b    ; 06ddc: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x02030107, 0x0303030e    ; 06de0: v_dual_cndmask_b32 v14, v7, v3, s2 :: v_dual_cndmask_b32 v3, v7, v3, s3
    dd 0x8d020401    ; 06dec: s_xor_b32 s2, s1, s4
    dd 0xbf870481    ; 06df0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xd5010003, 0x000a1d03    ; 06df4: v_cndmask_b32_e64 v3, v3, v14, s2
    dd 0xbfc60000    ; 06dfc: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 06e00: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 06e08: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf870122    ; 06e10: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x03020108, 0x06060402    ; 06e14: v_dual_cndmask_b32 v2, v6, v2, s3 :: v_dual_cndmask_b32 v6, v8, v4, s6
    dd 0xbf88ff87    ; 06e20: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040109, 0x07060504    ; 06e24: v_dual_cndmask_b32 v4, v8, v4, s7 :: v_dual_cndmask_b32 v7, v9, v5, s6
    dd 0xbf88ff83    ; 06e30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870112    ; 06e34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249109, 0x07050102, 0x02020b05    ; 06e38: v_dual_cndmask_b32 v5, v9, v5, s7 :: v_dual_cndmask_b32 v2, v2, v11, s2
    dd 0xcf252104, 0x02060088, 0x0b400004    ; 06e44: v_dual_cndmask_b32 v4, v4, v6, s2 :: v_dual_bitop2_b32 v11, 8, v0 bitop3:0x40
    dd 0xd44a0006, 0x02021a80    ; 06e50: v_cmp_eq_u32_e64 s6, 0, v13
    dd 0xbf870003    ; 06e58: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010005, 0x000a0f05    ; 06e5c: v_cndmask_b32_e64 v5, v5, v7, s2
    dd 0xbf880f9f    ; 06e64: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000249    ; 06e68: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x07000349    ; 06e70: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x08000449    ; 06e78: ds_bpermute_b32 v8, v73, v4
    dd 0xd44d0002, 0x02021680    ; 06e80: v_cmp_ne_u32_e64 s2, 0, v11
    dd 0xdacc0000, 0x09000549    ; 06e88: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 06e90: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06e94: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06e9c: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06ea4: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 06ea8: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06eb0: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 06eb8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 06ebc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0207020b    ; 06ec0: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249107, 0x03030108, 0x0608040d    ; 06ecc: v_dual_cndmask_b32 v13, v7, v3, s3 :: v_dual_cndmask_b32 v6, v8, v4, s8
    dd 0xbf88ff87    ; 06ed8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 06edc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06ee0: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xbf88ff83    ; 06eec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06ef0: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d030602    ; 06efc: s_xor_b32 s3, s2, s6
    dd 0xbf870482    ; 06f00: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030d0102, 0x02030b03    ; 06f04: v_dual_cndmask_b32 v3, v3, v13, s3 :: v_dual_cndmask_b32 v2, v2, v11, s3
    dd 0xbf870002    ; 06f10: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 06f14: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf880f9f    ; 06f20: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 06f24: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 06f2c: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 06f34: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 06f3c: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 06f44: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06f48: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06f50: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06f58: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 06f5c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06f64: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06f6c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06f70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0207020b    ; 06f74: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0d030306    ; 06f80: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v13, v7, v3, s3
    dd 0xbf88ff83    ; 06f8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 06f90: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06f94: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06fa0: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d030502    ; 06fac: s_xor_b32 s3, s2, s5
    dd 0xbf870482    ; 06fb0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030d0102, 0x02030b03    ; 06fb4: v_dual_cndmask_b32 v3, v3, v13, s3 :: v_dual_cndmask_b32 v2, v2, v11, s3
    dd 0xbf870002    ; 06fc0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 06fc4: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf880f9f    ; 06fd0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06fd4: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 06fdc: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 06fe4: ds_bpermute_b32 v9, v75, v5
    dd 0xdacc0000, 0x0800044b    ; 06fec: ds_bpermute_b32 v8, v75, v4
    dd 0xbfc60002    ; 06ff4: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06ff8: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07000: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07008: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 0700c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07014: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0701c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07020: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0207020b    ; 07024: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0d030306    ; 07030: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v13, v7, v3, s3
    dd 0xbf88ff83    ; 0703c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07040: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07044: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07050: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d030402    ; 0705c: s_xor_b32 s3, s2, s4
    dd 0xbf870482    ; 07060: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030d0102, 0x02030b03    ; 07064: v_dual_cndmask_b32 v3, v3, v13, s3 :: v_dual_cndmask_b32 v2, v2, v11, s3
    dd 0xbf870002    ; 07070: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 07074: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xd4490003, 0x02028a8f    ; 07080: v_cmp_lt_u32_e64 s3, 15, v69
    dd 0xbf880f9f    ; 07088: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 0708c: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 07094: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 0709c: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 070a4: ds_bpermute_b32 v8, v72, v4
    dd 0x8d060603    ; 070ac: s_xor_b32 s6, s3, s6
    dd 0x8d050503    ; 070b0: s_xor_b32 s5, s3, s5
    dd 0xbfc60002    ; 070b4: s_wait_dscnt 0x2
    dd 0xd4590007, 0x02020d02    ; 070b8: v_cmp_lt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xd45c0008, 0x02020d02    ; 070c0: v_cmp_gt_u64_e64 s8, v[2:3], v[6:7]
    dd 0xbfc60000    ; 070c8: s_wait_dscnt 0x0
    dd 0xd4590009, 0x02021104    ; 070cc: v_cmp_lt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xd45c000a, 0x02021104    ; 070d4: v_cmp_gt_u64_e64 s10, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 070dc: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 070e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x07020106, 0x0208020b    ; 070e4: v_dual_cndmask_b32 v11, v6, v2, s7 :: v_dual_cndmask_b32 v2, v6, v2, s8
    dd 0xcf249108, 0x09040107, 0x0d070306    ; 070f0: v_dual_cndmask_b32 v6, v8, v4, s9 :: v_dual_cndmask_b32 v13, v7, v3, s7
    dd 0xbf88ff83    ; 070fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07100: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x08030108, 0x040a0403    ; 07104: v_dual_cndmask_b32 v3, v7, v3, s8 :: v_dual_cndmask_b32 v4, v8, v4, s10
    dd 0xcf249109, 0x09050109, 0x050a0507    ; 07110: v_dual_cndmask_b32 v7, v9, v5, s9 :: v_dual_cndmask_b32 v5, v9, v5, s10
    dd 0x8d070302    ; 0711c: s_xor_b32 s7, s2, s3
    dd 0xbf870482    ; 07120: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf24910d, 0x0703010b, 0x02070203    ; 07124: v_dual_cndmask_b32 v3, v13, v3, s7 :: v_dual_cndmask_b32 v2, v11, v2, s7
    dd 0xbf870002    ; 07130: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x07050106, 0x04070405    ; 07134: v_dual_cndmask_b32 v5, v7, v5, s7 :: v_dual_cndmask_b32 v4, v6, v4, s7
    dd 0xbf880f9f    ; 07140: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 07144: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 0714c: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 07154: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 0715c: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 07164: s_wait_dscnt 0x2
    dd 0xd4590007, 0x02020d02    ; 07168: v_cmp_lt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xd45c0008, 0x02020d02    ; 07170: v_cmp_gt_u64_e64 s8, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07178: s_wait_dscnt 0x0
    dd 0xd4590009, 0x02021104    ; 0717c: v_cmp_lt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xd45c000a, 0x02021104    ; 07184: v_cmp_gt_u64_e64 s10, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0718c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07190: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x07020106, 0x0208020b    ; 07194: v_dual_cndmask_b32 v11, v6, v2, s7 :: v_dual_cndmask_b32 v2, v6, v2, s8
    dd 0xcf249108, 0x09040107, 0x0d070306    ; 071a0: v_dual_cndmask_b32 v6, v8, v4, s9 :: v_dual_cndmask_b32 v13, v7, v3, s7
    dd 0xbf88ff83    ; 071ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 071b0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x08030108, 0x040a0403    ; 071b4: v_dual_cndmask_b32 v3, v7, v3, s8 :: v_dual_cndmask_b32 v4, v8, v4, s10
    dd 0xcf249109, 0x09050109, 0x050a0507    ; 071c0: v_dual_cndmask_b32 v7, v9, v5, s9 :: v_dual_cndmask_b32 v5, v9, v5, s10
    dd 0xcf249102, 0x060b0103, 0x03060d02    ; 071cc: v_dual_cndmask_b32 v2, v2, v11, s6 :: v_dual_cndmask_b32 v3, v3, v13, s6
    dd 0xbf870002    ; 071d8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x06060105, 0x05060704    ; 071dc: v_dual_cndmask_b32 v4, v4, v6, s6 :: v_dual_cndmask_b32 v5, v5, v7, s6
    dd 0xbf880f9f    ; 071e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024a    ; 071ec: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0700034a    ; 071f4: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 071fc: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 07204: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 0720c: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07210: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07218: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07220: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07224: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 0722c: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 07234: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 07238: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020b    ; 0723c: v_dual_cndmask_b32 v11, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249107, 0x06030108, 0x0608040d    ; 07248: v_dual_cndmask_b32 v13, v7, v3, s6 :: v_dual_cndmask_b32 v6, v8, v4, s8
    dd 0xbf88ff87    ; 07254: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870133    ; 07258: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 0725c: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xbf88ff83    ; 07268: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x08050109, 0x05090507    ; 0726c: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0xcf249102, 0x050b0103, 0x03050d02    ; 07278: v_dual_cndmask_b32 v2, v2, v11, s5 :: v_dual_cndmask_b32 v3, v3, v13, s5
    dd 0xbf870002    ; 07284: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x05060105, 0x05050704    ; 07288: v_dual_cndmask_b32 v4, v4, v6, s5 :: v_dual_cndmask_b32 v5, v5, v7, s5
    dd 0xbf880f9f    ; 07294: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 07298: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 072a0: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800044b    ; 072a8: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 072b0: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 072b8: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 072bc: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 072c4: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 072cc: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 072d0: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 072d8: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 072e0: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 072e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 072e8: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030108, 0x0607040d    ; 072f4: v_dual_cndmask_b32 v13, v7, v3, s5 :: v_dual_cndmask_b32 v6, v8, v4, s7
    dd 0xbf88ff87    ; 07300: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 07304: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 07308: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 07314: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 07318: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050403    ; 07324: s_xor_b32 s5, s3, s4
    dd 0xbf870482    ; 07328: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050d0102, 0x02050b03    ; 0732c: v_dual_cndmask_b32 v3, v3, v13, s5 :: v_dual_cndmask_b32 v2, v2, v11, s5
    dd 0xbf870002    ; 07338: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 0733c: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xbf880f9f    ; 07348: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000347    ; 0734c: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x06000247    ; 07354: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x09000547    ; 0735c: ds_bpermute_b32 v9, v71, v5
    dd 0xdacc0000, 0x08000447    ; 07364: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60002    ; 0736c: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 07370: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 07378: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07380: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 07384: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 0738c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07394: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 07398: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 0739c: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 073a8: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff83    ; 073b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 073b8: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249109, 0x07050109, 0x05080508    ; 073c4: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xbf870113    ; 073d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x0303010b, 0x02030203    ; 073d4: v_dual_cndmask_b32 v3, v6, v3, s3 :: v_dual_cndmask_b32 v2, v11, v2, s3
    dd 0xcf249107, 0x03040108, 0x05030504    ; 073e0: v_dual_cndmask_b32 v4, v7, v4, s3 :: v_dual_cndmask_b32 v5, v8, v5, s3
    dd 0xbf880f9f    ; 073ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 073f0: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 073f8: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x08000448    ; 07400: ds_bpermute_b32 v8, v72, v4
    dd 0xdacc0000, 0x09000548    ; 07408: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60002    ; 07410: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 07414: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 0741c: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07424: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 07428: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 07430: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07438: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 0743c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 07440: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 0744c: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 07458: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 0745c: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 07468: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080508    ; 0746c: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249106, 0x0203010b, 0x02020203    ; 07478: v_dual_cndmask_b32 v3, v6, v3, s2 :: v_dual_cndmask_b32 v2, v11, v2, s2
    dd 0xbf870002    ; 07484: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x02040108, 0x05020504    ; 07488: v_dual_cndmask_b32 v4, v7, v4, s2 :: v_dual_cndmask_b32 v5, v8, v5, s2
    dd 0xbf880f9f    ; 07494: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 07498: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 074a0: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x08000449    ; 074a8: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 074b0: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 074b8: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 074bc: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 074c4: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 074cc: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 074d0: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 074d8: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 074e0: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 074e4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 074e8: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 074f4: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 07500: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 07504: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 07510: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080508    ; 07514: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249106, 0x0103010b, 0x02010203    ; 07520: v_dual_cndmask_b32 v3, v6, v3, s1 :: v_dual_cndmask_b32 v2, v11, v2, s1
    dd 0xbf870002    ; 0752c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x01040108, 0x05010504    ; 07530: v_dual_cndmask_b32 v4, v7, v4, s1 :: v_dual_cndmask_b32 v5, v8, v5, s1
    dd 0xbf880f9f    ; 0753c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 07540: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 07548: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0800044a    ; 07550: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 07558: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 07560: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 07564: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 0756c: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07574: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 07578: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 07580: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07588: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 0758c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 07590: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 0759c: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 075a8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 075ac: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 075b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080508    ; 075bc: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249106, 0x0003010b, 0x02000203    ; 075c8: v_dual_cndmask_b32 v3, v6, v3, s0 :: v_dual_cndmask_b32 v2, v11, v2, s0
    dd 0xbf870002    ; 075d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x00040108, 0x05000504    ; 075d8: v_dual_cndmask_b32 v4, v7, v4, s0 :: v_dual_cndmask_b32 v5, v8, v5, s0
    dd 0xbf880f9f    ; 075e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 075e8: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 075f0: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0800044b    ; 075f8: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 07600: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 07608: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 0760c: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 07614: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0761c: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 07620: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 07628: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07630: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870123    ; 07634: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 07638: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xbf88ff87    ; 07644: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080406    ; 07648: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249107, 0x05030107, 0x03060308    ; 07654: v_dual_cndmask_b32 v8, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff83    ; 07660: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 07664: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xbf870113    ; 07670: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x040b0104, 0x04040602    ; 07674: v_dual_cndmask_b32 v2, v2, v11, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xcf249103, 0x04080105, 0x05040703    ; 07680: v_dual_cndmask_b32 v3, v3, v8, s4 :: v_dual_cndmask_b32 v5, v5, v7, s4
    dd 0xbf8700a1    ; 0768c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd4590004, 0x02020902    ; 07690: v_cmp_lt_u64_e64 s4, v[2:3], v[4:5]
    dd 0xd45c0005, 0x02020902    ; 07698: v_cmp_gt_u64_e64 s5, v[2:3], v[4:5]
    dd 0xcf249104, 0x04020104, 0x04050206    ; 076a0: v_dual_cndmask_b32 v6, v4, v2, s4 :: v_dual_cndmask_b32 v4, v4, v2, s5
    dd 0xcf249105, 0x04030105, 0x05050307    ; 076ac: v_dual_cndmask_b32 v7, v5, v3, s4 :: v_dual_cndmask_b32 v5, v5, v3, s5
    dd 0xbf870112    ; 076b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249104, 0x6a060106, 0x046a0402    ; 076bc: v_dual_cndmask_b32 v2, v4, v6, vcc_lo :: v_dual_cndmask_b32 v4, v6, v4, vcc_lo
    dd 0xcf249105, 0x6a070107, 0x056a0503    ; 076c8: v_dual_cndmask_b32 v3, v5, v7, vcc_lo :: v_dual_cndmask_b32 v5, v7, v5, vcc_lo
    dd 0xbf880f9f    ; 076d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000247    ; 076d8: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x08000447    ; 076e0: ds_bpermute_b32 v8, v71, v4
    dd 0xdacc0000, 0x07000347    ; 076e8: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x09000547    ; 076f0: ds_bpermute_b32 v9, v71, v5
    dd 0xbfc60001    ; 076f8: s_wait_dscnt 0x1
    dd 0xd4590004, 0x02020d02    ; 076fc: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 07704: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0770c: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 07710: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 07718: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 07720: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 07724: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020b    ; 07728: v_dual_cndmask_b32 v11, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0d040306    ; 07734: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v13, v7, v3, s4
    dd 0xbf88ff87    ; 07740: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 07744: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 07748: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 07754: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070507    ; 07758: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a03    ; 07764: s_xor_b32 s4, s3, vcc_lo
    dd 0xbf870482    ; 07768: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x040d0102, 0x02040b03    ; 0776c: v_dual_cndmask_b32 v3, v3, v13, s4 :: v_dual_cndmask_b32 v2, v2, v11, s4
    dd 0xbf870002    ; 07778: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x04070104, 0x04040605    ; 0777c: v_dual_cndmask_b32 v5, v5, v7, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xbf880f9f    ; 07788: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 0778c: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 07794: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 0779c: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 077a4: ds_bpermute_b32 v8, v72, v4
    dd 0xbfc60002    ; 077ac: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 077b0: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 077b8: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 077c0: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 077c4: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 077cc: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 077d4: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 077d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020b    ; 077dc: v_dual_cndmask_b32 v11, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0d040306    ; 077e8: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v13, v7, v3, s4
    dd 0xbf88ff83    ; 077f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 077f8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 077fc: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 07808: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a02    ; 07814: s_xor_b32 s4, s2, vcc_lo
    dd 0xbf870482    ; 07818: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x040d0102, 0x02040b03    ; 0781c: v_dual_cndmask_b32 v3, v3, v13, s4 :: v_dual_cndmask_b32 v2, v2, v11, s4
    dd 0xbf870002    ; 07828: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x04070104, 0x04040605    ; 0782c: v_dual_cndmask_b32 v5, v5, v7, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xbf880f9f    ; 07838: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 0783c: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 07844: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 0784c: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 07854: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 0785c: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 07860: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 07868: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07870: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 07874: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 0787c: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07884: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07888: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020b    ; 0788c: v_dual_cndmask_b32 v11, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0d040306    ; 07898: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v13, v7, v3, s4
    dd 0xbf88ff83    ; 078a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 078a8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 078ac: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 078b8: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a01    ; 078c4: s_xor_b32 s4, s1, vcc_lo
    dd 0xbf870482    ; 078c8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x040d0102, 0x02040b03    ; 078cc: v_dual_cndmask_b32 v3, v3, v13, s4 :: v_dual_cndmask_b32 v2, v2, v11, s4
    dd 0xbf870002    ; 078d8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x04070104, 0x04040605    ; 078dc: v_dual_cndmask_b32 v5, v5, v7, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xbf880f9f    ; 078e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 078ec: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 078f4: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 078fc: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 07904: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 0790c: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 07910: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 07918: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07920: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 07924: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 0792c: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07934: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07938: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020b    ; 0793c: v_dual_cndmask_b32 v11, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0d040306    ; 07948: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v13, v7, v3, s4
    dd 0xbf88ff83    ; 07954: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870143    ; 07958: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 0795c: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 07968: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a00    ; 07974: s_xor_b32 s4, s0, vcc_lo
    dd 0x8b057e0e    ; 07978: s_and_b32 s5, s14, exec_lo
    dd 0xcf249103, 0x040d0102, 0x02040b03    ; 0797c: v_dual_cndmask_b32 v3, v3, v13, s4 :: v_dual_cndmask_b32 v2, v2, v11, s4
    dd 0xbf870002    ; 07988: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x04060105, 0x07040706    ; 0798c: v_dual_cndmask_b32 v6, v4, v6, s4 :: v_dual_cndmask_b32 v7, v5, v7, s4
    dd 0xd44a0004, 0x02021881    ; 07998: v_cmp_eq_u32_e64 s4, 1, v12
    dd 0xbf880f9f    ; 079a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0500034b    ; 079a4: ds_bpermute_b32 v5, v75, v3
    dd 0xdacc0000, 0x0400024b    ; 079ac: ds_bpermute_b32 v4, v75, v2
    dd 0xdacc0000, 0x0800064b    ; 079b4: ds_bpermute_b32 v8, v75, v6
    dd 0xdacc0000, 0x0900074b    ; 079bc: ds_bpermute_b32 v9, v75, v7
    dd 0xbfa10021    ; 079c4: s_cbranch_scc0 33
    dd 0xbfc60000    ; 079c8: s_wait_dscnt 0x0
    dd 0xd4590005, 0x02021106    ; 079cc: v_cmp_lt_u64_e64 s5, v[6:7], v[8:9]
    dd 0xd45c0006, 0x02021106    ; 079d4: v_cmp_gt_u64_e64 s6, v[6:7], v[8:9]
    dd 0xd4590007, 0x02020902    ; 079dc: v_cmp_lt_u64_e64 s7, v[2:3], v[4:5]
    dd 0xd45c0008, 0x02020902    ; 079e4: v_cmp_gt_u64_e64 s8, v[2:3], v[4:5]
    dd 0x8d6a6a04    ; 079ec: s_xor_b32 vcc_lo, s4, vcc_lo
    dd 0xd646000b, 0x0429060f    ; 079f0: v_lshl_add_u32 v11, s15, 3, v10
    dd 0xcf249109, 0x05070108, 0x0d05060c    ; 079f8: v_dual_cndmask_b32 v12, v9, v7, s5 :: v_dual_cndmask_b32 v13, v8, v6, s5
    dd 0xbf88ff83    ; 07a04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06070108, 0x06060607    ; 07a08: v_dual_cndmask_b32 v7, v9, v7, s6 :: v_dual_cndmask_b32 v6, v8, v6, s6
    dd 0xcf249105, 0x07030104, 0x09070208    ; 07a14: v_dual_cndmask_b32 v8, v5, v3, s7 :: v_dual_cndmask_b32 v9, v4, v2, s7
    dd 0xcf249105, 0x08030104, 0x04080205    ; 07a20: v_dual_cndmask_b32 v5, v5, v3, s8 :: v_dual_cndmask_b32 v4, v4, v2, s8
    dd 0xbf870113    ; 07a2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca521907, 0x03021b06    ; 07a30: v_dual_cndmask_b32 v3, v7, v12 :: v_dual_cndmask_b32 v2, v6, v13
    dd 0xca521105, 0x05041304    ; 07a38: v_dual_cndmask_b32 v5, v5, v8 :: v_dual_cndmask_b32 v4, v4, v9
    dd 0xbf880f9f    ; 07a40: s_wait_alu depctr_va_vdst(0)
    dd 0xd9384828, 0x0002040b    ; 07a44: ds_store_2addr_b64 v11, v[4:5], v[2:3] offset0:40 offset1:72
    dd 0x8510810d    ; 07a4c: s_lshr_b32 s16, s13, 1
    dd 0xbf88ff83    ; 07a50: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e16020d    ; 07a54: v_mov_b32_e32 v11, s13
    dd 0xd44c0005, 0x02020010    ; 07a58: v_cmp_gt_u32_e64 s5, s16, v0
    dd 0xd646000a, 0x0429060f    ; 07a60: v_lshl_add_u32 v10, s15, 3, v10
    dd 0xb0110080    ; 07a68: s_movk_i32 s17, 0x80
    dd 0xbfa00004    ; 07a6c: s_branch 4
    dd 0x84118111    ; 07a70: s_lshl_b32 s17, s17, 1
    dd 0xbf870009    ; 07a74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0b0d11    ; 07a78: s_cmp_le_u32 s17, s13
    dd 0xbfa101d7    ; 07a7c: s_cbranch_scc0 471
    dd 0x85128111    ; 07a80: s_lshr_b32 s18, s17, 1
    dd 0xbfa00006    ; 07a84: s_branch 6
    dd 0x8c7e147e    ; 07a88: s_or_b32 exec_lo, exec_lo, s20
    dd 0xbe870082    ; 07a8c: s_mov_b32 s7, 2
    dd 0xbf870499    ; 07a90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85120712    ; 07a94: s_lshr_b32 s18, s18, s7
    dd 0xbf0ac012    ; 07a98: s_cmp_lt_u32 s18, 64
    dd 0xbfa200d2    ; 07a9c: s_cbranch_scc1 210
    dd 0xbfc60000    ; 07aa0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07aa4: s_barrier_signal -1
    dd 0xbe8600c1    ; 07aa8: s_mov_b32 s6, -1
    dd 0xbf0aff12, 0x00000080    ; 07aac: s_cmp_lt_u32 s18, 0x80
    dd 0xbf94ffff    ; 07ab4: s_barrier_wait 0xffff
    dd 0xbfa20004    ; 07ab8: s_cbranch_scc1 4
    dd 0xbe870081    ; 07abc: s_mov_b32 s7, 1
    dd 0x8b067e06    ; 07ac0: s_and_b32 s6, s6, exec_lo
    dd 0xbfa1fff2    ; 07ac4: s_cbranch_scc0 65522
    dd 0xbfa0003f    ; 07ac8: s_branch 63
    dd 0xbe872005    ; 07acc: s_and_saveexec_b32 s7, s5
    dd 0xbfa50038    ; 07ad0: s_cbranch_execz 56
    dd 0xbf88ff83    ; 07ad4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040300    ; 07ad8: v_mov_b32_e32 v2, v0
    dd 0x8108c112    ; 07adc: s_add_co_i32 s8, s18, -1
    dd 0xbe890080    ; 07ae0: s_mov_b32 s9, 0
    dd 0x818a1280    ; 07ae4: s_sub_co_i32 s10, 0, s18
    dd 0xbf870481    ; 07ae8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x3606040a    ; 07aec: v_and_b32_e32 v3, s10, v2
    dd 0x36100408    ; 07af0: v_and_b32_e32 v8, s8, v2
    dd 0xbe8600ff, 0x00000100    ; 07af4: s_mov_b32 s6, 0x100
    dd 0xbf870482    ; 07afc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411006, 0x00020081, 0x03000302    ; 07b00: v_dual_add_nc_u32 v2, s6, v2 :: v_dual_lshlrev_b32 v3, 1, v3
    dd 0xbf88ff87    ; 07b0c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870121    ; 07b10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x38081103    ; 07b14: v_or_b32_e32 v4, v3, v8
    dd 0xd6340103, 0x1c202303    ; 07b18: v_bitop3_b32 v3, v3, s17, v8 bitop3:0xc8
    dd 0x380a0812    ; 07b20: v_or_b32_e32 v5, s18, v4
    dd 0xbf88ff83    ; 07b24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 07b28: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf451083, 0x00050083, 0x0900040c    ; 07b2c: v_dual_lshlrev_b32 v12, 3, v5 :: v_dual_lshlrev_b32 v9, 3, v4
    dd 0xbf880f9f    ; 07b38: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x04000009    ; 07b3c: ds_load_b64 v[4:5], v9 offset:320
    dd 0xd9d80140, 0x0600000c    ; 07b44: ds_load_b64 v[6:7], v12 offset:320
    dd 0xbfc60000    ; 07b4c: s_wait_dscnt 0x0
    dd 0x7cb20d04    ; 07b50: v_cmp_lt_u64_e32 vcc_lo, v[4:5], v[6:7]
    dd 0xd45c0006, 0x02020d04    ; 07b54: v_cmp_gt_u64_e64 s6, v[4:5], v[6:7]
    dd 0xbf8701c1    ; 07b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x6a040106, 0x06060408    ; 07b60: v_dual_cndmask_b32 v8, v6, v4, vcc_lo :: v_dual_cndmask_b32 v6, v6, v4, s6
    dd 0xcf249107, 0x6a050107, 0x0706050d    ; 07b6c: v_dual_cndmask_b32 v13, v7, v5, vcc_lo :: v_dual_cndmask_b32 v7, v7, v5, s6
    dd 0x7c940680    ; 07b78: v_cmp_eq_u32_e32 vcc_lo, 0, v3
    dd 0xd44b0006, 0x02020410    ; 07b7c: v_cmp_le_u32_e64 s6, s16, v2
    dd 0xca520f0d, 0x05040d08    ; 07b84: v_dual_cndmask_b32 v5, v13, v7 :: v_dual_cndmask_b32 v4, v8, v6
    dd 0xca521b07, 0x07061106    ; 07b8c: v_dual_cndmask_b32 v7, v7, v13 :: v_dual_cndmask_b32 v6, v6, v8
    dd 0x8c090906    ; 07b94: s_or_b32 s9, s6, s9
    dd 0xbf880f9f    ; 07b98: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000409    ; 07b9c: ds_store_b64 v9, v[4:5] offset:320
    dd 0xd9340140, 0x0000060c    ; 07ba4: ds_store_b64 v12, v[6:7] offset:320
    dd 0x917e097e    ; 07bac: s_and_not1_b32 exec_lo, exec_lo, s9
    dd 0xbfa6ffcd    ; 07bb0: s_cbranch_execnz 65485
    dd 0x8c7e077e    ; 07bb4: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe860080    ; 07bb8: s_mov_b32 s6, 0
    dd 0xbe870081    ; 07bbc: s_mov_b32 s7, 1
    dd 0x8b067e06    ; 07bc0: s_and_b32 s6, s6, exec_lo
    dd 0xbfa1ffb2    ; 07bc4: s_cbranch_scc0 65458
    dd 0x7e0c050b    ; 07bc8: v_readfirstlane_b32 s6, v11
    dd 0xbe94007e    ; 07bcc: s_mov_b32 s20, exec_lo
    dd 0x85138206    ; 07bd0: s_lshr_b32 s19, s6, 2
    dd 0xbf870009    ; 07bd4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7d980013    ; 07bd8: v_cmpx_gt_u32_e32 s19, v0
    dd 0xbfa5ffaa    ; 07bdc: s_cbranch_execz 65450
    dd 0xbf88ff83    ; 07be0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040300    ; 07be4: v_mov_b32_e32 v2, v0
    dd 0x85158112    ; 07be8: s_lshr_b32 s21, s18, 1
    dd 0xbe9f0080    ; 07bec: s_mov_b32 s31, 0
    dd 0x811ec115    ; 07bf0: s_add_co_i32 s30, s21, -1
    dd 0x81a21580    ; 07bf4: s_sub_co_i32 s34, 0, s21
    dd 0xbf8700a9    ; 07bf8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36060422    ; 07bfc: v_and_b32_e32 v3, s34, v2
    dd 0xbf88ff87    ; 07c00: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf452082, 0x0003001e, 0x04400203    ; 07c04: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v4, s30, v2 bitop3:0x40
    dd 0xbe8600ff, 0x00000100    ; 07c10: s_mov_b32 s6, 0x100
    dd 0xbf870481    ; 07c18: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412006, 0x00020103, 0x05540402    ; 07c1c: v_dual_add_nc_u32 v2, s6, v2 :: v_dual_bitop2_b32 v5, v3, v4 bitop3:0x54
    dd 0xd6340103, 0x1c102303    ; 07c28: v_bitop3_b32 v3, v3, s17, v4 bitop3:0xc8
    dd 0xbf8701a2    ; 07c30: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7c960413    ; 07c34: v_cmp_le_u32_e32 vcc_lo, s19, v2
    dd 0xbf88ff83    ; 07c38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380c0a15    ; 07c3c: v_or_b32_e32 v6, s21, v5
    dd 0xcf452083, 0x00050012, 0x0454050e    ; 07c40: v_dual_lshlrev_b32 v14, 3, v5 :: v_dual_bitop2_b32 v4, s18, v5 bitop3:0x54
    dd 0x8c1f1f6a    ; 07c4c: s_or_b32 s31, vcc_lo, s31
    dd 0xbf870001    ; 07c50: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf452083, 0x00060015, 0x07540410    ; 07c54: v_dual_lshlrev_b32 v16, 3, v6 :: v_dual_bitop2_b32 v7, s21, v4 bitop3:0x54
    dd 0x301e0883    ; 07c60: v_lshlrev_b32_e32 v15, 3, v4
    dd 0xbf880f9f    ; 07c64: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x0400000e    ; 07c68: ds_load_b64 v[4:5], v14 offset:320
    dd 0x30220e83    ; 07c70: v_lshlrev_b32_e32 v17, 3, v7
    dd 0xbf880f9f    ; 07c74: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x0600000f    ; 07c78: ds_load_b64 v[6:7], v15 offset:320
    dd 0xd9d80140, 0x08000010    ; 07c80: ds_load_b64 v[8:9], v16 offset:320
    dd 0xd9d80140, 0x0c000011    ; 07c88: ds_load_b64 v[12:13], v17 offset:320
    dd 0xbfc60002    ; 07c90: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d04    ; 07c94: v_cmp_lt_u64_e64 s6, v[4:5], v[6:7]
    dd 0xd45c0007, 0x02020d04    ; 07c9c: v_cmp_gt_u64_e64 s7, v[4:5], v[6:7]
    dd 0xbfc60000    ; 07ca4: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021908    ; 07ca8: v_cmp_lt_u64_e64 s8, v[8:9], v[12:13]
    dd 0xd45c0009, 0x02021908    ; 07cb0: v_cmp_gt_u64_e64 s9, v[8:9], v[12:13]
    dd 0xbf870113    ; 07cb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x06040106, 0x06070412    ; 07cbc: v_dual_cndmask_b32 v18, v6, v4, s6 :: v_dual_cndmask_b32 v6, v6, v4, s7
    dd 0xcf24910c, 0x0808010c, 0x0c090813    ; 07cc8: v_dual_cndmask_b32 v19, v12, v8, s8 :: v_dual_cndmask_b32 v12, v12, v8, s9
    dd 0xcf249107, 0x06050107, 0x07070508    ; 07cd4: v_dual_cndmask_b32 v8, v7, v5, s6 :: v_dual_cndmask_b32 v7, v7, v5, s7
    dd 0xd44a0006, 0x02020680    ; 07ce0: v_cmp_eq_u32_e64 s6, 0, v3
    dd 0xcf24910d, 0x0809010d, 0x0d090903    ; 07ce8: v_dual_cndmask_b32 v3, v13, v9, s8 :: v_dual_cndmask_b32 v13, v13, v9, s9
    dd 0xbf870232    ; 07cf4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf249108, 0x06070112, 0x04060605    ; 07cf8: v_dual_cndmask_b32 v5, v8, v7, s6 :: v_dual_cndmask_b32 v4, v18, v6, s6
    dd 0xcf249107, 0x06080106, 0x06061207    ; 07d04: v_dual_cndmask_b32 v7, v7, v8, s6 :: v_dual_cndmask_b32 v6, v6, v18, s6
    dd 0xcf249113, 0x060c010c, 0x0c061308    ; 07d10: v_dual_cndmask_b32 v8, v19, v12, s6 :: v_dual_cndmask_b32 v12, v12, v19, s6
    dd 0xcf249103, 0x060d010d, 0x0d060309    ; 07d1c: v_dual_cndmask_b32 v9, v3, v13, s6 :: v_dual_cndmask_b32 v13, v13, v3, s6
    dd 0xbf8701a1    ; 07d28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xd4590007, 0x02021104    ; 07d2c: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 07d34: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd4590009, 0x02021906    ; 07d3c: v_cmp_lt_u64_e64 s9, v[6:7], v[12:13]
    dd 0xd45c000a, 0x02021906    ; 07d44: v_cmp_gt_u64_e64 s10, v[6:7], v[12:13]
    dd 0xbf870113    ; 07d4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249108, 0x07040108, 0x08080403    ; 07d50: v_dual_cndmask_b32 v3, v8, v4, s7 :: v_dual_cndmask_b32 v8, v8, v4, s8
    dd 0xcf24910c, 0x0906010c, 0x0c0a0612    ; 07d5c: v_dual_cndmask_b32 v18, v12, v6, s9 :: v_dual_cndmask_b32 v12, v12, v6, s10
    dd 0xcf24910d, 0x0907010d, 0x0d0a0713    ; 07d68: v_dual_cndmask_b32 v19, v13, v7, s9 :: v_dual_cndmask_b32 v13, v13, v7, s10
    dd 0xbf870193    ; 07d74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249103, 0x06080108, 0x06060304    ; 07d78: v_dual_cndmask_b32 v4, v3, v8, s6 :: v_dual_cndmask_b32 v6, v8, v3, s6
    dd 0xcf249112, 0x060c0109, 0x03070508    ; 07d84: v_dual_cndmask_b32 v8, v18, v12, s6 :: v_dual_cndmask_b32 v3, v9, v5, s7
    dd 0xcf249109, 0x0805010c, 0x0c061209    ; 07d90: v_dual_cndmask_b32 v9, v9, v5, s8 :: v_dual_cndmask_b32 v12, v12, v18, s6
    dd 0xbf870001    ; 07d9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249103, 0x06090109, 0x07060305    ; 07da0: v_dual_cndmask_b32 v5, v3, v9, s6 :: v_dual_cndmask_b32 v7, v9, v3, s6
    dd 0xcf249113, 0x060d010d, 0x0d061309    ; 07dac: v_dual_cndmask_b32 v9, v19, v13, s6 :: v_dual_cndmask_b32 v13, v13, v19, s6
    dd 0xbf880f9f    ; 07db8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x0000040e    ; 07dbc: ds_store_b64 v14, v[4:5] offset:320
    dd 0xd9340140, 0x00000610    ; 07dc4: ds_store_b64 v16, v[6:7] offset:320
    dd 0xd9340140, 0x0000080f    ; 07dcc: ds_store_b64 v15, v[8:9] offset:320
    dd 0xd9340140, 0x00000c11    ; 07dd4: ds_store_b64 v17, v[12:13] offset:320
    dd 0x917e1f7e    ; 07ddc: s_and_not1_b32 exec_lo, exec_lo, s31
    dd 0xbfa6ff85    ; 07de0: s_cbranch_execnz 65413
    dd 0xbfa0ff28    ; 07de4: s_branch 65320
    dd 0xbfc60000    ; 07de8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07dec: s_barrier_signal -1
    dd 0xbf88ff83    ; 07df0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a80    ; 07df4: v_mov_b64_e32 v[2:3], 0
    dd 0x7e083a80    ; 07df8: v_mov_b64_e32 v[4:5], 0
    dd 0x8b6a0e7e    ; 07dfc: s_and_b32 vcc_lo, exec_lo, s14
    dd 0xbf94ffff    ; 07e00: s_barrier_wait 0xffff
    dd 0xbfa30003    ; 07e04: s_cbranch_vccz 3
    dd 0xbf880f9f    ; 07e08: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x0400000a    ; 07e0c: ds_load_b64 v[4:5], v10 offset:320
    dd 0x8b067e0e    ; 07e14: s_and_b32 s6, s14, exec_lo
    dd 0xbfa10003    ; 07e18: s_cbranch_scc0 3
    dd 0xbf881f9f    ; 07e1c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9d80240, 0x0200000a    ; 07e20: ds_load_b64 v[2:3], v10 offset:576
    dd 0xbfc60000    ; 07e28: s_wait_dscnt 0x0
    dd 0x7cb20504    ; 07e2c: v_cmp_lt_u64_e32 vcc_lo, v[4:5], v[2:3]
    dd 0xd45c0006, 0x02020504    ; 07e30: v_cmp_gt_u64_e64 s6, v[4:5], v[2:3]
    dd 0xbf88ff83    ; 07e38: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700c1    ; 07e3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf249102, 0x6a040102, 0x04060406    ; 07e40: v_dual_cndmask_b32 v6, v2, v4, vcc_lo :: v_dual_cndmask_b32 v4, v2, v4, s6
    dd 0xcf249103, 0x6a050103, 0x05060507    ; 07e4c: v_dual_cndmask_b32 v7, v3, v5, vcc_lo :: v_dual_cndmask_b32 v5, v3, v5, s6
    dd 0x8b060f11    ; 07e58: s_and_b32 s6, s17, s15
    dd 0x986a80c1    ; 07e5c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca520d04, 0x02020f05    ; 07e60: v_dual_cndmask_b32 v2, v4, v6 :: v_dual_cndmask_b32 v3, v5, v7
    dd 0xca520b07, 0x05040906    ; 07e68: v_dual_cndmask_b32 v5, v7, v5 :: v_dual_cndmask_b32 v4, v6, v4
    dd 0xbf880f9f    ; 07e70: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000247    ; 07e74: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x07000347    ; 07e7c: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x09000547    ; 07e84: ds_bpermute_b32 v9, v71, v5
    dd 0xdacc0000, 0x08000447    ; 07e8c: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60002    ; 07e94: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07e98: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07ea0: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07ea8: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07eac: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07eb4: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 07ebc: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 07ec0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020c    ; 07ec4: v_dual_cndmask_b32 v12, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0d060306    ; 07ed0: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v13, v7, v3, s6
    dd 0xbf88ff83    ; 07edc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07ee0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07ee4: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07ef0: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a03    ; 07efc: s_xor_b32 s6, s3, vcc_lo
    dd 0xbf870482    ; 07f00: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060d0102, 0x02060c03    ; 07f04: v_dual_cndmask_b32 v3, v3, v13, s6 :: v_dual_cndmask_b32 v2, v2, v12, s6
    dd 0xbf870002    ; 07f10: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x06070104, 0x04060605    ; 07f14: v_dual_cndmask_b32 v5, v5, v7, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 07f20: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 07f24: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 07f2c: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 07f34: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 07f3c: ds_bpermute_b32 v8, v72, v4
    dd 0xbfc60002    ; 07f44: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07f48: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07f50: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07f58: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07f5c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07f64: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07f6c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07f70: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020c    ; 07f74: v_dual_cndmask_b32 v12, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0d060306    ; 07f80: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v13, v7, v3, s6
    dd 0xbf88ff83    ; 07f8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07f90: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07f94: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07fa0: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a02    ; 07fac: s_xor_b32 s6, s2, vcc_lo
    dd 0xbf870482    ; 07fb0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060d0102, 0x02060c03    ; 07fb4: v_dual_cndmask_b32 v3, v3, v13, s6 :: v_dual_cndmask_b32 v2, v2, v12, s6
    dd 0xbf870002    ; 07fc0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x06070104, 0x04060605    ; 07fc4: v_dual_cndmask_b32 v5, v5, v7, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 07fd0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 07fd4: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 07fdc: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 07fe4: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 07fec: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 07ff4: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07ff8: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 08000: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 08008: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 0800c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 08014: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0801c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 08020: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020c    ; 08024: v_dual_cndmask_b32 v12, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0d060306    ; 08030: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v13, v7, v3, s6
    dd 0xbf88ff83    ; 0803c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 08040: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 08044: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 08050: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a01    ; 0805c: s_xor_b32 s6, s1, vcc_lo
    dd 0xbf870482    ; 08060: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060d0102, 0x02060c03    ; 08064: v_dual_cndmask_b32 v3, v3, v13, s6 :: v_dual_cndmask_b32 v2, v2, v12, s6
    dd 0xbf870002    ; 08070: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x06070104, 0x04060605    ; 08074: v_dual_cndmask_b32 v5, v5, v7, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 08080: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 08084: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 0808c: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 08094: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 0809c: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 080a4: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 080a8: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 080b0: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 080b8: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 080bc: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 080c4: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 080cc: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 080d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020c    ; 080d4: v_dual_cndmask_b32 v12, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0d060306    ; 080e0: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v13, v7, v3, s6
    dd 0xbf88ff83    ; 080ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 080f0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 080f4: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 08100: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a00    ; 0810c: s_xor_b32 s6, s0, vcc_lo
    dd 0xbf870482    ; 08110: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060d0102, 0x02060c03    ; 08114: v_dual_cndmask_b32 v3, v3, v13, s6 :: v_dual_cndmask_b32 v2, v2, v12, s6
    dd 0xbf870002    ; 08120: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x06060105, 0x07060706    ; 08124: v_dual_cndmask_b32 v6, v4, v6, s6 :: v_dual_cndmask_b32 v7, v5, v7, s6
    dd 0x8b067e0e    ; 08130: s_and_b32 s6, s14, exec_lo
    dd 0xbf880f9f    ; 08134: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0500034b    ; 08138: ds_bpermute_b32 v5, v75, v3
    dd 0xdacc0000, 0x0400024b    ; 08140: ds_bpermute_b32 v4, v75, v2
    dd 0xdacc0000, 0x0800064b    ; 08148: ds_bpermute_b32 v8, v75, v6
    dd 0xdacc0000, 0x0900074b    ; 08150: ds_bpermute_b32 v9, v75, v7
    dd 0xbfa1fe45    ; 08158: s_cbranch_scc0 65093
    dd 0xbfc60000    ; 0815c: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021106    ; 08160: v_cmp_lt_u64_e64 s6, v[6:7], v[8:9]
    dd 0xd45c0007, 0x02021106    ; 08168: v_cmp_gt_u64_e64 s7, v[6:7], v[8:9]
    dd 0xd4590008, 0x02020902    ; 08170: v_cmp_lt_u64_e64 s8, v[2:3], v[4:5]
    dd 0xd45c0009, 0x02020902    ; 08178: v_cmp_gt_u64_e64 s9, v[2:3], v[4:5]
    dd 0x8d6a046a    ; 08180: s_xor_b32 vcc_lo, vcc_lo, s4
    dd 0xbf88ff83    ; 08184: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06070109, 0x0707070c    ; 08188: v_dual_cndmask_b32 v12, v9, v7, s6 :: v_dual_cndmask_b32 v7, v9, v7, s7
    dd 0xcf249108, 0x06060108, 0x06070609    ; 08194: v_dual_cndmask_b32 v9, v8, v6, s6 :: v_dual_cndmask_b32 v6, v8, v6, s7
    dd 0xcf249105, 0x08030104, 0x0d080208    ; 081a0: v_dual_cndmask_b32 v8, v5, v3, s8 :: v_dual_cndmask_b32 v13, v4, v2, s8
    dd 0xcf249105, 0x09030104, 0x04090205    ; 081ac: v_dual_cndmask_b32 v5, v5, v3, s9 :: v_dual_cndmask_b32 v4, v4, v2, s9
    dd 0xbf870113    ; 081b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca521907, 0x03021306    ; 081bc: v_dual_cndmask_b32 v3, v7, v12 :: v_dual_cndmask_b32 v2, v6, v9
    dd 0xca521105, 0x05041b04    ; 081c4: v_dual_cndmask_b32 v5, v5, v8 :: v_dual_cndmask_b32 v4, v4, v13
    dd 0xbf880f9f    ; 081cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9384828, 0x0002040a    ; 081d0: ds_store_2addr_b64 v10, v[4:5], v[2:3] offset0:40 offset1:72
    dd 0xbfa0fe25    ; 081d8: s_branch 65061
    dd 0xbfc60000    ; 081dc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 081e0: s_barrier_signal -1
    dd 0xbe80007e    ; 081e4: s_mov_b32 s0, exec_lo
    dd 0xbf94ffff    ; 081e8: s_barrier_wait 0xffff
    dd 0x7d98000b    ; 081ec: v_cmpx_gt_u32_e32 s11, v0
    dd 0xbfa5001b    ; 081f0: s_cbranch_execz 27
    dd 0xd6460001, 0x0405040c    ; 081f4: v_lshl_add_u32 v1, s12, 2, v1
    dd 0xbf88ff83    ; 081fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220100, 0x03020083    ; 08200: v_dual_mov_b32 v3, v0 :: v_dual_lshlrev_b32 v2, 3, v0
    dd 0xbe810080    ; 08208: s_mov_b32 s1, 0
    dd 0xbf880f9f    ; 0820c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80140, 0x04000002    ; 08210: ds_load_b32 v4, v2 offset:320
    dd 0x4a0606ff, 0x00000100    ; 08218: v_add_nc_u32_e32 v3, 0x100, v3
    dd 0xbf88ff83    ; 08220: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0404ff, 0x00000800    ; 08224: v_add_nc_u32_e32 v2, 0x800, v2
    dd 0xbf870002    ; 0822c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7c96060b    ; 08230: v_cmp_le_u32_e32 vcc_lo, s11, v3
    dd 0x8c01016a    ; 08234: s_or_b32 s1, vcc_lo, s1
    dd 0xbfc60000    ; 08238: s_wait_dscnt 0x0
    dd 0x7e086f04    ; 0823c: v_not_b32_e32 v4, v4
    dd 0xbf880f9f    ; 08240: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000401    ; 08244: ds_store_b32 v1, v4 offset:4416
    dd 0xbf88ff83    ; 0824c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0202ff, 0x00000400    ; 08250: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0x917e017e    ; 08258: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffeb    ; 0825c: s_cbranch_execnz 65515
    dd 0x8c7e007e    ; 08260: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 08264: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08268: s_barrier_signal -1
    dd 0x7e040500    ; 0826c: v_readfirstlane_b32 s2, v0
    dd 0x851e873d    ; 08270: s_lshr_b32 s30, s61, 7
    dd 0xbea40080    ; 08274: s_mov_b32 s36, 0
    dd 0x8100871e    ; 08278: s_add_co_i32 s0, s30, 7
    dd 0x851f8502    ; 0827c: s_lshr_b32 s31, s2, 5
    dd 0x85228300    ; 08280: s_lshr_b32 s34, s0, 3
    dd 0x9823c180    ; 08284: s_cselect_b32 s35, 0, -1
    dd 0xbf870009    ; 08288: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a237e    ; 0828c: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbf94ffff    ; 08290: s_barrier_wait 0xffff
    dd 0xbfa403ca    ; 08294: s_cbranch_vccnz 970
    dd 0xbf88ff83    ; 08298: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020088    ; 0829c: v_and_b32_e32 v1, 8, v0
    dd 0x36040084    ; 082a0: v_and_b32_e32 v2, 4, v0
    dd 0x36060082    ; 082a4: v_and_b32_e32 v3, 2, v0
    dd 0x7c928a8f    ; 082a8: v_cmp_lt_u32_e32 vcc_lo, 15, v69
    dd 0xbf0c8502    ; 082ac: s_bitcmp0_b32 s2, 5
    dd 0xd44d0000, 0x02020280    ; 082b0: v_cmp_ne_u32_e64 s0, 0, v1
    dd 0x36020081    ; 082b8: v_and_b32_e32 v1, 1, v0
    dd 0xd44a0013, 0x02020480    ; 082bc: v_cmp_eq_u32_e64 s19, 0, v2
    dd 0xd44d0001, 0x02020480    ; 082c4: v_cmp_ne_u32_e64 s1, 0, v2
    dd 0xd44a0014, 0x02020680    ; 082cc: v_cmp_eq_u32_e64 s20, 0, v3
    dd 0xd44d0002, 0x02020680    ; 082d4: v_cmp_ne_u32_e64 s2, 0, v3
    dd 0xd44a0004, 0x02020281    ; 082dc: v_cmp_eq_u32_e64 s4, 1, v1
    dd 0xd44a0007, 0x02020280    ; 082e4: v_cmp_eq_u32_e64 s7, 0, v1
    dd 0x36020090    ; 082ec: v_and_b32_e32 v1, 16, v0
    dd 0x980380c1    ; 082f0: s_cselect_b32 s3, -1, 0
    dd 0x8d0c1401    ; 082f4: s_xor_b32 s12, s1, s20
    dd 0x8d05036a    ; 082f8: s_xor_b32 s5, vcc_lo, s3
    dd 0x8d060300    ; 082fc: s_xor_b32 s6, s0, s3
    dd 0xd44d000d, 0x02020280    ; 08300: v_cmp_ne_u32_e64 s13, 0, v1
    dd 0x8d080301    ; 08308: s_xor_b32 s8, s1, s3
    dd 0x8d090302    ; 0830c: s_xor_b32 s9, s2, s3
    dd 0x8d0a0403    ; 08310: s_xor_b32 s10, s3, s4
    dd 0x8d0b0702    ; 08314: s_xor_b32 s11, s2, s7
    dd 0x8d0e0701    ; 08318: s_xor_b32 s14, s1, s7
    dd 0x8d0f1300    ; 0831c: s_xor_b32 s15, s0, s19
    dd 0x8d101400    ; 08320: s_xor_b32 s16, s0, s20
    dd 0x8d110700    ; 08324: s_xor_b32 s17, s0, s7
    dd 0x8d120d00    ; 08328: s_xor_b32 s18, s0, s13
    dd 0x8d13130d    ; 0832c: s_xor_b32 s19, s13, s19
    dd 0x8d14140d    ; 08330: s_xor_b32 s20, s13, s20
    dd 0x8d15070d    ; 08334: s_xor_b32 s21, s13, s7
    dd 0xbfa00004    ; 08338: s_branch 4
    dd 0x81248124    ; 0833c: s_add_co_i32 s36, s36, 1
    dd 0xbf870009    ; 08340: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf062224    ; 08344: s_cmp_eq_u32 s36, s34
    dd 0xbfa2039d    ; 08348: s_cbranch_scc1 925
    dd 0x84258324    ; 0834c: s_lshl_b32 s37, s36, 3
    dd 0xbf88ff83    ; 08350: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02000080    ; 08354: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v1, 0
    dd 0x8c271f25    ; 0835c: s_or_b32 s39, s37, s31
    dd 0xbf870009    ; 08360: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a1e27    ; 08364: s_cmp_lt_u32 s39, s30
    dd 0x982680c1    ; 08368: s_cselect_b32 s38, -1, 0
    dd 0x84258727    ; 0836c: s_lshl_b32 s37, s39, 7
    dd 0xbf091e27    ; 08370: s_cmp_ge_u32 s39, s30
    dd 0xbfa10379    ; 08374: s_cbranch_scc0 889
    dd 0x8b277e26    ; 08378: s_and_b32 s39, s38, exec_lo
    dd 0xbfa2037e    ; 0837c: s_cbranch_scc1 894
    dd 0xbfc60003    ; 08380: s_wait_dscnt 0x3
    dd 0xca100080, 0x04020080    ; 08384: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v3, 0
    dd 0x8b277e26    ; 0838c: s_and_b32 s39, s38, exec_lo
    dd 0xbfa20383    ; 08390: s_cbranch_scc1 899
    dd 0x8b277e26    ; 08394: s_and_b32 s39, s38, exec_lo
    dd 0xbfa10005    ; 08398: s_cbranch_scc0 5
    dd 0xd6460004, 0x05190425    ; 0839c: v_lshl_add_u32 v4, s37, 2, v70
    dd 0xbf880f9f    ; 083a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d812c0, 0x04000004    ; 083a8: ds_load_b32 v4, v4 offset:4800
    dd 0xbfc60000    ; 083b0: s_wait_dscnt 0x0
    dd 0xbf881f9f    ; 083b4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500014b    ; 083b8: ds_bpermute_b32 v5, v75, v1
    dd 0xbf880f9f    ; 083c0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600044b    ; 083c4: ds_bpermute_b32 v6, v75, v4
    dd 0xdacc0000, 0x0700034b    ; 083cc: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800024b    ; 083d4: ds_bpermute_b32 v8, v75, v2
    dd 0x8b267e26    ; 083dc: s_and_b32 s38, s38, exec_lo
    dd 0xbfc60003    ; 083e0: s_wait_dscnt 0x3
    dd 0x26120b01    ; 083e4: v_min_u32_e32 v9, v1, v5
    dd 0xbfc60002    ; 083e8: s_wait_dscnt 0x2
    dd 0x26140d04    ; 083ec: v_min_u32_e32 v10, v4, v6
    dd 0xbf88ff8b    ; 083f0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080d04    ; 083f4: v_max_u32_e32 v4, v4, v6
    dd 0xbfc60001    ; 083f8: s_wait_dscnt 0x1
    dd 0x260c0f03    ; 083fc: v_min_u32_e32 v6, v3, v7
    dd 0xbf88ff87    ; 08400: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060f03    ; 08404: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60000    ; 08408: s_wait_dscnt 0x0
    dd 0x260e1102    ; 0840c: v_min_u32_e32 v7, v2, v8
    dd 0xbf88ff83    ; 08410: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041102    ; 08414: v_max_u32_e32 v2, v2, v8
    dd 0x28020b01    ; 08418: v_max_u32_e32 v1, v1, v5
    dd 0xd5010004, 0x002e1504    ; 0841c: v_cndmask_b32_e64 v4, v4, v10, s11
    dd 0xbf870193    ; 08424: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249103, 0x0b060102, 0x020b0703    ; 08428: v_dual_cndmask_b32 v3, v3, v6, s11 :: v_dual_cndmask_b32 v2, v2, v7, s11
    dd 0xd5010001, 0x002e1301    ; 08434: v_cndmask_b32_e64 v1, v1, v9, s11
    dd 0xbf882f9f    ; 0843c: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x0500044a    ; 08440: ds_bpermute_b32 v5, v74, v4
    dd 0xbf881f9f    ; 08448: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600034a    ; 0844c: ds_bpermute_b32 v6, v74, v3
    dd 0xdacc0000, 0x0700024a    ; 08454: ds_bpermute_b32 v7, v74, v2
    dd 0xbf880f9f    ; 0845c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800014a    ; 08460: ds_bpermute_b32 v8, v74, v1
    dd 0xbfc60003    ; 08468: s_wait_dscnt 0x3
    dd 0x26120b04    ; 0846c: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08470: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08474: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08478: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 0847c: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 08480: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 08484: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 08488: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 0848c: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08490: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 08494: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08498: s_wait_dscnt 0x0
    dd 0x260e1101    ; 0849c: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 084a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 084a4: v_max_u32_e32 v1, v1, v8
    dd 0xd5010004, 0x00321304    ; 084a8: v_cndmask_b32_e64 v4, v4, v9, s12
    dd 0xcf249103, 0x0c050102, 0x020c0603    ; 084b0: v_dual_cndmask_b32 v3, v3, v5, s12 :: v_dual_cndmask_b32 v2, v2, v6, s12
    dd 0xbf870003    ; 084bc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x00320f01    ; 084c0: v_cndmask_b32_e64 v1, v1, v7, s12
    dd 0xbf881f9f    ; 084c8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500044b    ; 084cc: ds_bpermute_b32 v5, v75, v4
    dd 0xdacc0000, 0x0600034b    ; 084d4: ds_bpermute_b32 v6, v75, v3
    dd 0xbf880f9f    ; 084dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700024b    ; 084e0: ds_bpermute_b32 v7, v75, v2
    dd 0xdacc0000, 0x0800014b    ; 084e8: ds_bpermute_b32 v8, v75, v1
    dd 0xbfc60003    ; 084f0: s_wait_dscnt 0x3
    dd 0x26120b04    ; 084f4: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 084f8: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 084fc: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08500: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 08504: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 08508: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 0850c: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 08510: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08514: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08518: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 0851c: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08520: s_wait_dscnt 0x0
    dd 0x260e1101    ; 08524: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 08528: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 0852c: v_max_u32_e32 v1, v1, v8
    dd 0xd5010004, 0x003a1304    ; 08530: v_cndmask_b32_e64 v4, v4, v9, s14
    dd 0xcf249103, 0x0e050102, 0x020e0603    ; 08538: v_dual_cndmask_b32 v3, v3, v5, s14 :: v_dual_cndmask_b32 v2, v2, v6, s14
    dd 0xbf870003    ; 08544: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x003a0f01    ; 08548: v_cndmask_b32_e64 v1, v1, v7, s14
    dd 0xbf881f9f    ; 08550: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x05000449    ; 08554: ds_bpermute_b32 v5, v73, v4
    dd 0xdacc0000, 0x06000349    ; 0855c: ds_bpermute_b32 v6, v73, v3
    dd 0xbf880f9f    ; 08564: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000249    ; 08568: ds_bpermute_b32 v7, v73, v2
    dd 0xdacc0000, 0x08000149    ; 08570: ds_bpermute_b32 v8, v73, v1
    dd 0xbfc60003    ; 08578: s_wait_dscnt 0x3
    dd 0x26120b04    ; 0857c: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08580: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08584: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08588: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 0858c: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 08590: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 08594: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 08598: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 0859c: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 085a0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 085a4: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 085a8: s_wait_dscnt 0x0
    dd 0x260e1101    ; 085ac: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 085b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 085b4: v_max_u32_e32 v1, v1, v8
    dd 0xd5010004, 0x003e1304    ; 085b8: v_cndmask_b32_e64 v4, v4, v9, s15
    dd 0xcf249103, 0x0f050102, 0x020f0603    ; 085c0: v_dual_cndmask_b32 v3, v3, v5, s15 :: v_dual_cndmask_b32 v2, v2, v6, s15
    dd 0xbf870003    ; 085cc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x003e0f01    ; 085d0: v_cndmask_b32_e64 v1, v1, v7, s15
    dd 0xbf881f9f    ; 085d8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500044a    ; 085dc: ds_bpermute_b32 v5, v74, v4
    dd 0xdacc0000, 0x0600034a    ; 085e4: ds_bpermute_b32 v6, v74, v3
    dd 0xbf880f9f    ; 085ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700024a    ; 085f0: ds_bpermute_b32 v7, v74, v2
    dd 0xdacc0000, 0x0800014a    ; 085f8: ds_bpermute_b32 v8, v74, v1
    dd 0xbfc60003    ; 08600: s_wait_dscnt 0x3
    dd 0x26120b04    ; 08604: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08608: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 0860c: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08610: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 08614: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 08618: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 0861c: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 08620: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08624: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08628: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 0862c: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08630: s_wait_dscnt 0x0
    dd 0x260e1101    ; 08634: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 08638: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 0863c: v_max_u32_e32 v1, v1, v8
    dd 0xd5010004, 0x00421304    ; 08640: v_cndmask_b32_e64 v4, v4, v9, s16
    dd 0xcf249103, 0x10050102, 0x02100603    ; 08648: v_dual_cndmask_b32 v3, v3, v5, s16 :: v_dual_cndmask_b32 v2, v2, v6, s16
    dd 0xbf870003    ; 08654: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x00420f01    ; 08658: v_cndmask_b32_e64 v1, v1, v7, s16
    dd 0xbf881f9f    ; 08660: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500044b    ; 08664: ds_bpermute_b32 v5, v75, v4
    dd 0xdacc0000, 0x0600034b    ; 0866c: ds_bpermute_b32 v6, v75, v3
    dd 0xbf880f9f    ; 08674: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700024b    ; 08678: ds_bpermute_b32 v7, v75, v2
    dd 0xdacc0000, 0x0800014b    ; 08680: ds_bpermute_b32 v8, v75, v1
    dd 0xbfc60003    ; 08688: s_wait_dscnt 0x3
    dd 0x26120b04    ; 0868c: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08690: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08694: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08698: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 0869c: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 086a0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 086a4: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 086a8: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 086ac: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 086b0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 086b4: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 086b8: s_wait_dscnt 0x0
    dd 0x260e1101    ; 086bc: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 086c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 086c4: v_max_u32_e32 v1, v1, v8
    dd 0xd5010004, 0x00461304    ; 086c8: v_cndmask_b32_e64 v4, v4, v9, s17
    dd 0xcf249103, 0x11050102, 0x02110603    ; 086d0: v_dual_cndmask_b32 v3, v3, v5, s17 :: v_dual_cndmask_b32 v2, v2, v6, s17
    dd 0xbf870003    ; 086dc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x00460f01    ; 086e0: v_cndmask_b32_e64 v1, v1, v7, s17
    dd 0xbf881f9f    ; 086e8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x05000448    ; 086ec: ds_bpermute_b32 v5, v72, v4
    dd 0xdacc0000, 0x06000348    ; 086f4: ds_bpermute_b32 v6, v72, v3
    dd 0xbf880f9f    ; 086fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000248    ; 08700: ds_bpermute_b32 v7, v72, v2
    dd 0xdacc0000, 0x08000148    ; 08708: ds_bpermute_b32 v8, v72, v1
    dd 0xbfc60003    ; 08710: s_wait_dscnt 0x3
    dd 0x26120b04    ; 08714: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08718: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 0871c: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08720: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 08724: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 08728: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 0872c: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 08730: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08734: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08738: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 0873c: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08740: s_wait_dscnt 0x0
    dd 0x260e1101    ; 08744: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 08748: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 0874c: v_max_u32_e32 v1, v1, v8
    dd 0xd5010004, 0x004a0909    ; 08750: v_cndmask_b32_e64 v4, v9, v4, s18
    dd 0xcf249105, 0x12030106, 0x02120203    ; 08758: v_dual_cndmask_b32 v3, v5, v3, s18 :: v_dual_cndmask_b32 v2, v6, v2, s18
    dd 0xbf870003    ; 08764: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x004a0307    ; 08768: v_cndmask_b32_e64 v1, v7, v1, s18
    dd 0xbf881f9f    ; 08770: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x05000449    ; 08774: ds_bpermute_b32 v5, v73, v4
    dd 0xdacc0000, 0x06000349    ; 0877c: ds_bpermute_b32 v6, v73, v3
    dd 0xbf880f9f    ; 08784: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000249    ; 08788: ds_bpermute_b32 v7, v73, v2
    dd 0xdacc0000, 0x08000149    ; 08790: ds_bpermute_b32 v8, v73, v1
    dd 0xbfc60003    ; 08798: s_wait_dscnt 0x3
    dd 0x26120b04    ; 0879c: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 087a0: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 087a4: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 087a8: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 087ac: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 087b0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 087b4: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 087b8: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 087bc: v_min_u32_e32 v6, v2, v7
    dd 0xbfc60000    ; 087c0: s_wait_dscnt 0x0
    dd 0x26141101    ; 087c4: v_min_u32_e32 v10, v1, v8
    dd 0xbf88ff83    ; 087c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 087cc: v_max_u32_e32 v1, v1, v8
    dd 0x28040f02    ; 087d0: v_max_u32_e32 v2, v2, v7
    dd 0xd5010004, 0x004e1304    ; 087d4: v_cndmask_b32_e64 v4, v4, v9, s19
    dd 0xbf870193    ; 087dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249103, 0x13050101, 0x01130a03    ; 087e0: v_dual_cndmask_b32 v3, v3, v5, s19 :: v_dual_cndmask_b32 v1, v1, v10, s19
    dd 0xd5010002, 0x004e0d02    ; 087ec: v_cndmask_b32_e64 v2, v2, v6, s19
    dd 0xbf881f9f    ; 087f4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500044a    ; 087f8: ds_bpermute_b32 v5, v74, v4
    dd 0xbf880f9f    ; 08800: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600034a    ; 08804: ds_bpermute_b32 v6, v74, v3
    dd 0xdacc0000, 0x0700014a    ; 0880c: ds_bpermute_b32 v7, v74, v1
    dd 0xdacc0000, 0x0800024a    ; 08814: ds_bpermute_b32 v8, v74, v2
    dd 0xbfc60003    ; 0881c: s_wait_dscnt 0x3
    dd 0x26120b04    ; 08820: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08824: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08828: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 0882c: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 08830: v_min_u32_e32 v5, v3, v6
    dd 0xbfc60001    ; 08834: s_wait_dscnt 0x1
    dd 0x26140f01    ; 08838: v_min_u32_e32 v10, v1, v7
    dd 0xbf88ff87    ; 0883c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28020f01    ; 08840: v_max_u32_e32 v1, v1, v7
    dd 0xbfc60000    ; 08844: s_wait_dscnt 0x0
    dd 0x260e1102    ; 08848: v_min_u32_e32 v7, v2, v8
    dd 0xbf88ff83    ; 0884c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041102    ; 08850: v_max_u32_e32 v2, v2, v8
    dd 0x28060d03    ; 08854: v_max_u32_e32 v3, v3, v6
    dd 0xcf249104, 0x14090101, 0x01140a04    ; 08858: v_dual_cndmask_b32 v4, v4, v9, s20 :: v_dual_cndmask_b32 v1, v1, v10, s20
    dd 0xbf870002    ; 08864: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249102, 0x14070103, 0x03140502    ; 08868: v_dual_cndmask_b32 v2, v2, v7, s20 :: v_dual_cndmask_b32 v3, v3, v5, s20
    dd 0xbf880f9f    ; 08874: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0500044b    ; 08878: ds_bpermute_b32 v5, v75, v4
    dd 0xdacc0000, 0x0600014b    ; 08880: ds_bpermute_b32 v6, v75, v1
    dd 0xdacc0000, 0x0700024b    ; 08888: ds_bpermute_b32 v7, v75, v2
    dd 0xdacc0000, 0x0800034b    ; 08890: ds_bpermute_b32 v8, v75, v3
    dd 0xbfc60003    ; 08898: s_wait_dscnt 0x3
    dd 0x26120b04    ; 0889c: v_min_u32_e32 v9, v4, v5
    dd 0xbfc60002    ; 088a0: s_wait_dscnt 0x2
    dd 0x26140d01    ; 088a4: v_min_u32_e32 v10, v1, v6
    dd 0xbf88ff8b    ; 088a8: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28020d01    ; 088ac: v_max_u32_e32 v1, v1, v6
    dd 0xbfc60001    ; 088b0: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 088b4: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 088b8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 088bc: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 088c0: s_wait_dscnt 0x0
    dd 0x260e1103    ; 088c4: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff83    ; 088c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061103    ; 088cc: v_max_u32_e32 v3, v3, v8
    dd 0x28080b04    ; 088d0: v_max_u32_e32 v4, v4, v5
    dd 0xd5010001, 0x00561501    ; 088d4: v_cndmask_b32_e64 v1, v1, v10, s21
    dd 0xbf870193    ; 088dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249102, 0x15060103, 0x03150702    ; 088e0: v_dual_cndmask_b32 v2, v2, v6, s21 :: v_dual_cndmask_b32 v3, v3, v7, s21
    dd 0xd5010004, 0x00561304    ; 088ec: v_cndmask_b32_e64 v4, v4, v9, s21
    dd 0xbf882f9f    ; 088f4: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x05000147    ; 088f8: ds_bpermute_b32 v5, v71, v1
    dd 0xbf881f9f    ; 08900: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000247    ; 08904: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x07000347    ; 0890c: ds_bpermute_b32 v7, v71, v3
    dd 0xbf880f9f    ; 08914: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000447    ; 08918: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60003    ; 08920: s_wait_dscnt 0x3
    dd 0x26120b01    ; 08924: v_min_u32_e32 v9, v1, v5
    dd 0xbf88ff8f    ; 08928: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28020b01    ; 0892c: v_max_u32_e32 v1, v1, v5
    dd 0xbfc60002    ; 08930: s_wait_dscnt 0x2
    dd 0x280a0d02    ; 08934: v_max_u32_e32 v5, v2, v6
    dd 0xbf88ff8b    ; 08938: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26040d02    ; 0893c: v_min_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 08940: s_wait_dscnt 0x1
    dd 0x260c0f03    ; 08944: v_min_u32_e32 v6, v3, v7
    dd 0xbf88ff87    ; 08948: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060f03    ; 0894c: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60000    ; 08950: s_wait_dscnt 0x0
    dd 0x280e1104    ; 08954: v_max_u32_e32 v7, v4, v8
    dd 0xbf88ff83    ; 08958: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26081104    ; 0895c: v_min_u32_e32 v4, v4, v8
    dd 0xd5010001, 0x00360309    ; 08960: v_cndmask_b32_e64 v1, v9, v1, s13
    dd 0xcf249105, 0x0d020106, 0x030d0302    ; 08968: v_dual_cndmask_b32 v2, v5, v2, s13 :: v_dual_cndmask_b32 v3, v6, v3, s13
    dd 0xbf870003    ; 08974: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x00360907    ; 08978: v_cndmask_b32_e64 v4, v7, v4, s13
    dd 0xbf881f9f    ; 08980: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x05000148    ; 08984: ds_bpermute_b32 v5, v72, v1
    dd 0xdacc0000, 0x06000248    ; 0898c: ds_bpermute_b32 v6, v72, v2
    dd 0xbf880f9f    ; 08994: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 08998: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x08000448    ; 089a0: ds_bpermute_b32 v8, v72, v4
    dd 0xbfc60003    ; 089a8: s_wait_dscnt 0x3
    dd 0x26120b01    ; 089ac: v_min_u32_e32 v9, v1, v5
    dd 0xbf88ff8f    ; 089b0: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28020b01    ; 089b4: v_max_u32_e32 v1, v1, v5
    dd 0xbfc60002    ; 089b8: s_wait_dscnt 0x2
    dd 0x280a0d02    ; 089bc: v_max_u32_e32 v5, v2, v6
    dd 0xbf88ff8b    ; 089c0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26040d02    ; 089c4: v_min_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 089c8: s_wait_dscnt 0x1
    dd 0x260c0f03    ; 089cc: v_min_u32_e32 v6, v3, v7
    dd 0xbf88ff87    ; 089d0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060f03    ; 089d4: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60000    ; 089d8: s_wait_dscnt 0x0
    dd 0x280e1104    ; 089dc: v_max_u32_e32 v7, v4, v8
    dd 0xbf88ff83    ; 089e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26081104    ; 089e4: v_min_u32_e32 v4, v4, v8
    dd 0xd5010001, 0x00020309    ; 089e8: v_cndmask_b32_e64 v1, v9, v1, s0
    dd 0xcf249105, 0x00020106, 0x03000302    ; 089f0: v_dual_cndmask_b32 v2, v5, v2, s0 :: v_dual_cndmask_b32 v3, v6, v3, s0
    dd 0xbf870003    ; 089fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x00020907    ; 08a00: v_cndmask_b32_e64 v4, v7, v4, s0
    dd 0xbf881f9f    ; 08a08: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x05000149    ; 08a0c: ds_bpermute_b32 v5, v73, v1
    dd 0xdacc0000, 0x06000249    ; 08a14: ds_bpermute_b32 v6, v73, v2
    dd 0xbf880f9f    ; 08a1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 08a20: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x08000449    ; 08a28: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60003    ; 08a30: s_wait_dscnt 0x3
    dd 0x26120b01    ; 08a34: v_min_u32_e32 v9, v1, v5
    dd 0xbf88ff8f    ; 08a38: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28020b01    ; 08a3c: v_max_u32_e32 v1, v1, v5
    dd 0xbfc60002    ; 08a40: s_wait_dscnt 0x2
    dd 0x280a0d02    ; 08a44: v_max_u32_e32 v5, v2, v6
    dd 0xbf88ff8b    ; 08a48: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26040d02    ; 08a4c: v_min_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 08a50: s_wait_dscnt 0x1
    dd 0x260c0f03    ; 08a54: v_min_u32_e32 v6, v3, v7
    dd 0xbf88ff87    ; 08a58: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060f03    ; 08a5c: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60000    ; 08a60: s_wait_dscnt 0x0
    dd 0x280e1104    ; 08a64: v_max_u32_e32 v7, v4, v8
    dd 0xbf88ff83    ; 08a68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26081104    ; 08a6c: v_min_u32_e32 v4, v4, v8
    dd 0xd5010001, 0x00060309    ; 08a70: v_cndmask_b32_e64 v1, v9, v1, s1
    dd 0xcf249105, 0x01020106, 0x03010302    ; 08a78: v_dual_cndmask_b32 v2, v5, v2, s1 :: v_dual_cndmask_b32 v3, v6, v3, s1
    dd 0xbf870003    ; 08a84: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x00060907    ; 08a88: v_cndmask_b32_e64 v4, v7, v4, s1
    dd 0xbf881f9f    ; 08a90: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500014a    ; 08a94: ds_bpermute_b32 v5, v74, v1
    dd 0xdacc0000, 0x0600024a    ; 08a9c: ds_bpermute_b32 v6, v74, v2
    dd 0xbf880f9f    ; 08aa4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 08aa8: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 08ab0: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60003    ; 08ab8: s_wait_dscnt 0x3
    dd 0x26120b01    ; 08abc: v_min_u32_e32 v9, v1, v5
    dd 0xbf88ff8f    ; 08ac0: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28020b01    ; 08ac4: v_max_u32_e32 v1, v1, v5
    dd 0xbfc60002    ; 08ac8: s_wait_dscnt 0x2
    dd 0x280a0d02    ; 08acc: v_max_u32_e32 v5, v2, v6
    dd 0xbf88ff8b    ; 08ad0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26040d02    ; 08ad4: v_min_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 08ad8: s_wait_dscnt 0x1
    dd 0x260c0f03    ; 08adc: v_min_u32_e32 v6, v3, v7
    dd 0xbf88ff87    ; 08ae0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060f03    ; 08ae4: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60000    ; 08ae8: s_wait_dscnt 0x0
    dd 0x280e1104    ; 08aec: v_max_u32_e32 v7, v4, v8
    dd 0xbf88ff83    ; 08af0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26081104    ; 08af4: v_min_u32_e32 v4, v4, v8
    dd 0xd5010001, 0x000a0309    ; 08af8: v_cndmask_b32_e64 v1, v9, v1, s2
    dd 0xcf249105, 0x02020106, 0x03020302    ; 08b00: v_dual_cndmask_b32 v2, v5, v2, s2 :: v_dual_cndmask_b32 v3, v6, v3, s2
    dd 0xbf870003    ; 08b0c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x000a0907    ; 08b10: v_cndmask_b32_e64 v4, v7, v4, s2
    dd 0xbf881f9f    ; 08b18: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500014b    ; 08b1c: ds_bpermute_b32 v5, v75, v1
    dd 0xdacc0000, 0x0600024b    ; 08b24: ds_bpermute_b32 v6, v75, v2
    dd 0xbf880f9f    ; 08b2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 08b30: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800044b    ; 08b38: ds_bpermute_b32 v8, v75, v4
    dd 0xbfc60003    ; 08b40: s_wait_dscnt 0x3
    dd 0x26120b01    ; 08b44: v_min_u32_e32 v9, v1, v5
    dd 0xbf88ff8f    ; 08b48: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28020b01    ; 08b4c: v_max_u32_e32 v1, v1, v5
    dd 0xbfc60002    ; 08b50: s_wait_dscnt 0x2
    dd 0x280a0d02    ; 08b54: v_max_u32_e32 v5, v2, v6
    dd 0xbf88ff8b    ; 08b58: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26040d02    ; 08b5c: v_min_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 08b60: s_wait_dscnt 0x1
    dd 0x260c0f03    ; 08b64: v_min_u32_e32 v6, v3, v7
    dd 0xbf88ff87    ; 08b68: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060f03    ; 08b6c: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60000    ; 08b70: s_wait_dscnt 0x0
    dd 0x280e1104    ; 08b74: v_max_u32_e32 v7, v4, v8
    dd 0xbf88ff83    ; 08b78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x26081104    ; 08b7c: v_min_u32_e32 v4, v4, v8
    dd 0xd5010001, 0x001e1301    ; 08b80: v_cndmask_b32_e64 v1, v1, v9, s7
    dd 0xcf249102, 0x07050103, 0x03070602    ; 08b88: v_dual_cndmask_b32 v2, v2, v5, s7 :: v_dual_cndmask_b32 v3, v3, v6, s7
    dd 0xbf870113    ; 08b94: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010004, 0x001e0f04    ; 08b98: v_cndmask_b32_e64 v4, v4, v7, s7
    dd 0x260a0501    ; 08ba0: v_min_u32_e32 v5, v1, v2
    dd 0x28020501    ; 08ba4: v_max_u32_e32 v1, v1, v2
    dd 0xbf870003    ; 08ba8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x28040903    ; 08bac: v_max_u32_e32 v2, v3, v4
    dd 0x26060903    ; 08bb0: v_min_u32_e32 v3, v3, v4
    dd 0xbf883f9f    ; 08bb4: s_wait_alu depctr_va_vdst(3)
    dd 0xdacc0000, 0x06000547    ; 08bb8: ds_bpermute_b32 v6, v71, v5
    dd 0xbf880f9f    ; 08bc0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000147    ; 08bc4: ds_bpermute_b32 v4, v71, v1
    dd 0xdacc0000, 0x07000247    ; 08bcc: ds_bpermute_b32 v7, v71, v2
    dd 0xdacc0000, 0x08000347    ; 08bd4: ds_bpermute_b32 v8, v71, v3
    dd 0xbfc60003    ; 08bdc: s_wait_dscnt 0x3
    dd 0x26120d05    ; 08be0: v_min_u32_e32 v9, v5, v6
    dd 0xbf88ff8f    ; 08be4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08be8: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08bec: s_wait_dscnt 0x2
    dd 0x260c0901    ; 08bf0: v_min_u32_e32 v6, v1, v4
    dd 0xbf88ff8b    ; 08bf4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28020901    ; 08bf8: v_max_u32_e32 v1, v1, v4
    dd 0xbfc60001    ; 08bfc: s_wait_dscnt 0x1
    dd 0x26080f02    ; 08c00: v_min_u32_e32 v4, v2, v7
    dd 0xbf88ff87    ; 08c04: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 08c08: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08c0c: s_wait_dscnt 0x0
    dd 0x260e1103    ; 08c10: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff83    ; 08c14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061103    ; 08c18: v_max_u32_e32 v3, v3, v8
    dd 0x020a0b09    ; 08c1c: v_cndmask_b32_e32 v5, v9, v5, vcc_lo
    dd 0x02020306    ; 08c20: v_cndmask_b32_e32 v1, v6, v1, vcc_lo
    dd 0xbf870003    ; 08c24: s_delay_alu instid0(VALU_DEP_3)
    dd 0xca520902, 0x02020f03    ; 08c28: v_dual_cndmask_b32 v2, v2, v4 :: v_dual_cndmask_b32 v3, v3, v7
    dd 0xbf880f9f    ; 08c30: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000548    ; 08c34: ds_bpermute_b32 v4, v72, v5
    dd 0xdacc0000, 0x06000148    ; 08c3c: ds_bpermute_b32 v6, v72, v1
    dd 0xdacc0000, 0x07000248    ; 08c44: ds_bpermute_b32 v7, v72, v2
    dd 0xdacc0000, 0x08000348    ; 08c4c: ds_bpermute_b32 v8, v72, v3
    dd 0xbfc60003    ; 08c54: s_wait_dscnt 0x3
    dd 0x26120905    ; 08c58: v_min_u32_e32 v9, v5, v4
    dd 0x28080905    ; 08c5c: v_max_u32_e32 v4, v5, v4
    dd 0xbfc60002    ; 08c60: s_wait_dscnt 0x2
    dd 0xbf88ff8f    ; 08c64: s_wait_alu depctr_vm_vsrc(3)
    dd 0x260a0d01    ; 08c68: v_min_u32_e32 v5, v1, v6
    dd 0xbf88ff8b    ; 08c6c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28020d01    ; 08c70: v_max_u32_e32 v1, v1, v6
    dd 0xbfc60001    ; 08c74: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08c78: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08c7c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 08c80: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08c84: s_wait_dscnt 0x0
    dd 0x260e1103    ; 08c88: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff83    ; 08c8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061103    ; 08c90: v_max_u32_e32 v3, v3, v8
    dd 0xd5010004, 0x00020909    ; 08c94: v_cndmask_b32_e64 v4, v9, v4, s0
    dd 0xcf249105, 0x00010102, 0x02000601    ; 08c9c: v_dual_cndmask_b32 v1, v5, v1, s0 :: v_dual_cndmask_b32 v2, v2, v6, s0
    dd 0xbf870003    ; 08ca8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010003, 0x00020f03    ; 08cac: v_cndmask_b32_e64 v3, v3, v7, s0
    dd 0xbf881f9f    ; 08cb4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x05000449    ; 08cb8: ds_bpermute_b32 v5, v73, v4
    dd 0xdacc0000, 0x06000149    ; 08cc0: ds_bpermute_b32 v6, v73, v1
    dd 0xbf880f9f    ; 08cc8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000249    ; 08ccc: ds_bpermute_b32 v7, v73, v2
    dd 0xdacc0000, 0x08000349    ; 08cd4: ds_bpermute_b32 v8, v73, v3
    dd 0xbfc60003    ; 08cdc: s_wait_dscnt 0x3
    dd 0x26120b04    ; 08ce0: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08ce4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08ce8: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08cec: s_wait_dscnt 0x2
    dd 0x260a0d01    ; 08cf0: v_min_u32_e32 v5, v1, v6
    dd 0xbf88ff8b    ; 08cf4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28020d01    ; 08cf8: v_max_u32_e32 v1, v1, v6
    dd 0xbfc60001    ; 08cfc: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08d00: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08d04: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 08d08: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08d0c: s_wait_dscnt 0x0
    dd 0x260e1103    ; 08d10: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff83    ; 08d14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061103    ; 08d18: v_max_u32_e32 v3, v3, v8
    dd 0xd5010004, 0x00060909    ; 08d1c: v_cndmask_b32_e64 v4, v9, v4, s1
    dd 0xcf249105, 0x01010102, 0x02010601    ; 08d24: v_dual_cndmask_b32 v1, v5, v1, s1 :: v_dual_cndmask_b32 v2, v2, v6, s1
    dd 0xbf870003    ; 08d30: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010003, 0x00060f03    ; 08d34: v_cndmask_b32_e64 v3, v3, v7, s1
    dd 0xbf881f9f    ; 08d3c: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500044a    ; 08d40: ds_bpermute_b32 v5, v74, v4
    dd 0xdacc0000, 0x0600014a    ; 08d48: ds_bpermute_b32 v6, v74, v1
    dd 0xbf880f9f    ; 08d50: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700024a    ; 08d54: ds_bpermute_b32 v7, v74, v2
    dd 0xdacc0000, 0x0800034a    ; 08d5c: ds_bpermute_b32 v8, v74, v3
    dd 0xbfc60003    ; 08d64: s_wait_dscnt 0x3
    dd 0x26120b04    ; 08d68: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08d6c: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08d70: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08d74: s_wait_dscnt 0x2
    dd 0x260a0d01    ; 08d78: v_min_u32_e32 v5, v1, v6
    dd 0xbf88ff8b    ; 08d7c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28020d01    ; 08d80: v_max_u32_e32 v1, v1, v6
    dd 0xbfc60001    ; 08d84: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08d88: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08d8c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 08d90: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08d94: s_wait_dscnt 0x0
    dd 0x260e1103    ; 08d98: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff83    ; 08d9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061103    ; 08da0: v_max_u32_e32 v3, v3, v8
    dd 0xd5010004, 0x000a0909    ; 08da4: v_cndmask_b32_e64 v4, v9, v4, s2
    dd 0xcf249105, 0x02010102, 0x02020601    ; 08dac: v_dual_cndmask_b32 v1, v5, v1, s2 :: v_dual_cndmask_b32 v2, v2, v6, s2
    dd 0xbf870003    ; 08db8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010003, 0x000a0f03    ; 08dbc: v_cndmask_b32_e64 v3, v3, v7, s2
    dd 0xbf881f9f    ; 08dc4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500044b    ; 08dc8: ds_bpermute_b32 v5, v75, v4
    dd 0xdacc0000, 0x0600014b    ; 08dd0: ds_bpermute_b32 v6, v75, v1
    dd 0xbf880f9f    ; 08dd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700024b    ; 08ddc: ds_bpermute_b32 v7, v75, v2
    dd 0xdacc0000, 0x0800034b    ; 08de4: ds_bpermute_b32 v8, v75, v3
    dd 0xbfc60003    ; 08dec: s_wait_dscnt 0x3
    dd 0x26120b04    ; 08df0: v_min_u32_e32 v9, v4, v5
    dd 0xbf88ff8f    ; 08df4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28080b04    ; 08df8: v_max_u32_e32 v4, v4, v5
    dd 0xbfc60002    ; 08dfc: s_wait_dscnt 0x2
    dd 0x260a0d01    ; 08e00: v_min_u32_e32 v5, v1, v6
    dd 0xbf88ff8b    ; 08e04: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28020d01    ; 08e08: v_max_u32_e32 v1, v1, v6
    dd 0xbfc60001    ; 08e0c: s_wait_dscnt 0x1
    dd 0x260c0f02    ; 08e10: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff87    ; 08e14: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040f02    ; 08e18: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60000    ; 08e1c: s_wait_dscnt 0x0
    dd 0x260e1103    ; 08e20: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff83    ; 08e24: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061103    ; 08e28: v_max_u32_e32 v3, v3, v8
    dd 0xd5010004, 0x00120909    ; 08e2c: v_cndmask_b32_e64 v4, v9, v4, s4
    dd 0xcf249105, 0x04010102, 0x02040601    ; 08e34: v_dual_cndmask_b32 v1, v5, v1, s4 :: v_dual_cndmask_b32 v2, v2, v6, s4
    dd 0xbf870113    ; 08e40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010003, 0x00120f03    ; 08e44: v_cndmask_b32_e64 v3, v3, v7, s4
    dd 0x260a0504    ; 08e4c: v_min_u32_e32 v5, v4, v2
    dd 0x28040504    ; 08e50: v_max_u32_e32 v2, v4, v2
    dd 0xbf8701a3    ; 08e54: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x26080701    ; 08e58: v_min_u32_e32 v4, v1, v3
    dd 0x28020701    ; 08e5c: v_max_u32_e32 v1, v1, v3
    dd 0xcf249102, 0x03050105, 0x02030203    ; 08e60: v_dual_cndmask_b32 v3, v2, v5, s3 :: v_dual_cndmask_b32 v2, v5, v2, s3
    dd 0xbf870092    ; 08e6c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249101, 0x03040104, 0x01030106    ; 08e70: v_dual_cndmask_b32 v6, v1, v4, s3 :: v_dual_cndmask_b32 v1, v4, v1, s3
    dd 0x26080d03    ; 08e7c: v_min_u32_e32 v4, v3, v6
    dd 0x28060d03    ; 08e80: v_max_u32_e32 v3, v3, v6
    dd 0xbf8701a3    ; 08e84: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x260a0302    ; 08e88: v_min_u32_e32 v5, v2, v1
    dd 0x28020302    ; 08e8c: v_max_u32_e32 v1, v2, v1
    dd 0xcf249103, 0x03040104, 0x03030302    ; 08e90: v_dual_cndmask_b32 v2, v3, v4, s3 :: v_dual_cndmask_b32 v3, v4, v3, s3
    dd 0xbf870002    ; 08e9c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd5010004, 0x000e0b01    ; 08ea0: v_cndmask_b32_e64 v4, v1, v5, s3
    dd 0xd5010001, 0x000e0305    ; 08ea8: v_cndmask_b32_e64 v1, v5, v1, s3
    dd 0xbf882f9f    ; 08eb0: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x06000247    ; 08eb4: ds_bpermute_b32 v6, v71, v2
    dd 0xbf880f9f    ; 08ebc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000347    ; 08ec0: ds_bpermute_b32 v5, v71, v3
    dd 0xdacc0000, 0x08000147    ; 08ec8: ds_bpermute_b32 v8, v71, v1
    dd 0xbfc60002    ; 08ed0: s_wait_dscnt 0x2
    dd 0x26120d02    ; 08ed4: v_min_u32_e32 v9, v2, v6
    dd 0xbf88ff8b    ; 08ed8: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040d02    ; 08edc: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 08ee0: s_wait_dscnt 0x1
    dd 0x260c0b03    ; 08ee4: v_min_u32_e32 v6, v3, v5
    dd 0xbf88ff87    ; 08ee8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060b03    ; 08eec: v_max_u32_e32 v3, v3, v5
    dd 0xbf870001    ; 08ef0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x00160d03    ; 08ef4: v_cndmask_b32_e64 v3, v3, v6, s5
    dd 0xdacc0000, 0x07000447    ; 08efc: ds_bpermute_b32 v7, v71, v4
    dd 0xbf880f9f    ; 08f04: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000348    ; 08f08: ds_bpermute_b32 v6, v72, v3
    dd 0xbfc60001    ; 08f10: s_wait_dscnt 0x1
    dd 0x260a0f04    ; 08f14: v_min_u32_e32 v5, v4, v7
    dd 0xbf88ff87    ; 08f18: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080f04    ; 08f1c: v_max_u32_e32 v4, v4, v7
    dd 0x260e1101    ; 08f20: v_min_u32_e32 v7, v1, v8
    dd 0x28021101    ; 08f24: v_max_u32_e32 v1, v1, v8
    dd 0xd5010002, 0x00161302    ; 08f28: v_cndmask_b32_e64 v2, v2, v9, s5
    dd 0xbf870002    ; 08f30: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x05050101, 0x01050704    ; 08f34: v_dual_cndmask_b32 v4, v4, v5, s5 :: v_dual_cndmask_b32 v1, v1, v7, s5
    dd 0xbf880f9f    ; 08f40: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000248    ; 08f44: ds_bpermute_b32 v5, v72, v2
    dd 0xdacc0000, 0x08000148    ; 08f4c: ds_bpermute_b32 v8, v72, v1
    dd 0xbfc60001    ; 08f54: s_wait_dscnt 0x1
    dd 0x26120b02    ; 08f58: v_min_u32_e32 v9, v2, v5
    dd 0xbf88ff87    ; 08f5c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040b02    ; 08f60: v_max_u32_e32 v2, v2, v5
    dd 0x260a0d03    ; 08f64: v_min_u32_e32 v5, v3, v6
    dd 0x28060d03    ; 08f68: v_max_u32_e32 v3, v3, v6
    dd 0xbf870001    ; 08f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x001a0b03    ; 08f70: v_cndmask_b32_e64 v3, v3, v5, s6
    dd 0xdacc0000, 0x07000448    ; 08f78: ds_bpermute_b32 v7, v72, v4
    dd 0xbfc60000    ; 08f80: s_wait_dscnt 0x0
    dd 0x260c0f04    ; 08f84: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff83    ; 08f88: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28080f04    ; 08f8c: v_max_u32_e32 v4, v4, v7
    dd 0x260e1101    ; 08f90: v_min_u32_e32 v7, v1, v8
    dd 0x28021101    ; 08f94: v_max_u32_e32 v1, v1, v8
    dd 0xbf870003    ; 08f98: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249102, 0x06090104, 0x04060602    ; 08f9c: v_dual_cndmask_b32 v2, v2, v9, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 08fa8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000349    ; 08fac: ds_bpermute_b32 v6, v73, v3
    dd 0xd5010001, 0x001a0f01    ; 08fb4: v_cndmask_b32_e64 v1, v1, v7, s6
    dd 0xdacc0000, 0x05000249    ; 08fbc: ds_bpermute_b32 v5, v73, v2
    dd 0xbf880f9f    ; 08fc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000449    ; 08fc8: ds_bpermute_b32 v7, v73, v4
    dd 0xdacc0000, 0x08000149    ; 08fd0: ds_bpermute_b32 v8, v73, v1
    dd 0xbfc60002    ; 08fd8: s_wait_dscnt 0x2
    dd 0x26120b02    ; 08fdc: v_min_u32_e32 v9, v2, v5
    dd 0xbf88ff8b    ; 08fe0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040b02    ; 08fe4: v_max_u32_e32 v2, v2, v5
    dd 0x260a0d03    ; 08fe8: v_min_u32_e32 v5, v3, v6
    dd 0x28060d03    ; 08fec: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 08ff0: s_wait_dscnt 0x1
    dd 0x260c0f04    ; 08ff4: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff87    ; 08ff8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080f04    ; 08ffc: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60000    ; 09000: s_wait_dscnt 0x0
    dd 0x260e1101    ; 09004: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 09008: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 0900c: v_max_u32_e32 v1, v1, v8
    dd 0xd5010002, 0x00221302    ; 09010: v_cndmask_b32_e64 v2, v2, v9, s8
    dd 0xcf249103, 0x08050104, 0x04080603    ; 09018: v_dual_cndmask_b32 v3, v3, v5, s8 :: v_dual_cndmask_b32 v4, v4, v6, s8
    dd 0xbf870003    ; 09024: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x00220f01    ; 09028: v_cndmask_b32_e64 v1, v1, v7, s8
    dd 0xbf881f9f    ; 09030: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500024a    ; 09034: ds_bpermute_b32 v5, v74, v2
    dd 0xdacc0000, 0x0600034a    ; 0903c: ds_bpermute_b32 v6, v74, v3
    dd 0xbf880f9f    ; 09044: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700044a    ; 09048: ds_bpermute_b32 v7, v74, v4
    dd 0xdacc0000, 0x0800014a    ; 09050: ds_bpermute_b32 v8, v74, v1
    dd 0xbfc60003    ; 09058: s_wait_dscnt 0x3
    dd 0x26120b02    ; 0905c: v_min_u32_e32 v9, v2, v5
    dd 0xbf88ff8f    ; 09060: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040b02    ; 09064: v_max_u32_e32 v2, v2, v5
    dd 0xbfc60002    ; 09068: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 0906c: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 09070: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 09074: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 09078: s_wait_dscnt 0x1
    dd 0x260c0f04    ; 0907c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff87    ; 09080: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080f04    ; 09084: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60000    ; 09088: s_wait_dscnt 0x0
    dd 0x260e1101    ; 0908c: v_min_u32_e32 v7, v1, v8
    dd 0x28101101    ; 09090: v_max_u32_e32 v8, v1, v8
    dd 0xbf88ff83    ; 09094: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x00261302    ; 09098: v_cndmask_b32_e64 v1, v2, v9, s9
    dd 0xcf249103, 0x09050104, 0x02090603    ; 090a0: v_dual_cndmask_b32 v3, v3, v5, s9 :: v_dual_cndmask_b32 v2, v4, v6, s9
    dd 0xbf870003    ; 090ac: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010006, 0x00260f08    ; 090b0: v_cndmask_b32_e64 v6, v8, v7, s9
    dd 0xbf881f9f    ; 090b8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0400014b    ; 090bc: ds_bpermute_b32 v4, v75, v1
    dd 0xbf880f9f    ; 090c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 090c8: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0500024b    ; 090d0: ds_bpermute_b32 v5, v75, v2
    dd 0xdacc0000, 0x0800064b    ; 090d8: ds_bpermute_b32 v8, v75, v6
    dd 0xbfa1fc96    ; 090e0: s_cbranch_scc0 64662
    dd 0xd6460009, 0x05190425    ; 090e4: v_lshl_add_u32 v9, s37, 2, v70
    dd 0xbfc60000    ; 090ec: s_wait_dscnt 0x0
    dd 0x26141106    ; 090f0: v_min_u32_e32 v10, v6, v8
    dd 0xbf88ff83    ; 090f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x280c1106    ; 090f8: v_max_u32_e32 v6, v6, v8
    dd 0x26100f03    ; 090fc: v_min_u32_e32 v8, v3, v7
    dd 0x28060f03    ; 09100: v_max_u32_e32 v3, v3, v7
    dd 0x260e0901    ; 09104: v_min_u32_e32 v7, v1, v4
    dd 0x28020901    ; 09108: v_max_u32_e32 v1, v1, v4
    dd 0x26080b02    ; 0910c: v_min_u32_e32 v4, v2, v5
    dd 0x28040b02    ; 09110: v_max_u32_e32 v2, v2, v5
    dd 0xcf249106, 0x0a0a0103, 0x030a0805    ; 09114: v_dual_cndmask_b32 v5, v6, v10, s10 :: v_dual_cndmask_b32 v3, v3, v8, s10
    dd 0xbea500ff, 0x00001000    ; 09120: s_mov_b32 s37, 0x1000
    dd 0xbf870199    ; 09128: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf250101, 0x0a070025, 0x06000901    ; 0912c: v_dual_cndmask_b32 v1, v1, v7, s10 :: v_dual_add_nc_u32 v6, s37, v9
    dd 0xd5010002, 0x002a0902    ; 09138: v_cndmask_b32_e64 v2, v2, v4, s10
    dd 0xbf881f9f    ; 09140: s_wait_alu depctr_va_vdst(1)
    dd 0xd8387050, 0x00030106    ; 09144: ds_store_2addr_b32 v6, v1, v3 offset0:80 offset1:112
    dd 0xbf880f9f    ; 0914c: s_wait_alu depctr_va_vdst(0)
    dd 0xd838b090, 0x00050206    ; 09150: ds_store_2addr_b32 v6, v2, v5 offset0:144 offset1:176
    dd 0xbfa0fc78    ; 09158: s_branch 64632
    dd 0xd6460001, 0x05190425    ; 0915c: v_lshl_add_u32 v1, s37, 2, v70
    dd 0xbf880f9f    ; 09164: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x01000001    ; 09168: ds_load_b32 v1, v1 offset:4416
    dd 0x8b277e26    ; 09170: s_and_b32 s39, s38, exec_lo
    dd 0xbfa1fc82    ; 09174: s_cbranch_scc0 64642
    dd 0xd6460002, 0x05190425    ; 09178: v_lshl_add_u32 v2, s37, 2, v70
    dd 0xbf880f9f    ; 09180: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d811c0, 0x02000002    ; 09184: ds_load_b32 v2, v2 offset:4544
    dd 0xbfc60004    ; 0918c: s_wait_dscnt 0x4
    dd 0xca100080, 0x04020080    ; 09190: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v3, 0
    dd 0x8b277e26    ; 09198: s_and_b32 s39, s38, exec_lo
    dd 0xbfa1fc7d    ; 0919c: s_cbranch_scc0 64637
    dd 0xd6460003, 0x05190425    ; 091a0: v_lshl_add_u32 v3, s37, 2, v70
    dd 0xbf880f9f    ; 091a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81240, 0x03000003    ; 091ac: ds_load_b32 v3, v3 offset:4672
    dd 0x8b277e26    ; 091b4: s_and_b32 s39, s38, exec_lo
    dd 0xbfa2fc78    ; 091b8: s_cbranch_scc1 64632
    dd 0xbfa0fc7c    ; 091bc: s_branch 64636
    dd 0xbf0aff3d, 0x00000100    ; 091c0: s_cmp_lt_u32 s61, 0x100
    dd 0xb0080100    ; 091c8: s_movk_i32 s8, 0x100
    dd 0xbfa10085    ; 091cc: s_cbranch_scc0 133
    dd 0xbfc60000    ; 091d0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 091d4: s_barrier_signal -1
    dd 0xbf0c833e    ; 091d8: s_bitcmp0_b32 s62, 3
    dd 0xbe800080    ; 091dc: s_mov_b32 s0, 0
    dd 0x98018384    ; 091e0: s_cselect_b32 s1, 4, 3
    dd 0xbf0d823e    ; 091e4: s_bitcmp1_b32 s62, 2
    dd 0x98018101    ; 091e8: s_cselect_b32 s1, s1, 1
    dd 0x8502883d    ; 091ec: s_lshr_b32 s2, s61, 8
    dd 0xbf94ffff    ; 091f0: s_barrier_wait 0xffff
    dd 0xbfa10079    ; 091f4: s_cbranch_scc0 121
    dd 0x840301c1    ; 091f8: s_lshl_b32 s3, -1, s1
    dd 0xbf88ff83    ; 091fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 09200: v_mov_b32_e32 v1, 0
    dd 0xbe831e03    ; 09204: s_not_b32 s3, s3
    dd 0xbf108018    ; 09208: s_cmp_eq_u64 s[24:25], 0
    dd 0x980480c1    ; 0920c: s_cselect_b32 s4, -1, 0
    dd 0xbf0c813e    ; 09210: s_bitcmp0_b32 s62, 1
    dd 0x980580c1    ; 09214: s_cselect_b32 s5, -1, 0
    dd 0xbfa00008    ; 09218: s_branch 8
    dd 0x4a8888ff, 0x00000800    ; 0921c: v_add_nc_u32_e32 v68, 0x800, v68
    dd 0x4a0000ff, 0x00000200    ; 09224: v_add_nc_u32_e32 v0, 0x200, v0
    dd 0x81008200    ; 0922c: s_add_co_i32 s0, s0, 2
    dd 0xbf870009    ; 09230: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a0200    ; 09234: s_cmp_lt_u32 s0, s2
    dd 0xbfa10068    ; 09238: s_cbranch_scc0 104
    dd 0xbf88ff83    ; 0923c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0488c0    ; 09240: v_add_nc_u32_e32 v2, 64, v68
    dd 0x8b6a057e    ; 09244: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf880f9f    ; 09248: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e01511, 0x02000002    ; 0924c: ds_load_2addr_stride64_b32 v[2:3], v2 offset0:17 offset1:21
    dd 0xbfc60000    ; 09254: s_wait_dscnt 0x0
    dd 0x26080421    ; 09258: v_min_u32_e32 v4, s33, v2
    dd 0x260a0621    ; 0925c: v_min_u32_e32 v5, s33, v3
    dd 0xbfa4001f    ; 09260: s_cbranch_vccnz 31
    dd 0xbf88ff83    ; 09264: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 09268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555081, 0x00040081, 0x03000502    ; 0926c: v_dual_lshrrev_b32 v2, 1, v4 :: v_dual_lshrrev_b32 v3, 1, v5
    dd 0x360404ff, 0x7ffffffc    ; 09278: v_and_b32_e32 v2, 0x7ffffffc, v2
    dd 0xbf870002    ; 09280: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360606ff, 0x7ffffffc    ; 09284: v_and_b32_e32 v3, 0x7ffffffc, v3
    dd 0xbf881f9f    ; 0928c: s_wait_alu depctr_va_vdst(1)
    dd 0xee050016, 0x00000006, 0x00000002    ; 09290: global_load_b32 v6, v2, s[22:23]
    dd 0xbf880f9f    ; 0929c: s_wait_alu depctr_va_vdst(0)
    dd 0xee050016, 0x00000007, 0x00000003    ; 092a0: global_load_b32 v7, v3, s[22:23]
    dd 0xbfc50001    ; 092ac: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 092b0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x36040887    ; 092b4: v_and_b32_e32 v2, 7, v4
    dd 0xbfc50000    ; 092b8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 092bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060a87    ; 092c0: v_and_b32_e32 v3, 7, v5
    dd 0xbfc00001    ; 092c4: s_wait_loadcnt 0x1
    dd 0xd6560004, 0x04090706    ; 092c8: v_lshl_or_b32 v4, v6, 3, v2
    dd 0xbfc00000    ; 092d0: s_wait_loadcnt 0x0
    dd 0xbf870002    ; 092d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560005, 0x040d0707    ; 092d8: v_lshl_or_b32 v5, v7, 3, v3
    dd 0xbf88ff83    ; 092e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870112    ; 092e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca2a0101, 0x03020801    ; 092e8: v_dual_mov_b32 v3, v1 :: v_dual_lshrrev_b32 v2, s1, v4
    dd 0xca2a0101, 0x07060a01    ; 092f0: v_dual_mov_b32 v7, v1 :: v_dual_lshrrev_b32 v6, s1, v5
    dd 0x36180803    ; 092f8: v_and_b32_e32 v12, s3, v4
    dd 0x361a0a03    ; 092fc: v_and_b32_e32 v13, s3, v5
    dd 0xbf870004    ; 09300: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6520002, 0x00710502    ; 09304: v_lshl_add_u64 v[2:3], v[2:3], 2, s[28:29]
    dd 0x8b6a047e    ; 0930c: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xd6520006, 0x00710506    ; 09310: v_lshl_add_u64 v[6:7], v[6:7], 2, s[28:29]
    dd 0xbf881f9f    ; 09318: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x0000000a, 0x00000002    ; 0931c: global_load_b32 v10, v[2:3], off
    dd 0xbf880f9f    ; 09328: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000000b, 0x00000006    ; 0932c: global_load_b32 v11, v[6:7], off
    dd 0xbfc50001    ; 09338: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0933c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca200101, 0x030200ff, 0x00000100    ; 09340: v_dual_mov_b32 v3, v1 :: v_dual_add_nc_u32 v2, 0x100, v0
    dd 0xbfc50000    ; 0934c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09350: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6520006, 0x00690500    ; 09354: v_lshl_add_u64 v[6:7], v[0:1], 2, s[26:27]
    dd 0xbf870002    ; 0935c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520008, 0x00690502    ; 09360: v_lshl_add_u64 v[8:9], v[2:3], 2, s[26:27]
    dd 0xbfc00001    ; 09368: s_wait_loadcnt 0x1
    dd 0xd646000a, 0x0430030a    ; 0936c: v_lshl_add_u32 v10, v10, s1, v12
    dd 0xbfc00000    ; 09374: s_wait_loadcnt 0x0
    dd 0xd646000b, 0x0434030b    ; 09378: v_lshl_add_u32 v11, v11, s1, v13
    dd 0xbf881f9f    ; 09380: s_wait_alu depctr_va_vdst(1)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 09384: global_store_b32 v[6:7], v10, off
    dd 0xbf880f9f    ; 09390: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05800000, 0x00000008    ; 09394: global_store_b32 v[8:9], v11, off
    dd 0xbfa4ff9e    ; 093a0: s_cbranch_vccnz 65438
    dd 0xbf88ff87    ; 093a4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6520006, 0x00610500    ; 093a8: v_lshl_add_u64 v[6:7], v[0:1], 2, s[24:25]
    dd 0xd6520002, 0x00610502    ; 093b0: v_lshl_add_u64 v[2:3], v[2:3], 2, s[24:25]
    dd 0xbf881f9f    ; 093b8: s_wait_alu depctr_va_vdst(1)
    dd 0xee06807c, 0x02000000, 0x00000006    ; 093bc: global_store_b32 v[6:7], v4, off
    dd 0xbf880f9f    ; 093c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02800000, 0x00000002    ; 093cc: global_store_b32 v[2:3], v5, off
    dd 0xbfa0ff90    ; 093d8: s_branch 65424
    dd 0xbfb60003    ; 093dc: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 093e0: s_endpgm
    dd 0xbf88ff83    ; 093e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020088    ; 093e8: v_and_b32_e32 v1, 8, v0
    dd 0x36040084    ; 093ec: v_and_b32_e32 v2, 4, v0
    dd 0x36060082    ; 093f0: v_and_b32_e32 v3, 2, v0
    dd 0xbfc60003    ; 093f4: s_wait_dscnt 0x3
    dd 0x36080081    ; 093f8: v_and_b32_e32 v4, 1, v0
    dd 0x8509813d    ; 093fc: s_lshr_b32 s9, s61, 1
    dd 0x850a823d    ; 09400: s_lshr_b32 s10, s61, 2
    dd 0xd44c0000, 0x02020009    ; 09404: v_cmp_gt_u32_e64 s0, s9, v0
    dd 0xd44c0001, 0x0202000a    ; 0940c: v_cmp_gt_u32_e64 s1, s10, v0
    dd 0xd4490002, 0x02028a8f    ; 09414: v_cmp_lt_u32_e64 s2, 15, v69
    dd 0xd44d0003, 0x02020280    ; 0941c: v_cmp_ne_u32_e64 s3, 0, v1
    dd 0xd44d0004, 0x02020480    ; 09424: v_cmp_ne_u32_e64 s4, 0, v2
    dd 0xd44d0005, 0x02020680    ; 0942c: v_cmp_ne_u32_e64 s5, 0, v3
    dd 0xd44a0006, 0x02020881    ; 09434: v_cmp_eq_u32_e64 s6, 1, v4
    dd 0xbfa00004    ; 0943c: s_branch 4
    dd 0x84088108    ; 09440: s_lshl_b32 s8, s8, 1
    dd 0xbf870009    ; 09444: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083d08    ; 09448: s_cmp_gt_u32 s8, s61
    dd 0xbfa2ff60    ; 0944c: s_cbranch_scc1 65376
    dd 0xbf068008    ; 09450: s_cmp_eq_u32 s8, 0
    dd 0xbfa2009b    ; 09454: s_cbranch_scc1 155
    dd 0x850b8108    ; 09458: s_lshr_b32 s11, s8, 1
    dd 0xbfa00007    ; 0945c: s_branch 7
    dd 0x8c7e0c7e    ; 09460: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c0082    ; 09464: s_mov_b32 s12, 2
    dd 0xbf870499    ; 09468: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x850b0c0b    ; 0946c: s_lshr_b32 s11, s11, s12
    dd 0xbf0aff0b, 0x00000080    ; 09470: s_cmp_lt_u32 s11, 0x80
    dd 0xbfa20092    ; 09478: s_cbranch_scc1 146
    dd 0xbfc60000    ; 0947c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09480: s_barrier_signal -1
    dd 0xbe8700c1    ; 09484: s_mov_b32 s7, -1
    dd 0xbf0aff0b, 0x00000100    ; 09488: s_cmp_lt_u32 s11, 0x100
    dd 0xbf94ffff    ; 09490: s_barrier_wait 0xffff
    dd 0xbfa20004    ; 09494: s_cbranch_scc1 4
    dd 0xbe8c0081    ; 09498: s_mov_b32 s12, 1
    dd 0x8b077e07    ; 0949c: s_and_b32 s7, s7, exec_lo
    dd 0xbfa1fff1    ; 094a0: s_cbranch_scc0 65521
    dd 0xbfa00035    ; 094a4: s_branch 53
    dd 0xbe8c2000    ; 094a8: s_and_saveexec_b32 s12, s0
    dd 0xbfa5002e    ; 094ac: s_cbranch_execz 46
    dd 0xbf88ff87    ; 094b0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e020300    ; 094b4: v_mov_b32_e32 v1, v0
    dd 0x810dc10b    ; 094b8: s_add_co_i32 s13, s11, -1
    dd 0xbe8e0080    ; 094bc: s_mov_b32 s14, 0
    dd 0x818f0b80    ; 094c0: s_sub_co_i32 s15, 0, s11
    dd 0xbf88ff83    ; 094c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3604020f    ; 094c8: v_and_b32_e32 v2, s15, v1
    dd 0x3606020d    ; 094cc: v_and_b32_e32 v3, s13, v1
    dd 0xbe8700ff, 0x00000100    ; 094d0: s_mov_b32 s7, 0x100
    dd 0xbf870482    ; 094d8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411007, 0x00010081, 0x02000201    ; 094dc: v_dual_add_nc_u32 v1, s7, v1 :: v_dual_lshlrev_b32 v2, 1, v2
    dd 0xbf870111    ; 094e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44b0007, 0x02020209    ; 094ec: v_cmp_le_u32_e64 s7, s9, v1
    dd 0x38080702    ; 094f4: v_or_b32_e32 v4, v2, v3
    dd 0xd6340102, 0x1c0c1102    ; 094f8: v_bitop3_b32 v2, v2, s8, v3 bitop3:0xc8
    dd 0x8c0e0e07    ; 09500: s_or_b32 s14, s7, s14
    dd 0xbf870112    ; 09504: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x380a080b    ; 09508: v_or_b32_e32 v5, s11, v4
    dd 0x7c940480    ; 0950c: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf870002    ; 09510: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf451082, 0x00050082, 0x04000405    ; 09514: v_dual_lshlrev_b32 v5, 2, v5 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf880f9f    ; 09520: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x06000004    ; 09524: ds_load_b32 v6, v4 offset:4416
    dd 0xd8d81140, 0x07000005    ; 0952c: ds_load_b32 v7, v5 offset:4416
    dd 0xbfc60000    ; 09534: s_wait_dscnt 0x0
    dd 0x26060f06    ; 09538: v_min_u32_e32 v3, v6, v7
    dd 0x280c0f06    ; 0953c: v_max_u32_e32 v6, v6, v7
    dd 0xbf870001    ; 09540: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca520706, 0x02020d03    ; 09544: v_dual_cndmask_b32 v2, v6, v3 :: v_dual_cndmask_b32 v3, v3, v6
    dd 0xbf880f9f    ; 0954c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000204    ; 09550: ds_store_b32 v4, v2 offset:4416
    dd 0xd8341140, 0x00000305    ; 09558: ds_store_b32 v5, v3 offset:4416
    dd 0x917e0e7e    ; 09560: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffd7    ; 09564: s_cbranch_execnz 65495
    dd 0x8c7e0c7e    ; 09568: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe870080    ; 0956c: s_mov_b32 s7, 0
    dd 0xbe8c0081    ; 09570: s_mov_b32 s12, 1
    dd 0x8b077e07    ; 09574: s_and_b32 s7, s7, exec_lo
    dd 0xbfa1ffbb    ; 09578: s_cbranch_scc0 65467
    dd 0xbe8c2001    ; 0957c: s_and_saveexec_b32 s12, s1
    dd 0xbfa5ffb7    ; 09580: s_cbranch_execz 65463
    dd 0xbf88ff87    ; 09584: s_wait_alu depctr_vm_vsrc(1)
    dd 0x7e020300    ; 09588: v_mov_b32_e32 v1, v0
    dd 0x850d810b    ; 0958c: s_lshr_b32 s13, s11, 1
    dd 0xbe8f0080    ; 09590: s_mov_b32 s15, 0
    dd 0x810ec10d    ; 09594: s_add_co_i32 s14, s13, -1
    dd 0x81900d80    ; 09598: s_sub_co_i32 s16, 0, s13
    dd 0xbf88ff83    ; 0959c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36040210    ; 095a0: v_and_b32_e32 v2, s16, v1
    dd 0x3606020e    ; 095a4: v_and_b32_e32 v3, s14, v1
    dd 0xbe8700ff, 0x00000100    ; 095a8: s_mov_b32 s7, 0x100
    dd 0xbf870482    ; 095b0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411007, 0x00010082, 0x02000201    ; 095b4: v_dual_add_nc_u32 v1, s7, v1 :: v_dual_lshlrev_b32 v2, 2, v2
    dd 0xbf870111    ; 095c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44b0007, 0x0202020a    ; 095c4: v_cmp_le_u32_e64 s7, s10, v1
    dd 0x38080702    ; 095cc: v_or_b32_e32 v4, v2, v3
    dd 0xd6340102, 0x1c0c1102    ; 095d0: v_bitop3_b32 v2, v2, s8, v3 bitop3:0xc8
    dd 0x8c0f0f07    ; 095d8: s_or_b32 s15, s7, s15
    dd 0xbf870112    ; 095dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x380a080b    ; 095e0: v_or_b32_e32 v5, s11, v4
    dd 0x7c940480    ; 095e4: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf870092    ; 095e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x380e0a0d    ; 095ec: v_or_b32_e32 v7, s13, v5
    dd 0xcf451082, 0x00070082, 0x05000507    ; 095f0: v_dual_lshlrev_b32 v7, 2, v7 :: v_dual_lshlrev_b32 v5, 2, v5
    dd 0xcf452082, 0x0004000d, 0x04540406    ; 095fc: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_bitop2_b32 v4, s13, v4 bitop3:0x54
    dd 0xbf880f9f    ; 09608: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x08000006    ; 0960c: ds_load_b32 v8, v6 offset:4416
    dd 0x30080882    ; 09614: v_lshlrev_b32_e32 v4, 2, v4
    dd 0xd8d81140, 0x09000005    ; 09618: ds_load_b32 v9, v5 offset:4416
    dd 0xbf880f9f    ; 09620: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x0a000004    ; 09624: ds_load_b32 v10, v4 offset:4416
    dd 0xd8d81140, 0x0b000007    ; 0962c: ds_load_b32 v11, v7 offset:4416
    dd 0xbfc60002    ; 09634: s_wait_dscnt 0x2
    dd 0x26061308    ; 09638: v_min_u32_e32 v3, v8, v9
    dd 0x28101308    ; 0963c: v_max_u32_e32 v8, v8, v9
    dd 0xbfc60000    ; 09640: s_wait_dscnt 0x0
    dd 0x2604170a    ; 09644: v_min_u32_e32 v2, v10, v11
    dd 0x2812170a    ; 09648: v_max_u32_e32 v9, v10, v11
    dd 0xbf870113    ; 0964c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca520708, 0x0a021103    ; 09650: v_dual_cndmask_b32 v10, v8, v3 :: v_dual_cndmask_b32 v3, v3, v8
    dd 0xcf249109, 0x6a020102, 0x026a0908    ; 09658: v_dual_cndmask_b32 v8, v9, v2, vcc_lo :: v_dual_cndmask_b32 v2, v2, v9, vcc_lo
    dd 0xbf8701a1    ; 09664: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x2612110a    ; 09668: v_min_u32_e32 v9, v10, v8
    dd 0x2810110a    ; 0966c: v_max_u32_e32 v8, v10, v8
    dd 0x26140503    ; 09670: v_min_u32_e32 v10, v3, v2
    dd 0x28040503    ; 09674: v_max_u32_e32 v2, v3, v2
    dd 0xbf870113    ; 09678: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca521308, 0x03081109    ; 0967c: v_dual_cndmask_b32 v3, v8, v9 :: v_dual_cndmask_b32 v8, v9, v8
    dd 0x02121502    ; 09684: v_cndmask_b32_e32 v9, v2, v10, vcc_lo
    dd 0x0204050a    ; 09688: v_cndmask_b32_e32 v2, v10, v2, vcc_lo
    dd 0xbf882f9f    ; 0968c: s_wait_alu depctr_va_vdst(2)
    dd 0xd8341140, 0x00000306    ; 09690: ds_store_b32 v6, v3 offset:4416
    dd 0xd8341140, 0x00000804    ; 09698: ds_store_b32 v4, v8 offset:4416
    dd 0xbf881f9f    ; 096a0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341140, 0x00000905    ; 096a4: ds_store_b32 v5, v9 offset:4416
    dd 0xbf880f9f    ; 096ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000207    ; 096b0: ds_store_b32 v7, v2 offset:4416
    dd 0x917e0f7e    ; 096b8: s_and_not1_b32 exec_lo, exec_lo, s15
    dd 0xbfa6ffb7    ; 096bc: s_cbranch_execnz 65463
    dd 0xbfa0ff67    ; 096c0: s_branch 65383
    dd 0xbfc60000    ; 096c4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 096c8: s_barrier_signal -1
    dd 0x8b6a237e    ; 096cc: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbf94ffff    ; 096d0: s_barrier_wait 0xffff
    dd 0xbfa4ff5a    ; 096d4: s_cbranch_vccnz 65370
    dd 0xbe8b0080    ; 096d8: s_mov_b32 s11, 0
    dd 0xbfa00004    ; 096dc: s_branch 4
    dd 0x810b810b    ; 096e0: s_add_co_i32 s11, s11, 1
    dd 0xbf870009    ; 096e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf06220b    ; 096e8: s_cmp_eq_u32 s11, s34
    dd 0xbfa2ff54    ; 096ec: s_cbranch_scc1 65364
    dd 0x8407830b    ; 096f0: s_lshl_b32 s7, s11, 3
    dd 0xbf88ff83    ; 096f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x01020080    ; 096f8: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 0
    dd 0x8c071f07    ; 09700: s_or_b32 s7, s7, s31
    dd 0xbf870009    ; 09704: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a1e07    ; 09708: s_cmp_lt_u32 s7, s30
    dd 0x980d80c1    ; 0970c: s_cselect_b32 s13, -1, 0
    dd 0x840c8707    ; 09710: s_lshl_b32 s12, s7, 7
    dd 0xbf091e07    ; 09714: s_cmp_ge_u32 s7, s30
    dd 0xbfa100d4    ; 09718: s_cbranch_scc0 212
    dd 0x8b077e0d    ; 0971c: s_and_b32 s7, s13, exec_lo
    dd 0xbfa200d9    ; 09720: s_cbranch_scc1 217
    dd 0xbfc60003    ; 09724: s_wait_dscnt 0x3
    dd 0xca100080, 0x03040080    ; 09728: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
    dd 0x8b077e0d    ; 09730: s_and_b32 s7, s13, exec_lo
    dd 0xbfa200de    ; 09734: s_cbranch_scc1 222
    dd 0x8b077e0d    ; 09738: s_and_b32 s7, s13, exec_lo
    dd 0xbfa10005    ; 0973c: s_cbranch_scc0 5
    dd 0xd6460003, 0x0519040c    ; 09740: v_lshl_add_u32 v3, s12, 2, v70
    dd 0xbf880f9f    ; 09748: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d812c0, 0x03000003    ; 0974c: ds_load_b32 v3, v3 offset:4800
    dd 0x8b07080c    ; 09754: s_and_b32 s7, s12, s8
    dd 0xbfc60000    ; 09758: s_wait_dscnt 0x0
    dd 0x260a0902    ; 0975c: v_min_u32_e32 v5, v2, v4
    dd 0xbf88ff83    ; 09760: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28040902    ; 09764: v_max_u32_e32 v2, v2, v4
    dd 0x26080701    ; 09768: v_min_u32_e32 v4, v1, v3
    dd 0x28020701    ; 0976c: v_max_u32_e32 v1, v1, v3
    dd 0xbf068007    ; 09770: s_cmp_eq_u32 s7, 0
    dd 0x986a80c1    ; 09774: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870131    ; 09778: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xca520b02, 0x03060901    ; 0977c: v_dual_cndmask_b32 v3, v2, v5 :: v_dual_cndmask_b32 v6, v1, v4
    dd 0xca520505, 0x02000304    ; 09784: v_dual_cndmask_b32 v2, v5, v2 :: v_dual_cndmask_b32 v1, v4, v1
    dd 0x8d076a02    ; 0978c: s_xor_b32 s7, s2, vcc_lo
    dd 0x26080d03    ; 09790: v_min_u32_e32 v4, v3, v6
    dd 0x28060d03    ; 09794: v_max_u32_e32 v3, v3, v6
    dd 0xbf8701a3    ; 09798: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x260a0302    ; 0979c: v_min_u32_e32 v5, v2, v1
    dd 0x28020302    ; 097a0: v_max_u32_e32 v1, v2, v1
    dd 0xca520903, 0x02020704    ; 097a4: v_dual_cndmask_b32 v2, v3, v4 :: v_dual_cndmask_b32 v3, v4, v3
    dd 0xbf870002    ; 097ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0x02080b01    ; 097b0: v_cndmask_b32_e32 v4, v1, v5, vcc_lo
    dd 0x02020305    ; 097b4: v_cndmask_b32_e32 v1, v5, v1, vcc_lo
    dd 0xbf882f9f    ; 097b8: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x06000247    ; 097bc: ds_bpermute_b32 v6, v71, v2
    dd 0xbf880f9f    ; 097c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000347    ; 097c8: ds_bpermute_b32 v5, v71, v3
    dd 0xdacc0000, 0x08000147    ; 097d0: ds_bpermute_b32 v8, v71, v1
    dd 0xbfc60002    ; 097d8: s_wait_dscnt 0x2
    dd 0x26120d02    ; 097dc: v_min_u32_e32 v9, v2, v6
    dd 0xbf88ff8b    ; 097e0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040d02    ; 097e4: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60001    ; 097e8: s_wait_dscnt 0x1
    dd 0x260c0b03    ; 097ec: v_min_u32_e32 v6, v3, v5
    dd 0xbf88ff87    ; 097f0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060b03    ; 097f4: v_max_u32_e32 v3, v3, v5
    dd 0xbf870001    ; 097f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x001e0d03    ; 097fc: v_cndmask_b32_e64 v3, v3, v6, s7
    dd 0xdacc0000, 0x07000447    ; 09804: ds_bpermute_b32 v7, v71, v4
    dd 0xbf880f9f    ; 0980c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000348    ; 09810: ds_bpermute_b32 v6, v72, v3
    dd 0xbfc60001    ; 09818: s_wait_dscnt 0x1
    dd 0x260a0f04    ; 0981c: v_min_u32_e32 v5, v4, v7
    dd 0xbf88ff87    ; 09820: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080f04    ; 09824: v_max_u32_e32 v4, v4, v7
    dd 0x260e1101    ; 09828: v_min_u32_e32 v7, v1, v8
    dd 0x28021101    ; 0982c: v_max_u32_e32 v1, v1, v8
    dd 0xd5010002, 0x001e1302    ; 09830: v_cndmask_b32_e64 v2, v2, v9, s7
    dd 0xbf870002    ; 09838: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x07050101, 0x01070704    ; 0983c: v_dual_cndmask_b32 v4, v4, v5, s7 :: v_dual_cndmask_b32 v1, v1, v7, s7
    dd 0xbf880f9f    ; 09848: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000248    ; 0984c: ds_bpermute_b32 v5, v72, v2
    dd 0x8d076a03    ; 09854: s_xor_b32 s7, s3, vcc_lo
    dd 0xdacc0000, 0x08000148    ; 09858: ds_bpermute_b32 v8, v72, v1
    dd 0xbfc60001    ; 09860: s_wait_dscnt 0x1
    dd 0x26120b02    ; 09864: v_min_u32_e32 v9, v2, v5
    dd 0xbf88ff87    ; 09868: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28040b02    ; 0986c: v_max_u32_e32 v2, v2, v5
    dd 0x260a0d03    ; 09870: v_min_u32_e32 v5, v3, v6
    dd 0x28060d03    ; 09874: v_max_u32_e32 v3, v3, v6
    dd 0xbf870001    ; 09878: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010003, 0x001e0b03    ; 0987c: v_cndmask_b32_e64 v3, v3, v5, s7
    dd 0xdacc0000, 0x07000448    ; 09884: ds_bpermute_b32 v7, v72, v4
    dd 0xbfc60000    ; 0988c: s_wait_dscnt 0x0
    dd 0x260c0f04    ; 09890: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff83    ; 09894: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28080f04    ; 09898: v_max_u32_e32 v4, v4, v7
    dd 0x260e1101    ; 0989c: v_min_u32_e32 v7, v1, v8
    dd 0x28021101    ; 098a0: v_max_u32_e32 v1, v1, v8
    dd 0xbf870003    ; 098a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249102, 0x07090104, 0x04070602    ; 098a8: v_dual_cndmask_b32 v2, v2, v9, s7 :: v_dual_cndmask_b32 v4, v4, v6, s7
    dd 0xbf880f9f    ; 098b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000349    ; 098b8: ds_bpermute_b32 v6, v73, v3
    dd 0xd5010001, 0x001e0f01    ; 098c0: v_cndmask_b32_e64 v1, v1, v7, s7
    dd 0xdacc0000, 0x05000249    ; 098c8: ds_bpermute_b32 v5, v73, v2
    dd 0x8d076a04    ; 098d0: s_xor_b32 s7, s4, vcc_lo
    dd 0xbf880f9f    ; 098d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000449    ; 098d8: ds_bpermute_b32 v7, v73, v4
    dd 0xdacc0000, 0x08000149    ; 098e0: ds_bpermute_b32 v8, v73, v1
    dd 0xbfc60002    ; 098e8: s_wait_dscnt 0x2
    dd 0x26120b02    ; 098ec: v_min_u32_e32 v9, v2, v5
    dd 0xbf88ff8b    ; 098f0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040b02    ; 098f4: v_max_u32_e32 v2, v2, v5
    dd 0x260a0d03    ; 098f8: v_min_u32_e32 v5, v3, v6
    dd 0x28060d03    ; 098fc: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 09900: s_wait_dscnt 0x1
    dd 0x260c0f04    ; 09904: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff87    ; 09908: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080f04    ; 0990c: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60000    ; 09910: s_wait_dscnt 0x0
    dd 0x260e1101    ; 09914: v_min_u32_e32 v7, v1, v8
    dd 0xbf88ff83    ; 09918: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28021101    ; 0991c: v_max_u32_e32 v1, v1, v8
    dd 0xd5010002, 0x001e1302    ; 09920: v_cndmask_b32_e64 v2, v2, v9, s7
    dd 0xcf249103, 0x07050104, 0x04070603    ; 09928: v_dual_cndmask_b32 v3, v3, v5, s7 :: v_dual_cndmask_b32 v4, v4, v6, s7
    dd 0xbf870003    ; 09934: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x001e0f01    ; 09938: v_cndmask_b32_e64 v1, v1, v7, s7
    dd 0xbf881f9f    ; 09940: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500024a    ; 09944: ds_bpermute_b32 v5, v74, v2
    dd 0xdacc0000, 0x0600034a    ; 0994c: ds_bpermute_b32 v6, v74, v3
    dd 0xbf880f9f    ; 09954: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700044a    ; 09958: ds_bpermute_b32 v7, v74, v4
    dd 0x8d076a05    ; 09960: s_xor_b32 s7, s5, vcc_lo
    dd 0xdacc0000, 0x0800014a    ; 09964: ds_bpermute_b32 v8, v74, v1
    dd 0xbfc60003    ; 0996c: s_wait_dscnt 0x3
    dd 0x26120b02    ; 09970: v_min_u32_e32 v9, v2, v5
    dd 0xbf88ff8f    ; 09974: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040b02    ; 09978: v_max_u32_e32 v2, v2, v5
    dd 0xbfc60002    ; 0997c: s_wait_dscnt 0x2
    dd 0x260a0d03    ; 09980: v_min_u32_e32 v5, v3, v6
    dd 0xbf88ff8b    ; 09984: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 09988: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60001    ; 0998c: s_wait_dscnt 0x1
    dd 0x260c0f04    ; 09990: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff87    ; 09994: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080f04    ; 09998: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60000    ; 0999c: s_wait_dscnt 0x0
    dd 0x260e1101    ; 099a0: v_min_u32_e32 v7, v1, v8
    dd 0x28101101    ; 099a4: v_max_u32_e32 v8, v1, v8
    dd 0xbf88ff83    ; 099a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010001, 0x001e1302    ; 099ac: v_cndmask_b32_e64 v1, v2, v9, s7
    dd 0xcf249103, 0x07050104, 0x02070603    ; 099b4: v_dual_cndmask_b32 v3, v3, v5, s7 :: v_dual_cndmask_b32 v2, v4, v6, s7
    dd 0xbf870003    ; 099c0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010007, 0x001e0f08    ; 099c4: v_cndmask_b32_e64 v7, v8, v7, s7
    dd 0xbf881f9f    ; 099cc: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0400014b    ; 099d0: ds_bpermute_b32 v4, v75, v1
    dd 0xdacc0000, 0x0600034b    ; 099d8: ds_bpermute_b32 v6, v75, v3
    dd 0xdacc0000, 0x0500024b    ; 099e0: ds_bpermute_b32 v5, v75, v2
    dd 0x8b077e0d    ; 099e8: s_and_b32 s7, s13, exec_lo
    dd 0xbf880f9f    ; 099ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800074b    ; 099f0: ds_bpermute_b32 v8, v75, v7
    dd 0xbfa1ff39    ; 099f8: s_cbranch_scc0 65337
    dd 0xd6460009, 0x0519040c    ; 099fc: v_lshl_add_u32 v9, s12, 2, v70
    dd 0xbfc60000    ; 09a04: s_wait_dscnt 0x0
    dd 0x26141107    ; 09a08: v_min_u32_e32 v10, v7, v8
    dd 0xbf88ff83    ; 09a0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x280e1107    ; 09a10: v_max_u32_e32 v7, v7, v8
    dd 0x26160d03    ; 09a14: v_min_u32_e32 v11, v3, v6
    dd 0x28060d03    ; 09a18: v_max_u32_e32 v3, v3, v6
    dd 0x260c0901    ; 09a1c: v_min_u32_e32 v6, v1, v4
    dd 0x28020901    ; 09a20: v_max_u32_e32 v1, v1, v4
    dd 0x26100b02    ; 09a24: v_min_u32_e32 v8, v2, v5
    dd 0x28040b02    ; 09a28: v_max_u32_e32 v2, v2, v5
    dd 0x8d6a066a    ; 09a2c: s_xor_b32 vcc_lo, vcc_lo, s6
    dd 0xca601507, 0x040412ff, 0x00001000    ; 09a30: v_dual_cndmask_b32 v4, v7, v10 :: v_dual_add_nc_u32 v5, 0x1000, v9
    dd 0xcf249103, 0x6a0b0101, 0x016a0603    ; 09a3c: v_dual_cndmask_b32 v3, v3, v11, vcc_lo :: v_dual_cndmask_b32 v1, v1, v6, vcc_lo
    dd 0xbf870003    ; 09a48: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02041102    ; 09a4c: v_cndmask_b32_e32 v2, v2, v8, vcc_lo
    dd 0xbf881f9f    ; 09a50: s_wait_alu depctr_va_vdst(1)
    dd 0xd8387050, 0x00030105    ; 09a54: ds_store_2addr_b32 v5, v1, v3 offset0:80 offset1:112
    dd 0xbf880f9f    ; 09a5c: s_wait_alu depctr_va_vdst(0)
    dd 0xd838b090, 0x00040205    ; 09a60: ds_store_2addr_b32 v5, v2, v4 offset0:144 offset1:176
    dd 0xbfa0ff1d    ; 09a68: s_branch 65309
    dd 0xd6460002, 0x0519040c    ; 09a6c: v_lshl_add_u32 v2, s12, 2, v70
    dd 0xbf880f9f    ; 09a74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x02000002    ; 09a78: ds_load_b32 v2, v2 offset:4416
    dd 0x8b077e0d    ; 09a80: s_and_b32 s7, s13, exec_lo
    dd 0xbfa1ff27    ; 09a84: s_cbranch_scc0 65319
    dd 0xd6460001, 0x0519040c    ; 09a88: v_lshl_add_u32 v1, s12, 2, v70
    dd 0xbf880f9f    ; 09a90: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d811c0, 0x01000001    ; 09a94: ds_load_b32 v1, v1 offset:4544
    dd 0xbfc60004    ; 09a9c: s_wait_dscnt 0x4
    dd 0xca100080, 0x03040080    ; 09aa0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v4, 0
    dd 0x8b077e0d    ; 09aa8: s_and_b32 s7, s13, exec_lo
    dd 0xbfa1ff22    ; 09aac: s_cbranch_scc0 65314
    dd 0xd6460004, 0x0519040c    ; 09ab0: v_lshl_add_u32 v4, s12, 2, v70
    dd 0xbf880f9f    ; 09ab8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81240, 0x04000004    ; 09abc: ds_load_b32 v4, v4 offset:4672
    dd 0x8b077e0d    ; 09ac4: s_and_b32 s7, s13, exec_lo
    dd 0xbfa2ff1d    ; 09ac8: s_cbranch_scc1 65309
    dd 0xbfa0ff21    ; 09acc: s_branch 65313
