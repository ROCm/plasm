; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Index select, last launch: merge of the group winners.
; LDS 20864 B, kernarg 24 B, code 39032 B.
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
    dd 0x7e180500    ; 00044: v_readfirstlane_b32 s12, v0
    dd 0x81020203    ; 00048: s_add_co_i32 s2, s3, s2
    dd 0xbf068004    ; 0004c: s_cmp_eq_u32 s4, 0
    dd 0xbe830080    ; 00050: s_mov_b32 s3, 0
    dd 0x98020275    ; 00054: s_cselect_b32 s2, ttmp9, s2
    dd 0x30880082    ; 00058: v_lshlrev_b32_e32 v68, 2, v0
    dd 0x84828702    ; 0005c: s_lshl_b64 s[2:3], s[2:3], 7
    dd 0xbfc70000    ; 00060: s_wait_kmcnt 0x0
    dd 0xa9800200    ; 00064: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf850004    ; 00068: s_clause 0x4
    dd 0xf4006500, 0xf8000000    ; 0006c: s_load_b256 s[20:27], s[0:1], 0x0
    dd 0xf4004700, 0xf8000020    ; 00074: s_load_b128 s[28:31], s[0:1], 0x20
    dd 0xf4002080, 0xf8000030    ; 0007c: s_load_b64 s[2:3], s[0:1], 0x30
    dd 0xf4004f00, 0xf8000038    ; 00084: s_load_b128 s[60:63], s[0:1], 0x38
    dd 0xf4000140, 0xf8000048    ; 0008c: s_load_b32 s5, s[0:1], 0x48
    dd 0xbfc50000    ; 00094: s_wait_xcnt 0x0
    dd 0xbe80007e    ; 00098: s_mov_b32 s0, exec_lo
    dd 0x7d9800c0    ; 0009c: v_cmpx_gt_u32_e32 64, v0
    dd 0xca220080, 0x02000082    ; 000a0: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 2, v0
    dd 0xbf880f9f    ; 000a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834003c, 0x00000201    ; 000ac: ds_store_b32 v1, v2 offset:60
    dd 0x8c7e007e    ; 000b4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd44a0000, 0x02020080    ; 000b8: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbe812000    ; 000c0: s_and_saveexec_b32 s1, s0
    dd 0xbfa50009    ; 000c4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 000c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 000cc: v_mov_b32_e32 v1, 0
    dd 0x7e043a80    ; 000d0: v_mov_b64_e32 v[2:3], 0
    dd 0xbf881f9f    ; 000d4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340020, 0x00000101    ; 000d8: ds_store_b32 v1, v1 offset:32
    dd 0xbf880f9f    ; 000e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340028, 0x00000201    ; 000e4: ds_store_b64 v1, v[2:3] offset:40
    dd 0x8c7e017e    ; 000ec: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 000f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e060280    ; 000f4: v_mov_b32_e32 v3, 0
    dd 0xbe81007e    ; 000f8: s_mov_b32 s1, exec_lo
    dd 0xbf880f9f    ; 000fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000344    ; 00100: ds_store_b32 v68, v3 offset:4416
    dd 0xd8341544, 0x00000344    ; 00108: ds_store_b32 v68, v3 offset:5444
    dd 0xd8341948, 0x00000344    ; 00110: ds_store_b32 v68, v3 offset:6472
    dd 0xd8341d4c, 0x00000344    ; 00118: ds_store_b32 v68, v3 offset:7500
    dd 0xd8342150, 0x00000344    ; 00120: ds_store_b32 v68, v3 offset:8528
    dd 0xd8342554, 0x00000344    ; 00128: ds_store_b32 v68, v3 offset:9556
    dd 0xd8342958, 0x00000344    ; 00130: ds_store_b32 v68, v3 offset:10584
    dd 0xd8342d5c, 0x00000344    ; 00138: ds_store_b32 v68, v3 offset:11612
    dd 0xd8343160, 0x00000344    ; 00140: ds_store_b32 v68, v3 offset:12640
    dd 0xd8343564, 0x00000344    ; 00148: ds_store_b32 v68, v3 offset:13668
    dd 0xd8343968, 0x00000344    ; 00150: ds_store_b32 v68, v3 offset:14696
    dd 0xd8343d6c, 0x00000344    ; 00158: ds_store_b32 v68, v3 offset:15724
    dd 0xd8344170, 0x00000344    ; 00160: ds_store_b32 v68, v3 offset:16752
    dd 0xd8344574, 0x00000344    ; 00168: ds_store_b32 v68, v3 offset:17780
    dd 0xd8344978, 0x00000344    ; 00170: ds_store_b32 v68, v3 offset:18808
    dd 0xd8344d7c, 0x00000344    ; 00178: ds_store_b32 v68, v3 offset:19836
    dd 0xbfc60000    ; 00180: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00184: s_barrier_signal -1
    dd 0xbf94ffff    ; 00188: s_barrier_wait 0xffff
    dd 0xbfc70000    ; 0018c: s_wait_kmcnt 0x0
    dd 0x7d98003f    ; 00190: v_cmpx_gt_u32_e32 s63, v0
    dd 0xbfa50025    ; 00194: s_cbranch_execz 37
    dd 0xee05401e, 0x00010004, 0x00000800    ; 00198: global_load_b64 v[4:5], v0, s[30:31] offset:8 scale_offset
    dd 0xbe84007e    ; 001a4: s_mov_b32 s4, exec_lo
    dd 0xbfc00000    ; 001a8: s_wait_loadcnt 0x0
    dd 0x7dba0880    ; 001ac: v_cmpx_ne_u64_e32 0, v[4:5]
    dd 0x8d04047e    ; 001b0: s_xor_b32 s4, exec_lo, s4
    dd 0xbfa5000f    ; 001b4: s_cbranch_execz 15
    dd 0x30040083    ; 001b8: v_lshlrev_b32_e32 v2, 3, v0
    dd 0x7e0c3a80    ; 001bc: v_mov_b64_e32 v[6:7], 0
    dd 0x360208ff, 0x7fffffff    ; 001c0: v_and_b32_e32 v1, 0x7fffffff, v4
    dd 0xbf870003    ; 001c8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x5010041e    ; 001cc: v_add_nc_u64_e32 v[8:9], s[30:31], v[2:3]
    dd 0x7e040280    ; 001d0: v_mov_b32_e32 v2, 0
    dd 0xbf880f9f    ; 001d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834003c, 0x00000144    ; 001d8: ds_store_b32 v68, v1 offset:60
    dd 0xee06c07c, 0x03000000, 0x00000808    ; 001e0: global_store_b64 v[8:9], v[6:7], off offset:8
    dd 0xd8200028, 0x00000502    ; 001ec: ds_max_u32 v2, v5 offset:40
    dd 0xbfc50000    ; 001f4: s_wait_xcnt 0x0
    dd 0xbe843004    ; 001f8: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa5000b    ; 001fc: s_cbranch_execz 11
    dd 0xbf88ff83    ; 00200: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd71f0001, 0x0201007e    ; 00204: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbf870001    ; 0020c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940280    ; 00210: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x8b7e6a7e    ; 00214: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xca100081, 0x01020080    ; 00218: v_dual_mov_b32 v1, 1 :: v_dual_mov_b32 v2, 0
    dd 0xbf880f9f    ; 00220: s_wait_alu depctr_va_vdst(0)
    dd 0xd828002c, 0x00000102    ; 00224: ds_or_b32 v2, v1 offset:44
    dd 0x8c7e017e    ; 0022c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 00230: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00234: s_barrier_signal -1
    dd 0x8121c13c    ; 00238: s_add_co_i32 s33, s60, -1
    dd 0xbf0d803e    ; 0023c: s_bitcmp1_b32 s62, 0
    dd 0x368a009f    ; 00240: v_and_b32_e32 v69, 31, v0
    dd 0x980ac121    ; 00244: s_cselect_b32 s10, s33, -1
    dd 0x8407053f    ; 00248: s_lshl_b32 s7, s63, s5
    dd 0x3698008f    ; 0024c: v_and_b32_e32 v76, 15, v0
    dd 0xbea40080    ; 00250: s_mov_b32 s36, 0
    dd 0xbf94ffff    ; 00254: s_barrier_wait 0xffff
    dd 0xbf88ff83    ; 00258: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd9d80028, 0x02000003    ; 0025c: ds_load_b64 v[2:3], v3 offset:40
    dd 0xbfc60000    ; 00264: s_wait_dscnt 0x0
    dd 0x7e020503    ; 00268: v_readfirstlane_b32 s1, v3
    dd 0x7e0c0502    ; 0026c: v_readfirstlane_b32 s6, v2
    dd 0xbf078001    ; 00270: s_cmp_lg_u32 s1, 0
    dd 0x981180c1    ; 00274: s_cselect_b32 s17, -1, 0
    dd 0xbf870009    ; 00278: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a117e    ; 0027c: s_and_b32 vcc_lo, exec_lo, s17
    dd 0xbfa406a3    ; 00280: s_cbranch_vccnz 1699
    dd 0xbea50024    ; 00284: s_mov_b32 s37, s36
    dd 0xbea60024    ; 00288: s_mov_b32 s38, s36
    dd 0xbea70024    ; 0028c: s_mov_b32 s39, s36
    dd 0xbea80024    ; 00290: s_mov_b32 s40, s36
    dd 0xbea90024    ; 00294: s_mov_b32 s41, s36
    dd 0xbeaa0024    ; 00298: s_mov_b32 s42, s36
    dd 0xbeab0024    ; 0029c: s_mov_b32 s43, s36
    dd 0xbeac0024    ; 002a0: s_mov_b32 s44, s36
    dd 0xbead0024    ; 002a4: s_mov_b32 s45, s36
    dd 0xbeae0024    ; 002a8: s_mov_b32 s46, s36
    dd 0xbeaf0024    ; 002ac: s_mov_b32 s47, s36
    dd 0xbeb00024    ; 002b0: s_mov_b32 s48, s36
    dd 0xbeb10024    ; 002b4: s_mov_b32 s49, s36
    dd 0xbeb20024    ; 002b8: s_mov_b32 s50, s36
    dd 0xbeb30024    ; 002bc: s_mov_b32 s51, s36
    dd 0xbeb40024    ; 002c0: s_mov_b32 s52, s36
    dd 0xbeb50024    ; 002c4: s_mov_b32 s53, s36
    dd 0xbeb60024    ; 002c8: s_mov_b32 s54, s36
    dd 0xbeb70024    ; 002cc: s_mov_b32 s55, s36
    dd 0xbeb80024    ; 002d0: s_mov_b32 s56, s36
    dd 0xbeb90024    ; 002d4: s_mov_b32 s57, s36
    dd 0xbeba0024    ; 002d8: s_mov_b32 s58, s36
    dd 0xbebb0024    ; 002dc: s_mov_b32 s59, s36
    dd 0x7e483a24    ; 002e0: v_mov_b64_e32 v[36:37], s[36:37]
    dd 0x7e4c3a26    ; 002e4: v_mov_b64_e32 v[38:39], s[38:39]
    dd 0x7e503a28    ; 002e8: v_mov_b64_e32 v[40:41], s[40:41]
    dd 0x7e543a2a    ; 002ec: v_mov_b64_e32 v[42:43], s[42:43]
    dd 0x7e583a2c    ; 002f0: v_mov_b64_e32 v[44:45], s[44:45]
    dd 0x7e5c3a2e    ; 002f4: v_mov_b64_e32 v[46:47], s[46:47]
    dd 0x7e603a30    ; 002f8: v_mov_b64_e32 v[48:49], s[48:49]
    dd 0x7e643a32    ; 002fc: v_mov_b64_e32 v[50:51], s[50:51]
    dd 0x7e683a34    ; 00300: v_mov_b64_e32 v[52:53], s[52:53]
    dd 0x7e6c3a36    ; 00304: v_mov_b64_e32 v[54:55], s[54:55]
    dd 0x7e703a38    ; 00308: v_mov_b64_e32 v[56:57], s[56:57]
    dd 0x7e743a3a    ; 0030c: v_mov_b64_e32 v[58:59], s[58:59]
    dd 0xb78701ff    ; 00310: s_addk_co_i32 s7, 0x1ff
    dd 0x7e783a3c    ; 00314: v_mov_b64_e32 v[60:61], s[60:61]
    dd 0x7e7c3a3e    ; 00318: v_mov_b64_e32 v[62:63], s[62:63]
    dd 0x7e803a40    ; 0031c: v_mov_b64_e32 v[64:65], s[64:65]
    dd 0x7e843a42    ; 00320: v_mov_b64_e32 v[66:67], s[66:67]
    dd 0x7e083b24    ; 00324: v_mov_b64_e32 v[4:5], v[36:37]
    dd 0x7e0c3b26    ; 00328: v_mov_b64_e32 v[6:7], v[38:39]
    dd 0x7e103b28    ; 0032c: v_mov_b64_e32 v[8:9], v[40:41]
    dd 0x7e143b2a    ; 00330: v_mov_b64_e32 v[10:11], v[42:43]
    dd 0x7e183b2c    ; 00334: v_mov_b64_e32 v[12:13], v[44:45]
    dd 0x7e1c3b2e    ; 00338: v_mov_b64_e32 v[14:15], v[46:47]
    dd 0x7e203b30    ; 0033c: v_mov_b64_e32 v[16:17], v[48:49]
    dd 0x7e243b32    ; 00340: v_mov_b64_e32 v[18:19], v[50:51]
    dd 0x7e283b34    ; 00344: v_mov_b64_e32 v[20:21], v[52:53]
    dd 0x7e2c3b36    ; 00348: v_mov_b64_e32 v[22:23], v[54:55]
    dd 0x7e303b38    ; 0034c: v_mov_b64_e32 v[24:25], v[56:57]
    dd 0x7e343b3a    ; 00350: v_mov_b64_e32 v[26:27], v[58:59]
    dd 0x85048907    ; 00354: s_lshr_b32 s4, s7, 9
    dd 0x30020081    ; 00358: v_lshlrev_b32_e32 v1, 1, v0
    dd 0x9801c180    ; 0035c: s_cselect_b32 s1, 0, -1
    dd 0x7e383b3c    ; 00360: v_mov_b64_e32 v[28:29], v[60:61]
    dd 0x8b6a017e    ; 00364: s_and_b32 vcc_lo, exec_lo, s1
    dd 0x7e3c3b3e    ; 00368: v_mov_b64_e32 v[30:31], v[62:63]
    dd 0x7e403b40    ; 0036c: v_mov_b64_e32 v[32:33], v[64:65]
    dd 0x7e443b42    ; 00370: v_mov_b64_e32 v[34:35], v[66:67]
    dd 0xbfa40074    ; 00374: s_cbranch_vccnz 116
    dd 0xcf448083, 0x00010080, 0x06000002    ; 00378: v_dual_lshlrev_b32 v2, 3, v1 :: v_dual_mov_b32 v6, 0
    dd 0xbf068104    ; 00384: s_cmp_eq_u32 s4, 1
    dd 0xbf880f9f    ; 00388: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00000002    ; 0038c: global_load_b128 v[28:31], v2, s[2:3]
    dd 0xca100106, 0x07080106    ; 00398: v_dual_mov_b32 v7, v6 :: v_dual_mov_b32 v8, v6
    dd 0xca100106, 0x090a0106    ; 003a0: v_dual_mov_b32 v9, v6 :: v_dual_mov_b32 v10, v6
    dd 0xca100106, 0x0b0c0106    ; 003a8: v_dual_mov_b32 v11, v6 :: v_dual_mov_b32 v12, v6
    dd 0xca100106, 0x0d0e0106    ; 003b0: v_dual_mov_b32 v13, v6 :: v_dual_mov_b32 v14, v6
    dd 0xca100106, 0x0f100106    ; 003b8: v_dual_mov_b32 v15, v6 :: v_dual_mov_b32 v16, v6
    dd 0xca100106, 0x11120106    ; 003c0: v_dual_mov_b32 v17, v6 :: v_dual_mov_b32 v18, v6
    dd 0xca100106, 0x13140106    ; 003c8: v_dual_mov_b32 v19, v6 :: v_dual_mov_b32 v20, v6
    dd 0xca100106, 0x15160106    ; 003d0: v_dual_mov_b32 v21, v6 :: v_dual_mov_b32 v22, v6
    dd 0xca100106, 0x17180106    ; 003d8: v_dual_mov_b32 v23, v6 :: v_dual_mov_b32 v24, v6
    dd 0xca100106, 0x191a0106    ; 003e0: v_dual_mov_b32 v25, v6 :: v_dual_mov_b32 v26, v6
    dd 0xca100106, 0x1b260106    ; 003e8: v_dual_mov_b32 v27, v6 :: v_dual_mov_b32 v38, v6
    dd 0xca100106, 0x27280106    ; 003f0: v_dual_mov_b32 v39, v6 :: v_dual_mov_b32 v40, v6
    dd 0xca100106, 0x292a0106    ; 003f8: v_dual_mov_b32 v41, v6 :: v_dual_mov_b32 v42, v6
    dd 0xca100106, 0x2b2c0106    ; 00400: v_dual_mov_b32 v43, v6 :: v_dual_mov_b32 v44, v6
    dd 0xca100106, 0x2d2e0106    ; 00408: v_dual_mov_b32 v45, v6 :: v_dual_mov_b32 v46, v6
    dd 0xca100106, 0x2f300106    ; 00410: v_dual_mov_b32 v47, v6 :: v_dual_mov_b32 v48, v6
    dd 0xca100106, 0x31320106    ; 00418: v_dual_mov_b32 v49, v6 :: v_dual_mov_b32 v50, v6
    dd 0xca100106, 0x33340106    ; 00420: v_dual_mov_b32 v51, v6 :: v_dual_mov_b32 v52, v6
    dd 0xca100106, 0x35360106    ; 00428: v_dual_mov_b32 v53, v6 :: v_dual_mov_b32 v54, v6
    dd 0xca100106, 0x37380106    ; 00430: v_dual_mov_b32 v55, v6 :: v_dual_mov_b32 v56, v6
    dd 0xca100106, 0x393a0106    ; 00438: v_dual_mov_b32 v57, v6 :: v_dual_mov_b32 v58, v6
    dd 0xbfc00000    ; 00440: s_wait_loadcnt 0x0
    dd 0xca100106, 0x3b04011c    ; 00444: v_dual_mov_b32 v59, v6 :: v_dual_mov_b32 v4, v28
    dd 0xca10011e, 0x0524011d    ; 0044c: v_dual_mov_b32 v5, v30 :: v_dual_mov_b32 v36, v29
    dd 0x7e4a031f    ; 00454: v_mov_b32_e32 v37, v31
    dd 0xbfa2003b    ; 00458: s_cbranch_scc1 59
    dd 0xbf88ff83    ; 0045c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100106, 0x03080106    ; 00460: v_dual_mov_b32 v3, v6 :: v_dual_mov_b32 v8, v6
    dd 0xca100106, 0x090a0106    ; 00468: v_dual_mov_b32 v9, v6 :: v_dual_mov_b32 v10, v6
    dd 0xca100106, 0x0b0c0106    ; 00470: v_dual_mov_b32 v11, v6 :: v_dual_mov_b32 v12, v6
    dd 0xbf870003    ; 00478: s_delay_alu instid0(VALU_DEP_3)
    dd 0x50040402    ; 0047c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xca100106, 0x0d0e0106    ; 00480: v_dual_mov_b32 v13, v6 :: v_dual_mov_b32 v14, v6
    dd 0xca100106, 0x0f100106    ; 00488: v_dual_mov_b32 v15, v6 :: v_dual_mov_b32 v16, v6
    dd 0xca100106, 0x11120106    ; 00490: v_dual_mov_b32 v17, v6 :: v_dual_mov_b32 v18, v6
    dd 0xbf883f9f    ; 00498: s_wait_alu depctr_va_vdst(3)
    dd 0xee05c07c, 0x0000003c, 0x00100002    ; 0049c: global_load_b128 v[60:63], v[2:3], off offset:4096
    dd 0xca100106, 0x13140106    ; 004a8: v_dual_mov_b32 v19, v6 :: v_dual_mov_b32 v20, v6
    dd 0xca100106, 0x15160106    ; 004b0: v_dual_mov_b32 v21, v6 :: v_dual_mov_b32 v22, v6
    dd 0xca100106, 0x17180106    ; 004b8: v_dual_mov_b32 v23, v6 :: v_dual_mov_b32 v24, v6
    dd 0xca100106, 0x191a0106    ; 004c0: v_dual_mov_b32 v25, v6 :: v_dual_mov_b32 v26, v6
    dd 0xca100106, 0x1b280106    ; 004c8: v_dual_mov_b32 v27, v6 :: v_dual_mov_b32 v40, v6
    dd 0xca100106, 0x292a0106    ; 004d0: v_dual_mov_b32 v41, v6 :: v_dual_mov_b32 v42, v6
    dd 0xca100106, 0x2b2c0106    ; 004d8: v_dual_mov_b32 v43, v6 :: v_dual_mov_b32 v44, v6
    dd 0xca100106, 0x2d2e0106    ; 004e0: v_dual_mov_b32 v45, v6 :: v_dual_mov_b32 v46, v6
    dd 0xca100106, 0x2f300106    ; 004e8: v_dual_mov_b32 v47, v6 :: v_dual_mov_b32 v48, v6
    dd 0xca100106, 0x31320106    ; 004f0: v_dual_mov_b32 v49, v6 :: v_dual_mov_b32 v50, v6
    dd 0xca100106, 0x33340106    ; 004f8: v_dual_mov_b32 v51, v6 :: v_dual_mov_b32 v52, v6
    dd 0xca100106, 0x35360106    ; 00500: v_dual_mov_b32 v53, v6 :: v_dual_mov_b32 v54, v6
    dd 0xca100106, 0x37380106    ; 00508: v_dual_mov_b32 v55, v6 :: v_dual_mov_b32 v56, v6
    dd 0xca100106, 0x393a0106    ; 00510: v_dual_mov_b32 v57, v6 :: v_dual_mov_b32 v58, v6
    dd 0xca100106, 0x3b04011c    ; 00518: v_dual_mov_b32 v59, v6 :: v_dual_mov_b32 v4, v28
    dd 0xcf20811e, 0x0000011f, 0x25000005    ; 00520: v_dual_mov_b32 v5, v30 :: v_dual_mov_b32 v37, v31
    dd 0xbfc00000    ; 0052c: s_wait_loadcnt 0x0
    dd 0xca10011d, 0x2406013e    ; 00530: v_dual_mov_b32 v36, v29 :: v_dual_mov_b32 v7, v62
    dd 0xcf20813c, 0x0000013d, 0x26000006    ; 00538: v_dual_mov_b32 v6, v60 :: v_dual_mov_b32 v38, v61
    dd 0x7e4e033f    ; 00544: v_mov_b32_e32 v39, v63
    dd 0xbf08ff07, 0x000005ff    ; 00548: s_cmp_gt_u32 s7, 0x5ff
    dd 0x980e80c1    ; 00550: s_cselect_b32 s14, -1, 0
    dd 0xbf0aff07, 0x00000600    ; 00554: s_cmp_lt_u32 s7, 0x600
    dd 0xbfa2001f    ; 0055c: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 00560: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 00564: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00000800    ; 00568: s_cmp_lt_u32 s7, 0x800
    dd 0xbf880f9f    ; 00570: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00200002    ; 00574: global_load_b128 v[28:31], v2, s[2:3] offset:8192
    dd 0xbfc00000    ; 00580: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x0808011e    ; 00584: v_dual_mov_b32 v8, v28 :: v_dual_mov_b32 v9, v30
    dd 0xca10011d, 0x2828011f    ; 0058c: v_dual_mov_b32 v40, v29 :: v_dual_mov_b32 v41, v31
    dd 0xbfa20011    ; 00594: s_cbranch_scc1 17
    dd 0xca100080, 0x0308011c    ; 00598: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v8, v28
    dd 0xca10011e, 0x0928011d    ; 005a0: v_dual_mov_b32 v9, v30 :: v_dual_mov_b32 v40, v29
    dd 0xbf88ff83    ; 005a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 005ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 005b0: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 005b4: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00300002    ; 005b8: global_load_b128 v[32:35], v[2:3], off offset:12288
    dd 0xbfc00000    ; 005c4: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x290a0120    ; 005c8: v_dual_mov_b32 v41, v31 :: v_dual_mov_b32 v10, v32
    dd 0xca100122, 0x0b2a0121    ; 005d0: v_dual_mov_b32 v11, v34 :: v_dual_mov_b32 v42, v33
    dd 0x7e560323    ; 005d8: v_mov_b32_e32 v43, v35
    dd 0xbf08ff07, 0x000009ff    ; 005dc: s_cmp_gt_u32 s7, 0x9ff
    dd 0x980d80c1    ; 005e4: s_cselect_b32 s13, -1, 0
    dd 0xbf0aff07, 0x00000a00    ; 005e8: s_cmp_lt_u32 s7, 0xa00
    dd 0xbfa2001f    ; 005f0: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 005f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 005f8: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00000c00    ; 005fc: s_cmp_lt_u32 s7, 0xc00
    dd 0xbf880f9f    ; 00604: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00400002    ; 00608: global_load_b128 v[28:31], v2, s[2:3] offset:16384
    dd 0xbfc00000    ; 00614: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x0c0c011e    ; 00618: v_dual_mov_b32 v12, v28 :: v_dual_mov_b32 v13, v30
    dd 0xca10011d, 0x2c2c011f    ; 00620: v_dual_mov_b32 v44, v29 :: v_dual_mov_b32 v45, v31
    dd 0xbfa20011    ; 00628: s_cbranch_scc1 17
    dd 0xca100080, 0x030c011c    ; 0062c: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v12, v28
    dd 0xca10011e, 0x0d2c011d    ; 00634: v_dual_mov_b32 v13, v30 :: v_dual_mov_b32 v44, v29
    dd 0xbf88ff83    ; 0063c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 00640: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 00644: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 00648: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00500002    ; 0064c: global_load_b128 v[32:35], v[2:3], off offset:20480
    dd 0xbfc00000    ; 00658: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x2d0e0120    ; 0065c: v_dual_mov_b32 v45, v31 :: v_dual_mov_b32 v14, v32
    dd 0xca100122, 0x0f2e0121    ; 00664: v_dual_mov_b32 v15, v34 :: v_dual_mov_b32 v46, v33
    dd 0x7e5e0323    ; 0066c: v_mov_b32_e32 v47, v35
    dd 0xbf08ff07, 0x00000dff    ; 00670: s_cmp_gt_u32 s7, 0xdff
    dd 0x980b80c1    ; 00678: s_cselect_b32 s11, -1, 0
    dd 0xbf0aff07, 0x00000e00    ; 0067c: s_cmp_lt_u32 s7, 0xe00
    dd 0xbfa2001f    ; 00684: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 00688: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 0068c: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00001000    ; 00690: s_cmp_lt_u32 s7, 0x1000
    dd 0xbf880f9f    ; 00698: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00600002    ; 0069c: global_load_b128 v[28:31], v2, s[2:3] offset:24576
    dd 0xbfc00000    ; 006a8: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x1010011e    ; 006ac: v_dual_mov_b32 v16, v28 :: v_dual_mov_b32 v17, v30
    dd 0xca10011d, 0x3030011f    ; 006b4: v_dual_mov_b32 v48, v29 :: v_dual_mov_b32 v49, v31
    dd 0xbfa20011    ; 006bc: s_cbranch_scc1 17
    dd 0xca100080, 0x0310011c    ; 006c0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v16, v28
    dd 0xca10011e, 0x1130011d    ; 006c8: v_dual_mov_b32 v17, v30 :: v_dual_mov_b32 v48, v29
    dd 0xbf88ff83    ; 006d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 006d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 006d8: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 006dc: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00700002    ; 006e0: global_load_b128 v[32:35], v[2:3], off offset:28672
    dd 0xbfc00000    ; 006ec: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x31120120    ; 006f0: v_dual_mov_b32 v49, v31 :: v_dual_mov_b32 v18, v32
    dd 0xca100122, 0x13320121    ; 006f8: v_dual_mov_b32 v19, v34 :: v_dual_mov_b32 v50, v33
    dd 0x7e660323    ; 00700: v_mov_b32_e32 v51, v35
    dd 0xbf08ff07, 0x000011ff    ; 00704: s_cmp_gt_u32 s7, 0x11ff
    dd 0x980980c1    ; 0070c: s_cselect_b32 s9, -1, 0
    dd 0xbf0aff07, 0x00001200    ; 00710: s_cmp_lt_u32 s7, 0x1200
    dd 0xbfa2001f    ; 00718: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 0071c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 00720: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00001400    ; 00724: s_cmp_lt_u32 s7, 0x1400
    dd 0xbf880f9f    ; 0072c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00800002    ; 00730: global_load_b128 v[28:31], v2, s[2:3] offset:32768
    dd 0xbfc00000    ; 0073c: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x1414011e    ; 00740: v_dual_mov_b32 v20, v28 :: v_dual_mov_b32 v21, v30
    dd 0xca10011d, 0x3434011f    ; 00748: v_dual_mov_b32 v52, v29 :: v_dual_mov_b32 v53, v31
    dd 0xbfa20011    ; 00750: s_cbranch_scc1 17
    dd 0xca100080, 0x0314011c    ; 00754: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v20, v28
    dd 0xca10011e, 0x1534011d    ; 0075c: v_dual_mov_b32 v21, v30 :: v_dual_mov_b32 v52, v29
    dd 0xbf88ff83    ; 00764: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 00768: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 0076c: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 00770: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00900002    ; 00774: global_load_b128 v[32:35], v[2:3], off offset:36864
    dd 0xbfc00000    ; 00780: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x35160120    ; 00784: v_dual_mov_b32 v53, v31 :: v_dual_mov_b32 v22, v32
    dd 0xca100122, 0x17360121    ; 0078c: v_dual_mov_b32 v23, v34 :: v_dual_mov_b32 v54, v33
    dd 0x7e6e0323    ; 00794: v_mov_b32_e32 v55, v35
    dd 0xbf08ff07, 0x000015ff    ; 00798: s_cmp_gt_u32 s7, 0x15ff
    dd 0x980880c1    ; 007a0: s_cselect_b32 s8, -1, 0
    dd 0xbf0aff07, 0x00001600    ; 007a4: s_cmp_lt_u32 s7, 0x1600
    dd 0xbfa2001f    ; 007ac: s_cbranch_scc1 31
    dd 0xbf88ff83    ; 007b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30040283    ; 007b4: v_lshlrev_b32_e32 v2, 3, v1
    dd 0xbf0aff07, 0x00001800    ; 007b8: s_cmp_lt_u32 s7, 0x1800
    dd 0xbf880f9f    ; 007c0: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c002, 0x0000001c, 0x00a00002    ; 007c4: global_load_b128 v[28:31], v2, s[2:3] offset:40960
    dd 0xbfc00000    ; 007d0: s_wait_loadcnt 0x0
    dd 0xca10011c, 0x1818011e    ; 007d4: v_dual_mov_b32 v24, v28 :: v_dual_mov_b32 v25, v30
    dd 0xca10011d, 0x3838011f    ; 007dc: v_dual_mov_b32 v56, v29 :: v_dual_mov_b32 v57, v31
    dd 0xbfa20011    ; 007e4: s_cbranch_scc1 17
    dd 0xca100080, 0x0318011c    ; 007e8: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v24, v28
    dd 0xca10011e, 0x1938011d    ; 007f0: v_dual_mov_b32 v25, v30 :: v_dual_mov_b32 v56, v29
    dd 0xbf88ff83    ; 007f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870002    ; 007fc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x50040402    ; 00800: v_add_nc_u64_e32 v[2:3], s[2:3], v[2:3]
    dd 0xbf880f9f    ; 00804: s_wait_alu depctr_va_vdst(0)
    dd 0xee05c07c, 0x00000020, 0x00b00002    ; 00808: global_load_b128 v[32:35], v[2:3], off offset:45056
    dd 0xbfc00000    ; 00814: s_wait_loadcnt 0x0
    dd 0xca10011f, 0x391a0120    ; 00818: v_dual_mov_b32 v57, v31 :: v_dual_mov_b32 v26, v32
    dd 0xca100122, 0x1b3a0121    ; 00820: v_dual_mov_b32 v27, v34 :: v_dual_mov_b32 v58, v33
    dd 0x7e760323    ; 00828: v_mov_b32_e32 v59, v35
    dd 0x840205c1    ; 0082c: s_lshl_b32 s2, -1, s5
    dd 0x8b6a017e    ; 00830: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbe821e02    ; 00834: s_not_b32 s2, s2
    dd 0xbfa40033    ; 00838: s_cbranch_vccnz 51
    dd 0xbf88ff83    ; 0083c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552005, 0x00010002, 0x03400102    ; 00840: v_dual_lshrrev_b32 v2, s5, v1 :: v_dual_bitop2_b32 v3, s2, v1 bitop3:0x40
    dd 0xbf870001    ; 0084c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf452082, 0x00020081, 0x1c540302    ; 00850: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0xbf880f9f    ; 0085c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00860: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00868: s_wait_dscnt 0x0
    dd 0x7c920503    ; 0086c: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00870: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00878: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 0087c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01250080, 0x246a2425    ; 00880: v_dual_cndmask_b32 v37, 0, v37, s1 :: v_dual_cndmask_b32 v36, 0, v36, vcc_lo
    dd 0xcf249080, 0x6a040080, 0x05010504    ; 0088c: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s1
    dd 0xbf068104    ; 00898: s_cmp_eq_u32 s4, 1
    dd 0xbfa2001a    ; 0089c: s_cbranch_scc1 26
    dd 0xbf88ff83    ; 008a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000200    ; 008a4: v_or_b32_e32 v2, 0x200, v1
    dd 0xd6340103, 0x1bfc0501, 0x00000200    ; 008ac: v_bitop3_b32 v3, v1, s2, 0x200 bitop3:0xc8
    dd 0xbf870091    ; 008b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 008bc: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 008c8: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 008cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 008d0: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 008d8: s_wait_dscnt 0x0
    dd 0x7c920503    ; 008dc: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 008e0: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 008e8: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 008ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01270080, 0x266a2627    ; 008f0: v_dual_cndmask_b32 v39, 0, v39, s1 :: v_dual_cndmask_b32 v38, 0, v38, vcc_lo
    dd 0xcf249080, 0x6a060080, 0x07010706    ; 008fc: v_dual_cndmask_b32 v6, 0, v6, vcc_lo :: v_dual_cndmask_b32 v7, 0, v7, s1
    dd 0x8b017e0e    ; 00908: s_and_b32 s1, s14, exec_lo
    dd 0xbfa10035    ; 0090c: s_cbranch_scc0 53
    dd 0xbf88ff83    ; 00910: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000400    ; 00914: v_or_b32_e32 v2, 0x400, v1
    dd 0xd634011c, 0x1bfc0501, 0x00000400    ; 0091c: v_bitop3_b32 v28, v1, s2, 0x400 bitop3:0xc8
    dd 0xbf870091    ; 00928: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1d541c03    ; 0092c: v_dual_lshrrev_b32 v3, s5, v2 :: v_dual_bitop2_b32 v29, 1, v28 bitop3:0x54
    dd 0x30060682    ; 00938: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf880f9f    ; 0093c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00940: ds_load_b32 v3, v3 offset:60
    dd 0xbfc60000    ; 00948: s_wait_dscnt 0x0
    dd 0x7c92071c    ; 0094c: v_cmp_lt_u32_e32 vcc_lo, v28, v3
    dd 0xd4490001, 0x0202071d    ; 00950: v_cmp_lt_u32_e64 s1, v29, v3
    dd 0x8c6a6a01    ; 00958: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 0095c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01290080, 0x286a2829    ; 00960: v_dual_cndmask_b32 v41, 0, v41, s1 :: v_dual_cndmask_b32 v40, 0, v40, vcc_lo
    dd 0xcf249080, 0x6a080080, 0x09010908    ; 0096c: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s1
    dd 0xbf0aff07, 0x00000800    ; 00978: s_cmp_lt_u32 s7, 0x800
    dd 0xbfa20018    ; 00980: s_cbranch_scc1 24
    dd 0x4a0404ff, 0x00000200    ; 00984: v_add_nc_u32_e32 v2, 0x200, v2
    dd 0xbf88ff83    ; 0098c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 00990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32060405    ; 00994: v_lshrrev_b32_e32 v3, s5, v2
    dd 0xcf452082, 0x00030002, 0x02400203    ; 00998: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xbf880f9f    ; 009a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 009a8: ds_load_b32 v3, v3 offset:60
    dd 0x38380481    ; 009b0: v_or_b32_e32 v28, 1, v2
    dd 0xbfc60000    ; 009b4: s_wait_dscnt 0x0
    dd 0x7c920702    ; 009b8: v_cmp_lt_u32_e32 vcc_lo, v2, v3
    dd 0xbf8704a2    ; 009bc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4490001, 0x0202071c    ; 009c0: v_cmp_lt_u32_e64 s1, v28, v3
    dd 0x8c6a6a01    ; 009c8: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xcf249080, 0x012b0080, 0x2a6a2a2b    ; 009cc: v_dual_cndmask_b32 v43, 0, v43, s1 :: v_dual_cndmask_b32 v42, 0, v42, vcc_lo
    dd 0xcf249080, 0x010b0080, 0x0a6a0a0b    ; 009d8: v_dual_cndmask_b32 v11, 0, v11, s1 :: v_dual_cndmask_b32 v10, 0, v10, vcc_lo
    dd 0x8b017e0d    ; 009e4: s_and_b32 s1, s13, exec_lo
    dd 0xbfa10037    ; 009e8: s_cbranch_scc0 55
    dd 0xbf88ff83    ; 009ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000800    ; 009f0: v_or_b32_e32 v2, 0x800, v1
    dd 0xd6340103, 0x1bfc0501, 0x00000800    ; 009f8: v_bitop3_b32 v3, v1, s2, 0x800 bitop3:0xc8
    dd 0xbf870091    ; 00a04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00a08: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00a14: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00a18: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00a1c: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00a24: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00a28: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00a2c: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00a34: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00a38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x012d0080, 0x2c6a2c2d    ; 00a3c: v_dual_cndmask_b32 v45, 0, v45, s1 :: v_dual_cndmask_b32 v44, 0, v44, vcc_lo
    dd 0xcf249080, 0x6a0c0080, 0x0d010d0c    ; 00a48: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_cndmask_b32 v13, 0, v13, s1
    dd 0xbf0aff07, 0x00000c00    ; 00a54: s_cmp_lt_u32 s7, 0xc00
    dd 0xbfa2001a    ; 00a5c: s_cbranch_scc1 26
    dd 0xbf88ff83    ; 00a60: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000a00    ; 00a64: v_or_b32_e32 v2, 0xa00, v1
    dd 0xd6340103, 0x1bfc0501, 0x00000a00    ; 00a6c: v_bitop3_b32 v3, v1, s2, 0xa00 bitop3:0xc8
    dd 0xbf870091    ; 00a78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00a7c: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00a88: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00a90: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00a98: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00a9c: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00aa0: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00aa8: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00aac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x012f0080, 0x2e6a2e2f    ; 00ab0: v_dual_cndmask_b32 v47, 0, v47, s1 :: v_dual_cndmask_b32 v46, 0, v46, vcc_lo
    dd 0xcf249080, 0x6a0e0080, 0x0f010f0e    ; 00abc: v_dual_cndmask_b32 v14, 0, v14, vcc_lo :: v_dual_cndmask_b32 v15, 0, v15, s1
    dd 0x8b017e0b    ; 00ac8: s_and_b32 s1, s11, exec_lo
    dd 0xbfa10035    ; 00acc: s_cbranch_scc0 53
    dd 0xbf88ff83    ; 00ad0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00000c00    ; 00ad4: v_or_b32_e32 v2, 0xc00, v1
    dd 0xd634011c, 0x1bfc0501, 0x00000c00    ; 00adc: v_bitop3_b32 v28, v1, s2, 0xc00 bitop3:0xc8
    dd 0xbf870091    ; 00ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1d541c03    ; 00aec: v_dual_lshrrev_b32 v3, s5, v2 :: v_dual_bitop2_b32 v29, 1, v28 bitop3:0x54
    dd 0x30060682    ; 00af8: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf880f9f    ; 00afc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00b00: ds_load_b32 v3, v3 offset:60
    dd 0xbfc60000    ; 00b08: s_wait_dscnt 0x0
    dd 0x7c92071c    ; 00b0c: v_cmp_lt_u32_e32 vcc_lo, v28, v3
    dd 0xd4490001, 0x0202071d    ; 00b10: v_cmp_lt_u32_e64 s1, v29, v3
    dd 0x8c6a6a01    ; 00b18: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00b1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01310080, 0x306a3031    ; 00b20: v_dual_cndmask_b32 v49, 0, v49, s1 :: v_dual_cndmask_b32 v48, 0, v48, vcc_lo
    dd 0xcf249080, 0x6a100080, 0x11011110    ; 00b2c: v_dual_cndmask_b32 v16, 0, v16, vcc_lo :: v_dual_cndmask_b32 v17, 0, v17, s1
    dd 0xbf0aff07, 0x00001000    ; 00b38: s_cmp_lt_u32 s7, 0x1000
    dd 0xbfa20018    ; 00b40: s_cbranch_scc1 24
    dd 0x4a0404ff, 0x00000200    ; 00b44: v_add_nc_u32_e32 v2, 0x200, v2
    dd 0xbf88ff83    ; 00b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 00b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32060405    ; 00b54: v_lshrrev_b32_e32 v3, s5, v2
    dd 0xcf452082, 0x00030002, 0x02400203    ; 00b58: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x40
    dd 0xbf880f9f    ; 00b64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00b68: ds_load_b32 v3, v3 offset:60
    dd 0x38380481    ; 00b70: v_or_b32_e32 v28, 1, v2
    dd 0xbfc60000    ; 00b74: s_wait_dscnt 0x0
    dd 0x7c920702    ; 00b78: v_cmp_lt_u32_e32 vcc_lo, v2, v3
    dd 0xbf8704a2    ; 00b7c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4490001, 0x0202071c    ; 00b80: v_cmp_lt_u32_e64 s1, v28, v3
    dd 0x8c6a6a01    ; 00b88: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xcf249080, 0x01330080, 0x326a3233    ; 00b8c: v_dual_cndmask_b32 v51, 0, v51, s1 :: v_dual_cndmask_b32 v50, 0, v50, vcc_lo
    dd 0xcf249080, 0x01130080, 0x126a1213    ; 00b98: v_dual_cndmask_b32 v19, 0, v19, s1 :: v_dual_cndmask_b32 v18, 0, v18, vcc_lo
    dd 0x8b017e09    ; 00ba4: s_and_b32 s1, s9, exec_lo
    dd 0xbfa10037    ; 00ba8: s_cbranch_scc0 55
    dd 0xbf88ff83    ; 00bac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00001000    ; 00bb0: v_or_b32_e32 v2, 0x1000, v1
    dd 0xd6340103, 0x1bfc0501, 0x00001000    ; 00bb8: v_bitop3_b32 v3, v1, s2, 0x1000 bitop3:0xc8
    dd 0xbf870091    ; 00bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00bc8: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00bd4: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00bdc: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00be4: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00be8: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00bec: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00bf4: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00bf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01350080, 0x346a3435    ; 00bfc: v_dual_cndmask_b32 v53, 0, v53, s1 :: v_dual_cndmask_b32 v52, 0, v52, vcc_lo
    dd 0xcf249080, 0x6a140080, 0x15011514    ; 00c08: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_cndmask_b32 v21, 0, v21, s1
    dd 0xbf0aff07, 0x00001400    ; 00c14: s_cmp_lt_u32 s7, 0x1400
    dd 0xbfa2001a    ; 00c1c: s_cbranch_scc1 26
    dd 0xbf88ff83    ; 00c20: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00001200    ; 00c24: v_or_b32_e32 v2, 0x1200, v1
    dd 0xd6340103, 0x1bfc0501, 0x00001200    ; 00c2c: v_bitop3_b32 v3, v1, s2, 0x1200 bitop3:0xc8
    dd 0xbf870091    ; 00c38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540302    ; 00c3c: v_dual_lshrrev_b32 v2, s5, v2 :: v_dual_bitop2_b32 v28, 1, v3 bitop3:0x54
    dd 0x30040482    ; 00c48: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf880f9f    ; 00c4c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00c50: ds_load_b32 v2, v2 offset:60
    dd 0xbfc60000    ; 00c58: s_wait_dscnt 0x0
    dd 0x7c920503    ; 00c5c: v_cmp_lt_u32_e32 vcc_lo, v3, v2
    dd 0xd4490001, 0x0202051c    ; 00c60: v_cmp_lt_u32_e64 s1, v28, v2
    dd 0x8c6a6a01    ; 00c68: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00c6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01370080, 0x366a3637    ; 00c70: v_dual_cndmask_b32 v55, 0, v55, s1 :: v_dual_cndmask_b32 v54, 0, v54, vcc_lo
    dd 0xcf249080, 0x6a160080, 0x17011716    ; 00c7c: v_dual_cndmask_b32 v22, 0, v22, vcc_lo :: v_dual_cndmask_b32 v23, 0, v23, s1
    dd 0x8b017e08    ; 00c88: s_and_b32 s1, s8, exec_lo
    dd 0xbfa10035    ; 00c8c: s_cbranch_scc0 53
    dd 0xbf88ff83    ; 00c90: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380402ff, 0x00001400    ; 00c94: v_or_b32_e32 v2, 0x1400, v1
    dd 0xd6340101, 0x1bfc0501, 0x00001400    ; 00c9c: v_bitop3_b32 v1, v1, s2, 0x1400 bitop3:0xc8
    dd 0xbf870091    ; 00ca8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552005, 0x00020081, 0x1c540103    ; 00cac: v_dual_lshrrev_b32 v3, s5, v2 :: v_dual_bitop2_b32 v28, 1, v1 bitop3:0x54
    dd 0x30060682    ; 00cb8: v_lshlrev_b32_e32 v3, 2, v3
    dd 0xbf880f9f    ; 00cbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x03000003    ; 00cc0: ds_load_b32 v3, v3 offset:60
    dd 0xbfc60000    ; 00cc8: s_wait_dscnt 0x0
    dd 0x7c920701    ; 00ccc: v_cmp_lt_u32_e32 vcc_lo, v1, v3
    dd 0xd4490001, 0x0202071c    ; 00cd0: v_cmp_lt_u32_e64 s1, v28, v3
    dd 0x8c6a6a01    ; 00cd8: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xbf870009    ; 00cdc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf249080, 0x01390080, 0x386a3839    ; 00ce0: v_dual_cndmask_b32 v57, 0, v57, s1 :: v_dual_cndmask_b32 v56, 0, v56, vcc_lo
    dd 0xcf249080, 0x6a180080, 0x19011918    ; 00cec: v_dual_cndmask_b32 v24, 0, v24, vcc_lo :: v_dual_cndmask_b32 v25, 0, v25, s1
    dd 0xbf0aff07, 0x00001800    ; 00cf8: s_cmp_lt_u32 s7, 0x1800
    dd 0xbfa20018    ; 00d00: s_cbranch_scc1 24
    dd 0x4a0204ff, 0x00000200    ; 00d04: v_add_nc_u32_e32 v1, 0x200, v2
    dd 0xbf870091    ; 00d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32040205    ; 00d10: v_lshrrev_b32_e32 v2, s5, v1
    dd 0xcf452082, 0x00020002, 0x01400102    ; 00d14: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_bitop2_b32 v1, s2, v1 bitop3:0x40
    dd 0xbf880f9f    ; 00d20: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d8003c, 0x02000002    ; 00d24: ds_load_b32 v2, v2 offset:60
    dd 0xbf88ff87    ; 00d2c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x38060281    ; 00d30: v_or_b32_e32 v3, 1, v1
    dd 0xbfc60000    ; 00d34: s_wait_dscnt 0x0
    dd 0x7c920501    ; 00d38: v_cmp_lt_u32_e32 vcc_lo, v1, v2
    dd 0xbf8704a2    ; 00d3c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4490001, 0x02020503    ; 00d40: v_cmp_lt_u32_e64 s1, v3, v2
    dd 0x8c6a6a01    ; 00d48: s_or_b32 vcc_lo, s1, vcc_lo
    dd 0xcf249080, 0x013b0080, 0x3a6a3a3b    ; 00d4c: v_dual_cndmask_b32 v59, 0, v59, s1 :: v_dual_cndmask_b32 v58, 0, v58, vcc_lo
    dd 0xcf249080, 0x011b0080, 0x1a6a1a1b    ; 00d58: v_dual_cndmask_b32 v27, 0, v27, s1 :: v_dual_cndmask_b32 v26, 0, v26, vcc_lo
    dd 0x8aa28106    ; 00d64: s_max_u32 s34, s6, 1
    dd 0xbf068004    ; 00d68: s_cmp_eq_u32 s4, 0
    dd 0x981380c1    ; 00d6c: s_cselect_b32 s19, -1, 0
    dd 0xbf870009    ; 00d70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a137e    ; 00d74: s_and_b32 vcc_lo, exec_lo, s19
    dd 0xbfa40fad    ; 00d78: s_cbranch_vccnz 4013
    dd 0x7c960a22    ; 00d7c: v_cmp_le_u32_e32 vcc_lo, s34, v5
    dd 0x020a0a80    ; 00d80: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x7c960822    ; 00d84: v_cmp_le_u32_e32 vcc_lo, s34, v4
    dd 0x02080880    ; 00d88: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x7c9a4a0a    ; 00d8c: v_cmp_ne_u32_e32 vcc_lo, s10, v37
    dd 0xbf8701c4    ; 00d90: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x02020a80    ; 00d94: v_cndmask_b32_e32 v1, 0, v5, vcc_lo
    dd 0x7c960c22    ; 00d98: v_cmp_le_u32_e32 vcc_lo, s34, v6
    dd 0x020c0c80    ; 00d9c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0xbf88ff83    ; 00da0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28040304    ; 00da4: v_max_u32_e32 v2, v4, v1
    dd 0x7c94480a    ; 00da8: v_cmp_eq_u32_e32 vcc_lo, s10, v36
    dd 0xbf870122    ; 00dac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00db0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c944c0a    ; 00db4: v_cmp_eq_u32_e32 vcc_lo, s10, v38
    dd 0x28040d01    ; 00db8: v_max_u32_e32 v2, v1, v6
    dd 0xbf870141    ; 00dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00dc0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c960e22    ; 00dc4: v_cmp_le_u32_e32 vcc_lo, s34, v7
    dd 0x020e0e80    ; 00dc8: v_cndmask_b32_e32 v7, 0, v7, vcc_lo
    dd 0x7c944e0a    ; 00dcc: v_cmp_eq_u32_e32 vcc_lo, s10, v39
    dd 0x28040f01    ; 00dd0: v_max_u32_e32 v2, v1, v7
    dd 0xbf870001    ; 00dd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x02020302    ; 00dd8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088204    ; 00ddc: s_cmp_gt_u32 s4, 2
    dd 0x981280c1    ; 00de0: s_cselect_b32 s18, -1, 0
    dd 0xbf0a8304    ; 00de4: s_cmp_lt_u32 s4, 3
    dd 0xbfa20019    ; 00de8: s_cbranch_scc1 25
    dd 0x7c961022    ; 00dec: v_cmp_le_u32_e32 vcc_lo, s34, v8
    dd 0x02101080    ; 00df0: v_cndmask_b32_e32 v8, 0, v8, vcc_lo
    dd 0x7c961222    ; 00df4: v_cmp_le_u32_e32 vcc_lo, s34, v9
    dd 0x02121280    ; 00df8: v_cndmask_b32_e32 v9, 0, v9, vcc_lo
    dd 0xbf88ff83    ; 00dfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 00e00: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041101    ; 00e04: v_max_u32_e32 v2, v1, v8
    dd 0x7c94500a    ; 00e08: v_cmp_eq_u32_e32 vcc_lo, s10, v40
    dd 0x02020302    ; 00e0c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961422    ; 00e10: v_cmp_le_u32_e32 vcc_lo, s34, v10
    dd 0x02141480    ; 00e14: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0xbf870123    ; 00e18: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041301    ; 00e1c: v_max_u32_e32 v2, v1, v9
    dd 0x7c94520a    ; 00e20: v_cmp_eq_u32_e32 vcc_lo, s10, v41
    dd 0x02020302    ; 00e24: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c94540a    ; 00e28: v_cmp_eq_u32_e32 vcc_lo, s10, v42
    dd 0xbf870092    ; 00e2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041501    ; 00e30: v_max_u32_e32 v2, v1, v10
    dd 0x02020302    ; 00e34: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961622    ; 00e38: v_cmp_le_u32_e32 vcc_lo, s34, v11
    dd 0x02161680    ; 00e3c: v_cndmask_b32_e32 v11, 0, v11, vcc_lo
    dd 0x7c94560a    ; 00e40: v_cmp_eq_u32_e32 vcc_lo, s10, v43
    dd 0xbf870092    ; 00e44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041701    ; 00e48: v_max_u32_e32 v2, v1, v11
    dd 0x02020302    ; 00e4c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088404    ; 00e50: s_cmp_gt_u32 s4, 4
    dd 0x981080c1    ; 00e54: s_cselect_b32 s16, -1, 0
    dd 0xbf0a8504    ; 00e58: s_cmp_lt_u32 s4, 5
    dd 0xbfa1034e    ; 00e5c: s_cbranch_scc0 846
    dd 0xbf088604    ; 00e60: s_cmp_gt_u32 s4, 6
    dd 0x980f80c1    ; 00e64: s_cselect_b32 s15, -1, 0
    dd 0xbf0a8704    ; 00e68: s_cmp_lt_u32 s4, 7
    dd 0xbfa10367    ; 00e6c: s_cbranch_scc0 871
    dd 0xbf088804    ; 00e70: s_cmp_gt_u32 s4, 8
    dd 0x980e80c1    ; 00e74: s_cselect_b32 s14, -1, 0
    dd 0xbf0a8904    ; 00e78: s_cmp_lt_u32 s4, 9
    dd 0xbfa10380    ; 00e7c: s_cbranch_scc0 896
    dd 0xbf088a04    ; 00e80: s_cmp_gt_u32 s4, 10
    dd 0x980d80c1    ; 00e84: s_cselect_b32 s13, -1, 0
    dd 0xbf0a8b04    ; 00e88: s_cmp_lt_u32 s4, 11
    dd 0xbfa20019    ; 00e8c: s_cbranch_scc1 25
    dd 0x7c963022    ; 00e90: v_cmp_le_u32_e32 vcc_lo, s34, v24
    dd 0x02303080    ; 00e94: v_cndmask_b32_e32 v24, 0, v24, vcc_lo
    dd 0x7c963222    ; 00e98: v_cmp_le_u32_e32 vcc_lo, s34, v25
    dd 0x02323280    ; 00e9c: v_cndmask_b32_e32 v25, 0, v25, vcc_lo
    dd 0xbf88ff83    ; 00ea0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 00ea4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28043101    ; 00ea8: v_max_u32_e32 v2, v1, v24
    dd 0x7c94700a    ; 00eac: v_cmp_eq_u32_e32 vcc_lo, s10, v56
    dd 0x02020302    ; 00eb0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c963422    ; 00eb4: v_cmp_le_u32_e32 vcc_lo, s34, v26
    dd 0x02343480    ; 00eb8: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0xbf870123    ; 00ebc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28043301    ; 00ec0: v_max_u32_e32 v2, v1, v25
    dd 0x7c94720a    ; 00ec4: v_cmp_eq_u32_e32 vcc_lo, s10, v57
    dd 0x02020302    ; 00ec8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c94740a    ; 00ecc: v_cmp_eq_u32_e32 vcc_lo, s10, v58
    dd 0xbf870092    ; 00ed0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28043501    ; 00ed4: v_max_u32_e32 v2, v1, v26
    dd 0x02020302    ; 00ed8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c963622    ; 00edc: v_cmp_le_u32_e32 vcc_lo, s34, v27
    dd 0x02363680    ; 00ee0: v_cndmask_b32_e32 v27, 0, v27, vcc_lo
    dd 0x7c94760a    ; 00ee4: v_cmp_eq_u32_e32 vcc_lo, s10, v59
    dd 0xbf870092    ; 00ee8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28043701    ; 00eec: v_max_u32_e32 v2, v1, v27
    dd 0x02020302    ; 00ef0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x308c8a82    ; 00ef4: v_lshlrev_b32_e32 v70, 2, v69
    dd 0xd44a0001, 0x02028a80    ; 00ef8: v_cmp_eq_u32_e64 s1, 0, v69
    dd 0xbe880080    ; 00f00: s_mov_b32 s8, 0
    dd 0x3a8e8cc0    ; 00f04: v_xor_b32_e32 v71, 64, v70
    dd 0x3a908ca0    ; 00f08: v_xor_b32_e32 v72, 32, v70
    dd 0x3a928c90    ; 00f0c: v_xor_b32_e32 v73, 16, v70
    dd 0x3a948c88    ; 00f10: v_xor_b32_e32 v74, 8, v70
    dd 0x3a968c84    ; 00f14: v_xor_b32_e32 v75, 4, v70
    dd 0xbf880f83    ; 00f18: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x02000147    ; 00f1c: ds_bpermute_b32 v2, v71, v1
    dd 0xbfc60000    ; 00f24: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f28: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f2c: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f30: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x02000148    ; 00f34: ds_bpermute_b32 v2, v72, v1
    dd 0xbfc60000    ; 00f3c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f44: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x02000149    ; 00f4c: ds_bpermute_b32 v2, v73, v1
    dd 0xbfc60000    ; 00f54: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f5c: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f60: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0200014a    ; 00f64: ds_bpermute_b32 v2, v74, v1
    dd 0xbfc60000    ; 00f6c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f74: v_max_u32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 00f78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0200014b    ; 00f7c: ds_bpermute_b32 v2, v75, v1
    dd 0xbe822001    ; 00f84: s_and_saveexec_b32 s2, s1
    dd 0xbfa50007    ; 00f88: s_cbranch_execz 7
    dd 0xbfc60000    ; 00f8c: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 00f90: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28020501    ; 00f94: v_max_u32_e32 v1, v1, v2
    dd 0x7e040280    ; 00f98: v_mov_b32_e32 v2, 0
    dd 0xbf880f9f    ; 00f9c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8200020, 0x00000102    ; 00fa0: ds_max_u32 v2, v1 offset:32
    dd 0x8c7e027e    ; 00fa8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 00fac: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00fb0: s_barrier_signal -1
    dd 0x7e060280    ; 00fb4: v_mov_b32_e32 v3, 0
    dd 0xbf07c10a    ; 00fb8: s_cmp_lg_u32 s10, -1
    dd 0xbe8200c1    ; 00fbc: s_mov_b32 s2, -1
    dd 0x828b803d    ; 00fc0: s_sub_co_ci_u32 s11, s61, 0
    dd 0xbf94ffff    ; 00fc4: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 00fc8: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8d80020, 0x01000003    ; 00fcc: ds_load_b32 v1, v3 offset:32
    dd 0xbfc60000    ; 00fd4: s_wait_dscnt 0x0
    dd 0x7e460501    ; 00fd8: v_readfirstlane_b32 s35, v1
    dd 0xbf0a2223    ; 00fdc: s_cmp_lt_u32 s35, s34
    dd 0xbfa20348    ; 00fe0: s_cbranch_scc1 840
    dd 0x30020082    ; 00fe4: v_lshlrev_b32_e32 v1, 2, v0
    dd 0x163898ff, 0x00000404    ; 00fe8: v_mul_u32_u24_e32 v28, 0x404, v76
    dd 0xd44c0002, 0x02028a82    ; 00ff0: v_cmp_gt_u32_e64 s2, 2, v69
    dd 0xd44c0003, 0x02028a84    ; 00ff8: v_cmp_gt_u32_e64 s3, 4, v69
    dd 0xd44c0004, 0x02028a88    ; 01000: v_cmp_gt_u32_e64 s4, 8, v69
    dd 0x4a0402ff, 0x0000007c    ; 01008: v_add_nc_u32_e32 v2, 0x7c, v1
    dd 0xd44c0005, 0x02028a90    ; 01010: v_cmp_gt_u32_e64 s5, 16, v69
    dd 0xd44a0006, 0x02028a9f    ; 01018: v_cmp_eq_u32_e64 s6, 31, v69
    dd 0xd44a0007, 0x020200ff, 0x000000ff    ; 01020: v_cmp_eq_u32_e64 s7, 0xff, v0
    dd 0xbe8800ff, 0x0000007c    ; 0102c: s_mov_b32 s8, 0x7c
    dd 0xbf870259    ; 01034: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0xcf212081, 0x00000008, 0x1d400222    ; 01038: v_dual_mov_b32 v34, 1 :: v_dual_bitop2_b32 v29, s8, v2 bitop3:0x40
    dd 0x4a3c02ff, 0x00000078    ; 01044: v_add_nc_u32_e32 v30, 0x78, v1
    dd 0x4a3e02ff, 0x00000070    ; 0104c: v_add_nc_u32_e32 v31, 0x70, v1
    dd 0xca2000c1, 0x232002ff, 0x00000060    ; 01054: v_dual_mov_b32 v35, -1 :: v_dual_add_nc_u32 v32, 0x60, v1
    dd 0xd6340521, 0x8bfd8101, 0x0000007c    ; 01060: v_bitop3_b32 v33, v1, 64, 0x7c bitop3:0x6c
    dd 0x363c3cff, 0x0000007c    ; 0106c: v_and_b32_e32 v30, 0x7c, v30
    dd 0xbf870214    ; 01074: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x363e3eff, 0x0000007c    ; 01078: v_and_b32_e32 v31, 0x7c, v31
    dd 0x364040ff, 0x0000007c    ; 01080: v_and_b32_e32 v32, 0x7c, v32
    dd 0xbfa00030    ; 01088: s_branch 48
    dd 0x8c7e087e    ; 0108c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 01090: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01094: s_barrier_signal -1
    dd 0xbf94ffff    ; 01098: s_barrier_wait 0xffff
    dd 0xbf883f83    ; 0109c: s_wait_alu depctr_va_vdst(3) depctr_vm_vsrc(0)
    dd 0xd8d80034, 0x01000003    ; 010a0: ds_load_b32 v1, v3 offset:52
    dd 0xbfc60000    ; 010a8: s_wait_dscnt 0x0
    dd 0x7e100501    ; 010ac: v_readfirstlane_b32 s8, v1
    dd 0xbf06c108    ; 010b0: s_cmp_eq_u32 s8, -1
    dd 0xbfa2001f    ; 010b4: s_cbranch_scc1 31
    dd 0xbf882f9f    ; 010b8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbf80030, 0x3c000003    ; 010bc: ds_load_b96 v[60:62], v3 offset:48
    dd 0x840b24c1    ; 010c4: s_lshl_b32 s11, -1, s36
    dd 0xbfc60000    ; 010c8: s_wait_dscnt 0x0
    dd 0x7e12053c    ; 010cc: v_readfirstlane_b32 s9, v60
    dd 0x84092409    ; 010d0: s_lshl_b32 s9, s9, s36
    dd 0xbf870009    ; 010d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81a30923    ; 010d8: s_sub_co_i32 s35, s35, s9
    dd 0xbe891e0b    ; 010dc: s_not_b32 s9, s11
    dd 0x818b2223    ; 010e0: s_sub_co_i32 s11, s35, s34
    dd 0x81a50923    ; 010e4: s_sub_co_i32 s37, s35, s9
    dd 0xbf08090b    ; 010e8: s_cmp_gt_u32 s11, s9
    dd 0x7e16053e    ; 010ec: v_readfirstlane_b32 s11, v62
    dd 0x98222225    ; 010f0: s_cselect_b32 s34, s37, s34
    dd 0xbf0aff08, 0x00000201    ; 010f4: s_cmp_lt_u32 s8, 0x201
    dd 0x982580c1    ; 010fc: s_cselect_b32 s37, -1, 0
    dd 0xbf08ff08, 0x00000200    ; 01100: s_cmp_gt_u32 s8, 0x200
    dd 0x980980c1    ; 01108: s_cselect_b32 s9, -1, 0
    dd 0xbf068024    ; 0110c: s_cmp_eq_u32 s36, 0
    dd 0x982480c1    ; 01110: s_cselect_b32 s36, -1, 0
    dd 0xbf8704a9    ; 01114: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x8b092409    ; 01118: s_and_b32 s9, s9, s36
    dd 0x8c242425    ; 0111c: s_or_b32 s36, s37, s36
    dd 0x8c250924    ; 01120: s_or_b32 s37, s36, s9
    dd 0xbf870009    ; 01124: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b257e25    ; 01128: s_and_b32 s37, s37, exec_lo
    dd 0xbfa10007    ; 0112c: s_cbranch_scc0 7
    dd 0xbfa002f1    ; 01130: s_branch 753
    dd 0xbe8900c1    ; 01134: s_mov_b32 s9, -1
    dd 0xbea400c1    ; 01138: s_mov_b32 s36, -1
    dd 0xbf870499    ; 0113c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c250924    ; 01140: s_or_b32 s37, s36, s9
    dd 0x8b257e25    ; 01144: s_and_b32 s37, s37, exec_lo
    dd 0xbfa202eb    ; 01148: s_cbranch_scc1 747
    dd 0x81882223    ; 0114c: s_sub_co_i32 s8, s35, s34
    dd 0xbf870499    ; 01150: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe890a08    ; 01154: s_clz_i32_u32 s9, s8
    dd 0x81890998    ; 01158: s_sub_co_i32 s9, 24, s9
    dd 0xbf08ff08, 0x000000ff    ; 0115c: s_cmp_gt_u32 s8, 0xff
    dd 0x98248009    ; 01164: s_cselect_b32 s36, s9, 0
    dd 0x8b6a137e    ; 01168: s_and_b32 vcc_lo, exec_lo, s19
    dd 0xbfa40043    ; 0116c: s_cbranch_vccnz 67
    dd 0x7c960822    ; 01170: v_cmp_le_u32_e32 vcc_lo, s34, v4
    dd 0xd44e0008, 0x02020823    ; 01174: v_cmp_ge_u32_e64 s8, s35, v4
    dd 0x8b09086a    ; 0117c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01180: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01184: s_and_saveexec_b32 s8, s9
    dd 0xbfa50008    ; 01188: s_cbranch_execz 8
    dd 0x4c020823    ; 0118c: v_sub_nc_u32_e32 v1, s35, v4
    dd 0xbf870091    ; 01190: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01194: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01198: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 011a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 011a4: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 011ac: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960a22    ; 011b0: v_cmp_le_u32_e32 vcc_lo, s34, v5
    dd 0xd44e0008, 0x02020a23    ; 011b4: v_cmp_ge_u32_e64 s8, s35, v5
    dd 0x8b09086a    ; 011bc: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 011c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 011c4: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 011c8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 011cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c020a23    ; 011d0: v_sub_nc_u32_e32 v1, s35, v5
    dd 0xbf870091    ; 011d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 011d8: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 011dc: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 011e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 011e8: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 011f0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960c22    ; 011f4: v_cmp_le_u32_e32 vcc_lo, s34, v6
    dd 0xd44e0008, 0x02020c23    ; 011f8: v_cmp_ge_u32_e64 s8, s35, v6
    dd 0x8b09086a    ; 01200: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01204: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01208: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 0120c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01210: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c020c23    ; 01214: v_sub_nc_u32_e32 v1, s35, v6
    dd 0xbf870091    ; 01218: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 0121c: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01220: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01228: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0122c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01234: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960e22    ; 01238: v_cmp_le_u32_e32 vcc_lo, s34, v7
    dd 0xd44e0008, 0x02020e23    ; 0123c: v_cmp_ge_u32_e64 s8, s35, v7
    dd 0x8b09086a    ; 01244: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01248: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0124c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01250: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01254: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c020e23    ; 01258: v_sub_nc_u32_e32 v1, s35, v7
    dd 0xbf870091    ; 0125c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01260: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01264: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 0126c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01270: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01278: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 0127c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e12    ; 01280: s_and_b32 s8, s18, exec_lo
    dd 0xbfa20009    ; 01284: s_cbranch_scc1 9
    dd 0x8b087e10    ; 01288: s_and_b32 s8, s16, exec_lo
    dd 0xbfa2004e    ; 0128c: s_cbranch_scc1 78
    dd 0x8b087e0f    ; 01290: s_and_b32 s8, s15, exec_lo
    dd 0xbfa20093    ; 01294: s_cbranch_scc1 147
    dd 0x8b087e0e    ; 01298: s_and_b32 s8, s14, exec_lo
    dd 0xbfa200d8    ; 0129c: s_cbranch_scc1 216
    dd 0x8b087e0d    ; 012a0: s_and_b32 s8, s13, exec_lo
    dd 0xbfa2011d    ; 012a4: s_cbranch_scc1 285
    dd 0xbfa00160    ; 012a8: s_branch 352
    dd 0x7c961022    ; 012ac: v_cmp_le_u32_e32 vcc_lo, s34, v8
    dd 0xd44e0008, 0x02021023    ; 012b0: v_cmp_ge_u32_e64 s8, s35, v8
    dd 0x8b09086a    ; 012b8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 012bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 012c0: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 012c4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 012c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021023    ; 012cc: v_sub_nc_u32_e32 v1, s35, v8
    dd 0xbf870091    ; 012d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 012d4: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 012d8: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 012e0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 012e4: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 012ec: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961222    ; 012f0: v_cmp_le_u32_e32 vcc_lo, s34, v9
    dd 0xd44e0008, 0x02021223    ; 012f4: v_cmp_ge_u32_e64 s8, s35, v9
    dd 0x8b09086a    ; 012fc: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01300: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01304: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01308: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0130c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021223    ; 01310: v_sub_nc_u32_e32 v1, s35, v9
    dd 0xbf870091    ; 01314: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01318: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 0131c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01324: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01328: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01330: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961422    ; 01334: v_cmp_le_u32_e32 vcc_lo, s34, v10
    dd 0xd44e0008, 0x02021423    ; 01338: v_cmp_ge_u32_e64 s8, s35, v10
    dd 0x8b09086a    ; 01340: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01344: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01348: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 0134c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01350: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021423    ; 01354: v_sub_nc_u32_e32 v1, s35, v10
    dd 0xbf870091    ; 01358: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 0135c: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01360: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01368: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0136c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01374: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961622    ; 01378: v_cmp_le_u32_e32 vcc_lo, s34, v11
    dd 0xd44e0008, 0x02021623    ; 0137c: v_cmp_ge_u32_e64 s8, s35, v11
    dd 0x8b09086a    ; 01384: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01388: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0138c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01390: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01394: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021623    ; 01398: v_sub_nc_u32_e32 v1, s35, v11
    dd 0xbf870091    ; 0139c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 013a0: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 013a4: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 013ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 013b0: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 013b8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 013bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e10    ; 013c0: s_and_b32 s8, s16, exec_lo
    dd 0xbfa1ffb2    ; 013c4: s_cbranch_scc0 65458
    dd 0x7c961822    ; 013c8: v_cmp_le_u32_e32 vcc_lo, s34, v12
    dd 0xd44e0008, 0x02021823    ; 013cc: v_cmp_ge_u32_e64 s8, s35, v12
    dd 0x8b09086a    ; 013d4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 013d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 013dc: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 013e0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 013e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021823    ; 013e8: v_sub_nc_u32_e32 v1, s35, v12
    dd 0xbf870091    ; 013ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 013f0: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 013f4: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 013fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01400: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01408: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961a22    ; 0140c: v_cmp_le_u32_e32 vcc_lo, s34, v13
    dd 0xd44e0008, 0x02021a23    ; 01410: v_cmp_ge_u32_e64 s8, s35, v13
    dd 0x8b09086a    ; 01418: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0141c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01420: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01424: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01428: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021a23    ; 0142c: v_sub_nc_u32_e32 v1, s35, v13
    dd 0xbf870091    ; 01430: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01434: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01438: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01440: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01444: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0144c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961c22    ; 01450: v_cmp_le_u32_e32 vcc_lo, s34, v14
    dd 0xd44e0008, 0x02021c23    ; 01454: v_cmp_ge_u32_e64 s8, s35, v14
    dd 0x8b09086a    ; 0145c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01460: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01464: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01468: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0146c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021c23    ; 01470: v_sub_nc_u32_e32 v1, s35, v14
    dd 0xbf870091    ; 01474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01478: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 0147c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01484: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01488: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01490: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c961e22    ; 01494: v_cmp_le_u32_e32 vcc_lo, s34, v15
    dd 0xd44e0008, 0x02021e23    ; 01498: v_cmp_ge_u32_e64 s8, s35, v15
    dd 0x8b09086a    ; 014a0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 014a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 014a8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 014ac: s_cbranch_execz 9
    dd 0xbf88ff83    ; 014b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c021e23    ; 014b4: v_sub_nc_u32_e32 v1, s35, v15
    dd 0xbf870091    ; 014b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 014bc: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 014c0: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 014c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 014cc: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 014d4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 014d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e0f    ; 014dc: s_and_b32 s8, s15, exec_lo
    dd 0xbfa1ff6d    ; 014e0: s_cbranch_scc0 65389
    dd 0x7c962022    ; 014e4: v_cmp_le_u32_e32 vcc_lo, s34, v16
    dd 0xd44e0008, 0x02022023    ; 014e8: v_cmp_ge_u32_e64 s8, s35, v16
    dd 0x8b09086a    ; 014f0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 014f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 014f8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 014fc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01500: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022023    ; 01504: v_sub_nc_u32_e32 v1, s35, v16
    dd 0xbf870091    ; 01508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 0150c: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01510: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01518: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0151c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01524: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962222    ; 01528: v_cmp_le_u32_e32 vcc_lo, s34, v17
    dd 0xd44e0008, 0x02022223    ; 0152c: v_cmp_ge_u32_e64 s8, s35, v17
    dd 0x8b09086a    ; 01534: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01538: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0153c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01540: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01544: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022223    ; 01548: v_sub_nc_u32_e32 v1, s35, v17
    dd 0xbf870091    ; 0154c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01550: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01554: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 0155c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01560: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01568: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962422    ; 0156c: v_cmp_le_u32_e32 vcc_lo, s34, v18
    dd 0xd44e0008, 0x02022423    ; 01570: v_cmp_ge_u32_e64 s8, s35, v18
    dd 0x8b09086a    ; 01578: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0157c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01580: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01584: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01588: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022423    ; 0158c: v_sub_nc_u32_e32 v1, s35, v18
    dd 0xbf870091    ; 01590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01594: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01598: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 015a0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 015a4: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 015ac: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962622    ; 015b0: v_cmp_le_u32_e32 vcc_lo, s34, v19
    dd 0xd44e0008, 0x02022623    ; 015b4: v_cmp_ge_u32_e64 s8, s35, v19
    dd 0x8b09086a    ; 015bc: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 015c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 015c4: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 015c8: s_cbranch_execz 9
    dd 0xbf88ff83    ; 015cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022623    ; 015d0: v_sub_nc_u32_e32 v1, s35, v19
    dd 0xbf870091    ; 015d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 015d8: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 015dc: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 015e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 015e8: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 015f0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 015f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e0e    ; 015f8: s_and_b32 s8, s14, exec_lo
    dd 0xbfa1ff28    ; 015fc: s_cbranch_scc0 65320
    dd 0x7c962822    ; 01600: v_cmp_le_u32_e32 vcc_lo, s34, v20
    dd 0xd44e0008, 0x02022823    ; 01604: v_cmp_ge_u32_e64 s8, s35, v20
    dd 0x8b09086a    ; 0160c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01610: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01614: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01618: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0161c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022823    ; 01620: v_sub_nc_u32_e32 v1, s35, v20
    dd 0xbf870091    ; 01624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01628: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 0162c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01634: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01638: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01640: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962a22    ; 01644: v_cmp_le_u32_e32 vcc_lo, s34, v21
    dd 0xd44e0008, 0x02022a23    ; 01648: v_cmp_ge_u32_e64 s8, s35, v21
    dd 0x8b09086a    ; 01650: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01654: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01658: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 0165c: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01660: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022a23    ; 01664: v_sub_nc_u32_e32 v1, s35, v21
    dd 0xbf870091    ; 01668: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 0166c: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01670: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01678: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 0167c: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01684: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962c22    ; 01688: v_cmp_le_u32_e32 vcc_lo, s34, v22
    dd 0xd44e0008, 0x02022c23    ; 0168c: v_cmp_ge_u32_e64 s8, s35, v22
    dd 0x8b09086a    ; 01694: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01698: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0169c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 016a0: s_cbranch_execz 9
    dd 0xbf88ff83    ; 016a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022c23    ; 016a8: v_sub_nc_u32_e32 v1, s35, v22
    dd 0xbf870091    ; 016ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 016b0: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 016b4: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 016bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 016c0: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 016c8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c962e22    ; 016cc: v_cmp_le_u32_e32 vcc_lo, s34, v23
    dd 0xd44e0008, 0x02022e23    ; 016d0: v_cmp_ge_u32_e64 s8, s35, v23
    dd 0x8b09086a    ; 016d8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 016dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 016e0: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 016e4: s_cbranch_execz 9
    dd 0xbf88ff83    ; 016e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c022e23    ; 016ec: v_sub_nc_u32_e32 v1, s35, v23
    dd 0xbf870091    ; 016f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 016f4: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 016f8: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01700: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01704: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0170c: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 01710: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e0d    ; 01714: s_and_b32 s8, s13, exec_lo
    dd 0xbfa10044    ; 01718: s_cbranch_scc0 68
    dd 0x7c963022    ; 0171c: v_cmp_le_u32_e32 vcc_lo, s34, v24
    dd 0xd44e0008, 0x02023023    ; 01720: v_cmp_ge_u32_e64 s8, s35, v24
    dd 0x8b09086a    ; 01728: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 0172c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01730: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01734: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01738: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023023    ; 0173c: v_sub_nc_u32_e32 v1, s35, v24
    dd 0xbf870091    ; 01740: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01744: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01748: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01750: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01754: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 0175c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963222    ; 01760: v_cmp_le_u32_e32 vcc_lo, s34, v25
    dd 0xd44e0008, 0x02023223    ; 01764: v_cmp_ge_u32_e64 s8, s35, v25
    dd 0x8b09086a    ; 0176c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 01770: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01774: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01778: s_cbranch_execz 9
    dd 0xbf88ff83    ; 0177c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023223    ; 01780: v_sub_nc_u32_e32 v1, s35, v25
    dd 0xbf870091    ; 01784: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01788: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 0178c: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 01794: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01798: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 017a0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963422    ; 017a4: v_cmp_le_u32_e32 vcc_lo, s34, v26
    dd 0xd44e0008, 0x02023423    ; 017a8: v_cmp_ge_u32_e64 s8, s35, v26
    dd 0x8b09086a    ; 017b0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 017b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 017b8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 017bc: s_cbranch_execz 9
    dd 0xbf88ff83    ; 017c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023423    ; 017c4: v_sub_nc_u32_e32 v1, s35, v26
    dd 0xbf870091    ; 017c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 017cc: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 017d0: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 017d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 017dc: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 017e4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963622    ; 017e8: v_cmp_le_u32_e32 vcc_lo, s34, v27
    dd 0xd44e0008, 0x02023623    ; 017ec: v_cmp_ge_u32_e64 s8, s35, v27
    dd 0x8b09086a    ; 017f4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 017f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 017fc: s_and_saveexec_b32 s8, s9
    dd 0xbfa50009    ; 01800: s_cbranch_execz 9
    dd 0xbf88ff83    ; 01804: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4c023623    ; 01808: v_sub_nc_u32_e32 v1, s35, v27
    dd 0xbf870091    ; 0180c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x32020224    ; 01810: v_lshrrev_b32_e32 v1, s36, v1
    dd 0xd6460001, 0x04710501    ; 01814: v_lshl_add_u32 v1, v1, 2, v28
    dd 0xbf880f9f    ; 0181c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002201    ; 01820: ds_add_u32 v1, v34 offset:4416
    dd 0x8c7e087e    ; 01828: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 0182c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01830: s_barrier_signal -1
    dd 0x7e100500    ; 01834: v_readfirstlane_b32 s8, v0
    dd 0x85098508    ; 01838: s_lshr_b32 s9, s8, 5
    dd 0xbf94ffff    ; 0183c: s_barrier_wait 0xffff
    dd 0xbf881f83    ; 01840: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xd8d81140, 0x01000044    ; 01844: ds_load_b32 v1, v68 offset:4416
    dd 0xd8d81544, 0x02000044    ; 0184c: ds_load_b32 v2, v68 offset:5444
    dd 0xd8d81948, 0x3c000044    ; 01854: ds_load_b32 v60, v68 offset:6472
    dd 0xd8d81d4c, 0x3d000044    ; 0185c: ds_load_b32 v61, v68 offset:7500
    dd 0xd8d82150, 0x3e000044    ; 01864: ds_load_b32 v62, v68 offset:8528
    dd 0xd8d82554, 0x3f000044    ; 0186c: ds_load_b32 v63, v68 offset:9556
    dd 0xd8d82958, 0x40000044    ; 01874: ds_load_b32 v64, v68 offset:10584
    dd 0xd8d82d5c, 0x41000044    ; 0187c: ds_load_b32 v65, v68 offset:11612
    dd 0xbfc60006    ; 01884: s_wait_dscnt 0x6
    dd 0x4a020302    ; 01888: v_add_nc_u32_e32 v1, v2, v1
    dd 0xbf880f9f    ; 0188c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83160, 0x02000044    ; 01890: ds_load_b32 v2, v68 offset:12640
    dd 0xd8d83564, 0x42000044    ; 01898: ds_load_b32 v66, v68 offset:13668
    dd 0xbfc60006    ; 018a0: s_wait_dscnt 0x6
    dd 0xd6550001, 0x04f6033c    ; 018a4: v_add3_u32 v1, v60, v1, v61
    dd 0xbf880f9f    ; 018ac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83968, 0x3c000044    ; 018b0: ds_load_b32 v60, v68 offset:14696
    dd 0xd8d83d6c, 0x3d000044    ; 018b8: ds_load_b32 v61, v68 offset:15724
    dd 0xbfc60006    ; 018c0: s_wait_dscnt 0x6
    dd 0xd6550001, 0x04fe033e    ; 018c4: v_add3_u32 v1, v62, v1, v63
    dd 0xbf880f9f    ; 018cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84170, 0x3e000044    ; 018d0: ds_load_b32 v62, v68 offset:16752
    dd 0xd8d84574, 0x3f000044    ; 018d8: ds_load_b32 v63, v68 offset:17780
    dd 0xd8d84978, 0x43000044    ; 018e0: ds_load_b32 v67, v68 offset:18808
    dd 0xd8d84d7c, 0x4d000044    ; 018e8: ds_load_b32 v77, v68 offset:19836
    dd 0xd8341140, 0x00000344    ; 018f0: ds_store_b32 v68, v3 offset:4416
    dd 0xd8341544, 0x00000344    ; 018f8: ds_store_b32 v68, v3 offset:5444
    dd 0xd8341948, 0x00000344    ; 01900: ds_store_b32 v68, v3 offset:6472
    dd 0xd8341d4c, 0x00000344    ; 01908: ds_store_b32 v68, v3 offset:7500
    dd 0xd8342150, 0x00000344    ; 01910: ds_store_b32 v68, v3 offset:8528
    dd 0xd8342554, 0x00000344    ; 01918: ds_store_b32 v68, v3 offset:9556
    dd 0xd8342958, 0x00000344    ; 01920: ds_store_b32 v68, v3 offset:10584
    dd 0xd8342d5c, 0x00000344    ; 01928: ds_store_b32 v68, v3 offset:11612
    dd 0xd8343160, 0x00000344    ; 01930: ds_store_b32 v68, v3 offset:12640
    dd 0xd8343564, 0x00000344    ; 01938: ds_store_b32 v68, v3 offset:13668
    dd 0xd8343968, 0x00000344    ; 01940: ds_store_b32 v68, v3 offset:14696
    dd 0xd8343d6c, 0x00000344    ; 01948: ds_store_b32 v68, v3 offset:15724
    dd 0xd8344170, 0x00000344    ; 01950: ds_store_b32 v68, v3 offset:16752
    dd 0xd8344574, 0x00000344    ; 01958: ds_store_b32 v68, v3 offset:17780
    dd 0xd8344978, 0x00000344    ; 01960: ds_store_b32 v68, v3 offset:18808
    dd 0xd8344d7c, 0x00000344    ; 01968: ds_store_b32 v68, v3 offset:19836
    dd 0xbfc60018    ; 01970: s_wait_dscnt 0x18
    dd 0xd6550001, 0x05060340    ; 01974: v_add3_u32 v1, v64, v1, v65
    dd 0xbfc60016    ; 0197c: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 01980: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x050a0302    ; 01984: v_add3_u32 v1, v2, v1, v66
    dd 0xbfc60014    ; 0198c: s_wait_dscnt 0x14
    dd 0xd6550001, 0x04f6033c    ; 01990: v_add3_u32 v1, v60, v1, v61
    dd 0xbfc60012    ; 01998: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 0199c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x04fe033e    ; 019a0: v_add3_u32 v1, v62, v1, v63
    dd 0xbfc60010    ; 019a8: s_wait_dscnt 0x10
    dd 0xd6550001, 0x05360343    ; 019ac: v_add3_u32 v1, v67, v1, v77
    dd 0xbf880f9f    ; 019b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0200011d    ; 019b8: ds_bpermute_b32 v2, v29, v1
    dd 0xbfc60000    ; 019c0: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00050102    ; 019c4: v_cndmask_b32_e64 v2, v2, 0, s1
    dd 0xbf870001    ; 019cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a040302    ; 019d0: v_add_nc_u32_e32 v2, v2, v1
    dd 0xbf880f9f    ; 019d4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c00021e    ; 019d8: ds_bpermute_b32 v60, v30, v2
    dd 0xbfc60000    ; 019e0: s_wait_dscnt 0x0
    dd 0xd501003c, 0x0009013c    ; 019e4: v_cndmask_b32_e64 v60, v60, 0, s2
    dd 0xbf88ff83    ; 019ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 019f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 019f4: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbf880f9f    ; 019f8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c00021f    ; 019fc: ds_bpermute_b32 v60, v31, v2
    dd 0xbfc60000    ; 01a04: s_wait_dscnt 0x0
    dd 0xd501003c, 0x000d013c    ; 01a08: v_cndmask_b32_e64 v60, v60, 0, s3
    dd 0xbf88ff83    ; 01a10: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a18: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbf880f9f    ; 01a1c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c000220    ; 01a20: ds_bpermute_b32 v60, v32, v2
    dd 0xbfc60000    ; 01a28: s_wait_dscnt 0x0
    dd 0xd501003c, 0x0011013c    ; 01a2c: v_cndmask_b32_e64 v60, v60, 0, s4
    dd 0xbf88ff83    ; 01a34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a3c: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbf880f9f    ; 01a40: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x3c000221    ; 01a44: ds_bpermute_b32 v60, v33, v2
    dd 0xbfc60000    ; 01a4c: s_wait_dscnt 0x0
    dd 0xd501003c, 0x0015013c    ; 01a50: v_cndmask_b32_e64 v60, v60, 0, s5
    dd 0xbf88ff83    ; 01a58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 01a5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a04053c    ; 01a60: v_add_nc_u32_e32 v2, v60, v2
    dd 0xbea52006    ; 01a64: s_and_saveexec_b32 s37, s6
    dd 0x84268209    ; 01a68: s_lshl_b32 s38, s9, 2
    dd 0xbf870009    ; 01a6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e780226    ; 01a70: v_mov_b32_e32 v60, s38
    dd 0xbf880f9f    ; 01a74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000023c    ; 01a78: ds_store_b32 v60, v2
    dd 0x8c7e257e    ; 01a80: s_or_b32 exec_lo, exec_lo, s37
    dd 0xbfc60000    ; 01a84: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01a88: s_barrier_signal -1
    dd 0xbf078009    ; 01a8c: s_cmp_lg_u32 s9, 0
    dd 0x986a80c1    ; 01a90: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 01a94: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 01a98: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 01a9c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x3c000003    ; 01aa0: ds_load_b128 v[60:63], v3
    dd 0xdbf80010, 0x40000003    ; 01aa8: ds_load_b96 v[64:66], v3 offset:16
    dd 0xbfc60001    ; 01ab0: s_wait_dscnt 0x1
    dd 0x02787880    ; 01ab4: v_cndmask_b32_e32 v60, 0, v60, vcc_lo
    dd 0x986a80c1    ; 01ab8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 01abc: s_cmp_gt_u32 s8, 0x5f
    dd 0x027a7a80    ; 01ac4: v_cndmask_b32_e32 v61, 0, v61, vcc_lo
    dd 0x986a80c1    ; 01ac8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 01acc: s_cmp_gt_u32 s8, 0x7f
    dd 0x027c7c80    ; 01ad4: v_cndmask_b32_e32 v62, 0, v62, vcc_lo
    dd 0x986a80c1    ; 01ad8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca607e80, 0x3d3c793d    ; 01adc: v_dual_cndmask_b32 v61, 0, v63 :: v_dual_add_nc_u32 v60, v61, v60
    dd 0xbf08ff08, 0x0000009f    ; 01ae4: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 01aec: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 01af0: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 01af4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf40913c, 0x003e0080, 0x3e6a403c    ; 01af8: v_dual_add_nc_u32 v60, v60, v62 :: v_dual_cndmask_b32 v62, 0, v64, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 01b04: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 01b0c: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a787b3c    ; 01b10: v_add_nc_u32_e32 v60, v60, v61
    dd 0x027a8280    ; 01b14: v_cndmask_b32_e32 v61, 0, v65, vcc_lo
    dd 0xbf08ff08, 0x000000df    ; 01b18: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 01b20: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 01b24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a787d3c    ; 01b28: v_add_nc_u32_e32 v60, v60, v62
    dd 0xcf250080, 0x6a42013c, 0x3c003d3e    ; 01b2c: v_dual_cndmask_b32 v62, 0, v66, vcc_lo :: v_dual_add_nc_u32 v60, v60, v61
    dd 0xbf870091    ; 01b38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655003c, 0x040a7d3c    ; 01b3c: v_add3_u32 v60, v60, v62, v2
    dd 0x4c04033c    ; 01b44: v_sub_nc_u32_e32 v2, v60, v1
    dd 0xd44b0009, 0x0202780b    ; 01b48: v_cmp_le_u32_e64 s9, s11, v60
    dd 0x7c98780b    ; 01b50: v_cmp_gt_u32_e32 vcc_lo, s11, v60
    dd 0xbf8704a3    ; 01b54: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44c0008, 0x0202040b    ; 01b58: v_cmp_gt_u32_e64 s8, s11, v2
    dd 0x8b090809    ; 01b60: s_and_b32 s9, s9, s8
    dd 0xbe882009    ; 01b64: s_and_saveexec_b32 s8, s9
    dd 0x4c04040b    ; 01b68: v_sub_nc_u32_e32 v2, s11, v2
    dd 0xbf880f9f    ; 01b6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb780030, 0x00000003    ; 01b70: ds_store_b96 v3, v[0:2] offset:48
    dd 0x8c7e087e    ; 01b78: s_or_b32 exec_lo, exec_lo, s8
    dd 0x8b096a07    ; 01b7c: s_and_b32 s9, s7, vcc_lo
    dd 0xbf870009    ; 01b80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 01b84: s_and_saveexec_b32 s8, s9
    dd 0xbfa5fd40    ; 01b88: s_cbranch_execz 64832
    dd 0xd8340034, 0x00002303    ; 01b8c: ds_store_b32 v3, v35 offset:52
    dd 0xbfa0fd3d    ; 01b94: s_branch 64829
    dd 0x7c961822    ; 01b98: v_cmp_le_u32_e32 vcc_lo, s34, v12
    dd 0x02181880    ; 01b9c: v_cndmask_b32_e32 v12, 0, v12, vcc_lo
    dd 0x7c961a22    ; 01ba0: v_cmp_le_u32_e32 vcc_lo, s34, v13
    dd 0x021a1a80    ; 01ba4: v_cndmask_b32_e32 v13, 0, v13, vcc_lo
    dd 0xbf88ff83    ; 01ba8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 01bac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041901    ; 01bb0: v_max_u32_e32 v2, v1, v12
    dd 0x7c94580a    ; 01bb4: v_cmp_eq_u32_e32 vcc_lo, s10, v44
    dd 0x02020302    ; 01bb8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961c22    ; 01bbc: v_cmp_le_u32_e32 vcc_lo, s34, v14
    dd 0x021c1c80    ; 01bc0: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0xbf870123    ; 01bc4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28041b01    ; 01bc8: v_max_u32_e32 v2, v1, v13
    dd 0x7c945a0a    ; 01bcc: v_cmp_eq_u32_e32 vcc_lo, s10, v45
    dd 0x02020302    ; 01bd0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c945c0a    ; 01bd4: v_cmp_eq_u32_e32 vcc_lo, s10, v46
    dd 0xbf870092    ; 01bd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041d01    ; 01bdc: v_max_u32_e32 v2, v1, v14
    dd 0x02020302    ; 01be0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c961e22    ; 01be4: v_cmp_le_u32_e32 vcc_lo, s34, v15
    dd 0x021e1e80    ; 01be8: v_cndmask_b32_e32 v15, 0, v15, vcc_lo
    dd 0x7c945e0a    ; 01bec: v_cmp_eq_u32_e32 vcc_lo, s10, v47
    dd 0xbf870092    ; 01bf0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28041f01    ; 01bf4: v_max_u32_e32 v2, v1, v15
    dd 0x02020302    ; 01bf8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088604    ; 01bfc: s_cmp_gt_u32 s4, 6
    dd 0x980f80c1    ; 01c00: s_cselect_b32 s15, -1, 0
    dd 0xbf0a8704    ; 01c04: s_cmp_lt_u32 s4, 7
    dd 0xbfa2fc99    ; 01c08: s_cbranch_scc1 64665
    dd 0x7c962022    ; 01c0c: v_cmp_le_u32_e32 vcc_lo, s34, v16
    dd 0x02202080    ; 01c10: v_cndmask_b32_e32 v16, 0, v16, vcc_lo
    dd 0x7c962222    ; 01c14: v_cmp_le_u32_e32 vcc_lo, s34, v17
    dd 0x02222280    ; 01c18: v_cndmask_b32_e32 v17, 0, v17, vcc_lo
    dd 0xbf88ff83    ; 01c1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 01c20: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042101    ; 01c24: v_max_u32_e32 v2, v1, v16
    dd 0x7c94600a    ; 01c28: v_cmp_eq_u32_e32 vcc_lo, s10, v48
    dd 0x02020302    ; 01c2c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962422    ; 01c30: v_cmp_le_u32_e32 vcc_lo, s34, v18
    dd 0x02242480    ; 01c34: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0xbf870123    ; 01c38: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042301    ; 01c3c: v_max_u32_e32 v2, v1, v17
    dd 0x7c94620a    ; 01c40: v_cmp_eq_u32_e32 vcc_lo, s10, v49
    dd 0x02020302    ; 01c44: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c94640a    ; 01c48: v_cmp_eq_u32_e32 vcc_lo, s10, v50
    dd 0xbf870092    ; 01c4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042501    ; 01c50: v_max_u32_e32 v2, v1, v18
    dd 0x02020302    ; 01c54: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962622    ; 01c58: v_cmp_le_u32_e32 vcc_lo, s34, v19
    dd 0x02262680    ; 01c5c: v_cndmask_b32_e32 v19, 0, v19, vcc_lo
    dd 0x7c94660a    ; 01c60: v_cmp_eq_u32_e32 vcc_lo, s10, v51
    dd 0xbf870092    ; 01c64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042701    ; 01c68: v_max_u32_e32 v2, v1, v19
    dd 0x02020302    ; 01c6c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088804    ; 01c70: s_cmp_gt_u32 s4, 8
    dd 0x980e80c1    ; 01c74: s_cselect_b32 s14, -1, 0
    dd 0xbf0a8904    ; 01c78: s_cmp_lt_u32 s4, 9
    dd 0xbfa2fc80    ; 01c7c: s_cbranch_scc1 64640
    dd 0x7c962822    ; 01c80: v_cmp_le_u32_e32 vcc_lo, s34, v20
    dd 0x02282880    ; 01c84: v_cndmask_b32_e32 v20, 0, v20, vcc_lo
    dd 0x7c962a22    ; 01c88: v_cmp_le_u32_e32 vcc_lo, s34, v21
    dd 0x022a2a80    ; 01c8c: v_cndmask_b32_e32 v21, 0, v21, vcc_lo
    dd 0xbf88ff83    ; 01c90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 01c94: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042901    ; 01c98: v_max_u32_e32 v2, v1, v20
    dd 0x7c94680a    ; 01c9c: v_cmp_eq_u32_e32 vcc_lo, s10, v52
    dd 0x02020302    ; 01ca0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962c22    ; 01ca4: v_cmp_le_u32_e32 vcc_lo, s34, v22
    dd 0x022c2c80    ; 01ca8: v_cndmask_b32_e32 v22, 0, v22, vcc_lo
    dd 0xbf870123    ; 01cac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x28042b01    ; 01cb0: v_max_u32_e32 v2, v1, v21
    dd 0x7c946a0a    ; 01cb4: v_cmp_eq_u32_e32 vcc_lo, s10, v53
    dd 0x02020302    ; 01cb8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c946c0a    ; 01cbc: v_cmp_eq_u32_e32 vcc_lo, s10, v54
    dd 0xbf870092    ; 01cc0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042d01    ; 01cc4: v_max_u32_e32 v2, v1, v22
    dd 0x02020302    ; 01cc8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c962e22    ; 01ccc: v_cmp_le_u32_e32 vcc_lo, s34, v23
    dd 0x022e2e80    ; 01cd0: v_cndmask_b32_e32 v23, 0, v23, vcc_lo
    dd 0x7c946e0a    ; 01cd4: v_cmp_eq_u32_e32 vcc_lo, s10, v55
    dd 0xbf870092    ; 01cd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x28042f01    ; 01cdc: v_max_u32_e32 v2, v1, v23
    dd 0x02020302    ; 01ce0: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xbf088a04    ; 01ce4: s_cmp_gt_u32 s4, 10
    dd 0x980d80c1    ; 01ce8: s_cselect_b32 s13, -1, 0
    dd 0xbf0a8b04    ; 01cec: s_cmp_lt_u32 s4, 11
    dd 0xbfa1fc67    ; 01cf0: s_cbranch_scc0 64615
    dd 0xbfa0fc7f    ; 01cf4: s_branch 64639
    dd 0x8d02c124    ; 01cf8: s_xor_b32 s2, s36, -1
    dd 0xbf870009    ; 01cfc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c020902    ; 01d00: s_or_b32 s2, s2, s9
    dd 0xbf870009    ; 01d04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a027e    ; 01d08: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbfa30a00    ; 01d0c: s_cbranch_vccz 2560
    dd 0xbe812000    ; 01d10: s_and_saveexec_b32 s1, s0
    dd 0xbfa5000f    ; 01d14: s_cbranch_execz 15
    dd 0xf400208f, 0xf8000000    ; 01d18: s_load_b64 s[2:3], s[30:31], 0x0
    dd 0x8b00117e    ; 01d20: s_and_b32 s0, exec_lo, s17
    dd 0x98848081    ; 01d24: s_cselect_b64 s[4:5], 1, 0
    dd 0x7e020280    ; 01d28: v_mov_b32_e32 v1, 0
    dd 0xbfc70000    ; 01d2c: s_wait_kmcnt 0x0
    dd 0x81038103    ; 01d30: s_add_co_i32 s3, s3, 1
    dd 0xbf870009    ; 01d34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c820402    ; 01d38: s_or_b64 s[2:3], s[2:3], s[4:5]
    dd 0xbf88ff83    ; 01d3c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a02    ; 01d40: v_mov_b64_e32 v[2:3], s[2:3]
    dd 0xbf880f9f    ; 01d44: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c01e, 0x01000000, 0x00000001    ; 01d48: global_store_b64 v1, v[2:3], s[30:31]
    dd 0xbfc50000    ; 01d54: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01d58: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 01d5c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200080, 0x230288ff, 0x0000007c    ; 01d60: v_dual_mov_b32 v35, 0 :: v_dual_add_nc_u32 v2, 0x7c, v68
    dd 0x30020085    ; 01d6c: v_lshlrev_b32_e32 v1, 5, v0
    dd 0xca200081, 0x2c0288ff, 0x00000078    ; 01d70: v_dual_mov_b32 v44, 1 :: v_dual_add_nc_u32 v3, 0x78, v68
    dd 0xbf880f9f    ; 01d7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002344    ; 01d80: ds_store_b32 v68, v35 offset:4416
    dd 0xd8341544, 0x00002344    ; 01d88: ds_store_b32 v68, v35 offset:5444
    dd 0xd8341948, 0x00002344    ; 01d90: ds_store_b32 v68, v35 offset:6472
    dd 0xd8341d4c, 0x00002344    ; 01d98: ds_store_b32 v68, v35 offset:7500
    dd 0xd8342150, 0x00002344    ; 01da0: ds_store_b32 v68, v35 offset:8528
    dd 0xd8342554, 0x00002344    ; 01da8: ds_store_b32 v68, v35 offset:9556
    dd 0xd8342958, 0x00002344    ; 01db0: ds_store_b32 v68, v35 offset:10584
    dd 0xd8342d5c, 0x00002344    ; 01db8: ds_store_b32 v68, v35 offset:11612
    dd 0xd8343160, 0x00002344    ; 01dc0: ds_store_b32 v68, v35 offset:12640
    dd 0xd8343564, 0x00002344    ; 01dc8: ds_store_b32 v68, v35 offset:13668
    dd 0xd8343968, 0x00002344    ; 01dd0: ds_store_b32 v68, v35 offset:14696
    dd 0xd8343d6c, 0x00002344    ; 01dd8: ds_store_b32 v68, v35 offset:15724
    dd 0xd8344170, 0x00002344    ; 01de0: ds_store_b32 v68, v35 offset:16752
    dd 0xd8344574, 0x00002344    ; 01de8: ds_store_b32 v68, v35 offset:17780
    dd 0xd8344978, 0x00002344    ; 01df0: ds_store_b32 v68, v35 offset:18808
    dd 0xd8344d7c, 0x00002344    ; 01df8: ds_store_b32 v68, v35 offset:19836
    dd 0xbfc60000    ; 01e00: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01e04: s_barrier_signal -1
    dd 0x364c04ff, 0x0000007c    ; 01e08: v_and_b32_e32 v38, 0x7c, v2
    dd 0x4a0488ff, 0x00000070    ; 01e10: v_add_nc_u32_e32 v2, 0x70, v68
    dd 0x4a0888ff, 0x00000060    ; 01e18: v_add_nc_u32_e32 v4, 0x60, v68
    dd 0x8b09c421    ; 01e20: s_and_b32 s9, s33, -4
    dd 0x164298ff, 0x00000404    ; 01e24: v_mul_u32_u24_e32 v33, 0x404, v76
    dd 0xd44a0000, 0x02028a80    ; 01e2c: v_cmp_eq_u32_e64 s0, 0, v69
    dd 0x364e06ff, 0x0000007c    ; 01e34: v_and_b32_e32 v39, 0x7c, v3
    dd 0xd44c0001, 0x02028a82    ; 01e3c: v_cmp_gt_u32_e64 s1, 2, v69
    dd 0x365004ff, 0x0000007c    ; 01e44: v_and_b32_e32 v40, 0x7c, v2
    dd 0xd44c0002, 0x02028a84    ; 01e4c: v_cmp_gt_u32_e64 s2, 4, v69
    dd 0x365208ff, 0x0000007c    ; 01e54: v_and_b32_e32 v41, 0x7c, v4
    dd 0xd44c0003, 0x02028a88    ; 01e5c: v_cmp_gt_u32_e64 s3, 8, v69
    dd 0xd634052a, 0x8bfd8144, 0x0000007c    ; 01e64: v_bitop3_b32 v42, v68, 64, 0x7c bitop3:0x6c
    dd 0xd44c0004, 0x02028a90    ; 01e70: v_cmp_gt_u32_e64 s4, 16, v69
    dd 0xd44a0005, 0x02028a9f    ; 01e78: v_cmp_eq_u32_e64 s5, 31, v69
    dd 0x3a5600ff, 0x000000ff    ; 01e80: v_xor_b32_e32 v43, 0xff, v0
    dd 0xbf06803c    ; 01e88: s_cmp_eq_u32 s60, 0
    dd 0xbe880080    ; 01e8c: s_mov_b32 s8, 0
    dd 0x980b80c1    ; 01e90: s_cselect_b32 s11, -1, 0
    dd 0xbe8c0080    ; 01e94: s_mov_b32 s12, 0
    dd 0xbe8d0080    ; 01e98: s_mov_b32 s13, 0
    dd 0xbe8f003d    ; 01e9c: s_mov_b32 s15, s61
    dd 0xbe8e0080    ; 01ea0: s_mov_b32 s14, 0
    dd 0xbe910080    ; 01ea4: s_mov_b32 s17, 0
    dd 0xbf94ffff    ; 01ea8: s_barrier_wait 0xffff
    dd 0xbfa00010    ; 01eac: s_branch 16
    dd 0x8c7e067e    ; 01eb0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 01eb4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01eb8: s_barrier_signal -1
    dd 0x850610ff, 0xff000000    ; 01ebc: s_lshr_b32 s6, 0xff000000, s16
    dd 0x81088108    ; 01ec4: s_add_co_i32 s8, s8, 1
    dd 0x8c0e060e    ; 01ec8: s_or_b32 s14, s14, s6
    dd 0xbf94ffff    ; 01ecc: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 01ed0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbf80030, 0x02000023    ; 01ed4: ds_load_b96 v[2:4], v35 offset:48
    dd 0xbfc60000    ; 01edc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01ee0: s_barrier_signal -1
    dd 0x7e220502    ; 01ee4: v_readfirstlane_b32 s17, v2
    dd 0x7e1e0504    ; 01ee8: v_readfirstlane_b32 s15, v4
    dd 0xbf94ffff    ; 01eec: s_barrier_wait 0xffff
    dd 0x89868308    ; 01ef0: s_min_u32 s6, s8, 3
    dd 0x8b6a0b7e    ; 01ef4: s_and_b32 vcc_lo, exec_lo, s11
    dd 0x84108306    ; 01ef8: s_lshl_b32 s16, s6, 3
    dd 0xbf870009    ; 01efc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d129810    ; 01f00: s_xor_b32 s18, s16, 24
    dd 0xbfa40858    ; 01f04: s_cbranch_vccnz 2136
    dd 0xbf068408    ; 01f08: s_cmp_eq_u32 s8, 4
    dd 0xbe930080    ; 01f0c: s_mov_b32 s19, 0
    dd 0x981e80c1    ; 01f10: s_cselect_b32 s30, -1, 0
    dd 0xbfa0000a    ; 01f14: s_branch 10
    dd 0x8c7e227e    ; 01f18: s_or_b32 exec_lo, exec_lo, s34
    dd 0xbfc60000    ; 01f1c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01f20: s_barrier_signal -1
    dd 0x810c0c1f    ; 01f24: s_add_co_i32 s12, s31, s12
    dd 0x810d0d07    ; 01f28: s_add_co_i32 s13, s7, s13
    dd 0xbf94ffff    ; 01f2c: s_barrier_wait 0xffff
    dd 0xb7932000    ; 01f30: s_addk_co_i32 s19, 0x2000
    dd 0xbf870009    ; 01f34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a3c13    ; 01f38: s_cmp_lt_u32 s19, s60
    dd 0xbfa1084a    ; 01f3c: s_cbranch_scc0 2122
    dd 0x4a5a0213    ; 01f40: v_add_nc_u32_e32 v45, s19, v1
    dd 0xbe86007e    ; 01f44: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 01f48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x26445a09    ; 01f4c: v_min_u32_e32 v34, s9, v45
    dd 0x38685a84    ; 01f50: v_or_b32_e32 v52, 4, v45
    dd 0x38665a88    ; 01f54: v_or_b32_e32 v51, 8, v45
    dd 0x38645a8c    ; 01f58: v_or_b32_e32 v50, 12, v45
    dd 0x38625a90    ; 01f5c: v_or_b32_e32 v49, 16, v45
    dd 0xd6520024, 0x00510522    ; 01f60: v_lshl_add_u64 v[36:37], v[34:35], 2, s[20:21]
    dd 0x26446809    ; 01f68: v_min_u32_e32 v34, s9, v52
    dd 0x38605a94    ; 01f6c: v_or_b32_e32 v48, 20, v45
    dd 0x385e5a98    ; 01f70: v_or_b32_e32 v47, 24, v45
    dd 0x385c5a9c    ; 01f74: v_or_b32_e32 v46, 28, v45
    dd 0xbf88ff83    ; 01f78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6520002, 0x00510522    ; 01f7c: v_lshl_add_u64 v[2:3], v[34:35], 2, s[20:21]
    dd 0x26446609    ; 01f84: v_min_u32_e32 v34, s9, v51
    dd 0xbf886f9f    ; 01f88: s_wait_alu depctr_va_vdst(6)
    dd 0xee05807c, 0x0000001e, 0x00000424    ; 01f8c: global_load_b96 v[30:32], v[36:37], off offset:4
    dd 0xbf881f9f    ; 01f98: s_wait_alu depctr_va_vdst(1)
    dd 0xee05c07c, 0x0000001a, 0x00000002    ; 01f9c: global_load_b128 v[26:29], v[2:3], off
    dd 0xd6520036, 0x00510522    ; 01fa8: v_lshl_add_u64 v[54:55], v[34:35], 2, s[20:21]
    dd 0x26446409    ; 01fb0: v_min_u32_e32 v34, s9, v50
    dd 0xbf8700a1    ; 01fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6520038, 0x00510522    ; 01fb8: v_lshl_add_u64 v[56:57], v[34:35], 2, s[20:21]
    dd 0x26446209    ; 01fc0: v_min_u32_e32 v34, s9, v49
    dd 0xd652003a, 0x00510522    ; 01fc4: v_lshl_add_u64 v[58:59], v[34:35], 2, s[20:21]
    dd 0x26446009    ; 01fcc: v_min_u32_e32 v34, s9, v48
    dd 0xbf8700a1    ; 01fd0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd652003c, 0x00510522    ; 01fd4: v_lshl_add_u64 v[60:61], v[34:35], 2, s[20:21]
    dd 0x26445e09    ; 01fdc: v_min_u32_e32 v34, s9, v47
    dd 0xd652003e, 0x00510522    ; 01fe0: v_lshl_add_u64 v[62:63], v[34:35], 2, s[20:21]
    dd 0x26445c09    ; 01fe8: v_min_u32_e32 v34, s9, v46
    dd 0xbf870001    ; 01fec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520040, 0x00510522    ; 01ff0: v_lshl_add_u64 v[64:65], v[34:35], 2, s[20:21]
    dd 0xbf88af9f    ; 01ff8: s_wait_alu depctr_va_vdst(10)
    dd 0xee05c07c, 0x00000016, 0x00000036    ; 01ffc: global_load_b128 v[22:25], v[54:55], off
    dd 0xbf888f9f    ; 02008: s_wait_alu depctr_va_vdst(8)
    dd 0xee05c07c, 0x00000012, 0x00000038    ; 0200c: global_load_b128 v[18:21], v[56:57], off
    dd 0xbf886f9f    ; 02018: s_wait_alu depctr_va_vdst(6)
    dd 0xee05c07c, 0x0000000e, 0x0000003a    ; 0201c: global_load_b128 v[14:17], v[58:59], off
    dd 0xbf884f9f    ; 02028: s_wait_alu depctr_va_vdst(4)
    dd 0xee05c07c, 0x0000000a, 0x0000003c    ; 0202c: global_load_b128 v[10:13], v[60:61], off
    dd 0xbf882f9f    ; 02038: s_wait_alu depctr_va_vdst(2)
    dd 0xee05c07c, 0x00000006, 0x0000003e    ; 0203c: global_load_b128 v[6:9], v[62:63], off
    dd 0xbf880f83    ; 02048: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee05c07c, 0x00000002, 0x00000040    ; 0204c: global_load_b128 v[2:5], v[64:65], off
    dd 0x7e4402ff, 0xff800000    ; 02058: v_mov_b32_e32 v34, 0xff800000
    dd 0xbfc50000    ; 02060: s_wait_xcnt 0x0
    dd 0x7d9a5a0a    ; 02064: v_cmpx_ne_u32_e32 s10, v45
    dd 0xbfa50012    ; 02068: s_cbranch_execz 18
    dd 0xbf881f9f    ; 0206c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000022, 0x00000024    ; 02070: global_load_b32 v34, v[36:37], off
    dd 0xbfc00000    ; 0207c: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 02080: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 02084: s_wait_alu depctr_vm_vsrc(0)
    dd 0x364844ff, 0x7fffffff    ; 02088: v_and_b32_e32 v36, 0x7fffffff, v34
    dd 0xbf8700a1    ; 02090: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a4880    ; 02094: v_cmp_ne_u32_e32 vcc_lo, 0, v36
    dd 0x02444480    ; 02098: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c8244c1    ; 0209c: v_cmp_lt_i32_e32 vcc_lo, -1, v34
    dd 0xd5010024, 0x01a9fec1, 0x80000000    ; 020a0: v_cndmask_b32_e64 v36, -1, 0x80000000, vcc_lo
    dd 0xbf870001    ; 020ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3a444524    ; 020b0: v_xor_b32_e32 v34, v36, v34
    dd 0x8c7e067e    ; 020b4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xd44c0006, 0x02025a3c    ; 020b8: v_cmp_gt_u32_e64 s6, s60, v45
    dd 0x8b6a1e7e    ; 020c0: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000a    ; 020c4: s_cbranch_vccz 10
    dd 0x7c924411    ; 020c8: v_cmp_lt_u32_e32 vcc_lo, s17, v34
    dd 0xd44a0007, 0x02024411    ; 020cc: v_cmp_eq_u32_e64 s7, s17, v34
    dd 0x8b1f6a06    ; 020d4: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 020d8: s_and_b32 s6, s6, s7
    dd 0xd5010022, 0x007d0280    ; 020dc: v_cndmask_b32_e64 v34, 0, 1, s31
    dd 0xd5010024, 0x00190280    ; 020e4: v_cndmask_b32_e64 v36, 0, 1, s6
    dd 0xbfa00015    ; 020ec: s_branch 21
    dd 0x3648440e    ; 020f0: v_and_b32_e32 v36, s14, v34
    dd 0xbf8704a1    ; 020f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c944811    ; 020f8: v_cmp_eq_u32_e32 vcc_lo, s17, v36
    dd 0x8b076a06    ; 020fc: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02100: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02104: s_cbranch_execz 10
    dd 0x32444412    ; 02108: v_lshrrev_b32_e32 v34, s18, v34
    dd 0xbf870091    ; 0210c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340122, 0x8489ff22, 0x000000ff    ; 02110: v_bitop3_b32 v34, v34, 0xff, v34 bitop3:0xc
    dd 0xd6460022, 0x04850522    ; 0211c: v_lshl_add_u32 v34, v34, 2, v33
    dd 0xbf880f9f    ; 02124: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c22    ; 02128: ds_add_u32 v34, v44 offset:4416
    dd 0x8c7e067e    ; 02130: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02134: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208080, 0x00000080, 0x24000022    ; 02138: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v36, 0
    dd 0xbfc00007    ; 02144: s_wait_loadcnt 0x7
    dd 0x364a3cff, 0x7fffffff    ; 02148: v_and_b32_e32 v37, 0x7fffffff, v30
    dd 0x386a5a81    ; 02150: v_or_b32_e32 v53, 1, v45
    dd 0xbf870112    ; 02154: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a4a80    ; 02158: v_cmp_ne_u32_e32 vcc_lo, 0, v37
    dd 0xd44c0006, 0x02026a3c    ; 0215c: v_cmp_gt_u32_e64 s6, s60, v53
    dd 0x023c3c80    ; 02164: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0xbf870131    ; 02168: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c823cc1    ; 0216c: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xd5010025, 0x01a9fec1, 0x80000000    ; 02170: v_cndmask_b32_e64 v37, -1, 0x80000000, vcc_lo
    dd 0x7c9a6a0a    ; 0217c: v_cmp_ne_u32_e32 vcc_lo, s10, v53
    dd 0x3a3c3d25    ; 02180: v_xor_b32_e32 v30, v37, v30
    dd 0xbf870001    ; 02184: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 02188: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a1e7e    ; 02190: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 02194: s_cbranch_vccz 14
    dd 0xbf870001    ; 02198: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c11    ; 0219c: v_cmp_lt_u32_e32 vcc_lo, s17, v30
    dd 0xd44a0007, 0x02023c11    ; 021a0: v_cmp_eq_u32_e64 s7, s17, v30
    dd 0x8b1f6a06    ; 021a8: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 021ac: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x007d0480    ; 021b0: v_cndmask_b32_e64 v30, 0, 2, s31
    dd 0xd5010025, 0x00190480    ; 021b8: v_cndmask_b32_e64 v37, 0, 2, s6
    dd 0xbf870112    ; 021c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 021c4: v_or_b32_e32 v34, v34, v30
    dd 0x38484b24    ; 021c8: v_or_b32_e32 v36, v36, v37
    dd 0xbfa00012    ; 021cc: s_branch 18
    dd 0xbf870091    ; 021d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x364a3c0e    ; 021d4: v_and_b32_e32 v37, s14, v30
    dd 0x7c944a11    ; 021d8: v_cmp_eq_u32_e32 vcc_lo, s17, v37
    dd 0x8b076a06    ; 021dc: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 021e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 021e4: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 021e8: s_cbranch_execz 10
    dd 0x323c3c12    ; 021ec: v_lshrrev_b32_e32 v30, s18, v30
    dd 0xbf870091    ; 021f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 021f4: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x0485051e    ; 02200: v_lshl_add_u32 v30, v30, 2, v33
    dd 0xbf880f9f    ; 02208: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1e    ; 0220c: ds_add_u32 v30, v44 offset:4416
    dd 0x8c7e067e    ; 02214: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02218: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c3eff, 0x7fffffff    ; 0221c: v_and_b32_e32 v30, 0x7fffffff, v31
    dd 0x384a5a82    ; 02224: v_or_b32_e32 v37, 2, v45
    dd 0xbf870112    ; 02228: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a3c80    ; 0222c: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xd44c0006, 0x02024a3c    ; 02230: v_cmp_gt_u32_e64 s6, s60, v37
    dd 0x023c3e80    ; 02238: v_cndmask_b32_e32 v30, 0, v31, vcc_lo
    dd 0xbf870131    ; 0223c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c823cc1    ; 02240: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xd501001f, 0x01a9fec1, 0x80000000    ; 02244: v_cndmask_b32_e64 v31, -1, 0x80000000, vcc_lo
    dd 0x7c9a4a0a    ; 02250: v_cmp_ne_u32_e32 vcc_lo, s10, v37
    dd 0x3a3c3d1f    ; 02254: v_xor_b32_e32 v30, v31, v30
    dd 0xbf870001    ; 02258: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 0225c: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a1e7e    ; 02264: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 02268: s_cbranch_vccz 14
    dd 0xbf870001    ; 0226c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c11    ; 02270: v_cmp_lt_u32_e32 vcc_lo, s17, v30
    dd 0xd44a0007, 0x02023c11    ; 02274: v_cmp_eq_u32_e64 s7, s17, v30
    dd 0x8b1f6a06    ; 0227c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02280: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x007d0880    ; 02284: v_cndmask_b32_e64 v30, 0, 4, s31
    dd 0xd501001f, 0x00190880    ; 0228c: v_cndmask_b32_e64 v31, 0, 4, s6
    dd 0xbf870112    ; 02294: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 02298: v_or_b32_e32 v34, v34, v30
    dd 0x38483f24    ; 0229c: v_or_b32_e32 v36, v36, v31
    dd 0xbfa00012    ; 022a0: s_branch 18
    dd 0xbf870091    ; 022a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e3c0e    ; 022a8: v_and_b32_e32 v31, s14, v30
    dd 0x7c943e11    ; 022ac: v_cmp_eq_u32_e32 vcc_lo, s17, v31
    dd 0x8b076a06    ; 022b0: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 022b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 022b8: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 022bc: s_cbranch_execz 10
    dd 0x323c3c12    ; 022c0: v_lshrrev_b32_e32 v30, s18, v30
    dd 0xbf870091    ; 022c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 022c8: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x0485051e    ; 022d4: v_lshl_add_u32 v30, v30, 2, v33
    dd 0xbf880f9f    ; 022dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1e    ; 022e0: ds_add_u32 v30, v44 offset:4416
    dd 0x8c7e067e    ; 022e8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 022ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c40ff, 0x7fffffff    ; 022f0: v_and_b32_e32 v30, 0x7fffffff, v32
    dd 0xbf8700a1    ; 022f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3c80    ; 022fc: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xcf252080, 0x6a200083, 0x20542d1e    ; 02300: v_dual_cndmask_b32 v30, 0, v32, vcc_lo :: v_dual_bitop2_b32 v32, 3, v45 bitop3:0x54
    dd 0x7c823cc1    ; 0230c: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xbf870132    ; 02310: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202403c    ; 02314: v_cmp_gt_u32_e64 s6, s60, v32
    dd 0xd501001f, 0x01a9fec1, 0x80000000    ; 0231c: v_cndmask_b32_e64 v31, -1, 0x80000000, vcc_lo
    dd 0x7c9a400a    ; 02328: v_cmp_ne_u32_e32 vcc_lo, s10, v32
    dd 0x3a3c3d1f    ; 0232c: v_xor_b32_e32 v30, v31, v30
    dd 0xbf870001    ; 02330: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 02334: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a1e7e    ; 0233c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 02340: s_cbranch_vccz 14
    dd 0xbf870001    ; 02344: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c11    ; 02348: v_cmp_lt_u32_e32 vcc_lo, s17, v30
    dd 0xd44a0007, 0x02023c11    ; 0234c: v_cmp_eq_u32_e64 s7, s17, v30
    dd 0x8b1f6a06    ; 02354: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02358: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x007d1080    ; 0235c: v_cndmask_b32_e64 v30, 0, 8, s31
    dd 0xd501001f, 0x00191080    ; 02364: v_cndmask_b32_e64 v31, 0, 8, s6
    dd 0xbf870112    ; 0236c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 02370: v_or_b32_e32 v34, v34, v30
    dd 0x38483f24    ; 02374: v_or_b32_e32 v36, v36, v31
    dd 0xbfa00012    ; 02378: s_branch 18
    dd 0xbf870091    ; 0237c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e3c0e    ; 02380: v_and_b32_e32 v31, s14, v30
    dd 0x7c943e11    ; 02384: v_cmp_eq_u32_e32 vcc_lo, s17, v31
    dd 0x8b076a06    ; 02388: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0238c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02390: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02394: s_cbranch_execz 10
    dd 0x323c3c12    ; 02398: v_lshrrev_b32_e32 v30, s18, v30
    dd 0xbf870091    ; 0239c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 023a0: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x0485051e    ; 023ac: v_lshl_add_u32 v30, v30, 2, v33
    dd 0xbf880f9f    ; 023b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1e    ; 023b8: ds_add_u32 v30, v44 offset:4416
    dd 0x8c7e067e    ; 023c0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00006    ; 023c4: s_wait_loadcnt 0x6
    dd 0xbf88ff83    ; 023c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363c34ff, 0x7fffffff    ; 023cc: v_and_b32_e32 v30, 0x7fffffff, v26
    dd 0xd44c0006, 0x0202683c    ; 023d4: v_cmp_gt_u32_e64 s6, s60, v52
    dd 0xbf8700a2    ; 023dc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3c80    ; 023e0: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0x02343480    ; 023e4: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c8234c1    ; 023e8: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001e, 0x01a9fec1, 0x80000000    ; 023ec: v_cndmask_b32_e64 v30, -1, 0x80000000, vcc_lo
    dd 0x7c9a680a    ; 023f8: v_cmp_ne_u32_e32 vcc_lo, s10, v52
    dd 0xbf870092    ; 023fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a34351e    ; 02400: v_xor_b32_e32 v26, v30, v26
    dd 0x023434ff, 0xff800000    ; 02404: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a1e7e    ; 0240c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 02410: s_cbranch_vccz 14
    dd 0xbf870001    ; 02414: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923411    ; 02418: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 0241c: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 02424: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02428: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007d2080    ; 0242c: v_cndmask_b32_e64 v26, 0, 16, s31
    dd 0xd501001e, 0x00192080    ; 02434: v_cndmask_b32_e64 v30, 0, 16, s6
    dd 0xbf870112    ; 0243c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 02440: v_or_b32_e32 v34, v34, v26
    dd 0x38483d24    ; 02444: v_or_b32_e32 v36, v36, v30
    dd 0xbfa00012    ; 02448: s_branch 18
    dd 0xbf870091    ; 0244c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363c340e    ; 02450: v_and_b32_e32 v30, s14, v26
    dd 0x7c943c11    ; 02454: v_cmp_eq_u32_e32 vcc_lo, s17, v30
    dd 0x8b076a06    ; 02458: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0245c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02460: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02464: s_cbranch_execz 10
    dd 0x32343412    ; 02468: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 0246c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 02470: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 0247c: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 02484: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 02488: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 02490: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02494: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363436ff, 0x7fffffff    ; 02498: v_and_b32_e32 v26, 0x7fffffff, v27
    dd 0x383c5a85    ; 024a0: v_or_b32_e32 v30, 5, v45
    dd 0xbf870112    ; 024a4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a3480    ; 024a8: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0xd44c0006, 0x02023c3c    ; 024ac: v_cmp_gt_u32_e64 s6, s60, v30
    dd 0x02343680    ; 024b4: v_cndmask_b32_e32 v26, 0, v27, vcc_lo
    dd 0xbf870131    ; 024b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8234c1    ; 024bc: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 024c0: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0x7c9a3c0a    ; 024cc: v_cmp_ne_u32_e32 vcc_lo, s10, v30
    dd 0x3a34351b    ; 024d0: v_xor_b32_e32 v26, v27, v26
    dd 0xbf870001    ; 024d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023434ff, 0xff800000    ; 024d8: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a1e7e    ; 024e0: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 024e4: s_cbranch_vccz 14
    dd 0xbf870001    ; 024e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923411    ; 024ec: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 024f0: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 024f8: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 024fc: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007d4080    ; 02500: v_cndmask_b32_e64 v26, 0, 32, s31
    dd 0xd501001b, 0x00194080    ; 02508: v_cndmask_b32_e64 v27, 0, 32, s6
    dd 0xbf870112    ; 02510: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 02514: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 02518: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00012    ; 0251c: s_branch 18
    dd 0xbf870091    ; 02520: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3636340e    ; 02524: v_and_b32_e32 v27, s14, v26
    dd 0x7c943611    ; 02528: v_cmp_eq_u32_e32 vcc_lo, s17, v27
    dd 0x8b076a06    ; 0252c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02530: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02534: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02538: s_cbranch_execz 10
    dd 0x32343412    ; 0253c: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 02540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 02544: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 02550: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 02558: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 0255c: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 02564: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02568: s_wait_alu depctr_vm_vsrc(0)
    dd 0x363438ff, 0x7fffffff    ; 0256c: v_and_b32_e32 v26, 0x7fffffff, v28
    dd 0xbf8700a1    ; 02574: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 02578: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0xcf252080, 0x6a1c0086, 0x1c542d1a    ; 0257c: v_dual_cndmask_b32 v26, 0, v28, vcc_lo :: v_dual_bitop2_b32 v28, 6, v45 bitop3:0x54
    dd 0x7c8234c1    ; 02588: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xbf870132    ; 0258c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202383c    ; 02590: v_cmp_gt_u32_e64 s6, s60, v28
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 02598: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0x7c9a380a    ; 025a4: v_cmp_ne_u32_e32 vcc_lo, s10, v28
    dd 0x3a34351b    ; 025a8: v_xor_b32_e32 v26, v27, v26
    dd 0xbf870001    ; 025ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023434ff, 0xff800000    ; 025b0: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a1e7e    ; 025b8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 025bc: s_cbranch_vccz 14
    dd 0xbf870001    ; 025c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923411    ; 025c4: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 025c8: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 025d0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 025d4: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007d8080    ; 025d8: v_cndmask_b32_e64 v26, 0, 64, s31
    dd 0xd501001b, 0x00198080    ; 025e0: v_cndmask_b32_e64 v27, 0, 64, s6
    dd 0xbf870112    ; 025e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 025ec: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 025f0: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00012    ; 025f4: s_branch 18
    dd 0xbf870091    ; 025f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3636340e    ; 025fc: v_and_b32_e32 v27, s14, v26
    dd 0x7c943611    ; 02600: v_cmp_eq_u32_e32 vcc_lo, s17, v27
    dd 0x8b076a06    ; 02604: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02608: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0260c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02610: s_cbranch_execz 10
    dd 0x32343412    ; 02614: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 02618: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 0261c: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 02628: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 02630: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 02634: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 0263c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02640: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36343aff, 0x7fffffff    ; 02644: v_and_b32_e32 v26, 0x7fffffff, v29
    dd 0xbf8700a1    ; 0264c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 02650: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0x02343a80    ; 02654: v_cndmask_b32_e32 v26, 0, v29, vcc_lo
    dd 0x7c8234c1    ; 02658: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 0265c: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02668: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a34351b    ; 0266c: v_xor_b32_e32 v26, v27, v26
    dd 0x38385a87    ; 02670: v_or_b32_e32 v28, 7, v45
    dd 0x7c9a380a    ; 02674: v_cmp_ne_u32_e32 vcc_lo, s10, v28
    dd 0xbf870003    ; 02678: s_delay_alu instid0(VALU_DEP_3)
    dd 0x023434ff, 0xff800000    ; 0267c: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0xd44c0006, 0x0202383c    ; 02684: v_cmp_gt_u32_e64 s6, s60, v28
    dd 0x8b6a1e7e    ; 0268c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 02690: s_cbranch_vccz 15
    dd 0x7c923411    ; 02694: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 02698: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 026a0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 026a4: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007dfe80, 0x00000080    ; 026a8: v_cndmask_b32_e64 v26, 0, 0x80, s31
    dd 0xd501001b, 0x0019fe80, 0x00000080    ; 026b4: v_cndmask_b32_e64 v27, 0, 0x80, s6
    dd 0xbf870112    ; 026c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 026c4: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 026c8: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00011    ; 026cc: s_branch 17
    dd 0x3636340e    ; 026d0: v_and_b32_e32 v27, s14, v26
    dd 0xbf8704a1    ; 026d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c943611    ; 026d8: v_cmp_eq_u32_e32 vcc_lo, s17, v27
    dd 0x8b076a06    ; 026dc: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 026e0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 026e4: s_cbranch_execz 10
    dd 0x32343412    ; 026e8: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 026ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 026f0: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x0485051a    ; 026fc: v_lshl_add_u32 v26, v26, 2, v33
    dd 0xbf880f9f    ; 02704: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c1a    ; 02708: ds_add_u32 v26, v44 offset:4416
    dd 0x8c7e067e    ; 02710: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00005    ; 02714: s_wait_loadcnt 0x5
    dd 0xbf88ff83    ; 02718: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36342cff, 0x7fffffff    ; 0271c: v_and_b32_e32 v26, 0x7fffffff, v22
    dd 0xd44c0006, 0x0202663c    ; 02724: v_cmp_gt_u32_e64 s6, s60, v51
    dd 0xbf8700a2    ; 0272c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 02730: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0x022c2c80    ; 02734: v_cndmask_b32_e32 v22, 0, v22, vcc_lo
    dd 0x7c822cc1    ; 02738: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd501001a, 0x01a9fec1, 0x80000000    ; 0273c: v_cndmask_b32_e64 v26, -1, 0x80000000, vcc_lo
    dd 0x7c9a660a    ; 02748: v_cmp_ne_u32_e32 vcc_lo, s10, v51
    dd 0xbf870092    ; 0274c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a2c2d1a    ; 02750: v_xor_b32_e32 v22, v26, v22
    dd 0x022c2cff, 0xff800000    ; 02754: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a1e7e    ; 0275c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02760: s_cbranch_vccz 16
    dd 0xbf870001    ; 02764: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c11    ; 02768: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 0276c: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 02774: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02778: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000100    ; 0277c: v_cndmask_b32_e64 v22, 0, 0x100, s31
    dd 0xd501001a, 0x0019fe80, 0x00000100    ; 02788: v_cndmask_b32_e64 v26, 0, 0x100, s6
    dd 0xbf870112    ; 02794: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02798: v_or_b32_e32 v34, v34, v22
    dd 0x38483524    ; 0279c: v_or_b32_e32 v36, v36, v26
    dd 0xbfa00012    ; 027a0: s_branch 18
    dd 0xbf870091    ; 027a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36342c0e    ; 027a8: v_and_b32_e32 v26, s14, v22
    dd 0x7c943411    ; 027ac: v_cmp_eq_u32_e32 vcc_lo, s17, v26
    dd 0x8b076a06    ; 027b0: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 027b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 027b8: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 027bc: s_cbranch_execz 10
    dd 0x322c2c12    ; 027c0: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 027c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 027c8: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 027d4: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 027dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 027e0: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 027e8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 027ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c2eff, 0x7fffffff    ; 027f0: v_and_b32_e32 v22, 0x7fffffff, v23
    dd 0x38345a89    ; 027f8: v_or_b32_e32 v26, 9, v45
    dd 0xbf870112    ; 027fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a2c80    ; 02800: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0xd44c0006, 0x0202343c    ; 02804: v_cmp_gt_u32_e64 s6, s60, v26
    dd 0x022c2e80    ; 0280c: v_cndmask_b32_e32 v22, 0, v23, vcc_lo
    dd 0xbf870131    ; 02810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c822cc1    ; 02814: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 02818: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0x7c9a340a    ; 02824: v_cmp_ne_u32_e32 vcc_lo, s10, v26
    dd 0x3a2c2d17    ; 02828: v_xor_b32_e32 v22, v23, v22
    dd 0xbf870001    ; 0282c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022c2cff, 0xff800000    ; 02830: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a1e7e    ; 02838: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 0283c: s_cbranch_vccz 16
    dd 0xbf870001    ; 02840: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c11    ; 02844: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 02848: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 02850: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02854: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000200    ; 02858: v_cndmask_b32_e64 v22, 0, 0x200, s31
    dd 0xd5010017, 0x0019fe80, 0x00000200    ; 02864: v_cndmask_b32_e64 v23, 0, 0x200, s6
    dd 0xbf870112    ; 02870: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02874: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 02878: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00012    ; 0287c: s_branch 18
    dd 0xbf870091    ; 02880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362e2c0e    ; 02884: v_and_b32_e32 v23, s14, v22
    dd 0x7c942e11    ; 02888: v_cmp_eq_u32_e32 vcc_lo, s17, v23
    dd 0x8b076a06    ; 0288c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02890: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02894: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02898: s_cbranch_execz 10
    dd 0x322c2c12    ; 0289c: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 028a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 028a4: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 028b0: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 028b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 028bc: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 028c4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 028c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c30ff, 0x7fffffff    ; 028cc: v_and_b32_e32 v22, 0x7fffffff, v24
    dd 0xbf8700a1    ; 028d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 028d8: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0xcf252080, 0x6a18008a, 0x18542d16    ; 028dc: v_dual_cndmask_b32 v22, 0, v24, vcc_lo :: v_dual_bitop2_b32 v24, 10, v45 bitop3:0x54
    dd 0x7c822cc1    ; 028e8: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xbf870132    ; 028ec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202303c    ; 028f0: v_cmp_gt_u32_e64 s6, s60, v24
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 028f8: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0x7c9a300a    ; 02904: v_cmp_ne_u32_e32 vcc_lo, s10, v24
    dd 0x3a2c2d17    ; 02908: v_xor_b32_e32 v22, v23, v22
    dd 0xbf870001    ; 0290c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022c2cff, 0xff800000    ; 02910: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a1e7e    ; 02918: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 0291c: s_cbranch_vccz 16
    dd 0xbf870001    ; 02920: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c11    ; 02924: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 02928: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 02930: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02934: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000400    ; 02938: v_cndmask_b32_e64 v22, 0, 0x400, s31
    dd 0xd5010017, 0x0019fe80, 0x00000400    ; 02944: v_cndmask_b32_e64 v23, 0, 0x400, s6
    dd 0xbf870112    ; 02950: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02954: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 02958: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00012    ; 0295c: s_branch 18
    dd 0xbf870091    ; 02960: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362e2c0e    ; 02964: v_and_b32_e32 v23, s14, v22
    dd 0x7c942e11    ; 02968: v_cmp_eq_u32_e32 vcc_lo, s17, v23
    dd 0x8b076a06    ; 0296c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02970: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02974: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02978: s_cbranch_execz 10
    dd 0x322c2c12    ; 0297c: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 02980: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 02984: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 02990: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 02998: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 0299c: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 029a4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 029a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c32ff, 0x7fffffff    ; 029ac: v_and_b32_e32 v22, 0x7fffffff, v25
    dd 0xbf8700a1    ; 029b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 029b8: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x022c3280    ; 029bc: v_cndmask_b32_e32 v22, 0, v25, vcc_lo
    dd 0x7c822cc1    ; 029c0: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 029c4: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 029d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a2c2d17    ; 029d4: v_xor_b32_e32 v22, v23, v22
    dd 0x38305a8b    ; 029d8: v_or_b32_e32 v24, 11, v45
    dd 0x7c9a300a    ; 029dc: v_cmp_ne_u32_e32 vcc_lo, s10, v24
    dd 0xbf870003    ; 029e0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x022c2cff, 0xff800000    ; 029e4: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0xd44c0006, 0x0202303c    ; 029ec: v_cmp_gt_u32_e64 s6, s60, v24
    dd 0x8b6a1e7e    ; 029f4: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 029f8: s_cbranch_vccz 15
    dd 0x7c922c11    ; 029fc: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 02a00: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 02a08: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02a0c: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000800    ; 02a10: v_cndmask_b32_e64 v22, 0, 0x800, s31
    dd 0xd5010017, 0x0019fe80, 0x00000800    ; 02a1c: v_cndmask_b32_e64 v23, 0, 0x800, s6
    dd 0xbf870112    ; 02a28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 02a2c: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 02a30: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00011    ; 02a34: s_branch 17
    dd 0x362e2c0e    ; 02a38: v_and_b32_e32 v23, s14, v22
    dd 0xbf8704a1    ; 02a3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c942e11    ; 02a40: v_cmp_eq_u32_e32 vcc_lo, s17, v23
    dd 0x8b076a06    ; 02a44: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02a48: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02a4c: s_cbranch_execz 10
    dd 0x322c2c12    ; 02a50: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 02a54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 02a58: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x04850516    ; 02a64: v_lshl_add_u32 v22, v22, 2, v33
    dd 0xbf880f9f    ; 02a6c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c16    ; 02a70: ds_add_u32 v22, v44 offset:4416
    dd 0x8c7e067e    ; 02a78: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00004    ; 02a7c: s_wait_loadcnt 0x4
    dd 0xbf88ff83    ; 02a80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362c24ff, 0x7fffffff    ; 02a84: v_and_b32_e32 v22, 0x7fffffff, v18
    dd 0xd44c0006, 0x0202643c    ; 02a8c: v_cmp_gt_u32_e64 s6, s60, v50
    dd 0xbf8700a2    ; 02a94: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 02a98: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x02242480    ; 02a9c: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c8224c1    ; 02aa0: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010016, 0x01a9fec1, 0x80000000    ; 02aa4: v_cndmask_b32_e64 v22, -1, 0x80000000, vcc_lo
    dd 0x7c9a640a    ; 02ab0: v_cmp_ne_u32_e32 vcc_lo, s10, v50
    dd 0xbf870092    ; 02ab4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a242516    ; 02ab8: v_xor_b32_e32 v18, v22, v18
    dd 0x022424ff, 0xff800000    ; 02abc: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a1e7e    ; 02ac4: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02ac8: s_cbranch_vccz 16
    dd 0xbf870001    ; 02acc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922411    ; 02ad0: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 02ad4: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 02adc: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02ae0: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00001000    ; 02ae4: v_cndmask_b32_e64 v18, 0, 0x1000, s31
    dd 0xd5010016, 0x0019fe80, 0x00001000    ; 02af0: v_cndmask_b32_e64 v22, 0, 0x1000, s6
    dd 0xbf870112    ; 02afc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02b00: v_or_b32_e32 v34, v34, v18
    dd 0x38482d24    ; 02b04: v_or_b32_e32 v36, v36, v22
    dd 0xbfa00012    ; 02b08: s_branch 18
    dd 0xbf870091    ; 02b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362c240e    ; 02b10: v_and_b32_e32 v22, s14, v18
    dd 0x7c942c11    ; 02b14: v_cmp_eq_u32_e32 vcc_lo, s17, v22
    dd 0x8b076a06    ; 02b18: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02b1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02b20: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02b24: s_cbranch_execz 10
    dd 0x32242412    ; 02b28: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 02b2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02b30: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02b3c: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02b44: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02b48: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02b50: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02b54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362426ff, 0x7fffffff    ; 02b58: v_and_b32_e32 v18, 0x7fffffff, v19
    dd 0x382c5a8d    ; 02b60: v_or_b32_e32 v22, 13, v45
    dd 0xbf870112    ; 02b64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a2480    ; 02b68: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0xd44c0006, 0x02022c3c    ; 02b6c: v_cmp_gt_u32_e64 s6, s60, v22
    dd 0x02242680    ; 02b74: v_cndmask_b32_e32 v18, 0, v19, vcc_lo
    dd 0xbf870131    ; 02b78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8224c1    ; 02b7c: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02b80: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0x7c9a2c0a    ; 02b8c: v_cmp_ne_u32_e32 vcc_lo, s10, v22
    dd 0x3a242513    ; 02b90: v_xor_b32_e32 v18, v19, v18
    dd 0xbf870001    ; 02b94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022424ff, 0xff800000    ; 02b98: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a1e7e    ; 02ba0: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02ba4: s_cbranch_vccz 16
    dd 0xbf870001    ; 02ba8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922411    ; 02bac: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 02bb0: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 02bb8: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02bbc: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00002000    ; 02bc0: v_cndmask_b32_e64 v18, 0, 0x2000, s31
    dd 0xd5010013, 0x0019fe80, 0x00002000    ; 02bcc: v_cndmask_b32_e64 v19, 0, 0x2000, s6
    dd 0xbf870112    ; 02bd8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02bdc: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02be0: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00012    ; 02be4: s_branch 18
    dd 0xbf870091    ; 02be8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3626240e    ; 02bec: v_and_b32_e32 v19, s14, v18
    dd 0x7c942611    ; 02bf0: v_cmp_eq_u32_e32 vcc_lo, s17, v19
    dd 0x8b076a06    ; 02bf4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02bf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02bfc: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02c00: s_cbranch_execz 10
    dd 0x32242412    ; 02c04: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 02c08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02c0c: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02c18: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02c20: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02c24: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02c2c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02c30: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362428ff, 0x7fffffff    ; 02c34: v_and_b32_e32 v18, 0x7fffffff, v20
    dd 0xbf8700a1    ; 02c3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02c40: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0xcf252080, 0x6a14008e, 0x14542d12    ; 02c44: v_dual_cndmask_b32 v18, 0, v20, vcc_lo :: v_dual_bitop2_b32 v20, 14, v45 bitop3:0x54
    dd 0x7c8224c1    ; 02c50: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xbf870132    ; 02c54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202283c    ; 02c58: v_cmp_gt_u32_e64 s6, s60, v20
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02c60: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0x7c9a280a    ; 02c6c: v_cmp_ne_u32_e32 vcc_lo, s10, v20
    dd 0x3a242513    ; 02c70: v_xor_b32_e32 v18, v19, v18
    dd 0xbf870001    ; 02c74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022424ff, 0xff800000    ; 02c78: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a1e7e    ; 02c80: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02c84: s_cbranch_vccz 16
    dd 0xbf870001    ; 02c88: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922411    ; 02c8c: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 02c90: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 02c98: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02c9c: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00004000    ; 02ca0: v_cndmask_b32_e64 v18, 0, 0x4000, s31
    dd 0xd5010013, 0x0019fe80, 0x00004000    ; 02cac: v_cndmask_b32_e64 v19, 0, 0x4000, s6
    dd 0xbf870112    ; 02cb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02cbc: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02cc0: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00012    ; 02cc4: s_branch 18
    dd 0xbf870091    ; 02cc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3626240e    ; 02ccc: v_and_b32_e32 v19, s14, v18
    dd 0x7c942611    ; 02cd0: v_cmp_eq_u32_e32 vcc_lo, s17, v19
    dd 0x8b076a06    ; 02cd4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02cd8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02cdc: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02ce0: s_cbranch_execz 10
    dd 0x32242412    ; 02ce4: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 02ce8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02cec: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02cf8: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02d00: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02d04: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02d0c: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02d10: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36242aff, 0x7fffffff    ; 02d14: v_and_b32_e32 v18, 0x7fffffff, v21
    dd 0xbf8700a1    ; 02d1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02d20: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0x02242a80    ; 02d24: v_cndmask_b32_e32 v18, 0, v21, vcc_lo
    dd 0x7c8224c1    ; 02d28: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02d2c: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02d38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a242513    ; 02d3c: v_xor_b32_e32 v18, v19, v18
    dd 0x38285a8f    ; 02d40: v_or_b32_e32 v20, 15, v45
    dd 0x7c9a280a    ; 02d44: v_cmp_ne_u32_e32 vcc_lo, s10, v20
    dd 0xbf870003    ; 02d48: s_delay_alu instid0(VALU_DEP_3)
    dd 0x022424ff, 0xff800000    ; 02d4c: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0xd44c0006, 0x0202283c    ; 02d54: v_cmp_gt_u32_e64 s6, s60, v20
    dd 0x8b6a1e7e    ; 02d5c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 02d60: s_cbranch_vccz 15
    dd 0x7c922411    ; 02d64: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 02d68: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 02d70: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02d74: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00008000    ; 02d78: v_cndmask_b32_e64 v18, 0, 0x8000, s31
    dd 0xd5010013, 0x0019fe80, 0x00008000    ; 02d84: v_cndmask_b32_e64 v19, 0, 0x8000, s6
    dd 0xbf870112    ; 02d90: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02d94: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02d98: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00011    ; 02d9c: s_branch 17
    dd 0x3626240e    ; 02da0: v_and_b32_e32 v19, s14, v18
    dd 0xbf8704a1    ; 02da4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c942611    ; 02da8: v_cmp_eq_u32_e32 vcc_lo, s17, v19
    dd 0x8b076a06    ; 02dac: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02db0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02db4: s_cbranch_execz 10
    dd 0x32242412    ; 02db8: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 02dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 02dc0: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x04850512    ; 02dcc: v_lshl_add_u32 v18, v18, 2, v33
    dd 0xbf880f9f    ; 02dd4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c12    ; 02dd8: ds_add_u32 v18, v44 offset:4416
    dd 0x8c7e067e    ; 02de0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00003    ; 02de4: s_wait_loadcnt 0x3
    dd 0xbf88ff83    ; 02de8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36241cff, 0x7fffffff    ; 02dec: v_and_b32_e32 v18, 0x7fffffff, v14
    dd 0xd44c0006, 0x0202623c    ; 02df4: v_cmp_gt_u32_e64 s6, s60, v49
    dd 0xbf8700a2    ; 02dfc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02e00: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0x021c1c80    ; 02e04: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0x7c821cc1    ; 02e08: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd5010012, 0x01a9fec1, 0x80000000    ; 02e0c: v_cndmask_b32_e64 v18, -1, 0x80000000, vcc_lo
    dd 0x7c9a620a    ; 02e18: v_cmp_ne_u32_e32 vcc_lo, s10, v49
    dd 0xbf870092    ; 02e1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a1c1d12    ; 02e20: v_xor_b32_e32 v14, v18, v14
    dd 0x021c1cff, 0xff800000    ; 02e24: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a1e7e    ; 02e2c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02e30: s_cbranch_vccz 16
    dd 0xbf870001    ; 02e34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c11    ; 02e38: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 02e3c: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 02e44: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02e48: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00010000    ; 02e4c: v_cndmask_b32_e64 v14, 0, 0x10000, s31
    dd 0xd5010012, 0x0019fe80, 0x00010000    ; 02e58: v_cndmask_b32_e64 v18, 0, 0x10000, s6
    dd 0xbf870112    ; 02e64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 02e68: v_or_b32_e32 v34, v34, v14
    dd 0x38482524    ; 02e6c: v_or_b32_e32 v36, v36, v18
    dd 0xbfa00012    ; 02e70: s_branch 18
    dd 0xbf870091    ; 02e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36241c0e    ; 02e78: v_and_b32_e32 v18, s14, v14
    dd 0x7c942411    ; 02e7c: v_cmp_eq_u32_e32 vcc_lo, s17, v18
    dd 0x8b076a06    ; 02e80: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02e84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02e88: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02e8c: s_cbranch_execz 10
    dd 0x321c1c12    ; 02e90: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 02e94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 02e98: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 02ea4: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 02eac: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 02eb0: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 02eb8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02ebc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c1eff, 0x7fffffff    ; 02ec0: v_and_b32_e32 v14, 0x7fffffff, v15
    dd 0x38245a91    ; 02ec8: v_or_b32_e32 v18, 17, v45
    dd 0xbf870112    ; 02ecc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a1c80    ; 02ed0: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0xd44c0006, 0x0202243c    ; 02ed4: v_cmp_gt_u32_e64 s6, s60, v18
    dd 0x021c1e80    ; 02edc: v_cndmask_b32_e32 v14, 0, v15, vcc_lo
    dd 0xbf870131    ; 02ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c821cc1    ; 02ee4: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 02ee8: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0x7c9a240a    ; 02ef4: v_cmp_ne_u32_e32 vcc_lo, s10, v18
    dd 0x3a1c1d0f    ; 02ef8: v_xor_b32_e32 v14, v15, v14
    dd 0xbf870001    ; 02efc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021c1cff, 0xff800000    ; 02f00: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a1e7e    ; 02f08: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02f0c: s_cbranch_vccz 16
    dd 0xbf870001    ; 02f10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c11    ; 02f14: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 02f18: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 02f20: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02f24: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00020000    ; 02f28: v_cndmask_b32_e64 v14, 0, 0x20000, s31
    dd 0xd501000f, 0x0019fe80, 0x00020000    ; 02f34: v_cndmask_b32_e64 v15, 0, 0x20000, s6
    dd 0xbf870112    ; 02f40: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 02f44: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 02f48: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00012    ; 02f4c: s_branch 18
    dd 0xbf870091    ; 02f50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1c0e    ; 02f54: v_and_b32_e32 v15, s14, v14
    dd 0x7c941e11    ; 02f58: v_cmp_eq_u32_e32 vcc_lo, s17, v15
    dd 0x8b076a06    ; 02f5c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02f60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02f64: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 02f68: s_cbranch_execz 10
    dd 0x321c1c12    ; 02f6c: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 02f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 02f74: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 02f80: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 02f88: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 02f8c: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 02f94: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 02f98: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c20ff, 0x7fffffff    ; 02f9c: v_and_b32_e32 v14, 0x7fffffff, v16
    dd 0xbf8700a1    ; 02fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 02fa8: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0xcf252080, 0x6a100092, 0x10542d0e    ; 02fac: v_dual_cndmask_b32 v14, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, 18, v45 bitop3:0x54
    dd 0x7c821cc1    ; 02fb8: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xbf870132    ; 02fbc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202203c    ; 02fc0: v_cmp_gt_u32_e64 s6, s60, v16
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 02fc8: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0x7c9a200a    ; 02fd4: v_cmp_ne_u32_e32 vcc_lo, s10, v16
    dd 0x3a1c1d0f    ; 02fd8: v_xor_b32_e32 v14, v15, v14
    dd 0xbf870001    ; 02fdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021c1cff, 0xff800000    ; 02fe0: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a1e7e    ; 02fe8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02fec: s_cbranch_vccz 16
    dd 0xbf870001    ; 02ff0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c11    ; 02ff4: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 02ff8: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 03000: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 03004: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00040000    ; 03008: v_cndmask_b32_e64 v14, 0, 0x40000, s31
    dd 0xd501000f, 0x0019fe80, 0x00040000    ; 03014: v_cndmask_b32_e64 v15, 0, 0x40000, s6
    dd 0xbf870112    ; 03020: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 03024: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 03028: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00012    ; 0302c: s_branch 18
    dd 0xbf870091    ; 03030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1c0e    ; 03034: v_and_b32_e32 v15, s14, v14
    dd 0x7c941e11    ; 03038: v_cmp_eq_u32_e32 vcc_lo, s17, v15
    dd 0x8b076a06    ; 0303c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03040: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03044: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03048: s_cbranch_execz 10
    dd 0x321c1c12    ; 0304c: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 03050: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 03054: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 03060: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 03068: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 0306c: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 03074: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03078: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c22ff, 0x7fffffff    ; 0307c: v_and_b32_e32 v14, 0x7fffffff, v17
    dd 0xbf8700a1    ; 03084: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 03088: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0x021c2280    ; 0308c: v_cndmask_b32_e32 v14, 0, v17, vcc_lo
    dd 0x7c821cc1    ; 03090: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 03094: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 030a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a1c1d0f    ; 030a4: v_xor_b32_e32 v14, v15, v14
    dd 0x38205a93    ; 030a8: v_or_b32_e32 v16, 19, v45
    dd 0x7c9a200a    ; 030ac: v_cmp_ne_u32_e32 vcc_lo, s10, v16
    dd 0xbf870003    ; 030b0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x021c1cff, 0xff800000    ; 030b4: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0xd44c0006, 0x0202203c    ; 030bc: v_cmp_gt_u32_e64 s6, s60, v16
    dd 0x8b6a1e7e    ; 030c4: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 030c8: s_cbranch_vccz 15
    dd 0x7c921c11    ; 030cc: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 030d0: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 030d8: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 030dc: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00080000    ; 030e0: v_cndmask_b32_e64 v14, 0, 0x80000, s31
    dd 0xd501000f, 0x0019fe80, 0x00080000    ; 030ec: v_cndmask_b32_e64 v15, 0, 0x80000, s6
    dd 0xbf870112    ; 030f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 030fc: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 03100: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00011    ; 03104: s_branch 17
    dd 0x361e1c0e    ; 03108: v_and_b32_e32 v15, s14, v14
    dd 0xbf8704a1    ; 0310c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c941e11    ; 03110: v_cmp_eq_u32_e32 vcc_lo, s17, v15
    dd 0x8b076a06    ; 03114: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 03118: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 0311c: s_cbranch_execz 10
    dd 0x321c1c12    ; 03120: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 03124: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 03128: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x0485050e    ; 03134: v_lshl_add_u32 v14, v14, 2, v33
    dd 0xbf880f9f    ; 0313c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0e    ; 03140: ds_add_u32 v14, v44 offset:4416
    dd 0x8c7e067e    ; 03148: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00002    ; 0314c: s_wait_loadcnt 0x2
    dd 0xbf88ff83    ; 03150: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361c14ff, 0x7fffffff    ; 03154: v_and_b32_e32 v14, 0x7fffffff, v10
    dd 0xd44c0006, 0x0202603c    ; 0315c: v_cmp_gt_u32_e64 s6, s60, v48
    dd 0xbf8700a2    ; 03164: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 03168: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0x02141480    ; 0316c: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c8214c1    ; 03170: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000e, 0x01a9fec1, 0x80000000    ; 03174: v_cndmask_b32_e64 v14, -1, 0x80000000, vcc_lo
    dd 0x7c9a600a    ; 03180: v_cmp_ne_u32_e32 vcc_lo, s10, v48
    dd 0xbf870092    ; 03184: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a14150e    ; 03188: v_xor_b32_e32 v10, v14, v10
    dd 0x021414ff, 0xff800000    ; 0318c: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a1e7e    ; 03194: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 03198: s_cbranch_vccz 16
    dd 0xbf870001    ; 0319c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921411    ; 031a0: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 031a4: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 031ac: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 031b0: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00100000    ; 031b4: v_cndmask_b32_e64 v10, 0, 0x100000, s31
    dd 0xd501000e, 0x0019fe80, 0x00100000    ; 031c0: v_cndmask_b32_e64 v14, 0, 0x100000, s6
    dd 0xbf870112    ; 031cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 031d0: v_or_b32_e32 v34, v34, v10
    dd 0x38481d24    ; 031d4: v_or_b32_e32 v36, v36, v14
    dd 0xbfa00012    ; 031d8: s_branch 18
    dd 0xbf870091    ; 031dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361c140e    ; 031e0: v_and_b32_e32 v14, s14, v10
    dd 0x7c941c11    ; 031e4: v_cmp_eq_u32_e32 vcc_lo, s17, v14
    dd 0x8b076a06    ; 031e8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 031ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 031f0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 031f4: s_cbranch_execz 10
    dd 0x32141412    ; 031f8: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 031fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 03200: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 0320c: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 03214: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 03218: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 03220: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03224: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361416ff, 0x7fffffff    ; 03228: v_and_b32_e32 v10, 0x7fffffff, v11
    dd 0x381c5a95    ; 03230: v_or_b32_e32 v14, 21, v45
    dd 0xbf870112    ; 03234: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a1480    ; 03238: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xd44c0006, 0x02021c3c    ; 0323c: v_cmp_gt_u32_e64 s6, s60, v14
    dd 0x02141680    ; 03244: v_cndmask_b32_e32 v10, 0, v11, vcc_lo
    dd 0xbf870131    ; 03248: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8214c1    ; 0324c: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 03250: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0x7c9a1c0a    ; 0325c: v_cmp_ne_u32_e32 vcc_lo, s10, v14
    dd 0x3a14150b    ; 03260: v_xor_b32_e32 v10, v11, v10
    dd 0xbf870001    ; 03264: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021414ff, 0xff800000    ; 03268: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a1e7e    ; 03270: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 03274: s_cbranch_vccz 16
    dd 0xbf870001    ; 03278: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921411    ; 0327c: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 03280: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 03288: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 0328c: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00200000    ; 03290: v_cndmask_b32_e64 v10, 0, 0x200000, s31
    dd 0xd501000b, 0x0019fe80, 0x00200000    ; 0329c: v_cndmask_b32_e64 v11, 0, 0x200000, s6
    dd 0xbf870112    ; 032a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 032ac: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 032b0: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00012    ; 032b4: s_branch 18
    dd 0xbf870091    ; 032b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3616140e    ; 032bc: v_and_b32_e32 v11, s14, v10
    dd 0x7c941611    ; 032c0: v_cmp_eq_u32_e32 vcc_lo, s17, v11
    dd 0x8b076a06    ; 032c4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 032c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 032cc: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 032d0: s_cbranch_execz 10
    dd 0x32141412    ; 032d4: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 032d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 032dc: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 032e8: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 032f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 032f4: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 032fc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03300: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361418ff, 0x7fffffff    ; 03304: v_and_b32_e32 v10, 0x7fffffff, v12
    dd 0xbf8700a1    ; 0330c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 03310: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xcf252080, 0x6a0c0096, 0x0c542d0a    ; 03314: v_dual_cndmask_b32 v10, 0, v12, vcc_lo :: v_dual_bitop2_b32 v12, 22, v45 bitop3:0x54
    dd 0x7c8214c1    ; 03320: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xbf870132    ; 03324: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202183c    ; 03328: v_cmp_gt_u32_e64 s6, s60, v12
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 03330: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0x7c9a180a    ; 0333c: v_cmp_ne_u32_e32 vcc_lo, s10, v12
    dd 0x3a14150b    ; 03340: v_xor_b32_e32 v10, v11, v10
    dd 0xbf870001    ; 03344: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021414ff, 0xff800000    ; 03348: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a1e7e    ; 03350: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 03354: s_cbranch_vccz 16
    dd 0xbf870001    ; 03358: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921411    ; 0335c: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 03360: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 03368: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 0336c: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00400000    ; 03370: v_cndmask_b32_e64 v10, 0, 0x400000, s31
    dd 0xd501000b, 0x0019fe80, 0x00400000    ; 0337c: v_cndmask_b32_e64 v11, 0, 0x400000, s6
    dd 0xbf870112    ; 03388: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 0338c: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 03390: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00012    ; 03394: s_branch 18
    dd 0xbf870091    ; 03398: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3616140e    ; 0339c: v_and_b32_e32 v11, s14, v10
    dd 0x7c941611    ; 033a0: v_cmp_eq_u32_e32 vcc_lo, s17, v11
    dd 0x8b076a06    ; 033a4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 033a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 033ac: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 033b0: s_cbranch_execz 10
    dd 0x32141412    ; 033b4: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 033b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 033bc: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 033c8: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 033d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 033d4: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 033dc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 033e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36141aff, 0x7fffffff    ; 033e4: v_and_b32_e32 v10, 0x7fffffff, v13
    dd 0xbf8700a1    ; 033ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 033f0: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0x02141a80    ; 033f4: v_cndmask_b32_e32 v10, 0, v13, vcc_lo
    dd 0x7c8214c1    ; 033f8: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 033fc: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 03408: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a14150b    ; 0340c: v_xor_b32_e32 v10, v11, v10
    dd 0x38185a97    ; 03410: v_or_b32_e32 v12, 23, v45
    dd 0x7c9a180a    ; 03414: v_cmp_ne_u32_e32 vcc_lo, s10, v12
    dd 0xbf870003    ; 03418: s_delay_alu instid0(VALU_DEP_3)
    dd 0x021414ff, 0xff800000    ; 0341c: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0xd44c0006, 0x0202183c    ; 03424: v_cmp_gt_u32_e64 s6, s60, v12
    dd 0x8b6a1e7e    ; 0342c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 03430: s_cbranch_vccz 15
    dd 0x7c921411    ; 03434: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 03438: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 03440: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 03444: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00800000    ; 03448: v_cndmask_b32_e64 v10, 0, 0x800000, s31
    dd 0xd501000b, 0x0019fe80, 0x00800000    ; 03454: v_cndmask_b32_e64 v11, 0, 0x800000, s6
    dd 0xbf870112    ; 03460: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 03464: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 03468: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00011    ; 0346c: s_branch 17
    dd 0x3616140e    ; 03470: v_and_b32_e32 v11, s14, v10
    dd 0xbf8704a1    ; 03474: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c941611    ; 03478: v_cmp_eq_u32_e32 vcc_lo, s17, v11
    dd 0x8b076a06    ; 0347c: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 03480: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03484: s_cbranch_execz 10
    dd 0x32141412    ; 03488: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 0348c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 03490: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x0485050a    ; 0349c: v_lshl_add_u32 v10, v10, 2, v33
    dd 0xbf880f9f    ; 034a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c0a    ; 034a8: ds_add_u32 v10, v44 offset:4416
    dd 0x8c7e067e    ; 034b0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00001    ; 034b4: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 034b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36140cff, 0x7fffffff    ; 034bc: v_and_b32_e32 v10, 0x7fffffff, v6
    dd 0xd44c0006, 0x02025e3c    ; 034c4: v_cmp_gt_u32_e64 s6, s60, v47
    dd 0xbf8700a2    ; 034cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 034d0: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0x020c0c80    ; 034d4: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820cc1    ; 034d8: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd501000a, 0x01a9fec1, 0x80000000    ; 034dc: v_cndmask_b32_e64 v10, -1, 0x80000000, vcc_lo
    dd 0x7c9a5e0a    ; 034e8: v_cmp_ne_u32_e32 vcc_lo, s10, v47
    dd 0xbf870092    ; 034ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a0c0d0a    ; 034f0: v_xor_b32_e32 v6, v10, v6
    dd 0x020c0cff, 0xff800000    ; 034f4: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a1e7e    ; 034fc: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 03500: s_cbranch_vccz 16
    dd 0xbf870001    ; 03504: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c11    ; 03508: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 0350c: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 03514: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 03518: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x01000000    ; 0351c: v_cndmask_b32_e64 v6, 0, 0x1000000, s31
    dd 0xd501000a, 0x0019fe80, 0x01000000    ; 03528: v_cndmask_b32_e64 v10, 0, 0x1000000, s6
    dd 0xbf870112    ; 03534: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 03538: v_or_b32_e32 v34, v34, v6
    dd 0x38481524    ; 0353c: v_or_b32_e32 v36, v36, v10
    dd 0xbfa00012    ; 03540: s_branch 18
    dd 0xbf870091    ; 03544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36140c0e    ; 03548: v_and_b32_e32 v10, s14, v6
    dd 0x7c941411    ; 0354c: v_cmp_eq_u32_e32 vcc_lo, s17, v10
    dd 0x8b076a06    ; 03550: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03554: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03558: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 0355c: s_cbranch_execz 10
    dd 0x320c0c12    ; 03560: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 03564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 03568: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03574: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 0357c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 03580: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 03588: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 0358c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c0eff, 0x7fffffff    ; 03590: v_and_b32_e32 v6, 0x7fffffff, v7
    dd 0x38145a99    ; 03598: v_or_b32_e32 v10, 25, v45
    dd 0xbf870112    ; 0359c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a0c80    ; 035a0: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0xd44c0006, 0x0202143c    ; 035a4: v_cmp_gt_u32_e64 s6, s60, v10
    dd 0x020c0e80    ; 035ac: v_cndmask_b32_e32 v6, 0, v7, vcc_lo
    dd 0xbf870131    ; 035b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c820cc1    ; 035b4: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 035b8: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0x7c9a140a    ; 035c4: v_cmp_ne_u32_e32 vcc_lo, s10, v10
    dd 0x3a0c0d07    ; 035c8: v_xor_b32_e32 v6, v7, v6
    dd 0xbf870001    ; 035cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020c0cff, 0xff800000    ; 035d0: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a1e7e    ; 035d8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 035dc: s_cbranch_vccz 16
    dd 0xbf870001    ; 035e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c11    ; 035e4: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 035e8: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 035f0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 035f4: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x02000000    ; 035f8: v_cndmask_b32_e64 v6, 0, 0x2000000, s31
    dd 0xd5010007, 0x0019fe80, 0x02000000    ; 03604: v_cndmask_b32_e64 v7, 0, 0x2000000, s6
    dd 0xbf870112    ; 03610: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 03614: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 03618: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00012    ; 0361c: s_branch 18
    dd 0xbf870091    ; 03620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e0c0e    ; 03624: v_and_b32_e32 v7, s14, v6
    dd 0x7c940e11    ; 03628: v_cmp_eq_u32_e32 vcc_lo, s17, v7
    dd 0x8b076a06    ; 0362c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03630: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03634: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03638: s_cbranch_execz 10
    dd 0x320c0c12    ; 0363c: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 03640: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 03644: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03650: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 03658: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 0365c: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 03664: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03668: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c10ff, 0x7fffffff    ; 0366c: v_and_b32_e32 v6, 0x7fffffff, v8
    dd 0xbf8700a1    ; 03674: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 03678: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0xcf252080, 0x6a08009a, 0x08542d06    ; 0367c: v_dual_cndmask_b32 v6, 0, v8, vcc_lo :: v_dual_bitop2_b32 v8, 26, v45 bitop3:0x54
    dd 0x7c820cc1    ; 03688: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xbf870132    ; 0368c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202103c    ; 03690: v_cmp_gt_u32_e64 s6, s60, v8
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 03698: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0x7c9a100a    ; 036a4: v_cmp_ne_u32_e32 vcc_lo, s10, v8
    dd 0x3a0c0d07    ; 036a8: v_xor_b32_e32 v6, v7, v6
    dd 0xbf870001    ; 036ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020c0cff, 0xff800000    ; 036b0: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a1e7e    ; 036b8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 036bc: s_cbranch_vccz 16
    dd 0xbf870001    ; 036c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c11    ; 036c4: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 036c8: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 036d0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 036d4: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x04000000    ; 036d8: v_cndmask_b32_e64 v6, 0, 0x4000000, s31
    dd 0xd5010007, 0x0019fe80, 0x04000000    ; 036e4: v_cndmask_b32_e64 v7, 0, 0x4000000, s6
    dd 0xbf870112    ; 036f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 036f4: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 036f8: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00012    ; 036fc: s_branch 18
    dd 0xbf870091    ; 03700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e0c0e    ; 03704: v_and_b32_e32 v7, s14, v6
    dd 0x7c940e11    ; 03708: v_cmp_eq_u32_e32 vcc_lo, s17, v7
    dd 0x8b076a06    ; 0370c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03710: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03714: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03718: s_cbranch_execz 10
    dd 0x320c0c12    ; 0371c: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 03720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 03724: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03730: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 03738: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 0373c: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 03744: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03748: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c12ff, 0x7fffffff    ; 0374c: v_and_b32_e32 v6, 0x7fffffff, v9
    dd 0xbf8700a1    ; 03754: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 03758: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0x020c1280    ; 0375c: v_cndmask_b32_e32 v6, 0, v9, vcc_lo
    dd 0x7c820cc1    ; 03760: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 03764: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 03770: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a0c0d07    ; 03774: v_xor_b32_e32 v6, v7, v6
    dd 0x38105a9b    ; 03778: v_or_b32_e32 v8, 27, v45
    dd 0x7c9a100a    ; 0377c: v_cmp_ne_u32_e32 vcc_lo, s10, v8
    dd 0xbf870003    ; 03780: s_delay_alu instid0(VALU_DEP_3)
    dd 0x020c0cff, 0xff800000    ; 03784: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0xd44c0006, 0x0202103c    ; 0378c: v_cmp_gt_u32_e64 s6, s60, v8
    dd 0x8b6a1e7e    ; 03794: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 03798: s_cbranch_vccz 15
    dd 0x7c920c11    ; 0379c: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 037a0: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 037a8: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 037ac: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x08000000    ; 037b0: v_cndmask_b32_e64 v6, 0, 0x8000000, s31
    dd 0xd5010007, 0x0019fe80, 0x08000000    ; 037bc: v_cndmask_b32_e64 v7, 0, 0x8000000, s6
    dd 0xbf870112    ; 037c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 037cc: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 037d0: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00011    ; 037d4: s_branch 17
    dd 0x360e0c0e    ; 037d8: v_and_b32_e32 v7, s14, v6
    dd 0xbf8704a1    ; 037dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e11    ; 037e0: v_cmp_eq_u32_e32 vcc_lo, s17, v7
    dd 0x8b076a06    ; 037e4: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 037e8: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 037ec: s_cbranch_execz 10
    dd 0x320c0c12    ; 037f0: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 037f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 037f8: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x04850506    ; 03804: v_lshl_add_u32 v6, v6, 2, v33
    dd 0xbf880f9f    ; 0380c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c06    ; 03810: ds_add_u32 v6, v44 offset:4416
    dd 0x8c7e067e    ; 03818: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00000    ; 0381c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 03820: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360c04ff, 0x7fffffff    ; 03824: v_and_b32_e32 v6, 0x7fffffff, v2
    dd 0xd44c0006, 0x02025c3c    ; 0382c: v_cmp_gt_u32_e64 s6, s60, v46
    dd 0xbf8700a2    ; 03834: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 03838: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0x02040480    ; 0383c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8204c1    ; 03840: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010006, 0x01a9fec1, 0x80000000    ; 03844: v_cndmask_b32_e64 v6, -1, 0x80000000, vcc_lo
    dd 0x7c9a5c0a    ; 03850: v_cmp_ne_u32_e32 vcc_lo, s10, v46
    dd 0xbf870092    ; 03854: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a040506    ; 03858: v_xor_b32_e32 v2, v6, v2
    dd 0x020404ff, 0xff800000    ; 0385c: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a1e7e    ; 03864: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 03868: s_cbranch_vccz 16
    dd 0xbf870001    ; 0386c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920411    ; 03870: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 03874: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 0387c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 03880: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007dfe80, 0x10000000    ; 03884: v_cndmask_b32_e64 v2, 0, 0x10000000, s31
    dd 0xd5010006, 0x0019fe80, 0x10000000    ; 03890: v_cndmask_b32_e64 v6, 0, 0x10000000, s6
    dd 0xbf870112    ; 0389c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 038a0: v_or_b32_e32 v34, v34, v2
    dd 0x38480d24    ; 038a4: v_or_b32_e32 v36, v36, v6
    dd 0xbfa00012    ; 038a8: s_branch 18
    dd 0xbf870091    ; 038ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360c040e    ; 038b0: v_and_b32_e32 v6, s14, v2
    dd 0x7c940c11    ; 038b4: v_cmp_eq_u32_e32 vcc_lo, s17, v6
    dd 0x8b076a06    ; 038b8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 038bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 038c0: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 038c4: s_cbranch_execz 10
    dd 0x32040412    ; 038c8: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 038cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 038d0: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 038dc: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 038e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 038e8: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 038f0: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 038f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360406ff, 0x7fffffff    ; 038f8: v_and_b32_e32 v2, 0x7fffffff, v3
    dd 0x380c5a9d    ; 03900: v_or_b32_e32 v6, 29, v45
    dd 0xbf870112    ; 03904: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a0480    ; 03908: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xd44c0006, 0x02020c3c    ; 0390c: v_cmp_gt_u32_e64 s6, s60, v6
    dd 0x02040680    ; 03914: v_cndmask_b32_e32 v2, 0, v3, vcc_lo
    dd 0xbf870131    ; 03918: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8204c1    ; 0391c: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 03920: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0x7c9a0c0a    ; 0392c: v_cmp_ne_u32_e32 vcc_lo, s10, v6
    dd 0x3a040503    ; 03930: v_xor_b32_e32 v2, v3, v2
    dd 0xbf870001    ; 03934: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020404ff, 0xff800000    ; 03938: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a1e7e    ; 03940: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 03944: s_cbranch_vccz 16
    dd 0xbf870001    ; 03948: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920411    ; 0394c: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 03950: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 03958: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 0395c: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007dfe80, 0x20000000    ; 03960: v_cndmask_b32_e64 v2, 0, 0x20000000, s31
    dd 0xd5010003, 0x0019fe80, 0x20000000    ; 0396c: v_cndmask_b32_e64 v3, 0, 0x20000000, s6
    dd 0xbf870112    ; 03978: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 0397c: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 03980: v_or_b32_e32 v36, v36, v3
    dd 0xbfa00012    ; 03984: s_branch 18
    dd 0xbf870091    ; 03988: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606040e    ; 0398c: v_and_b32_e32 v3, s14, v2
    dd 0x7c940611    ; 03990: v_cmp_eq_u32_e32 vcc_lo, s17, v3
    dd 0x8b076a06    ; 03994: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03998: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0399c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 039a0: s_cbranch_execz 10
    dd 0x32040412    ; 039a4: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 039a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 039ac: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 039b8: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 039c0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 039c4: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 039cc: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 039d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360408ff, 0x7fffffff    ; 039d4: v_and_b32_e32 v2, 0x7fffffff, v4
    dd 0xbf8700a1    ; 039dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0480    ; 039e0: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xcf252080, 0x6a04009e, 0x04542d02    ; 039e4: v_dual_cndmask_b32 v2, 0, v4, vcc_lo :: v_dual_bitop2_b32 v4, 30, v45 bitop3:0x54
    dd 0x7c8204c1    ; 039f0: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xbf870132    ; 039f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202083c    ; 039f8: v_cmp_gt_u32_e64 s6, s60, v4
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 03a00: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0x7c9a080a    ; 03a0c: v_cmp_ne_u32_e32 vcc_lo, s10, v4
    dd 0x3a040503    ; 03a10: v_xor_b32_e32 v2, v3, v2
    dd 0xbf870001    ; 03a14: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020404ff, 0xff800000    ; 03a18: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a1e7e    ; 03a20: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 03a24: s_cbranch_vccz 14
    dd 0xbf870001    ; 03a28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920411    ; 03a2c: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 03a30: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 03a38: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 03a3c: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007de880    ; 03a40: v_cndmask_b32_e64 v2, 0, 2.0, s31
    dd 0xd5010003, 0x0019e880    ; 03a48: v_cndmask_b32_e64 v3, 0, 2.0, s6
    dd 0xbf870112    ; 03a50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 03a54: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 03a58: v_or_b32_e32 v36, v36, v3
    dd 0xbfa00012    ; 03a5c: s_branch 18
    dd 0xbf870091    ; 03a60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606040e    ; 03a64: v_and_b32_e32 v3, s14, v2
    dd 0x7c940611    ; 03a68: v_cmp_eq_u32_e32 vcc_lo, s17, v3
    dd 0x8b076a06    ; 03a6c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 03a70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 03a74: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03a78: s_cbranch_execz 10
    dd 0x32040412    ; 03a7c: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 03a80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 03a84: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 03a90: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 03a98: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 03a9c: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 03aa4: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf88ff83    ; 03aa8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36040aff, 0x7fffffff    ; 03aac: v_and_b32_e32 v2, 0x7fffffff, v5
    dd 0xbf8700a1    ; 03ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0480    ; 03ab8: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02040a80    ; 03abc: v_cndmask_b32_e32 v2, 0, v5, vcc_lo
    dd 0x7c8204c1    ; 03ac0: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 03ac4: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 03ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a040503    ; 03ad4: v_xor_b32_e32 v2, v3, v2
    dd 0x38085a9f    ; 03ad8: v_or_b32_e32 v4, 31, v45
    dd 0x7c9a080a    ; 03adc: v_cmp_ne_u32_e32 vcc_lo, s10, v4
    dd 0xbf870003    ; 03ae0: s_delay_alu instid0(VALU_DEP_3)
    dd 0x020404ff, 0xff800000    ; 03ae4: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0xd44c0006, 0x0202083c    ; 03aec: v_cmp_gt_u32_e64 s6, s60, v4
    dd 0x8b6a1e7e    ; 03af4: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30011    ; 03af8: s_cbranch_vccz 17
    dd 0x7c920411    ; 03afc: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 03b00: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 03b08: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 03b0c: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007dfe80, 0x80000000    ; 03b10: v_cndmask_b32_e64 v2, 0, 0x80000000, s31
    dd 0xd5010003, 0x0019fe80, 0x80000000    ; 03b1c: v_cndmask_b32_e64 v3, 0, 0x80000000, s6
    dd 0xbf870112    ; 03b28: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 03b2c: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 03b30: v_or_b32_e32 v36, v36, v3
    dd 0x8b061e7e    ; 03b34: s_and_b32 s6, exec_lo, s30
    dd 0xbfa1f8fd    ; 03b38: s_cbranch_scc0 63741
    dd 0xbfa00014    ; 03b3c: s_branch 20
    dd 0x3606040e    ; 03b40: v_and_b32_e32 v3, s14, v2
    dd 0xbf8704a1    ; 03b44: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940611    ; 03b48: v_cmp_eq_u32_e32 vcc_lo, s17, v3
    dd 0x8b076a06    ; 03b4c: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 03b50: s_and_saveexec_b32 s6, s7
    dd 0xbfa5000a    ; 03b54: s_cbranch_execz 10
    dd 0x32040412    ; 03b58: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 03b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 03b60: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x04850502    ; 03b6c: v_lshl_add_u32 v2, v2, 2, v33
    dd 0xbf880f9f    ; 03b74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8001140, 0x00002c02    ; 03b78: ds_add_u32 v2, v44 offset:4416
    dd 0x8c7e067e    ; 03b80: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 03b84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b061e7e    ; 03b88: s_and_b32 s6, exec_lo, s30
    dd 0xbfa1f8e8    ; 03b8c: s_cbranch_scc0 63720
    dd 0xbf870001    ; 03b90: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0007, 0x02010124    ; 03b94: v_bcnt_u32_b32 v7, v36, 0
    dd 0x7e0c0500    ; 03b9c: v_readfirstlane_b32 s6, v0
    dd 0xbf881f83    ; 03ba0: s_wait_alu depctr_va_vdst(1) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x02000726    ; 03ba4: ds_bpermute_b32 v2, v38, v7
    dd 0x85078506    ; 03bac: s_lshr_b32 s7, s6, 5
    dd 0xbfc60000    ; 03bb0: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00010102    ; 03bb4: v_cndmask_b32_e64 v2, v2, 0, s0
    dd 0xbf8700d1    ; 03bbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd71e0004, 0x02020524    ; 03bc0: v_bcnt_u32_b32 v4, v36, v2
    dd 0xbf880f9f    ; 03bc8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000427    ; 03bcc: ds_bpermute_b32 v3, v39, v4
    dd 0xbfc60000    ; 03bd4: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00050103    ; 03bd8: v_cndmask_b32_e64 v3, v3, 0, s1
    dd 0x4a0a0903    ; 03be0: v_add_nc_u32_e32 v5, v3, v4
    dd 0xbf880f83    ; 03be4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x04000528    ; 03be8: ds_bpermute_b32 v4, v40, v5
    dd 0xbfc60000    ; 03bf0: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00090104    ; 03bf4: v_cndmask_b32_e64 v4, v4, 0, s2
    dd 0xbf8700d1    ; 03bfc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a0c0b04    ; 03c00: v_add_nc_u32_e32 v6, v4, v5
    dd 0xbf880f83    ; 03c04: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x05000629    ; 03c08: ds_bpermute_b32 v5, v41, v6
    dd 0xbfc60000    ; 03c10: s_wait_dscnt 0x0
    dd 0xd5010005, 0x000d0105    ; 03c14: v_cndmask_b32_e64 v5, v5, 0, s3
    dd 0x4a100d05    ; 03c1c: v_add_nc_u32_e32 v8, v5, v6
    dd 0xbf880f83    ; 03c20: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdacc0000, 0x0600082a    ; 03c24: ds_bpermute_b32 v6, v42, v8
    dd 0xbfc60000    ; 03c2c: s_wait_dscnt 0x0
    dd 0xd5010006, 0x00110106    ; 03c30: v_cndmask_b32_e64 v6, v6, 0, s4
    dd 0xbf88ff83    ; 03c38: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03c3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a101106    ; 03c40: v_add_nc_u32_e32 v8, v6, v8
    dd 0xbe9f2005    ; 03c44: s_and_saveexec_b32 s31, s5
    dd 0x84228207    ; 03c48: s_lshl_b32 s34, s7, 2
    dd 0xbf870009    ; 03c4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e120222    ; 03c50: v_mov_b32_e32 v9, s34
    dd 0xbf880f9f    ; 03c54: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000809    ; 03c58: ds_store_b32 v9, v8
    dd 0x8c7e1f7e    ; 03c60: s_or_b32 exec_lo, exec_lo, s31
    dd 0xbfc60000    ; 03c64: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03c68: s_barrier_signal -1
    dd 0xbf078007    ; 03c6c: s_cmp_lg_u32 s7, 0
    dd 0x986a80c1    ; 03c70: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf06    ; 03c74: s_cmp_gt_u32 s6, 63
    dd 0xbf94ffff    ; 03c78: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x0e000023    ; 03c7c: ds_load_b128 v[14:17], v35
    dd 0xdbfc0010, 0x12000023    ; 03c84: ds_load_b128 v[18:21], v35 offset:16
    dd 0xbfc60001    ; 03c8c: s_wait_dscnt 0x1
    dd 0xbf88ff8b    ; 03c90: s_wait_alu depctr_vm_vsrc(2)
    dd 0x02121c80    ; 03c94: v_cndmask_b32_e32 v9, 0, v14, vcc_lo
    dd 0x986a80c1    ; 03c98: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 03c9c: s_cmp_gt_u32 s6, 0x5f
    dd 0x02141e80    ; 03ca4: v_cndmask_b32_e32 v10, 0, v15, vcc_lo
    dd 0x986a80c1    ; 03ca8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca602080, 0x0b0c120d    ; 03cac: v_dual_cndmask_b32 v11, 0, v16 :: v_dual_add_nc_u32 v12, s13, v9
    dd 0xbf08ff06, 0x0000007f    ; 03cb4: s_cmp_gt_u32 s6, 0x7f
    dd 0x4a1c1d0f    ; 03cbc: v_add_nc_u32_e32 v14, v15, v14
    dd 0x986a80c1    ; 03cc0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf8700c2    ; 03cc4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca602280, 0x0c0c150c    ; 03cc8: v_dual_cndmask_b32 v12, 0, v17 :: v_dual_add_nc_u32 v13, v12, v10
    dd 0xbf08ff06, 0x0000009f    ; 03cd0: s_cmp_gt_u32 s6, 0x9f
    dd 0x986a80c1    ; 03cd8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 03cdc: s_wait_dscnt 0x0
    dd 0xca602480, 0x0d16170d    ; 03ce0: v_dual_cndmask_b32 v13, 0, v18 :: v_dual_add_nc_u32 v22, v13, v11
    dd 0xbf08ff06, 0x000000bf    ; 03ce8: s_cmp_gt_u32 s6, 0xbf
    dd 0x986a80c1    ; 03cf0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870141    ; 03cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x4a1e1916    ; 03cf8: v_add_nc_u32_e32 v15, v22, v12
    dd 0xbf08ff06, 0x000000df    ; 03cfc: s_cmp_gt_u32 s6, 0xdf
    dd 0xcf40910e, 0x00100080, 0x0e6a1310    ; 03d04: v_dual_add_nc_u32 v16, v14, v16 :: v_dual_cndmask_b32 v14, 0, v19, vcc_lo
    dd 0x986a80c1    ; 03d10: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca602880, 0x0f161b0f    ; 03d14: v_dual_cndmask_b32 v15, 0, v20 :: v_dual_add_nc_u32 v22, v15, v13
    dd 0xbf8701a2    ; 03d1c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x4a202310    ; 03d20: v_add_nc_u32_e32 v16, v16, v17
    dd 0x7c9a4880    ; 03d24: v_cmp_ne_u32_e32 vcc_lo, 0, v36
    dd 0x4a221d16    ; 03d28: v_add_nc_u32_e32 v17, v22, v14
    dd 0xbf870091    ; 03d2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410110, 0x00120111, 0x11000f10    ; 03d30: v_dual_add_nc_u32 v16, v16, v18 :: v_dual_add_nc_u32 v17, v17, v15
    dd 0x4c0e0f11    ; 03d3c: v_sub_nc_u32_e32 v7, v17, v7
    dd 0xbf870091    ; 03d40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410110, 0x00130107, 0x07000810    ; 03d44: v_dual_add_nc_u32 v16, v16, v19 :: v_dual_add_nc_u32 v7, v7, v8
    dd 0x4a202910    ; 03d50: v_add_nc_u32_e32 v16, v16, v20
    dd 0xbf870112    ; 03d54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x02020e0f    ; 03d58: v_cmp_gt_u32_e64 s6, s15, v7
    dd 0x4a102b10    ; 03d60: v_add_nc_u32_e32 v8, v16, v21
    dd 0x8b06066a    ; 03d64: s_and_b32 s6, vcc_lo, s6
    dd 0xbf870001    ; 03d68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0e0508    ; 03d6c: v_readfirstlane_b32 s7, v8
    dd 0xbe9f2006    ; 03d70: s_and_saveexec_b32 s31, s6
    dd 0xbfa50027    ; 03d74: s_cbranch_execz 39
    dd 0x4a0e1f0a    ; 03d78: v_add_nc_u32_e32 v7, v10, v15
    dd 0xbea20080    ; 03d7c: s_mov_b32 s34, 0
    dd 0xbf870091    ; 03d80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1d07    ; 03d84: v_add_nc_u32_e32 v7, v7, v14
    dd 0x4a0e1b07    ; 03d88: v_add_nc_u32_e32 v7, v7, v13
    dd 0xbf870091    ; 03d8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1907    ; 03d90: v_add_nc_u32_e32 v7, v7, v12
    dd 0x4a0e1707    ; 03d94: v_add_nc_u32_e32 v7, v7, v11
    dd 0xbf870091    ; 03d98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1307    ; 03d9c: v_add_nc_u32_e32 v7, v7, v9
    dd 0x4a0e0e81    ; 03da0: v_add_nc_u32_e32 v7, 1, v7
    dd 0xbf870091    ; 03da4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x040a0d07    ; 03da8: v_add3_u32 v2, v7, v6, v2
    dd 0xd6550002, 0x04120702    ; 03db0: v_add3_u32 v2, v2, v3, v4
    dd 0xbf870001    ; 03db8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550002, 0x00360b02    ; 03dbc: v_add3_u32 v2, v2, v5, s13
    dd 0xcf510080, 0x002400c1, 0x04002403    ; 03dc4: v_dual_sub_nc_u32 v3, 0, v36 :: v_dual_add_nc_u32 v4, -1, v36
    dd 0xbf8701a2    ; 03dd0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7c96040f    ; 03dd4: v_cmp_le_u32_e32 vcc_lo, s15, v2
    dd 0x4a040481    ; 03dd8: v_add_nc_u32_e32 v2, 1, v2
    dd 0xd6570022, 0x048a0724    ; 03ddc: v_and_or_b32 v34, v36, v3, v34
    dd 0xbf870094    ; 03de4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36484904    ; 03de8: v_and_b32_e32 v36, v4, v36
    dd 0xd44a0006, 0x02024880    ; 03dec: v_cmp_eq_u32_e64 s6, 0, v36
    dd 0x8c066a06    ; 03df4: s_or_b32 s6, s6, vcc_lo
    dd 0xbf870499    ; 03df8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b06067e    ; 03dfc: s_and_b32 s6, exec_lo, s6
    dd 0x8c222206    ; 03e00: s_or_b32 s34, s6, s34
    dd 0xbf870009    ; 03e04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e227e    ; 03e08: s_and_not1_b32 exec_lo, exec_lo, s34
    dd 0xbfa6ffed    ; 03e0c: s_cbranch_execnz 65517
    dd 0x8c7e227e    ; 03e10: s_or_b32 exec_lo, exec_lo, s34
    dd 0xbf870009    ; 03e14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e1f7e    ; 03e18: s_or_b32 exec_lo, exec_lo, s31
    dd 0xd71e000a, 0x02010122    ; 03e1c: v_bcnt_u32_b32 v10, v34, 0
    dd 0xbe804ec1    ; 03e24: s_barrier_signal -1
    dd 0x7e0c0500    ; 03e28: v_readfirstlane_b32 s6, v0
    dd 0xbf881f9f    ; 03e2c: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x02000a26    ; 03e30: ds_bpermute_b32 v2, v38, v10
    dd 0x85238506    ; 03e38: s_lshr_b32 s35, s6, 5
    dd 0xbf94ffff    ; 03e3c: s_barrier_wait 0xffff
    dd 0xbfc60000    ; 03e40: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00010102    ; 03e44: v_cndmask_b32_e64 v2, v2, 0, s0
    dd 0xbf870001    ; 03e4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0002, 0x02020522    ; 03e50: v_bcnt_u32_b32 v2, v34, v2
    dd 0xbf880f9f    ; 03e58: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000227    ; 03e5c: ds_bpermute_b32 v3, v39, v2
    dd 0xbfc60000    ; 03e64: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00050103    ; 03e68: v_cndmask_b32_e64 v3, v3, 0, s1
    dd 0xbf88ff83    ; 03e70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03e74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a040503    ; 03e78: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 03e7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000228    ; 03e80: ds_bpermute_b32 v3, v40, v2
    dd 0xbfc60000    ; 03e88: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00090103    ; 03e8c: v_cndmask_b32_e64 v3, v3, 0, s2
    dd 0xbf88ff83    ; 03e94: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 03e98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a040503    ; 03e9c: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 03ea0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000229    ; 03ea4: ds_bpermute_b32 v3, v41, v2
    dd 0xbfc60000    ; 03eac: s_wait_dscnt 0x0
    dd 0xd5010003, 0x000d0103    ; 03eb0: v_cndmask_b32_e64 v3, v3, 0, s3
    dd 0xbf88ff83    ; 03eb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700d1    ; 03ebc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0x4a040503    ; 03ec0: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 03ec4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0300022a    ; 03ec8: ds_bpermute_b32 v3, v42, v2
    dd 0xbfc60000    ; 03ed0: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00110103    ; 03ed4: v_cndmask_b32_e64 v3, v3, 0, s4
    dd 0x4a160503    ; 03edc: v_add_nc_u32_e32 v11, v3, v2
    dd 0xbe9f2005    ; 03ee0: s_and_saveexec_b32 s31, s5
    dd 0x84228223    ; 03ee4: s_lshl_b32 s34, s35, 2
    dd 0xbf88ff83    ; 03ee8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040222    ; 03eec: v_mov_b32_e32 v2, s34
    dd 0xbf880f9f    ; 03ef0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000b02    ; 03ef4: ds_store_b32 v2, v11
    dd 0x8c7e1f7e    ; 03efc: s_or_b32 exec_lo, exec_lo, s31
    dd 0xbfc60000    ; 03f00: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03f04: s_barrier_signal -1
    dd 0xbea2007e    ; 03f08: s_mov_b32 s34, exec_lo
    dd 0xbf94ffff    ; 03f0c: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x06000023    ; 03f10: ds_load_b128 v[6:9], v35
    dd 0xbf880f87    ; 03f18: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(1)
    dd 0xdbfc0010, 0x02000023    ; 03f1c: ds_load_b128 v[2:5], v35 offset:16
    dd 0xbfc60001    ; 03f24: s_wait_dscnt 0x1
    dd 0x4a180d07    ; 03f28: v_add_nc_u32_e32 v12, v7, v6
    dd 0xbf870091    ; 03f2c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18110c    ; 03f30: v_add_nc_u32_e32 v12, v12, v8
    dd 0x4a18130c    ; 03f34: v_add_nc_u32_e32 v12, v12, v9
    dd 0xbfc60000    ; 03f38: s_wait_dscnt 0x0
    dd 0xbf870091    ; 03f3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18050c    ; 03f40: v_add_nc_u32_e32 v12, v12, v2
    dd 0x4a18070c    ; 03f44: v_add_nc_u32_e32 v12, v12, v3
    dd 0xbf870091    ; 03f48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18090c    ; 03f4c: v_add_nc_u32_e32 v12, v12, v4
    dd 0x4a0a0b0c    ; 03f50: v_add_nc_u32_e32 v5, v12, v5
    dd 0xbf870001    ; 03f54: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e3e0505    ; 03f58: v_readfirstlane_b32 s31, v5
    dd 0x7d9a4480    ; 03f5c: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5f7ed    ; 03f60: s_cbranch_execz 63469
    dd 0xbf08bf06    ; 03f64: s_cmp_gt_u32 s6, 63
    dd 0x986a80c1    ; 03f68: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf078023    ; 03f6c: s_cmp_lg_u32 s35, 0
    dd 0x020a0e80    ; 03f70: v_cndmask_b32_e32 v5, 0, v7, vcc_lo
    dd 0x986a80c1    ; 03f74: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 03f78: s_cmp_gt_u32 s6, 0x5f
    dd 0x020c0c80    ; 03f80: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x986a80c1    ; 03f84: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000007f    ; 03f88: s_cmp_gt_u32 s6, 0x7f
    dd 0x020e1080    ; 03f90: v_cndmask_b32_e32 v7, 0, v8, vcc_lo
    dd 0x986a80c1    ; 03f94: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a0c0c0c    ; 03f98: v_add_nc_u32_e32 v6, s12, v6
    dd 0xbf08ff06, 0x0000009f    ; 03f9c: s_cmp_gt_u32 s6, 0x9f
    dd 0xbf870141    ; 03fa4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x4a0a0b06    ; 03fa8: v_add_nc_u32_e32 v5, v6, v5
    dd 0x020c1280    ; 03fac: v_cndmask_b32_e32 v6, 0, v9, vcc_lo
    dd 0x986a80c1    ; 03fb0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x000000bf    ; 03fb4: s_cmp_gt_u32 s6, 0xbf
    dd 0xca600480, 0x02040f05    ; 03fbc: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_add_nc_u32 v5, v5, v7
    dd 0x986a80c1    ; 03fc4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x000000df    ; 03fc8: s_cmp_gt_u32 s6, 0xdf
    dd 0xbe860080    ; 03fd0: s_mov_b32 s6, 0
    dd 0xbf870001    ; 03fd4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf250080, 0x6a030105, 0x05000603    ; 03fd8: v_dual_cndmask_b32 v3, 0, v3, vcc_lo :: v_dual_add_nc_u32 v5, v5, v6
    dd 0x986a80c1    ; 03fe4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 03fe8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf250080, 0x6a040105, 0x02000204    ; 03fec: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf870091    ; 03ff8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040702    ; 03ffc: v_add_nc_u32_e32 v2, v2, v3
    dd 0x4a040902    ; 04000: v_add_nc_u32_e32 v2, v2, v4
    dd 0xbf870091    ; 04004: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c041502    ; 04008: v_sub_nc_u32_e32 v2, v2, v10
    dd 0x4a041702    ; 0400c: v_add_nc_u32_e32 v2, v2, v11
    dd 0xbf88ff83    ; 04010: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e087522    ; 04014: v_ctz_i32_b32_e32 v4, v34
    dd 0xbf870091    ; 04018: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4120c1, 0x00220104, 0x04542d03    ; 0401c: v_dual_add_nc_u32 v3, -1, v34 :: v_dual_bitop2_b32 v4, v4, v45 bitop3:0x54
    dd 0x36444503    ; 04028: v_and_b32_e32 v34, v3, v34
    dd 0x360604ff, 0x000007ff    ; 0402c: v_and_b32_e32 v3, 0x7ff, v2
    dd 0xbf870191    ; 04034: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf411081, 0x00020082, 0x03000302    ; 04038: v_dual_add_nc_u32 v2, 1, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0x7c944480    ; 04044: v_cmp_eq_u32_e32 vcc_lo, 0, v34
    dd 0xbf881f9f    ; 04048: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341140, 0x00000403    ; 0404c: ds_store_b32 v3, v4 offset:4416
    dd 0x8c06066a    ; 04054: s_or_b32 s6, vcc_lo, s6
    dd 0xbf870009    ; 04058: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e067e    ; 0405c: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffeb    ; 04060: s_cbranch_execnz 65515
    dd 0xbfa0f7ac    ; 04064: s_branch 63404
    dd 0xbf068408    ; 04068: s_cmp_eq_u32 s8, 4
    dd 0xbfa200d6    ; 0406c: s_cbranch_scc1 214
    dd 0xbfc60000    ; 04070: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04074: s_barrier_signal -1
    dd 0x7e0c0500    ; 04078: v_readfirstlane_b32 s6, v0
    dd 0x85078506    ; 0407c: s_lshr_b32 s7, s6, 5
    dd 0xbf94ffff    ; 04080: s_barrier_wait 0xffff
    dd 0xbf882f83    ; 04084: s_wait_alu depctr_va_vdst(2) depctr_vm_vsrc(0)
    dd 0xd8d81140, 0x02000044    ; 04088: ds_load_b32 v2, v68 offset:4416
    dd 0xbf881f9f    ; 04090: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d81544, 0x03000044    ; 04094: ds_load_b32 v3, v68 offset:5444
    dd 0xd8d81948, 0x04000044    ; 0409c: ds_load_b32 v4, v68 offset:6472
    dd 0xd8d81d4c, 0x05000044    ; 040a4: ds_load_b32 v5, v68 offset:7500
    dd 0xd8d82150, 0x06000044    ; 040ac: ds_load_b32 v6, v68 offset:8528
    dd 0xd8d82554, 0x07000044    ; 040b4: ds_load_b32 v7, v68 offset:9556
    dd 0xd8d82958, 0x08000044    ; 040bc: ds_load_b32 v8, v68 offset:10584
    dd 0xd8d82d5c, 0x09000044    ; 040c4: ds_load_b32 v9, v68 offset:11612
    dd 0xbfc60006    ; 040cc: s_wait_dscnt 0x6
    dd 0x4a040503    ; 040d0: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbf880f9f    ; 040d4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83160, 0x03000044    ; 040d8: ds_load_b32 v3, v68 offset:12640
    dd 0xd8d83564, 0x0a000044    ; 040e0: ds_load_b32 v10, v68 offset:13668
    dd 0xbfc60006    ; 040e8: s_wait_dscnt 0x6
    dd 0xd6550002, 0x04160902    ; 040ec: v_add3_u32 v2, v2, v4, v5
    dd 0xbf880f9f    ; 040f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d83968, 0x04000044    ; 040f8: ds_load_b32 v4, v68 offset:14696
    dd 0xd8d83d6c, 0x05000044    ; 04100: ds_load_b32 v5, v68 offset:15724
    dd 0xbfc60006    ; 04108: s_wait_dscnt 0x6
    dd 0xd6550002, 0x041e0d02    ; 0410c: v_add3_u32 v2, v2, v6, v7
    dd 0xbf880f9f    ; 04114: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d84170, 0x06000044    ; 04118: ds_load_b32 v6, v68 offset:16752
    dd 0xd8d84574, 0x07000044    ; 04120: ds_load_b32 v7, v68 offset:17780
    dd 0xd8d84978, 0x0b000044    ; 04128: ds_load_b32 v11, v68 offset:18808
    dd 0xd8d84d7c, 0x0c000044    ; 04130: ds_load_b32 v12, v68 offset:19836
    dd 0xd8341140, 0x00002344    ; 04138: ds_store_b32 v68, v35 offset:4416
    dd 0xd8341544, 0x00002344    ; 04140: ds_store_b32 v68, v35 offset:5444
    dd 0xd8341948, 0x00002344    ; 04148: ds_store_b32 v68, v35 offset:6472
    dd 0xd8341d4c, 0x00002344    ; 04150: ds_store_b32 v68, v35 offset:7500
    dd 0xd8342150, 0x00002344    ; 04158: ds_store_b32 v68, v35 offset:8528
    dd 0xd8342554, 0x00002344    ; 04160: ds_store_b32 v68, v35 offset:9556
    dd 0xd8342958, 0x00002344    ; 04168: ds_store_b32 v68, v35 offset:10584
    dd 0xd8342d5c, 0x00002344    ; 04170: ds_store_b32 v68, v35 offset:11612
    dd 0xd8343160, 0x00002344    ; 04178: ds_store_b32 v68, v35 offset:12640
    dd 0xd8343564, 0x00002344    ; 04180: ds_store_b32 v68, v35 offset:13668
    dd 0xd8343968, 0x00002344    ; 04188: ds_store_b32 v68, v35 offset:14696
    dd 0xd8343d6c, 0x00002344    ; 04190: ds_store_b32 v68, v35 offset:15724
    dd 0xd8344170, 0x00002344    ; 04198: ds_store_b32 v68, v35 offset:16752
    dd 0xd8344574, 0x00002344    ; 041a0: ds_store_b32 v68, v35 offset:17780
    dd 0xd8344978, 0x00002344    ; 041a8: ds_store_b32 v68, v35 offset:18808
    dd 0xd8344d7c, 0x00002344    ; 041b0: ds_store_b32 v68, v35 offset:19836
    dd 0xbfc60018    ; 041b8: s_wait_dscnt 0x18
    dd 0xd6550002, 0x04261102    ; 041bc: v_add3_u32 v2, v2, v8, v9
    dd 0xbfc60016    ; 041c4: s_wait_dscnt 0x16
    dd 0xbf8700a1    ; 041c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x042a0702    ; 041cc: v_add3_u32 v2, v2, v3, v10
    dd 0xbfc60014    ; 041d4: s_wait_dscnt 0x14
    dd 0xd6550002, 0x04160902    ; 041d8: v_add3_u32 v2, v2, v4, v5
    dd 0xbfc60012    ; 041e0: s_wait_dscnt 0x12
    dd 0xbf8700a1    ; 041e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x041e0d02    ; 041e8: v_add3_u32 v2, v2, v6, v7
    dd 0xbfc60010    ; 041f0: s_wait_dscnt 0x10
    dd 0xd6550002, 0x04321702    ; 041f4: v_add3_u32 v2, v2, v11, v12
    dd 0xbf880f9f    ; 041fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x03000226    ; 04200: ds_bpermute_b32 v3, v38, v2
    dd 0xbfc60000    ; 04208: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00010103    ; 0420c: v_cndmask_b32_e64 v3, v3, 0, s0
    dd 0xbf870001    ; 04214: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060503    ; 04218: v_add_nc_u32_e32 v3, v3, v2
    dd 0xbf880f9f    ; 0421c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000327    ; 04220: ds_bpermute_b32 v4, v39, v3
    dd 0xbfc60000    ; 04228: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00050104    ; 0422c: v_cndmask_b32_e64 v4, v4, 0, s1
    dd 0xbf88ff83    ; 04234: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04238: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 0423c: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbf880f9f    ; 04240: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000328    ; 04244: ds_bpermute_b32 v4, v40, v3
    dd 0xbfc60000    ; 0424c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00090104    ; 04250: v_cndmask_b32_e64 v4, v4, 0, s2
    dd 0xbf88ff83    ; 04258: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0425c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 04260: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbf880f9f    ; 04264: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x04000329    ; 04268: ds_bpermute_b32 v4, v41, v3
    dd 0xbfc60000    ; 04270: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000d0104    ; 04274: v_cndmask_b32_e64 v4, v4, 0, s3
    dd 0xbf88ff83    ; 0427c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 04280: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 04284: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbf880f9f    ; 04288: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0400032a    ; 0428c: ds_bpermute_b32 v4, v42, v3
    dd 0xbfc60000    ; 04294: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00110104    ; 04298: v_cndmask_b32_e64 v4, v4, 0, s4
    dd 0xbf88ff83    ; 042a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 042a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a060704    ; 042a8: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbe932005    ; 042ac: s_and_saveexec_b32 s19, s5
    dd 0x841e8207    ; 042b0: s_lshl_b32 s30, s7, 2
    dd 0xbf870009    ; 042b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e08021e    ; 042b8: v_mov_b32_e32 v4, s30
    dd 0xbf880f9f    ; 042bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000304    ; 042c0: ds_store_b32 v4, v3
    dd 0x8c7e137e    ; 042c8: s_or_b32 exec_lo, exec_lo, s19
    dd 0xbfc60000    ; 042cc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 042d0: s_barrier_signal -1
    dd 0xbf078007    ; 042d4: s_cmp_lg_u32 s7, 0
    dd 0x986a80c1    ; 042d8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf06    ; 042dc: s_cmp_gt_u32 s6, 63
    dd 0xbf94ffff    ; 042e0: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 042e4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x04000023    ; 042e8: ds_load_b128 v[4:7], v35
    dd 0xdbf80010, 0x08000023    ; 042f0: ds_load_b96 v[8:10], v35 offset:16
    dd 0xbfc60001    ; 042f8: s_wait_dscnt 0x1
    dd 0x02080880    ; 042fc: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x986a80c1    ; 04300: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 04304: s_cmp_gt_u32 s6, 0x5f
    dd 0x020a0a80    ; 0430c: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x986a80c1    ; 04310: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000007f    ; 04314: s_cmp_gt_u32 s6, 0x7f
    dd 0x020c0c80    ; 0431c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x986a80c1    ; 04320: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca600e80, 0x05040905    ; 04324: v_dual_cndmask_b32 v5, 0, v7 :: v_dual_add_nc_u32 v4, v5, v4
    dd 0xbf08ff06, 0x0000009f    ; 0432c: s_cmp_gt_u32 s6, 0x9f
    dd 0x986a80c1    ; 04334: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 04338: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 0433c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf409104, 0x00060080, 0x066a0804    ; 04340: v_dual_add_nc_u32 v4, v4, v6 :: v_dual_cndmask_b32 v6, 0, v8, vcc_lo
    dd 0xbf08ff06, 0x000000bf    ; 0434c: s_cmp_gt_u32 s6, 0xbf
    dd 0x986a80c1    ; 04354: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a080b04    ; 04358: v_add_nc_u32_e32 v4, v4, v5
    dd 0x020a1280    ; 0435c: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0xbf08ff06, 0x000000df    ; 04360: s_cmp_gt_u32 s6, 0xdf
    dd 0x986a80c1    ; 04368: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 0436c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080d04    ; 04370: v_add_nc_u32_e32 v4, v4, v6
    dd 0xcf250080, 0x6a0a0104, 0x04000506    ; 04374: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_add_nc_u32 v4, v4, v5
    dd 0xbf870091    ; 04380: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550003, 0x040e0d04    ; 04384: v_add3_u32 v3, v4, v6, v3
    dd 0x4c040503    ; 0438c: v_sub_nc_u32_e32 v2, v3, v2
    dd 0xd44b0006, 0x0202060f    ; 04390: v_cmp_le_u32_e64 s6, s15, v3
    dd 0xbf8704a2    ; 04398: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040f    ; 0439c: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0x8b076a06    ; 043a0: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 043a4: s_and_saveexec_b32 s6, s7
    dd 0xbfa5f6c1    ; 043a8: s_cbranch_execz 63169
    dd 0xd6560003, 0x0044252b    ; 043ac: v_lshl_or_b32 v3, v43, s18, s17
    dd 0x4c04040f    ; 043b4: v_sub_nc_u32_e32 v2, s15, v2
    dd 0xbf880f9f    ; 043b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380e0c, 0x00020323    ; 043bc: ds_store_2addr_b32 v35, v3, v2 offset0:12 offset1:14
    dd 0xbfa0f6ba    ; 043c4: s_branch 63162
    dd 0xbe80007e    ; 043c8: s_mov_b32 s0, exec_lo
    dd 0x7d98003d    ; 043cc: v_cmpx_gt_u32_e32 s61, v0
    dd 0xbfa51376    ; 043d0: s_cbranch_execz 4982
    dd 0xbf108018    ; 043d4: s_cmp_eq_u64 s[24:25], 0
    dd 0xcf208080, 0x00000144, 0x01000045    ; 043d8: v_dual_mov_b32 v69, 0 :: v_dual_mov_b32 v1, v68
    dd 0x980080c1    ; 043e4: s_cselect_b32 s0, -1, 0
    dd 0xbf0c813e    ; 043e8: s_bitcmp0_b32 s62, 1
    dd 0xbe830080    ; 043ec: s_mov_b32 s3, 0
    dd 0x980180c1    ; 043f0: s_cselect_b32 s1, -1, 0
    dd 0xbf0c833e    ; 043f4: s_bitcmp0_b32 s62, 3
    dd 0xbf88ff83    ; 043f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x5004881a    ; 043fc: v_add_nc_u64_e32 v[2:3], s[26:27], v[68:69]
    dd 0x98028384    ; 04400: s_cselect_b32 s2, 4, 3
    dd 0xbf0d823e    ; 04404: s_bitcmp1_b32 s62, 2
    dd 0x50088818    ; 04408: v_add_nc_u64_e32 v[4:5], s[24:25], v[68:69]
    dd 0x98028102    ; 0440c: s_cselect_b32 s2, s2, 1
    dd 0xbf870499    ; 04410: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x840402c1    ; 04414: s_lshl_b32 s4, -1, s2
    dd 0xbe841e04    ; 04418: s_not_b32 s4, s4
    dd 0xbfa00021    ; 0441c: s_branch 33
    dd 0xbf88ff83    ; 04420: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870241    ; 04424: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552002, 0x00060004, 0x06400644    ; 04428: v_dual_lshrrev_b32 v68, s2, v6 :: v_dual_bitop2_b32 v6, s4, v6 bitop3:0x40
    dd 0x4a0000ff, 0x00000100    ; 04434: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0x500808ff, 0x00000400    ; 0443c: v_add_nc_u64_e32 v[4:5], 0x400, v[4:5]
    dd 0x4a0202ff, 0x00000400    ; 04444: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd6520008, 0x00710544    ; 0444c: v_lshl_add_u64 v[8:9], v[68:69], 2, s[28:29]
    dd 0xbf870004    ; 04454: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7c96003d    ; 04458: v_cmp_le_u32_e32 vcc_lo, s61, v0
    dd 0xbf881f9f    ; 0445c: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x00000007, 0x00000008    ; 04460: global_load_b32 v7, v[8:9], off
    dd 0x8c03036a    ; 0446c: s_or_b32 s3, vcc_lo, s3
    dd 0xbfc00000    ; 04470: s_wait_loadcnt 0x0
    dd 0xd6460006, 0x04180507    ; 04474: v_lshl_add_u32 v6, v7, s2, v6
    dd 0xbf880f9f    ; 0447c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00000002    ; 04480: global_store_b32 v[2:3], v6, off
    dd 0xbfc50000    ; 0448c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 04490: s_wait_alu depctr_vm_vsrc(0)
    dd 0x500404ff, 0x00000400    ; 04494: v_add_nc_u64_e32 v[2:3], 0x400, v[2:3]
    dd 0x917e037e    ; 0449c: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa51342    ; 044a0: s_cbranch_execz 4930
    dd 0xbf882f9f    ; 044a4: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d81140, 0x06000001    ; 044a8: ds_load_b32 v6, v1 offset:4416
    dd 0x8b6a017e    ; 044b0: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfc60000    ; 044b4: s_wait_dscnt 0x0
    dd 0x260c0c21    ; 044b8: v_min_u32_e32 v6, s33, v6
    dd 0xbfa4000d    ; 044bc: s_cbranch_vccnz 13
    dd 0xbf870091    ; 044c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552081, 0x00060087, 0x06400607    ; 044c4: v_dual_lshrrev_b32 v7, 1, v6 :: v_dual_bitop2_b32 v6, 7, v6 bitop3:0x40
    dd 0x360e0eff, 0x7ffffffc    ; 044d0: v_and_b32_e32 v7, 0x7ffffffc, v7
    dd 0xbf880f9f    ; 044d8: s_wait_alu depctr_va_vdst(0)
    dd 0xee050016, 0x00000007, 0x00000007    ; 044dc: global_load_b32 v7, v7, s[22:23]
    dd 0xbfc00000    ; 044e8: s_wait_loadcnt 0x0
    dd 0xd6560006, 0x04190707    ; 044ec: v_lshl_or_b32 v6, v7, 3, v6
    dd 0x8b6a007e    ; 044f4: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa4ffc9    ; 044f8: s_cbranch_vccnz 65481
    dd 0xbf880f9f    ; 044fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03000000, 0x00000004    ; 04500: global_store_b32 v[4:5], v6, off
    dd 0xbfa0ffc4    ; 0450c: s_branch 65476
    dd 0x8b6a137e    ; 04510: s_and_b32 vcc_lo, exec_lo, s19
    dd 0xbfa408f1    ; 04514: s_cbranch_vccnz 2289
    dd 0x7c9c0823    ; 04518: v_cmp_ge_u32_e32 vcc_lo, s35, v4
    dd 0xd44b0000, 0x02020822    ; 0451c: v_cmp_le_u32_e64 s0, s34, v4
    dd 0xd44e0002, 0x02020a23    ; 04524: v_cmp_ge_u32_e64 s2, s35, v5
    dd 0xd44b0003, 0x02020a22    ; 0452c: v_cmp_le_u32_e64 s3, s34, v5
    dd 0xd4490004, 0x02020823    ; 04534: v_cmp_lt_u32_e64 s4, s35, v4
    dd 0x8b006a00    ; 0453c: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c0c23    ; 04540: v_cmp_ge_u32_e32 vcc_lo, s35, v6
    dd 0xbf88ff83    ; 04544: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010003, 0x00010280    ; 04548: v_cndmask_b32_e64 v3, 0, 1, s0
    dd 0x8b000203    ; 04550: s_and_b32 s0, s3, s2
    dd 0xd5010001, 0x00110280    ; 04554: v_cndmask_b32_e64 v1, 0, 1, s4
    dd 0xd501001c, 0x00010480    ; 0455c: v_cndmask_b32_e64 v28, 0, 2, s0
    dd 0xd44b0000, 0x02020c22    ; 04564: v_cmp_le_u32_e64 s0, s34, v6
    dd 0xd5010002, 0x00090082    ; 0456c: v_cndmask_b32_e64 v2, 2, 0, s2
    dd 0xd44e0002, 0x02020e23    ; 04574: v_cmp_ge_u32_e64 s2, s35, v7
    dd 0xd44b0003, 0x02020e22    ; 0457c: v_cmp_le_u32_e64 s3, s34, v7
    dd 0x8b006a00    ; 04584: s_and_b32 s0, s0, vcc_lo
    dd 0x38020302    ; 04588: v_or_b32_e32 v1, v2, v1
    dd 0x3804071c    ; 0458c: v_or_b32_e32 v2, v28, v3
    dd 0xd501001c, 0x00010880    ; 04590: v_cndmask_b32_e64 v28, 0, 4, s0
    dd 0x8b000203    ; 04598: s_and_b32 s0, s3, s2
    dd 0xd5010003, 0x01a90084    ; 0459c: v_cndmask_b32_e64 v3, 4, 0, vcc_lo
    dd 0xd501001d, 0x00090088    ; 045a4: v_cndmask_b32_e64 v29, 8, 0, s2
    dd 0xd501001e, 0x00011080    ; 045ac: v_cndmask_b32_e64 v30, 0, 8, s0
    dd 0xbf870112    ; 045b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x04760303    ; 045b8: v_or3_b32 v3, v3, v1, v29
    dd 0xd6580002, 0x047a051c    ; 045c0: v_or3_b32 v2, v28, v2, v30
    dd 0x8b007e12    ; 045c8: s_and_b32 s0, s18, exec_lo
    dd 0xbfa1002e    ; 045cc: s_cbranch_scc0 46
    dd 0x7c961022    ; 045d0: v_cmp_le_u32_e32 vcc_lo, s34, v8
    dd 0xd44e0000, 0x02021023    ; 045d4: v_cmp_ge_u32_e64 s0, s35, v8
    dd 0xd44e0002, 0x02021223    ; 045dc: v_cmp_ge_u32_e64 s2, s35, v9
    dd 0xd44b0003, 0x02021222    ; 045e4: v_cmp_le_u32_e64 s3, s34, v9
    dd 0xbf870003    ; 045ec: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x00010090    ; 045f0: v_cndmask_b32_e64 v1, 16, 0, s0
    dd 0x8b00006a    ; 045f8: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c1423    ; 045fc: v_cmp_ge_u32_e32 vcc_lo, s35, v10
    dd 0xd501001c, 0x00012080    ; 04600: v_cndmask_b32_e64 v28, 0, 16, s0
    dd 0xd44b0000, 0x02021422    ; 04608: v_cmp_le_u32_e64 s0, s34, v10
    dd 0xd501001d, 0x000900a0    ; 04610: v_cndmask_b32_e64 v29, 32, 0, s2
    dd 0x8b020203    ; 04618: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900c0    ; 0461c: v_cndmask_b32_e64 v31, 64, 0, vcc_lo
    dd 0xd501001e, 0x00094080    ; 04624: v_cndmask_b32_e64 v30, 0, 32, s2
    dd 0x8b006a00    ; 0462c: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c1623    ; 04630: v_cmp_ge_u32_e32 vcc_lo, s35, v11
    dd 0xd5010020, 0x00018080    ; 04634: v_cndmask_b32_e64 v32, 0, 64, s0
    dd 0xd44b0000, 0x02021622    ; 0463c: v_cmp_le_u32_e64 s0, s34, v11
    dd 0xd6580001, 0x047e3b01    ; 04644: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00000080    ; 0464c: v_cndmask_b32_e64 v29, 0x80, 0, vcc_lo
    dd 0xbf8704a4    ; 04658: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 0465c: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04664: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00000080    ; 04668: v_cndmask_b32_e64 v30, 0, 0x80, s0
    dd 0xbf870113    ; 04674: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04678: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04680: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e10    ; 04688: s_and_b32 s0, s16, exec_lo
    dd 0xbfa2016e    ; 0468c: s_cbranch_scc1 366
    dd 0x8b007e0f    ; 04690: s_and_b32 s0, s15, exec_lo
    dd 0xbfa201a2    ; 04694: s_cbranch_scc1 418
    dd 0x8b007e0e    ; 04698: s_and_b32 s0, s14, exec_lo
    dd 0xbfa201d6    ; 0469c: s_cbranch_scc1 470
    dd 0x8b007e0d    ; 046a0: s_and_b32 s0, s13, exec_lo
    dd 0xbfa10034    ; 046a4: s_cbranch_scc0 52
    dd 0x7c963022    ; 046a8: v_cmp_le_u32_e32 vcc_lo, s34, v24
    dd 0xd44e0000, 0x02023023    ; 046ac: v_cmp_ge_u32_e64 s0, s35, v24
    dd 0xd44e0002, 0x02023223    ; 046b4: v_cmp_ge_u32_e64 s2, s35, v25
    dd 0xd44b0003, 0x02023222    ; 046bc: v_cmp_le_u32_e64 s3, s34, v25
    dd 0xbf870003    ; 046c4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00100000    ; 046c8: v_cndmask_b32_e64 v1, 0x100000, 0, s0
    dd 0x8b00006a    ; 046d4: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c3423    ; 046d8: v_cmp_ge_u32_e32 vcc_lo, s35, v26
    dd 0xd501001c, 0x0001fe80, 0x00100000    ; 046dc: v_cndmask_b32_e64 v28, 0, 0x100000, s0
    dd 0xd44b0000, 0x02023422    ; 046e8: v_cmp_le_u32_e64 s0, s34, v26
    dd 0xd501001d, 0x000900ff, 0x00200000    ; 046f0: v_cndmask_b32_e64 v29, 0x200000, 0, s2
    dd 0x8b020203    ; 046fc: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00400000    ; 04700: v_cndmask_b32_e64 v31, 0x400000, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00200000    ; 0470c: v_cndmask_b32_e64 v30, 0, 0x200000, s2
    dd 0x8b006a00    ; 04718: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c3623    ; 0471c: v_cmp_ge_u32_e32 vcc_lo, s35, v27
    dd 0xd5010020, 0x0001fe80, 0x00400000    ; 04720: v_cndmask_b32_e64 v32, 0, 0x400000, s0
    dd 0xd44b0000, 0x02023622    ; 0472c: v_cmp_le_u32_e64 s0, s34, v27
    dd 0xd6580001, 0x047e3b01    ; 04734: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00800000    ; 0473c: v_cndmask_b32_e64 v29, 0x800000, 0, vcc_lo
    dd 0xbf8704a4    ; 04748: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 0474c: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04754: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00800000    ; 04758: v_cndmask_b32_e64 v30, 0, 0x800000, s0
    dd 0xbf870113    ; 04764: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04768: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04770: v_or3_b32 v2, v28, v30, v2
    dd 0x30020082    ; 04778: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbf870193    ; 0477c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd71e001c, 0x02010103    ; 04780: v_bcnt_u32_b32 v28, v3, 0
    dd 0xd71e001d, 0x02010102    ; 04788: v_bcnt_u32_b32 v29, v2, 0
    dd 0x7c928a81    ; 04790: v_cmp_lt_u32_e32 vcc_lo, 1, v69
    dd 0xbe82007e    ; 04794: s_mov_b32 s2, exec_lo
    dd 0xbf8700a2    ; 04798: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd656001c, 0x0471211d    ; 0479c: v_lshl_or_b32 v28, v29, 16, v28
    dd 0x4a3c02ff, 0x0000007c    ; 047a4: v_add_nc_u32_e32 v30, 0x7c, v1
    dd 0x363a3cff, 0x0000007c    ; 047ac: v_and_b32_e32 v29, 0x7c, v30
    dd 0x4a3c02ff, 0x00000078    ; 047b4: v_add_nc_u32_e32 v30, 0x78, v1
    dd 0xbf881f9f    ; 047bc: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x1d001c1d    ; 047c0: ds_bpermute_b32 v29, v29, v28
    dd 0x363c3cff, 0x0000007c    ; 047c8: v_and_b32_e32 v30, 0x7c, v30
    dd 0xbfc60000    ; 047d0: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 047d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd501001d, 0x0005011d    ; 047d8: v_cndmask_b32_e64 v29, v29, 0, s1
    dd 0x7e020500    ; 047e0: v_readfirstlane_b32 s1, v0
    dd 0xbf870002    ; 047e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a3a391d    ; 047e8: v_add_nc_u32_e32 v29, v29, v28
    dd 0x85008501    ; 047ec: s_lshr_b32 s0, s1, 5
    dd 0xbf880f9f    ; 047f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1e    ; 047f4: ds_bpermute_b32 v30, v30, v29
    dd 0xbfc60000    ; 047fc: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04800: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca603c80, 0x1e1e02ff, 0x00000070    ; 04804: v_dual_cndmask_b32 v30, 0, v30 :: v_dual_add_nc_u32 v31, 0x70, v1
    dd 0xbf8701a1    ; 04810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363e3eff, 0x0000007c    ; 04814: v_and_b32_e32 v31, 0x7c, v31
    dd 0x7c928a83    ; 0481c: v_cmp_lt_u32_e32 vcc_lo, 3, v69
    dd 0x4a3a3b1e    ; 04820: v_add_nc_u32_e32 v29, v30, v29
    dd 0xbf880f9f    ; 04824: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1f    ; 04828: ds_bpermute_b32 v30, v31, v29
    dd 0xbfc60000    ; 04830: s_wait_dscnt 0x0
    dd 0xbf88ff83    ; 04834: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca603c80, 0x1e1e02ff, 0x00000060    ; 04838: v_dual_cndmask_b32 v30, 0, v30 :: v_dual_add_nc_u32 v31, 0x60, v1
    dd 0xbf8701a1    ; 04844: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x363e3eff, 0x0000007c    ; 04848: v_and_b32_e32 v31, 0x7c, v31
    dd 0x7c928a87    ; 04850: v_cmp_lt_u32_e32 vcc_lo, 7, v69
    dd 0x4a3a3b1e    ; 04854: v_add_nc_u32_e32 v29, v30, v29
    dd 0xbf880f9f    ; 04858: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1f    ; 0485c: ds_bpermute_b32 v30, v31, v29
    dd 0xbf88ff83    ; 04864: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd634051f, 0x8bfd8101, 0x0000007c    ; 04868: v_bitop3_b32 v31, v1, 64, 0x7c bitop3:0x6c
    dd 0xbfc60000    ; 04874: s_wait_dscnt 0x0
    dd 0x023c3c80    ; 04878: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0x7c928a8f    ; 0487c: v_cmp_lt_u32_e32 vcc_lo, 15, v69
    dd 0xbf870002    ; 04880: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4a3a3b1e    ; 04884: v_add_nc_u32_e32 v29, v30, v29
    dd 0xbf880f9f    ; 04888: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x1e001d1f    ; 0488c: ds_bpermute_b32 v30, v31, v29
    dd 0xbfc60000    ; 04894: s_wait_dscnt 0x0
    dd 0x023c3c80    ; 04898: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0xbf88ff83    ; 0489c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 048a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a3a3b1e    ; 048a4: v_add_nc_u32_e32 v29, v30, v29
    dd 0x7d948a9f    ; 048a8: v_cmpx_eq_u32_e32 31, v69
    dd 0x8d02027e    ; 048ac: s_xor_b32 s2, exec_lo, s2
    dd 0x84038200    ; 048b0: s_lshl_b32 s3, s0, 2
    dd 0xbf870009    ; 048b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e3c0203    ; 048b8: v_mov_b32_e32 v30, s3
    dd 0xbf880f9f    ; 048bc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001d1e    ; 048c0: ds_store_b32 v30, v29
    dd 0x8c7e027e    ; 048c8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 048cc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 048d0: s_barrier_signal -1
    dd 0x7e440280    ; 048d4: v_mov_b32_e32 v34, 0
    dd 0xbf078000    ; 048d8: s_cmp_lg_u32 s0, 0
    dd 0x986a80c1    ; 048dc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf01    ; 048e0: s_cmp_gt_u32 s1, 63
    dd 0x980080c1    ; 048e4: s_cselect_b32 s0, -1, 0
    dd 0xbf08ff01, 0x0000005f    ; 048e8: s_cmp_gt_u32 s1, 0x5f
    dd 0xbf94ffff    ; 048f0: s_barrier_wait 0xffff
    dd 0xbf880f83    ; 048f4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x1e000022    ; 048f8: ds_load_b128 v[30:33], v34
    dd 0xdbfc0010, 0x3c000022    ; 04900: ds_load_b128 v[60:63], v34 offset:16
    dd 0xbfc60001    ; 04908: s_wait_dscnt 0x1
    dd 0xbf88ff83    ; 0490c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249080, 0x6a1e0080, 0x23001f22    ; 04910: v_dual_cndmask_b32 v34, 0, v30, vcc_lo :: v_dual_cndmask_b32 v35, 0, v31, s0
    dd 0x986a80c1    ; 0491c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff01, 0x0000007f    ; 04920: s_cmp_gt_u32 s1, 0x7f
    dd 0x02804080    ; 04928: v_cndmask_b32_e32 v64, 0, v32, vcc_lo
    dd 0x986a80c1    ; 0492c: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a444523    ; 04930: v_add_nc_u32_e32 v34, v35, v34
    dd 0xbf08ff01, 0x0000009f    ; 04934: s_cmp_gt_u32 s1, 0x9f
    dd 0xca604280, 0x231e3d1f    ; 0493c: v_dual_cndmask_b32 v35, 0, v33 :: v_dual_add_nc_u32 v30, v31, v30
    dd 0x986a80c1    ; 04944: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf8704d2    ; 04948: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x4a3e8122    ; 0494c: v_add_nc_u32_e32 v31, v34, v64
    dd 0xbf08ff01, 0x000000bf    ; 04950: s_cmp_gt_u32 s1, 0xbf
    dd 0xbfc60000    ; 04958: s_wait_dscnt 0x0
    dd 0x02447880    ; 0495c: v_cndmask_b32_e32 v34, 0, v60, vcc_lo
    dd 0x986a80c1    ; 04960: s_cselect_b32 vcc_lo, -1, 0
    dd 0xcf40911e, 0x00200080, 0x206a3d1e    ; 04964: v_dual_add_nc_u32 v30, v30, v32 :: v_dual_cndmask_b32 v32, 0, v61, vcc_lo
    dd 0x4a3e471f    ; 04970: v_add_nc_u32_e32 v31, v31, v35
    dd 0xbf08ff01, 0x000000df    ; 04974: s_cmp_gt_u32 s1, 0xdf
    dd 0x986a80c1    ; 0497c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870131    ; 04980: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf41011f, 0x0022011e, 0x1e00211f    ; 04984: v_dual_add_nc_u32 v31, v31, v34 :: v_dual_add_nc_u32 v30, v30, v33
    dd 0x02427c80    ; 04990: v_cndmask_b32_e32 v33, 0, v62, vcc_lo
    dd 0x8b6a137e    ; 04994: s_and_b32 vcc_lo, exec_lo, s19
    dd 0x4a3e411f    ; 04998: v_add_nc_u32_e32 v31, v31, v32
    dd 0xbf870091    ; 0499c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf41011e, 0x003c011f, 0x1f00211e    ; 049a0: v_dual_add_nc_u32 v30, v30, v60 :: v_dual_add_nc_u32 v31, v31, v33
    dd 0xcf41411e, 0x003d011f, 0x1c001c1e    ; 049ac: v_dual_add_nc_u32 v30, v30, v61 :: v_dual_sub_nc_u32 v28, v31, v28
    dd 0xbf870001    ; 049b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf41011e, 0x003e011c, 0x1c001d1e    ; 049bc: v_dual_add_nc_u32 v30, v30, v62 :: v_dual_add_nc_u32 v28, v28, v29
    dd 0xbe8000ff, 0x0000ffff    ; 049c8: s_mov_b32 s0, 0xffff
    dd 0xbf870481    ; 049d0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf41211e, 0x003f0000, 0x1d401c1e    ; 049d4: v_dual_add_nc_u32 v30, v30, v63 :: v_dual_bitop2_b32 v29, s0, v28 bitop3:0x40
    dd 0xbf870001    ; 049e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e00051e    ; 049e4: v_readfirstlane_b32 s0, v30
    dd 0x32383890    ; 049e8: v_lshrrev_b32_e32 v28, 16, v28
    dd 0xbfa40084    ; 049ec: s_cbranch_vccnz 132
    dd 0x363c0681    ; 049f0: v_and_b32_e32 v30, 1, v3
    dd 0xbf8704a1    ; 049f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c943c81    ; 049f8: v_cmp_eq_u32_e32 vcc_lo, 1, v30
    dd 0xbe81206a    ; 049fc: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04a00: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x1e001d1f    ; 04a04: v_dual_lshlrev_b32 v31, 2, v29 :: v_dual_add_nc_u32 v30, 1, v29
    dd 0xbf880f9f    ; 04a10: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x0000241f    ; 04a14: ds_store_b32 v31, v36 offset:4416
    dd 0xbe813001    ; 04a1c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 04a20: s_cbranch_execz 19
    dd 0x363c0481    ; 04a24: v_and_b32_e32 v30, 1, v2
    dd 0xbe82007e    ; 04a28: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04a2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d943c81    ; 04a30: v_cmpx_eq_u32_e32 1, v30
    dd 0xbfa5000b    ; 04a34: s_cbranch_execz 11
    dd 0xbf88ff83    ; 04a38: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca200104, 0x1f203881    ; 04a3c: v_dual_mov_b32 v31, v4 :: v_dual_add_nc_u32 v32, 1, v28
    dd 0x7e3c6f24    ; 04a44: v_not_b32_e32 v30, v36
    dd 0xbf870002    ; 04a48: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0120, 0x1c000004    ; 04a4c: v_dual_lshlrev_b32 v4, 3, v28 :: v_dual_mov_b32 v28, v32
    dd 0xbf880f9f    ; 04a58: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00001e04    ; 04a5c: ds_store_b64 v4, v[30:31] offset:320
    dd 0x8c7e027e    ; 04a64: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04a68: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e3c031d    ; 04a6c: v_mov_b32_e32 v30, v29
    dd 0x8c7e017e    ; 04a70: s_or_b32 exec_lo, exec_lo, s1
    dd 0x36080682    ; 04a74: v_and_b32_e32 v4, 2, v3
    dd 0xbf8704a1    ; 04a78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 04a7c: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 04a80: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04a84: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001e0081, 0x04001e1d    ; 04a88: v_dual_lshlrev_b32 v29, 2, v30 :: v_dual_add_nc_u32 v4, 1, v30
    dd 0xbf880f9f    ; 04a94: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x0000251d    ; 04a98: ds_store_b32 v29, v37 offset:4416
    dd 0xbe813001    ; 04aa0: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 04aa4: s_cbranch_execz 18
    dd 0x36080482    ; 04aa8: v_and_b32_e32 v4, 2, v2
    dd 0xbe82007e    ; 04aac: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04ab0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04ab4: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 04ab8: s_cbranch_execz 10
    dd 0xbf88ff83    ; 04abc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x1f001c1d    ; 04ac0: v_dual_add_nc_u32 v29, 1, v28 :: v_dual_lshlrev_b32 v31, 3, v28
    dd 0x7e086f25    ; 04acc: v_not_b32_e32 v4, v37
    dd 0xbf870002    ; 04ad0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e38031d    ; 04ad4: v_mov_b32_e32 v28, v29
    dd 0xbf881f9f    ; 04ad8: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x0000041f    ; 04adc: ds_store_b64 v31, v[4:5] offset:320
    dd 0x8c7e027e    ; 04ae4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04ae8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e08031e    ; 04aec: v_mov_b32_e32 v4, v30
    dd 0x8c7e017e    ; 04af0: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a0684    ; 04af4: v_and_b32_e32 v5, 4, v3
    dd 0xbf8704a1    ; 04af8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 04afc: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 04b00: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04b04: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 04b08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x0500041d    ; 04b0c: v_dual_lshlrev_b32 v29, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 04b18: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x0000261d    ; 04b1c: ds_store_b32 v29, v38 offset:4416
    dd 0xbe813001    ; 04b24: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 04b28: s_cbranch_execz 19
    dd 0x360a0484    ; 04b2c: v_and_b32_e32 v5, 4, v2
    dd 0xbe82007e    ; 04b30: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04b34: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 04b38: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 04b3c: s_cbranch_execz 12
    dd 0xbf88ff83    ; 04b40: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf408081, 0x001c0106, 0x1f000005    ; 04b44: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v31, v6
    dd 0x7e3c6f26    ; 04b50: v_not_b32_e32 v30, v38
    dd 0xbf870002    ; 04b54: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000006    ; 04b58: v_dual_lshlrev_b32 v6, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 04b64: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00001e06    ; 04b68: ds_store_b64 v6, v[30:31] offset:320
    dd 0x8c7e027e    ; 04b70: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 04b74: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 04b78: s_or_b32 exec_lo, exec_lo, s1
    dd 0x36080688    ; 04b7c: v_and_b32_e32 v4, 8, v3
    dd 0xbe81007e    ; 04b80: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04b84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04b88: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 04b8c: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 04b90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 04b94: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 04ba0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002704    ; 04ba4: ds_store_b32 v4, v39 offset:4416
    dd 0xbe813001    ; 04bac: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 04bb0: s_cbranch_execz 18
    dd 0xbf88ff83    ; 04bb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36080488    ; 04bb8: v_and_b32_e32 v4, 8, v2
    dd 0xbe82007e    ; 04bbc: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04bc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04bc4: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 04bc8: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x1d001c04    ; 04bcc: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v29, 3, v28
    dd 0x7e0c6f27    ; 04bd8: v_not_b32_e32 v6, v39
    dd 0xbf870002    ; 04bdc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 04be0: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 04be4: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x0000061d    ; 04be8: ds_store_b64 v29, v[6:7] offset:320
    dd 0x8c7e027e    ; 04bf0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04bf4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e3a0305    ; 04bf8: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 04bfc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 04c00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e12    ; 04c04: s_and_b32 s1, s18, exec_lo
    dd 0xbfa200b2    ; 04c08: s_cbranch_scc1 178
    dd 0x8b017e10    ; 04c0c: s_and_b32 s1, s16, exec_lo
    dd 0xbfa20137    ; 04c10: s_cbranch_scc1 311
    dd 0x8b017e0f    ; 04c14: s_and_b32 s1, s15, exec_lo
    dd 0xbfa201c2    ; 04c18: s_cbranch_scc1 450
    dd 0x8b017e0e    ; 04c1c: s_and_b32 s1, s14, exec_lo
    dd 0xbfa2024d    ; 04c20: s_cbranch_scc1 589
    dd 0x8b017e0d    ; 04c24: s_and_b32 s1, s13, exec_lo
    dd 0xbfa202d8    ; 04c28: s_cbranch_scc1 728
    dd 0xbfa0035a    ; 04c2c: s_branch 858
    dd 0x7e020280    ; 04c30: v_mov_b32_e32 v1, 0
    dd 0xbf088204    ; 04c34: s_cmp_gt_u32 s4, 2
    dd 0x981280c1    ; 04c38: s_cselect_b32 s18, -1, 0
    dd 0xbf0a8304    ; 04c3c: s_cmp_lt_u32 s4, 3
    dd 0xbfa1f06a    ; 04c40: s_cbranch_scc0 61546
    dd 0xbfa0f082    ; 04c44: s_branch 61570
    dd 0x7c961822    ; 04c48: v_cmp_le_u32_e32 vcc_lo, s34, v12
    dd 0xd44e0000, 0x02021823    ; 04c4c: v_cmp_ge_u32_e64 s0, s35, v12
    dd 0xd44e0002, 0x02021a23    ; 04c54: v_cmp_ge_u32_e64 s2, s35, v13
    dd 0xd44b0003, 0x02021a22    ; 04c5c: v_cmp_le_u32_e64 s3, s34, v13
    dd 0xbf870003    ; 04c64: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00000100    ; 04c68: v_cndmask_b32_e64 v1, 0x100, 0, s0
    dd 0x8b00006a    ; 04c74: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c1c23    ; 04c78: v_cmp_ge_u32_e32 vcc_lo, s35, v14
    dd 0xd501001c, 0x0001fe80, 0x00000100    ; 04c7c: v_cndmask_b32_e64 v28, 0, 0x100, s0
    dd 0xd44b0000, 0x02021c22    ; 04c88: v_cmp_le_u32_e64 s0, s34, v14
    dd 0xd501001d, 0x000900ff, 0x00000200    ; 04c90: v_cndmask_b32_e64 v29, 0x200, 0, s2
    dd 0x8b020203    ; 04c9c: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00000400    ; 04ca0: v_cndmask_b32_e64 v31, 0x400, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00000200    ; 04cac: v_cndmask_b32_e64 v30, 0, 0x200, s2
    dd 0x8b006a00    ; 04cb8: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c1e23    ; 04cbc: v_cmp_ge_u32_e32 vcc_lo, s35, v15
    dd 0xd5010020, 0x0001fe80, 0x00000400    ; 04cc0: v_cndmask_b32_e64 v32, 0, 0x400, s0
    dd 0xd44b0000, 0x02021e22    ; 04ccc: v_cmp_le_u32_e64 s0, s34, v15
    dd 0xd6580001, 0x047e3b01    ; 04cd4: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00000800    ; 04cdc: v_cndmask_b32_e64 v29, 0x800, 0, vcc_lo
    dd 0xbf8704a4    ; 04ce8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04cec: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04cf4: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00000800    ; 04cf8: v_cndmask_b32_e64 v30, 0, 0x800, s0
    dd 0xbf870113    ; 04d04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04d08: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04d10: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e0f    ; 04d18: s_and_b32 s0, s15, exec_lo
    dd 0xbfa1fe5e    ; 04d1c: s_cbranch_scc0 65118
    dd 0x7c962022    ; 04d20: v_cmp_le_u32_e32 vcc_lo, s34, v16
    dd 0xd44e0000, 0x02022023    ; 04d24: v_cmp_ge_u32_e64 s0, s35, v16
    dd 0xd44e0002, 0x02022223    ; 04d2c: v_cmp_ge_u32_e64 s2, s35, v17
    dd 0xd44b0003, 0x02022222    ; 04d34: v_cmp_le_u32_e64 s3, s34, v17
    dd 0xbf870003    ; 04d3c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00001000    ; 04d40: v_cndmask_b32_e64 v1, 0x1000, 0, s0
    dd 0x8b00006a    ; 04d4c: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c2423    ; 04d50: v_cmp_ge_u32_e32 vcc_lo, s35, v18
    dd 0xd501001c, 0x0001fe80, 0x00001000    ; 04d54: v_cndmask_b32_e64 v28, 0, 0x1000, s0
    dd 0xd44b0000, 0x02022422    ; 04d60: v_cmp_le_u32_e64 s0, s34, v18
    dd 0xd501001d, 0x000900ff, 0x00002000    ; 04d68: v_cndmask_b32_e64 v29, 0x2000, 0, s2
    dd 0x8b020203    ; 04d74: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00004000    ; 04d78: v_cndmask_b32_e64 v31, 0x4000, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00002000    ; 04d84: v_cndmask_b32_e64 v30, 0, 0x2000, s2
    dd 0x8b006a00    ; 04d90: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c2623    ; 04d94: v_cmp_ge_u32_e32 vcc_lo, s35, v19
    dd 0xd5010020, 0x0001fe80, 0x00004000    ; 04d98: v_cndmask_b32_e64 v32, 0, 0x4000, s0
    dd 0xd44b0000, 0x02022622    ; 04da4: v_cmp_le_u32_e64 s0, s34, v19
    dd 0xd6580001, 0x047e3b01    ; 04dac: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00008000    ; 04db4: v_cndmask_b32_e64 v29, 0x8000, 0, vcc_lo
    dd 0xbf8704a4    ; 04dc0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04dc4: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04dcc: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00008000    ; 04dd0: v_cndmask_b32_e64 v30, 0, 0x8000, s0
    dd 0xbf870113    ; 04ddc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04de0: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04de8: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e0e    ; 04df0: s_and_b32 s0, s14, exec_lo
    dd 0xbfa1fe2a    ; 04df4: s_cbranch_scc0 65066
    dd 0x7c962822    ; 04df8: v_cmp_le_u32_e32 vcc_lo, s34, v20
    dd 0xd44e0000, 0x02022823    ; 04dfc: v_cmp_ge_u32_e64 s0, s35, v20
    dd 0xd44e0002, 0x02022a23    ; 04e04: v_cmp_ge_u32_e64 s2, s35, v21
    dd 0xd44b0003, 0x02022a22    ; 04e0c: v_cmp_le_u32_e64 s3, s34, v21
    dd 0xbf870003    ; 04e14: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010001, 0x000100ff, 0x00010000    ; 04e18: v_cndmask_b32_e64 v1, 0x10000, 0, s0
    dd 0x8b00006a    ; 04e24: s_and_b32 s0, vcc_lo, s0
    dd 0x7c9c2c23    ; 04e28: v_cmp_ge_u32_e32 vcc_lo, s35, v22
    dd 0xd501001c, 0x0001fe80, 0x00010000    ; 04e2c: v_cndmask_b32_e64 v28, 0, 0x10000, s0
    dd 0xd44b0000, 0x02022c22    ; 04e38: v_cmp_le_u32_e64 s0, s34, v22
    dd 0xd501001d, 0x000900ff, 0x00020000    ; 04e40: v_cndmask_b32_e64 v29, 0x20000, 0, s2
    dd 0x8b020203    ; 04e4c: s_and_b32 s2, s3, s2
    dd 0xd501001f, 0x01a900ff, 0x00040000    ; 04e50: v_cndmask_b32_e64 v31, 0x40000, 0, vcc_lo
    dd 0xd501001e, 0x0009fe80, 0x00020000    ; 04e5c: v_cndmask_b32_e64 v30, 0, 0x20000, s2
    dd 0x8b006a00    ; 04e68: s_and_b32 s0, s0, vcc_lo
    dd 0x7c9c2e23    ; 04e6c: v_cmp_ge_u32_e32 vcc_lo, s35, v23
    dd 0xd5010020, 0x0001fe80, 0x00040000    ; 04e70: v_cndmask_b32_e64 v32, 0, 0x40000, s0
    dd 0xd44b0000, 0x02022e22    ; 04e7c: v_cmp_le_u32_e64 s0, s34, v23
    dd 0xd6580001, 0x047e3b01    ; 04e84: v_or3_b32 v1, v1, v29, v31
    dd 0xd501001d, 0x01a900ff, 0x00080000    ; 04e8c: v_cndmask_b32_e64 v29, 0x80000, 0, vcc_lo
    dd 0xbf8704a4    ; 04e98: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd658001c, 0x04823d1c    ; 04e9c: v_or3_b32 v28, v28, v30, v32
    dd 0x8b006a00    ; 04ea4: s_and_b32 s0, s0, vcc_lo
    dd 0xd501001e, 0x0001fe80, 0x00080000    ; 04ea8: v_cndmask_b32_e64 v30, 0, 0x80000, s0
    dd 0xbf870113    ; 04eb4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6580003, 0x040e3b01    ; 04eb8: v_or3_b32 v3, v1, v29, v3
    dd 0xd6580002, 0x040a3d1c    ; 04ec0: v_or3_b32 v2, v28, v30, v2
    dd 0x8b007e0d    ; 04ec8: s_and_b32 s0, s13, exec_lo
    dd 0xbfa2fdf6    ; 04ecc: s_cbranch_scc1 65014
    dd 0xbfa0fe29    ; 04ed0: s_branch 65065
    dd 0xbf88ff83    ; 04ed4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36080690    ; 04ed8: v_and_b32_e32 v4, 16, v3
    dd 0xbe81007e    ; 04edc: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04ee0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04ee4: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 04ee8: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 04eec: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 04ef8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002804    ; 04efc: ds_store_b32 v4, v40 offset:4416
    dd 0xbe813001    ; 04f04: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 04f08: s_cbranch_execz 18
    dd 0xbf88ff83    ; 04f0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36080490    ; 04f10: v_and_b32_e32 v4, 16, v2
    dd 0xbe82007e    ; 04f14: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04f1c: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 04f20: s_cbranch_execz 9
    dd 0xca200108, 0x05063881    ; 04f24: v_dual_mov_b32 v5, v8 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f28    ; 04f2c: v_not_b32_e32 v4, v40
    dd 0xbf870002    ; 04f30: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 04f34: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 04f3c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 04f40: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 04f48: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 04f4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 04f50: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 04f54: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 04f58: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806a0    ; 04f5c: v_and_b32_e32 v4, 32, v3
    dd 0xbf8704a1    ; 04f60: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 04f64: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 04f68: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04f6c: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 04f70: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 04f7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002906    ; 04f80: ds_store_b32 v6, v41 offset:4416
    dd 0xbe813001    ; 04f88: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50011    ; 04f8c: s_cbranch_execz 17
    dd 0x360804a0    ; 04f90: v_and_b32_e32 v4, 32, v2
    dd 0xbe82007e    ; 04f94: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f98: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 04f9c: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 04fa0: s_cbranch_execz 10
    dd 0xbf88ff83    ; 04fa4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 04fa8: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e106f29    ; 04fb4: v_not_b32_e32 v8, v41
    dd 0xbf870002    ; 04fb8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 04fbc: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 04fc0: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000806    ; 04fc4: ds_store_b64 v6, v[8:9] offset:320
    dd 0x8c7e027e    ; 04fcc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 04fd0: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 04fd4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06c0    ; 04fd8: v_and_b32_e32 v5, 64, v3
    dd 0xbf8704a1    ; 04fdc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 04fe0: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 04fe4: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 04fe8: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 04fec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 04ff0: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 04ffc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002a06    ; 05000: ds_store_b32 v6, v42 offset:4416
    dd 0xbe813001    ; 05008: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 0500c: s_cbranch_execz 19
    dd 0x360a04c0    ; 05010: v_and_b32_e32 v5, 64, v2
    dd 0xbe82007e    ; 05014: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05018: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 0501c: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 05020: s_cbranch_execz 12
    dd 0xcf408081, 0x001c010a, 0x07000005    ; 05024: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v10
    dd 0xbf88ff83    ; 05030: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f2a    ; 05034: v_not_b32_e32 v6, v42
    dd 0xbf870002    ; 05038: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 0503c: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 05048: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 0504c: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 05054: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 05058: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 0505c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00000080    ; 05060: v_and_b32_e32 v4, 0x80, v3
    dd 0xbe81007e    ; 05068: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0506c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05070: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05074: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 05078: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 05084: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002b04    ; 05088: ds_store_b32 v4, v43 offset:4416
    dd 0xbe813001    ; 05090: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05094: s_cbranch_execz 18
    dd 0xbf88ff83    ; 05098: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00000080    ; 0509c: v_and_b32_e32 v4, 0x80, v2
    dd 0xbe82007e    ; 050a4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 050a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 050ac: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 050b0: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 050b4: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e146f2b    ; 050c0: v_not_b32_e32 v10, v43
    dd 0xbf870002    ; 050c4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 050c8: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 050cc: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000a06    ; 050d0: ds_store_b64 v6, v[10:11] offset:320
    dd 0x8c7e027e    ; 050d8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 050dc: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 050e0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 050e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e10    ; 050e8: s_and_b32 s1, s16, exec_lo
    dd 0xbfa1fec9    ; 050ec: s_cbranch_scc0 65225
    dd 0xbf88ff83    ; 050f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00000100    ; 050f4: v_and_b32_e32 v4, 0x100, v3
    dd 0xbe81007e    ; 050fc: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05100: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05104: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05108: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 0510c: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 05118: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002c04    ; 0511c: ds_store_b32 v4, v44 offset:4416
    dd 0xbe813001    ; 05124: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 05128: s_cbranch_execz 19
    dd 0xbf88ff83    ; 0512c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00000100    ; 05130: v_and_b32_e32 v4, 0x100, v2
    dd 0xbe82007e    ; 05138: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0513c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05140: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05144: s_cbranch_execz 9
    dd 0xca20010c, 0x05063881    ; 05148: v_dual_mov_b32 v5, v12 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f2c    ; 05150: v_not_b32_e32 v4, v44
    dd 0xbf870002    ; 05154: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 05158: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 05160: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 05164: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 0516c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 05170: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 05174: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 05178: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 0517c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00000200    ; 05180: v_and_b32_e32 v4, 0x200, v3
    dd 0xbf8704a1    ; 05188: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 0518c: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 05190: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05194: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 05198: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 051a4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002d06    ; 051a8: ds_store_b32 v6, v45 offset:4416
    dd 0xbe813001    ; 051b0: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 051b4: s_cbranch_execz 18
    dd 0x360804ff, 0x00000200    ; 051b8: v_and_b32_e32 v4, 0x200, v2
    dd 0xbe82007e    ; 051c0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 051c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 051c8: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 051cc: s_cbranch_execz 10
    dd 0xbf88ff83    ; 051d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 051d4: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e186f2d    ; 051e0: v_not_b32_e32 v12, v45
    dd 0xbf870002    ; 051e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 051e8: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 051ec: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000c06    ; 051f0: ds_store_b64 v6, v[12:13] offset:320
    dd 0x8c7e027e    ; 051f8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 051fc: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 05200: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00000400    ; 05204: v_and_b32_e32 v5, 0x400, v3
    dd 0xbf8704a1    ; 0520c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 05210: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 05214: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05218: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 0521c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 05220: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 0522c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002e06    ; 05230: ds_store_b32 v6, v46 offset:4416
    dd 0xbe813001    ; 05238: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 0523c: s_cbranch_execz 20
    dd 0x360a04ff, 0x00000400    ; 05240: v_and_b32_e32 v5, 0x400, v2
    dd 0xbe82007e    ; 05248: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0524c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 05250: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 05254: s_cbranch_execz 12
    dd 0xcf408081, 0x001c010e, 0x07000005    ; 05258: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v14
    dd 0xbf88ff83    ; 05264: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f2e    ; 05268: v_not_b32_e32 v6, v46
    dd 0xbf870002    ; 0526c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 05270: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 0527c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 05280: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 05288: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 0528c: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 05290: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00000800    ; 05294: v_and_b32_e32 v4, 0x800, v3
    dd 0xbe81007e    ; 0529c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 052a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 052a4: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 052a8: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 052ac: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 052b8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00002f04    ; 052bc: ds_store_b32 v4, v47 offset:4416
    dd 0xbe813001    ; 052c4: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 052c8: s_cbranch_execz 18
    dd 0xbf88ff83    ; 052cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00000800    ; 052d0: v_and_b32_e32 v4, 0x800, v2
    dd 0xbe82007e    ; 052d8: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 052dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 052e0: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 052e4: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 052e8: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e1c6f2f    ; 052f4: v_not_b32_e32 v14, v47
    dd 0xbf870002    ; 052f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 052fc: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05300: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000e06    ; 05304: ds_store_b64 v6, v[14:15] offset:320
    dd 0x8c7e027e    ; 0530c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 05310: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 05314: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 05318: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e0f    ; 0531c: s_and_b32 s1, s15, exec_lo
    dd 0xbfa1fe3e    ; 05320: s_cbranch_scc0 65086
    dd 0xbf88ff83    ; 05324: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00001000    ; 05328: v_and_b32_e32 v4, 0x1000, v3
    dd 0xbe81007e    ; 05330: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05334: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05338: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 0533c: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 05340: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 0534c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003004    ; 05350: ds_store_b32 v4, v48 offset:4416
    dd 0xbe813001    ; 05358: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 0535c: s_cbranch_execz 19
    dd 0xbf88ff83    ; 05360: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00001000    ; 05364: v_and_b32_e32 v4, 0x1000, v2
    dd 0xbe82007e    ; 0536c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05370: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05374: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05378: s_cbranch_execz 9
    dd 0xca200110, 0x05063881    ; 0537c: v_dual_mov_b32 v5, v16 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f30    ; 05384: v_not_b32_e32 v4, v48
    dd 0xbf870002    ; 05388: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 0538c: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 05394: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 05398: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 053a0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 053a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 053a8: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 053ac: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 053b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00002000    ; 053b4: v_and_b32_e32 v4, 0x2000, v3
    dd 0xbf8704a1    ; 053bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 053c0: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 053c4: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 053c8: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 053cc: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 053d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003106    ; 053dc: ds_store_b32 v6, v49 offset:4416
    dd 0xbe813001    ; 053e4: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 053e8: s_cbranch_execz 18
    dd 0x360804ff, 0x00002000    ; 053ec: v_and_b32_e32 v4, 0x2000, v2
    dd 0xbe82007e    ; 053f4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 053f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 053fc: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 05400: s_cbranch_execz 10
    dd 0xbf88ff83    ; 05404: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05408: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e206f31    ; 05414: v_not_b32_e32 v16, v49
    dd 0xbf870002    ; 05418: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 0541c: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05420: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001006    ; 05424: ds_store_b64 v6, v[16:17] offset:320
    dd 0x8c7e027e    ; 0542c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 05430: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 05434: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00004000    ; 05438: v_and_b32_e32 v5, 0x4000, v3
    dd 0xbf8704a1    ; 05440: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 05444: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 05448: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 0544c: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 05450: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 05454: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 05460: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003206    ; 05464: ds_store_b32 v6, v50 offset:4416
    dd 0xbe813001    ; 0546c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 05470: s_cbranch_execz 20
    dd 0x360a04ff, 0x00004000    ; 05474: v_and_b32_e32 v5, 0x4000, v2
    dd 0xbe82007e    ; 0547c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05480: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 05484: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 05488: s_cbranch_execz 12
    dd 0xcf408081, 0x001c0112, 0x07000005    ; 0548c: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v18
    dd 0xbf88ff83    ; 05498: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f32    ; 0549c: v_not_b32_e32 v6, v50
    dd 0xbf870002    ; 054a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 054a4: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 054b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 054b4: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 054bc: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 054c0: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 054c4: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00008000    ; 054c8: v_and_b32_e32 v4, 0x8000, v3
    dd 0xbe81007e    ; 054d0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 054d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 054d8: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 054dc: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 054e0: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 054ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003304    ; 054f0: ds_store_b32 v4, v51 offset:4416
    dd 0xbe813001    ; 054f8: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 054fc: s_cbranch_execz 18
    dd 0xbf88ff83    ; 05500: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00008000    ; 05504: v_and_b32_e32 v4, 0x8000, v2
    dd 0xbe82007e    ; 0550c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05510: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05514: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 05518: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 0551c: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e246f33    ; 05528: v_not_b32_e32 v18, v51
    dd 0xbf870002    ; 0552c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05530: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05534: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001206    ; 05538: ds_store_b64 v6, v[18:19] offset:320
    dd 0x8c7e027e    ; 05540: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 05544: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 05548: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 0554c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e0e    ; 05550: s_and_b32 s1, s14, exec_lo
    dd 0xbfa1fdb3    ; 05554: s_cbranch_scc0 64947
    dd 0xbf88ff83    ; 05558: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00010000    ; 0555c: v_and_b32_e32 v4, 0x10000, v3
    dd 0xbe81007e    ; 05564: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05568: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 0556c: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05570: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 05574: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 05580: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003404    ; 05584: ds_store_b32 v4, v52 offset:4416
    dd 0xbe813001    ; 0558c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 05590: s_cbranch_execz 19
    dd 0xbf88ff83    ; 05594: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00010000    ; 05598: v_and_b32_e32 v4, 0x10000, v2
    dd 0xbe82007e    ; 055a0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 055a4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 055a8: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 055ac: s_cbranch_execz 9
    dd 0xca200114, 0x05063881    ; 055b0: v_dual_mov_b32 v5, v20 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f34    ; 055b8: v_not_b32_e32 v4, v52
    dd 0xbf870002    ; 055bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 055c0: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 055c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 055cc: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 055d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 055d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 055dc: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 055e0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 055e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00020000    ; 055e8: v_and_b32_e32 v4, 0x20000, v3
    dd 0xbf8704a1    ; 055f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 055f4: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 055f8: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 055fc: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 05600: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 0560c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003506    ; 05610: ds_store_b32 v6, v53 offset:4416
    dd 0xbe813001    ; 05618: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 0561c: s_cbranch_execz 18
    dd 0x360804ff, 0x00020000    ; 05620: v_and_b32_e32 v4, 0x20000, v2
    dd 0xbe82007e    ; 05628: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0562c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05630: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 05634: s_cbranch_execz 10
    dd 0xbf88ff83    ; 05638: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 0563c: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e286f35    ; 05648: v_not_b32_e32 v20, v53
    dd 0xbf870002    ; 0564c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05650: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05654: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001406    ; 05658: ds_store_b64 v6, v[20:21] offset:320
    dd 0x8c7e027e    ; 05660: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 05664: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 05668: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00040000    ; 0566c: v_and_b32_e32 v5, 0x40000, v3
    dd 0xbf8704a1    ; 05674: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 05678: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 0567c: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05680: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 05684: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 05688: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 05694: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003606    ; 05698: ds_store_b32 v6, v54 offset:4416
    dd 0xbe813001    ; 056a0: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 056a4: s_cbranch_execz 20
    dd 0x360a04ff, 0x00040000    ; 056a8: v_and_b32_e32 v5, 0x40000, v2
    dd 0xbe82007e    ; 056b0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 056b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 056b8: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 056bc: s_cbranch_execz 12
    dd 0xcf408081, 0x001c0116, 0x07000005    ; 056c0: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v22
    dd 0xbf88ff83    ; 056cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f36    ; 056d0: v_not_b32_e32 v6, v54
    dd 0xbf870002    ; 056d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 056d8: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 056e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 056e8: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 056f0: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 056f4: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 056f8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360806ff, 0x00080000    ; 056fc: v_and_b32_e32 v4, 0x80000, v3
    dd 0xbe81007e    ; 05704: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05708: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 0570c: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 05710: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x1d000504    ; 05714: v_dual_lshlrev_b32 v4, 2, v5 :: v_dual_add_nc_u32 v29, 1, v5
    dd 0xbf880f9f    ; 05720: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003704    ; 05724: ds_store_b32 v4, v55 offset:4416
    dd 0xbe813001    ; 0572c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05730: s_cbranch_execz 18
    dd 0xbf88ff83    ; 05734: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00080000    ; 05738: v_and_b32_e32 v4, 0x80000, v2
    dd 0xbe82007e    ; 05740: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05744: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05748: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 0574c: s_cbranch_execz 9
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05750: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e2c6f37    ; 0575c: v_not_b32_e32 v22, v55
    dd 0xbf870002    ; 05760: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05764: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05768: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001606    ; 0576c: ds_store_b64 v6, v[22:23] offset:320
    dd 0x8c7e027e    ; 05774: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e3a0305    ; 05778: v_mov_b32_e32 v29, v5
    dd 0x8c7e017e    ; 0577c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 05780: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b017e0d    ; 05784: s_and_b32 s1, s13, exec_lo
    dd 0xbfa10083    ; 05788: s_cbranch_scc0 131
    dd 0xbf88ff83    ; 0578c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00100000    ; 05790: v_and_b32_e32 v4, 0x100000, v3
    dd 0xbe81007e    ; 05798: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0579c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 057a0: v_cmpx_ne_u32_e32 0, v4
    dd 0x8d01017e    ; 057a4: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x001d0081, 0x05001d04    ; 057a8: v_dual_lshlrev_b32 v4, 2, v29 :: v_dual_add_nc_u32 v5, 1, v29
    dd 0xbf880f9f    ; 057b4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003804    ; 057b8: ds_store_b32 v4, v56 offset:4416
    dd 0xbe813001    ; 057c0: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50013    ; 057c4: s_cbranch_execz 19
    dd 0xbf88ff83    ; 057c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360804ff, 0x00100000    ; 057cc: v_and_b32_e32 v4, 0x100000, v2
    dd 0xbe82007e    ; 057d4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 057d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 057dc: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa50009    ; 057e0: s_cbranch_execz 9
    dd 0xca200118, 0x05063881    ; 057e4: v_dual_mov_b32 v5, v24 :: v_dual_add_nc_u32 v6, 1, v28
    dd 0x7e086f38    ; 057ec: v_not_b32_e32 v4, v56
    dd 0xbf870002    ; 057f0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca220106, 0x1c063883    ; 057f4: v_dual_mov_b32 v28, v6 :: v_dual_lshlrev_b32 v7, 3, v28
    dd 0xbf880f9f    ; 057fc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000407    ; 05800: ds_store_b64 v7, v[4:5] offset:320
    dd 0x8c7e027e    ; 05808: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf88ff83    ; 0580c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0a031d    ; 05810: v_mov_b32_e32 v5, v29
    dd 0x8c7e017e    ; 05814: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf88ff83    ; 05818: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360806ff, 0x00200000    ; 0581c: v_and_b32_e32 v4, 0x200000, v3
    dd 0xbf8704a1    ; 05824: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0880    ; 05828: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xbe81206a    ; 0582c: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 05830: s_xor_b32 s1, exec_lo, s1
    dd 0xcf450082, 0x00050081, 0x04000506    ; 05834: v_dual_lshlrev_b32 v6, 2, v5 :: v_dual_add_nc_u32 v4, 1, v5
    dd 0xbf880f9f    ; 05840: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003906    ; 05844: ds_store_b32 v6, v57 offset:4416
    dd 0xbe813001    ; 0584c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50012    ; 05850: s_cbranch_execz 18
    dd 0x360804ff, 0x00200000    ; 05854: v_and_b32_e32 v4, 0x200000, v2
    dd 0xbe82007e    ; 0585c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05860: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0880    ; 05864: v_cmpx_ne_u32_e32 0, v4
    dd 0xbfa5000a    ; 05868: s_cbranch_execz 10
    dd 0xbf88ff83    ; 0586c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf411081, 0x001c0083, 0x06001c04    ; 05870: v_dual_add_nc_u32 v4, 1, v28 :: v_dual_lshlrev_b32 v6, 3, v28
    dd 0x7e306f39    ; 0587c: v_not_b32_e32 v24, v57
    dd 0xbf870002    ; 05880: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e380304    ; 05884: v_mov_b32_e32 v28, v4
    dd 0xbf881f9f    ; 05888: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00001806    ; 0588c: ds_store_b64 v6, v[24:25] offset:320
    dd 0x8c7e027e    ; 05894: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e080305    ; 05898: v_mov_b32_e32 v4, v5
    dd 0x8c7e017e    ; 0589c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360a06ff, 0x00400000    ; 058a0: v_and_b32_e32 v5, 0x400000, v3
    dd 0xbf8704a1    ; 058a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c9a0a80    ; 058ac: v_cmp_ne_u32_e32 vcc_lo, 0, v5
    dd 0xbe81206a    ; 058b0: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 058b4: s_xor_b32 s1, exec_lo, s1
    dd 0xbf88ff83    ; 058b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf450082, 0x00040081, 0x05000406    ; 058bc: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_add_nc_u32 v5, 1, v4
    dd 0xbf880f9f    ; 058c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003a06    ; 058cc: ds_store_b32 v6, v58 offset:4416
    dd 0xbe813001    ; 058d4: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50014    ; 058d8: s_cbranch_execz 20
    dd 0x360a04ff, 0x00400000    ; 058dc: v_and_b32_e32 v5, 0x400000, v2
    dd 0xbe82007e    ; 058e4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 058e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0a80    ; 058ec: v_cmpx_ne_u32_e32 0, v5
    dd 0xbfa5000c    ; 058f0: s_cbranch_execz 12
    dd 0xcf408081, 0x001c011a, 0x07000005    ; 058f4: v_dual_add_nc_u32 v5, 1, v28 :: v_dual_mov_b32 v7, v26
    dd 0xbf88ff83    ; 05900: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c6f3a    ; 05904: v_not_b32_e32 v6, v58
    dd 0xbf870002    ; 05908: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf448083, 0x001c0105, 0x1c000008    ; 0590c: v_dual_lshlrev_b32 v8, 3, v28 :: v_dual_mov_b32 v28, v5
    dd 0xbf880f9f    ; 05918: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000608    ; 0591c: ds_store_b64 v8, v[6:7] offset:320
    dd 0x8c7e027e    ; 05924: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e0a0304    ; 05928: v_mov_b32_e32 v5, v4
    dd 0x8c7e017e    ; 0592c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x360606ff, 0x00800000    ; 05930: v_and_b32_e32 v3, 0x800000, v3
    dd 0xbe81007e    ; 05938: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0593c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0680    ; 05940: v_cmpx_ne_u32_e32 0, v3
    dd 0x8d01017e    ; 05944: s_xor_b32 s1, exec_lo, s1
    dd 0x30040a82    ; 05948: v_lshlrev_b32_e32 v2, 2, v5
    dd 0xbf880f9f    ; 0594c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00003b02    ; 05950: ds_store_b32 v2, v59 offset:4416
    dd 0xbe813001    ; 05958: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa5000c    ; 0595c: s_cbranch_execz 12
    dd 0xbf88ff83    ; 05960: s_wait_alu depctr_vm_vsrc(0)
    dd 0x360404ff, 0x00800000    ; 05964: v_and_b32_e32 v2, 0x800000, v2
    dd 0xbe82007e    ; 0596c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05970: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d9a0480    ; 05974: v_cmpx_ne_u32_e32 0, v2
    dd 0x7e346f3b    ; 05978: v_not_b32_e32 v26, v59
    dd 0x30043883    ; 0597c: v_lshlrev_b32_e32 v2, 3, v28
    dd 0xbf880f9f    ; 05980: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00001a02    ; 05984: ds_store_b64 v2, v[26:27] offset:320
    dd 0x8c7e027e    ; 0598c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05990: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e017e    ; 05994: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05998: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0599c: s_barrier_signal -1
    dd 0x8b0dff00, 0x0000ffff    ; 059a0: s_and_b32 s13, s0, 0xffff
    dd 0xbf060b08    ; 059a8: s_cmp_eq_u32 s8, s11
    dd 0xbf94ffff    ; 059ac: s_barrier_wait 0xffff
    dd 0xbfa1001f    ; 059b0: s_cbranch_scc0 31
    dd 0xbe80007e    ; 059b4: s_mov_b32 s0, exec_lo
    dd 0x7d98000b    ; 059b8: v_cmpx_gt_u32_e32 s11, v0
    dd 0xbfa509a4    ; 059bc: s_cbranch_execz 2468
    dd 0xd6460001, 0x0405040d    ; 059c0: v_lshl_add_u32 v1, s13, 2, v1
    dd 0xbf88ff83    ; 059c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca220100, 0x03020083    ; 059cc: v_dual_mov_b32 v3, v0 :: v_dual_lshlrev_b32 v2, 3, v0
    dd 0xbe810080    ; 059d4: s_mov_b32 s1, 0
    dd 0xbf880f9f    ; 059d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80140, 0x04000002    ; 059dc: ds_load_b32 v4, v2 offset:320
    dd 0x4a0606ff, 0x00000100    ; 059e4: v_add_nc_u32_e32 v3, 0x100, v3
    dd 0xbf88ff83    ; 059ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0404ff, 0x00000800    ; 059f0: v_add_nc_u32_e32 v2, 0x800, v2
    dd 0xbf870002    ; 059f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7c96060b    ; 059fc: v_cmp_le_u32_e32 vcc_lo, s11, v3
    dd 0x8c01016a    ; 05a00: s_or_b32 s1, vcc_lo, s1
    dd 0xbfc60000    ; 05a04: s_wait_dscnt 0x0
    dd 0x7e086f04    ; 05a08: v_not_b32_e32 v4, v4
    dd 0xbf880f9f    ; 05a0c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000401    ; 05a10: ds_store_b32 v1, v4 offset:4416
    dd 0xbf88ff83    ; 05a18: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0202ff, 0x00000400    ; 05a1c: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0x917e017e    ; 05a24: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffeb    ; 05a28: s_cbranch_execnz 65515
    dd 0xbfa00988    ; 05a2c: s_branch 2440
    dd 0xbf08c008    ; 05a30: s_cmp_gt_u32 s8, 64
    dd 0xbfa203af    ; 05a34: s_cbranch_scc1 943
    dd 0x7c988a08    ; 05a38: v_cmp_gt_u32_e32 vcc_lo, s8, v69
    dd 0xbf0aa00c    ; 05a3c: s_cmp_lt_u32 s12, 32
    dd 0xbf88ff83    ; 05a40: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a80    ; 05a44: v_mov_b64_e32 v[2:3], 0
    dd 0x7e083a80    ; 05a48: v_mov_b64_e32 v[4:5], 0
    dd 0x980a80c1    ; 05a4c: s_cselect_b32 s10, -1, 0
    dd 0xbf870499    ; 05a50: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b016a0a    ; 05a54: s_and_b32 s1, s10, vcc_lo
    dd 0xbe802001    ; 05a58: s_and_saveexec_b32 s0, s1
    dd 0x30028a83    ; 05a5c: v_lshlrev_b32_e32 v1, 3, v69
    dd 0xbf880f9f    ; 05a60: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x04000001    ; 05a64: ds_load_b64 v[4:5], v1 offset:320
    dd 0x8c7e007e    ; 05a6c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf88ff83    ; 05a70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38028aa0    ; 05a74: v_or_b32_e32 v1, 32, v69
    dd 0x8b007e0a    ; 05a78: s_and_b32 s0, s10, exec_lo
    dd 0xbfa10008    ; 05a7c: s_cbranch_scc0 8
    dd 0x7e043a80    ; 05a80: v_mov_b64_e32 v[2:3], 0
    dd 0xbe80007e    ; 05a84: s_mov_b32 s0, exec_lo
    dd 0x7d980208    ; 05a88: v_cmpx_gt_u32_e32 s8, v1
    dd 0x30048a83    ; 05a8c: v_lshlrev_b32_e32 v2, 3, v69
    dd 0xbf880f9f    ; 05a90: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80240, 0x02000002    ; 05a94: ds_load_b64 v[2:3], v2 offset:576
    dd 0x8c7e007e    ; 05a9c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 05aa0: s_wait_dscnt 0x0
    dd 0xbf881f9f    ; 05aa4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600044b    ; 05aa8: ds_bpermute_b32 v6, v75, v4
    dd 0xdacc0000, 0x0700054b    ; 05ab0: ds_bpermute_b32 v7, v75, v5
    dd 0xdacc0000, 0x0800024b    ; 05ab8: ds_bpermute_b32 v8, v75, v2
    dd 0xdacc0000, 0x0900034b    ; 05ac0: ds_bpermute_b32 v9, v75, v3
    dd 0xbfc60002    ; 05ac8: s_wait_dscnt 0x2
    dd 0xd4590000, 0x02020d04    ; 05acc: v_cmp_lt_u64_e64 s0, v[4:5], v[6:7]
    dd 0xd45c0002, 0x02020d04    ; 05ad4: v_cmp_gt_u64_e64 s2, v[4:5], v[6:7]
    dd 0xbfc60000    ; 05adc: s_wait_dscnt 0x0
    dd 0xd4590003, 0x02021102    ; 05ae0: v_cmp_lt_u64_e64 s3, v[2:3], v[8:9]
    dd 0x36160082    ; 05ae8: v_and_b32_e32 v11, 2, v0
    dd 0x36140081    ; 05aec: v_and_b32_e32 v10, 1, v0
    dd 0xd45c0004, 0x02021102    ; 05af0: v_cmp_gt_u64_e64 s4, v[2:3], v[8:9]
    dd 0xbf88ff8f    ; 05af8: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf249106, 0x00040106, 0x0402040c    ; 05afc: v_dual_cndmask_b32 v12, v6, v4, s0 :: v_dual_cndmask_b32 v4, v6, v4, s2
    dd 0xd5010006, 0x000e0508    ; 05b08: v_cndmask_b32_e64 v6, v8, v2, s3
    dd 0x7c9a1680    ; 05b10: v_cmp_ne_u32_e32 vcc_lo, 0, v11
    dd 0xd501000d, 0x00020b07    ; 05b14: v_cndmask_b32_e64 v13, v7, v5, s0
    dd 0xd44a0001, 0x02021480    ; 05b1c: v_cmp_eq_u32_e64 s1, 0, v10
    dd 0xbf88ff8b    ; 05b24: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x02050108, 0x07040205    ; 05b28: v_dual_cndmask_b32 v5, v7, v5, s2 :: v_dual_cndmask_b32 v7, v8, v2, s4
    dd 0xcf249109, 0x03030109, 0x09040308    ; 05b34: v_dual_cndmask_b32 v8, v9, v3, s3 :: v_dual_cndmask_b32 v9, v9, v3, s4
    dd 0x8d00016a    ; 05b40: s_xor_b32 s0, vcc_lo, s1
    dd 0xd44a0003, 0x02021680    ; 05b44: v_cmp_eq_u32_e64 s3, 0, v11
    dd 0xbf88ff83    ; 05b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249105, 0x000d0104, 0x02000c03    ; 05b50: v_dual_cndmask_b32 v3, v5, v13, s0 :: v_dual_cndmask_b32 v2, v4, v12, s0
    dd 0xcf249109, 0x00080107, 0x04000605    ; 05b5c: v_dual_cndmask_b32 v5, v9, v8, s0 :: v_dual_cndmask_b32 v4, v7, v6, s0
    dd 0xbf880f9f    ; 05b68: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 05b6c: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 05b74: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 05b7c: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 05b84: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 05b8c: s_wait_dscnt 0x2
    dd 0xd4590002, 0x02020d02    ; 05b90: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0x36180084    ; 05b98: v_and_b32_e32 v12, 4, v0
    dd 0xd45c0004, 0x02020d02    ; 05b9c: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05ba4: s_wait_dscnt 0x0
    dd 0xd4590005, 0x02021104    ; 05ba8: v_cmp_lt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xd45c0006, 0x02021104    ; 05bb0: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd501000b, 0x000a0506    ; 05bb8: v_cndmask_b32_e64 v11, v6, v2, s2
    dd 0xd44d0000, 0x02021880    ; 05bc0: v_cmp_ne_u32_e64 s0, 0, v12
    dd 0xbf88ff8b    ; 05bc8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870004    ; 05bcc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249106, 0x04020108, 0x06050402    ; 05bd0: v_dual_cndmask_b32 v2, v6, v2, s4 :: v_dual_cndmask_b32 v6, v8, v4, s5
    dd 0xcf249107, 0x02030107, 0x0304030d    ; 05bdc: v_dual_cndmask_b32 v13, v7, v3, s2 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0x8d020300    ; 05be8: s_xor_b32 s2, s0, s3
    dd 0xbf88ff83    ; 05bec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x06040109, 0x07050504    ; 05bf0: v_dual_cndmask_b32 v4, v8, v4, s6 :: v_dual_cndmask_b32 v7, v9, v5, s5
    dd 0xcf249109, 0x06050102, 0x02020b05    ; 05bfc: v_dual_cndmask_b32 v5, v9, v5, s6 :: v_dual_cndmask_b32 v2, v2, v11, s2
    dd 0xbf870001    ; 05c08: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249103, 0x020d0105, 0x05020703    ; 05c0c: v_dual_cndmask_b32 v3, v3, v13, s2 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xbf880f9f    ; 05c18: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 05c1c: ds_bpermute_b32 v7, v75, v3
    dd 0xd5010004, 0x000a0d04    ; 05c24: v_cndmask_b32_e64 v4, v4, v6, s2
    dd 0xbf880f9f    ; 05c2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 05c30: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 05c38: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60001    ; 05c40: s_wait_dscnt 0x1
    dd 0xd4590002, 0x02020d02    ; 05c44: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 05c4c: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbf870002    ; 05c54: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd501000d, 0x000a0707    ; 05c58: v_cndmask_b32_e64 v13, v7, v3, s2
    dd 0xdacc0000, 0x0800044b    ; 05c60: ds_bpermute_b32 v8, v75, v4
    dd 0xbf88ff8b    ; 05c68: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249106, 0x02020106, 0x0204020b    ; 05c6c: v_dual_cndmask_b32 v11, v6, v2, s2 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0x8d020100    ; 05c78: s_xor_b32 s2, s0, s1
    dd 0xd5010003, 0x00120707    ; 05c7c: v_cndmask_b32_e64 v3, v7, v3, s4
    dd 0xd44a0004, 0x02021880    ; 05c84: v_cmp_eq_u32_e64 s4, 0, v12
    dd 0xbf8700d3    ; 05c8c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf252102, 0x020b0088, 0x0b400002    ; 05c90: v_dual_cndmask_b32 v2, v2, v11, s2 :: v_dual_bitop2_b32 v11, 8, v0 bitop3:0x40
    dd 0xbfc60000    ; 05c9c: s_wait_dscnt 0x0
    dd 0xd4590005, 0x02021104    ; 05ca0: v_cmp_lt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xd45c0006, 0x02021104    ; 05ca8: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xbf88ff83    ; 05cb0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x05040108, 0x04060406    ; 05cb4: v_dual_cndmask_b32 v6, v8, v4, s5 :: v_dual_cndmask_b32 v4, v8, v4, s6
    dd 0xcf249109, 0x05050109, 0x05060507    ; 05cc0: v_dual_cndmask_b32 v7, v9, v5, s5 :: v_dual_cndmask_b32 v5, v9, v5, s6
    dd 0xbf870002    ; 05ccc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249103, 0x020d0104, 0x04020603    ; 05cd0: v_dual_cndmask_b32 v3, v3, v13, s2 :: v_dual_cndmask_b32 v4, v4, v6, s2
    dd 0xbf880f9f    ; 05cdc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000249    ; 05ce0: ds_bpermute_b32 v6, v73, v2
    dd 0xd5010005, 0x000a0f05    ; 05ce8: v_cndmask_b32_e64 v5, v5, v7, s2
    dd 0xbf880f9f    ; 05cf0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 05cf4: ds_bpermute_b32 v7, v73, v3
    dd 0xd44d0002, 0x02021680    ; 05cfc: v_cmp_ne_u32_e64 s2, 0, v11
    dd 0xdacc0000, 0x08000449    ; 05d04: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 05d0c: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 05d14: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 05d18: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 05d20: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05d28: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 05d2c: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 05d34: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 05d3c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870003    ; 05d40: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 05d44: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xbf88ff8b    ; 05d50: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x05030107, 0x0306030c    ; 05d54: v_dual_cndmask_b32 v12, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 05d60: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080406    ; 05d64: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 05d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 05d74: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050402    ; 05d80: s_xor_b32 s5, s2, s4
    dd 0xbf870119    ; 05d84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249103, 0x050c0102, 0x02050b03    ; 05d88: v_dual_cndmask_b32 v3, v3, v12, s5 :: v_dual_cndmask_b32 v2, v2, v11, s5
    dd 0xcf249105, 0x05070104, 0x04050605    ; 05d94: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xbf880f9f    ; 05da0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 05da4: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 05dac: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 05db4: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 05dbc: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 05dc4: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 05dc8: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 05dd0: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05dd8: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 05ddc: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 05de4: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 05dec: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 05df0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 05df4: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249108, 0x07040107, 0x0c050306    ; 05e00: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v12, v7, v3, s5
    dd 0xbf88ff83    ; 05e0c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 05e10: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 05e14: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249109, 0x07050109, 0x05080507    ; 05e20: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050302    ; 05e2c: s_xor_b32 s5, s2, s3
    dd 0xbf870482    ; 05e30: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050c0102, 0x02050b03    ; 05e34: v_dual_cndmask_b32 v3, v3, v12, s5 :: v_dual_cndmask_b32 v2, v2, v11, s5
    dd 0xbf870002    ; 05e40: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 05e44: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xbf880f9f    ; 05e50: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 05e54: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 05e5c: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 05e64: ds_bpermute_b32 v9, v75, v5
    dd 0xdacc0000, 0x0800044b    ; 05e6c: ds_bpermute_b32 v8, v75, v4
    dd 0xbfc60002    ; 05e74: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 05e78: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 05e80: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05e88: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 05e8c: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 05e94: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 05e9c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 05ea0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020b    ; 05ea4: v_dual_cndmask_b32 v11, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249108, 0x07040107, 0x0c050306    ; 05eb0: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v12, v7, v3, s5
    dd 0xbf88ff83    ; 05ebc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 05ec0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 05ec4: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249109, 0x07050109, 0x05080507    ; 05ed0: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050102    ; 05edc: s_xor_b32 s5, s2, s1
    dd 0xbf870482    ; 05ee0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050c0102, 0x02050b03    ; 05ee4: v_dual_cndmask_b32 v3, v3, v12, s5 :: v_dual_cndmask_b32 v2, v2, v11, s5
    dd 0xbf870002    ; 05ef0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 05ef4: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xd4490005, 0x02028a8f    ; 05f00: v_cmp_lt_u32_e64 s5, 15, v69
    dd 0xbf880f9f    ; 05f08: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 05f0c: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 05f14: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 05f1c: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 05f24: ds_bpermute_b32 v8, v72, v4
    dd 0x8d040405    ; 05f2c: s_xor_b32 s4, s5, s4
    dd 0x8d030305    ; 05f30: s_xor_b32 s3, s5, s3
    dd 0xbfc60002    ; 05f34: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 05f38: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 05f40: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05f48: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 05f4c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 05f54: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 05f5c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 05f60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020b    ; 05f64: v_dual_cndmask_b32 v11, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0c060306    ; 05f70: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v12, v7, v3, s6
    dd 0xbf88ff83    ; 05f7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 05f80: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 05f84: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 05f90: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d060502    ; 05f9c: s_xor_b32 s6, s2, s5
    dd 0xbf870482    ; 05fa0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf24910c, 0x0603010b, 0x02060203    ; 05fa4: v_dual_cndmask_b32 v3, v12, v3, s6 :: v_dual_cndmask_b32 v2, v11, v2, s6
    dd 0xbf870002    ; 05fb0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x06050106, 0x04060405    ; 05fb4: v_dual_cndmask_b32 v5, v7, v5, s6 :: v_dual_cndmask_b32 v4, v6, v4, s6
    dd 0xbf880f9f    ; 05fc0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 05fc4: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 05fcc: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 05fd4: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 05fdc: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 05fe4: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 05fe8: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 05ff0: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 05ff8: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 05ffc: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06004: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0600c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06010: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020b    ; 06014: v_dual_cndmask_b32 v11, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0c060306    ; 06020: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v12, v7, v3, s6
    dd 0xbf88ff83    ; 0602c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 06030: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06034: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06040: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0xcf249102, 0x040b0103, 0x03040c02    ; 0604c: v_dual_cndmask_b32 v2, v2, v11, s4 :: v_dual_cndmask_b32 v3, v3, v12, s4
    dd 0xbf870002    ; 06058: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x04060105, 0x05040704    ; 0605c: v_dual_cndmask_b32 v4, v4, v6, s4 :: v_dual_cndmask_b32 v5, v5, v7, s4
    dd 0xbf880f9f    ; 06068: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024a    ; 0606c: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0700034a    ; 06074: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 0607c: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 06084: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 0608c: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 06090: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 06098: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 060a0: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 060a4: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 060ac: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 060b4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 060b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0206020b    ; 060bc: v_dual_cndmask_b32 v11, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x04030108, 0x0607040c    ; 060c8: v_dual_cndmask_b32 v12, v7, v3, s4 :: v_dual_cndmask_b32 v6, v8, v4, s7
    dd 0xbf88ff87    ; 060d4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870133    ; 060d8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 060dc: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 060e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 060ec: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249102, 0x030b0103, 0x03030c02    ; 060f8: v_dual_cndmask_b32 v2, v2, v11, s3 :: v_dual_cndmask_b32 v3, v3, v12, s3
    dd 0xbf870002    ; 06104: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x03060105, 0x05030704    ; 06108: v_dual_cndmask_b32 v4, v4, v6, s3 :: v_dual_cndmask_b32 v5, v5, v7, s3
    dd 0xbf880f9f    ; 06114: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 06118: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 06120: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800044b    ; 06128: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 06130: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 06138: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 0613c: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 06144: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0614c: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 06150: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 06158: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 06160: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 06164: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020b    ; 06168: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030108, 0x0606040c    ; 06174: v_dual_cndmask_b32 v12, v7, v3, s3 :: v_dual_cndmask_b32 v6, v8, v4, s6
    dd 0xbf88ff87    ; 06180: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 06184: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x04030108, 0x04070403    ; 06188: v_dual_cndmask_b32 v3, v7, v3, s4 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 06194: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070507    ; 06198: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d030105    ; 061a4: s_xor_b32 s3, s5, s1
    dd 0xbf870482    ; 061a8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030c0102, 0x02030b03    ; 061ac: v_dual_cndmask_b32 v3, v3, v12, s3 :: v_dual_cndmask_b32 v2, v2, v11, s3
    dd 0xbf870002    ; 061b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 061bc: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf880f9f    ; 061c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000347    ; 061cc: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x06000247    ; 061d4: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x09000547    ; 061dc: ds_bpermute_b32 v9, v71, v5
    dd 0xdacc0000, 0x08000447    ; 061e4: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60002    ; 061ec: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 061f0: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 061f8: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06200: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 06204: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 0620c: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06214: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 06218: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020b    ; 0621c: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 06228: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff83    ; 06234: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 06238: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070508    ; 06244: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xbf870113    ; 06250: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x0503010b, 0x02050203    ; 06254: v_dual_cndmask_b32 v3, v6, v3, s5 :: v_dual_cndmask_b32 v2, v11, v2, s5
    dd 0xcf249107, 0x05040108, 0x05050504    ; 06260: v_dual_cndmask_b32 v4, v7, v4, s5 :: v_dual_cndmask_b32 v5, v8, v5, s5
    dd 0xbf880f9f    ; 0626c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 06270: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 06278: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x08000448    ; 06280: ds_bpermute_b32 v8, v72, v4
    dd 0xdacc0000, 0x09000548    ; 06288: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60002    ; 06290: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06294: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 0629c: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 062a4: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 062a8: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 062b0: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 062b8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 062bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020b    ; 062c0: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 062cc: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff87    ; 062d8: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 062dc: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 062e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070508    ; 062ec: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xcf249106, 0x0203010b, 0x02020203    ; 062f8: v_dual_cndmask_b32 v3, v6, v3, s2 :: v_dual_cndmask_b32 v2, v11, v2, s2
    dd 0xbf870002    ; 06304: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x02040108, 0x05020504    ; 06308: v_dual_cndmask_b32 v4, v7, v4, s2 :: v_dual_cndmask_b32 v5, v8, v5, s2
    dd 0xbf880f9f    ; 06314: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 06318: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 06320: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x08000449    ; 06328: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 06330: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 06338: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 0633c: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 06344: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0634c: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 06350: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 06358: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06360: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 06364: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020b    ; 06368: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 06374: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff87    ; 06380: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 06384: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 06390: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070508    ; 06394: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xcf249106, 0x0003010b, 0x02000203    ; 063a0: v_dual_cndmask_b32 v3, v6, v3, s0 :: v_dual_cndmask_b32 v2, v11, v2, s0
    dd 0xbf870002    ; 063ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x00040108, 0x05000504    ; 063b0: v_dual_cndmask_b32 v4, v7, v4, s0 :: v_dual_cndmask_b32 v5, v8, v5, s0
    dd 0xbf880f9f    ; 063bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 063c0: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 063c8: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0800044a    ; 063d0: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 063d8: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 063e0: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 063e4: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 063ec: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 063f4: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 063f8: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 06400: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06408: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 0640c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0204020b    ; 06410: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xcf249107, 0x03030107, 0x03040306    ; 0641c: v_dual_cndmask_b32 v6, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff87    ; 06428: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070407    ; 0642c: v_dual_cndmask_b32 v7, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 06438: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070508    ; 0643c: v_dual_cndmask_b32 v8, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xca520706, 0x0302050b    ; 06448: v_dual_cndmask_b32 v3, v6, v3 :: v_dual_cndmask_b32 v2, v11, v2
    dd 0xbf870002    ; 06450: s_delay_alu instid0(VALU_DEP_2)
    dd 0xca520907, 0x04040b08    ; 06454: v_dual_cndmask_b32 v4, v7, v4 :: v_dual_cndmask_b32 v5, v8, v5
    dd 0xbf880f9f    ; 0645c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06460: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 06468: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0800044b    ; 06470: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 06478: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 06480: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06484: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0004, 0x02020d02    ; 0648c: v_cmp_gt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06494: s_wait_dscnt 0x0
    dd 0xd45c0006, 0x02021104    ; 06498: v_cmp_gt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd4590007, 0x02021104    ; 064a0: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 064a8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870123    ; 064ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x03020106, 0x0204020b    ; 064b0: v_dual_cndmask_b32 v11, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s4
    dd 0xbf88ff87    ; 064bc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x06040108, 0x04070406    ; 064c0: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249107, 0x03030107, 0x03040308    ; 064cc: v_dual_cndmask_b32 v8, v7, v3, s3 :: v_dual_cndmask_b32 v3, v7, v3, s4
    dd 0xbf88ff83    ; 064d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070507    ; 064dc: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xbf870113    ; 064e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x010b0104, 0x04010602    ; 064ec: v_dual_cndmask_b32 v2, v2, v11, s1 :: v_dual_cndmask_b32 v4, v4, v6, s1
    dd 0xcf249103, 0x01080105, 0x05010703    ; 064f8: v_dual_cndmask_b32 v3, v3, v8, s1 :: v_dual_cndmask_b32 v5, v5, v7, s1
    dd 0xbf870121    ; 06504: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd45c0001, 0x02020902    ; 06508: v_cmp_gt_u64_e64 s1, v[2:3], v[4:5]
    dd 0xd4590003, 0x02020902    ; 06510: v_cmp_lt_u64_e64 s3, v[2:3], v[4:5]
    dd 0xcf249105, 0x01030104, 0x06010207    ; 06518: v_dual_cndmask_b32 v7, v5, v3, s1 :: v_dual_cndmask_b32 v6, v4, v2, s1
    dd 0xbf870002    ; 06524: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03030104, 0x02030203    ; 06528: v_dual_cndmask_b32 v3, v5, v3, s3 :: v_dual_cndmask_b32 v2, v4, v2, s3
    dd 0xbf880f9f    ; 06534: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000747    ; 06538: ds_bpermute_b32 v5, v71, v7
    dd 0xdacc0000, 0x04000647    ; 06540: ds_bpermute_b32 v4, v71, v6
    dd 0xdacc0000, 0x09000347    ; 06548: ds_bpermute_b32 v9, v71, v3
    dd 0xdacc0000, 0x08000247    ; 06550: ds_bpermute_b32 v8, v71, v2
    dd 0xbfc60002    ; 06558: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020906    ; 0655c: v_cmp_lt_u64_e64 s1, v[6:7], v[4:5]
    dd 0xd45c0003, 0x02020906    ; 06564: v_cmp_gt_u64_e64 s3, v[6:7], v[4:5]
    dd 0xbfc60000    ; 0656c: s_wait_dscnt 0x0
    dd 0xd4590004, 0x02021102    ; 06570: v_cmp_lt_u64_e64 s4, v[2:3], v[8:9]
    dd 0xd45c0006, 0x02021102    ; 06578: v_cmp_gt_u64_e64 s6, v[2:3], v[8:9]
    dd 0xbf8701a3    ; 06580: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf249104, 0x01060104, 0x0403060b    ; 06584: v_dual_cndmask_b32 v11, v4, v6, s1 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf88ff8b    ; 06590: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249108, 0x04020105, 0x0c010706    ; 06594: v_dual_cndmask_b32 v6, v8, v2, s4 :: v_dual_cndmask_b32 v12, v5, v7, s1
    dd 0xbf870133    ; 065a0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf249105, 0x03070108, 0x07060205    ; 065a4: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v7, v8, v2, s6
    dd 0xcf249109, 0x04030109, 0x09060308    ; 065b0: v_dual_cndmask_b32 v8, v9, v3, s4 :: v_dual_cndmask_b32 v9, v9, v3, s6
    dd 0xbf88ff83    ; 065bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249104, 0x050b0105, 0x03050c02    ; 065c0: v_dual_cndmask_b32 v2, v4, v11, s5 :: v_dual_cndmask_b32 v3, v5, v12, s5
    dd 0xbf870002    ; 065cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x05060109, 0x05050804    ; 065d0: v_dual_cndmask_b32 v4, v7, v6, s5 :: v_dual_cndmask_b32 v5, v9, v8, s5
    dd 0xbf880f9f    ; 065dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000248    ; 065e0: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x07000348    ; 065e8: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x08000448    ; 065f0: ds_bpermute_b32 v8, v72, v4
    dd 0xdacc0000, 0x09000548    ; 065f8: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60002    ; 06600: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020d02    ; 06604: v_cmp_lt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xd45c0003, 0x02020d02    ; 0660c: v_cmp_gt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06614: s_wait_dscnt 0x0
    dd 0xd4590004, 0x02021104    ; 06618: v_cmp_lt_u64_e64 s4, v[4:5], v[8:9]
    dd 0xd45c0005, 0x02021104    ; 06620: v_cmp_gt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 06628: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 0662c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x01020106, 0x0203020b    ; 06630: v_dual_cndmask_b32 v11, v6, v2, s1 :: v_dual_cndmask_b32 v2, v6, v2, s3
    dd 0xcf249107, 0x01030108, 0x0604040c    ; 0663c: v_dual_cndmask_b32 v12, v7, v3, s1 :: v_dual_cndmask_b32 v6, v8, v4, s4
    dd 0xbf88ff87    ; 06648: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870193    ; 0664c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249107, 0x03030108, 0x04050403    ; 06650: v_dual_cndmask_b32 v3, v7, v3, s3 :: v_dual_cndmask_b32 v4, v8, v4, s5
    dd 0xcf249102, 0x020b0109, 0x07040502    ; 0665c: v_dual_cndmask_b32 v2, v2, v11, s2 :: v_dual_cndmask_b32 v7, v9, v5, s4
    dd 0xbf88ff83    ; 06668: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870192    ; 0666c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249109, 0x05050103, 0x03020c05    ; 06670: v_dual_cndmask_b32 v5, v9, v5, s5 :: v_dual_cndmask_b32 v3, v3, v12, s2
    dd 0xd5010004, 0x000a0d04    ; 0667c: v_cndmask_b32_e64 v4, v4, v6, s2
    dd 0xbf880f9f    ; 06684: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000249    ; 06688: ds_bpermute_b32 v6, v73, v2
    dd 0xd5010005, 0x000a0f05    ; 06690: v_cndmask_b32_e64 v5, v5, v7, s2
    dd 0xbf880f9f    ; 06698: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 0669c: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x08000449    ; 066a4: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 066ac: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 066b4: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020d02    ; 066b8: v_cmp_lt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xd45c0002, 0x02020d02    ; 066c0: v_cmp_gt_u64_e64 s2, v[2:3], v[6:7]
    dd 0xbfc60000    ; 066c8: s_wait_dscnt 0x0
    dd 0xd4590003, 0x02021104    ; 066cc: v_cmp_lt_u64_e64 s3, v[4:5], v[8:9]
    dd 0xd45c0004, 0x02021104    ; 066d4: v_cmp_gt_u64_e64 s4, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 066dc: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870003    ; 066e0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249106, 0x01020106, 0x0202020b    ; 066e4: v_dual_cndmask_b32 v11, v6, v2, s1 :: v_dual_cndmask_b32 v2, v6, v2, s2
    dd 0xbf88ff8b    ; 066f0: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249107, 0x01030107, 0x0302030c    ; 066f4: v_dual_cndmask_b32 v12, v7, v3, s1 :: v_dual_cndmask_b32 v3, v7, v3, s2
    dd 0xbf88ff87    ; 06700: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x03040108, 0x04040406    ; 06704: v_dual_cndmask_b32 v6, v8, v4, s3 :: v_dual_cndmask_b32 v4, v8, v4, s4
    dd 0xcf249102, 0x000b0109, 0x07030502    ; 06710: v_dual_cndmask_b32 v2, v2, v11, s0 :: v_dual_cndmask_b32 v7, v9, v5, s3
    dd 0xbf88ff83    ; 0671c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x04050103, 0x03000c05    ; 06720: v_dual_cndmask_b32 v5, v9, v5, s4 :: v_dual_cndmask_b32 v3, v3, v12, s0
    dd 0xbf870003    ; 0672c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x00020d04    ; 06730: v_cndmask_b32_e64 v4, v4, v6, s0
    dd 0xbf880f9f    ; 06738: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024a    ; 0673c: ds_bpermute_b32 v6, v74, v2
    dd 0xd5010005, 0x00020f05    ; 06744: v_cndmask_b32_e64 v5, v5, v7, s0
    dd 0xbf880f9f    ; 0674c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 06750: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 06758: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 06760: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 06768: s_wait_dscnt 0x2
    dd 0xd4590000, 0x02020d02    ; 0676c: v_cmp_lt_u64_e64 s0, v[2:3], v[6:7]
    dd 0xd45c0001, 0x02020d02    ; 06774: v_cmp_gt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xbfc60000    ; 0677c: s_wait_dscnt 0x0
    dd 0xd4590002, 0x02021104    ; 06780: v_cmp_lt_u64_e64 s2, v[4:5], v[8:9]
    dd 0xd45c0003, 0x02021104    ; 06788: v_cmp_gt_u64_e64 s3, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 06790: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870123    ; 06794: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x00020106, 0x0201020b    ; 06798: v_dual_cndmask_b32 v11, v6, v2, s0 :: v_dual_cndmask_b32 v2, v6, v2, s1
    dd 0xbf88ff87    ; 067a4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x02040108, 0x0403040c    ; 067a8: v_dual_cndmask_b32 v12, v8, v4, s2 :: v_dual_cndmask_b32 v4, v8, v4, s3
    dd 0xcf249107, 0x00030107, 0x03010308    ; 067b4: v_dual_cndmask_b32 v8, v7, v3, s0 :: v_dual_cndmask_b32 v3, v7, v3, s1
    dd 0xbf88ff83    ; 067c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x02050109, 0x0503050d    ; 067c4: v_dual_cndmask_b32 v13, v9, v5, s2 :: v_dual_cndmask_b32 v5, v9, v5, s3
    dd 0xbf870193    ; 067d0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249102, 0x6a0b0104, 0x026a0c06    ; 067d4: v_dual_cndmask_b32 v6, v2, v11, vcc_lo :: v_dual_cndmask_b32 v2, v4, v12, vcc_lo
    dd 0x020e1103    ; 067e0: v_cndmask_b32_e32 v7, v3, v8, vcc_lo
    dd 0x8b007e0a    ; 067e4: s_and_b32 s0, s10, exec_lo
    dd 0xbf870003    ; 067e8: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02061b05    ; 067ec: v_cndmask_b32_e32 v3, v5, v13, vcc_lo
    dd 0xbf880f9f    ; 067f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800064b    ; 067f4: ds_bpermute_b32 v8, v75, v6
    dd 0xdacc0000, 0x0400024b    ; 067fc: ds_bpermute_b32 v4, v75, v2
    dd 0xdacc0000, 0x0900074b    ; 06804: ds_bpermute_b32 v9, v75, v7
    dd 0xdacc0000, 0x0500034b    ; 0680c: ds_bpermute_b32 v5, v75, v3
    dd 0xbfa1060f    ; 06814: s_cbranch_scc0 1551
    dd 0xbe81007e    ; 06818: s_mov_b32 s1, exec_lo
    dd 0x7c941481    ; 0681c: v_cmp_eq_u32_e32 vcc_lo, 1, v10
    dd 0x7d988a0b    ; 06820: v_cmpx_gt_u32_e32 s11, v69
    dd 0xbfa50013    ; 06824: s_cbranch_execz 19
    dd 0xbfc60001    ; 06828: s_wait_dscnt 0x1
    dd 0xd4590000, 0x02021106    ; 0682c: v_cmp_lt_u64_e64 s0, v[6:7], v[8:9]
    dd 0xbf870141    ; 06834: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd501000a, 0x00020d08    ; 06838: v_cndmask_b32_e64 v10, v8, v6, s0
    dd 0xd45c0000, 0x02021106    ; 06840: v_cmp_gt_u64_e64 s0, v[6:7], v[8:9]
    dd 0xbf88ff87    ; 06848: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6460007, 0x0519040d    ; 0684c: v_lshl_add_u32 v7, s13, 2, v70
    dd 0xd5010006, 0x00020d08    ; 06854: v_cndmask_b32_e64 v6, v8, v6, s0
    dd 0xbf870091    ; 0685c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x020c1506    ; 06860: v_cndmask_b32_e32 v6, v6, v10, vcc_lo
    dd 0x7e0c6f06    ; 06864: v_not_b32_e32 v6, v6
    dd 0xbf880f9f    ; 06868: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000607    ; 0686c: ds_store_b32 v7, v6 offset:4416
    dd 0x8c7e017e    ; 06874: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 06878: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 0687c: s_mov_b32 s1, exec_lo
    dd 0x7d98020b    ; 06880: v_cmpx_gt_u32_e32 s11, v1
    dd 0xbfa50013    ; 06884: s_cbranch_execz 19
    dd 0xbfc60000    ; 06888: s_wait_dscnt 0x0
    dd 0xd4590000, 0x02020902    ; 0688c: v_cmp_lt_u64_e64 s0, v[2:3], v[4:5]
    dd 0xbf8700b1    ; 06894: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x00020504    ; 06898: v_cndmask_b32_e64 v1, v4, v2, s0
    dd 0xd45c0000, 0x02020902    ; 068a0: v_cmp_gt_u64_e64 s0, v[2:3], v[4:5]
    dd 0xbf88ff8b    ; 068a8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xd5010002, 0x00020504    ; 068ac: v_cndmask_b32_e64 v2, v4, v2, s0
    dd 0xbf870121    ; 068b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 068b8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xd6460002, 0x0519040d    ; 068bc: v_lshl_add_u32 v2, s13, 2, v70
    dd 0x7e026f01    ; 068c4: v_not_b32_e32 v1, v1
    dd 0xbf880f9f    ; 068c8: s_wait_alu depctr_va_vdst(0)
    dd 0xd83411c0, 0x00000102    ; 068cc: ds_store_b32 v2, v1 offset:4544
    dd 0x8c7e017e    ; 068d4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa005de    ; 068d8: s_branch 1502
    dd 0xbf88ff83    ; 068dc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x03020080    ; 068e0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v2, 0
    dd 0x8b007e12    ; 068e8: s_and_b32 s0, s18, exec_lo
    dd 0xbfa2f738    ; 068ec: s_cbranch_scc1 63288
    dd 0xbfa0f765    ; 068f0: s_branch 63333
    dd 0xbf08ff08, 0x00000100    ; 068f4: s_cmp_gt_u32 s8, 0x100
    dd 0xb0000200    ; 068fc: s_movk_i32 s0, 0x200
    dd 0xbf88ff83    ; 06900: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30140083    ; 06904: v_lshlrev_b32_e32 v10, 3, v0
    dd 0x9800ff00, 0x00000100    ; 06908: s_cselect_b32 s0, s0, 0x100
    dd 0xbf08ff08, 0x00000080    ; 06910: s_cmp_gt_u32 s8, 0x80
    dd 0x980cff00, 0x00000080    ; 06918: s_cselect_b32 s12, s0, 0x80
    dd 0xbe80007e    ; 06920: s_mov_b32 s0, exec_lo
    dd 0x7d98000c    ; 06924: v_cmpx_gt_u32_e32 s12, v0
    dd 0xbfa50018    ; 06928: s_cbranch_execz 24
    dd 0x7e043a80    ; 0692c: v_mov_b64_e32 v[2:3], 0
    dd 0xca220100, 0x05040083    ; 06930: v_dual_mov_b32 v5, v0 :: v_dual_lshlrev_b32 v4, 3, v0
    dd 0xbe810080    ; 06938: s_mov_b32 s1, 0
    dd 0xbfa0000b    ; 0693c: s_branch 11
    dd 0x8c7e027e    ; 06940: s_or_b32 exec_lo, exec_lo, s2
    dd 0x4a0a0aff, 0x00000100    ; 06944: v_add_nc_u32_e32 v5, 0x100, v5
    dd 0xbf88ff83    ; 0694c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0808ff, 0x00000800    ; 06950: v_add_nc_u32_e32 v4, 0x800, v4
    dd 0xbf8704a2    ; 06958: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c960a0c    ; 0695c: v_cmp_le_u32_e32 vcc_lo, s12, v5
    dd 0x8c01016a    ; 06960: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 06964: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa50008    ; 06968: s_cbranch_execz 8
    dd 0xbe82007e    ; 0696c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 06970: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d960a08    ; 06974: v_cmpx_le_u32_e32 s8, v5
    dd 0xbfa5fff1    ; 06978: s_cbranch_execz 65521
    dd 0xbf881f9f    ; 0697c: s_wait_alu depctr_va_vdst(1)
    dd 0xd9340140, 0x00000204    ; 06980: ds_store_b64 v4, v[2:3] offset:320
    dd 0xbfa0ffed    ; 06988: s_branch 65517
    dd 0x8c7e007e    ; 0698c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 06990: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06994: s_barrier_signal -1
    dd 0x7e000500    ; 06998: v_readfirstlane_b32 s0, v0
    dd 0x8501860c    ; 0699c: s_lshr_b32 s1, s12, 6
    dd 0x30168a83    ; 069a0: v_lshlrev_b32_e32 v11, 3, v69
    dd 0x85008500    ; 069a4: s_lshr_b32 s0, s0, 5
    dd 0xbf870009    ; 069a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a0100    ; 069ac: s_cmp_lt_u32 s0, s1
    dd 0x980e80c1    ; 069b0: s_cselect_b32 s14, -1, 0
    dd 0x840f8600    ; 069b4: s_lshl_b32 s15, s0, 6
    dd 0xbf090100    ; 069b8: s_cmp_ge_u32 s0, s1
    dd 0xbf94ffff    ; 069bc: s_barrier_wait 0xffff
    dd 0xbfa20006    ; 069c0: s_cbranch_scc1 6
    dd 0xd6460002, 0x042d060f    ; 069c4: v_lshl_add_u32 v2, s15, 3, v11
    dd 0xbf880f9f    ; 069cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9dc4828, 0x02000002    ; 069d0: ds_load_2addr_b64 v[2:5], v2 offset0:40 offset1:72
    dd 0xbfa00002    ; 069d8: s_branch 2
    dd 0x7e043a80    ; 069dc: v_mov_b64_e32 v[2:3], 0
    dd 0x7e083a80    ; 069e0: v_mov_b64_e32 v[4:5], 0
    dd 0xbfc60000    ; 069e4: s_wait_dscnt 0x0
    dd 0xbf881f9f    ; 069e8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600024b    ; 069ec: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 069f4: ds_bpermute_b32 v7, v75, v3
    dd 0xbf880f9f    ; 069fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800044b    ; 06a00: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 06a08: ds_bpermute_b32 v9, v75, v5
    dd 0xbf0d8000    ; 06a10: s_bitcmp1_b32 s0, 0
    dd 0x986a80c1    ; 06a14: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60002    ; 06a18: s_wait_dscnt 0x2
    dd 0xd4590001, 0x02020d02    ; 06a1c: v_cmp_lt_u64_e64 s1, v[2:3], v[6:7]
    dd 0xd45c0002, 0x02020d02    ; 06a24: v_cmp_gt_u64_e64 s2, v[2:3], v[6:7]
    dd 0x36180082    ; 06a2c: v_and_b32_e32 v12, 2, v0
    dd 0x361a0081    ; 06a30: v_and_b32_e32 v13, 1, v0
    dd 0xbfc60000    ; 06a34: s_wait_dscnt 0x0
    dd 0xd4590003, 0x02021104    ; 06a38: v_cmp_lt_u64_e64 s3, v[4:5], v[8:9]
    dd 0xd45c0005, 0x02021104    ; 06a40: v_cmp_gt_u64_e64 s5, v[4:5], v[8:9]
    dd 0xd501000e, 0x00060506    ; 06a48: v_cndmask_b32_e64 v14, v6, v2, s1
    dd 0xd44d0000, 0x02021880    ; 06a50: v_cmp_ne_u32_e64 s0, 0, v12
    dd 0xbf88ff8f    ; 06a58: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd5010002, 0x000a0506    ; 06a5c: v_cndmask_b32_e64 v2, v6, v2, s2
    dd 0xd44a0004, 0x02021a80    ; 06a64: v_cmp_eq_u32_e64 s4, 0, v13
    dd 0xcf249108, 0x03040107, 0x0f010306    ; 06a6c: v_dual_cndmask_b32 v6, v8, v4, s3 :: v_dual_cndmask_b32 v15, v7, v3, s1
    dd 0xbf88ff87    ; 06a78: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249107, 0x02030108, 0x04050403    ; 06a7c: v_dual_cndmask_b32 v3, v7, v3, s2 :: v_dual_cndmask_b32 v4, v8, v4, s5
    dd 0x8d010400    ; 06a88: s_xor_b32 s1, s0, s4
    dd 0xbf88ff83    ; 06a8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x03050109, 0x05050507    ; 06a90: v_dual_cndmask_b32 v7, v9, v5, s3 :: v_dual_cndmask_b32 v5, v9, v5, s5
    dd 0xbf870232    ; 06a9c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf249103, 0x010f0102, 0x02010e03    ; 06aa0: v_dual_cndmask_b32 v3, v3, v15, s1 :: v_dual_cndmask_b32 v2, v2, v14, s1
    dd 0xd5010004, 0x00060d04    ; 06aac: v_cndmask_b32_e64 v4, v4, v6, s1
    dd 0xd44a0005, 0x02021880    ; 06ab4: v_cmp_eq_u32_e64 s5, 0, v12
    dd 0xd5010005, 0x00060f05    ; 06abc: v_cndmask_b32_e64 v5, v5, v7, s1
    dd 0xbf880f9f    ; 06ac4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 06ac8: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 06ad0: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0800044a    ; 06ad8: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 06ae0: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 06ae8: s_wait_dscnt 0x2
    dd 0xd4590002, 0x02020d02    ; 06aec: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0x361c0084    ; 06af4: v_and_b32_e32 v14, 4, v0
    dd 0xd45c0003, 0x02020d02    ; 06af8: v_cmp_gt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06b00: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 06b04: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 06b0c: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd501000c, 0x000a0506    ; 06b14: v_cndmask_b32_e64 v12, v6, v2, s2
    dd 0xd44d0001, 0x02021c80    ; 06b1c: v_cmp_ne_u32_e64 s1, 0, v14
    dd 0xbf88ff8b    ; 06b24: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870004    ; 06b28: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf249106, 0x03020108, 0x06060402    ; 06b2c: v_dual_cndmask_b32 v2, v6, v2, s3 :: v_dual_cndmask_b32 v6, v8, v4, s6
    dd 0xcf249107, 0x02030107, 0x0303030f    ; 06b38: v_dual_cndmask_b32 v15, v7, v3, s2 :: v_dual_cndmask_b32 v3, v7, v3, s3
    dd 0x8d020501    ; 06b44: s_xor_b32 s2, s1, s5
    dd 0xbf88ff87    ; 06b48: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040109, 0x07060504    ; 06b4c: v_dual_cndmask_b32 v4, v8, v4, s7 :: v_dual_cndmask_b32 v7, v9, v5, s6
    dd 0xbf88ff83    ; 06b58: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050103, 0x03020f05    ; 06b5c: v_dual_cndmask_b32 v5, v9, v5, s7 :: v_dual_cndmask_b32 v3, v3, v15, s2
    dd 0xbf870001    ; 06b68: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249102, 0x020c0105, 0x05020702    ; 06b6c: v_dual_cndmask_b32 v2, v2, v12, s2 :: v_dual_cndmask_b32 v5, v5, v7, s2
    dd 0xbf880f9f    ; 06b78: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06b7c: ds_bpermute_b32 v7, v75, v3
    dd 0xd5010004, 0x000a0d04    ; 06b84: v_cndmask_b32_e64 v4, v4, v6, s2
    dd 0xbf880f9f    ; 06b8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 06b90: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 06b98: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60001    ; 06ba0: s_wait_dscnt 0x1
    dd 0xd4590002, 0x02020d02    ; 06ba4: v_cmp_lt_u64_e64 s2, v[2:3], v[6:7]
    dd 0xd45c0003, 0x02020d02    ; 06bac: v_cmp_gt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xbf870002    ; 06bb4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd501000f, 0x000a0707    ; 06bb8: v_cndmask_b32_e64 v15, v7, v3, s2
    dd 0xdacc0000, 0x0800044b    ; 06bc0: ds_bpermute_b32 v8, v75, v4
    dd 0xbf88ff8b    ; 06bc8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xcf249106, 0x02020106, 0x0203020c    ; 06bcc: v_dual_cndmask_b32 v12, v6, v2, s2 :: v_dual_cndmask_b32 v2, v6, v2, s3
    dd 0x8d020401    ; 06bd8: s_xor_b32 s2, s1, s4
    dd 0xd5010003, 0x000e0707    ; 06bdc: v_cndmask_b32_e64 v3, v7, v3, s3
    dd 0xbf8700d1    ; 06be4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xd5010003, 0x000a1f03    ; 06be8: v_cndmask_b32_e64 v3, v3, v15, s2
    dd 0xbfc60000    ; 06bf0: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 06bf4: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 06bfc: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff83    ; 06c04: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x06040108, 0x04070406    ; 06c08: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 06c14: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0xd5010002, 0x000a1902    ; 06c20: v_cndmask_b32_e64 v2, v2, v12, s2
    dd 0xbf870223    ; 06c28: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf252104, 0x02060088, 0x0c400004    ; 06c2c: v_dual_cndmask_b32 v4, v4, v6, s2 :: v_dual_bitop2_b32 v12, 8, v0 bitop3:0x40
    dd 0xd44a0006, 0x02021c80    ; 06c38: v_cmp_eq_u32_e64 s6, 0, v14
    dd 0xd5010005, 0x000a0f05    ; 06c40: v_cndmask_b32_e64 v5, v5, v7, s2
    dd 0xbf880f9f    ; 06c48: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000249    ; 06c4c: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x07000349    ; 06c54: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x08000449    ; 06c5c: ds_bpermute_b32 v8, v73, v4
    dd 0xd44d0002, 0x02021880    ; 06c64: v_cmp_ne_u32_e64 s2, 0, v12
    dd 0xdacc0000, 0x09000549    ; 06c6c: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 06c74: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06c78: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06c80: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06c88: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 06c8c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06c94: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 06c9c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 06ca0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0207020c    ; 06ca4: v_dual_cndmask_b32 v12, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249107, 0x03030108, 0x0608040e    ; 06cb0: v_dual_cndmask_b32 v14, v7, v3, s3 :: v_dual_cndmask_b32 v6, v8, v4, s8
    dd 0xbf88ff87    ; 06cbc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 06cc0: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06cc4: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xbf88ff83    ; 06cd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06cd4: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d030602    ; 06ce0: s_xor_b32 s3, s2, s6
    dd 0xbf870482    ; 06ce4: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030e0102, 0x02030c03    ; 06ce8: v_dual_cndmask_b32 v3, v3, v14, s3 :: v_dual_cndmask_b32 v2, v2, v12, s3
    dd 0xbf870002    ; 06cf4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 06cf8: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf880f9f    ; 06d04: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 06d08: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 06d10: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 06d18: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 06d20: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 06d28: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06d2c: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06d34: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06d3c: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 06d40: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06d48: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06d50: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06d54: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0207020c    ; 06d58: v_dual_cndmask_b32 v12, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0e030306    ; 06d64: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v14, v7, v3, s3
    dd 0xbf88ff83    ; 06d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 06d74: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06d78: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06d84: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d030502    ; 06d90: s_xor_b32 s3, s2, s5
    dd 0xbf870482    ; 06d94: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030e0102, 0x02030c03    ; 06d98: v_dual_cndmask_b32 v3, v3, v14, s3 :: v_dual_cndmask_b32 v2, v2, v12, s3
    dd 0xbf870002    ; 06da4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 06da8: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xbf880f9f    ; 06db4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 06db8: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 06dc0: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0900054b    ; 06dc8: ds_bpermute_b32 v9, v75, v5
    dd 0xdacc0000, 0x0800044b    ; 06dd0: ds_bpermute_b32 v8, v75, v4
    dd 0xbfc60002    ; 06dd8: s_wait_dscnt 0x2
    dd 0xd4590003, 0x02020d02    ; 06ddc: v_cmp_lt_u64_e64 s3, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06de4: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06dec: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 06df0: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 06df8: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06e00: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06e04: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x03020106, 0x0207020c    ; 06e08: v_dual_cndmask_b32 v12, v6, v2, s3 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0e030306    ; 06e14: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v14, v7, v3, s3
    dd 0xbf88ff83    ; 06e20: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 06e24: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 06e28: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 06e34: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d030402    ; 06e40: s_xor_b32 s3, s2, s4
    dd 0xbf870482    ; 06e44: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x030e0102, 0x02030c03    ; 06e48: v_dual_cndmask_b32 v3, v3, v14, s3 :: v_dual_cndmask_b32 v2, v2, v12, s3
    dd 0xbf870002    ; 06e54: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x03070104, 0x04030605    ; 06e58: v_dual_cndmask_b32 v5, v5, v7, s3 :: v_dual_cndmask_b32 v4, v4, v6, s3
    dd 0xd4490003, 0x02028a8f    ; 06e64: v_cmp_lt_u32_e64 s3, 15, v69
    dd 0xbf880f9f    ; 06e6c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 06e70: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 06e78: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 06e80: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 06e88: ds_bpermute_b32 v8, v72, v4
    dd 0x8d060603    ; 06e90: s_xor_b32 s6, s3, s6
    dd 0x8d050503    ; 06e94: s_xor_b32 s5, s3, s5
    dd 0xbfc60002    ; 06e98: s_wait_dscnt 0x2
    dd 0xd4590007, 0x02020d02    ; 06e9c: v_cmp_lt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xd45c0008, 0x02020d02    ; 06ea4: v_cmp_gt_u64_e64 s8, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06eac: s_wait_dscnt 0x0
    dd 0xd4590009, 0x02021104    ; 06eb0: v_cmp_lt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xd45c000a, 0x02021104    ; 06eb8: v_cmp_gt_u64_e64 s10, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06ec0: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06ec4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x07020106, 0x0208020c    ; 06ec8: v_dual_cndmask_b32 v12, v6, v2, s7 :: v_dual_cndmask_b32 v2, v6, v2, s8
    dd 0xcf249108, 0x09040107, 0x0e070306    ; 06ed4: v_dual_cndmask_b32 v6, v8, v4, s9 :: v_dual_cndmask_b32 v14, v7, v3, s7
    dd 0xbf88ff83    ; 06ee0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 06ee4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x08030108, 0x040a0403    ; 06ee8: v_dual_cndmask_b32 v3, v7, v3, s8 :: v_dual_cndmask_b32 v4, v8, v4, s10
    dd 0xcf249109, 0x09050109, 0x050a0507    ; 06ef4: v_dual_cndmask_b32 v7, v9, v5, s9 :: v_dual_cndmask_b32 v5, v9, v5, s10
    dd 0x8d070302    ; 06f00: s_xor_b32 s7, s2, s3
    dd 0xbf870482    ; 06f04: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf24910e, 0x0703010c, 0x02070203    ; 06f08: v_dual_cndmask_b32 v3, v14, v3, s7 :: v_dual_cndmask_b32 v2, v12, v2, s7
    dd 0xbf870002    ; 06f14: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x07050106, 0x04070405    ; 06f18: v_dual_cndmask_b32 v5, v7, v5, s7 :: v_dual_cndmask_b32 v4, v6, v4, s7
    dd 0xbf880f9f    ; 06f24: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 06f28: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 06f30: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 06f38: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 06f40: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 06f48: s_wait_dscnt 0x2
    dd 0xd4590007, 0x02020d02    ; 06f4c: v_cmp_lt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xd45c0008, 0x02020d02    ; 06f54: v_cmp_gt_u64_e64 s8, v[2:3], v[6:7]
    dd 0xbfc60000    ; 06f5c: s_wait_dscnt 0x0
    dd 0xd4590009, 0x02021104    ; 06f60: v_cmp_lt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xd45c000a, 0x02021104    ; 06f68: v_cmp_gt_u64_e64 s10, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 06f70: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 06f74: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x07020106, 0x0208020c    ; 06f78: v_dual_cndmask_b32 v12, v6, v2, s7 :: v_dual_cndmask_b32 v2, v6, v2, s8
    dd 0xcf249108, 0x09040107, 0x0e070306    ; 06f84: v_dual_cndmask_b32 v6, v8, v4, s9 :: v_dual_cndmask_b32 v14, v7, v3, s7
    dd 0xbf88ff83    ; 06f90: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870123    ; 06f94: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x08030108, 0x040a0403    ; 06f98: v_dual_cndmask_b32 v3, v7, v3, s8 :: v_dual_cndmask_b32 v4, v8, v4, s10
    dd 0xcf249109, 0x09050109, 0x050a0507    ; 06fa4: v_dual_cndmask_b32 v7, v9, v5, s9 :: v_dual_cndmask_b32 v5, v9, v5, s10
    dd 0xcf249102, 0x060c0103, 0x03060e02    ; 06fb0: v_dual_cndmask_b32 v2, v2, v12, s6 :: v_dual_cndmask_b32 v3, v3, v14, s6
    dd 0xbf870002    ; 06fbc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x06060105, 0x05060704    ; 06fc0: v_dual_cndmask_b32 v4, v4, v6, s6 :: v_dual_cndmask_b32 v5, v5, v7, s6
    dd 0xbf880f9f    ; 06fcc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024a    ; 06fd0: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0700034a    ; 06fd8: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0800044a    ; 06fe0: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 06fe8: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 06ff0: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 06ff4: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 06ffc: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07004: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07008: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07010: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 07018: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 0701c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020c    ; 07020: v_dual_cndmask_b32 v12, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249107, 0x06030108, 0x0608040e    ; 0702c: v_dual_cndmask_b32 v14, v7, v3, s6 :: v_dual_cndmask_b32 v6, v8, v4, s8
    dd 0xbf88ff87    ; 07038: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870133    ; 0703c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07040: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xbf88ff83    ; 0704c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07050: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0xcf249102, 0x050c0103, 0x03050e02    ; 0705c: v_dual_cndmask_b32 v2, v2, v12, s5 :: v_dual_cndmask_b32 v3, v3, v14, s5
    dd 0xbf870002    ; 07068: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x05060105, 0x05050704    ; 0706c: v_dual_cndmask_b32 v4, v4, v6, s5 :: v_dual_cndmask_b32 v5, v5, v7, s5
    dd 0xbf880f9f    ; 07078: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600024b    ; 0707c: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 07084: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0800044b    ; 0708c: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 07094: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 0709c: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 070a0: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 070a8: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 070b0: s_wait_dscnt 0x0
    dd 0xd4590007, 0x02021104    ; 070b4: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd45c0008, 0x02021104    ; 070bc: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 070c4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 070c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020c    ; 070cc: v_dual_cndmask_b32 v12, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030108, 0x0607040e    ; 070d8: v_dual_cndmask_b32 v14, v7, v3, s5 :: v_dual_cndmask_b32 v6, v8, v4, s7
    dd 0xbf88ff87    ; 070e4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 070e8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x06030108, 0x04080403    ; 070ec: v_dual_cndmask_b32 v3, v7, v3, s6 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 070f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 070fc: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0x8d050403    ; 07108: s_xor_b32 s5, s3, s4
    dd 0xbf870482    ; 0710c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x050e0102, 0x02050c03    ; 07110: v_dual_cndmask_b32 v3, v3, v14, s5 :: v_dual_cndmask_b32 v2, v2, v12, s5
    dd 0xbf870002    ; 0711c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05070104, 0x04050605    ; 07120: v_dual_cndmask_b32 v5, v5, v7, s5 :: v_dual_cndmask_b32 v4, v4, v6, s5
    dd 0xbf880f9f    ; 0712c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000347    ; 07130: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x06000247    ; 07138: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x09000547    ; 07140: ds_bpermute_b32 v9, v71, v5
    dd 0xdacc0000, 0x08000447    ; 07148: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60002    ; 07150: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 07154: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 0715c: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07164: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 07168: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 07170: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07178: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 0717c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020c    ; 07180: v_dual_cndmask_b32 v12, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 0718c: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff83    ; 07198: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 0719c: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249109, 0x07050109, 0x05080508    ; 071a8: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xbf870113    ; 071b4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x0303010c, 0x02030203    ; 071b8: v_dual_cndmask_b32 v3, v6, v3, s3 :: v_dual_cndmask_b32 v2, v12, v2, s3
    dd 0xcf249107, 0x03040108, 0x05030504    ; 071c4: v_dual_cndmask_b32 v4, v7, v4, s3 :: v_dual_cndmask_b32 v5, v8, v5, s3
    dd 0xbf880f9f    ; 071d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 071d4: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 071dc: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x08000448    ; 071e4: ds_bpermute_b32 v8, v72, v4
    dd 0xdacc0000, 0x09000548    ; 071ec: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60002    ; 071f4: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 071f8: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 07200: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07208: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 0720c: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 07214: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0721c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 07220: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020c    ; 07224: v_dual_cndmask_b32 v12, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 07230: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 0723c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 07240: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 0724c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080508    ; 07250: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249106, 0x0203010c, 0x02020203    ; 0725c: v_dual_cndmask_b32 v3, v6, v3, s2 :: v_dual_cndmask_b32 v2, v12, v2, s2
    dd 0xbf870002    ; 07268: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x02040108, 0x05020504    ; 0726c: v_dual_cndmask_b32 v4, v7, v4, s2 :: v_dual_cndmask_b32 v5, v8, v5, s2
    dd 0xbf880f9f    ; 07278: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 0727c: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 07284: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x08000449    ; 0728c: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 07294: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60002    ; 0729c: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 072a0: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 072a8: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 072b0: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 072b4: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 072bc: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 072c4: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 072c8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020c    ; 072cc: v_dual_cndmask_b32 v12, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 072d8: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 072e4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 072e8: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 072f4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080508    ; 072f8: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249106, 0x0103010c, 0x02010203    ; 07304: v_dual_cndmask_b32 v3, v6, v3, s1 :: v_dual_cndmask_b32 v2, v12, v2, s1
    dd 0xbf870002    ; 07310: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x01040108, 0x05010504    ; 07314: v_dual_cndmask_b32 v4, v7, v4, s1 :: v_dual_cndmask_b32 v5, v8, v5, s1
    dd 0xbf880f9f    ; 07320: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 07324: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 0732c: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0800044a    ; 07334: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 0733c: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60002    ; 07344: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 07348: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 07350: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07358: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 0735c: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 07364: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 0736c: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf8701b3    ; 07370: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x05020106, 0x0206020c    ; 07374: v_dual_cndmask_b32 v12, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xcf249107, 0x05030107, 0x03060306    ; 07380: v_dual_cndmask_b32 v6, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff87    ; 0738c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080407    ; 07390: v_dual_cndmask_b32 v7, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xbf88ff83    ; 0739c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080508    ; 073a0: v_dual_cndmask_b32 v8, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xcf249106, 0x0003010c, 0x02000203    ; 073ac: v_dual_cndmask_b32 v3, v6, v3, s0 :: v_dual_cndmask_b32 v2, v12, v2, s0
    dd 0xbf870002    ; 073b8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249107, 0x00040108, 0x05000504    ; 073bc: v_dual_cndmask_b32 v4, v7, v4, s0 :: v_dual_cndmask_b32 v5, v8, v5, s0
    dd 0xbf880f9f    ; 073c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034b    ; 073cc: ds_bpermute_b32 v7, v75, v3
    dd 0xdacc0000, 0x0600024b    ; 073d4: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0800044b    ; 073dc: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 073e4: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60002    ; 073ec: s_wait_dscnt 0x2
    dd 0xd4590005, 0x02020d02    ; 073f0: v_cmp_lt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xd45c0006, 0x02020d02    ; 073f8: v_cmp_gt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07400: s_wait_dscnt 0x0
    dd 0xd45c0007, 0x02021104    ; 07404: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd4590008, 0x02021104    ; 0740c: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07414: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870123    ; 07418: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x05020106, 0x0206020c    ; 0741c: v_dual_cndmask_b32 v12, v6, v2, s5 :: v_dual_cndmask_b32 v2, v6, v2, s6
    dd 0xbf88ff87    ; 07428: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf249108, 0x07040108, 0x04080406    ; 0742c: v_dual_cndmask_b32 v6, v8, v4, s7 :: v_dual_cndmask_b32 v4, v8, v4, s8
    dd 0xcf249107, 0x05030107, 0x03060308    ; 07438: v_dual_cndmask_b32 v8, v7, v3, s5 :: v_dual_cndmask_b32 v3, v7, v3, s6
    dd 0xbf88ff83    ; 07444: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x07050109, 0x05080507    ; 07448: v_dual_cndmask_b32 v7, v9, v5, s7 :: v_dual_cndmask_b32 v5, v9, v5, s8
    dd 0xbf870113    ; 07454: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x040c0104, 0x04040602    ; 07458: v_dual_cndmask_b32 v2, v2, v12, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xcf249103, 0x04080105, 0x05040703    ; 07464: v_dual_cndmask_b32 v3, v3, v8, s4 :: v_dual_cndmask_b32 v5, v5, v7, s4
    dd 0xbf8700a1    ; 07470: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd4590004, 0x02020902    ; 07474: v_cmp_lt_u64_e64 s4, v[2:3], v[4:5]
    dd 0xd45c0005, 0x02020902    ; 0747c: v_cmp_gt_u64_e64 s5, v[2:3], v[4:5]
    dd 0xcf249104, 0x04020104, 0x04050206    ; 07484: v_dual_cndmask_b32 v6, v4, v2, s4 :: v_dual_cndmask_b32 v4, v4, v2, s5
    dd 0xcf249105, 0x04030105, 0x05050307    ; 07490: v_dual_cndmask_b32 v7, v5, v3, s4 :: v_dual_cndmask_b32 v5, v5, v3, s5
    dd 0xbf870112    ; 0749c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249104, 0x6a060106, 0x046a0402    ; 074a0: v_dual_cndmask_b32 v2, v4, v6, vcc_lo :: v_dual_cndmask_b32 v4, v6, v4, vcc_lo
    dd 0xcf249105, 0x6a070107, 0x056a0503    ; 074ac: v_dual_cndmask_b32 v3, v5, v7, vcc_lo :: v_dual_cndmask_b32 v5, v7, v5, vcc_lo
    dd 0xbf880f9f    ; 074b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000247    ; 074bc: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x08000447    ; 074c4: ds_bpermute_b32 v8, v71, v4
    dd 0xdacc0000, 0x07000347    ; 074cc: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x09000547    ; 074d4: ds_bpermute_b32 v9, v71, v5
    dd 0xbfc60001    ; 074dc: s_wait_dscnt 0x1
    dd 0xd4590004, 0x02020d02    ; 074e0: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 074e8: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 074f0: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 074f4: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 074fc: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 07504: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 07508: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020c    ; 0750c: v_dual_cndmask_b32 v12, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0e040306    ; 07518: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v14, v7, v3, s4
    dd 0xbf88ff87    ; 07524: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870003    ; 07528: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 0752c: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xbf88ff83    ; 07538: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06050109, 0x05070507    ; 0753c: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a03    ; 07548: s_xor_b32 s4, s3, vcc_lo
    dd 0xbf870482    ; 0754c: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x040e0102, 0x02040c03    ; 07550: v_dual_cndmask_b32 v3, v3, v14, s4 :: v_dual_cndmask_b32 v2, v2, v12, s4
    dd 0xbf870002    ; 0755c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x04070104, 0x04040605    ; 07560: v_dual_cndmask_b32 v5, v5, v7, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xbf880f9f    ; 0756c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 07570: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 07578: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 07580: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 07588: ds_bpermute_b32 v8, v72, v4
    dd 0xbfc60002    ; 07590: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 07594: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 0759c: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 075a4: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 075a8: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 075b0: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 075b8: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 075bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020c    ; 075c0: v_dual_cndmask_b32 v12, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0e040306    ; 075cc: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v14, v7, v3, s4
    dd 0xbf88ff83    ; 075d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 075dc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 075e0: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 075ec: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a02    ; 075f8: s_xor_b32 s4, s2, vcc_lo
    dd 0xbf870482    ; 075fc: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x040e0102, 0x02040c03    ; 07600: v_dual_cndmask_b32 v3, v3, v14, s4 :: v_dual_cndmask_b32 v2, v2, v12, s4
    dd 0xbf870002    ; 0760c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x04070104, 0x04040605    ; 07610: v_dual_cndmask_b32 v5, v5, v7, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xbf880f9f    ; 0761c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 07620: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 07628: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 07630: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 07638: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 07640: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 07644: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 0764c: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07654: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 07658: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 07660: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07668: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 0766c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020c    ; 07670: v_dual_cndmask_b32 v12, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0e040306    ; 0767c: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v14, v7, v3, s4
    dd 0xbf88ff83    ; 07688: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 0768c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 07690: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 0769c: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a01    ; 076a8: s_xor_b32 s4, s1, vcc_lo
    dd 0xbf870482    ; 076ac: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x040e0102, 0x02040c03    ; 076b0: v_dual_cndmask_b32 v3, v3, v14, s4 :: v_dual_cndmask_b32 v2, v2, v12, s4
    dd 0xbf870002    ; 076bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x04070104, 0x04040605    ; 076c0: v_dual_cndmask_b32 v5, v5, v7, s4 :: v_dual_cndmask_b32 v4, v4, v6, s4
    dd 0xbf880f9f    ; 076cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 076d0: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 076d8: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 076e0: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 076e8: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 076f0: s_wait_dscnt 0x2
    dd 0xd4590004, 0x02020d02    ; 076f4: v_cmp_lt_u64_e64 s4, v[2:3], v[6:7]
    dd 0xd45c0005, 0x02020d02    ; 076fc: v_cmp_gt_u64_e64 s5, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07704: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021104    ; 07708: v_cmp_lt_u64_e64 s6, v[4:5], v[8:9]
    dd 0xd45c0007, 0x02021104    ; 07710: v_cmp_gt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07718: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 0771c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x04020106, 0x0205020c    ; 07720: v_dual_cndmask_b32 v12, v6, v2, s4 :: v_dual_cndmask_b32 v2, v6, v2, s5
    dd 0xcf249108, 0x06040107, 0x0e040306    ; 0772c: v_dual_cndmask_b32 v6, v8, v4, s6 :: v_dual_cndmask_b32 v14, v7, v3, s4
    dd 0xbf88ff83    ; 07738: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870143    ; 0773c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xcf249107, 0x05030108, 0x04070403    ; 07740: v_dual_cndmask_b32 v3, v7, v3, s5 :: v_dual_cndmask_b32 v4, v8, v4, s7
    dd 0xcf249109, 0x06050109, 0x05070507    ; 0774c: v_dual_cndmask_b32 v7, v9, v5, s6 :: v_dual_cndmask_b32 v5, v9, v5, s7
    dd 0x8d046a00    ; 07758: s_xor_b32 s4, s0, vcc_lo
    dd 0x8b057e0e    ; 0775c: s_and_b32 s5, s14, exec_lo
    dd 0xcf249103, 0x040e0102, 0x02040c03    ; 07760: v_dual_cndmask_b32 v3, v3, v14, s4 :: v_dual_cndmask_b32 v2, v2, v12, s4
    dd 0xbf870002    ; 0776c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x04060105, 0x07040706    ; 07770: v_dual_cndmask_b32 v6, v4, v6, s4 :: v_dual_cndmask_b32 v7, v5, v7, s4
    dd 0xd44a0004, 0x02021a81    ; 0777c: v_cmp_eq_u32_e64 s4, 1, v13
    dd 0xbf880f9f    ; 07784: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0500034b    ; 07788: ds_bpermute_b32 v5, v75, v3
    dd 0xdacc0000, 0x0400024b    ; 07790: ds_bpermute_b32 v4, v75, v2
    dd 0xdacc0000, 0x0800064b    ; 07798: ds_bpermute_b32 v8, v75, v6
    dd 0xdacc0000, 0x0900074b    ; 077a0: ds_bpermute_b32 v9, v75, v7
    dd 0xbfa10021    ; 077a8: s_cbranch_scc0 33
    dd 0xbfc60000    ; 077ac: s_wait_dscnt 0x0
    dd 0xd4590005, 0x02021106    ; 077b0: v_cmp_lt_u64_e64 s5, v[6:7], v[8:9]
    dd 0xd45c0006, 0x02021106    ; 077b8: v_cmp_gt_u64_e64 s6, v[6:7], v[8:9]
    dd 0xd4590007, 0x02020902    ; 077c0: v_cmp_lt_u64_e64 s7, v[2:3], v[4:5]
    dd 0xd45c0008, 0x02020902    ; 077c8: v_cmp_gt_u64_e64 s8, v[2:3], v[4:5]
    dd 0x8d6a6a04    ; 077d0: s_xor_b32 vcc_lo, s4, vcc_lo
    dd 0xd646000c, 0x042d060f    ; 077d4: v_lshl_add_u32 v12, s15, 3, v11
    dd 0xcf249109, 0x05070108, 0x0e05060d    ; 077dc: v_dual_cndmask_b32 v13, v9, v7, s5 :: v_dual_cndmask_b32 v14, v8, v6, s5
    dd 0xbf88ff83    ; 077e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06070108, 0x06060607    ; 077ec: v_dual_cndmask_b32 v7, v9, v7, s6 :: v_dual_cndmask_b32 v6, v8, v6, s6
    dd 0xcf249105, 0x07030104, 0x09070208    ; 077f8: v_dual_cndmask_b32 v8, v5, v3, s7 :: v_dual_cndmask_b32 v9, v4, v2, s7
    dd 0xcf249105, 0x08030104, 0x04080205    ; 07804: v_dual_cndmask_b32 v5, v5, v3, s8 :: v_dual_cndmask_b32 v4, v4, v2, s8
    dd 0xbf870113    ; 07810: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca521b07, 0x03021d06    ; 07814: v_dual_cndmask_b32 v3, v7, v13 :: v_dual_cndmask_b32 v2, v6, v14
    dd 0xca521105, 0x05041304    ; 0781c: v_dual_cndmask_b32 v5, v5, v8 :: v_dual_cndmask_b32 v4, v4, v9
    dd 0xbf880f9f    ; 07824: s_wait_alu depctr_va_vdst(0)
    dd 0xd9384828, 0x0002040c    ; 07828: ds_store_2addr_b64 v12, v[4:5], v[2:3] offset0:40 offset1:72
    dd 0x8510810c    ; 07830: s_lshr_b32 s16, s12, 1
    dd 0xbf88ff83    ; 07834: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e18020c    ; 07838: v_mov_b32_e32 v12, s12
    dd 0xd44c0005, 0x02020010    ; 0783c: v_cmp_gt_u32_e64 s5, s16, v0
    dd 0xd646000b, 0x042d060f    ; 07844: v_lshl_add_u32 v11, s15, 3, v11
    dd 0xb0110080    ; 0784c: s_movk_i32 s17, 0x80
    dd 0xbfa00004    ; 07850: s_branch 4
    dd 0x84118111    ; 07854: s_lshl_b32 s17, s17, 1
    dd 0xbf870009    ; 07858: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0b0c11    ; 0785c: s_cmp_le_u32 s17, s12
    dd 0xbfa101dc    ; 07860: s_cbranch_scc0 476
    dd 0x85128111    ; 07864: s_lshr_b32 s18, s17, 1
    dd 0xbfa00006    ; 07868: s_branch 6
    dd 0x8c7e147e    ; 0786c: s_or_b32 exec_lo, exec_lo, s20
    dd 0xbe870082    ; 07870: s_mov_b32 s7, 2
    dd 0xbf870499    ; 07874: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85120712    ; 07878: s_lshr_b32 s18, s18, s7
    dd 0xbf0ac012    ; 0787c: s_cmp_lt_u32 s18, 64
    dd 0xbfa200d6    ; 07880: s_cbranch_scc1 214
    dd 0xbfc60000    ; 07884: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07888: s_barrier_signal -1
    dd 0xbe8600c1    ; 0788c: s_mov_b32 s6, -1
    dd 0xbf0aff12, 0x00000080    ; 07890: s_cmp_lt_u32 s18, 0x80
    dd 0xbf94ffff    ; 07898: s_barrier_wait 0xffff
    dd 0xbfa20004    ; 0789c: s_cbranch_scc1 4
    dd 0xbe870081    ; 078a0: s_mov_b32 s7, 1
    dd 0x8b067e06    ; 078a4: s_and_b32 s6, s6, exec_lo
    dd 0xbfa1fff2    ; 078a8: s_cbranch_scc0 65522
    dd 0xbfa0003f    ; 078ac: s_branch 63
    dd 0xbe872005    ; 078b0: s_and_saveexec_b32 s7, s5
    dd 0xbfa50038    ; 078b4: s_cbranch_execz 56
    dd 0xbf88ff83    ; 078b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040300    ; 078bc: v_mov_b32_e32 v2, v0
    dd 0x8108c112    ; 078c0: s_add_co_i32 s8, s18, -1
    dd 0xbe890080    ; 078c4: s_mov_b32 s9, 0
    dd 0x818a1280    ; 078c8: s_sub_co_i32 s10, 0, s18
    dd 0xbf870481    ; 078cc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x3606040a    ; 078d0: v_and_b32_e32 v3, s10, v2
    dd 0x36100408    ; 078d4: v_and_b32_e32 v8, s8, v2
    dd 0xbe8600ff, 0x00000100    ; 078d8: s_mov_b32 s6, 0x100
    dd 0xbf870482    ; 078e0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411006, 0x00020081, 0x03000302    ; 078e4: v_dual_add_nc_u32 v2, s6, v2 :: v_dual_lshlrev_b32 v3, 1, v3
    dd 0xbf88ff87    ; 078f0: s_wait_alu depctr_vm_vsrc(1)
    dd 0xbf870121    ; 078f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x38081103    ; 078f8: v_or_b32_e32 v4, v3, v8
    dd 0xd6340103, 0x1c202303    ; 078fc: v_bitop3_b32 v3, v3, s17, v8 bitop3:0xc8
    dd 0x380a0812    ; 07904: v_or_b32_e32 v5, s18, v4
    dd 0xbf88ff83    ; 07908: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0790c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf451083, 0x00050083, 0x0900040d    ; 07910: v_dual_lshlrev_b32 v13, 3, v5 :: v_dual_lshlrev_b32 v9, 3, v4
    dd 0xbf880f9f    ; 0791c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x04000009    ; 07920: ds_load_b64 v[4:5], v9 offset:320
    dd 0xd9d80140, 0x0600000d    ; 07928: ds_load_b64 v[6:7], v13 offset:320
    dd 0xbfc60000    ; 07930: s_wait_dscnt 0x0
    dd 0x7cb20d04    ; 07934: v_cmp_lt_u64_e32 vcc_lo, v[4:5], v[6:7]
    dd 0xd45c0006, 0x02020d04    ; 07938: v_cmp_gt_u64_e64 s6, v[4:5], v[6:7]
    dd 0xbf8701c1    ; 07940: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x6a040106, 0x06060408    ; 07944: v_dual_cndmask_b32 v8, v6, v4, vcc_lo :: v_dual_cndmask_b32 v6, v6, v4, s6
    dd 0xcf249107, 0x6a050107, 0x0706050e    ; 07950: v_dual_cndmask_b32 v14, v7, v5, vcc_lo :: v_dual_cndmask_b32 v7, v7, v5, s6
    dd 0x7c940680    ; 0795c: v_cmp_eq_u32_e32 vcc_lo, 0, v3
    dd 0xd44b0006, 0x02020410    ; 07960: v_cmp_le_u32_e64 s6, s16, v2
    dd 0xca520f0e, 0x05040d08    ; 07968: v_dual_cndmask_b32 v5, v14, v7 :: v_dual_cndmask_b32 v4, v8, v6
    dd 0xca521d07, 0x07061106    ; 07970: v_dual_cndmask_b32 v7, v7, v14 :: v_dual_cndmask_b32 v6, v6, v8
    dd 0x8c090906    ; 07978: s_or_b32 s9, s6, s9
    dd 0xbf880f9f    ; 0797c: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x00000409    ; 07980: ds_store_b64 v9, v[4:5] offset:320
    dd 0xd9340140, 0x0000060d    ; 07988: ds_store_b64 v13, v[6:7] offset:320
    dd 0x917e097e    ; 07990: s_and_not1_b32 exec_lo, exec_lo, s9
    dd 0xbfa6ffcd    ; 07994: s_cbranch_execnz 65485
    dd 0x8c7e077e    ; 07998: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe860080    ; 0799c: s_mov_b32 s6, 0
    dd 0xbe870081    ; 079a0: s_mov_b32 s7, 1
    dd 0x8b067e06    ; 079a4: s_and_b32 s6, s6, exec_lo
    dd 0xbfa1ffb2    ; 079a8: s_cbranch_scc0 65458
    dd 0x7e0c050c    ; 079ac: v_readfirstlane_b32 s6, v12
    dd 0xbe94007e    ; 079b0: s_mov_b32 s20, exec_lo
    dd 0x85138206    ; 079b4: s_lshr_b32 s19, s6, 2
    dd 0xbf870009    ; 079b8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7d980013    ; 079bc: v_cmpx_gt_u32_e32 s19, v0
    dd 0xbfa5ffaa    ; 079c0: s_cbranch_execz 65450
    dd 0xbf88ff83    ; 079c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040300    ; 079c8: v_mov_b32_e32 v2, v0
    dd 0x85158112    ; 079cc: s_lshr_b32 s21, s18, 1
    dd 0xbe9f0080    ; 079d0: s_mov_b32 s31, 0
    dd 0x811ec115    ; 079d4: s_add_co_i32 s30, s21, -1
    dd 0x81a21580    ; 079d8: s_sub_co_i32 s34, 0, s21
    dd 0xbf8700a9    ; 079dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36060422    ; 079e0: v_and_b32_e32 v3, s34, v2
    dd 0xbf88ff87    ; 079e4: s_wait_alu depctr_vm_vsrc(1)
    dd 0xcf452082, 0x0003001e, 0x04400203    ; 079e8: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v4, s30, v2 bitop3:0x40
    dd 0xbe8600ff, 0x00000100    ; 079f4: s_mov_b32 s6, 0x100
    dd 0xbf870481    ; 079fc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf412006, 0x00020103, 0x05540402    ; 07a00: v_dual_add_nc_u32 v2, s6, v2 :: v_dual_bitop2_b32 v5, v3, v4 bitop3:0x54
    dd 0xd6340103, 0x1c102303    ; 07a0c: v_bitop3_b32 v3, v3, s17, v4 bitop3:0xc8
    dd 0xbf8701a2    ; 07a14: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7c960413    ; 07a18: v_cmp_le_u32_e32 vcc_lo, s19, v2
    dd 0xbf88ff83    ; 07a1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380c0a15    ; 07a20: v_or_b32_e32 v6, s21, v5
    dd 0xcf452083, 0x00050012, 0x0454050d    ; 07a24: v_dual_lshlrev_b32 v13, 3, v5 :: v_dual_bitop2_b32 v4, s18, v5 bitop3:0x54
    dd 0x8c1f1f6a    ; 07a30: s_or_b32 s31, vcc_lo, s31
    dd 0xbf870001    ; 07a34: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf452083, 0x00060015, 0x07540411    ; 07a38: v_dual_lshlrev_b32 v17, 3, v6 :: v_dual_bitop2_b32 v7, s21, v4 bitop3:0x54
    dd 0x30200883    ; 07a44: v_lshlrev_b32_e32 v16, 3, v4
    dd 0xbf880f9f    ; 07a48: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x0400000d    ; 07a4c: ds_load_b64 v[4:5], v13 offset:320
    dd 0x30240e83    ; 07a54: v_lshlrev_b32_e32 v18, 3, v7
    dd 0xbf880f9f    ; 07a58: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x06000010    ; 07a5c: ds_load_b64 v[6:7], v16 offset:320
    dd 0xd9d80140, 0x08000011    ; 07a64: ds_load_b64 v[8:9], v17 offset:320
    dd 0xd9d80140, 0x0e000012    ; 07a6c: ds_load_b64 v[14:15], v18 offset:320
    dd 0xbfc60002    ; 07a74: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d04    ; 07a78: v_cmp_lt_u64_e64 s6, v[4:5], v[6:7]
    dd 0xd45c0007, 0x02020d04    ; 07a80: v_cmp_gt_u64_e64 s7, v[4:5], v[6:7]
    dd 0xbfc60000    ; 07a88: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021d08    ; 07a8c: v_cmp_lt_u64_e64 s8, v[8:9], v[14:15]
    dd 0xd45c0009, 0x02021d08    ; 07a94: v_cmp_gt_u64_e64 s9, v[8:9], v[14:15]
    dd 0xbf870113    ; 07a9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249106, 0x06040106, 0x06070413    ; 07aa0: v_dual_cndmask_b32 v19, v6, v4, s6 :: v_dual_cndmask_b32 v6, v6, v4, s7
    dd 0xcf24910e, 0x0808010e, 0x0e090814    ; 07aac: v_dual_cndmask_b32 v20, v14, v8, s8 :: v_dual_cndmask_b32 v14, v14, v8, s9
    dd 0xcf249107, 0x06050107, 0x07070508    ; 07ab8: v_dual_cndmask_b32 v8, v7, v5, s6 :: v_dual_cndmask_b32 v7, v7, v5, s7
    dd 0xd44a0006, 0x02020680    ; 07ac4: v_cmp_eq_u32_e64 s6, 0, v3
    dd 0xcf24910f, 0x0809010f, 0x0f090903    ; 07acc: v_dual_cndmask_b32 v3, v15, v9, s8 :: v_dual_cndmask_b32 v15, v15, v9, s9
    dd 0xbf870232    ; 07ad8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_4)
    dd 0xcf249108, 0x06070113, 0x04060605    ; 07adc: v_dual_cndmask_b32 v5, v8, v7, s6 :: v_dual_cndmask_b32 v4, v19, v6, s6
    dd 0xcf249107, 0x06080106, 0x06061307    ; 07ae8: v_dual_cndmask_b32 v7, v7, v8, s6 :: v_dual_cndmask_b32 v6, v6, v19, s6
    dd 0xcf249114, 0x060e010e, 0x0e061408    ; 07af4: v_dual_cndmask_b32 v8, v20, v14, s6 :: v_dual_cndmask_b32 v14, v14, v20, s6
    dd 0xd5010009, 0x001a1f03    ; 07b00: v_cndmask_b32_e64 v9, v3, v15, s6
    dd 0xd501000f, 0x001a070f    ; 07b08: v_cndmask_b32_e64 v15, v15, v3, s6
    dd 0xbf870092    ; 07b10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd4590007, 0x02021104    ; 07b14: v_cmp_lt_u64_e64 s7, v[4:5], v[8:9]
    dd 0xd5010003, 0x001e0908    ; 07b1c: v_cndmask_b32_e64 v3, v8, v4, s7
    dd 0xd45c0008, 0x02021104    ; 07b24: v_cmp_gt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xbf870131    ; 07b2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd5010008, 0x00220908    ; 07b30: v_cndmask_b32_e64 v8, v8, v4, s8
    dd 0xd4590009, 0x02021d06    ; 07b38: v_cmp_lt_u64_e64 s9, v[6:7], v[14:15]
    dd 0xd45c000a, 0x02021d06    ; 07b40: v_cmp_gt_u64_e64 s10, v[6:7], v[14:15]
    dd 0xcf249103, 0x0608010e, 0x13090604    ; 07b48: v_dual_cndmask_b32 v4, v3, v8, s6 :: v_dual_cndmask_b32 v19, v14, v6, s9
    dd 0xbf8701b2    ; 07b54: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf24910e, 0x0a060108, 0x0606030e    ; 07b58: v_dual_cndmask_b32 v14, v14, v6, s10 :: v_dual_cndmask_b32 v6, v8, v3, s6
    dd 0xcf249109, 0x07050109, 0x09080503    ; 07b64: v_dual_cndmask_b32 v3, v9, v5, s7 :: v_dual_cndmask_b32 v9, v9, v5, s8
    dd 0xd5010014, 0x00260f0f    ; 07b70: v_cndmask_b32_e64 v20, v15, v7, s9
    dd 0xd5010008, 0x001a1d13    ; 07b78: v_cndmask_b32_e64 v8, v19, v14, s6
    dd 0xd501000f, 0x002a0f0f    ; 07b80: v_cndmask_b32_e64 v15, v15, v7, s10
    dd 0xbf8701a4    ; 07b88: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xcf24910e, 0x06130103, 0x0506090e    ; 07b8c: v_dual_cndmask_b32 v14, v14, v19, s6 :: v_dual_cndmask_b32 v5, v3, v9, s6
    dd 0xd5010007, 0x001a0709    ; 07b98: v_cndmask_b32_e64 v7, v9, v3, s6
    dd 0xcf249114, 0x060f010f, 0x0f061409    ; 07ba0: v_dual_cndmask_b32 v9, v20, v15, s6 :: v_dual_cndmask_b32 v15, v15, v20, s6
    dd 0xbf880f9f    ; 07bac: s_wait_alu depctr_va_vdst(0)
    dd 0xd9340140, 0x0000040d    ; 07bb0: ds_store_b64 v13, v[4:5] offset:320
    dd 0xd9340140, 0x00000611    ; 07bb8: ds_store_b64 v17, v[6:7] offset:320
    dd 0xd9340140, 0x00000810    ; 07bc0: ds_store_b64 v16, v[8:9] offset:320
    dd 0xd9340140, 0x00000e12    ; 07bc8: ds_store_b64 v18, v[14:15] offset:320
    dd 0x917e1f7e    ; 07bd0: s_and_not1_b32 exec_lo, exec_lo, s31
    dd 0xbfa6ff81    ; 07bd4: s_cbranch_execnz 65409
    dd 0xbfa0ff24    ; 07bd8: s_branch 65316
    dd 0xbfc60000    ; 07bdc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07be0: s_barrier_signal -1
    dd 0xbf88ff83    ; 07be4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e043a80    ; 07be8: v_mov_b64_e32 v[2:3], 0
    dd 0x7e083a80    ; 07bec: v_mov_b64_e32 v[4:5], 0
    dd 0x8b6a0e7e    ; 07bf0: s_and_b32 vcc_lo, exec_lo, s14
    dd 0xbf94ffff    ; 07bf4: s_barrier_wait 0xffff
    dd 0xbfa30003    ; 07bf8: s_cbranch_vccz 3
    dd 0xbf880f9f    ; 07bfc: s_wait_alu depctr_va_vdst(0)
    dd 0xd9d80140, 0x0400000b    ; 07c00: ds_load_b64 v[4:5], v11 offset:320
    dd 0x8b067e0e    ; 07c08: s_and_b32 s6, s14, exec_lo
    dd 0xbfa10003    ; 07c0c: s_cbranch_scc0 3
    dd 0xbf881f9f    ; 07c10: s_wait_alu depctr_va_vdst(1)
    dd 0xd9d80240, 0x0200000b    ; 07c14: ds_load_b64 v[2:3], v11 offset:576
    dd 0xbfc60000    ; 07c1c: s_wait_dscnt 0x0
    dd 0x7cb20504    ; 07c20: v_cmp_lt_u64_e32 vcc_lo, v[4:5], v[2:3]
    dd 0xd45c0006, 0x02020504    ; 07c24: v_cmp_gt_u64_e64 s6, v[4:5], v[2:3]
    dd 0xbf88ff83    ; 07c2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700c1    ; 07c30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xcf249102, 0x6a040102, 0x04060406    ; 07c34: v_dual_cndmask_b32 v6, v2, v4, vcc_lo :: v_dual_cndmask_b32 v4, v2, v4, s6
    dd 0xcf249103, 0x6a050103, 0x05060507    ; 07c40: v_dual_cndmask_b32 v7, v3, v5, vcc_lo :: v_dual_cndmask_b32 v5, v3, v5, s6
    dd 0x8b060f11    ; 07c4c: s_and_b32 s6, s17, s15
    dd 0x986a80c1    ; 07c50: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca520d04, 0x02020f05    ; 07c54: v_dual_cndmask_b32 v2, v4, v6 :: v_dual_cndmask_b32 v3, v5, v7
    dd 0xca520b07, 0x05040906    ; 07c5c: v_dual_cndmask_b32 v5, v7, v5 :: v_dual_cndmask_b32 v4, v6, v4
    dd 0xbf880f9f    ; 07c64: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000247    ; 07c68: ds_bpermute_b32 v6, v71, v2
    dd 0xdacc0000, 0x07000347    ; 07c70: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x09000547    ; 07c78: ds_bpermute_b32 v9, v71, v5
    dd 0xdacc0000, 0x08000447    ; 07c80: ds_bpermute_b32 v8, v71, v4
    dd 0xbfc60002    ; 07c88: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07c8c: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07c94: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07c9c: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07ca0: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07ca8: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8f    ; 07cb0: s_wait_alu depctr_vm_vsrc(3)
    dd 0xbf870193    ; 07cb4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020d    ; 07cb8: v_dual_cndmask_b32 v13, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0e060306    ; 07cc4: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v14, v7, v3, s6
    dd 0xbf88ff83    ; 07cd0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07cd4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07cd8: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07ce4: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a03    ; 07cf0: s_xor_b32 s6, s3, vcc_lo
    dd 0xbf870482    ; 07cf4: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060e0102, 0x02060d03    ; 07cf8: v_dual_cndmask_b32 v3, v3, v14, s6 :: v_dual_cndmask_b32 v2, v2, v13, s6
    dd 0xbf870002    ; 07d04: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x06070104, 0x04060605    ; 07d08: v_dual_cndmask_b32 v5, v5, v7, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 07d14: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000348    ; 07d18: ds_bpermute_b32 v7, v72, v3
    dd 0xdacc0000, 0x06000248    ; 07d20: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x09000548    ; 07d28: ds_bpermute_b32 v9, v72, v5
    dd 0xdacc0000, 0x08000448    ; 07d30: ds_bpermute_b32 v8, v72, v4
    dd 0xbfc60002    ; 07d38: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07d3c: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07d44: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07d4c: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07d50: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07d58: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07d60: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07d64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020d    ; 07d68: v_dual_cndmask_b32 v13, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0e060306    ; 07d74: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v14, v7, v3, s6
    dd 0xbf88ff83    ; 07d80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07d84: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07d88: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07d94: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a02    ; 07da0: s_xor_b32 s6, s2, vcc_lo
    dd 0xbf870482    ; 07da4: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060e0102, 0x02060d03    ; 07da8: v_dual_cndmask_b32 v3, v3, v14, s6 :: v_dual_cndmask_b32 v2, v2, v13, s6
    dd 0xbf870002    ; 07db4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x06070104, 0x04060605    ; 07db8: v_dual_cndmask_b32 v5, v5, v7, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 07dc4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000349    ; 07dc8: ds_bpermute_b32 v7, v73, v3
    dd 0xdacc0000, 0x06000249    ; 07dd0: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x09000549    ; 07dd8: ds_bpermute_b32 v9, v73, v5
    dd 0xdacc0000, 0x08000449    ; 07de0: ds_bpermute_b32 v8, v73, v4
    dd 0xbfc60002    ; 07de8: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07dec: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07df4: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07dfc: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07e00: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07e08: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07e10: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07e14: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020d    ; 07e18: v_dual_cndmask_b32 v13, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0e060306    ; 07e24: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v14, v7, v3, s6
    dd 0xbf88ff83    ; 07e30: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07e34: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07e38: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07e44: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a01    ; 07e50: s_xor_b32 s6, s1, vcc_lo
    dd 0xbf870482    ; 07e54: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060e0102, 0x02060d03    ; 07e58: v_dual_cndmask_b32 v3, v3, v14, s6 :: v_dual_cndmask_b32 v2, v2, v13, s6
    dd 0xbf870002    ; 07e64: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x06070104, 0x04060605    ; 07e68: v_dual_cndmask_b32 v5, v5, v7, s6 :: v_dual_cndmask_b32 v4, v4, v6, s6
    dd 0xbf880f9f    ; 07e74: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700034a    ; 07e78: ds_bpermute_b32 v7, v74, v3
    dd 0xdacc0000, 0x0600024a    ; 07e80: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0900054a    ; 07e88: ds_bpermute_b32 v9, v74, v5
    dd 0xdacc0000, 0x0800044a    ; 07e90: ds_bpermute_b32 v8, v74, v4
    dd 0xbfc60002    ; 07e98: s_wait_dscnt 0x2
    dd 0xd4590006, 0x02020d02    ; 07e9c: v_cmp_lt_u64_e64 s6, v[2:3], v[6:7]
    dd 0xd45c0007, 0x02020d02    ; 07ea4: v_cmp_gt_u64_e64 s7, v[2:3], v[6:7]
    dd 0xbfc60000    ; 07eac: s_wait_dscnt 0x0
    dd 0xd4590008, 0x02021104    ; 07eb0: v_cmp_lt_u64_e64 s8, v[4:5], v[8:9]
    dd 0xd45c0009, 0x02021104    ; 07eb8: v_cmp_gt_u64_e64 s9, v[4:5], v[8:9]
    dd 0xbf88ff8b    ; 07ec0: s_wait_alu depctr_vm_vsrc(2)
    dd 0xbf870193    ; 07ec4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249106, 0x06020106, 0x0207020d    ; 07ec8: v_dual_cndmask_b32 v13, v6, v2, s6 :: v_dual_cndmask_b32 v2, v6, v2, s7
    dd 0xcf249108, 0x08040107, 0x0e060306    ; 07ed4: v_dual_cndmask_b32 v6, v8, v4, s8 :: v_dual_cndmask_b32 v14, v7, v3, s6
    dd 0xbf88ff83    ; 07ee0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870003    ; 07ee4: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249107, 0x07030108, 0x04090403    ; 07ee8: v_dual_cndmask_b32 v3, v7, v3, s7 :: v_dual_cndmask_b32 v4, v8, v4, s9
    dd 0xcf249109, 0x08050109, 0x05090507    ; 07ef4: v_dual_cndmask_b32 v7, v9, v5, s8 :: v_dual_cndmask_b32 v5, v9, v5, s9
    dd 0x8d066a00    ; 07f00: s_xor_b32 s6, s0, vcc_lo
    dd 0xbf870482    ; 07f04: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf249103, 0x060e0102, 0x02060d03    ; 07f08: v_dual_cndmask_b32 v3, v3, v14, s6 :: v_dual_cndmask_b32 v2, v2, v13, s6
    dd 0xbf870002    ; 07f14: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249104, 0x06060105, 0x07060706    ; 07f18: v_dual_cndmask_b32 v6, v4, v6, s6 :: v_dual_cndmask_b32 v7, v5, v7, s6
    dd 0x8b067e0e    ; 07f24: s_and_b32 s6, s14, exec_lo
    dd 0xbf880f9f    ; 07f28: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0500034b    ; 07f2c: ds_bpermute_b32 v5, v75, v3
    dd 0xdacc0000, 0x0400024b    ; 07f34: ds_bpermute_b32 v4, v75, v2
    dd 0xdacc0000, 0x0800064b    ; 07f3c: ds_bpermute_b32 v8, v75, v6
    dd 0xdacc0000, 0x0900074b    ; 07f44: ds_bpermute_b32 v9, v75, v7
    dd 0xbfa1fe41    ; 07f4c: s_cbranch_scc0 65089
    dd 0xbfc60000    ; 07f50: s_wait_dscnt 0x0
    dd 0xd4590006, 0x02021106    ; 07f54: v_cmp_lt_u64_e64 s6, v[6:7], v[8:9]
    dd 0xd45c0007, 0x02021106    ; 07f5c: v_cmp_gt_u64_e64 s7, v[6:7], v[8:9]
    dd 0xd4590008, 0x02020902    ; 07f64: v_cmp_lt_u64_e64 s8, v[2:3], v[4:5]
    dd 0xd45c0009, 0x02020902    ; 07f6c: v_cmp_gt_u64_e64 s9, v[2:3], v[4:5]
    dd 0x8d6a046a    ; 07f74: s_xor_b32 vcc_lo, vcc_lo, s4
    dd 0xbf88ff83    ; 07f78: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249109, 0x06070109, 0x0707070d    ; 07f7c: v_dual_cndmask_b32 v13, v9, v7, s6 :: v_dual_cndmask_b32 v7, v9, v7, s7
    dd 0xcf249108, 0x06060108, 0x06070609    ; 07f88: v_dual_cndmask_b32 v9, v8, v6, s6 :: v_dual_cndmask_b32 v6, v8, v6, s7
    dd 0xcf249105, 0x08030104, 0x0e080208    ; 07f94: v_dual_cndmask_b32 v8, v5, v3, s8 :: v_dual_cndmask_b32 v14, v4, v2, s8
    dd 0xcf249105, 0x09030104, 0x04090205    ; 07fa0: v_dual_cndmask_b32 v5, v5, v3, s9 :: v_dual_cndmask_b32 v4, v4, v2, s9
    dd 0xbf870114    ; 07fac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x02061b07    ; 07fb0: v_cndmask_b32_e32 v3, v7, v13, vcc_lo
    dd 0xca521306, 0x02041105    ; 07fb4: v_dual_cndmask_b32 v2, v6, v9 :: v_dual_cndmask_b32 v5, v5, v8
    dd 0xbf870003    ; 07fbc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02081d04    ; 07fc0: v_cndmask_b32_e32 v4, v4, v14, vcc_lo
    dd 0xbf880f9f    ; 07fc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9384828, 0x0002040b    ; 07fc8: ds_store_2addr_b64 v11, v[4:5], v[2:3] offset0:40 offset1:72
    dd 0xbfa0fe20    ; 07fd0: s_branch 65056
    dd 0xbfc60000    ; 07fd4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07fd8: s_barrier_signal -1
    dd 0xbe80007e    ; 07fdc: s_mov_b32 s0, exec_lo
    dd 0xbf94ffff    ; 07fe0: s_barrier_wait 0xffff
    dd 0x7d98000b    ; 07fe4: v_cmpx_gt_u32_e32 s11, v0
    dd 0xbfa50019    ; 07fe8: s_cbranch_execz 25
    dd 0xd6460001, 0x0405040d    ; 07fec: v_lshl_add_u32 v1, s13, 2, v1
    dd 0xbf88ff83    ; 07ff4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e040300    ; 07ff8: v_mov_b32_e32 v2, v0
    dd 0xbe810080    ; 07ffc: s_mov_b32 s1, 0
    dd 0xd8d80140, 0x0300000a    ; 08000: ds_load_b32 v3, v10 offset:320
    dd 0x4a0404ff, 0x00000100    ; 08008: v_add_nc_u32_e32 v2, 0x100, v2
    dd 0xbf88ff83    ; 08010: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1414ff, 0x00000800    ; 08014: v_add_nc_u32_e32 v10, 0x800, v10
    dd 0xbf870002    ; 0801c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7c96040b    ; 08020: v_cmp_le_u32_e32 vcc_lo, s11, v2
    dd 0x8c01016a    ; 08024: s_or_b32 s1, vcc_lo, s1
    dd 0xbfc60000    ; 08028: s_wait_dscnt 0x0
    dd 0x7e066f03    ; 0802c: v_not_b32_e32 v3, v3
    dd 0xbf880f9f    ; 08030: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000301    ; 08034: ds_store_b32 v1, v3 offset:4416
    dd 0xbf88ff83    ; 0803c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0202ff, 0x00000400    ; 08040: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0x917e017e    ; 08048: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa6ffec    ; 0804c: s_cbranch_execnz 65516
    dd 0x8c7e007e    ; 08050: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 08054: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08058: s_barrier_signal -1
    dd 0x7e040500    ; 0805c: v_readfirstlane_b32 s2, v0
    dd 0x851e873d    ; 08060: s_lshr_b32 s30, s61, 7
    dd 0xbea40080    ; 08064: s_mov_b32 s36, 0
    dd 0x8100871e    ; 08068: s_add_co_i32 s0, s30, 7
    dd 0x851f8502    ; 0806c: s_lshr_b32 s31, s2, 5
    dd 0x85228300    ; 08070: s_lshr_b32 s34, s0, 3
    dd 0x9823c180    ; 08074: s_cselect_b32 s35, 0, -1
    dd 0xbf870009    ; 08078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a237e    ; 0807c: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbf94ffff    ; 08080: s_barrier_wait 0xffff
    dd 0xbfa403c2    ; 08084: s_cbranch_vccnz 962
    dd 0xbf88ff83    ; 08088: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020088    ; 0808c: v_and_b32_e32 v1, 8, v0
    dd 0x36040084    ; 08090: v_and_b32_e32 v2, 4, v0
    dd 0x36060082    ; 08094: v_and_b32_e32 v3, 2, v0
    dd 0x7c928a8f    ; 08098: v_cmp_lt_u32_e32 vcc_lo, 15, v69
    dd 0xbf0c8502    ; 0809c: s_bitcmp0_b32 s2, 5
    dd 0xd44d0000, 0x02020280    ; 080a0: v_cmp_ne_u32_e64 s0, 0, v1
    dd 0x36020081    ; 080a8: v_and_b32_e32 v1, 1, v0
    dd 0xd44a0013, 0x02020480    ; 080ac: v_cmp_eq_u32_e64 s19, 0, v2
    dd 0xd44d0001, 0x02020480    ; 080b4: v_cmp_ne_u32_e64 s1, 0, v2
    dd 0xd44a0014, 0x02020680    ; 080bc: v_cmp_eq_u32_e64 s20, 0, v3
    dd 0xd44d0002, 0x02020680    ; 080c4: v_cmp_ne_u32_e64 s2, 0, v3
    dd 0xd44a0004, 0x02020281    ; 080cc: v_cmp_eq_u32_e64 s4, 1, v1
    dd 0xd44a0007, 0x02020280    ; 080d4: v_cmp_eq_u32_e64 s7, 0, v1
    dd 0x36020090    ; 080dc: v_and_b32_e32 v1, 16, v0
    dd 0x980380c1    ; 080e0: s_cselect_b32 s3, -1, 0
    dd 0x8d0c1401    ; 080e4: s_xor_b32 s12, s1, s20
    dd 0x8d05036a    ; 080e8: s_xor_b32 s5, vcc_lo, s3
    dd 0x8d060300    ; 080ec: s_xor_b32 s6, s0, s3
    dd 0xd44d000d, 0x02020280    ; 080f0: v_cmp_ne_u32_e64 s13, 0, v1
    dd 0x8d080301    ; 080f8: s_xor_b32 s8, s1, s3
    dd 0x8d090302    ; 080fc: s_xor_b32 s9, s2, s3
    dd 0x8d0a0403    ; 08100: s_xor_b32 s10, s3, s4
    dd 0x8d0b0702    ; 08104: s_xor_b32 s11, s2, s7
    dd 0x8d0e0701    ; 08108: s_xor_b32 s14, s1, s7
    dd 0x8d0f1300    ; 0810c: s_xor_b32 s15, s0, s19
    dd 0x8d101400    ; 08110: s_xor_b32 s16, s0, s20
    dd 0x8d110700    ; 08114: s_xor_b32 s17, s0, s7
    dd 0x8d120d00    ; 08118: s_xor_b32 s18, s0, s13
    dd 0x8d13130d    ; 0811c: s_xor_b32 s19, s13, s19
    dd 0x8d14140d    ; 08120: s_xor_b32 s20, s13, s20
    dd 0x8d15070d    ; 08124: s_xor_b32 s21, s13, s7
    dd 0xbfa00004    ; 08128: s_branch 4
    dd 0x81248124    ; 0812c: s_add_co_i32 s36, s36, 1
    dd 0xbf870009    ; 08130: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf062224    ; 08134: s_cmp_eq_u32 s36, s34
    dd 0xbfa20395    ; 08138: s_cbranch_scc1 917
    dd 0x84258324    ; 0813c: s_lshl_b32 s37, s36, 3
    dd 0xbf88ff83    ; 08140: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x03020080    ; 08144: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v2, 0
    dd 0x8c261f25    ; 0814c: s_or_b32 s38, s37, s31
    dd 0xbf870009    ; 08150: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a1e26    ; 08154: s_cmp_lt_u32 s38, s30
    dd 0x982580c1    ; 08158: s_cselect_b32 s37, -1, 0
    dd 0x84278726    ; 0815c: s_lshl_b32 s39, s38, 7
    dd 0xbf091e26    ; 08160: s_cmp_ge_u32 s38, s30
    dd 0xd6460001, 0x05190427    ; 08164: v_lshl_add_u32 v1, s39, 2, v70
    dd 0xbfa10375    ; 0816c: s_cbranch_scc0 885
    dd 0x8b267e25    ; 08170: s_and_b32 s38, s37, exec_lo
    dd 0xbfa20378    ; 08174: s_cbranch_scc1 888
    dd 0xbfc60003    ; 08178: s_wait_dscnt 0x3
    dd 0xca100080, 0x05040080    ; 0817c: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v4, 0
    dd 0x8b267e25    ; 08184: s_and_b32 s38, s37, exec_lo
    dd 0xbfa2037b    ; 08188: s_cbranch_scc1 891
    dd 0x8b267e25    ; 0818c: s_and_b32 s38, s37, exec_lo
    dd 0xbfa10003    ; 08190: s_cbranch_scc0 3
    dd 0xbf880f9f    ; 08194: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d812c0, 0x05000001    ; 08198: ds_load_b32 v5, v1 offset:4800
    dd 0xbfc60000    ; 081a0: s_wait_dscnt 0x0
    dd 0xbf882f9f    ; 081a4: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x0600024b    ; 081a8: ds_bpermute_b32 v6, v75, v2
    dd 0xbf880f9f    ; 081b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700054b    ; 081b4: ds_bpermute_b32 v7, v75, v5
    dd 0xdacc0000, 0x0800044b    ; 081bc: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900034b    ; 081c4: ds_bpermute_b32 v9, v75, v3
    dd 0x8b257e25    ; 081cc: s_and_b32 s37, s37, exec_lo
    dd 0xbfc60003    ; 081d0: s_wait_dscnt 0x3
    dd 0x26140d02    ; 081d4: v_min_u32_e32 v10, v2, v6
    dd 0xbfc60002    ; 081d8: s_wait_dscnt 0x2
    dd 0x26160f05    ; 081dc: v_min_u32_e32 v11, v5, v7
    dd 0xbf88ff8b    ; 081e0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x280a0f05    ; 081e4: v_max_u32_e32 v5, v5, v7
    dd 0xbfc60001    ; 081e8: s_wait_dscnt 0x1
    dd 0x260e1104    ; 081ec: v_min_u32_e32 v7, v4, v8
    dd 0xbf88ff87    ; 081f0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28081104    ; 081f4: v_max_u32_e32 v4, v4, v8
    dd 0xbfc60000    ; 081f8: s_wait_dscnt 0x0
    dd 0x26101303    ; 081fc: v_min_u32_e32 v8, v3, v9
    dd 0xbf88ff83    ; 08200: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061303    ; 08204: v_max_u32_e32 v3, v3, v9
    dd 0x28040d02    ; 08208: v_max_u32_e32 v2, v2, v6
    dd 0xd5010005, 0x002e1705    ; 0820c: v_cndmask_b32_e64 v5, v5, v11, s11
    dd 0xbf870193    ; 08214: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249104, 0x0b070103, 0x030b0804    ; 08218: v_dual_cndmask_b32 v4, v4, v7, s11 :: v_dual_cndmask_b32 v3, v3, v8, s11
    dd 0xd5010002, 0x002e1502    ; 08224: v_cndmask_b32_e64 v2, v2, v10, s11
    dd 0xbf882f9f    ; 0822c: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x0600054a    ; 08230: ds_bpermute_b32 v6, v74, v5
    dd 0xbf881f9f    ; 08238: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0700044a    ; 0823c: ds_bpermute_b32 v7, v74, v4
    dd 0xdacc0000, 0x0800034a    ; 08244: ds_bpermute_b32 v8, v74, v3
    dd 0xbf880f9f    ; 0824c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0900024a    ; 08250: ds_bpermute_b32 v9, v74, v2
    dd 0xbfc60003    ; 08258: s_wait_dscnt 0x3
    dd 0x26140d05    ; 0825c: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08260: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08264: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08268: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 0826c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 08270: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 08274: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08278: s_wait_dscnt 0x1
    dd 0x260e1103    ; 0827c: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08280: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 08284: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08288: s_wait_dscnt 0x0
    dd 0x26101302    ; 0828c: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 08290: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 08294: v_max_u32_e32 v2, v2, v9
    dd 0xd5010005, 0x00321505    ; 08298: v_cndmask_b32_e64 v5, v5, v10, s12
    dd 0xcf249104, 0x0c060103, 0x030c0704    ; 082a0: v_dual_cndmask_b32 v4, v4, v6, s12 :: v_dual_cndmask_b32 v3, v3, v7, s12
    dd 0xbf870003    ; 082ac: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x00321102    ; 082b0: v_cndmask_b32_e64 v2, v2, v8, s12
    dd 0xbf881f9f    ; 082b8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600054b    ; 082bc: ds_bpermute_b32 v6, v75, v5
    dd 0xdacc0000, 0x0700044b    ; 082c4: ds_bpermute_b32 v7, v75, v4
    dd 0xbf880f9f    ; 082cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800034b    ; 082d0: ds_bpermute_b32 v8, v75, v3
    dd 0xdacc0000, 0x0900024b    ; 082d8: ds_bpermute_b32 v9, v75, v2
    dd 0xbfc60003    ; 082e0: s_wait_dscnt 0x3
    dd 0x26140d05    ; 082e4: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 082e8: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 082ec: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 082f0: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 082f4: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 082f8: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 082fc: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08300: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08304: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08308: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 0830c: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08310: s_wait_dscnt 0x0
    dd 0x26101302    ; 08314: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 08318: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 0831c: v_max_u32_e32 v2, v2, v9
    dd 0xd5010005, 0x003a1505    ; 08320: v_cndmask_b32_e64 v5, v5, v10, s14
    dd 0xcf249104, 0x0e060103, 0x030e0704    ; 08328: v_dual_cndmask_b32 v4, v4, v6, s14 :: v_dual_cndmask_b32 v3, v3, v7, s14
    dd 0xbf870003    ; 08334: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x003a1102    ; 08338: v_cndmask_b32_e64 v2, v2, v8, s14
    dd 0xbf881f9f    ; 08340: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000549    ; 08344: ds_bpermute_b32 v6, v73, v5
    dd 0xdacc0000, 0x07000449    ; 0834c: ds_bpermute_b32 v7, v73, v4
    dd 0xbf880f9f    ; 08354: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000349    ; 08358: ds_bpermute_b32 v8, v73, v3
    dd 0xdacc0000, 0x09000249    ; 08360: ds_bpermute_b32 v9, v73, v2
    dd 0xbfc60003    ; 08368: s_wait_dscnt 0x3
    dd 0x26140d05    ; 0836c: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08370: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08374: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08378: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 0837c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 08380: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 08384: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08388: s_wait_dscnt 0x1
    dd 0x260e1103    ; 0838c: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08390: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 08394: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08398: s_wait_dscnt 0x0
    dd 0x26101302    ; 0839c: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 083a0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 083a4: v_max_u32_e32 v2, v2, v9
    dd 0xd5010005, 0x003e1505    ; 083a8: v_cndmask_b32_e64 v5, v5, v10, s15
    dd 0xcf249104, 0x0f060103, 0x030f0704    ; 083b0: v_dual_cndmask_b32 v4, v4, v6, s15 :: v_dual_cndmask_b32 v3, v3, v7, s15
    dd 0xbf870003    ; 083bc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x003e1102    ; 083c0: v_cndmask_b32_e64 v2, v2, v8, s15
    dd 0xbf881f9f    ; 083c8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600054a    ; 083cc: ds_bpermute_b32 v6, v74, v5
    dd 0xdacc0000, 0x0700044a    ; 083d4: ds_bpermute_b32 v7, v74, v4
    dd 0xbf880f9f    ; 083dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800034a    ; 083e0: ds_bpermute_b32 v8, v74, v3
    dd 0xdacc0000, 0x0900024a    ; 083e8: ds_bpermute_b32 v9, v74, v2
    dd 0xbfc60003    ; 083f0: s_wait_dscnt 0x3
    dd 0x26140d05    ; 083f4: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 083f8: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 083fc: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08400: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 08404: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 08408: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 0840c: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08410: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08414: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08418: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 0841c: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08420: s_wait_dscnt 0x0
    dd 0x26101302    ; 08424: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 08428: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 0842c: v_max_u32_e32 v2, v2, v9
    dd 0xd5010005, 0x00421505    ; 08430: v_cndmask_b32_e64 v5, v5, v10, s16
    dd 0xcf249104, 0x10060103, 0x03100704    ; 08438: v_dual_cndmask_b32 v4, v4, v6, s16 :: v_dual_cndmask_b32 v3, v3, v7, s16
    dd 0xbf870003    ; 08444: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x00421102    ; 08448: v_cndmask_b32_e64 v2, v2, v8, s16
    dd 0xbf881f9f    ; 08450: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600054b    ; 08454: ds_bpermute_b32 v6, v75, v5
    dd 0xdacc0000, 0x0700044b    ; 0845c: ds_bpermute_b32 v7, v75, v4
    dd 0xbf880f9f    ; 08464: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800034b    ; 08468: ds_bpermute_b32 v8, v75, v3
    dd 0xdacc0000, 0x0900024b    ; 08470: ds_bpermute_b32 v9, v75, v2
    dd 0xbfc60003    ; 08478: s_wait_dscnt 0x3
    dd 0x26140d05    ; 0847c: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08480: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08484: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08488: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 0848c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 08490: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 08494: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08498: s_wait_dscnt 0x1
    dd 0x260e1103    ; 0849c: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 084a0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 084a4: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 084a8: s_wait_dscnt 0x0
    dd 0x26101302    ; 084ac: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 084b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 084b4: v_max_u32_e32 v2, v2, v9
    dd 0xd5010005, 0x00461505    ; 084b8: v_cndmask_b32_e64 v5, v5, v10, s17
    dd 0xcf249104, 0x11060103, 0x03110704    ; 084c0: v_dual_cndmask_b32 v4, v4, v6, s17 :: v_dual_cndmask_b32 v3, v3, v7, s17
    dd 0xbf870003    ; 084cc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x00461102    ; 084d0: v_cndmask_b32_e64 v2, v2, v8, s17
    dd 0xbf881f9f    ; 084d8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000548    ; 084dc: ds_bpermute_b32 v6, v72, v5
    dd 0xdacc0000, 0x07000448    ; 084e4: ds_bpermute_b32 v7, v72, v4
    dd 0xbf880f9f    ; 084ec: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000348    ; 084f0: ds_bpermute_b32 v8, v72, v3
    dd 0xdacc0000, 0x09000248    ; 084f8: ds_bpermute_b32 v9, v72, v2
    dd 0xbfc60003    ; 08500: s_wait_dscnt 0x3
    dd 0x26140d05    ; 08504: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08508: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 0850c: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08510: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 08514: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 08518: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 0851c: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08520: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08524: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08528: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 0852c: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08530: s_wait_dscnt 0x0
    dd 0x26101302    ; 08534: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 08538: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 0853c: v_max_u32_e32 v2, v2, v9
    dd 0xd5010005, 0x004a0b0a    ; 08540: v_cndmask_b32_e64 v5, v10, v5, s18
    dd 0xcf249106, 0x12040107, 0x03120304    ; 08548: v_dual_cndmask_b32 v4, v6, v4, s18 :: v_dual_cndmask_b32 v3, v7, v3, s18
    dd 0xbf870003    ; 08554: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x004a0508    ; 08558: v_cndmask_b32_e64 v2, v8, v2, s18
    dd 0xbf881f9f    ; 08560: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000549    ; 08564: ds_bpermute_b32 v6, v73, v5
    dd 0xdacc0000, 0x07000449    ; 0856c: ds_bpermute_b32 v7, v73, v4
    dd 0xbf880f9f    ; 08574: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000349    ; 08578: ds_bpermute_b32 v8, v73, v3
    dd 0xdacc0000, 0x09000249    ; 08580: ds_bpermute_b32 v9, v73, v2
    dd 0xbfc60003    ; 08588: s_wait_dscnt 0x3
    dd 0x26140d05    ; 0858c: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08590: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08594: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08598: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 0859c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 085a0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 085a4: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 085a8: s_wait_dscnt 0x1
    dd 0x260e1103    ; 085ac: v_min_u32_e32 v7, v3, v8
    dd 0xbfc60000    ; 085b0: s_wait_dscnt 0x0
    dd 0x26161302    ; 085b4: v_min_u32_e32 v11, v2, v9
    dd 0xbf88ff83    ; 085b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 085bc: v_max_u32_e32 v2, v2, v9
    dd 0x28061103    ; 085c0: v_max_u32_e32 v3, v3, v8
    dd 0xd5010005, 0x004e1505    ; 085c4: v_cndmask_b32_e64 v5, v5, v10, s19
    dd 0xbf870193    ; 085cc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249104, 0x13060102, 0x02130b04    ; 085d0: v_dual_cndmask_b32 v4, v4, v6, s19 :: v_dual_cndmask_b32 v2, v2, v11, s19
    dd 0xd5010003, 0x004e0f03    ; 085dc: v_cndmask_b32_e64 v3, v3, v7, s19
    dd 0xbf881f9f    ; 085e4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600054a    ; 085e8: ds_bpermute_b32 v6, v74, v5
    dd 0xbf880f9f    ; 085f0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0700044a    ; 085f4: ds_bpermute_b32 v7, v74, v4
    dd 0xdacc0000, 0x0800024a    ; 085fc: ds_bpermute_b32 v8, v74, v2
    dd 0xdacc0000, 0x0900034a    ; 08604: ds_bpermute_b32 v9, v74, v3
    dd 0xbfc60003    ; 0860c: s_wait_dscnt 0x3
    dd 0x26140d05    ; 08610: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08614: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08618: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 0861c: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 08620: v_min_u32_e32 v6, v4, v7
    dd 0xbfc60001    ; 08624: s_wait_dscnt 0x1
    dd 0x26161102    ; 08628: v_min_u32_e32 v11, v2, v8
    dd 0xbf88ff87    ; 0862c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28041102    ; 08630: v_max_u32_e32 v2, v2, v8
    dd 0xbfc60000    ; 08634: s_wait_dscnt 0x0
    dd 0x26101303    ; 08638: v_min_u32_e32 v8, v3, v9
    dd 0xbf88ff83    ; 0863c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28061303    ; 08640: v_max_u32_e32 v3, v3, v9
    dd 0x28080f04    ; 08644: v_max_u32_e32 v4, v4, v7
    dd 0xcf249105, 0x140a0102, 0x02140b05    ; 08648: v_dual_cndmask_b32 v5, v5, v10, s20 :: v_dual_cndmask_b32 v2, v2, v11, s20
    dd 0xbf870002    ; 08654: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249103, 0x14080104, 0x04140603    ; 08658: v_dual_cndmask_b32 v3, v3, v8, s20 :: v_dual_cndmask_b32 v4, v4, v6, s20
    dd 0xbf880f9f    ; 08664: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0600054b    ; 08668: ds_bpermute_b32 v6, v75, v5
    dd 0xdacc0000, 0x0700024b    ; 08670: ds_bpermute_b32 v7, v75, v2
    dd 0xdacc0000, 0x0800034b    ; 08678: ds_bpermute_b32 v8, v75, v3
    dd 0xdacc0000, 0x0900044b    ; 08680: ds_bpermute_b32 v9, v75, v4
    dd 0xbfc60003    ; 08688: s_wait_dscnt 0x3
    dd 0x26140d05    ; 0868c: v_min_u32_e32 v10, v5, v6
    dd 0xbfc60002    ; 08690: s_wait_dscnt 0x2
    dd 0x26160f02    ; 08694: v_min_u32_e32 v11, v2, v7
    dd 0xbf88ff8b    ; 08698: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040f02    ; 0869c: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60001    ; 086a0: s_wait_dscnt 0x1
    dd 0x260e1103    ; 086a4: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 086a8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 086ac: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 086b0: s_wait_dscnt 0x0
    dd 0x26101304    ; 086b4: v_min_u32_e32 v8, v4, v9
    dd 0xbf88ff83    ; 086b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28081304    ; 086bc: v_max_u32_e32 v4, v4, v9
    dd 0x280a0d05    ; 086c0: v_max_u32_e32 v5, v5, v6
    dd 0xd5010002, 0x00561702    ; 086c4: v_cndmask_b32_e64 v2, v2, v11, s21
    dd 0xbf870193    ; 086cc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249103, 0x15070104, 0x04150803    ; 086d0: v_dual_cndmask_b32 v3, v3, v7, s21 :: v_dual_cndmask_b32 v4, v4, v8, s21
    dd 0xd5010005, 0x00561505    ; 086dc: v_cndmask_b32_e64 v5, v5, v10, s21
    dd 0xbf882f9f    ; 086e4: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x06000247    ; 086e8: ds_bpermute_b32 v6, v71, v2
    dd 0xbf881f9f    ; 086f0: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x07000347    ; 086f4: ds_bpermute_b32 v7, v71, v3
    dd 0xdacc0000, 0x08000447    ; 086fc: ds_bpermute_b32 v8, v71, v4
    dd 0xbf880f9f    ; 08704: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x09000547    ; 08708: ds_bpermute_b32 v9, v71, v5
    dd 0xbfc60003    ; 08710: s_wait_dscnt 0x3
    dd 0x26140d02    ; 08714: v_min_u32_e32 v10, v2, v6
    dd 0xbf88ff8f    ; 08718: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040d02    ; 0871c: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60002    ; 08720: s_wait_dscnt 0x2
    dd 0x280c0f03    ; 08724: v_max_u32_e32 v6, v3, v7
    dd 0xbf88ff8b    ; 08728: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26060f03    ; 0872c: v_min_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 08730: s_wait_dscnt 0x1
    dd 0x260e1104    ; 08734: v_min_u32_e32 v7, v4, v8
    dd 0xbf88ff87    ; 08738: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28081104    ; 0873c: v_max_u32_e32 v4, v4, v8
    dd 0xbfc60000    ; 08740: s_wait_dscnt 0x0
    dd 0x28101305    ; 08744: v_max_u32_e32 v8, v5, v9
    dd 0xbf88ff83    ; 08748: s_wait_alu depctr_vm_vsrc(0)
    dd 0x260a1305    ; 0874c: v_min_u32_e32 v5, v5, v9
    dd 0xd5010002, 0x0036050a    ; 08750: v_cndmask_b32_e64 v2, v10, v2, s13
    dd 0xcf249106, 0x0d030107, 0x040d0403    ; 08758: v_dual_cndmask_b32 v3, v6, v3, s13 :: v_dual_cndmask_b32 v4, v7, v4, s13
    dd 0xbf870003    ; 08764: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010005, 0x00360b08    ; 08768: v_cndmask_b32_e64 v5, v8, v5, s13
    dd 0xbf881f9f    ; 08770: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000248    ; 08774: ds_bpermute_b32 v6, v72, v2
    dd 0xdacc0000, 0x07000348    ; 0877c: ds_bpermute_b32 v7, v72, v3
    dd 0xbf880f9f    ; 08784: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000448    ; 08788: ds_bpermute_b32 v8, v72, v4
    dd 0xdacc0000, 0x09000548    ; 08790: ds_bpermute_b32 v9, v72, v5
    dd 0xbfc60003    ; 08798: s_wait_dscnt 0x3
    dd 0x26140d02    ; 0879c: v_min_u32_e32 v10, v2, v6
    dd 0xbf88ff8f    ; 087a0: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040d02    ; 087a4: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60002    ; 087a8: s_wait_dscnt 0x2
    dd 0x280c0f03    ; 087ac: v_max_u32_e32 v6, v3, v7
    dd 0xbf88ff8b    ; 087b0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26060f03    ; 087b4: v_min_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 087b8: s_wait_dscnt 0x1
    dd 0x260e1104    ; 087bc: v_min_u32_e32 v7, v4, v8
    dd 0xbf88ff87    ; 087c0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28081104    ; 087c4: v_max_u32_e32 v4, v4, v8
    dd 0xbfc60000    ; 087c8: s_wait_dscnt 0x0
    dd 0x28101305    ; 087cc: v_max_u32_e32 v8, v5, v9
    dd 0xbf88ff83    ; 087d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x260a1305    ; 087d4: v_min_u32_e32 v5, v5, v9
    dd 0xd5010002, 0x0002050a    ; 087d8: v_cndmask_b32_e64 v2, v10, v2, s0
    dd 0xcf249106, 0x00030107, 0x04000403    ; 087e0: v_dual_cndmask_b32 v3, v6, v3, s0 :: v_dual_cndmask_b32 v4, v7, v4, s0
    dd 0xbf870003    ; 087ec: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010005, 0x00020b08    ; 087f0: v_cndmask_b32_e64 v5, v8, v5, s0
    dd 0xbf881f9f    ; 087f8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000249    ; 087fc: ds_bpermute_b32 v6, v73, v2
    dd 0xdacc0000, 0x07000349    ; 08804: ds_bpermute_b32 v7, v73, v3
    dd 0xbf880f9f    ; 0880c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000449    ; 08810: ds_bpermute_b32 v8, v73, v4
    dd 0xdacc0000, 0x09000549    ; 08818: ds_bpermute_b32 v9, v73, v5
    dd 0xbfc60003    ; 08820: s_wait_dscnt 0x3
    dd 0x26140d02    ; 08824: v_min_u32_e32 v10, v2, v6
    dd 0xbf88ff8f    ; 08828: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040d02    ; 0882c: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60002    ; 08830: s_wait_dscnt 0x2
    dd 0x280c0f03    ; 08834: v_max_u32_e32 v6, v3, v7
    dd 0xbf88ff8b    ; 08838: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26060f03    ; 0883c: v_min_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 08840: s_wait_dscnt 0x1
    dd 0x260e1104    ; 08844: v_min_u32_e32 v7, v4, v8
    dd 0xbf88ff87    ; 08848: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28081104    ; 0884c: v_max_u32_e32 v4, v4, v8
    dd 0xbfc60000    ; 08850: s_wait_dscnt 0x0
    dd 0x28101305    ; 08854: v_max_u32_e32 v8, v5, v9
    dd 0xbf88ff83    ; 08858: s_wait_alu depctr_vm_vsrc(0)
    dd 0x260a1305    ; 0885c: v_min_u32_e32 v5, v5, v9
    dd 0xd5010002, 0x0006050a    ; 08860: v_cndmask_b32_e64 v2, v10, v2, s1
    dd 0xcf249106, 0x01030107, 0x04010403    ; 08868: v_dual_cndmask_b32 v3, v6, v3, s1 :: v_dual_cndmask_b32 v4, v7, v4, s1
    dd 0xbf870003    ; 08874: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010005, 0x00060b08    ; 08878: v_cndmask_b32_e64 v5, v8, v5, s1
    dd 0xbf881f9f    ; 08880: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600024a    ; 08884: ds_bpermute_b32 v6, v74, v2
    dd 0xdacc0000, 0x0700034a    ; 0888c: ds_bpermute_b32 v7, v74, v3
    dd 0xbf880f9f    ; 08894: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800044a    ; 08898: ds_bpermute_b32 v8, v74, v4
    dd 0xdacc0000, 0x0900054a    ; 088a0: ds_bpermute_b32 v9, v74, v5
    dd 0xbfc60003    ; 088a8: s_wait_dscnt 0x3
    dd 0x26140d02    ; 088ac: v_min_u32_e32 v10, v2, v6
    dd 0xbf88ff8f    ; 088b0: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040d02    ; 088b4: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60002    ; 088b8: s_wait_dscnt 0x2
    dd 0x280c0f03    ; 088bc: v_max_u32_e32 v6, v3, v7
    dd 0xbf88ff8b    ; 088c0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26060f03    ; 088c4: v_min_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 088c8: s_wait_dscnt 0x1
    dd 0x260e1104    ; 088cc: v_min_u32_e32 v7, v4, v8
    dd 0xbf88ff87    ; 088d0: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28081104    ; 088d4: v_max_u32_e32 v4, v4, v8
    dd 0xbfc60000    ; 088d8: s_wait_dscnt 0x0
    dd 0x28101305    ; 088dc: v_max_u32_e32 v8, v5, v9
    dd 0xbf88ff83    ; 088e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x260a1305    ; 088e4: v_min_u32_e32 v5, v5, v9
    dd 0xd5010002, 0x000a050a    ; 088e8: v_cndmask_b32_e64 v2, v10, v2, s2
    dd 0xcf249106, 0x02030107, 0x04020403    ; 088f0: v_dual_cndmask_b32 v3, v6, v3, s2 :: v_dual_cndmask_b32 v4, v7, v4, s2
    dd 0xbf870003    ; 088fc: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010005, 0x000a0b08    ; 08900: v_cndmask_b32_e64 v5, v8, v5, s2
    dd 0xbf881f9f    ; 08908: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600024b    ; 0890c: ds_bpermute_b32 v6, v75, v2
    dd 0xdacc0000, 0x0700034b    ; 08914: ds_bpermute_b32 v7, v75, v3
    dd 0xbf880f9f    ; 0891c: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800044b    ; 08920: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0900054b    ; 08928: ds_bpermute_b32 v9, v75, v5
    dd 0xbfc60003    ; 08930: s_wait_dscnt 0x3
    dd 0x26140d02    ; 08934: v_min_u32_e32 v10, v2, v6
    dd 0xbf88ff8f    ; 08938: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28040d02    ; 0893c: v_max_u32_e32 v2, v2, v6
    dd 0xbfc60002    ; 08940: s_wait_dscnt 0x2
    dd 0x280c0f03    ; 08944: v_max_u32_e32 v6, v3, v7
    dd 0xbf88ff8b    ; 08948: s_wait_alu depctr_vm_vsrc(2)
    dd 0x26060f03    ; 0894c: v_min_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 08950: s_wait_dscnt 0x1
    dd 0x260e1104    ; 08954: v_min_u32_e32 v7, v4, v8
    dd 0xbf88ff87    ; 08958: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28081104    ; 0895c: v_max_u32_e32 v4, v4, v8
    dd 0xbfc60000    ; 08960: s_wait_dscnt 0x0
    dd 0x28101305    ; 08964: v_max_u32_e32 v8, v5, v9
    dd 0xbf88ff83    ; 08968: s_wait_alu depctr_vm_vsrc(0)
    dd 0x260a1305    ; 0896c: v_min_u32_e32 v5, v5, v9
    dd 0xd5010002, 0x001e1502    ; 08970: v_cndmask_b32_e64 v2, v2, v10, s7
    dd 0xcf249103, 0x07060104, 0x04070703    ; 08978: v_dual_cndmask_b32 v3, v3, v6, s7 :: v_dual_cndmask_b32 v4, v4, v7, s7
    dd 0xbf870113    ; 08984: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010005, 0x001e1105    ; 08988: v_cndmask_b32_e64 v5, v5, v8, s7
    dd 0x260c0702    ; 08990: v_min_u32_e32 v6, v2, v3
    dd 0x28040702    ; 08994: v_max_u32_e32 v2, v2, v3
    dd 0xbf870003    ; 08998: s_delay_alu instid0(VALU_DEP_3)
    dd 0x28060b04    ; 0899c: v_max_u32_e32 v3, v4, v5
    dd 0x26080b04    ; 089a0: v_min_u32_e32 v4, v4, v5
    dd 0xbf883f9f    ; 089a4: s_wait_alu depctr_va_vdst(3)
    dd 0xdacc0000, 0x07000647    ; 089a8: ds_bpermute_b32 v7, v71, v6
    dd 0xbf880f9f    ; 089b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000247    ; 089b4: ds_bpermute_b32 v5, v71, v2
    dd 0xdacc0000, 0x08000347    ; 089bc: ds_bpermute_b32 v8, v71, v3
    dd 0xdacc0000, 0x09000447    ; 089c4: ds_bpermute_b32 v9, v71, v4
    dd 0xbfc60003    ; 089cc: s_wait_dscnt 0x3
    dd 0x26140f06    ; 089d0: v_min_u32_e32 v10, v6, v7
    dd 0xbf88ff8f    ; 089d4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280c0f06    ; 089d8: v_max_u32_e32 v6, v6, v7
    dd 0xbfc60002    ; 089dc: s_wait_dscnt 0x2
    dd 0x260e0b02    ; 089e0: v_min_u32_e32 v7, v2, v5
    dd 0xbf88ff8b    ; 089e4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040b02    ; 089e8: v_max_u32_e32 v2, v2, v5
    dd 0xbfc60001    ; 089ec: s_wait_dscnt 0x1
    dd 0x260a1103    ; 089f0: v_min_u32_e32 v5, v3, v8
    dd 0xbf88ff87    ; 089f4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 089f8: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 089fc: s_wait_dscnt 0x0
    dd 0x26101304    ; 08a00: v_min_u32_e32 v8, v4, v9
    dd 0xbf88ff83    ; 08a04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28081304    ; 08a08: v_max_u32_e32 v4, v4, v9
    dd 0x020c0d0a    ; 08a0c: v_cndmask_b32_e32 v6, v10, v6, vcc_lo
    dd 0x02040507    ; 08a10: v_cndmask_b32_e32 v2, v7, v2, vcc_lo
    dd 0xbf870003    ; 08a14: s_delay_alu instid0(VALU_DEP_3)
    dd 0xca520b03, 0x03041104    ; 08a18: v_dual_cndmask_b32 v3, v3, v5 :: v_dual_cndmask_b32 v4, v4, v8
    dd 0xbf880f9f    ; 08a20: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x05000648    ; 08a24: ds_bpermute_b32 v5, v72, v6
    dd 0xdacc0000, 0x07000248    ; 08a2c: ds_bpermute_b32 v7, v72, v2
    dd 0xdacc0000, 0x08000348    ; 08a34: ds_bpermute_b32 v8, v72, v3
    dd 0xdacc0000, 0x09000448    ; 08a3c: ds_bpermute_b32 v9, v72, v4
    dd 0xbfc60003    ; 08a44: s_wait_dscnt 0x3
    dd 0x26140b06    ; 08a48: v_min_u32_e32 v10, v6, v5
    dd 0x280a0b06    ; 08a4c: v_max_u32_e32 v5, v6, v5
    dd 0xbfc60002    ; 08a50: s_wait_dscnt 0x2
    dd 0xbf88ff8f    ; 08a54: s_wait_alu depctr_vm_vsrc(3)
    dd 0x260c0f02    ; 08a58: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff8b    ; 08a5c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040f02    ; 08a60: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60001    ; 08a64: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08a68: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08a6c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 08a70: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08a74: s_wait_dscnt 0x0
    dd 0x26101304    ; 08a78: v_min_u32_e32 v8, v4, v9
    dd 0xbf88ff83    ; 08a7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28081304    ; 08a80: v_max_u32_e32 v4, v4, v9
    dd 0xd5010005, 0x00020b0a    ; 08a84: v_cndmask_b32_e64 v5, v10, v5, s0
    dd 0xcf249106, 0x00020103, 0x03000702    ; 08a8c: v_dual_cndmask_b32 v2, v6, v2, s0 :: v_dual_cndmask_b32 v3, v3, v7, s0
    dd 0xbf870003    ; 08a98: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x00021104    ; 08a9c: v_cndmask_b32_e64 v4, v4, v8, s0
    dd 0xbf881f9f    ; 08aa4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x06000549    ; 08aa8: ds_bpermute_b32 v6, v73, v5
    dd 0xdacc0000, 0x07000249    ; 08ab0: ds_bpermute_b32 v7, v73, v2
    dd 0xbf880f9f    ; 08ab8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000349    ; 08abc: ds_bpermute_b32 v8, v73, v3
    dd 0xdacc0000, 0x09000449    ; 08ac4: ds_bpermute_b32 v9, v73, v4
    dd 0xbfc60003    ; 08acc: s_wait_dscnt 0x3
    dd 0x26140d05    ; 08ad0: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08ad4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08ad8: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08adc: s_wait_dscnt 0x2
    dd 0x260c0f02    ; 08ae0: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff8b    ; 08ae4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040f02    ; 08ae8: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60001    ; 08aec: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08af0: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08af4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 08af8: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08afc: s_wait_dscnt 0x0
    dd 0x26101304    ; 08b00: v_min_u32_e32 v8, v4, v9
    dd 0xbf88ff83    ; 08b04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28081304    ; 08b08: v_max_u32_e32 v4, v4, v9
    dd 0xd5010005, 0x00060b0a    ; 08b0c: v_cndmask_b32_e64 v5, v10, v5, s1
    dd 0xcf249106, 0x01020103, 0x03010702    ; 08b14: v_dual_cndmask_b32 v2, v6, v2, s1 :: v_dual_cndmask_b32 v3, v3, v7, s1
    dd 0xbf870003    ; 08b20: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x00061104    ; 08b24: v_cndmask_b32_e64 v4, v4, v8, s1
    dd 0xbf881f9f    ; 08b2c: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600054a    ; 08b30: ds_bpermute_b32 v6, v74, v5
    dd 0xdacc0000, 0x0700024a    ; 08b38: ds_bpermute_b32 v7, v74, v2
    dd 0xbf880f9f    ; 08b40: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800034a    ; 08b44: ds_bpermute_b32 v8, v74, v3
    dd 0xdacc0000, 0x0900044a    ; 08b4c: ds_bpermute_b32 v9, v74, v4
    dd 0xbfc60003    ; 08b54: s_wait_dscnt 0x3
    dd 0x26140d05    ; 08b58: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08b5c: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08b60: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08b64: s_wait_dscnt 0x2
    dd 0x260c0f02    ; 08b68: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff8b    ; 08b6c: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040f02    ; 08b70: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60001    ; 08b74: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08b78: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08b7c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 08b80: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08b84: s_wait_dscnt 0x0
    dd 0x26101304    ; 08b88: v_min_u32_e32 v8, v4, v9
    dd 0xbf88ff83    ; 08b8c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28081304    ; 08b90: v_max_u32_e32 v4, v4, v9
    dd 0xd5010005, 0x000a0b0a    ; 08b94: v_cndmask_b32_e64 v5, v10, v5, s2
    dd 0xcf249106, 0x02020103, 0x03020702    ; 08b9c: v_dual_cndmask_b32 v2, v6, v2, s2 :: v_dual_cndmask_b32 v3, v3, v7, s2
    dd 0xbf870003    ; 08ba8: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010004, 0x000a1104    ; 08bac: v_cndmask_b32_e64 v4, v4, v8, s2
    dd 0xbf881f9f    ; 08bb4: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600054b    ; 08bb8: ds_bpermute_b32 v6, v75, v5
    dd 0xdacc0000, 0x0700024b    ; 08bc0: ds_bpermute_b32 v7, v75, v2
    dd 0xbf880f9f    ; 08bc8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800034b    ; 08bcc: ds_bpermute_b32 v8, v75, v3
    dd 0xdacc0000, 0x0900044b    ; 08bd4: ds_bpermute_b32 v9, v75, v4
    dd 0xbfc60003    ; 08bdc: s_wait_dscnt 0x3
    dd 0x26140d05    ; 08be0: v_min_u32_e32 v10, v5, v6
    dd 0xbf88ff8f    ; 08be4: s_wait_alu depctr_vm_vsrc(3)
    dd 0x280a0d05    ; 08be8: v_max_u32_e32 v5, v5, v6
    dd 0xbfc60002    ; 08bec: s_wait_dscnt 0x2
    dd 0x260c0f02    ; 08bf0: v_min_u32_e32 v6, v2, v7
    dd 0xbf88ff8b    ; 08bf4: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28040f02    ; 08bf8: v_max_u32_e32 v2, v2, v7
    dd 0xbfc60001    ; 08bfc: s_wait_dscnt 0x1
    dd 0x260e1103    ; 08c00: v_min_u32_e32 v7, v3, v8
    dd 0xbf88ff87    ; 08c04: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28061103    ; 08c08: v_max_u32_e32 v3, v3, v8
    dd 0xbfc60000    ; 08c0c: s_wait_dscnt 0x0
    dd 0x26101304    ; 08c10: v_min_u32_e32 v8, v4, v9
    dd 0xbf88ff83    ; 08c14: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28081304    ; 08c18: v_max_u32_e32 v4, v4, v9
    dd 0xd5010005, 0x00120b0a    ; 08c1c: v_cndmask_b32_e64 v5, v10, v5, s4
    dd 0xcf249106, 0x04020103, 0x03040702    ; 08c24: v_dual_cndmask_b32 v2, v6, v2, s4 :: v_dual_cndmask_b32 v3, v3, v7, s4
    dd 0xbf870113    ; 08c30: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd5010004, 0x00121104    ; 08c34: v_cndmask_b32_e64 v4, v4, v8, s4
    dd 0x260c0705    ; 08c3c: v_min_u32_e32 v6, v5, v3
    dd 0x28060705    ; 08c40: v_max_u32_e32 v3, v5, v3
    dd 0xbf8701a3    ; 08c44: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x260a0902    ; 08c48: v_min_u32_e32 v5, v2, v4
    dd 0x28040902    ; 08c4c: v_max_u32_e32 v2, v2, v4
    dd 0xcf249103, 0x03060106, 0x03030304    ; 08c50: v_dual_cndmask_b32 v4, v3, v6, s3 :: v_dual_cndmask_b32 v3, v6, v3, s3
    dd 0xbf870092    ; 08c5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249102, 0x03050105, 0x02030207    ; 08c60: v_dual_cndmask_b32 v7, v2, v5, s3 :: v_dual_cndmask_b32 v2, v5, v2, s3
    dd 0x260a0f04    ; 08c6c: v_min_u32_e32 v5, v4, v7
    dd 0x28080f04    ; 08c70: v_max_u32_e32 v4, v4, v7
    dd 0xbf8701a3    ; 08c74: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x260c0503    ; 08c78: v_min_u32_e32 v6, v3, v2
    dd 0x28040503    ; 08c7c: v_max_u32_e32 v2, v3, v2
    dd 0xcf249104, 0x03050105, 0x04030403    ; 08c80: v_dual_cndmask_b32 v3, v4, v5, s3 :: v_dual_cndmask_b32 v4, v5, v4, s3
    dd 0xbf870002    ; 08c8c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd5010005, 0x000e0d02    ; 08c90: v_cndmask_b32_e64 v5, v2, v6, s3
    dd 0xd5010002, 0x000e0506    ; 08c98: v_cndmask_b32_e64 v2, v6, v2, s3
    dd 0xbf882f9f    ; 08ca0: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x07000347    ; 08ca4: ds_bpermute_b32 v7, v71, v3
    dd 0xbf880f9f    ; 08cac: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000447    ; 08cb0: ds_bpermute_b32 v6, v71, v4
    dd 0xdacc0000, 0x09000247    ; 08cb8: ds_bpermute_b32 v9, v71, v2
    dd 0xbfc60002    ; 08cc0: s_wait_dscnt 0x2
    dd 0x26140f03    ; 08cc4: v_min_u32_e32 v10, v3, v7
    dd 0xbf88ff8b    ; 08cc8: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060f03    ; 08ccc: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 08cd0: s_wait_dscnt 0x1
    dd 0x260e0d04    ; 08cd4: v_min_u32_e32 v7, v4, v6
    dd 0xbf88ff87    ; 08cd8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080d04    ; 08cdc: v_max_u32_e32 v4, v4, v6
    dd 0xbf870001    ; 08ce0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x00160f04    ; 08ce4: v_cndmask_b32_e64 v4, v4, v7, s5
    dd 0xdacc0000, 0x08000547    ; 08cec: ds_bpermute_b32 v8, v71, v5
    dd 0xbf880f9f    ; 08cf4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000448    ; 08cf8: ds_bpermute_b32 v7, v72, v4
    dd 0xbfc60001    ; 08d00: s_wait_dscnt 0x1
    dd 0x260c1105    ; 08d04: v_min_u32_e32 v6, v5, v8
    dd 0xbf88ff87    ; 08d08: s_wait_alu depctr_vm_vsrc(1)
    dd 0x280a1105    ; 08d0c: v_max_u32_e32 v5, v5, v8
    dd 0x26101302    ; 08d10: v_min_u32_e32 v8, v2, v9
    dd 0x28041302    ; 08d14: v_max_u32_e32 v2, v2, v9
    dd 0xd5010003, 0x00161503    ; 08d18: v_cndmask_b32_e64 v3, v3, v10, s5
    dd 0xbf870002    ; 08d20: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x05060102, 0x02050805    ; 08d24: v_dual_cndmask_b32 v5, v5, v6, s5 :: v_dual_cndmask_b32 v2, v2, v8, s5
    dd 0xbf880f9f    ; 08d30: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000348    ; 08d34: ds_bpermute_b32 v6, v72, v3
    dd 0xdacc0000, 0x09000248    ; 08d3c: ds_bpermute_b32 v9, v72, v2
    dd 0xbfc60001    ; 08d44: s_wait_dscnt 0x1
    dd 0x26140d03    ; 08d48: v_min_u32_e32 v10, v3, v6
    dd 0xbf88ff87    ; 08d4c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060d03    ; 08d50: v_max_u32_e32 v3, v3, v6
    dd 0x260c0f04    ; 08d54: v_min_u32_e32 v6, v4, v7
    dd 0x28080f04    ; 08d58: v_max_u32_e32 v4, v4, v7
    dd 0xbf870001    ; 08d5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x001a0d04    ; 08d60: v_cndmask_b32_e64 v4, v4, v6, s6
    dd 0xdacc0000, 0x08000548    ; 08d68: ds_bpermute_b32 v8, v72, v5
    dd 0xbfc60000    ; 08d70: s_wait_dscnt 0x0
    dd 0x260e1105    ; 08d74: v_min_u32_e32 v7, v5, v8
    dd 0xbf88ff83    ; 08d78: s_wait_alu depctr_vm_vsrc(0)
    dd 0x280a1105    ; 08d7c: v_max_u32_e32 v5, v5, v8
    dd 0x26101302    ; 08d80: v_min_u32_e32 v8, v2, v9
    dd 0x28041302    ; 08d84: v_max_u32_e32 v2, v2, v9
    dd 0xbf870003    ; 08d88: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249103, 0x060a0105, 0x05060703    ; 08d8c: v_dual_cndmask_b32 v3, v3, v10, s6 :: v_dual_cndmask_b32 v5, v5, v7, s6
    dd 0xbf880f9f    ; 08d98: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000449    ; 08d9c: ds_bpermute_b32 v7, v73, v4
    dd 0xd5010002, 0x001a1102    ; 08da4: v_cndmask_b32_e64 v2, v2, v8, s6
    dd 0xdacc0000, 0x06000349    ; 08dac: ds_bpermute_b32 v6, v73, v3
    dd 0xbf880f9f    ; 08db4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000549    ; 08db8: ds_bpermute_b32 v8, v73, v5
    dd 0xdacc0000, 0x09000249    ; 08dc0: ds_bpermute_b32 v9, v73, v2
    dd 0xbfc60002    ; 08dc8: s_wait_dscnt 0x2
    dd 0x26140d03    ; 08dcc: v_min_u32_e32 v10, v3, v6
    dd 0xbf88ff8b    ; 08dd0: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 08dd4: v_max_u32_e32 v3, v3, v6
    dd 0x260c0f04    ; 08dd8: v_min_u32_e32 v6, v4, v7
    dd 0x28080f04    ; 08ddc: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08de0: s_wait_dscnt 0x1
    dd 0x260e1105    ; 08de4: v_min_u32_e32 v7, v5, v8
    dd 0xbf88ff87    ; 08de8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x280a1105    ; 08dec: v_max_u32_e32 v5, v5, v8
    dd 0xbfc60000    ; 08df0: s_wait_dscnt 0x0
    dd 0x26101302    ; 08df4: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 08df8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 08dfc: v_max_u32_e32 v2, v2, v9
    dd 0xd5010003, 0x00221503    ; 08e00: v_cndmask_b32_e64 v3, v3, v10, s8
    dd 0xcf249104, 0x08060105, 0x05080704    ; 08e08: v_dual_cndmask_b32 v4, v4, v6, s8 :: v_dual_cndmask_b32 v5, v5, v7, s8
    dd 0xbf870003    ; 08e14: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x00221102    ; 08e18: v_cndmask_b32_e64 v2, v2, v8, s8
    dd 0xbf881f9f    ; 08e20: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600034a    ; 08e24: ds_bpermute_b32 v6, v74, v3
    dd 0xdacc0000, 0x0700044a    ; 08e2c: ds_bpermute_b32 v7, v74, v4
    dd 0xbf880f9f    ; 08e34: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800054a    ; 08e38: ds_bpermute_b32 v8, v74, v5
    dd 0xdacc0000, 0x0900024a    ; 08e40: ds_bpermute_b32 v9, v74, v2
    dd 0xbfc60003    ; 08e48: s_wait_dscnt 0x3
    dd 0x26140d03    ; 08e4c: v_min_u32_e32 v10, v3, v6
    dd 0xbf88ff8f    ; 08e50: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28060d03    ; 08e54: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60002    ; 08e58: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 08e5c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 08e60: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 08e64: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 08e68: s_wait_dscnt 0x1
    dd 0x260e1105    ; 08e6c: v_min_u32_e32 v7, v5, v8
    dd 0xbf88ff87    ; 08e70: s_wait_alu depctr_vm_vsrc(1)
    dd 0x280a1105    ; 08e74: v_max_u32_e32 v5, v5, v8
    dd 0xbfc60000    ; 08e78: s_wait_dscnt 0x0
    dd 0x26101302    ; 08e7c: v_min_u32_e32 v8, v2, v9
    dd 0x28121302    ; 08e80: v_max_u32_e32 v9, v2, v9
    dd 0xbf88ff83    ; 08e84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x00261503    ; 08e88: v_cndmask_b32_e64 v2, v3, v10, s9
    dd 0xcf249104, 0x09060105, 0x03090704    ; 08e90: v_dual_cndmask_b32 v4, v4, v6, s9 :: v_dual_cndmask_b32 v3, v5, v7, s9
    dd 0xbf870003    ; 08e9c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010007, 0x00261109    ; 08ea0: v_cndmask_b32_e64 v7, v9, v8, s9
    dd 0xbf881f9f    ; 08ea8: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500024b    ; 08eac: ds_bpermute_b32 v5, v75, v2
    dd 0xbf880f9f    ; 08eb4: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800044b    ; 08eb8: ds_bpermute_b32 v8, v75, v4
    dd 0xdacc0000, 0x0600034b    ; 08ec0: ds_bpermute_b32 v6, v75, v3
    dd 0xdacc0000, 0x0900074b    ; 08ec8: ds_bpermute_b32 v9, v75, v7
    dd 0xbfa1fc96    ; 08ed0: s_cbranch_scc0 64662
    dd 0xbfc60000    ; 08ed4: s_wait_dscnt 0x0
    dd 0x26141307    ; 08ed8: v_min_u32_e32 v10, v7, v9
    dd 0xbf88ff83    ; 08edc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x280e1307    ; 08ee0: v_max_u32_e32 v7, v7, v9
    dd 0x26121104    ; 08ee4: v_min_u32_e32 v9, v4, v8
    dd 0x28081104    ; 08ee8: v_max_u32_e32 v4, v4, v8
    dd 0x26100b02    ; 08eec: v_min_u32_e32 v8, v2, v5
    dd 0x28040b02    ; 08ef0: v_max_u32_e32 v2, v2, v5
    dd 0x260a0d03    ; 08ef4: v_min_u32_e32 v5, v3, v6
    dd 0x28060d03    ; 08ef8: v_max_u32_e32 v3, v3, v6
    dd 0xcf249107, 0x0a0a0104, 0x040a0906    ; 08efc: v_dual_cndmask_b32 v6, v7, v10, s10 :: v_dual_cndmask_b32 v4, v4, v9, s10
    dd 0xbea500ff, 0x00001000    ; 08f08: s_mov_b32 s37, 0x1000
    dd 0xbf870199    ; 08f10: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf250102, 0x0a080025, 0x01000102    ; 08f14: v_dual_cndmask_b32 v2, v2, v8, s10 :: v_dual_add_nc_u32 v1, s37, v1
    dd 0xd5010003, 0x002a0b03    ; 08f20: v_cndmask_b32_e64 v3, v3, v5, s10
    dd 0xbf881f9f    ; 08f28: s_wait_alu depctr_va_vdst(1)
    dd 0xd8387050, 0x00040201    ; 08f2c: ds_store_2addr_b32 v1, v2, v4 offset0:80 offset1:112
    dd 0xbf880f9f    ; 08f34: s_wait_alu depctr_va_vdst(0)
    dd 0xd838b090, 0x00060301    ; 08f38: ds_store_2addr_b32 v1, v3, v6 offset0:144 offset1:176
    dd 0xbfa0fc7a    ; 08f40: s_branch 64634
    dd 0xbf880f9f    ; 08f44: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x02000001    ; 08f48: ds_load_b32 v2, v1 offset:4416
    dd 0x8b267e25    ; 08f50: s_and_b32 s38, s37, exec_lo
    dd 0xbfa1fc88    ; 08f54: s_cbranch_scc0 64648
    dd 0xbf880f9f    ; 08f58: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d811c0, 0x03000001    ; 08f5c: ds_load_b32 v3, v1 offset:4544
    dd 0xbfc60004    ; 08f64: s_wait_dscnt 0x4
    dd 0xca100080, 0x05040080    ; 08f68: v_dual_mov_b32 v5, 0 :: v_dual_mov_b32 v4, 0
    dd 0x8b267e25    ; 08f70: s_and_b32 s38, s37, exec_lo
    dd 0xbfa1fc85    ; 08f74: s_cbranch_scc0 64645
    dd 0xbf880f9f    ; 08f78: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81240, 0x04000001    ; 08f7c: ds_load_b32 v4, v1 offset:4672
    dd 0x8b267e25    ; 08f84: s_and_b32 s38, s37, exec_lo
    dd 0xbfa2fc82    ; 08f88: s_cbranch_scc1 64642
    dd 0xbfa0fc84    ; 08f8c: s_branch 64644
    dd 0xbf0aff3d, 0x00000100    ; 08f90: s_cmp_lt_u32 s61, 0x100
    dd 0xb0080100    ; 08f98: s_movk_i32 s8, 0x100
    dd 0xbfa10085    ; 08f9c: s_cbranch_scc0 133
    dd 0xbfc60000    ; 08fa0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 08fa4: s_barrier_signal -1
    dd 0xbf0c833e    ; 08fa8: s_bitcmp0_b32 s62, 3
    dd 0xbe800080    ; 08fac: s_mov_b32 s0, 0
    dd 0x98018384    ; 08fb0: s_cselect_b32 s1, 4, 3
    dd 0xbf0d823e    ; 08fb4: s_bitcmp1_b32 s62, 2
    dd 0x98018101    ; 08fb8: s_cselect_b32 s1, s1, 1
    dd 0x8502883d    ; 08fbc: s_lshr_b32 s2, s61, 8
    dd 0xbf94ffff    ; 08fc0: s_barrier_wait 0xffff
    dd 0xbfa10079    ; 08fc4: s_cbranch_scc0 121
    dd 0x840301c1    ; 08fc8: s_lshl_b32 s3, -1, s1
    dd 0xbf88ff83    ; 08fcc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020280    ; 08fd0: v_mov_b32_e32 v1, 0
    dd 0xbe831e03    ; 08fd4: s_not_b32 s3, s3
    dd 0xbf108018    ; 08fd8: s_cmp_eq_u64 s[24:25], 0
    dd 0x980480c1    ; 08fdc: s_cselect_b32 s4, -1, 0
    dd 0xbf0c813e    ; 08fe0: s_bitcmp0_b32 s62, 1
    dd 0x980580c1    ; 08fe4: s_cselect_b32 s5, -1, 0
    dd 0xbfa00008    ; 08fe8: s_branch 8
    dd 0x4a8888ff, 0x00000800    ; 08fec: v_add_nc_u32_e32 v68, 0x800, v68
    dd 0x4a0000ff, 0x00000200    ; 08ff4: v_add_nc_u32_e32 v0, 0x200, v0
    dd 0x81008200    ; 08ffc: s_add_co_i32 s0, s0, 2
    dd 0xbf870009    ; 09000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a0200    ; 09004: s_cmp_lt_u32 s0, s2
    dd 0xbfa10068    ; 09008: s_cbranch_scc0 104
    dd 0xbf88ff83    ; 0900c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0488c0    ; 09010: v_add_nc_u32_e32 v2, 64, v68
    dd 0x8b6a057e    ; 09014: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbf880f9f    ; 09018: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e01511, 0x02000002    ; 0901c: ds_load_2addr_stride64_b32 v[2:3], v2 offset0:17 offset1:21
    dd 0xbfc60000    ; 09024: s_wait_dscnt 0x0
    dd 0x26080421    ; 09028: v_min_u32_e32 v4, s33, v2
    dd 0x260a0621    ; 0902c: v_min_u32_e32 v5, s33, v3
    dd 0xbfa4001f    ; 09030: s_cbranch_vccnz 31
    dd 0xbf88ff83    ; 09034: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 09038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555081, 0x00040081, 0x03000502    ; 0903c: v_dual_lshrrev_b32 v2, 1, v4 :: v_dual_lshrrev_b32 v3, 1, v5
    dd 0x360404ff, 0x7ffffffc    ; 09048: v_and_b32_e32 v2, 0x7ffffffc, v2
    dd 0xbf870002    ; 09050: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360606ff, 0x7ffffffc    ; 09054: v_and_b32_e32 v3, 0x7ffffffc, v3
    dd 0xbf881f9f    ; 0905c: s_wait_alu depctr_va_vdst(1)
    dd 0xee050016, 0x00000006, 0x00000002    ; 09060: global_load_b32 v6, v2, s[22:23]
    dd 0xbf880f9f    ; 0906c: s_wait_alu depctr_va_vdst(0)
    dd 0xee050016, 0x00000007, 0x00000003    ; 09070: global_load_b32 v7, v3, s[22:23]
    dd 0xbfc50001    ; 0907c: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 09080: s_wait_alu depctr_vm_vsrc(1)
    dd 0x36040887    ; 09084: v_and_b32_e32 v2, 7, v4
    dd 0xbfc50000    ; 09088: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 0908c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36060a87    ; 09090: v_and_b32_e32 v3, 7, v5
    dd 0xbfc00001    ; 09094: s_wait_loadcnt 0x1
    dd 0xd6560004, 0x04090706    ; 09098: v_lshl_or_b32 v4, v6, 3, v2
    dd 0xbfc00000    ; 090a0: s_wait_loadcnt 0x0
    dd 0xbf870002    ; 090a4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6560005, 0x040d0707    ; 090a8: v_lshl_or_b32 v5, v7, 3, v3
    dd 0xbf88ff83    ; 090b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870112    ; 090b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca2a0101, 0x03020801    ; 090b8: v_dual_mov_b32 v3, v1 :: v_dual_lshrrev_b32 v2, s1, v4
    dd 0xca2a0101, 0x07060a01    ; 090c0: v_dual_mov_b32 v7, v1 :: v_dual_lshrrev_b32 v6, s1, v5
    dd 0x36180803    ; 090c8: v_and_b32_e32 v12, s3, v4
    dd 0x361a0a03    ; 090cc: v_and_b32_e32 v13, s3, v5
    dd 0xbf870004    ; 090d0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6520002, 0x00710502    ; 090d4: v_lshl_add_u64 v[2:3], v[2:3], 2, s[28:29]
    dd 0x8b6a047e    ; 090dc: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xd6520006, 0x00710506    ; 090e0: v_lshl_add_u64 v[6:7], v[6:7], 2, s[28:29]
    dd 0xbf881f9f    ; 090e8: s_wait_alu depctr_va_vdst(1)
    dd 0xee05007c, 0x0000000a, 0x00000002    ; 090ec: global_load_b32 v10, v[2:3], off
    dd 0xbf880f9f    ; 090f8: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000000b, 0x00000006    ; 090fc: global_load_b32 v11, v[6:7], off
    dd 0xbfc50001    ; 09108: s_wait_xcnt 0x1
    dd 0xbf88ff87    ; 0910c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xca200101, 0x030200ff, 0x00000100    ; 09110: v_dual_mov_b32 v3, v1 :: v_dual_add_nc_u32 v2, 0x100, v0
    dd 0xbfc50000    ; 0911c: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 09120: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6520006, 0x00690500    ; 09124: v_lshl_add_u64 v[6:7], v[0:1], 2, s[26:27]
    dd 0xbf870002    ; 0912c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520008, 0x00690502    ; 09130: v_lshl_add_u64 v[8:9], v[2:3], 2, s[26:27]
    dd 0xbfc00001    ; 09138: s_wait_loadcnt 0x1
    dd 0xd646000a, 0x0430030a    ; 0913c: v_lshl_add_u32 v10, v10, s1, v12
    dd 0xbfc00000    ; 09144: s_wait_loadcnt 0x0
    dd 0xd646000b, 0x0434030b    ; 09148: v_lshl_add_u32 v11, v11, s1, v13
    dd 0xbf881f9f    ; 09150: s_wait_alu depctr_va_vdst(1)
    dd 0xee06807c, 0x05000000, 0x00000006    ; 09154: global_store_b32 v[6:7], v10, off
    dd 0xbf880f9f    ; 09160: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05800000, 0x00000008    ; 09164: global_store_b32 v[8:9], v11, off
    dd 0xbfa4ff9e    ; 09170: s_cbranch_vccnz 65438
    dd 0xbf88ff87    ; 09174: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd6520006, 0x00610500    ; 09178: v_lshl_add_u64 v[6:7], v[0:1], 2, s[24:25]
    dd 0xd6520002, 0x00610502    ; 09180: v_lshl_add_u64 v[2:3], v[2:3], 2, s[24:25]
    dd 0xbf881f9f    ; 09188: s_wait_alu depctr_va_vdst(1)
    dd 0xee06807c, 0x02000000, 0x00000006    ; 0918c: global_store_b32 v[6:7], v4, off
    dd 0xbf880f9f    ; 09198: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x02800000, 0x00000002    ; 0919c: global_store_b32 v[2:3], v5, off
    dd 0xbfa0ff90    ; 091a8: s_branch 65424
    dd 0xbfb60003    ; 091ac: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 091b0: s_endpgm
    dd 0xbf88ff83    ; 091b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020088    ; 091b8: v_and_b32_e32 v1, 8, v0
    dd 0x36040084    ; 091bc: v_and_b32_e32 v2, 4, v0
    dd 0x36060082    ; 091c0: v_and_b32_e32 v3, 2, v0
    dd 0x36080081    ; 091c4: v_and_b32_e32 v4, 1, v0
    dd 0x8509813d    ; 091c8: s_lshr_b32 s9, s61, 1
    dd 0x850a823d    ; 091cc: s_lshr_b32 s10, s61, 2
    dd 0xd44c0000, 0x02020009    ; 091d0: v_cmp_gt_u32_e64 s0, s9, v0
    dd 0xd44c0001, 0x0202000a    ; 091d8: v_cmp_gt_u32_e64 s1, s10, v0
    dd 0xd4490002, 0x02028a8f    ; 091e0: v_cmp_lt_u32_e64 s2, 15, v69
    dd 0xd44d0003, 0x02020280    ; 091e8: v_cmp_ne_u32_e64 s3, 0, v1
    dd 0xd44d0004, 0x02020480    ; 091f0: v_cmp_ne_u32_e64 s4, 0, v2
    dd 0xd44d0005, 0x02020680    ; 091f8: v_cmp_ne_u32_e64 s5, 0, v3
    dd 0xd44a0006, 0x02020881    ; 09200: v_cmp_eq_u32_e64 s6, 1, v4
    dd 0xbfa00004    ; 09208: s_branch 4
    dd 0x84088108    ; 0920c: s_lshl_b32 s8, s8, 1
    dd 0xbf870009    ; 09210: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083d08    ; 09214: s_cmp_gt_u32 s8, s61
    dd 0xbfa2ff61    ; 09218: s_cbranch_scc1 65377
    dd 0xbf068008    ; 0921c: s_cmp_eq_u32 s8, 0
    dd 0xbfa2009c    ; 09220: s_cbranch_scc1 156
    dd 0x850b8108    ; 09224: s_lshr_b32 s11, s8, 1
    dd 0xbfa00007    ; 09228: s_branch 7
    dd 0x8c7e0c7e    ; 0922c: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe8c0082    ; 09230: s_mov_b32 s12, 2
    dd 0xbf870499    ; 09234: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x850b0c0b    ; 09238: s_lshr_b32 s11, s11, s12
    dd 0xbf0aff0b, 0x00000080    ; 0923c: s_cmp_lt_u32 s11, 0x80
    dd 0xbfa20093    ; 09244: s_cbranch_scc1 147
    dd 0xbfc60000    ; 09248: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0924c: s_barrier_signal -1
    dd 0xbe8700c1    ; 09250: s_mov_b32 s7, -1
    dd 0xbf0aff0b, 0x00000100    ; 09254: s_cmp_lt_u32 s11, 0x100
    dd 0xbf94ffff    ; 0925c: s_barrier_wait 0xffff
    dd 0xbfa20004    ; 09260: s_cbranch_scc1 4
    dd 0xbe8c0081    ; 09264: s_mov_b32 s12, 1
    dd 0x8b077e07    ; 09268: s_and_b32 s7, s7, exec_lo
    dd 0xbfa1fff1    ; 0926c: s_cbranch_scc0 65521
    dd 0xbfa00036    ; 09270: s_branch 54
    dd 0xbe8c2000    ; 09274: s_and_saveexec_b32 s12, s0
    dd 0xbfa5002f    ; 09278: s_cbranch_execz 47
    dd 0xbf88ff83    ; 0927c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020300    ; 09280: v_mov_b32_e32 v1, v0
    dd 0x810dc10b    ; 09284: s_add_co_i32 s13, s11, -1
    dd 0xbe8e0080    ; 09288: s_mov_b32 s14, 0
    dd 0x818f0b80    ; 0928c: s_sub_co_i32 s15, 0, s11
    dd 0xbf88ff87    ; 09290: s_wait_alu depctr_vm_vsrc(1)
    dd 0x3604020f    ; 09294: v_and_b32_e32 v2, s15, v1
    dd 0xbf88ff83    ; 09298: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3606020d    ; 0929c: v_and_b32_e32 v3, s13, v1
    dd 0xbe8700ff, 0x00000100    ; 092a0: s_mov_b32 s7, 0x100
    dd 0xbf870482    ; 092a8: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411007, 0x00010081, 0x02000201    ; 092ac: v_dual_add_nc_u32 v1, s7, v1 :: v_dual_lshlrev_b32 v2, 1, v2
    dd 0xbf870111    ; 092b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44b0007, 0x02020209    ; 092bc: v_cmp_le_u32_e64 s7, s9, v1
    dd 0x38080702    ; 092c4: v_or_b32_e32 v4, v2, v3
    dd 0xd6340102, 0x1c0c1102    ; 092c8: v_bitop3_b32 v2, v2, s8, v3 bitop3:0xc8
    dd 0x8c0e0e07    ; 092d0: s_or_b32 s14, s7, s14
    dd 0xbf870112    ; 092d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x380a080b    ; 092d8: v_or_b32_e32 v5, s11, v4
    dd 0x7c940480    ; 092dc: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf870002    ; 092e0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf451082, 0x00050082, 0x04000405    ; 092e4: v_dual_lshlrev_b32 v5, 2, v5 :: v_dual_lshlrev_b32 v4, 2, v4
    dd 0xbf880f9f    ; 092f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x06000004    ; 092f4: ds_load_b32 v6, v4 offset:4416
    dd 0xd8d81140, 0x07000005    ; 092fc: ds_load_b32 v7, v5 offset:4416
    dd 0xbfc60000    ; 09304: s_wait_dscnt 0x0
    dd 0x26060f06    ; 09308: v_min_u32_e32 v3, v6, v7
    dd 0x280c0f06    ; 0930c: v_max_u32_e32 v6, v6, v7
    dd 0xbf870001    ; 09310: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca520706, 0x02020d03    ; 09314: v_dual_cndmask_b32 v2, v6, v3 :: v_dual_cndmask_b32 v3, v3, v6
    dd 0xbf880f9f    ; 0931c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000204    ; 09320: ds_store_b32 v4, v2 offset:4416
    dd 0xd8341140, 0x00000305    ; 09328: ds_store_b32 v5, v3 offset:4416
    dd 0x917e0e7e    ; 09330: s_and_not1_b32 exec_lo, exec_lo, s14
    dd 0xbfa6ffd6    ; 09334: s_cbranch_execnz 65494
    dd 0x8c7e0c7e    ; 09338: s_or_b32 exec_lo, exec_lo, s12
    dd 0xbe870080    ; 0933c: s_mov_b32 s7, 0
    dd 0xbe8c0081    ; 09340: s_mov_b32 s12, 1
    dd 0x8b077e07    ; 09344: s_and_b32 s7, s7, exec_lo
    dd 0xbfa1ffba    ; 09348: s_cbranch_scc0 65466
    dd 0xbe8c2001    ; 0934c: s_and_saveexec_b32 s12, s1
    dd 0xbfa5ffb6    ; 09350: s_cbranch_execz 65462
    dd 0xbf88ff83    ; 09354: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020300    ; 09358: v_mov_b32_e32 v1, v0
    dd 0x850d810b    ; 0935c: s_lshr_b32 s13, s11, 1
    dd 0xbe8f0080    ; 09360: s_mov_b32 s15, 0
    dd 0x810ec10d    ; 09364: s_add_co_i32 s14, s13, -1
    dd 0x81900d80    ; 09368: s_sub_co_i32 s16, 0, s13
    dd 0xbf88ff83    ; 0936c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36040210    ; 09370: v_and_b32_e32 v2, s16, v1
    dd 0x3606020e    ; 09374: v_and_b32_e32 v3, s14, v1
    dd 0xbe8700ff, 0x00000100    ; 09378: s_mov_b32 s7, 0x100
    dd 0xbf870482    ; 09380: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411007, 0x00010082, 0x02000201    ; 09384: v_dual_add_nc_u32 v1, s7, v1 :: v_dual_lshlrev_b32 v2, 2, v2
    dd 0xbf870111    ; 09390: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44b0007, 0x0202020a    ; 09394: v_cmp_le_u32_e64 s7, s10, v1
    dd 0x38080702    ; 0939c: v_or_b32_e32 v4, v2, v3
    dd 0xd6340102, 0x1c0c1102    ; 093a0: v_bitop3_b32 v2, v2, s8, v3 bitop3:0xc8
    dd 0x8c0f0f07    ; 093a8: s_or_b32 s15, s7, s15
    dd 0xbf870112    ; 093ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x380a080b    ; 093b0: v_or_b32_e32 v5, s11, v4
    dd 0x7c940480    ; 093b4: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf870092    ; 093b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x380e0a0d    ; 093bc: v_or_b32_e32 v7, s13, v5
    dd 0xcf451082, 0x00070082, 0x05000507    ; 093c0: v_dual_lshlrev_b32 v7, 2, v7 :: v_dual_lshlrev_b32 v5, 2, v5
    dd 0xcf452082, 0x0004000d, 0x04540406    ; 093cc: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_bitop2_b32 v4, s13, v4 bitop3:0x54
    dd 0xbf880f9f    ; 093d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x08000006    ; 093dc: ds_load_b32 v8, v6 offset:4416
    dd 0x30080882    ; 093e4: v_lshlrev_b32_e32 v4, 2, v4
    dd 0xd8d81140, 0x09000005    ; 093e8: ds_load_b32 v9, v5 offset:4416
    dd 0xbf880f9f    ; 093f0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x0a000004    ; 093f4: ds_load_b32 v10, v4 offset:4416
    dd 0xd8d81140, 0x0b000007    ; 093fc: ds_load_b32 v11, v7 offset:4416
    dd 0xbfc60002    ; 09404: s_wait_dscnt 0x2
    dd 0x26061308    ; 09408: v_min_u32_e32 v3, v8, v9
    dd 0x28101308    ; 0940c: v_max_u32_e32 v8, v8, v9
    dd 0xbfc60000    ; 09410: s_wait_dscnt 0x0
    dd 0x2604170a    ; 09414: v_min_u32_e32 v2, v10, v11
    dd 0x2812170a    ; 09418: v_max_u32_e32 v9, v10, v11
    dd 0xbf870113    ; 0941c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca520708, 0x0a021103    ; 09420: v_dual_cndmask_b32 v10, v8, v3 :: v_dual_cndmask_b32 v3, v3, v8
    dd 0xcf249109, 0x6a020102, 0x026a0908    ; 09428: v_dual_cndmask_b32 v8, v9, v2, vcc_lo :: v_dual_cndmask_b32 v2, v2, v9, vcc_lo
    dd 0xbf8701a1    ; 09434: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x2612110a    ; 09438: v_min_u32_e32 v9, v10, v8
    dd 0x2810110a    ; 0943c: v_max_u32_e32 v8, v10, v8
    dd 0x26140503    ; 09440: v_min_u32_e32 v10, v3, v2
    dd 0x28040503    ; 09444: v_max_u32_e32 v2, v3, v2
    dd 0xbf870113    ; 09448: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca521308, 0x03081109    ; 0944c: v_dual_cndmask_b32 v3, v8, v9 :: v_dual_cndmask_b32 v8, v9, v8
    dd 0x02121502    ; 09454: v_cndmask_b32_e32 v9, v2, v10, vcc_lo
    dd 0x0204050a    ; 09458: v_cndmask_b32_e32 v2, v10, v2, vcc_lo
    dd 0xbf882f9f    ; 0945c: s_wait_alu depctr_va_vdst(2)
    dd 0xd8341140, 0x00000306    ; 09460: ds_store_b32 v6, v3 offset:4416
    dd 0xd8341140, 0x00000804    ; 09468: ds_store_b32 v4, v8 offset:4416
    dd 0xbf881f9f    ; 09470: s_wait_alu depctr_va_vdst(1)
    dd 0xd8341140, 0x00000905    ; 09474: ds_store_b32 v5, v9 offset:4416
    dd 0xbf880f9f    ; 0947c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8341140, 0x00000207    ; 09480: ds_store_b32 v7, v2 offset:4416
    dd 0x917e0f7e    ; 09488: s_and_not1_b32 exec_lo, exec_lo, s15
    dd 0xbfa6ffb7    ; 0948c: s_cbranch_execnz 65463
    dd 0xbfa0ff66    ; 09490: s_branch 65382
    dd 0xbfc60000    ; 09494: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09498: s_barrier_signal -1
    dd 0x8b6a237e    ; 0949c: s_and_b32 vcc_lo, exec_lo, s35
    dd 0xbf94ffff    ; 094a0: s_barrier_wait 0xffff
    dd 0xbfa4ff59    ; 094a4: s_cbranch_vccnz 65369
    dd 0xbe8b0080    ; 094a8: s_mov_b32 s11, 0
    dd 0xbfa00004    ; 094ac: s_branch 4
    dd 0x810b810b    ; 094b0: s_add_co_i32 s11, s11, 1
    dd 0xbf870009    ; 094b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf06220b    ; 094b8: s_cmp_eq_u32 s11, s34
    dd 0xbfa2ff53    ; 094bc: s_cbranch_scc1 65363
    dd 0x8407830b    ; 094c0: s_lshl_b32 s7, s11, 3
    dd 0xbf88ff83    ; 094c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02020080    ; 094c8: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0x8c0d1f07    ; 094d0: s_or_b32 s13, s7, s31
    dd 0xbf870009    ; 094d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a1e0d    ; 094d8: s_cmp_lt_u32 s13, s30
    dd 0x980c80c1    ; 094dc: s_cselect_b32 s12, -1, 0
    dd 0x8407870d    ; 094e0: s_lshl_b32 s7, s13, 7
    dd 0xbf091e0d    ; 094e4: s_cmp_ge_u32 s13, s30
    dd 0xd6460001, 0x05190407    ; 094e8: v_lshl_add_u32 v1, s7, 2, v70
    dd 0xbfa100ce    ; 094f0: s_cbranch_scc0 206
    dd 0x8b0d7e0c    ; 094f4: s_and_b32 s13, s12, exec_lo
    dd 0xbfa200d1    ; 094f8: s_cbranch_scc1 209
    dd 0xbfc60003    ; 094fc: s_wait_dscnt 0x3
    dd 0xca100080, 0x04040080    ; 09500: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0x8b0d7e0c    ; 09508: s_and_b32 s13, s12, exec_lo
    dd 0xbfa200d4    ; 0950c: s_cbranch_scc1 212
    dd 0x8b0d7e0c    ; 09510: s_and_b32 s13, s12, exec_lo
    dd 0xbfa10003    ; 09514: s_cbranch_scc0 3
    dd 0xbf880f9f    ; 09518: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d812c0, 0x04000001    ; 0951c: ds_load_b32 v4, v1 offset:4800
    dd 0x8b070807    ; 09524: s_and_b32 s7, s7, s8
    dd 0xbfc60000    ; 09528: s_wait_dscnt 0x0
    dd 0x260c0b03    ; 0952c: v_min_u32_e32 v6, v3, v5
    dd 0x28060b03    ; 09530: v_max_u32_e32 v3, v3, v5
    dd 0x260a0902    ; 09534: v_min_u32_e32 v5, v2, v4
    dd 0x28040902    ; 09538: v_max_u32_e32 v2, v2, v4
    dd 0xbf068007    ; 0953c: s_cmp_eq_u32 s7, 0
    dd 0x986a80c1    ; 09540: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870131    ; 09544: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xca520d03, 0x04060b02    ; 09548: v_dual_cndmask_b32 v4, v3, v6 :: v_dual_cndmask_b32 v7, v2, v5
    dd 0xca520706, 0x03020505    ; 09550: v_dual_cndmask_b32 v3, v6, v3 :: v_dual_cndmask_b32 v2, v5, v2
    dd 0x8d076a02    ; 09558: s_xor_b32 s7, s2, vcc_lo
    dd 0x260a0f04    ; 0955c: v_min_u32_e32 v5, v4, v7
    dd 0x28080f04    ; 09560: v_max_u32_e32 v4, v4, v7
    dd 0xbf8701a3    ; 09564: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x260c0503    ; 09568: v_min_u32_e32 v6, v3, v2
    dd 0x28040503    ; 0956c: v_max_u32_e32 v2, v3, v2
    dd 0xca520b04, 0x03040905    ; 09570: v_dual_cndmask_b32 v3, v4, v5 :: v_dual_cndmask_b32 v4, v5, v4
    dd 0xbf870002    ; 09578: s_delay_alu instid0(VALU_DEP_2)
    dd 0x020a0d02    ; 0957c: v_cndmask_b32_e32 v5, v2, v6, vcc_lo
    dd 0x02040506    ; 09580: v_cndmask_b32_e32 v2, v6, v2, vcc_lo
    dd 0xbf882f9f    ; 09584: s_wait_alu depctr_va_vdst(2)
    dd 0xdacc0000, 0x07000347    ; 09588: ds_bpermute_b32 v7, v71, v3
    dd 0xbf880f9f    ; 09590: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000447    ; 09594: ds_bpermute_b32 v6, v71, v4
    dd 0xdacc0000, 0x09000247    ; 0959c: ds_bpermute_b32 v9, v71, v2
    dd 0xbfc60002    ; 095a4: s_wait_dscnt 0x2
    dd 0x26140f03    ; 095a8: v_min_u32_e32 v10, v3, v7
    dd 0xbf88ff8b    ; 095ac: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060f03    ; 095b0: v_max_u32_e32 v3, v3, v7
    dd 0xbfc60001    ; 095b4: s_wait_dscnt 0x1
    dd 0x260e0d04    ; 095b8: v_min_u32_e32 v7, v4, v6
    dd 0xbf88ff87    ; 095bc: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28080d04    ; 095c0: v_max_u32_e32 v4, v4, v6
    dd 0xbf870001    ; 095c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x001e0f04    ; 095c8: v_cndmask_b32_e64 v4, v4, v7, s7
    dd 0xdacc0000, 0x08000547    ; 095d0: ds_bpermute_b32 v8, v71, v5
    dd 0xbf880f9f    ; 095d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000448    ; 095dc: ds_bpermute_b32 v7, v72, v4
    dd 0xbfc60001    ; 095e4: s_wait_dscnt 0x1
    dd 0x260c1105    ; 095e8: v_min_u32_e32 v6, v5, v8
    dd 0xbf88ff87    ; 095ec: s_wait_alu depctr_vm_vsrc(1)
    dd 0x280a1105    ; 095f0: v_max_u32_e32 v5, v5, v8
    dd 0x26101302    ; 095f4: v_min_u32_e32 v8, v2, v9
    dd 0x28041302    ; 095f8: v_max_u32_e32 v2, v2, v9
    dd 0xd5010003, 0x001e1503    ; 095fc: v_cndmask_b32_e64 v3, v3, v10, s7
    dd 0xbf870002    ; 09604: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249105, 0x07060102, 0x02070805    ; 09608: v_dual_cndmask_b32 v5, v5, v6, s7 :: v_dual_cndmask_b32 v2, v2, v8, s7
    dd 0xbf880f9f    ; 09614: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x06000348    ; 09618: ds_bpermute_b32 v6, v72, v3
    dd 0x8d076a03    ; 09620: s_xor_b32 s7, s3, vcc_lo
    dd 0xdacc0000, 0x09000248    ; 09624: ds_bpermute_b32 v9, v72, v2
    dd 0xbfc60001    ; 0962c: s_wait_dscnt 0x1
    dd 0x26140d03    ; 09630: v_min_u32_e32 v10, v3, v6
    dd 0xbf88ff87    ; 09634: s_wait_alu depctr_vm_vsrc(1)
    dd 0x28060d03    ; 09638: v_max_u32_e32 v3, v3, v6
    dd 0x260c0f04    ; 0963c: v_min_u32_e32 v6, v4, v7
    dd 0x28080f04    ; 09640: v_max_u32_e32 v4, v4, v7
    dd 0xbf870001    ; 09644: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010004, 0x001e0d04    ; 09648: v_cndmask_b32_e64 v4, v4, v6, s7
    dd 0xdacc0000, 0x08000548    ; 09650: ds_bpermute_b32 v8, v72, v5
    dd 0xbfc60000    ; 09658: s_wait_dscnt 0x0
    dd 0x260e1105    ; 0965c: v_min_u32_e32 v7, v5, v8
    dd 0xbf88ff83    ; 09660: s_wait_alu depctr_vm_vsrc(0)
    dd 0x280a1105    ; 09664: v_max_u32_e32 v5, v5, v8
    dd 0x26101302    ; 09668: v_min_u32_e32 v8, v2, v9
    dd 0x28041302    ; 0966c: v_max_u32_e32 v2, v2, v9
    dd 0xbf870003    ; 09670: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249103, 0x070a0105, 0x05070703    ; 09674: v_dual_cndmask_b32 v3, v3, v10, s7 :: v_dual_cndmask_b32 v5, v5, v7, s7
    dd 0xbf880f9f    ; 09680: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x07000449    ; 09684: ds_bpermute_b32 v7, v73, v4
    dd 0xd5010002, 0x001e1102    ; 0968c: v_cndmask_b32_e64 v2, v2, v8, s7
    dd 0xdacc0000, 0x06000349    ; 09694: ds_bpermute_b32 v6, v73, v3
    dd 0x8d076a04    ; 0969c: s_xor_b32 s7, s4, vcc_lo
    dd 0xbf880f9f    ; 096a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x08000549    ; 096a4: ds_bpermute_b32 v8, v73, v5
    dd 0xdacc0000, 0x09000249    ; 096ac: ds_bpermute_b32 v9, v73, v2
    dd 0xbfc60002    ; 096b4: s_wait_dscnt 0x2
    dd 0x26140d03    ; 096b8: v_min_u32_e32 v10, v3, v6
    dd 0xbf88ff8b    ; 096bc: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28060d03    ; 096c0: v_max_u32_e32 v3, v3, v6
    dd 0x260c0f04    ; 096c4: v_min_u32_e32 v6, v4, v7
    dd 0x28080f04    ; 096c8: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 096cc: s_wait_dscnt 0x1
    dd 0x260e1105    ; 096d0: v_min_u32_e32 v7, v5, v8
    dd 0xbf88ff87    ; 096d4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x280a1105    ; 096d8: v_max_u32_e32 v5, v5, v8
    dd 0xbfc60000    ; 096dc: s_wait_dscnt 0x0
    dd 0x26101302    ; 096e0: v_min_u32_e32 v8, v2, v9
    dd 0xbf88ff83    ; 096e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28041302    ; 096e8: v_max_u32_e32 v2, v2, v9
    dd 0xd5010003, 0x001e1503    ; 096ec: v_cndmask_b32_e64 v3, v3, v10, s7
    dd 0xcf249104, 0x07060105, 0x05070704    ; 096f4: v_dual_cndmask_b32 v4, v4, v6, s7 :: v_dual_cndmask_b32 v5, v5, v7, s7
    dd 0xbf870003    ; 09700: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010002, 0x001e1102    ; 09704: v_cndmask_b32_e64 v2, v2, v8, s7
    dd 0xbf881f9f    ; 0970c: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0600034a    ; 09710: ds_bpermute_b32 v6, v74, v3
    dd 0xdacc0000, 0x0700044a    ; 09718: ds_bpermute_b32 v7, v74, v4
    dd 0xbf880f9f    ; 09720: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0800054a    ; 09724: ds_bpermute_b32 v8, v74, v5
    dd 0x8d076a05    ; 0972c: s_xor_b32 s7, s5, vcc_lo
    dd 0xdacc0000, 0x0900024a    ; 09730: ds_bpermute_b32 v9, v74, v2
    dd 0xbfc60003    ; 09738: s_wait_dscnt 0x3
    dd 0x26140d03    ; 0973c: v_min_u32_e32 v10, v3, v6
    dd 0xbf88ff8f    ; 09740: s_wait_alu depctr_vm_vsrc(3)
    dd 0x28060d03    ; 09744: v_max_u32_e32 v3, v3, v6
    dd 0xbfc60002    ; 09748: s_wait_dscnt 0x2
    dd 0x260c0f04    ; 0974c: v_min_u32_e32 v6, v4, v7
    dd 0xbf88ff8b    ; 09750: s_wait_alu depctr_vm_vsrc(2)
    dd 0x28080f04    ; 09754: v_max_u32_e32 v4, v4, v7
    dd 0xbfc60001    ; 09758: s_wait_dscnt 0x1
    dd 0x260e1105    ; 0975c: v_min_u32_e32 v7, v5, v8
    dd 0xbf88ff87    ; 09760: s_wait_alu depctr_vm_vsrc(1)
    dd 0x280a1105    ; 09764: v_max_u32_e32 v5, v5, v8
    dd 0xbfc60000    ; 09768: s_wait_dscnt 0x0
    dd 0x26101302    ; 0976c: v_min_u32_e32 v8, v2, v9
    dd 0x28121302    ; 09770: v_max_u32_e32 v9, v2, v9
    dd 0xbf88ff83    ; 09774: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd5010002, 0x001e1503    ; 09778: v_cndmask_b32_e64 v2, v3, v10, s7
    dd 0xcf249104, 0x07060105, 0x03070704    ; 09780: v_dual_cndmask_b32 v4, v4, v6, s7 :: v_dual_cndmask_b32 v3, v5, v7, s7
    dd 0xbf870003    ; 0978c: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd5010008, 0x001e1109    ; 09790: v_cndmask_b32_e64 v8, v9, v8, s7
    dd 0xbf881f9f    ; 09798: s_wait_alu depctr_va_vdst(1)
    dd 0xdacc0000, 0x0500024b    ; 0979c: ds_bpermute_b32 v5, v75, v2
    dd 0xdacc0000, 0x0700044b    ; 097a4: ds_bpermute_b32 v7, v75, v4
    dd 0xdacc0000, 0x0600034b    ; 097ac: ds_bpermute_b32 v6, v75, v3
    dd 0x8b077e0c    ; 097b4: s_and_b32 s7, s12, exec_lo
    dd 0xbf880f9f    ; 097b8: s_wait_alu depctr_va_vdst(0)
    dd 0xdacc0000, 0x0900084b    ; 097bc: ds_bpermute_b32 v9, v75, v8
    dd 0xbfa1ff3a    ; 097c4: s_cbranch_scc0 65338
    dd 0xbfc60000    ; 097c8: s_wait_dscnt 0x0
    dd 0x26141308    ; 097cc: v_min_u32_e32 v10, v8, v9
    dd 0xbf88ff83    ; 097d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x28101308    ; 097d4: v_max_u32_e32 v8, v8, v9
    dd 0x26160f04    ; 097d8: v_min_u32_e32 v11, v4, v7
    dd 0x28080f04    ; 097dc: v_max_u32_e32 v4, v4, v7
    dd 0x260e0b02    ; 097e0: v_min_u32_e32 v7, v2, v5
    dd 0x28040b02    ; 097e4: v_max_u32_e32 v2, v2, v5
    dd 0x26120d03    ; 097e8: v_min_u32_e32 v9, v3, v6
    dd 0x28060d03    ; 097ec: v_max_u32_e32 v3, v3, v6
    dd 0x8d6a066a    ; 097f0: s_xor_b32 vcc_lo, vcc_lo, s6
    dd 0xca601704, 0x040002ff, 0x00001000    ; 097f4: v_dual_cndmask_b32 v4, v4, v11 :: v_dual_add_nc_u32 v1, 0x1000, v1
    dd 0xca521508, 0x05020f02    ; 09800: v_dual_cndmask_b32 v5, v8, v10 :: v_dual_cndmask_b32 v2, v2, v7
    dd 0xbf870003    ; 09808: s_delay_alu instid0(VALU_DEP_3)
    dd 0x02061303    ; 0980c: v_cndmask_b32_e32 v3, v3, v9, vcc_lo
    dd 0xbf881f9f    ; 09810: s_wait_alu depctr_va_vdst(1)
    dd 0xd8387050, 0x00040201    ; 09814: ds_store_2addr_b32 v1, v2, v4 offset0:80 offset1:112
    dd 0xbf880f9f    ; 0981c: s_wait_alu depctr_va_vdst(0)
    dd 0xd838b090, 0x00050301    ; 09820: ds_store_2addr_b32 v1, v3, v5 offset0:144 offset1:176
    dd 0xbfa0ff21    ; 09828: s_branch 65313
    dd 0xbf880f9f    ; 0982c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81140, 0x03000001    ; 09830: ds_load_b32 v3, v1 offset:4416
    dd 0x8b0d7e0c    ; 09838: s_and_b32 s13, s12, exec_lo
    dd 0xbfa1ff2f    ; 0983c: s_cbranch_scc0 65327
    dd 0xbf880f9f    ; 09840: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d811c0, 0x02000001    ; 09844: ds_load_b32 v2, v1 offset:4544
    dd 0xbfc60004    ; 0984c: s_wait_dscnt 0x4
    dd 0xca100080, 0x04040080    ; 09850: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v5, 0
    dd 0x8b0d7e0c    ; 09858: s_and_b32 s13, s12, exec_lo
    dd 0xbfa1ff2c    ; 0985c: s_cbranch_scc0 65324
    dd 0xbf880f9f    ; 09860: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d81240, 0x05000001    ; 09864: ds_load_b32 v5, v1 offset:4672
    dd 0x8b0d7e0c    ; 0986c: s_and_b32 s13, s12, exec_lo
    dd 0xbfa2ff29    ; 09870: s_cbranch_scc1 65321
    dd 0xbfa0ff2b    ; 09874: s_branch 65323
