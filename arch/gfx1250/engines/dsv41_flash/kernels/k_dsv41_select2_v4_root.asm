; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Index selection, launch 2 of 2: one workgroup per task picks the exact top k. Records: dsv41_select2.h.
; LDS 12616 B, kernarg 24 B, code 24788 B.
bits 64

    db 0x48, 0x31, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x20, 0x0c, 0x00, 0x00
    db 0x05, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xf4102000, 0xf8000000    ; 0001c: s_load_b64 s[0:1], s[0:1], 0x0 nv
    dd 0x9302ff72, 0x0004000c    ; 00024: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0x8b038f72    ; 0002c: s_and_b32 s3, ttmp6, 15
    dd 0x81028102    ; 00030: s_add_co_i32 s2, s2, 1
    dd 0xb884199c    ; 00034: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96020275    ; 00038: s_mul_i32 s2, ttmp9, s2
    dd 0x7e800500    ; 0003c: v_readfirstlane_b32 s64, v0
    dd 0x81020203    ; 00040: s_add_co_i32 s2, s3, s2
    dd 0xbf068004    ; 00044: s_cmp_eq_u32 s4, 0
    dd 0xbe830080    ; 00048: s_mov_b32 s3, 0
    dd 0x98020275    ; 0004c: s_cselect_b32 s2, ttmp9, s2
    dd 0x30a00082    ; 00050: v_lshlrev_b32_e32 v80, 2, v0
    dd 0x84828702    ; 00054: s_lshl_b64 s[2:3], s[2:3], 7
    dd 0xbfc70000    ; 00058: s_wait_kmcnt 0x0
    dd 0xa9800200    ; 0005c: s_add_nc_u64 s[0:1], s[0:1], s[2:3]
    dd 0xbf850004    ; 00060: s_clause 0x4
    dd 0xf4006500, 0xf8000000    ; 00064: s_load_b256 s[20:27], s[0:1], 0x0
    dd 0xf4004700, 0xf8000020    ; 0006c: s_load_b128 s[28:31], s[0:1], 0x20
    dd 0xf4002080, 0xf8000030    ; 00074: s_load_b64 s[2:3], s[0:1], 0x30
    dd 0xf4004f00, 0xf8000038    ; 0007c: s_load_b128 s[60:63], s[0:1], 0x38
    dd 0xf4000100, 0xf8000048    ; 00084: s_load_b32 s4, s[0:1], 0x48
    dd 0xbfc50000    ; 0008c: s_wait_xcnt 0x0
    dd 0xbe80007e    ; 00090: s_mov_b32 s0, exec_lo
    dd 0x7d9800c0    ; 00094: v_cmpx_gt_u32_e32 64, v0
    dd 0xca220080, 0x02000082    ; 00098: v_dual_mov_b32 v2, 0 :: v_dual_lshlrev_b32 v1, 2, v0
    dd 0xd8340044, 0x00000201    ; 000a0: ds_store_b32 v1, v2 offset:68
    dd 0x8c7e007e    ; 000a8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xd44a0000, 0x02020080    ; 000ac: v_cmp_eq_u32_e64 s0, 0, v0
    dd 0xbe812000    ; 000b4: s_and_saveexec_b32 s1, s0
    dd 0xbfa50008    ; 000b8: s_cbranch_execz 8
    dd 0x7e043a80    ; 000bc: v_mov_b64_e32 v[2:3], 0
    dd 0x7e020280    ; 000c0: v_mov_b32_e32 v1, 0
    dd 0xd8340020, 0x00000101    ; 000c4: ds_store_b32 v1, v1 offset:32
    dd 0xd9340028, 0x00000201    ; 000cc: ds_store_b64 v1, v[2:3] offset:40
    dd 0xd838100f, 0x00010101    ; 000d4: ds_store_2addr_b32 v1, v1, v1 offset0:15 offset1:16
    dd 0x8c7e017e    ; 000dc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe8100ff, 0x00000048    ; 000e0: s_mov_b32 s1, 0x48
    dd 0xbf870009    ; 000e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf210080, 0x00000001, 0x01005003    ; 000ec: v_dual_mov_b32 v3, 0 :: v_dual_add_nc_u32 v1, s1, v80
    dd 0xbe81007e    ; 000f8: s_mov_b32 s1, exec_lo
    dd 0xd83c1511, 0x00030301    ; 000fc: ds_store_2addr_stride64_b32 v1, v3, v3 offset0:17 offset1:21
    dd 0xd83c1d19, 0x00030301    ; 00104: ds_store_2addr_stride64_b32 v1, v3, v3 offset0:25 offset1:29
    dd 0xd83c2521, 0x00030301    ; 0010c: ds_store_2addr_stride64_b32 v1, v3, v3 offset0:33 offset1:37
    dd 0xd83c2d29, 0x00030301    ; 00114: ds_store_2addr_stride64_b32 v1, v3, v3 offset0:41 offset1:45
    dd 0xbfc60000    ; 0011c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00120: s_barrier_signal -1
    dd 0xbf94ffff    ; 00124: s_barrier_wait 0xffff
    dd 0xbfc70000    ; 00128: s_wait_kmcnt 0x0
    dd 0x7d98003f    ; 0012c: v_cmpx_gt_u32_e32 s63, v0
    dd 0xbfa50022    ; 00130: s_cbranch_execz 34
    dd 0xee05401e, 0x00090004, 0x00000800    ; 00134: global_load_b64 v[4:5], v0, s[30:31] offset:8 scale_offset scope:SCOPE_DEV
    dd 0xbe85007e    ; 00140: s_mov_b32 s5, exec_lo
    dd 0xbfc00000    ; 00144: s_wait_loadcnt 0x0
    dd 0x7dba0880    ; 00148: v_cmpx_ne_u64_e32 0, v[4:5]
    dd 0x8d05057e    ; 0014c: s_xor_b32 s5, exec_lo, s5
    dd 0xbfa5000e    ; 00150: s_cbranch_execz 14
    dd 0x30040083    ; 00154: v_lshlrev_b32_e32 v2, 3, v0
    dd 0x7e0c3a80    ; 00158: v_mov_b64_e32 v[6:7], 0
    dd 0x360208ff, 0x7fffffff    ; 0015c: v_and_b32_e32 v1, 0x7fffffff, v4
    dd 0xbf870003    ; 00164: s_delay_alu instid0(VALU_DEP_3)
    dd 0x5010041e    ; 00168: v_add_nc_u64_e32 v[8:9], s[30:31], v[2:3]
    dd 0x7e040280    ; 0016c: v_mov_b32_e32 v2, 0
    dd 0xee06c07c, 0x03080000, 0x00000808    ; 00170: global_store_b64 v[8:9], v[6:7], off offset:8 scope:SCOPE_DEV
    dd 0xd8340044, 0x00000150    ; 0017c: ds_store_b32 v80, v1 offset:68
    dd 0xd8200028, 0x00000502    ; 00184: ds_max_u32 v2, v5 offset:40
    dd 0xbfc50000    ; 0018c: s_wait_xcnt 0x0
    dd 0xbe853005    ; 00190: s_and_not1_saveexec_b32 s5, s5
    dd 0xbfa50009    ; 00194: s_cbranch_execz 9
    dd 0xd71f0001, 0x0201007e    ; 00198: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbf870001    ; 001a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c940280    ; 001a4: v_cmp_eq_u32_e32 vcc_lo, 0, v1
    dd 0x8b7e6a7e    ; 001a8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xca100081, 0x01020080    ; 001ac: v_dual_mov_b32 v1, 1 :: v_dual_mov_b32 v2, 0
    dd 0xd828002c, 0x00000102    ; 001b4: ds_or_b32 v2, v1 offset:44
    dd 0x8c7e017e    ; 001bc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 001c0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 001c4: s_barrier_signal -1
    dd 0x8121c13c    ; 001c8: s_add_co_i32 s33, s60, -1
    dd 0xbf0d803e    ; 001cc: s_bitcmp1_b32 s62, 0
    dd 0xbea40080    ; 001d0: s_mov_b32 s36, 0
    dd 0x9822c121    ; 001d4: s_cselect_b32 s34, s33, -1
    dd 0x8401043f    ; 001d8: s_lshl_b32 s1, s63, s4
    dd 0xbf94ffff    ; 001dc: s_barrier_wait 0xffff
    dd 0xd9d80028, 0x02000003    ; 001e0: ds_load_b64 v[2:3], v3 offset:40
    dd 0xbfc60000    ; 001e8: s_wait_dscnt 0x0
    dd 0x7e0a0503    ; 001ec: v_readfirstlane_b32 s5, v3
    dd 0xbf078005    ; 001f0: s_cmp_lg_u32 s5, 0
    dd 0x7e0a0502    ; 001f4: v_readfirstlane_b32 s5, v2
    dd 0x983f80c1    ; 001f8: s_cselect_b32 s63, -1, 0
    dd 0xbf870009    ; 001fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a3f7e    ; 00200: s_and_b32 vcc_lo, exec_lo, s63
    dd 0xbfa403ed    ; 00204: s_cbranch_vccnz 1005
    dd 0xbea50024    ; 00208: s_mov_b32 s37, s36
    dd 0xbea60024    ; 0020c: s_mov_b32 s38, s36
    dd 0xbea70024    ; 00210: s_mov_b32 s39, s36
    dd 0xbea80024    ; 00214: s_mov_b32 s40, s36
    dd 0xbea90024    ; 00218: s_mov_b32 s41, s36
    dd 0xbeaa0024    ; 0021c: s_mov_b32 s42, s36
    dd 0xbeab0024    ; 00220: s_mov_b32 s43, s36
    dd 0xbeac0024    ; 00224: s_mov_b32 s44, s36
    dd 0xbead0024    ; 00228: s_mov_b32 s45, s36
    dd 0xbeae0024    ; 0022c: s_mov_b32 s46, s36
    dd 0xbeaf0024    ; 00230: s_mov_b32 s47, s36
    dd 0xbeb00024    ; 00234: s_mov_b32 s48, s36
    dd 0xbeb10024    ; 00238: s_mov_b32 s49, s36
    dd 0xbeb20024    ; 0023c: s_mov_b32 s50, s36
    dd 0xbeb30024    ; 00240: s_mov_b32 s51, s36
    dd 0xbeb40024    ; 00244: s_mov_b32 s52, s36
    dd 0xbeb50024    ; 00248: s_mov_b32 s53, s36
    dd 0xbeb60024    ; 0024c: s_mov_b32 s54, s36
    dd 0xbeb70024    ; 00250: s_mov_b32 s55, s36
    dd 0xbeb80024    ; 00254: s_mov_b32 s56, s36
    dd 0xbeb90024    ; 00258: s_mov_b32 s57, s36
    dd 0xbeba0024    ; 0025c: s_mov_b32 s58, s36
    dd 0xbebb0024    ; 00260: s_mov_b32 s59, s36
    dd 0x7e083a24    ; 00264: v_mov_b64_e32 v[4:5], s[36:37]
    dd 0x7e0c3a26    ; 00268: v_mov_b64_e32 v[6:7], s[38:39]
    dd 0x7e103a28    ; 0026c: v_mov_b64_e32 v[8:9], s[40:41]
    dd 0x7e143a2a    ; 00270: v_mov_b64_e32 v[10:11], s[42:43]
    dd 0x7e183a2c    ; 00274: v_mov_b64_e32 v[12:13], s[44:45]
    dd 0x7e1c3a2e    ; 00278: v_mov_b64_e32 v[14:15], s[46:47]
    dd 0x7e203a30    ; 0027c: v_mov_b64_e32 v[16:17], s[48:49]
    dd 0x7e243a32    ; 00280: v_mov_b64_e32 v[18:19], s[50:51]
    dd 0x7e283a34    ; 00284: v_mov_b64_e32 v[20:21], s[52:53]
    dd 0x7e2c3a36    ; 00288: v_mov_b64_e32 v[22:23], s[54:55]
    dd 0x7e303a38    ; 0028c: v_mov_b64_e32 v[24:25], s[56:57]
    dd 0x7e343a3a    ; 00290: v_mov_b64_e32 v[26:27], s[58:59]
    dd 0x7e383a3c    ; 00294: v_mov_b64_e32 v[28:29], s[60:61]
    dd 0x7e3c3a3e    ; 00298: v_mov_b64_e32 v[30:31], s[62:63]
    dd 0x7e403a40    ; 0029c: v_mov_b64_e32 v[32:33], s[64:65]
    dd 0x7e443a42    ; 002a0: v_mov_b64_e32 v[34:35], s[66:67]
    dd 0xca220080, 0x3d3c0083    ; 002a4: v_dual_mov_b32 v61, 0 :: v_dual_lshlrev_b32 v60, 3, v0
    dd 0xb78100ff    ; 002ac: s_addk_co_i32 s1, 0xff
    dd 0xbf8701a4    ; 002b0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6c3b1e    ; 002b4: v_mov_b64_e32 v[54:55], v[30:31]
    dd 0xbf0aff01, 0x00000100    ; 002b8: s_cmp_lt_u32 s1, 0x100
    dd 0x7e743b22    ; 002c0: v_mov_b64_e32 v[58:59], v[34:35]
    dd 0x50047802    ; 002c4: v_add_nc_u64_e32 v[2:3], s[2:3], v[60:61]
    dd 0x7e703b20    ; 002c8: v_mov_b64_e32 v[56:57], v[32:33]
    dd 0x7e683b1c    ; 002cc: v_mov_b64_e32 v[52:53], v[28:29]
    dd 0x7e643b1a    ; 002d0: v_mov_b64_e32 v[50:51], v[26:27]
    dd 0x7e603b18    ; 002d4: v_mov_b64_e32 v[48:49], v[24:25]
    dd 0x7e5c3b16    ; 002d8: v_mov_b64_e32 v[46:47], v[22:23]
    dd 0x7e583b14    ; 002dc: v_mov_b64_e32 v[44:45], v[20:21]
    dd 0x7e543b12    ; 002e0: v_mov_b64_e32 v[42:43], v[18:19]
    dd 0x7e503b10    ; 002e4: v_mov_b64_e32 v[40:41], v[16:17]
    dd 0x7e4c3b0e    ; 002e8: v_mov_b64_e32 v[38:39], v[14:15]
    dd 0x7e483b0c    ; 002ec: v_mov_b64_e32 v[36:37], v[12:13]
    dd 0x7e443b0a    ; 002f0: v_mov_b64_e32 v[34:35], v[10:11]
    dd 0x7e403b08    ; 002f4: v_mov_b64_e32 v[32:33], v[8:9]
    dd 0x7e3c3b06    ; 002f8: v_mov_b64_e32 v[30:31], v[6:7]
    dd 0x7e383b04    ; 002fc: v_mov_b64_e32 v[28:29], v[4:5]
    dd 0x982980c1    ; 00300: s_cselect_b32 s41, -1, 0
    dd 0xbf870009    ; 00304: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a297e    ; 00308: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbfa30ce9    ; 0030c: s_cbranch_vccz 3305
    dd 0xbf08ff01, 0x000004ff    ; 00310: s_cmp_gt_u32 s1, 0x4ff
    dd 0x982880c1    ; 00318: s_cselect_b32 s40, -1, 0
    dd 0xbf0aff01, 0x00000500    ; 0031c: s_cmp_lt_u32 s1, 0x500
    dd 0xbfa10d38    ; 00324: s_cbranch_scc0 3384
    dd 0xbf08ff01, 0x000008ff    ; 00328: s_cmp_gt_u32 s1, 0x8ff
    dd 0x982780c1    ; 00330: s_cselect_b32 s39, -1, 0
    dd 0xbf0aff01, 0x00000900    ; 00334: s_cmp_lt_u32 s1, 0x900
    dd 0xbfa10d4f    ; 0033c: s_cbranch_scc0 3407
    dd 0xbf08ff01, 0x00000cff    ; 00340: s_cmp_gt_u32 s1, 0xcff
    dd 0x982680c1    ; 00348: s_cselect_b32 s38, -1, 0
    dd 0xbf0aff01, 0x00000d00    ; 0034c: s_cmp_lt_u32 s1, 0xd00
    dd 0xbfa10d66    ; 00354: s_cbranch_scc0 3430
    dd 0xbf08ff01, 0x000010ff    ; 00358: s_cmp_gt_u32 s1, 0x10ff
    dd 0x982580c1    ; 00360: s_cselect_b32 s37, -1, 0
    dd 0xbf0aff01, 0x00001100    ; 00364: s_cmp_lt_u32 s1, 0x1100
    dd 0xbfa10d7d    ; 0036c: s_cbranch_scc0 3453
    dd 0xbf08ff01, 0x000014ff    ; 00370: s_cmp_gt_u32 s1, 0x14ff
    dd 0x982380c1    ; 00378: s_cselect_b32 s35, -1, 0
    dd 0xbf0aff01, 0x00001500    ; 0037c: s_cmp_lt_u32 s1, 0x1500
    dd 0xbfa10d94    ; 00384: s_cbranch_scc0 3476
    dd 0x840104c1    ; 00388: s_lshl_b32 s1, -1, s4
    dd 0x8b6a297e    ; 0038c: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbe861e01    ; 00390: s_not_b32 s6, s1
    dd 0xbfa30dab    ; 00394: s_cbranch_vccz 3499
    dd 0x8b017e28    ; 00398: s_and_b32 s1, s40, exec_lo
    dd 0xbfa20ded    ; 0039c: s_cbranch_scc1 3565
    dd 0x8b017e27    ; 003a0: s_and_b32 s1, s39, exec_lo
    dd 0xbfa20e2f    ; 003a4: s_cbranch_scc1 3631
    dd 0x8b017e26    ; 003a8: s_and_b32 s1, s38, exec_lo
    dd 0xbfa20e71    ; 003ac: s_cbranch_scc1 3697
    dd 0x8b017e25    ; 003b0: s_and_b32 s1, s37, exec_lo
    dd 0xbfa20eb3    ; 003b4: s_cbranch_scc1 3763
    dd 0x8b017e23    ; 003b8: s_and_b32 s1, s35, exec_lo
    dd 0xbfa10042    ; 003bc: s_cbranch_scc0 66
    dd 0x380400ff, 0x00001700    ; 003c0: v_or_b32_e32 v2, 0x1700, v0
    dd 0x380200ff, 0x00001600    ; 003c8: v_or_b32_e32 v1, 0x1600, v0
    dd 0xd6340135, 0x1bfc0d00, 0x00001400    ; 003d0: v_bitop3_b32 v53, v0, s6, 0x1400 bitop3:0xc8
    dd 0xd6340136, 0x1bfc0d00, 0x00001500    ; 003dc: v_bitop3_b32 v54, v0, s6, 0x1500 bitop3:0xc8
    dd 0xd6340137, 0x1bfc0d00, 0x00001600    ; 003e8: v_bitop3_b32 v55, v0, s6, 0x1600 bitop3:0xc8
    dd 0xbf8701b4    ; 003f4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf555004, 0x00020004, 0x01000102    ; 003f8: v_dual_lshrrev_b32 v2, s4, v2 :: v_dual_lshrrev_b32 v1, s4, v1
    dd 0x380600ff, 0x00001400    ; 00404: v_or_b32_e32 v3, 0x1400, v0
    dd 0xd6340138, 0x1bfc0d00, 0x00001700    ; 0040c: v_bitop3_b32 v56, v0, s6, 0x1700 bitop3:0xc8
    dd 0xcf451082, 0x00020082, 0x01000102    ; 00418: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v1, 2, v1
    dd 0x386800ff, 0x00001500    ; 00424: v_or_b32_e32 v52, 0x1500, v0
    dd 0xbf870091    ; 0042c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555004, 0x00030004, 0x34003403    ; 00430: v_dual_lshrrev_b32 v3, s4, v3 :: v_dual_lshrrev_b32 v52, s4, v52
    dd 0xcf451082, 0x00030082, 0x34003403    ; 0043c: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_lshlrev_b32 v52, 2, v52
    dd 0xd8d80044, 0x01000001    ; 00448: ds_load_b32 v1, v1 offset:68
    dd 0xd8d80044, 0x02000002    ; 00450: ds_load_b32 v2, v2 offset:68
    dd 0xd8d80044, 0x03000003    ; 00458: ds_load_b32 v3, v3 offset:68
    dd 0xd8d80044, 0x34000034    ; 00460: ds_load_b32 v52, v52 offset:68
    dd 0xbfc60003    ; 00468: s_wait_dscnt 0x3
    dd 0xd4490002, 0x02020337    ; 0046c: v_cmp_lt_u32_e64 s2, v55, v1
    dd 0xbfc60002    ; 00474: s_wait_dscnt 0x2
    dd 0xd4490003, 0x02020538    ; 00478: v_cmp_lt_u32_e64 s3, v56, v2
    dd 0xbfc60001    ; 00480: s_wait_dscnt 0x1
    dd 0x7c920735    ; 00484: v_cmp_lt_u32_e32 vcc_lo, v53, v3
    dd 0xbfc60000    ; 00488: s_wait_dscnt 0x0
    dd 0xd4490001, 0x02026936    ; 0048c: v_cmp_lt_u32_e64 s1, v54, v52
    dd 0xcf249080, 0x021a0080, 0x1b031b1a    ; 00494: v_dual_cndmask_b32 v26, 0, v26, s2 :: v_dual_cndmask_b32 v27, 0, v27, s3
    dd 0xbf870002    ; 004a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249080, 0x6a180080, 0x19011918    ; 004a4: v_dual_cndmask_b32 v24, 0, v24, vcc_lo :: v_dual_cndmask_b32 v25, 0, v25, s1
    dd 0xcf249080, 0x6a300080, 0x31013130    ; 004b0: v_dual_cndmask_b32 v48, 0, v48, vcc_lo :: v_dual_cndmask_b32 v49, 0, v49, s1
    dd 0xcf249080, 0x02320080, 0x33033332    ; 004bc: v_dual_cndmask_b32 v50, 0, v50, s2 :: v_dual_cndmask_b32 v51, 0, v51, s3
    dd 0x8aa48105    ; 004c8: s_max_u32 s36, s5, 1
    dd 0xbf07c122    ; 004cc: s_cmp_lg_u32 s34, -1
    dd 0xd44b0013, 0x02023824    ; 004d0: v_cmp_le_u32_e64 s19, s36, v28
    dd 0x7c964224    ; 004d8: v_cmp_le_u32_e32 vcc_lo, s36, v33
    dd 0xd44b0007, 0x02025024    ; 004dc: v_cmp_le_u32_e64 s7, s36, v40
    dd 0xd44b0008, 0x02025224    ; 004e4: v_cmp_le_u32_e64 s8, s36, v41
    dd 0xd44b000b, 0x02025824    ; 004ec: v_cmp_le_u32_e64 s11, s36, v44
    dd 0xd5010053, 0x004e3880    ; 004f4: v_cndmask_b32_e64 v83, 0, v28, s19
    dd 0xd44b0013, 0x02023a24    ; 004fc: v_cmp_le_u32_e64 s19, s36, v29
    dd 0xd44b000c, 0x02025a24    ; 00504: v_cmp_le_u32_e64 s12, s36, v45
    dd 0xcf249080, 0x07280080, 0x37082939    ; 0050c: v_dual_cndmask_b32 v57, 0, v40, s7 :: v_dual_cndmask_b32 v55, 0, v41, s8
    dd 0xbf870003    ; 00518: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcf249080, 0x0b2c0080, 0x4f131d29    ; 0051c: v_dual_cndmask_b32 v41, 0, v44, s11 :: v_dual_cndmask_b32 v79, 0, v29, s19
    dd 0xd44b0013, 0x02023c24    ; 00528: v_cmp_le_u32_e64 s19, s36, v30
    dd 0xd44b0001, 0x02024424    ; 00530: v_cmp_le_u32_e64 s1, s36, v34
    dd 0xd44b0002, 0x02024624    ; 00538: v_cmp_le_u32_e64 s2, s36, v35
    dd 0xd44b0003, 0x02024824    ; 00540: v_cmp_le_u32_e64 s3, s36, v36
    dd 0xd44b0004, 0x02024a24    ; 00548: v_cmp_le_u32_e64 s4, s36, v37
    dd 0xd501004d, 0x004e3c80    ; 00550: v_cndmask_b32_e64 v77, 0, v30, s19
    dd 0xd44b0013, 0x02023e24    ; 00558: v_cmp_le_u32_e64 s19, s36, v31
    dd 0xcf249080, 0x01220080, 0x43022345    ; 00560: v_dual_cndmask_b32 v69, 0, v34, s1 :: v_dual_cndmask_b32 v67, 0, v35, s2
    dd 0xd44b0009, 0x02025424    ; 0056c: v_cmp_le_u32_e64 s9, s36, v42
    dd 0xcf249080, 0x03240080, 0x3f042541    ; 00574: v_dual_cndmask_b32 v65, 0, v36, s3 :: v_dual_cndmask_b32 v63, 0, v37, s4
    dd 0xbf870254    ; 00580: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_4)
    dd 0xd501004b, 0x004e3e80    ; 00584: v_cndmask_b32_e64 v75, 0, v31, s19
    dd 0xd44b0013, 0x02024024    ; 0058c: v_cmp_le_u32_e64 s19, s36, v32
    dd 0x028e4280    ; 00594: v_cndmask_b32_e32 v71, 0, v33, vcc_lo
    dd 0x7c9a0a22    ; 00598: v_cmp_ne_u32_e32 vcc_lo, s34, v5
    dd 0xd44b000a, 0x02025624    ; 0059c: v_cmp_le_u32_e64 s10, s36, v43
    dd 0xcf249080, 0x092a0080, 0x49132035    ; 005a4: v_dual_cndmask_b32 v53, 0, v42, s9 :: v_dual_cndmask_b32 v73, 0, v32, s19
    dd 0xca120080, 0x1c009e80    ; 005b0: v_dual_mov_b32 v28, 0 :: v_dual_cndmask_b32 v1, 0, v79
    dd 0x7c940822    ; 005b8: v_cmp_eq_u32_e32 vcc_lo, s34, v4
    dd 0xd44b0005, 0x02024c24    ; 005bc: v_cmp_le_u32_e64 s5, s36, v38
    dd 0xd44b0006, 0x02024e24    ; 005c4: v_cmp_le_u32_e64 s6, s36, v39
    dd 0xd501002b, 0x002a5680    ; 005cc: v_cndmask_b32_e64 v43, 0, v43, s10
    dd 0x28040353    ; 005d4: v_max_u32_e32 v2, v83, v1
    dd 0xd44b000d, 0x02025c24    ; 005d8: v_cmp_le_u32_e64 s13, s36, v46
    dd 0xbf870194    ; 005e0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x05260080, 0x3b06273d    ; 005e4: v_dual_cndmask_b32 v61, 0, v38, s5 :: v_dual_cndmask_b32 v59, 0, v39, s6
    dd 0xcf252102, 0x6a01009f, 0x2c400001    ; 005f0: v_dual_cndmask_b32 v1, v2, v1, vcc_lo :: v_dual_bitop2_b32 v44, 31, v0 bitop3:0x40
    dd 0x7c940c22    ; 005fc: v_cmp_eq_u32_e32 vcc_lo, s34, v6
    dd 0xd5010027, 0x00325a80    ; 00600: v_cndmask_b32_e64 v39, 0, v45, s12
    dd 0xd44b000e, 0x02025e24    ; 00608: v_cmp_le_u32_e64 s14, s36, v47
    dd 0xd5010025, 0x00365c80    ; 00610: v_cndmask_b32_e64 v37, 0, v46, s13
    dd 0x28049b01    ; 00618: v_max_u32_e32 v2, v1, v77
    dd 0xd44b000f, 0x02026024    ; 0061c: v_cmp_le_u32_e64 s15, s36, v48
    dd 0xd44b0010, 0x02026224    ; 00624: v_cmp_le_u32_e64 s16, s36, v49
    dd 0xd5010023, 0x003a5e80    ; 0062c: v_cndmask_b32_e64 v35, 0, v47, s14
    dd 0xd44b0011, 0x02026424    ; 00634: v_cmp_le_u32_e64 s17, s36, v50
    dd 0x02020302    ; 0063c: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c940e22    ; 00640: v_cmp_eq_u32_e32 vcc_lo, s34, v7
    dd 0xcf249080, 0x0f300080, 0x1f103121    ; 00644: v_dual_cndmask_b32 v33, 0, v48, s15 :: v_dual_cndmask_b32 v31, 0, v49, s16
    dd 0xd44b0012, 0x02026624    ; 00650: v_cmp_le_u32_e64 s18, s36, v51
    dd 0xbf8701c4    ; 00658: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x28049701    ; 0065c: v_max_u32_e32 v2, v1, v75
    dd 0xd501001d, 0x00466480    ; 00660: v_cndmask_b32_e64 v29, 0, v50, s17
    dd 0x828a803d    ; 00668: s_sub_co_ci_u32 s10, s61, 0
    dd 0xd44a0001, 0x020200ff, 0x000000ff    ; 0066c: v_cmp_eq_u32_e64 s1, 0xff, v0
    dd 0xcf249080, 0x12330102, 0x016a0103    ; 00678: v_dual_cndmask_b32 v3, 0, v51, s18 :: v_dual_cndmask_b32 v1, v2, v1, vcc_lo
    dd 0x7c941022    ; 00684: v_cmp_eq_u32_e32 vcc_lo, s34, v8
    dd 0xd44a0002, 0x02025880    ; 00688: v_cmp_eq_u32_e64 s2, 0, v44
    dd 0xd44c0003, 0x02025882    ; 00690: v_cmp_gt_u32_e64 s3, 2, v44
    dd 0xd44c0004, 0x02025884    ; 00698: v_cmp_gt_u32_e64 s4, 4, v44
    dd 0x28049301    ; 006a0: v_max_u32_e32 v2, v1, v73
    dd 0xd44c0005, 0x02025888    ; 006a4: v_cmp_gt_u32_e64 s5, 8, v44
    dd 0xd44c0006, 0x02025890    ; 006ac: v_cmp_gt_u32_e64 s6, 16, v44
    dd 0xd44a0007, 0x0202589f    ; 006b4: v_cmp_eq_u32_e64 s7, 31, v44
    dd 0xbf8701b4    ; 006bc: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xca120081, 0x28000302    ; 006c0: v_dual_mov_b32 v40, 1 :: v_dual_cndmask_b32 v1, v2, v1
    dd 0x7c941222    ; 006c8: v_cmp_eq_u32_e32 vcc_lo, s34, v9
    dd 0x7e5402c1    ; 006cc: v_mov_b32_e32 v42, -1
    dd 0x28048f01    ; 006d0: v_max_u32_e32 v2, v1, v71
    dd 0xbf870121    ; 006d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 006d8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c941422    ; 006dc: v_cmp_eq_u32_e32 vcc_lo, s34, v10
    dd 0x28048b01    ; 006e0: v_max_u32_e32 v2, v1, v69
    dd 0xbf870121    ; 006e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 006e8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c941622    ; 006ec: v_cmp_eq_u32_e32 vcc_lo, s34, v11
    dd 0x28048701    ; 006f0: v_max_u32_e32 v2, v1, v67
    dd 0xbf870121    ; 006f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 006f8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c941822    ; 006fc: v_cmp_eq_u32_e32 vcc_lo, s34, v12
    dd 0x28048301    ; 00700: v_max_u32_e32 v2, v1, v65
    dd 0xbf870121    ; 00704: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00708: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c941a22    ; 0070c: v_cmp_eq_u32_e32 vcc_lo, s34, v13
    dd 0x28047f01    ; 00710: v_max_u32_e32 v2, v1, v63
    dd 0xbf870121    ; 00714: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00718: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c941c22    ; 0071c: v_cmp_eq_u32_e32 vcc_lo, s34, v14
    dd 0x28047b01    ; 00720: v_max_u32_e32 v2, v1, v61
    dd 0xbf870121    ; 00724: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00728: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c941e22    ; 0072c: v_cmp_eq_u32_e32 vcc_lo, s34, v15
    dd 0x28047701    ; 00730: v_max_u32_e32 v2, v1, v59
    dd 0xbf870121    ; 00734: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00738: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942022    ; 0073c: v_cmp_eq_u32_e32 vcc_lo, s34, v16
    dd 0x28047301    ; 00740: v_max_u32_e32 v2, v1, v57
    dd 0xbf870121    ; 00744: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00748: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942222    ; 0074c: v_cmp_eq_u32_e32 vcc_lo, s34, v17
    dd 0x28046f01    ; 00750: v_max_u32_e32 v2, v1, v55
    dd 0xbf870121    ; 00754: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00758: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942422    ; 0075c: v_cmp_eq_u32_e32 vcc_lo, s34, v18
    dd 0x28046b01    ; 00760: v_max_u32_e32 v2, v1, v53
    dd 0xbf870121    ; 00764: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00768: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942622    ; 0076c: v_cmp_eq_u32_e32 vcc_lo, s34, v19
    dd 0x28045701    ; 00770: v_max_u32_e32 v2, v1, v43
    dd 0xbf870121    ; 00774: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00778: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942822    ; 0077c: v_cmp_eq_u32_e32 vcc_lo, s34, v20
    dd 0x28045301    ; 00780: v_max_u32_e32 v2, v1, v41
    dd 0xbf870121    ; 00784: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00788: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942a22    ; 0078c: v_cmp_eq_u32_e32 vcc_lo, s34, v21
    dd 0x28044f01    ; 00790: v_max_u32_e32 v2, v1, v39
    dd 0xbf870121    ; 00794: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 00798: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942c22    ; 0079c: v_cmp_eq_u32_e32 vcc_lo, s34, v22
    dd 0x28044b01    ; 007a0: v_max_u32_e32 v2, v1, v37
    dd 0xbf870121    ; 007a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 007a8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c942e22    ; 007ac: v_cmp_eq_u32_e32 vcc_lo, s34, v23
    dd 0x28044701    ; 007b0: v_max_u32_e32 v2, v1, v35
    dd 0xbf870121    ; 007b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 007b8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c943022    ; 007bc: v_cmp_eq_u32_e32 vcc_lo, s34, v24
    dd 0x28044301    ; 007c0: v_max_u32_e32 v2, v1, v33
    dd 0xbf870121    ; 007c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 007c8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c943222    ; 007cc: v_cmp_eq_u32_e32 vcc_lo, s34, v25
    dd 0x28043f01    ; 007d0: v_max_u32_e32 v2, v1, v31
    dd 0xbf870121    ; 007d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 007d8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c943422    ; 007dc: v_cmp_eq_u32_e32 vcc_lo, s34, v26
    dd 0x28043b01    ; 007e0: v_max_u32_e32 v2, v1, v29
    dd 0xbf870121    ; 007e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x02020302    ; 007e8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0x7c943622    ; 007ec: v_cmp_eq_u32_e32 vcc_lo, s34, v27
    dd 0x28040701    ; 007f0: v_max_u32_e32 v2, v1, v3
    dd 0xbf870001    ; 007f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x02020302    ; 007f8: v_cndmask_b32_e32 v1, v2, v1, vcc_lo
    dd 0xd8200020, 0x0000011c    ; 007fc: ds_max_u32 v28, v1 offset:32
    dd 0xbfc60000    ; 00804: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00808: s_barrier_signal -1
    dd 0xbf94ffff    ; 0080c: s_barrier_wait 0xffff
    dd 0xd8d80020, 0x0100001c    ; 00810: ds_load_b32 v1, v28 offset:32
    dd 0xbfc60000    ; 00818: s_wait_dscnt 0x0
    dd 0x7e160501    ; 0081c: v_readfirstlane_b32 s11, v1
    dd 0x30020082    ; 00820: v_lshlrev_b32_e32 v1, 2, v0
    dd 0xbf0a240b    ; 00824: s_cmp_lt_u32 s11, s36
    dd 0xbf870001    ; 00828: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a0402ff, 0x0000007c    ; 0082c: v_add_nc_u32_e32 v2, 0x7c, v1
    dd 0x4a4402ff, 0x00000078    ; 00834: v_add_nc_u32_e32 v34, 0x78, v1
    dd 0x4a4802ff, 0x00000070    ; 0083c: v_add_nc_u32_e32 v36, 0x70, v1
    dd 0x4a4c02ff, 0x00000060    ; 00844: v_add_nc_u32_e32 v38, 0x60, v1
    dd 0xd634051e, 0x8bfd8101, 0x0000007c    ; 0084c: v_bitop3_b32 v30, v1, 64, 0x7c bitop3:0x6c
    dd 0x364004ff, 0x0000007c    ; 00858: v_and_b32_e32 v32, 0x7c, v2
    dd 0x364444ff, 0x0000007c    ; 00860: v_and_b32_e32 v34, 0x7c, v34
    dd 0x364848ff, 0x0000007c    ; 00868: v_and_b32_e32 v36, 0x7c, v36
    dd 0x364c4cff, 0x0000007c    ; 00870: v_and_b32_e32 v38, 0x7c, v38
    dd 0x980980c1    ; 00878: s_cselect_b32 s9, -1, 0
    dd 0x84088540    ; 0087c: s_lshl_b32 s8, s64, 5
    dd 0xbf870009    ; 00880: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b0cff08, 0x00001c00    ; 00884: s_and_b32 s12, s8, 0x1c00
    dd 0xbfa00004    ; 0088c: s_branch 4
    dd 0xbe8f0080    ; 00890: s_mov_b32 s15, 0
    dd 0xbf870009    ; 00894: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a0f7e    ; 00898: s_and_b32 vcc_lo, exec_lo, s15
    dd 0xbfa30242    ; 0089c: s_cbranch_vccz 578
    dd 0x8b6a097e    ; 008a0: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa4023f    ; 008a4: s_cbranch_vccnz 575
    dd 0x8188240b    ; 008a8: s_sub_co_i32 s8, s11, s36
    dd 0xbf870499    ; 008ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe890a08    ; 008b0: s_clz_i32_u32 s9, s8
    dd 0x81890998    ; 008b4: s_sub_co_i32 s9, 24, s9
    dd 0xbf08ff08, 0x000000ff    ; 008b8: s_cmp_gt_u32 s8, 0xff
    dd 0x980d8009    ; 008c0: s_cselect_b32 s13, s9, 0
    dd 0x8b6a297e    ; 008c4: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbfa3000b    ; 008c8: s_cbranch_vccz 11
    dd 0x8b087e28    ; 008cc: s_and_b32 s8, s40, exec_lo
    dd 0xbfa20048    ; 008d0: s_cbranch_scc1 72
    dd 0x8b087e27    ; 008d4: s_and_b32 s8, s39, exec_lo
    dd 0xbfa20085    ; 008d8: s_cbranch_scc1 133
    dd 0x8b087e26    ; 008dc: s_and_b32 s8, s38, exec_lo
    dd 0xbfa200c2    ; 008e0: s_cbranch_scc1 194
    dd 0x8b087e25    ; 008e4: s_and_b32 s8, s37, exec_lo
    dd 0xbfa200ff    ; 008e8: s_cbranch_scc1 255
    dd 0x8b087e23    ; 008ec: s_and_b32 s8, s35, exec_lo
    dd 0xbfa2013c    ; 008f0: s_cbranch_scc1 316
    dd 0xbfa00177    ; 008f4: s_branch 375
    dd 0x7c96a624    ; 008f8: v_cmp_le_u32_e32 vcc_lo, s36, v83
    dd 0xd44e0008, 0x0202a60b    ; 008fc: v_cmp_ge_u32_e64 s8, s11, v83
    dd 0x8b09086a    ; 00904: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00908: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 0090c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00910: s_cbranch_execz 7
    dd 0x4c02a60b    ; 00914: v_sub_nc_u32_e32 v1, s11, v83
    dd 0xbf870091    ; 00918: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 0091c: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00920: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00928: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00930: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969e24    ; 00934: v_cmp_le_u32_e32 vcc_lo, s36, v79
    dd 0xd44e0008, 0x02029e0b    ; 00938: v_cmp_ge_u32_e64 s8, s11, v79
    dd 0x8b09086a    ; 00940: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00944: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00948: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 0094c: s_cbranch_execz 7
    dd 0x4c029e0b    ; 00950: v_sub_nc_u32_e32 v1, s11, v79
    dd 0xbf870091    ; 00954: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00958: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 0095c: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00964: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 0096c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969a24    ; 00970: v_cmp_le_u32_e32 vcc_lo, s36, v77
    dd 0xd44e0008, 0x02029a0b    ; 00974: v_cmp_ge_u32_e64 s8, s11, v77
    dd 0x8b09086a    ; 0097c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00980: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00984: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00988: s_cbranch_execz 7
    dd 0x4c029a0b    ; 0098c: v_sub_nc_u32_e32 v1, s11, v77
    dd 0xbf870091    ; 00990: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00994: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00998: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 009a0: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 009a8: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c969624    ; 009ac: v_cmp_le_u32_e32 vcc_lo, s36, v75
    dd 0xd44e0008, 0x0202960b    ; 009b0: v_cmp_ge_u32_e64 s8, s11, v75
    dd 0x8b09086a    ; 009b8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 009bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 009c0: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 009c4: s_cbranch_execz 7
    dd 0x4c02960b    ; 009c8: v_sub_nc_u32_e32 v1, s11, v75
    dd 0xbf870091    ; 009cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 009d0: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 009d4: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 009dc: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 009e4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 009e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e28    ; 009ec: s_and_b32 s8, s40, exec_lo
    dd 0xbfa1ffb8    ; 009f0: s_cbranch_scc0 65464
    dd 0x7c969224    ; 009f4: v_cmp_le_u32_e32 vcc_lo, s36, v73
    dd 0xd44e0008, 0x0202920b    ; 009f8: v_cmp_ge_u32_e64 s8, s11, v73
    dd 0x8b09086a    ; 00a00: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00a04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00a08: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00a0c: s_cbranch_execz 7
    dd 0x4c02920b    ; 00a10: v_sub_nc_u32_e32 v1, s11, v73
    dd 0xbf870091    ; 00a14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00a18: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00a1c: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00a24: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00a2c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968e24    ; 00a30: v_cmp_le_u32_e32 vcc_lo, s36, v71
    dd 0xd44e0008, 0x02028e0b    ; 00a34: v_cmp_ge_u32_e64 s8, s11, v71
    dd 0x8b09086a    ; 00a3c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00a40: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00a44: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00a48: s_cbranch_execz 7
    dd 0x4c028e0b    ; 00a4c: v_sub_nc_u32_e32 v1, s11, v71
    dd 0xbf870091    ; 00a50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00a54: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00a58: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00a60: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00a68: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968a24    ; 00a6c: v_cmp_le_u32_e32 vcc_lo, s36, v69
    dd 0xd44e0008, 0x02028a0b    ; 00a70: v_cmp_ge_u32_e64 s8, s11, v69
    dd 0x8b09086a    ; 00a78: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00a7c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00a80: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00a84: s_cbranch_execz 7
    dd 0x4c028a0b    ; 00a88: v_sub_nc_u32_e32 v1, s11, v69
    dd 0xbf870091    ; 00a8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00a90: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00a94: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00a9c: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00aa4: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c968624    ; 00aa8: v_cmp_le_u32_e32 vcc_lo, s36, v67
    dd 0xd44e0008, 0x0202860b    ; 00aac: v_cmp_ge_u32_e64 s8, s11, v67
    dd 0x8b09086a    ; 00ab4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00ab8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00abc: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00ac0: s_cbranch_execz 7
    dd 0x4c02860b    ; 00ac4: v_sub_nc_u32_e32 v1, s11, v67
    dd 0xbf870091    ; 00ac8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00acc: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00ad0: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00ad8: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00ae0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 00ae4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e27    ; 00ae8: s_and_b32 s8, s39, exec_lo
    dd 0xbfa1ff7b    ; 00aec: s_cbranch_scc0 65403
    dd 0x7c968224    ; 00af0: v_cmp_le_u32_e32 vcc_lo, s36, v65
    dd 0xd44e0008, 0x0202820b    ; 00af4: v_cmp_ge_u32_e64 s8, s11, v65
    dd 0x8b09086a    ; 00afc: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00b00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00b04: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00b08: s_cbranch_execz 7
    dd 0x4c02820b    ; 00b0c: v_sub_nc_u32_e32 v1, s11, v65
    dd 0xbf870091    ; 00b10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00b14: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00b18: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00b20: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00b28: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967e24    ; 00b2c: v_cmp_le_u32_e32 vcc_lo, s36, v63
    dd 0xd44e0008, 0x02027e0b    ; 00b30: v_cmp_ge_u32_e64 s8, s11, v63
    dd 0x8b09086a    ; 00b38: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00b3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00b40: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00b44: s_cbranch_execz 7
    dd 0x4c027e0b    ; 00b48: v_sub_nc_u32_e32 v1, s11, v63
    dd 0xbf870091    ; 00b4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00b50: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00b54: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00b5c: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00b64: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967a24    ; 00b68: v_cmp_le_u32_e32 vcc_lo, s36, v61
    dd 0xd44e0008, 0x02027a0b    ; 00b6c: v_cmp_ge_u32_e64 s8, s11, v61
    dd 0x8b09086a    ; 00b74: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00b78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00b7c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00b80: s_cbranch_execz 7
    dd 0x4c027a0b    ; 00b84: v_sub_nc_u32_e32 v1, s11, v61
    dd 0xbf870091    ; 00b88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00b8c: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00b90: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00b98: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00ba0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c967624    ; 00ba4: v_cmp_le_u32_e32 vcc_lo, s36, v59
    dd 0xd44e0008, 0x0202760b    ; 00ba8: v_cmp_ge_u32_e64 s8, s11, v59
    dd 0x8b09086a    ; 00bb0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00bb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00bb8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00bbc: s_cbranch_execz 7
    dd 0x4c02760b    ; 00bc0: v_sub_nc_u32_e32 v1, s11, v59
    dd 0xbf870091    ; 00bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00bc8: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00bcc: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00bd4: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00bdc: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 00be0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e26    ; 00be4: s_and_b32 s8, s38, exec_lo
    dd 0xbfa1ff3e    ; 00be8: s_cbranch_scc0 65342
    dd 0x7c967224    ; 00bec: v_cmp_le_u32_e32 vcc_lo, s36, v57
    dd 0xd44e0008, 0x0202720b    ; 00bf0: v_cmp_ge_u32_e64 s8, s11, v57
    dd 0x8b09086a    ; 00bf8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00bfc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00c00: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00c04: s_cbranch_execz 7
    dd 0x4c02720b    ; 00c08: v_sub_nc_u32_e32 v1, s11, v57
    dd 0xbf870091    ; 00c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00c10: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00c14: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00c1c: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00c24: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966e24    ; 00c28: v_cmp_le_u32_e32 vcc_lo, s36, v55
    dd 0xd44e0008, 0x02026e0b    ; 00c2c: v_cmp_ge_u32_e64 s8, s11, v55
    dd 0x8b09086a    ; 00c34: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00c38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00c3c: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00c40: s_cbranch_execz 7
    dd 0x4c026e0b    ; 00c44: v_sub_nc_u32_e32 v1, s11, v55
    dd 0xbf870091    ; 00c48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00c4c: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00c50: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00c58: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00c60: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c966a24    ; 00c64: v_cmp_le_u32_e32 vcc_lo, s36, v53
    dd 0xd44e0008, 0x02026a0b    ; 00c68: v_cmp_ge_u32_e64 s8, s11, v53
    dd 0x8b09086a    ; 00c70: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00c74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00c78: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00c7c: s_cbranch_execz 7
    dd 0x4c026a0b    ; 00c80: v_sub_nc_u32_e32 v1, s11, v53
    dd 0xbf870091    ; 00c84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00c88: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00c8c: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00c94: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00c9c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c965624    ; 00ca0: v_cmp_le_u32_e32 vcc_lo, s36, v43
    dd 0xd44e0008, 0x0202560b    ; 00ca4: v_cmp_ge_u32_e64 s8, s11, v43
    dd 0x8b09086a    ; 00cac: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00cb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00cb4: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00cb8: s_cbranch_execz 7
    dd 0x4c02560b    ; 00cbc: v_sub_nc_u32_e32 v1, s11, v43
    dd 0xbf870091    ; 00cc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00cc4: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00cc8: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00cd0: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00cd8: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 00cdc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e25    ; 00ce0: s_and_b32 s8, s37, exec_lo
    dd 0xbfa1ff01    ; 00ce4: s_cbranch_scc0 65281
    dd 0x7c965224    ; 00ce8: v_cmp_le_u32_e32 vcc_lo, s36, v41
    dd 0xd44e0008, 0x0202520b    ; 00cec: v_cmp_ge_u32_e64 s8, s11, v41
    dd 0x8b09086a    ; 00cf4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00cf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00cfc: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00d00: s_cbranch_execz 7
    dd 0x4c02520b    ; 00d04: v_sub_nc_u32_e32 v1, s11, v41
    dd 0xbf870091    ; 00d08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00d0c: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00d10: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00d18: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00d20: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964e24    ; 00d24: v_cmp_le_u32_e32 vcc_lo, s36, v39
    dd 0xd44e0008, 0x02024e0b    ; 00d28: v_cmp_ge_u32_e64 s8, s11, v39
    dd 0x8b09086a    ; 00d30: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00d34: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00d38: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00d3c: s_cbranch_execz 7
    dd 0x4c024e0b    ; 00d40: v_sub_nc_u32_e32 v1, s11, v39
    dd 0xbf870091    ; 00d44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00d48: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00d4c: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00d54: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00d5c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964a24    ; 00d60: v_cmp_le_u32_e32 vcc_lo, s36, v37
    dd 0xd44e0008, 0x02024a0b    ; 00d64: v_cmp_ge_u32_e64 s8, s11, v37
    dd 0x8b09086a    ; 00d6c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00d70: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00d74: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00d78: s_cbranch_execz 7
    dd 0x4c024a0b    ; 00d7c: v_sub_nc_u32_e32 v1, s11, v37
    dd 0xbf870091    ; 00d80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00d84: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00d88: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00d90: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00d98: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c964624    ; 00d9c: v_cmp_le_u32_e32 vcc_lo, s36, v35
    dd 0xd44e0008, 0x0202460b    ; 00da0: v_cmp_ge_u32_e64 s8, s11, v35
    dd 0x8b09086a    ; 00da8: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00dac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00db0: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00db4: s_cbranch_execz 7
    dd 0x4c02460b    ; 00db8: v_sub_nc_u32_e32 v1, s11, v35
    dd 0xbf870091    ; 00dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00dc0: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00dc4: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00dcc: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00dd4: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbf870009    ; 00dd8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b087e23    ; 00ddc: s_and_b32 s8, s35, exec_lo
    dd 0xbfa1003c    ; 00de0: s_cbranch_scc0 60
    dd 0x7c964224    ; 00de4: v_cmp_le_u32_e32 vcc_lo, s36, v33
    dd 0xd44e0008, 0x0202420b    ; 00de8: v_cmp_ge_u32_e64 s8, s11, v33
    dd 0x8b09086a    ; 00df0: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00df4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00df8: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00dfc: s_cbranch_execz 7
    dd 0x4c02420b    ; 00e00: v_sub_nc_u32_e32 v1, s11, v33
    dd 0xbf870091    ; 00e04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00e08: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00e0c: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00e14: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00e1c: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963e24    ; 00e20: v_cmp_le_u32_e32 vcc_lo, s36, v31
    dd 0xd44e0008, 0x02023e0b    ; 00e24: v_cmp_ge_u32_e64 s8, s11, v31
    dd 0x8b09086a    ; 00e2c: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00e30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00e34: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00e38: s_cbranch_execz 7
    dd 0x4c023e0b    ; 00e3c: v_sub_nc_u32_e32 v1, s11, v31
    dd 0xbf870091    ; 00e40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00e44: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00e48: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00e50: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00e58: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c963a24    ; 00e5c: v_cmp_le_u32_e32 vcc_lo, s36, v29
    dd 0xd44e0008, 0x02023a0b    ; 00e60: v_cmp_ge_u32_e64 s8, s11, v29
    dd 0x8b09086a    ; 00e68: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00e6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00e70: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00e74: s_cbranch_execz 7
    dd 0x4c023a0b    ; 00e78: v_sub_nc_u32_e32 v1, s11, v29
    dd 0xbf870091    ; 00e7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00e80: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00e84: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00e8c: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00e94: s_or_b32 exec_lo, exec_lo, s8
    dd 0x7c960624    ; 00e98: v_cmp_le_u32_e32 vcc_lo, s36, v3
    dd 0xd44e0008, 0x0202060b    ; 00e9c: v_cmp_ge_u32_e64 s8, s11, v3
    dd 0x8b09086a    ; 00ea4: s_and_b32 s9, vcc_lo, s8
    dd 0xbf870009    ; 00ea8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 00eac: s_and_saveexec_b32 s8, s9
    dd 0xbfa50007    ; 00eb0: s_cbranch_execz 7
    dd 0x4c02060b    ; 00eb4: v_sub_nc_u32_e32 v1, s11, v3
    dd 0xbf870091    ; 00eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3202020d    ; 00ebc: v_lshrrev_b32_e32 v1, s13, v1
    dd 0xd6460001, 0x00310501    ; 00ec0: v_lshl_add_u32 v1, v1, 2, s12
    dd 0xd8001148, 0x00002801    ; 00ec8: ds_add_u32 v1, v40 offset:4424
    dd 0x8c7e087e    ; 00ed0: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 00ed4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 00ed8: s_barrier_signal -1
    dd 0x4a5aa0ff, 0x00000048    ; 00edc: v_add_nc_u32_e32 v45, 0x48, v80
    dd 0x7e100500    ; 00ee4: v_readfirstlane_b32 s8, v0
    dd 0x85098508    ; 00ee8: s_lshr_b32 s9, s8, 5
    dd 0xbf94ffff    ; 00eec: s_barrier_wait 0xffff
    dd 0xd8e01511, 0x2e00002d    ; 00ef0: ds_load_2addr_stride64_b32 v[46:47], v45 offset0:17 offset1:21
    dd 0xd8e01d19, 0x3000002d    ; 00ef8: ds_load_2addr_stride64_b32 v[48:49], v45 offset0:25 offset1:29
    dd 0xd8e02521, 0x3200002d    ; 00f00: ds_load_2addr_stride64_b32 v[50:51], v45 offset0:33 offset1:37
    dd 0xd8e02d29, 0x5400002d    ; 00f08: ds_load_2addr_stride64_b32 v[84:85], v45 offset0:41 offset1:45
    dd 0xd83c1511, 0x001c1c2d    ; 00f10: ds_store_2addr_stride64_b32 v45, v28, v28 offset0:17 offset1:21
    dd 0xd83c1d19, 0x001c1c2d    ; 00f18: ds_store_2addr_stride64_b32 v45, v28, v28 offset0:25 offset1:29
    dd 0xd83c2521, 0x001c1c2d    ; 00f20: ds_store_2addr_stride64_b32 v45, v28, v28 offset0:33 offset1:37
    dd 0xd83c2d29, 0x001c1c2d    ; 00f28: ds_store_2addr_stride64_b32 v45, v28, v28 offset0:41 offset1:45
    dd 0xbfc60007    ; 00f30: s_wait_dscnt 0x7
    dd 0x4a025d2f    ; 00f34: v_add_nc_u32_e32 v1, v47, v46
    dd 0xbfc60006    ; 00f38: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 00f3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x04c60330    ; 00f40: v_add3_u32 v1, v48, v1, v49
    dd 0xbfc60005    ; 00f48: s_wait_dscnt 0x5
    dd 0xd6550001, 0x04ce0332    ; 00f4c: v_add3_u32 v1, v50, v1, v51
    dd 0xbfc60004    ; 00f54: s_wait_dscnt 0x4
    dd 0xbf8700c1    ; 00f58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6550001, 0x05560354    ; 00f5c: v_add3_u32 v1, v84, v1, v85
    dd 0xdacc0000, 0x02000120    ; 00f64: ds_bpermute_b32 v2, v32, v1
    dd 0xbfc60000    ; 00f6c: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00090102    ; 00f70: v_cndmask_b32_e64 v2, v2, 0, s2
    dd 0x4a040302    ; 00f78: v_add_nc_u32_e32 v2, v2, v1
    dd 0xdacc0000, 0x2e000222    ; 00f7c: ds_bpermute_b32 v46, v34, v2
    dd 0xbfc60000    ; 00f84: s_wait_dscnt 0x0
    dd 0xd501002e, 0x000d012e    ; 00f88: v_cndmask_b32_e64 v46, v46, 0, s3
    dd 0xbf8700c1    ; 00f90: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a04052e    ; 00f94: v_add_nc_u32_e32 v2, v46, v2
    dd 0xdacc0000, 0x2e000224    ; 00f98: ds_bpermute_b32 v46, v36, v2
    dd 0xbfc60000    ; 00fa0: s_wait_dscnt 0x0
    dd 0xd501002e, 0x0011012e    ; 00fa4: v_cndmask_b32_e64 v46, v46, 0, s4
    dd 0x4a04052e    ; 00fac: v_add_nc_u32_e32 v2, v46, v2
    dd 0xdacc0000, 0x2e000226    ; 00fb0: ds_bpermute_b32 v46, v38, v2
    dd 0xbfc60000    ; 00fb8: s_wait_dscnt 0x0
    dd 0xd501002e, 0x0015012e    ; 00fbc: v_cndmask_b32_e64 v46, v46, 0, s5
    dd 0xbf8700c1    ; 00fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a04052e    ; 00fc8: v_add_nc_u32_e32 v2, v46, v2
    dd 0xdacc0000, 0x2e00021e    ; 00fcc: ds_bpermute_b32 v46, v30, v2
    dd 0xbfc60000    ; 00fd4: s_wait_dscnt 0x0
    dd 0xd501002e, 0x0019012e    ; 00fd8: v_cndmask_b32_e64 v46, v46, 0, s6
    dd 0x4a04052e    ; 00fe0: v_add_nc_u32_e32 v2, v46, v2
    dd 0xbe8e2007    ; 00fe4: s_and_saveexec_b32 s14, s7
    dd 0x840f8209    ; 00fe8: s_lshl_b32 s15, s9, 2
    dd 0xbf870009    ; 00fec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e5a020f    ; 00ff0: v_mov_b32_e32 v45, s15
    dd 0xd8340000, 0x0000022d    ; 00ff4: ds_store_b32 v45, v2
    dd 0x8c7e0e7e    ; 00ffc: s_or_b32 exec_lo, exec_lo, s14
    dd 0xbfc60000    ; 01000: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01004: s_barrier_signal -1
    dd 0xbf078009    ; 01008: s_cmp_lg_u32 s9, 0
    dd 0x986a80c1    ; 0100c: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf08    ; 01010: s_cmp_gt_u32 s8, 63
    dd 0xbf94ffff    ; 01014: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x2e00001c    ; 01018: ds_load_b128 v[46:49], v28
    dd 0xdbf80010, 0x3200001c    ; 01020: ds_load_b96 v[50:52], v28 offset:16
    dd 0xbfc60001    ; 01028: s_wait_dscnt 0x1
    dd 0x025a5c80    ; 0102c: v_cndmask_b32_e32 v45, 0, v46, vcc_lo
    dd 0x986a80c1    ; 01030: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000005f    ; 01034: s_cmp_gt_u32 s8, 0x5f
    dd 0x025c5e80    ; 0103c: v_cndmask_b32_e32 v46, 0, v47, vcc_lo
    dd 0x986a80c1    ; 01040: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff08, 0x0000007f    ; 01044: s_cmp_gt_u32 s8, 0x7f
    dd 0x025e6080    ; 0104c: v_cndmask_b32_e32 v47, 0, v48, vcc_lo
    dd 0x986a80c1    ; 01050: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a5a5b2e    ; 01054: v_add_nc_u32_e32 v45, v46, v45
    dd 0x025c6280    ; 01058: v_cndmask_b32_e32 v46, 0, v49, vcc_lo
    dd 0xbf08ff08, 0x0000009f    ; 0105c: s_cmp_gt_u32 s8, 0x9f
    dd 0x986a80c1    ; 01064: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 01068: s_wait_dscnt 0x0
    dd 0xcf40912d, 0x002f0080, 0x2f6a322d    ; 0106c: v_dual_add_nc_u32 v45, v45, v47 :: v_dual_cndmask_b32 v47, 0, v50, vcc_lo
    dd 0xbf08ff08, 0x000000bf    ; 01078: s_cmp_gt_u32 s8, 0xbf
    dd 0x986a80c1    ; 01080: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870001    ; 01084: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca606680, 0x2e2c5d2d    ; 01088: v_dual_cndmask_b32 v46, 0, v51 :: v_dual_add_nc_u32 v45, v45, v46
    dd 0xbf08ff08, 0x000000df    ; 01090: s_cmp_gt_u32 s8, 0xdf
    dd 0x986a80c1    ; 01098: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 0109c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf40912d, 0x002f0080, 0x2f6a342d    ; 010a0: v_dual_add_nc_u32 v45, v45, v47 :: v_dual_cndmask_b32 v47, 0, v52, vcc_lo
    dd 0xbf870091    ; 010ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a5a5d2d    ; 010b0: v_add_nc_u32_e32 v45, v45, v46
    dd 0xd655002d, 0x040a5f2d    ; 010b4: v_add3_u32 v45, v45, v47, v2
    dd 0xbf8701b1    ; 010bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0x4c04032d    ; 010c0: v_sub_nc_u32_e32 v2, v45, v1
    dd 0xd44b0009, 0x02025a0a    ; 010c4: v_cmp_le_u32_e64 s9, s10, v45
    dd 0x7c985a0a    ; 010cc: v_cmp_gt_u32_e32 vcc_lo, s10, v45
    dd 0xd44c0008, 0x0202040a    ; 010d0: v_cmp_gt_u32_e64 s8, s10, v2
    dd 0x8b090809    ; 010d8: s_and_b32 s9, s9, s8
    dd 0xbf870009    ; 010dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 010e0: s_and_saveexec_b32 s8, s9
    dd 0x4c04040a    ; 010e4: v_sub_nc_u32_e32 v2, s10, v2
    dd 0xdb780030, 0x0000001c    ; 010e8: ds_store_b96 v28, v[0:2] offset:48
    dd 0x8c7e087e    ; 010f0: s_or_b32 exec_lo, exec_lo, s8
    dd 0x8b096a01    ; 010f4: s_and_b32 s9, s1, vcc_lo
    dd 0xbf870009    ; 010f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe882009    ; 010fc: s_and_saveexec_b32 s8, s9
    dd 0xd8340034, 0x00002a1c    ; 01100: ds_store_b32 v28, v42 offset:52
    dd 0x8c7e087e    ; 01108: s_or_b32 exec_lo, exec_lo, s8
    dd 0xbfc60000    ; 0110c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01110: s_barrier_signal -1
    dd 0xbe8e0080    ; 01114: s_mov_b32 s14, 0
    dd 0xbe8900c1    ; 01118: s_mov_b32 s9, -1
    dd 0xbf94ffff    ; 0111c: s_barrier_wait 0xffff
    dd 0xd8d80034, 0x0100001c    ; 01120: ds_load_b32 v1, v28 offset:52
    dd 0xbfc60000    ; 01128: s_wait_dscnt 0x0
    dd 0x7e100501    ; 0112c: v_readfirstlane_b32 s8, v1
    dd 0xbf06c108    ; 01130: s_cmp_eq_u32 s8, -1
    dd 0xbfa2fdd6    ; 01134: s_cbranch_scc1 64982
    dd 0xd8dc0e0c, 0x2e00001c    ; 01138: ds_load_2addr_b32 v[46:47], v28 offset0:12 offset1:14
    dd 0x840f0dc1    ; 01140: s_lshl_b32 s15, -1, s13
    dd 0xbfc60000    ; 01144: s_wait_dscnt 0x0
    dd 0x7e14052e    ; 01148: v_readfirstlane_b32 s10, v46
    dd 0x840a0d0a    ; 0114c: s_lshl_b32 s10, s10, s13
    dd 0xbf870009    ; 01150: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x818b0a0b    ; 01154: s_sub_co_i32 s11, s11, s10
    dd 0xbe8a1e0f    ; 01158: s_not_b32 s10, s15
    dd 0x818f240b    ; 0115c: s_sub_co_i32 s15, s11, s36
    dd 0x81900a0b    ; 01160: s_sub_co_i32 s16, s11, s10
    dd 0xbf080a0f    ; 01164: s_cmp_gt_u32 s15, s10
    dd 0x7e14052f    ; 01168: v_readfirstlane_b32 s10, v47
    dd 0x98242410    ; 0116c: s_cselect_b32 s36, s16, s36
    dd 0xbf0aff08, 0x00000201    ; 01170: s_cmp_lt_u32 s8, 0x201
    dd 0xbe8f0080    ; 01178: s_mov_b32 s15, 0
    dd 0xbfa10002    ; 0117c: s_cbranch_scc0 2
    dd 0xbe890080    ; 01180: s_mov_b32 s9, 0
    dd 0xbfa0fdc3    ; 01184: s_branch 64963
    dd 0xbf06800d    ; 01188: s_cmp_eq_u32 s13, 0
    dd 0xbfa2fdc1    ; 0118c: s_cbranch_scc1 64961
    dd 0xbe804ec1    ; 01190: s_barrier_signal -1
    dd 0xbe8f00c1    ; 01194: s_mov_b32 s15, -1
    dd 0xbe890080    ; 01198: s_mov_b32 s9, 0
    dd 0xbf94ffff    ; 0119c: s_barrier_wait 0xffff
    dd 0xbfa0fdbc    ; 011a0: s_branch 64956
    dd 0xbe8e00c1    ; 011a4: s_mov_b32 s14, -1
    dd 0xbf870009    ; 011a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a0e7e    ; 011ac: s_and_b32 vcc_lo, exec_lo, s14
    dd 0xbfa40002    ; 011b0: s_cbranch_vccnz 2
    dd 0x8b6a097e    ; 011b4: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa30b77    ; 011b8: s_cbranch_vccz 2935
    dd 0xbe812000    ; 011bc: s_and_saveexec_b32 s1, s0
    dd 0xbfa50010    ; 011c0: s_cbranch_execz 16
    dd 0x7e020280    ; 011c4: v_mov_b32_e32 v1, 0
    dd 0x8b003f7e    ; 011c8: s_and_b32 s0, exec_lo, s63
    dd 0x98828081    ; 011cc: s_cselect_b64 s[2:3], 1, 0
    dd 0xee05401e, 0x00080002, 0x00000001    ; 011d0: global_load_b64 v[2:3], v1, s[30:31] scope:SCOPE_DEV
    dd 0xbfc00000    ; 011dc: s_wait_loadcnt 0x0
    dd 0xcf412081, 0x00030002, 0x02540203    ; 011e0: v_dual_add_nc_u32 v3, 1, v3 :: v_dual_bitop2_b32 v2, s2, v2 bitop3:0x54
    dd 0xbf870001    ; 011ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x38060603    ; 011f0: v_or_b32_e32 v3, s3, v3
    dd 0xbfc50000    ; 011f4: s_wait_xcnt 0x0
    dd 0xee06c01e, 0x01080000, 0x00000001    ; 011f8: global_store_b64 v1, v[2:3], s[30:31] scope:SCOPE_DEV
    dd 0xbfc50000    ; 01204: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 01208: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe8000ff, 0x00000048    ; 0120c: s_mov_b32 s0, 0x48
    dd 0xbf870009    ; 01214: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf210080, 0x00000000, 0x01005023    ; 01218: v_dual_mov_b32 v35, 0 :: v_dual_add_nc_u32 v1, s0, v80
    dd 0x4a0aa0ff, 0x00000070    ; 01224: v_add_nc_u32_e32 v5, 0x70, v80
    dd 0x4a06a0ff, 0x0000007c    ; 0122c: v_add_nc_u32_e32 v3, 0x7c, v80
    dd 0x7e000500    ; 01234: v_readfirstlane_b32 s0, v0
    dd 0xd83c1511, 0x00232301    ; 01238: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:17 offset1:21
    dd 0xd83c1d19, 0x00232301    ; 01240: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:25 offset1:29
    dd 0xd83c2521, 0x00232301    ; 01248: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:33 offset1:37
    dd 0xd83c2d29, 0x00232301    ; 01250: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:41 offset1:45
    dd 0xbfc60000    ; 01258: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0125c: s_barrier_signal -1
    dd 0x8b09c421    ; 01260: s_and_b32 s9, s33, -4
    dd 0xcf452085, 0x0000009f, 0x02400021    ; 01264: v_dual_lshlrev_b32 v33, 5, v0 :: v_dual_bitop2_b32 v2, 31, v0 bitop3:0x40
    dd 0xbe8100ff, 0x00000078    ; 01270: s_mov_b32 s1, 0x78
    dd 0xbf870009    ; 01278: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf408001, 0x00500081, 0x2c000004    ; 0127c: v_dual_add_nc_u32 v4, s1, v80 :: v_dual_mov_b32 v44, 1
    dd 0x36500aff, 0x0000007c    ; 01288: v_and_b32_e32 v40, 0x7c, v5
    dd 0x364c06ff, 0x0000007c    ; 01290: v_and_b32_e32 v38, 0x7c, v3
    dd 0x4a06a0ff, 0x00000060    ; 01298: v_add_nc_u32_e32 v3, 0x60, v80
    dd 0xbf06803c    ; 012a0: s_cmp_eq_u32 s60, 0
    dd 0x364e08ff, 0x0000007c    ; 012a4: v_and_b32_e32 v39, 0x7c, v4
    dd 0x980a80c1    ; 012ac: s_cselect_b32 s10, -1, 0
    dd 0x84008500    ; 012b0: s_lshl_b32 s0, s0, 5
    dd 0xd44c0001, 0x02020482    ; 012b4: v_cmp_gt_u32_e64 s1, 2, v2
    dd 0x8b0bff00, 0x00001c00    ; 012bc: s_and_b32 s11, s0, 0x1c00
    dd 0xd44a0000, 0x02020480    ; 012c4: v_cmp_eq_u32_e64 s0, 0, v2
    dd 0xd44c0002, 0x02020484    ; 012cc: v_cmp_gt_u32_e64 s2, 4, v2
    dd 0x365206ff, 0x0000007c    ; 012d4: v_and_b32_e32 v41, 0x7c, v3
    dd 0xd44c0003, 0x02020488    ; 012dc: v_cmp_gt_u32_e64 s3, 8, v2
    dd 0xd634052a, 0x8bfd8150, 0x0000007c    ; 012e4: v_bitop3_b32 v42, v80, 64, 0x7c bitop3:0x6c
    dd 0xd44c0004, 0x02020490    ; 012f0: v_cmp_gt_u32_e64 s4, 16, v2
    dd 0xd44a0005, 0x0202049f    ; 012f8: v_cmp_eq_u32_e64 s5, 31, v2
    dd 0x3a5600ff, 0x000000ff    ; 01300: v_xor_b32_e32 v43, 0xff, v0
    dd 0xbe880080    ; 01308: s_mov_b32 s8, 0
    dd 0xbe8c0080    ; 0130c: s_mov_b32 s12, 0
    dd 0xbe8d0080    ; 01310: s_mov_b32 s13, 0
    dd 0xbe8f003d    ; 01314: s_mov_b32 s15, s61
    dd 0xbe8e0080    ; 01318: s_mov_b32 s14, 0
    dd 0xbe910080    ; 0131c: s_mov_b32 s17, 0
    dd 0xbf94ffff    ; 01320: s_barrier_wait 0xffff
    dd 0xbfa0000f    ; 01324: s_branch 15
    dd 0x8c7e067e    ; 01328: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc60000    ; 0132c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01330: s_barrier_signal -1
    dd 0x850610ff, 0xff000000    ; 01334: s_lshr_b32 s6, 0xff000000, s16
    dd 0x81088108    ; 0133c: s_add_co_i32 s8, s8, 1
    dd 0x8c0e060e    ; 01340: s_or_b32 s14, s14, s6
    dd 0xbf94ffff    ; 01344: s_barrier_wait 0xffff
    dd 0xd8dc0e0c, 0x02000023    ; 01348: ds_load_2addr_b32 v[2:3], v35 offset0:12 offset1:14
    dd 0xbfc60000    ; 01350: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01354: s_barrier_signal -1
    dd 0x7e220502    ; 01358: v_readfirstlane_b32 s17, v2
    dd 0x7e1e0503    ; 0135c: v_readfirstlane_b32 s15, v3
    dd 0xbf94ffff    ; 01360: s_barrier_wait 0xffff
    dd 0x89868308    ; 01364: s_min_u32 s6, s8, 3
    dd 0x8b6a0a7e    ; 01368: s_and_b32 vcc_lo, exec_lo, s10
    dd 0x84108306    ; 0136c: s_lshl_b32 s16, s6, 3
    dd 0xbf870009    ; 01370: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d129810    ; 01374: s_xor_b32 s18, s16, 24
    dd 0xbfa407fc    ; 01378: s_cbranch_vccnz 2044
    dd 0xbf068408    ; 0137c: s_cmp_eq_u32 s8, 4
    dd 0xbe930080    ; 01380: s_mov_b32 s19, 0
    dd 0x981e80c1    ; 01384: s_cselect_b32 s30, -1, 0
    dd 0xbfa0000a    ; 01388: s_branch 10
    dd 0x8c7e237e    ; 0138c: s_or_b32 exec_lo, exec_lo, s35
    dd 0xbfc60000    ; 01390: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 01394: s_barrier_signal -1
    dd 0x810c0c1f    ; 01398: s_add_co_i32 s12, s31, s12
    dd 0x810d0d07    ; 0139c: s_add_co_i32 s13, s7, s13
    dd 0xbf94ffff    ; 013a0: s_barrier_wait 0xffff
    dd 0xb7932000    ; 013a4: s_addk_co_i32 s19, 0x2000
    dd 0xbf870009    ; 013a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a3c13    ; 013ac: s_cmp_lt_u32 s19, s60
    dd 0xbfa107ee    ; 013b0: s_cbranch_scc0 2030
    dd 0x4a5a4213    ; 013b4: v_add_nc_u32_e32 v45, s19, v33
    dd 0xbe86007e    ; 013b8: s_mov_b32 s6, exec_lo
    dd 0xbf870001    ; 013bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x26445a09    ; 013c0: v_min_u32_e32 v34, s9, v45
    dd 0x38685a84    ; 013c4: v_or_b32_e32 v52, 4, v45
    dd 0x38665a88    ; 013c8: v_or_b32_e32 v51, 8, v45
    dd 0x38645a8c    ; 013cc: v_or_b32_e32 v50, 12, v45
    dd 0x38625a90    ; 013d0: v_or_b32_e32 v49, 16, v45
    dd 0xd6520024, 0x00510522    ; 013d4: v_lshl_add_u64 v[36:37], v[34:35], 2, s[20:21]
    dd 0x26446809    ; 013dc: v_min_u32_e32 v34, s9, v52
    dd 0x38605a94    ; 013e0: v_or_b32_e32 v48, 20, v45
    dd 0x385e5a98    ; 013e4: v_or_b32_e32 v47, 24, v45
    dd 0x385c5a9c    ; 013e8: v_or_b32_e32 v46, 28, v45
    dd 0xbf870004    ; 013ec: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6520002, 0x00510522    ; 013f0: v_lshl_add_u64 v[2:3], v[34:35], 2, s[20:21]
    dd 0x26446609    ; 013f8: v_min_u32_e32 v34, s9, v51
    dd 0xbf850001    ; 013fc: s_clause 0x1
    dd 0xee05807c, 0x0000001e, 0x00000424    ; 01400: global_load_b96 v[30:32], v[36:37], off offset:4
    dd 0xee05c07c, 0x0000001a, 0x00000002    ; 0140c: global_load_b128 v[26:29], v[2:3], off
    dd 0xd6520036, 0x00510522    ; 01418: v_lshl_add_u64 v[54:55], v[34:35], 2, s[20:21]
    dd 0x26446409    ; 01420: v_min_u32_e32 v34, s9, v50
    dd 0xbf8700a1    ; 01424: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6520038, 0x00510522    ; 01428: v_lshl_add_u64 v[56:57], v[34:35], 2, s[20:21]
    dd 0x26446209    ; 01430: v_min_u32_e32 v34, s9, v49
    dd 0xd652003a, 0x00510522    ; 01434: v_lshl_add_u64 v[58:59], v[34:35], 2, s[20:21]
    dd 0x26446009    ; 0143c: v_min_u32_e32 v34, s9, v48
    dd 0xbf8700a1    ; 01440: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd652003c, 0x00510522    ; 01444: v_lshl_add_u64 v[60:61], v[34:35], 2, s[20:21]
    dd 0x26445e09    ; 0144c: v_min_u32_e32 v34, s9, v47
    dd 0xd652003e, 0x00510522    ; 01450: v_lshl_add_u64 v[62:63], v[34:35], 2, s[20:21]
    dd 0x26445c09    ; 01458: v_min_u32_e32 v34, s9, v46
    dd 0xbf870001    ; 0145c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520040, 0x00510522    ; 01460: v_lshl_add_u64 v[64:65], v[34:35], 2, s[20:21]
    dd 0xbf850005    ; 01468: s_clause 0x5
    dd 0xee05c07c, 0x00000016, 0x00000036    ; 0146c: global_load_b128 v[22:25], v[54:55], off
    dd 0xee05c07c, 0x00000012, 0x00000038    ; 01478: global_load_b128 v[18:21], v[56:57], off
    dd 0xee05c07c, 0x0000000e, 0x0000003a    ; 01484: global_load_b128 v[14:17], v[58:59], off
    dd 0xee05c07c, 0x0000000a, 0x0000003c    ; 01490: global_load_b128 v[10:13], v[60:61], off
    dd 0xee05c07c, 0x00000006, 0x0000003e    ; 0149c: global_load_b128 v[6:9], v[62:63], off
    dd 0xee05c07c, 0x00000002, 0x00000040    ; 014a8: global_load_b128 v[2:5], v[64:65], off
    dd 0x7e4402ff, 0xff800000    ; 014b4: v_mov_b32_e32 v34, 0xff800000
    dd 0xbfc50000    ; 014bc: s_wait_xcnt 0x0
    dd 0x7d9a5a22    ; 014c0: v_cmpx_ne_u32_e32 s34, v45
    dd 0xbfa50010    ; 014c4: s_cbranch_execz 16
    dd 0xee05007c, 0x00000022, 0x00000024    ; 014c8: global_load_b32 v34, v[36:37], off
    dd 0xbfc00000    ; 014d4: s_wait_loadcnt 0x0
    dd 0xbfc50000    ; 014d8: s_wait_xcnt 0x0
    dd 0x364844ff, 0x7fffffff    ; 014dc: v_and_b32_e32 v36, 0x7fffffff, v34
    dd 0xbf8700a1    ; 014e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a4880    ; 014e8: v_cmp_ne_u32_e32 vcc_lo, 0, v36
    dd 0x02444480    ; 014ec: v_cndmask_b32_e32 v34, 0, v34, vcc_lo
    dd 0x7c8244c1    ; 014f0: v_cmp_lt_i32_e32 vcc_lo, -1, v34
    dd 0xd5010024, 0x01a9fec1, 0x80000000    ; 014f4: v_cndmask_b32_e64 v36, -1, 0x80000000, vcc_lo
    dd 0xbf870001    ; 01500: s_delay_alu instid0(VALU_DEP_1)
    dd 0x3a444524    ; 01504: v_xor_b32_e32 v34, v36, v34
    dd 0x8c7e067e    ; 01508: s_or_b32 exec_lo, exec_lo, s6
    dd 0xd44c0006, 0x02025a3c    ; 0150c: v_cmp_gt_u32_e64 s6, s60, v45
    dd 0x8b6a1e7e    ; 01514: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000a    ; 01518: s_cbranch_vccz 10
    dd 0x7c924411    ; 0151c: v_cmp_lt_u32_e32 vcc_lo, s17, v34
    dd 0xd44a0007, 0x02024411    ; 01520: v_cmp_eq_u32_e64 s7, s17, v34
    dd 0x8b1f6a06    ; 01528: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 0152c: s_and_b32 s6, s6, s7
    dd 0xd5010022, 0x007d0280    ; 01530: v_cndmask_b32_e64 v34, 0, 1, s31
    dd 0xd5010024, 0x00190280    ; 01538: v_cndmask_b32_e64 v36, 0, 1, s6
    dd 0xbfa00013    ; 01540: s_branch 19
    dd 0x3648440e    ; 01544: v_and_b32_e32 v36, s14, v34
    dd 0xbf8704a1    ; 01548: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c944811    ; 0154c: v_cmp_eq_u32_e32 vcc_lo, s17, v36
    dd 0x8b076a06    ; 01550: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 01554: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01558: s_cbranch_execz 9
    dd 0x32444412    ; 0155c: v_lshrrev_b32_e32 v34, s18, v34
    dd 0xbf870091    ; 01560: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340122, 0x8489ff22, 0x000000ff    ; 01564: v_bitop3_b32 v34, v34, 0xff, v34 bitop3:0xc
    dd 0xd6460022, 0x002d0522    ; 01570: v_lshl_add_u32 v34, v34, 2, s11
    dd 0xd8001148, 0x00002c22    ; 01578: ds_add_u32 v34, v44 offset:4424
    dd 0x8c7e067e    ; 01580: s_or_b32 exec_lo, exec_lo, s6
    dd 0xcf208080, 0x00000080, 0x24000022    ; 01584: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v36, 0
    dd 0xbfc00007    ; 01590: s_wait_loadcnt 0x7
    dd 0x364a3cff, 0x7fffffff    ; 01594: v_and_b32_e32 v37, 0x7fffffff, v30
    dd 0x386a5a81    ; 0159c: v_or_b32_e32 v53, 1, v45
    dd 0xbf870112    ; 015a0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a4a80    ; 015a4: v_cmp_ne_u32_e32 vcc_lo, 0, v37
    dd 0xd44c0006, 0x02026a3c    ; 015a8: v_cmp_gt_u32_e64 s6, s60, v53
    dd 0x023c3c80    ; 015b0: v_cndmask_b32_e32 v30, 0, v30, vcc_lo
    dd 0xbf870131    ; 015b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c823cc1    ; 015b8: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xd5010025, 0x01a9fec1, 0x80000000    ; 015bc: v_cndmask_b32_e64 v37, -1, 0x80000000, vcc_lo
    dd 0x7c9a6a22    ; 015c8: v_cmp_ne_u32_e32 vcc_lo, s34, v53
    dd 0x3a3c3d25    ; 015cc: v_xor_b32_e32 v30, v37, v30
    dd 0xbf870001    ; 015d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 015d4: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a1e7e    ; 015dc: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 015e0: s_cbranch_vccz 14
    dd 0xbf870001    ; 015e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c11    ; 015e8: v_cmp_lt_u32_e32 vcc_lo, s17, v30
    dd 0xd44a0007, 0x02023c11    ; 015ec: v_cmp_eq_u32_e64 s7, s17, v30
    dd 0x8b1f6a06    ; 015f4: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 015f8: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x007d0480    ; 015fc: v_cndmask_b32_e64 v30, 0, 2, s31
    dd 0xd5010025, 0x00190480    ; 01604: v_cndmask_b32_e64 v37, 0, 2, s6
    dd 0xbf870112    ; 0160c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 01610: v_or_b32_e32 v34, v34, v30
    dd 0x38484b24    ; 01614: v_or_b32_e32 v36, v36, v37
    dd 0xbfa00011    ; 01618: s_branch 17
    dd 0xbf870091    ; 0161c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x364a3c0e    ; 01620: v_and_b32_e32 v37, s14, v30
    dd 0x7c944a11    ; 01624: v_cmp_eq_u32_e32 vcc_lo, s17, v37
    dd 0x8b076a06    ; 01628: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0162c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01630: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01634: s_cbranch_execz 9
    dd 0x323c3c12    ; 01638: v_lshrrev_b32_e32 v30, s18, v30
    dd 0xbf870091    ; 0163c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 01640: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x002d051e    ; 0164c: v_lshl_add_u32 v30, v30, 2, s11
    dd 0xd8001148, 0x00002c1e    ; 01654: ds_add_u32 v30, v44 offset:4424
    dd 0x8c7e067e    ; 0165c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x363c3eff, 0x7fffffff    ; 01660: v_and_b32_e32 v30, 0x7fffffff, v31
    dd 0x384a5a82    ; 01668: v_or_b32_e32 v37, 2, v45
    dd 0xbf870112    ; 0166c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a3c80    ; 01670: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xd44c0006, 0x02024a3c    ; 01674: v_cmp_gt_u32_e64 s6, s60, v37
    dd 0x023c3e80    ; 0167c: v_cndmask_b32_e32 v30, 0, v31, vcc_lo
    dd 0xbf870131    ; 01680: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c823cc1    ; 01684: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xd501001f, 0x01a9fec1, 0x80000000    ; 01688: v_cndmask_b32_e64 v31, -1, 0x80000000, vcc_lo
    dd 0x7c9a4a22    ; 01694: v_cmp_ne_u32_e32 vcc_lo, s34, v37
    dd 0x3a3c3d1f    ; 01698: v_xor_b32_e32 v30, v31, v30
    dd 0xbf870001    ; 0169c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 016a0: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a1e7e    ; 016a8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 016ac: s_cbranch_vccz 14
    dd 0xbf870001    ; 016b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c11    ; 016b4: v_cmp_lt_u32_e32 vcc_lo, s17, v30
    dd 0xd44a0007, 0x02023c11    ; 016b8: v_cmp_eq_u32_e64 s7, s17, v30
    dd 0x8b1f6a06    ; 016c0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 016c4: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x007d0880    ; 016c8: v_cndmask_b32_e64 v30, 0, 4, s31
    dd 0xd501001f, 0x00190880    ; 016d0: v_cndmask_b32_e64 v31, 0, 4, s6
    dd 0xbf870112    ; 016d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 016dc: v_or_b32_e32 v34, v34, v30
    dd 0x38483f24    ; 016e0: v_or_b32_e32 v36, v36, v31
    dd 0xbfa00011    ; 016e4: s_branch 17
    dd 0xbf870091    ; 016e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e3c0e    ; 016ec: v_and_b32_e32 v31, s14, v30
    dd 0x7c943e11    ; 016f0: v_cmp_eq_u32_e32 vcc_lo, s17, v31
    dd 0x8b076a06    ; 016f4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 016f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 016fc: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01700: s_cbranch_execz 9
    dd 0x323c3c12    ; 01704: v_lshrrev_b32_e32 v30, s18, v30
    dd 0xbf870091    ; 01708: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 0170c: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x002d051e    ; 01718: v_lshl_add_u32 v30, v30, 2, s11
    dd 0xd8001148, 0x00002c1e    ; 01720: ds_add_u32 v30, v44 offset:4424
    dd 0x8c7e067e    ; 01728: s_or_b32 exec_lo, exec_lo, s6
    dd 0x363c40ff, 0x7fffffff    ; 0172c: v_and_b32_e32 v30, 0x7fffffff, v32
    dd 0xbf8700a1    ; 01734: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3c80    ; 01738: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0xcf252080, 0x6a200083, 0x20542d1e    ; 0173c: v_dual_cndmask_b32 v30, 0, v32, vcc_lo :: v_dual_bitop2_b32 v32, 3, v45 bitop3:0x54
    dd 0x7c823cc1    ; 01748: v_cmp_lt_i32_e32 vcc_lo, -1, v30
    dd 0xbf870132    ; 0174c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202403c    ; 01750: v_cmp_gt_u32_e64 s6, s60, v32
    dd 0xd501001f, 0x01a9fec1, 0x80000000    ; 01758: v_cndmask_b32_e64 v31, -1, 0x80000000, vcc_lo
    dd 0x7c9a4022    ; 01764: v_cmp_ne_u32_e32 vcc_lo, s34, v32
    dd 0x3a3c3d1f    ; 01768: v_xor_b32_e32 v30, v31, v30
    dd 0xbf870001    ; 0176c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023c3cff, 0xff800000    ; 01770: v_cndmask_b32_e32 v30, 0xff800000, v30, vcc_lo
    dd 0x8b6a1e7e    ; 01778: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 0177c: s_cbranch_vccz 14
    dd 0xbf870001    ; 01780: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923c11    ; 01784: v_cmp_lt_u32_e32 vcc_lo, s17, v30
    dd 0xd44a0007, 0x02023c11    ; 01788: v_cmp_eq_u32_e64 s7, s17, v30
    dd 0x8b1f6a06    ; 01790: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01794: s_and_b32 s6, s6, s7
    dd 0xd501001e, 0x007d1080    ; 01798: v_cndmask_b32_e64 v30, 0, 8, s31
    dd 0xd501001f, 0x00191080    ; 017a0: v_cndmask_b32_e64 v31, 0, 8, s6
    dd 0xbf870112    ; 017a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443d22    ; 017ac: v_or_b32_e32 v34, v34, v30
    dd 0x38483f24    ; 017b0: v_or_b32_e32 v36, v36, v31
    dd 0xbfa00011    ; 017b4: s_branch 17
    dd 0xbf870091    ; 017b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e3c0e    ; 017bc: v_and_b32_e32 v31, s14, v30
    dd 0x7c943e11    ; 017c0: v_cmp_eq_u32_e32 vcc_lo, s17, v31
    dd 0x8b076a06    ; 017c4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 017c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 017cc: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 017d0: s_cbranch_execz 9
    dd 0x323c3c12    ; 017d4: v_lshrrev_b32_e32 v30, s18, v30
    dd 0xbf870091    ; 017d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011e, 0x8479ff1e, 0x000000ff    ; 017dc: v_bitop3_b32 v30, v30, 0xff, v30 bitop3:0xc
    dd 0xd646001e, 0x002d051e    ; 017e8: v_lshl_add_u32 v30, v30, 2, s11
    dd 0xd8001148, 0x00002c1e    ; 017f0: ds_add_u32 v30, v44 offset:4424
    dd 0x8c7e067e    ; 017f8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00006    ; 017fc: s_wait_loadcnt 0x6
    dd 0x363c34ff, 0x7fffffff    ; 01800: v_and_b32_e32 v30, 0x7fffffff, v26
    dd 0xd44c0006, 0x0202683c    ; 01808: v_cmp_gt_u32_e64 s6, s60, v52
    dd 0xbf8700a2    ; 01810: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3c80    ; 01814: v_cmp_ne_u32_e32 vcc_lo, 0, v30
    dd 0x02343480    ; 01818: v_cndmask_b32_e32 v26, 0, v26, vcc_lo
    dd 0x7c8234c1    ; 0181c: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001e, 0x01a9fec1, 0x80000000    ; 01820: v_cndmask_b32_e64 v30, -1, 0x80000000, vcc_lo
    dd 0x7c9a6822    ; 0182c: v_cmp_ne_u32_e32 vcc_lo, s34, v52
    dd 0xbf870092    ; 01830: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a34351e    ; 01834: v_xor_b32_e32 v26, v30, v26
    dd 0x023434ff, 0xff800000    ; 01838: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a1e7e    ; 01840: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 01844: s_cbranch_vccz 14
    dd 0xbf870001    ; 01848: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923411    ; 0184c: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 01850: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 01858: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 0185c: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007d2080    ; 01860: v_cndmask_b32_e64 v26, 0, 16, s31
    dd 0xd501001e, 0x00192080    ; 01868: v_cndmask_b32_e64 v30, 0, 16, s6
    dd 0xbf870112    ; 01870: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 01874: v_or_b32_e32 v34, v34, v26
    dd 0x38483d24    ; 01878: v_or_b32_e32 v36, v36, v30
    dd 0xbfa00011    ; 0187c: s_branch 17
    dd 0xbf870091    ; 01880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363c340e    ; 01884: v_and_b32_e32 v30, s14, v26
    dd 0x7c943c11    ; 01888: v_cmp_eq_u32_e32 vcc_lo, s17, v30
    dd 0x8b076a06    ; 0188c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01890: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01894: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01898: s_cbranch_execz 9
    dd 0x32343412    ; 0189c: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 018a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 018a4: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x002d051a    ; 018b0: v_lshl_add_u32 v26, v26, 2, s11
    dd 0xd8001148, 0x00002c1a    ; 018b8: ds_add_u32 v26, v44 offset:4424
    dd 0x8c7e067e    ; 018c0: s_or_b32 exec_lo, exec_lo, s6
    dd 0x363436ff, 0x7fffffff    ; 018c4: v_and_b32_e32 v26, 0x7fffffff, v27
    dd 0x383c5a85    ; 018cc: v_or_b32_e32 v30, 5, v45
    dd 0xbf870112    ; 018d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a3480    ; 018d4: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0xd44c0006, 0x02023c3c    ; 018d8: v_cmp_gt_u32_e64 s6, s60, v30
    dd 0x02343680    ; 018e0: v_cndmask_b32_e32 v26, 0, v27, vcc_lo
    dd 0xbf870131    ; 018e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8234c1    ; 018e8: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 018ec: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0x7c9a3c22    ; 018f8: v_cmp_ne_u32_e32 vcc_lo, s34, v30
    dd 0x3a34351b    ; 018fc: v_xor_b32_e32 v26, v27, v26
    dd 0xbf870001    ; 01900: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023434ff, 0xff800000    ; 01904: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a1e7e    ; 0190c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 01910: s_cbranch_vccz 14
    dd 0xbf870001    ; 01914: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923411    ; 01918: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 0191c: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 01924: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01928: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007d4080    ; 0192c: v_cndmask_b32_e64 v26, 0, 32, s31
    dd 0xd501001b, 0x00194080    ; 01934: v_cndmask_b32_e64 v27, 0, 32, s6
    dd 0xbf870112    ; 0193c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 01940: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 01944: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00011    ; 01948: s_branch 17
    dd 0xbf870091    ; 0194c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3636340e    ; 01950: v_and_b32_e32 v27, s14, v26
    dd 0x7c943611    ; 01954: v_cmp_eq_u32_e32 vcc_lo, s17, v27
    dd 0x8b076a06    ; 01958: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0195c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01960: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01964: s_cbranch_execz 9
    dd 0x32343412    ; 01968: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 0196c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 01970: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x002d051a    ; 0197c: v_lshl_add_u32 v26, v26, 2, s11
    dd 0xd8001148, 0x00002c1a    ; 01984: ds_add_u32 v26, v44 offset:4424
    dd 0x8c7e067e    ; 0198c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x363438ff, 0x7fffffff    ; 01990: v_and_b32_e32 v26, 0x7fffffff, v28
    dd 0xbf8700a1    ; 01998: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 0199c: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0xcf252080, 0x6a1c0086, 0x1c542d1a    ; 019a0: v_dual_cndmask_b32 v26, 0, v28, vcc_lo :: v_dual_bitop2_b32 v28, 6, v45 bitop3:0x54
    dd 0x7c8234c1    ; 019ac: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xbf870132    ; 019b0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202383c    ; 019b4: v_cmp_gt_u32_e64 s6, s60, v28
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 019bc: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0x7c9a3822    ; 019c8: v_cmp_ne_u32_e32 vcc_lo, s34, v28
    dd 0x3a34351b    ; 019cc: v_xor_b32_e32 v26, v27, v26
    dd 0xbf870001    ; 019d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x023434ff, 0xff800000    ; 019d4: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0x8b6a1e7e    ; 019dc: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 019e0: s_cbranch_vccz 14
    dd 0xbf870001    ; 019e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c923411    ; 019e8: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 019ec: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 019f4: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 019f8: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007d8080    ; 019fc: v_cndmask_b32_e64 v26, 0, 64, s31
    dd 0xd501001b, 0x00198080    ; 01a04: v_cndmask_b32_e64 v27, 0, 64, s6
    dd 0xbf870112    ; 01a0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 01a10: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 01a14: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00011    ; 01a18: s_branch 17
    dd 0xbf870091    ; 01a1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3636340e    ; 01a20: v_and_b32_e32 v27, s14, v26
    dd 0x7c943611    ; 01a24: v_cmp_eq_u32_e32 vcc_lo, s17, v27
    dd 0x8b076a06    ; 01a28: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01a2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01a30: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01a34: s_cbranch_execz 9
    dd 0x32343412    ; 01a38: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 01a3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 01a40: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x002d051a    ; 01a4c: v_lshl_add_u32 v26, v26, 2, s11
    dd 0xd8001148, 0x00002c1a    ; 01a54: ds_add_u32 v26, v44 offset:4424
    dd 0x8c7e067e    ; 01a5c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x36343aff, 0x7fffffff    ; 01a60: v_and_b32_e32 v26, 0x7fffffff, v29
    dd 0xbf8700a1    ; 01a68: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 01a6c: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0x02343a80    ; 01a70: v_cndmask_b32_e32 v26, 0, v29, vcc_lo
    dd 0x7c8234c1    ; 01a74: v_cmp_lt_i32_e32 vcc_lo, -1, v26
    dd 0xd501001b, 0x01a9fec1, 0x80000000    ; 01a78: v_cndmask_b32_e64 v27, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 01a84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a34351b    ; 01a88: v_xor_b32_e32 v26, v27, v26
    dd 0x38385a87    ; 01a8c: v_or_b32_e32 v28, 7, v45
    dd 0x7c9a3822    ; 01a90: v_cmp_ne_u32_e32 vcc_lo, s34, v28
    dd 0xbf870003    ; 01a94: s_delay_alu instid0(VALU_DEP_3)
    dd 0x023434ff, 0xff800000    ; 01a98: v_cndmask_b32_e32 v26, 0xff800000, v26, vcc_lo
    dd 0xd44c0006, 0x0202383c    ; 01aa0: v_cmp_gt_u32_e64 s6, s60, v28
    dd 0x8b6a1e7e    ; 01aa8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 01aac: s_cbranch_vccz 15
    dd 0x7c923411    ; 01ab0: v_cmp_lt_u32_e32 vcc_lo, s17, v26
    dd 0xd44a0007, 0x02023411    ; 01ab4: v_cmp_eq_u32_e64 s7, s17, v26
    dd 0x8b1f6a06    ; 01abc: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01ac0: s_and_b32 s6, s6, s7
    dd 0xd501001a, 0x007dfe80, 0x00000080    ; 01ac4: v_cndmask_b32_e64 v26, 0, 0x80, s31
    dd 0xd501001b, 0x0019fe80, 0x00000080    ; 01ad0: v_cndmask_b32_e64 v27, 0, 0x80, s6
    dd 0xbf870112    ; 01adc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38443522    ; 01ae0: v_or_b32_e32 v34, v34, v26
    dd 0x38483724    ; 01ae4: v_or_b32_e32 v36, v36, v27
    dd 0xbfa00010    ; 01ae8: s_branch 16
    dd 0x3636340e    ; 01aec: v_and_b32_e32 v27, s14, v26
    dd 0xbf8704a1    ; 01af0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c943611    ; 01af4: v_cmp_eq_u32_e32 vcc_lo, s17, v27
    dd 0x8b076a06    ; 01af8: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 01afc: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01b00: s_cbranch_execz 9
    dd 0x32343412    ; 01b04: v_lshrrev_b32_e32 v26, s18, v26
    dd 0xbf870091    ; 01b08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634011a, 0x8469ff1a, 0x000000ff    ; 01b0c: v_bitop3_b32 v26, v26, 0xff, v26 bitop3:0xc
    dd 0xd646001a, 0x002d051a    ; 01b18: v_lshl_add_u32 v26, v26, 2, s11
    dd 0xd8001148, 0x00002c1a    ; 01b20: ds_add_u32 v26, v44 offset:4424
    dd 0x8c7e067e    ; 01b28: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00005    ; 01b2c: s_wait_loadcnt 0x5
    dd 0x36342cff, 0x7fffffff    ; 01b30: v_and_b32_e32 v26, 0x7fffffff, v22
    dd 0xd44c0006, 0x0202663c    ; 01b38: v_cmp_gt_u32_e64 s6, s60, v51
    dd 0xbf8700a2    ; 01b40: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a3480    ; 01b44: v_cmp_ne_u32_e32 vcc_lo, 0, v26
    dd 0x022c2c80    ; 01b48: v_cndmask_b32_e32 v22, 0, v22, vcc_lo
    dd 0x7c822cc1    ; 01b4c: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd501001a, 0x01a9fec1, 0x80000000    ; 01b50: v_cndmask_b32_e64 v26, -1, 0x80000000, vcc_lo
    dd 0x7c9a6622    ; 01b5c: v_cmp_ne_u32_e32 vcc_lo, s34, v51
    dd 0xbf870092    ; 01b60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a2c2d1a    ; 01b64: v_xor_b32_e32 v22, v26, v22
    dd 0x022c2cff, 0xff800000    ; 01b68: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a1e7e    ; 01b70: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 01b74: s_cbranch_vccz 16
    dd 0xbf870001    ; 01b78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c11    ; 01b7c: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 01b80: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 01b88: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01b8c: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000100    ; 01b90: v_cndmask_b32_e64 v22, 0, 0x100, s31
    dd 0xd501001a, 0x0019fe80, 0x00000100    ; 01b9c: v_cndmask_b32_e64 v26, 0, 0x100, s6
    dd 0xbf870112    ; 01ba8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 01bac: v_or_b32_e32 v34, v34, v22
    dd 0x38483524    ; 01bb0: v_or_b32_e32 v36, v36, v26
    dd 0xbfa00011    ; 01bb4: s_branch 17
    dd 0xbf870091    ; 01bb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36342c0e    ; 01bbc: v_and_b32_e32 v26, s14, v22
    dd 0x7c943411    ; 01bc0: v_cmp_eq_u32_e32 vcc_lo, s17, v26
    dd 0x8b076a06    ; 01bc4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01bc8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01bcc: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01bd0: s_cbranch_execz 9
    dd 0x322c2c12    ; 01bd4: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 01bd8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 01bdc: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x002d0516    ; 01be8: v_lshl_add_u32 v22, v22, 2, s11
    dd 0xd8001148, 0x00002c16    ; 01bf0: ds_add_u32 v22, v44 offset:4424
    dd 0x8c7e067e    ; 01bf8: s_or_b32 exec_lo, exec_lo, s6
    dd 0x362c2eff, 0x7fffffff    ; 01bfc: v_and_b32_e32 v22, 0x7fffffff, v23
    dd 0x38345a89    ; 01c04: v_or_b32_e32 v26, 9, v45
    dd 0xbf870112    ; 01c08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a2c80    ; 01c0c: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0xd44c0006, 0x0202343c    ; 01c10: v_cmp_gt_u32_e64 s6, s60, v26
    dd 0x022c2e80    ; 01c18: v_cndmask_b32_e32 v22, 0, v23, vcc_lo
    dd 0xbf870131    ; 01c1c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c822cc1    ; 01c20: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 01c24: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0x7c9a3422    ; 01c30: v_cmp_ne_u32_e32 vcc_lo, s34, v26
    dd 0x3a2c2d17    ; 01c34: v_xor_b32_e32 v22, v23, v22
    dd 0xbf870001    ; 01c38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022c2cff, 0xff800000    ; 01c3c: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a1e7e    ; 01c44: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 01c48: s_cbranch_vccz 16
    dd 0xbf870001    ; 01c4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c11    ; 01c50: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 01c54: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 01c5c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01c60: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000200    ; 01c64: v_cndmask_b32_e64 v22, 0, 0x200, s31
    dd 0xd5010017, 0x0019fe80, 0x00000200    ; 01c70: v_cndmask_b32_e64 v23, 0, 0x200, s6
    dd 0xbf870112    ; 01c7c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 01c80: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 01c84: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00011    ; 01c88: s_branch 17
    dd 0xbf870091    ; 01c8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362e2c0e    ; 01c90: v_and_b32_e32 v23, s14, v22
    dd 0x7c942e11    ; 01c94: v_cmp_eq_u32_e32 vcc_lo, s17, v23
    dd 0x8b076a06    ; 01c98: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01c9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01ca0: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01ca4: s_cbranch_execz 9
    dd 0x322c2c12    ; 01ca8: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 01cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 01cb0: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x002d0516    ; 01cbc: v_lshl_add_u32 v22, v22, 2, s11
    dd 0xd8001148, 0x00002c16    ; 01cc4: ds_add_u32 v22, v44 offset:4424
    dd 0x8c7e067e    ; 01ccc: s_or_b32 exec_lo, exec_lo, s6
    dd 0x362c30ff, 0x7fffffff    ; 01cd0: v_and_b32_e32 v22, 0x7fffffff, v24
    dd 0xbf8700a1    ; 01cd8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 01cdc: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0xcf252080, 0x6a18008a, 0x18542d16    ; 01ce0: v_dual_cndmask_b32 v22, 0, v24, vcc_lo :: v_dual_bitop2_b32 v24, 10, v45 bitop3:0x54
    dd 0x7c822cc1    ; 01cec: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xbf870132    ; 01cf0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202303c    ; 01cf4: v_cmp_gt_u32_e64 s6, s60, v24
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 01cfc: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0x7c9a3022    ; 01d08: v_cmp_ne_u32_e32 vcc_lo, s34, v24
    dd 0x3a2c2d17    ; 01d0c: v_xor_b32_e32 v22, v23, v22
    dd 0xbf870001    ; 01d10: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022c2cff, 0xff800000    ; 01d14: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0x8b6a1e7e    ; 01d1c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 01d20: s_cbranch_vccz 16
    dd 0xbf870001    ; 01d24: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922c11    ; 01d28: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 01d2c: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 01d34: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01d38: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000400    ; 01d3c: v_cndmask_b32_e64 v22, 0, 0x400, s31
    dd 0xd5010017, 0x0019fe80, 0x00000400    ; 01d48: v_cndmask_b32_e64 v23, 0, 0x400, s6
    dd 0xbf870112    ; 01d54: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 01d58: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 01d5c: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00011    ; 01d60: s_branch 17
    dd 0xbf870091    ; 01d64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362e2c0e    ; 01d68: v_and_b32_e32 v23, s14, v22
    dd 0x7c942e11    ; 01d6c: v_cmp_eq_u32_e32 vcc_lo, s17, v23
    dd 0x8b076a06    ; 01d70: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01d74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01d78: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01d7c: s_cbranch_execz 9
    dd 0x322c2c12    ; 01d80: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 01d84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 01d88: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x002d0516    ; 01d94: v_lshl_add_u32 v22, v22, 2, s11
    dd 0xd8001148, 0x00002c16    ; 01d9c: ds_add_u32 v22, v44 offset:4424
    dd 0x8c7e067e    ; 01da4: s_or_b32 exec_lo, exec_lo, s6
    dd 0x362c32ff, 0x7fffffff    ; 01da8: v_and_b32_e32 v22, 0x7fffffff, v25
    dd 0xbf8700a1    ; 01db0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 01db4: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x022c3280    ; 01db8: v_cndmask_b32_e32 v22, 0, v25, vcc_lo
    dd 0x7c822cc1    ; 01dbc: v_cmp_lt_i32_e32 vcc_lo, -1, v22
    dd 0xd5010017, 0x01a9fec1, 0x80000000    ; 01dc0: v_cndmask_b32_e64 v23, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 01dcc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a2c2d17    ; 01dd0: v_xor_b32_e32 v22, v23, v22
    dd 0x38305a8b    ; 01dd4: v_or_b32_e32 v24, 11, v45
    dd 0x7c9a3022    ; 01dd8: v_cmp_ne_u32_e32 vcc_lo, s34, v24
    dd 0xbf870003    ; 01ddc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x022c2cff, 0xff800000    ; 01de0: v_cndmask_b32_e32 v22, 0xff800000, v22, vcc_lo
    dd 0xd44c0006, 0x0202303c    ; 01de8: v_cmp_gt_u32_e64 s6, s60, v24
    dd 0x8b6a1e7e    ; 01df0: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 01df4: s_cbranch_vccz 15
    dd 0x7c922c11    ; 01df8: v_cmp_lt_u32_e32 vcc_lo, s17, v22
    dd 0xd44a0007, 0x02022c11    ; 01dfc: v_cmp_eq_u32_e64 s7, s17, v22
    dd 0x8b1f6a06    ; 01e04: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01e08: s_and_b32 s6, s6, s7
    dd 0xd5010016, 0x007dfe80, 0x00000800    ; 01e0c: v_cndmask_b32_e64 v22, 0, 0x800, s31
    dd 0xd5010017, 0x0019fe80, 0x00000800    ; 01e18: v_cndmask_b32_e64 v23, 0, 0x800, s6
    dd 0xbf870112    ; 01e24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442d22    ; 01e28: v_or_b32_e32 v34, v34, v22
    dd 0x38482f24    ; 01e2c: v_or_b32_e32 v36, v36, v23
    dd 0xbfa00010    ; 01e30: s_branch 16
    dd 0x362e2c0e    ; 01e34: v_and_b32_e32 v23, s14, v22
    dd 0xbf8704a1    ; 01e38: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c942e11    ; 01e3c: v_cmp_eq_u32_e32 vcc_lo, s17, v23
    dd 0x8b076a06    ; 01e40: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 01e44: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01e48: s_cbranch_execz 9
    dd 0x322c2c12    ; 01e4c: v_lshrrev_b32_e32 v22, s18, v22
    dd 0xbf870091    ; 01e50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340116, 0x8459ff16, 0x000000ff    ; 01e54: v_bitop3_b32 v22, v22, 0xff, v22 bitop3:0xc
    dd 0xd6460016, 0x002d0516    ; 01e60: v_lshl_add_u32 v22, v22, 2, s11
    dd 0xd8001148, 0x00002c16    ; 01e68: ds_add_u32 v22, v44 offset:4424
    dd 0x8c7e067e    ; 01e70: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00004    ; 01e74: s_wait_loadcnt 0x4
    dd 0x362c24ff, 0x7fffffff    ; 01e78: v_and_b32_e32 v22, 0x7fffffff, v18
    dd 0xd44c0006, 0x0202643c    ; 01e80: v_cmp_gt_u32_e64 s6, s60, v50
    dd 0xbf8700a2    ; 01e88: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2c80    ; 01e8c: v_cmp_ne_u32_e32 vcc_lo, 0, v22
    dd 0x02242480    ; 01e90: v_cndmask_b32_e32 v18, 0, v18, vcc_lo
    dd 0x7c8224c1    ; 01e94: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010016, 0x01a9fec1, 0x80000000    ; 01e98: v_cndmask_b32_e64 v22, -1, 0x80000000, vcc_lo
    dd 0x7c9a6422    ; 01ea4: v_cmp_ne_u32_e32 vcc_lo, s34, v50
    dd 0xbf870092    ; 01ea8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a242516    ; 01eac: v_xor_b32_e32 v18, v22, v18
    dd 0x022424ff, 0xff800000    ; 01eb0: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a1e7e    ; 01eb8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 01ebc: s_cbranch_vccz 16
    dd 0xbf870001    ; 01ec0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922411    ; 01ec4: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 01ec8: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 01ed0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01ed4: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00001000    ; 01ed8: v_cndmask_b32_e64 v18, 0, 0x1000, s31
    dd 0xd5010016, 0x0019fe80, 0x00001000    ; 01ee4: v_cndmask_b32_e64 v22, 0, 0x1000, s6
    dd 0xbf870112    ; 01ef0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 01ef4: v_or_b32_e32 v34, v34, v18
    dd 0x38482d24    ; 01ef8: v_or_b32_e32 v36, v36, v22
    dd 0xbfa00011    ; 01efc: s_branch 17
    dd 0xbf870091    ; 01f00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362c240e    ; 01f04: v_and_b32_e32 v22, s14, v18
    dd 0x7c942c11    ; 01f08: v_cmp_eq_u32_e32 vcc_lo, s17, v22
    dd 0x8b076a06    ; 01f0c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01f10: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01f14: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01f18: s_cbranch_execz 9
    dd 0x32242412    ; 01f1c: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 01f20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 01f24: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x002d0512    ; 01f30: v_lshl_add_u32 v18, v18, 2, s11
    dd 0xd8001148, 0x00002c12    ; 01f38: ds_add_u32 v18, v44 offset:4424
    dd 0x8c7e067e    ; 01f40: s_or_b32 exec_lo, exec_lo, s6
    dd 0x362426ff, 0x7fffffff    ; 01f44: v_and_b32_e32 v18, 0x7fffffff, v19
    dd 0x382c5a8d    ; 01f4c: v_or_b32_e32 v22, 13, v45
    dd 0xbf870112    ; 01f50: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a2480    ; 01f54: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0xd44c0006, 0x02022c3c    ; 01f58: v_cmp_gt_u32_e64 s6, s60, v22
    dd 0x02242680    ; 01f60: v_cndmask_b32_e32 v18, 0, v19, vcc_lo
    dd 0xbf870131    ; 01f64: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8224c1    ; 01f68: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 01f6c: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0x7c9a2c22    ; 01f78: v_cmp_ne_u32_e32 vcc_lo, s34, v22
    dd 0x3a242513    ; 01f7c: v_xor_b32_e32 v18, v19, v18
    dd 0xbf870001    ; 01f80: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022424ff, 0xff800000    ; 01f84: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a1e7e    ; 01f8c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 01f90: s_cbranch_vccz 16
    dd 0xbf870001    ; 01f94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922411    ; 01f98: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 01f9c: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 01fa4: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 01fa8: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00002000    ; 01fac: v_cndmask_b32_e64 v18, 0, 0x2000, s31
    dd 0xd5010013, 0x0019fe80, 0x00002000    ; 01fb8: v_cndmask_b32_e64 v19, 0, 0x2000, s6
    dd 0xbf870112    ; 01fc4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 01fc8: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 01fcc: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00011    ; 01fd0: s_branch 17
    dd 0xbf870091    ; 01fd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3626240e    ; 01fd8: v_and_b32_e32 v19, s14, v18
    dd 0x7c942611    ; 01fdc: v_cmp_eq_u32_e32 vcc_lo, s17, v19
    dd 0x8b076a06    ; 01fe0: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 01fe4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 01fe8: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 01fec: s_cbranch_execz 9
    dd 0x32242412    ; 01ff0: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 01ff4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 01ff8: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x002d0512    ; 02004: v_lshl_add_u32 v18, v18, 2, s11
    dd 0xd8001148, 0x00002c12    ; 0200c: ds_add_u32 v18, v44 offset:4424
    dd 0x8c7e067e    ; 02014: s_or_b32 exec_lo, exec_lo, s6
    dd 0x362428ff, 0x7fffffff    ; 02018: v_and_b32_e32 v18, 0x7fffffff, v20
    dd 0xbf8700a1    ; 02020: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 02024: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0xcf252080, 0x6a14008e, 0x14542d12    ; 02028: v_dual_cndmask_b32 v18, 0, v20, vcc_lo :: v_dual_bitop2_b32 v20, 14, v45 bitop3:0x54
    dd 0x7c8224c1    ; 02034: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xbf870132    ; 02038: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202283c    ; 0203c: v_cmp_gt_u32_e64 s6, s60, v20
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02044: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0x7c9a2822    ; 02050: v_cmp_ne_u32_e32 vcc_lo, s34, v20
    dd 0x3a242513    ; 02054: v_xor_b32_e32 v18, v19, v18
    dd 0xbf870001    ; 02058: s_delay_alu instid0(VALU_DEP_1)
    dd 0x022424ff, 0xff800000    ; 0205c: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0x8b6a1e7e    ; 02064: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02068: s_cbranch_vccz 16
    dd 0xbf870001    ; 0206c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c922411    ; 02070: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 02074: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 0207c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02080: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00004000    ; 02084: v_cndmask_b32_e64 v18, 0, 0x4000, s31
    dd 0xd5010013, 0x0019fe80, 0x00004000    ; 02090: v_cndmask_b32_e64 v19, 0, 0x4000, s6
    dd 0xbf870112    ; 0209c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 020a0: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 020a4: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00011    ; 020a8: s_branch 17
    dd 0xbf870091    ; 020ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3626240e    ; 020b0: v_and_b32_e32 v19, s14, v18
    dd 0x7c942611    ; 020b4: v_cmp_eq_u32_e32 vcc_lo, s17, v19
    dd 0x8b076a06    ; 020b8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 020bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 020c0: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 020c4: s_cbranch_execz 9
    dd 0x32242412    ; 020c8: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 020cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 020d0: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x002d0512    ; 020dc: v_lshl_add_u32 v18, v18, 2, s11
    dd 0xd8001148, 0x00002c12    ; 020e4: ds_add_u32 v18, v44 offset:4424
    dd 0x8c7e067e    ; 020ec: s_or_b32 exec_lo, exec_lo, s6
    dd 0x36242aff, 0x7fffffff    ; 020f0: v_and_b32_e32 v18, 0x7fffffff, v21
    dd 0xbf8700a1    ; 020f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 020fc: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0x02242a80    ; 02100: v_cndmask_b32_e32 v18, 0, v21, vcc_lo
    dd 0x7c8224c1    ; 02104: v_cmp_lt_i32_e32 vcc_lo, -1, v18
    dd 0xd5010013, 0x01a9fec1, 0x80000000    ; 02108: v_cndmask_b32_e64 v19, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02114: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a242513    ; 02118: v_xor_b32_e32 v18, v19, v18
    dd 0x38285a8f    ; 0211c: v_or_b32_e32 v20, 15, v45
    dd 0x7c9a2822    ; 02120: v_cmp_ne_u32_e32 vcc_lo, s34, v20
    dd 0xbf870003    ; 02124: s_delay_alu instid0(VALU_DEP_3)
    dd 0x022424ff, 0xff800000    ; 02128: v_cndmask_b32_e32 v18, 0xff800000, v18, vcc_lo
    dd 0xd44c0006, 0x0202283c    ; 02130: v_cmp_gt_u32_e64 s6, s60, v20
    dd 0x8b6a1e7e    ; 02138: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 0213c: s_cbranch_vccz 15
    dd 0x7c922411    ; 02140: v_cmp_lt_u32_e32 vcc_lo, s17, v18
    dd 0xd44a0007, 0x02022411    ; 02144: v_cmp_eq_u32_e64 s7, s17, v18
    dd 0x8b1f6a06    ; 0214c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02150: s_and_b32 s6, s6, s7
    dd 0xd5010012, 0x007dfe80, 0x00008000    ; 02154: v_cndmask_b32_e64 v18, 0, 0x8000, s31
    dd 0xd5010013, 0x0019fe80, 0x00008000    ; 02160: v_cndmask_b32_e64 v19, 0, 0x8000, s6
    dd 0xbf870112    ; 0216c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38442522    ; 02170: v_or_b32_e32 v34, v34, v18
    dd 0x38482724    ; 02174: v_or_b32_e32 v36, v36, v19
    dd 0xbfa00010    ; 02178: s_branch 16
    dd 0x3626240e    ; 0217c: v_and_b32_e32 v19, s14, v18
    dd 0xbf8704a1    ; 02180: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c942611    ; 02184: v_cmp_eq_u32_e32 vcc_lo, s17, v19
    dd 0x8b076a06    ; 02188: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 0218c: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02190: s_cbranch_execz 9
    dd 0x32242412    ; 02194: v_lshrrev_b32_e32 v18, s18, v18
    dd 0xbf870091    ; 02198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340112, 0x8449ff12, 0x000000ff    ; 0219c: v_bitop3_b32 v18, v18, 0xff, v18 bitop3:0xc
    dd 0xd6460012, 0x002d0512    ; 021a8: v_lshl_add_u32 v18, v18, 2, s11
    dd 0xd8001148, 0x00002c12    ; 021b0: ds_add_u32 v18, v44 offset:4424
    dd 0x8c7e067e    ; 021b8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00003    ; 021bc: s_wait_loadcnt 0x3
    dd 0x36241cff, 0x7fffffff    ; 021c0: v_and_b32_e32 v18, 0x7fffffff, v14
    dd 0xd44c0006, 0x0202623c    ; 021c8: v_cmp_gt_u32_e64 s6, s60, v49
    dd 0xbf8700a2    ; 021d0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a2480    ; 021d4: v_cmp_ne_u32_e32 vcc_lo, 0, v18
    dd 0x021c1c80    ; 021d8: v_cndmask_b32_e32 v14, 0, v14, vcc_lo
    dd 0x7c821cc1    ; 021dc: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd5010012, 0x01a9fec1, 0x80000000    ; 021e0: v_cndmask_b32_e64 v18, -1, 0x80000000, vcc_lo
    dd 0x7c9a6222    ; 021ec: v_cmp_ne_u32_e32 vcc_lo, s34, v49
    dd 0xbf870092    ; 021f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a1c1d12    ; 021f4: v_xor_b32_e32 v14, v18, v14
    dd 0x021c1cff, 0xff800000    ; 021f8: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a1e7e    ; 02200: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02204: s_cbranch_vccz 16
    dd 0xbf870001    ; 02208: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c11    ; 0220c: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 02210: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 02218: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 0221c: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00010000    ; 02220: v_cndmask_b32_e64 v14, 0, 0x10000, s31
    dd 0xd5010012, 0x0019fe80, 0x00010000    ; 0222c: v_cndmask_b32_e64 v18, 0, 0x10000, s6
    dd 0xbf870112    ; 02238: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 0223c: v_or_b32_e32 v34, v34, v14
    dd 0x38482524    ; 02240: v_or_b32_e32 v36, v36, v18
    dd 0xbfa00011    ; 02244: s_branch 17
    dd 0xbf870091    ; 02248: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36241c0e    ; 0224c: v_and_b32_e32 v18, s14, v14
    dd 0x7c942411    ; 02250: v_cmp_eq_u32_e32 vcc_lo, s17, v18
    dd 0x8b076a06    ; 02254: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02258: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 0225c: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02260: s_cbranch_execz 9
    dd 0x321c1c12    ; 02264: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 02268: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 0226c: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x002d050e    ; 02278: v_lshl_add_u32 v14, v14, 2, s11
    dd 0xd8001148, 0x00002c0e    ; 02280: ds_add_u32 v14, v44 offset:4424
    dd 0x8c7e067e    ; 02288: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361c1eff, 0x7fffffff    ; 0228c: v_and_b32_e32 v14, 0x7fffffff, v15
    dd 0x38245a91    ; 02294: v_or_b32_e32 v18, 17, v45
    dd 0xbf870112    ; 02298: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a1c80    ; 0229c: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0xd44c0006, 0x0202243c    ; 022a0: v_cmp_gt_u32_e64 s6, s60, v18
    dd 0x021c1e80    ; 022a8: v_cndmask_b32_e32 v14, 0, v15, vcc_lo
    dd 0xbf870131    ; 022ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c821cc1    ; 022b0: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 022b4: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0x7c9a2422    ; 022c0: v_cmp_ne_u32_e32 vcc_lo, s34, v18
    dd 0x3a1c1d0f    ; 022c4: v_xor_b32_e32 v14, v15, v14
    dd 0xbf870001    ; 022c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021c1cff, 0xff800000    ; 022cc: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a1e7e    ; 022d4: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 022d8: s_cbranch_vccz 16
    dd 0xbf870001    ; 022dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c11    ; 022e0: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 022e4: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 022ec: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 022f0: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00020000    ; 022f4: v_cndmask_b32_e64 v14, 0, 0x20000, s31
    dd 0xd501000f, 0x0019fe80, 0x00020000    ; 02300: v_cndmask_b32_e64 v15, 0, 0x20000, s6
    dd 0xbf870112    ; 0230c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 02310: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 02314: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00011    ; 02318: s_branch 17
    dd 0xbf870091    ; 0231c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1c0e    ; 02320: v_and_b32_e32 v15, s14, v14
    dd 0x7c941e11    ; 02324: v_cmp_eq_u32_e32 vcc_lo, s17, v15
    dd 0x8b076a06    ; 02328: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0232c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02330: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02334: s_cbranch_execz 9
    dd 0x321c1c12    ; 02338: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 0233c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 02340: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x002d050e    ; 0234c: v_lshl_add_u32 v14, v14, 2, s11
    dd 0xd8001148, 0x00002c0e    ; 02354: ds_add_u32 v14, v44 offset:4424
    dd 0x8c7e067e    ; 0235c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361c20ff, 0x7fffffff    ; 02360: v_and_b32_e32 v14, 0x7fffffff, v16
    dd 0xbf8700a1    ; 02368: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 0236c: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0xcf252080, 0x6a100092, 0x10542d0e    ; 02370: v_dual_cndmask_b32 v14, 0, v16, vcc_lo :: v_dual_bitop2_b32 v16, 18, v45 bitop3:0x54
    dd 0x7c821cc1    ; 0237c: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xbf870132    ; 02380: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202203c    ; 02384: v_cmp_gt_u32_e64 s6, s60, v16
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 0238c: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0x7c9a2022    ; 02398: v_cmp_ne_u32_e32 vcc_lo, s34, v16
    dd 0x3a1c1d0f    ; 0239c: v_xor_b32_e32 v14, v15, v14
    dd 0xbf870001    ; 023a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021c1cff, 0xff800000    ; 023a4: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0x8b6a1e7e    ; 023ac: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 023b0: s_cbranch_vccz 16
    dd 0xbf870001    ; 023b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921c11    ; 023b8: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 023bc: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 023c4: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 023c8: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00040000    ; 023cc: v_cndmask_b32_e64 v14, 0, 0x40000, s31
    dd 0xd501000f, 0x0019fe80, 0x00040000    ; 023d8: v_cndmask_b32_e64 v15, 0, 0x40000, s6
    dd 0xbf870112    ; 023e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 023e8: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 023ec: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00011    ; 023f0: s_branch 17
    dd 0xbf870091    ; 023f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361e1c0e    ; 023f8: v_and_b32_e32 v15, s14, v14
    dd 0x7c941e11    ; 023fc: v_cmp_eq_u32_e32 vcc_lo, s17, v15
    dd 0x8b076a06    ; 02400: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02404: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02408: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 0240c: s_cbranch_execz 9
    dd 0x321c1c12    ; 02410: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 02414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 02418: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x002d050e    ; 02424: v_lshl_add_u32 v14, v14, 2, s11
    dd 0xd8001148, 0x00002c0e    ; 0242c: ds_add_u32 v14, v44 offset:4424
    dd 0x8c7e067e    ; 02434: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361c22ff, 0x7fffffff    ; 02438: v_and_b32_e32 v14, 0x7fffffff, v17
    dd 0xbf8700a1    ; 02440: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 02444: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0x021c2280    ; 02448: v_cndmask_b32_e32 v14, 0, v17, vcc_lo
    dd 0x7c821cc1    ; 0244c: v_cmp_lt_i32_e32 vcc_lo, -1, v14
    dd 0xd501000f, 0x01a9fec1, 0x80000000    ; 02450: v_cndmask_b32_e64 v15, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 0245c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a1c1d0f    ; 02460: v_xor_b32_e32 v14, v15, v14
    dd 0x38205a93    ; 02464: v_or_b32_e32 v16, 19, v45
    dd 0x7c9a2022    ; 02468: v_cmp_ne_u32_e32 vcc_lo, s34, v16
    dd 0xbf870003    ; 0246c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x021c1cff, 0xff800000    ; 02470: v_cndmask_b32_e32 v14, 0xff800000, v14, vcc_lo
    dd 0xd44c0006, 0x0202203c    ; 02478: v_cmp_gt_u32_e64 s6, s60, v16
    dd 0x8b6a1e7e    ; 02480: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 02484: s_cbranch_vccz 15
    dd 0x7c921c11    ; 02488: v_cmp_lt_u32_e32 vcc_lo, s17, v14
    dd 0xd44a0007, 0x02021c11    ; 0248c: v_cmp_eq_u32_e64 s7, s17, v14
    dd 0x8b1f6a06    ; 02494: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02498: s_and_b32 s6, s6, s7
    dd 0xd501000e, 0x007dfe80, 0x00080000    ; 0249c: v_cndmask_b32_e64 v14, 0, 0x80000, s31
    dd 0xd501000f, 0x0019fe80, 0x00080000    ; 024a8: v_cndmask_b32_e64 v15, 0, 0x80000, s6
    dd 0xbf870112    ; 024b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441d22    ; 024b8: v_or_b32_e32 v34, v34, v14
    dd 0x38481f24    ; 024bc: v_or_b32_e32 v36, v36, v15
    dd 0xbfa00010    ; 024c0: s_branch 16
    dd 0x361e1c0e    ; 024c4: v_and_b32_e32 v15, s14, v14
    dd 0xbf8704a1    ; 024c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c941e11    ; 024cc: v_cmp_eq_u32_e32 vcc_lo, s17, v15
    dd 0x8b076a06    ; 024d0: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 024d4: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 024d8: s_cbranch_execz 9
    dd 0x321c1c12    ; 024dc: v_lshrrev_b32_e32 v14, s18, v14
    dd 0xbf870091    ; 024e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010e, 0x8439ff0e, 0x000000ff    ; 024e4: v_bitop3_b32 v14, v14, 0xff, v14 bitop3:0xc
    dd 0xd646000e, 0x002d050e    ; 024f0: v_lshl_add_u32 v14, v14, 2, s11
    dd 0xd8001148, 0x00002c0e    ; 024f8: ds_add_u32 v14, v44 offset:4424
    dd 0x8c7e067e    ; 02500: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00002    ; 02504: s_wait_loadcnt 0x2
    dd 0x361c14ff, 0x7fffffff    ; 02508: v_and_b32_e32 v14, 0x7fffffff, v10
    dd 0xd44c0006, 0x0202603c    ; 02510: v_cmp_gt_u32_e64 s6, s60, v48
    dd 0xbf8700a2    ; 02518: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1c80    ; 0251c: v_cmp_ne_u32_e32 vcc_lo, 0, v14
    dd 0x02141480    ; 02520: v_cndmask_b32_e32 v10, 0, v10, vcc_lo
    dd 0x7c8214c1    ; 02524: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000e, 0x01a9fec1, 0x80000000    ; 02528: v_cndmask_b32_e64 v14, -1, 0x80000000, vcc_lo
    dd 0x7c9a6022    ; 02534: v_cmp_ne_u32_e32 vcc_lo, s34, v48
    dd 0xbf870092    ; 02538: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a14150e    ; 0253c: v_xor_b32_e32 v10, v14, v10
    dd 0x021414ff, 0xff800000    ; 02540: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a1e7e    ; 02548: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 0254c: s_cbranch_vccz 16
    dd 0xbf870001    ; 02550: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921411    ; 02554: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 02558: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 02560: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02564: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00100000    ; 02568: v_cndmask_b32_e64 v10, 0, 0x100000, s31
    dd 0xd501000e, 0x0019fe80, 0x00100000    ; 02574: v_cndmask_b32_e64 v14, 0, 0x100000, s6
    dd 0xbf870112    ; 02580: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 02584: v_or_b32_e32 v34, v34, v10
    dd 0x38481d24    ; 02588: v_or_b32_e32 v36, v36, v14
    dd 0xbfa00011    ; 0258c: s_branch 17
    dd 0xbf870091    ; 02590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361c140e    ; 02594: v_and_b32_e32 v14, s14, v10
    dd 0x7c941c11    ; 02598: v_cmp_eq_u32_e32 vcc_lo, s17, v14
    dd 0x8b076a06    ; 0259c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 025a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 025a4: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 025a8: s_cbranch_execz 9
    dd 0x32141412    ; 025ac: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 025b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 025b4: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x002d050a    ; 025c0: v_lshl_add_u32 v10, v10, 2, s11
    dd 0xd8001148, 0x00002c0a    ; 025c8: ds_add_u32 v10, v44 offset:4424
    dd 0x8c7e067e    ; 025d0: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361416ff, 0x7fffffff    ; 025d4: v_and_b32_e32 v10, 0x7fffffff, v11
    dd 0x381c5a95    ; 025dc: v_or_b32_e32 v14, 21, v45
    dd 0xbf870112    ; 025e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a1480    ; 025e4: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xd44c0006, 0x02021c3c    ; 025e8: v_cmp_gt_u32_e64 s6, s60, v14
    dd 0x02141680    ; 025f0: v_cndmask_b32_e32 v10, 0, v11, vcc_lo
    dd 0xbf870131    ; 025f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8214c1    ; 025f8: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 025fc: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0x7c9a1c22    ; 02608: v_cmp_ne_u32_e32 vcc_lo, s34, v14
    dd 0x3a14150b    ; 0260c: v_xor_b32_e32 v10, v11, v10
    dd 0xbf870001    ; 02610: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021414ff, 0xff800000    ; 02614: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a1e7e    ; 0261c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02620: s_cbranch_vccz 16
    dd 0xbf870001    ; 02624: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921411    ; 02628: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 0262c: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 02634: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02638: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00200000    ; 0263c: v_cndmask_b32_e64 v10, 0, 0x200000, s31
    dd 0xd501000b, 0x0019fe80, 0x00200000    ; 02648: v_cndmask_b32_e64 v11, 0, 0x200000, s6
    dd 0xbf870112    ; 02654: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 02658: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 0265c: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00011    ; 02660: s_branch 17
    dd 0xbf870091    ; 02664: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3616140e    ; 02668: v_and_b32_e32 v11, s14, v10
    dd 0x7c941611    ; 0266c: v_cmp_eq_u32_e32 vcc_lo, s17, v11
    dd 0x8b076a06    ; 02670: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02674: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02678: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 0267c: s_cbranch_execz 9
    dd 0x32141412    ; 02680: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 02684: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 02688: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x002d050a    ; 02694: v_lshl_add_u32 v10, v10, 2, s11
    dd 0xd8001148, 0x00002c0a    ; 0269c: ds_add_u32 v10, v44 offset:4424
    dd 0x8c7e067e    ; 026a4: s_or_b32 exec_lo, exec_lo, s6
    dd 0x361418ff, 0x7fffffff    ; 026a8: v_and_b32_e32 v10, 0x7fffffff, v12
    dd 0xbf8700a1    ; 026b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 026b4: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0xcf252080, 0x6a0c0096, 0x0c542d0a    ; 026b8: v_dual_cndmask_b32 v10, 0, v12, vcc_lo :: v_dual_bitop2_b32 v12, 22, v45 bitop3:0x54
    dd 0x7c8214c1    ; 026c4: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xbf870132    ; 026c8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202183c    ; 026cc: v_cmp_gt_u32_e64 s6, s60, v12
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 026d4: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0x7c9a1822    ; 026e0: v_cmp_ne_u32_e32 vcc_lo, s34, v12
    dd 0x3a14150b    ; 026e4: v_xor_b32_e32 v10, v11, v10
    dd 0xbf870001    ; 026e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x021414ff, 0xff800000    ; 026ec: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0x8b6a1e7e    ; 026f4: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 026f8: s_cbranch_vccz 16
    dd 0xbf870001    ; 026fc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c921411    ; 02700: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 02704: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 0270c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02710: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00400000    ; 02714: v_cndmask_b32_e64 v10, 0, 0x400000, s31
    dd 0xd501000b, 0x0019fe80, 0x00400000    ; 02720: v_cndmask_b32_e64 v11, 0, 0x400000, s6
    dd 0xbf870112    ; 0272c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 02730: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 02734: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00011    ; 02738: s_branch 17
    dd 0xbf870091    ; 0273c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3616140e    ; 02740: v_and_b32_e32 v11, s14, v10
    dd 0x7c941611    ; 02744: v_cmp_eq_u32_e32 vcc_lo, s17, v11
    dd 0x8b076a06    ; 02748: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 0274c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02750: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02754: s_cbranch_execz 9
    dd 0x32141412    ; 02758: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 0275c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 02760: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x002d050a    ; 0276c: v_lshl_add_u32 v10, v10, 2, s11
    dd 0xd8001148, 0x00002c0a    ; 02774: ds_add_u32 v10, v44 offset:4424
    dd 0x8c7e067e    ; 0277c: s_or_b32 exec_lo, exec_lo, s6
    dd 0x36141aff, 0x7fffffff    ; 02780: v_and_b32_e32 v10, 0x7fffffff, v13
    dd 0xbf8700a1    ; 02788: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 0278c: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0x02141a80    ; 02790: v_cndmask_b32_e32 v10, 0, v13, vcc_lo
    dd 0x7c8214c1    ; 02794: v_cmp_lt_i32_e32 vcc_lo, -1, v10
    dd 0xd501000b, 0x01a9fec1, 0x80000000    ; 02798: v_cndmask_b32_e64 v11, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 027a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a14150b    ; 027a8: v_xor_b32_e32 v10, v11, v10
    dd 0x38185a97    ; 027ac: v_or_b32_e32 v12, 23, v45
    dd 0x7c9a1822    ; 027b0: v_cmp_ne_u32_e32 vcc_lo, s34, v12
    dd 0xbf870003    ; 027b4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x021414ff, 0xff800000    ; 027b8: v_cndmask_b32_e32 v10, 0xff800000, v10, vcc_lo
    dd 0xd44c0006, 0x0202183c    ; 027c0: v_cmp_gt_u32_e64 s6, s60, v12
    dd 0x8b6a1e7e    ; 027c8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 027cc: s_cbranch_vccz 15
    dd 0x7c921411    ; 027d0: v_cmp_lt_u32_e32 vcc_lo, s17, v10
    dd 0xd44a0007, 0x02021411    ; 027d4: v_cmp_eq_u32_e64 s7, s17, v10
    dd 0x8b1f6a06    ; 027dc: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 027e0: s_and_b32 s6, s6, s7
    dd 0xd501000a, 0x007dfe80, 0x00800000    ; 027e4: v_cndmask_b32_e64 v10, 0, 0x800000, s31
    dd 0xd501000b, 0x0019fe80, 0x00800000    ; 027f0: v_cndmask_b32_e64 v11, 0, 0x800000, s6
    dd 0xbf870112    ; 027fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38441522    ; 02800: v_or_b32_e32 v34, v34, v10
    dd 0x38481724    ; 02804: v_or_b32_e32 v36, v36, v11
    dd 0xbfa00010    ; 02808: s_branch 16
    dd 0x3616140e    ; 0280c: v_and_b32_e32 v11, s14, v10
    dd 0xbf8704a1    ; 02810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c941611    ; 02814: v_cmp_eq_u32_e32 vcc_lo, s17, v11
    dd 0x8b076a06    ; 02818: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 0281c: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02820: s_cbranch_execz 9
    dd 0x32141412    ; 02824: v_lshrrev_b32_e32 v10, s18, v10
    dd 0xbf870091    ; 02828: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd634010a, 0x8429ff0a, 0x000000ff    ; 0282c: v_bitop3_b32 v10, v10, 0xff, v10 bitop3:0xc
    dd 0xd646000a, 0x002d050a    ; 02838: v_lshl_add_u32 v10, v10, 2, s11
    dd 0xd8001148, 0x00002c0a    ; 02840: ds_add_u32 v10, v44 offset:4424
    dd 0x8c7e067e    ; 02848: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00001    ; 0284c: s_wait_loadcnt 0x1
    dd 0x36140cff, 0x7fffffff    ; 02850: v_and_b32_e32 v10, 0x7fffffff, v6
    dd 0xd44c0006, 0x02025e3c    ; 02858: v_cmp_gt_u32_e64 s6, s60, v47
    dd 0xbf8700a2    ; 02860: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a1480    ; 02864: v_cmp_ne_u32_e32 vcc_lo, 0, v10
    dd 0x020c0c80    ; 02868: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x7c820cc1    ; 0286c: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd501000a, 0x01a9fec1, 0x80000000    ; 02870: v_cndmask_b32_e64 v10, -1, 0x80000000, vcc_lo
    dd 0x7c9a5e22    ; 0287c: v_cmp_ne_u32_e32 vcc_lo, s34, v47
    dd 0xbf870092    ; 02880: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a0c0d0a    ; 02884: v_xor_b32_e32 v6, v10, v6
    dd 0x020c0cff, 0xff800000    ; 02888: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a1e7e    ; 02890: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02894: s_cbranch_vccz 16
    dd 0xbf870001    ; 02898: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c11    ; 0289c: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 028a0: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 028a8: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 028ac: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x01000000    ; 028b0: v_cndmask_b32_e64 v6, 0, 0x1000000, s31
    dd 0xd501000a, 0x0019fe80, 0x01000000    ; 028bc: v_cndmask_b32_e64 v10, 0, 0x1000000, s6
    dd 0xbf870112    ; 028c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 028cc: v_or_b32_e32 v34, v34, v6
    dd 0x38481524    ; 028d0: v_or_b32_e32 v36, v36, v10
    dd 0xbfa00011    ; 028d4: s_branch 17
    dd 0xbf870091    ; 028d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36140c0e    ; 028dc: v_and_b32_e32 v10, s14, v6
    dd 0x7c941411    ; 028e0: v_cmp_eq_u32_e32 vcc_lo, s17, v10
    dd 0x8b076a06    ; 028e4: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 028e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 028ec: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 028f0: s_cbranch_execz 9
    dd 0x320c0c12    ; 028f4: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 028f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 028fc: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x002d0506    ; 02908: v_lshl_add_u32 v6, v6, 2, s11
    dd 0xd8001148, 0x00002c06    ; 02910: ds_add_u32 v6, v44 offset:4424
    dd 0x8c7e067e    ; 02918: s_or_b32 exec_lo, exec_lo, s6
    dd 0x360c0eff, 0x7fffffff    ; 0291c: v_and_b32_e32 v6, 0x7fffffff, v7
    dd 0x38145a99    ; 02924: v_or_b32_e32 v10, 25, v45
    dd 0xbf870112    ; 02928: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a0c80    ; 0292c: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0xd44c0006, 0x0202143c    ; 02930: v_cmp_gt_u32_e64 s6, s60, v10
    dd 0x020c0e80    ; 02938: v_cndmask_b32_e32 v6, 0, v7, vcc_lo
    dd 0xbf870131    ; 0293c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c820cc1    ; 02940: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 02944: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0x7c9a1422    ; 02950: v_cmp_ne_u32_e32 vcc_lo, s34, v10
    dd 0x3a0c0d07    ; 02954: v_xor_b32_e32 v6, v7, v6
    dd 0xbf870001    ; 02958: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020c0cff, 0xff800000    ; 0295c: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a1e7e    ; 02964: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02968: s_cbranch_vccz 16
    dd 0xbf870001    ; 0296c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c11    ; 02970: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 02974: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 0297c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02980: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x02000000    ; 02984: v_cndmask_b32_e64 v6, 0, 0x2000000, s31
    dd 0xd5010007, 0x0019fe80, 0x02000000    ; 02990: v_cndmask_b32_e64 v7, 0, 0x2000000, s6
    dd 0xbf870112    ; 0299c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 029a0: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 029a4: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00011    ; 029a8: s_branch 17
    dd 0xbf870091    ; 029ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e0c0e    ; 029b0: v_and_b32_e32 v7, s14, v6
    dd 0x7c940e11    ; 029b4: v_cmp_eq_u32_e32 vcc_lo, s17, v7
    dd 0x8b076a06    ; 029b8: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 029bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 029c0: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 029c4: s_cbranch_execz 9
    dd 0x320c0c12    ; 029c8: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 029cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 029d0: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x002d0506    ; 029dc: v_lshl_add_u32 v6, v6, 2, s11
    dd 0xd8001148, 0x00002c06    ; 029e4: ds_add_u32 v6, v44 offset:4424
    dd 0x8c7e067e    ; 029ec: s_or_b32 exec_lo, exec_lo, s6
    dd 0x360c10ff, 0x7fffffff    ; 029f0: v_and_b32_e32 v6, 0x7fffffff, v8
    dd 0xbf8700a1    ; 029f8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 029fc: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0xcf252080, 0x6a08009a, 0x08542d06    ; 02a00: v_dual_cndmask_b32 v6, 0, v8, vcc_lo :: v_dual_bitop2_b32 v8, 26, v45 bitop3:0x54
    dd 0x7c820cc1    ; 02a0c: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xbf870132    ; 02a10: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202103c    ; 02a14: v_cmp_gt_u32_e64 s6, s60, v8
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 02a1c: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0x7c9a1022    ; 02a28: v_cmp_ne_u32_e32 vcc_lo, s34, v8
    dd 0x3a0c0d07    ; 02a2c: v_xor_b32_e32 v6, v7, v6
    dd 0xbf870001    ; 02a30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020c0cff, 0xff800000    ; 02a34: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0x8b6a1e7e    ; 02a3c: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02a40: s_cbranch_vccz 16
    dd 0xbf870001    ; 02a44: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920c11    ; 02a48: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 02a4c: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 02a54: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02a58: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x04000000    ; 02a5c: v_cndmask_b32_e64 v6, 0, 0x4000000, s31
    dd 0xd5010007, 0x0019fe80, 0x04000000    ; 02a68: v_cndmask_b32_e64 v7, 0, 0x4000000, s6
    dd 0xbf870112    ; 02a74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 02a78: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 02a7c: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00011    ; 02a80: s_branch 17
    dd 0xbf870091    ; 02a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e0c0e    ; 02a88: v_and_b32_e32 v7, s14, v6
    dd 0x7c940e11    ; 02a8c: v_cmp_eq_u32_e32 vcc_lo, s17, v7
    dd 0x8b076a06    ; 02a90: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02a94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02a98: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02a9c: s_cbranch_execz 9
    dd 0x320c0c12    ; 02aa0: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 02aa4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 02aa8: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x002d0506    ; 02ab4: v_lshl_add_u32 v6, v6, 2, s11
    dd 0xd8001148, 0x00002c06    ; 02abc: ds_add_u32 v6, v44 offset:4424
    dd 0x8c7e067e    ; 02ac4: s_or_b32 exec_lo, exec_lo, s6
    dd 0x360c12ff, 0x7fffffff    ; 02ac8: v_and_b32_e32 v6, 0x7fffffff, v9
    dd 0xbf8700a1    ; 02ad0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 02ad4: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0x020c1280    ; 02ad8: v_cndmask_b32_e32 v6, 0, v9, vcc_lo
    dd 0x7c820cc1    ; 02adc: v_cmp_lt_i32_e32 vcc_lo, -1, v6
    dd 0xd5010007, 0x01a9fec1, 0x80000000    ; 02ae0: v_cndmask_b32_e64 v7, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02aec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a0c0d07    ; 02af0: v_xor_b32_e32 v6, v7, v6
    dd 0x38105a9b    ; 02af4: v_or_b32_e32 v8, 27, v45
    dd 0x7c9a1022    ; 02af8: v_cmp_ne_u32_e32 vcc_lo, s34, v8
    dd 0xbf870003    ; 02afc: s_delay_alu instid0(VALU_DEP_3)
    dd 0x020c0cff, 0xff800000    ; 02b00: v_cndmask_b32_e32 v6, 0xff800000, v6, vcc_lo
    dd 0xd44c0006, 0x0202103c    ; 02b08: v_cmp_gt_u32_e64 s6, s60, v8
    dd 0x8b6a1e7e    ; 02b10: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000f    ; 02b14: s_cbranch_vccz 15
    dd 0x7c920c11    ; 02b18: v_cmp_lt_u32_e32 vcc_lo, s17, v6
    dd 0xd44a0007, 0x02020c11    ; 02b1c: v_cmp_eq_u32_e64 s7, s17, v6
    dd 0x8b1f6a06    ; 02b24: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02b28: s_and_b32 s6, s6, s7
    dd 0xd5010006, 0x007dfe80, 0x08000000    ; 02b2c: v_cndmask_b32_e64 v6, 0, 0x8000000, s31
    dd 0xd5010007, 0x0019fe80, 0x08000000    ; 02b38: v_cndmask_b32_e64 v7, 0, 0x8000000, s6
    dd 0xbf870112    ; 02b44: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440d22    ; 02b48: v_or_b32_e32 v34, v34, v6
    dd 0x38480f24    ; 02b4c: v_or_b32_e32 v36, v36, v7
    dd 0xbfa00010    ; 02b50: s_branch 16
    dd 0x360e0c0e    ; 02b54: v_and_b32_e32 v7, s14, v6
    dd 0xbf8704a1    ; 02b58: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940e11    ; 02b5c: v_cmp_eq_u32_e32 vcc_lo, s17, v7
    dd 0x8b076a06    ; 02b60: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02b64: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02b68: s_cbranch_execz 9
    dd 0x320c0c12    ; 02b6c: v_lshrrev_b32_e32 v6, s18, v6
    dd 0xbf870091    ; 02b70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340106, 0x8419ff06, 0x000000ff    ; 02b74: v_bitop3_b32 v6, v6, 0xff, v6 bitop3:0xc
    dd 0xd6460006, 0x002d0506    ; 02b80: v_lshl_add_u32 v6, v6, 2, s11
    dd 0xd8001148, 0x00002c06    ; 02b88: ds_add_u32 v6, v44 offset:4424
    dd 0x8c7e067e    ; 02b90: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbfc00000    ; 02b94: s_wait_loadcnt 0x0
    dd 0x360c04ff, 0x7fffffff    ; 02b98: v_and_b32_e32 v6, 0x7fffffff, v2
    dd 0xd44c0006, 0x02025c3c    ; 02ba0: v_cmp_gt_u32_e64 s6, s60, v46
    dd 0xbf8700a2    ; 02ba8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0c80    ; 02bac: v_cmp_ne_u32_e32 vcc_lo, 0, v6
    dd 0x02040480    ; 02bb0: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0x7c8204c1    ; 02bb4: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010006, 0x01a9fec1, 0x80000000    ; 02bb8: v_cndmask_b32_e64 v6, -1, 0x80000000, vcc_lo
    dd 0x7c9a5c22    ; 02bc4: v_cmp_ne_u32_e32 vcc_lo, s34, v46
    dd 0xbf870092    ; 02bc8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3a040506    ; 02bcc: v_xor_b32_e32 v2, v6, v2
    dd 0x020404ff, 0xff800000    ; 02bd0: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a1e7e    ; 02bd8: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02bdc: s_cbranch_vccz 16
    dd 0xbf870001    ; 02be0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920411    ; 02be4: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 02be8: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 02bf0: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02bf4: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007dfe80, 0x10000000    ; 02bf8: v_cndmask_b32_e64 v2, 0, 0x10000000, s31
    dd 0xd5010006, 0x0019fe80, 0x10000000    ; 02c04: v_cndmask_b32_e64 v6, 0, 0x10000000, s6
    dd 0xbf870112    ; 02c10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 02c14: v_or_b32_e32 v34, v34, v2
    dd 0x38480d24    ; 02c18: v_or_b32_e32 v36, v36, v6
    dd 0xbfa00011    ; 02c1c: s_branch 17
    dd 0xbf870091    ; 02c20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360c040e    ; 02c24: v_and_b32_e32 v6, s14, v2
    dd 0x7c940c11    ; 02c28: v_cmp_eq_u32_e32 vcc_lo, s17, v6
    dd 0x8b076a06    ; 02c2c: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02c30: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02c34: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02c38: s_cbranch_execz 9
    dd 0x32040412    ; 02c3c: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 02c40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 02c44: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x002d0502    ; 02c50: v_lshl_add_u32 v2, v2, 2, s11
    dd 0xd8001148, 0x00002c02    ; 02c58: ds_add_u32 v2, v44 offset:4424
    dd 0x8c7e067e    ; 02c60: s_or_b32 exec_lo, exec_lo, s6
    dd 0x360406ff, 0x7fffffff    ; 02c64: v_and_b32_e32 v2, 0x7fffffff, v3
    dd 0x380c5a9d    ; 02c6c: v_or_b32_e32 v6, 29, v45
    dd 0xbf870112    ; 02c70: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7c9a0480    ; 02c74: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xd44c0006, 0x02020c3c    ; 02c78: v_cmp_gt_u32_e64 s6, s60, v6
    dd 0x02040680    ; 02c80: v_cndmask_b32_e32 v2, 0, v3, vcc_lo
    dd 0xbf870131    ; 02c84: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0x7c8204c1    ; 02c88: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 02c8c: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0x7c9a0c22    ; 02c98: v_cmp_ne_u32_e32 vcc_lo, s34, v6
    dd 0x3a040503    ; 02c9c: v_xor_b32_e32 v2, v3, v2
    dd 0xbf870001    ; 02ca0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020404ff, 0xff800000    ; 02ca4: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a1e7e    ; 02cac: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30010    ; 02cb0: s_cbranch_vccz 16
    dd 0xbf870001    ; 02cb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920411    ; 02cb8: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 02cbc: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 02cc4: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02cc8: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007dfe80, 0x20000000    ; 02ccc: v_cndmask_b32_e64 v2, 0, 0x20000000, s31
    dd 0xd5010003, 0x0019fe80, 0x20000000    ; 02cd8: v_cndmask_b32_e64 v3, 0, 0x20000000, s6
    dd 0xbf870112    ; 02ce4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 02ce8: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 02cec: v_or_b32_e32 v36, v36, v3
    dd 0xbfa00011    ; 02cf0: s_branch 17
    dd 0xbf870091    ; 02cf4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606040e    ; 02cf8: v_and_b32_e32 v3, s14, v2
    dd 0x7c940611    ; 02cfc: v_cmp_eq_u32_e32 vcc_lo, s17, v3
    dd 0x8b076a06    ; 02d00: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02d04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02d08: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02d0c: s_cbranch_execz 9
    dd 0x32040412    ; 02d10: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 02d14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 02d18: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x002d0502    ; 02d24: v_lshl_add_u32 v2, v2, 2, s11
    dd 0xd8001148, 0x00002c02    ; 02d2c: ds_add_u32 v2, v44 offset:4424
    dd 0x8c7e067e    ; 02d34: s_or_b32 exec_lo, exec_lo, s6
    dd 0x360408ff, 0x7fffffff    ; 02d38: v_and_b32_e32 v2, 0x7fffffff, v4
    dd 0xbf8700a1    ; 02d40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0480    ; 02d44: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0xcf252080, 0x6a04009e, 0x04542d02    ; 02d48: v_dual_cndmask_b32 v2, 0, v4, vcc_lo :: v_dual_bitop2_b32 v4, 30, v45 bitop3:0x54
    dd 0x7c8204c1    ; 02d54: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xbf870132    ; 02d58: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x0202083c    ; 02d5c: v_cmp_gt_u32_e64 s6, s60, v4
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 02d64: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0x7c9a0822    ; 02d70: v_cmp_ne_u32_e32 vcc_lo, s34, v4
    dd 0x3a040503    ; 02d74: v_xor_b32_e32 v2, v3, v2
    dd 0xbf870001    ; 02d78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x020404ff, 0xff800000    ; 02d7c: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0x8b6a1e7e    ; 02d84: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa3000e    ; 02d88: s_cbranch_vccz 14
    dd 0xbf870001    ; 02d8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c920411    ; 02d90: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 02d94: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 02d9c: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02da0: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007de880    ; 02da4: v_cndmask_b32_e64 v2, 0, 2.0, s31
    dd 0xd5010003, 0x0019e880    ; 02dac: v_cndmask_b32_e64 v3, 0, 2.0, s6
    dd 0xbf870112    ; 02db4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 02db8: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 02dbc: v_or_b32_e32 v36, v36, v3
    dd 0xbfa00011    ; 02dc0: s_branch 17
    dd 0xbf870091    ; 02dc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x3606040e    ; 02dc8: v_and_b32_e32 v3, s14, v2
    dd 0x7c940611    ; 02dcc: v_cmp_eq_u32_e32 vcc_lo, s17, v3
    dd 0x8b076a06    ; 02dd0: s_and_b32 s7, s6, vcc_lo
    dd 0xbf870009    ; 02dd4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862007    ; 02dd8: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02ddc: s_cbranch_execz 9
    dd 0x32040412    ; 02de0: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 02de4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 02de8: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x002d0502    ; 02df4: v_lshl_add_u32 v2, v2, 2, s11
    dd 0xd8001148, 0x00002c02    ; 02dfc: ds_add_u32 v2, v44 offset:4424
    dd 0x8c7e067e    ; 02e04: s_or_b32 exec_lo, exec_lo, s6
    dd 0x36040aff, 0x7fffffff    ; 02e08: v_and_b32_e32 v2, 0x7fffffff, v5
    dd 0xbf8700a1    ; 02e10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c9a0480    ; 02e14: v_cmp_ne_u32_e32 vcc_lo, 0, v2
    dd 0x02040a80    ; 02e18: v_cndmask_b32_e32 v2, 0, v5, vcc_lo
    dd 0x7c8204c1    ; 02e1c: v_cmp_lt_i32_e32 vcc_lo, -1, v2
    dd 0xd5010003, 0x01a9fec1, 0x80000000    ; 02e20: v_cndmask_b32_e64 v3, -1, 0x80000000, vcc_lo
    dd 0xbf8700a1    ; 02e2c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3a040503    ; 02e30: v_xor_b32_e32 v2, v3, v2
    dd 0x38085a9f    ; 02e34: v_or_b32_e32 v4, 31, v45
    dd 0x7c9a0822    ; 02e38: v_cmp_ne_u32_e32 vcc_lo, s34, v4
    dd 0xbf870003    ; 02e3c: s_delay_alu instid0(VALU_DEP_3)
    dd 0x020404ff, 0xff800000    ; 02e40: v_cndmask_b32_e32 v2, 0xff800000, v2, vcc_lo
    dd 0xd44c0006, 0x0202083c    ; 02e48: v_cmp_gt_u32_e64 s6, s60, v4
    dd 0x8b6a1e7e    ; 02e50: s_and_b32 vcc_lo, exec_lo, s30
    dd 0xbfa30011    ; 02e54: s_cbranch_vccz 17
    dd 0x7c920411    ; 02e58: v_cmp_lt_u32_e32 vcc_lo, s17, v2
    dd 0xd44a0007, 0x02020411    ; 02e5c: v_cmp_eq_u32_e64 s7, s17, v2
    dd 0x8b1f6a06    ; 02e64: s_and_b32 s31, s6, vcc_lo
    dd 0x8b060706    ; 02e68: s_and_b32 s6, s6, s7
    dd 0xd5010002, 0x007dfe80, 0x80000000    ; 02e6c: v_cndmask_b32_e64 v2, 0, 0x80000000, s31
    dd 0xd5010003, 0x0019fe80, 0x80000000    ; 02e78: v_cndmask_b32_e64 v3, 0, 0x80000000, s6
    dd 0xbf870112    ; 02e84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x38440522    ; 02e88: v_or_b32_e32 v34, v34, v2
    dd 0x38480724    ; 02e8c: v_or_b32_e32 v36, v36, v3
    dd 0x8b061e7e    ; 02e90: s_and_b32 s6, exec_lo, s30
    dd 0xbfa1f943    ; 02e94: s_cbranch_scc0 63811
    dd 0xbfa00013    ; 02e98: s_branch 19
    dd 0x3606040e    ; 02e9c: v_and_b32_e32 v3, s14, v2
    dd 0xbf8704a1    ; 02ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c940611    ; 02ea4: v_cmp_eq_u32_e32 vcc_lo, s17, v3
    dd 0x8b076a06    ; 02ea8: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 02eac: s_and_saveexec_b32 s6, s7
    dd 0xbfa50009    ; 02eb0: s_cbranch_execz 9
    dd 0x32040412    ; 02eb4: v_lshrrev_b32_e32 v2, s18, v2
    dd 0xbf870091    ; 02eb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6340102, 0x8409ff02, 0x000000ff    ; 02ebc: v_bitop3_b32 v2, v2, 0xff, v2 bitop3:0xc
    dd 0xd6460002, 0x002d0502    ; 02ec8: v_lshl_add_u32 v2, v2, 2, s11
    dd 0xd8001148, 0x00002c02    ; 02ed0: ds_add_u32 v2, v44 offset:4424
    dd 0x8c7e067e    ; 02ed8: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 02edc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b061e7e    ; 02ee0: s_and_b32 s6, exec_lo, s30
    dd 0xbfa1f92f    ; 02ee4: s_cbranch_scc0 63791
    dd 0xbf870001    ; 02ee8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd71e0007, 0x02010124    ; 02eec: v_bcnt_u32_b32 v7, v36, 0
    dd 0x7e0c0500    ; 02ef4: v_readfirstlane_b32 s6, v0
    dd 0xdacc0000, 0x02000726    ; 02ef8: ds_bpermute_b32 v2, v38, v7
    dd 0x85078506    ; 02f00: s_lshr_b32 s7, s6, 5
    dd 0xbfc60000    ; 02f04: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00010102    ; 02f08: v_cndmask_b32_e64 v2, v2, 0, s0
    dd 0xbf8700c1    ; 02f10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd71e0004, 0x02020524    ; 02f14: v_bcnt_u32_b32 v4, v36, v2
    dd 0xdacc0000, 0x03000427    ; 02f1c: ds_bpermute_b32 v3, v39, v4
    dd 0xbfc60000    ; 02f24: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00050103    ; 02f28: v_cndmask_b32_e64 v3, v3, 0, s1
    dd 0x4a0a0903    ; 02f30: v_add_nc_u32_e32 v5, v3, v4
    dd 0xdacc0000, 0x04000528    ; 02f34: ds_bpermute_b32 v4, v40, v5
    dd 0xbfc60000    ; 02f3c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00090104    ; 02f40: v_cndmask_b32_e64 v4, v4, 0, s2
    dd 0xbf8700c1    ; 02f48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a0c0b04    ; 02f4c: v_add_nc_u32_e32 v6, v4, v5
    dd 0xdacc0000, 0x05000629    ; 02f50: ds_bpermute_b32 v5, v41, v6
    dd 0xbfc60000    ; 02f58: s_wait_dscnt 0x0
    dd 0xd5010005, 0x000d0105    ; 02f5c: v_cndmask_b32_e64 v5, v5, 0, s3
    dd 0x4a100d05    ; 02f64: v_add_nc_u32_e32 v8, v5, v6
    dd 0xdacc0000, 0x0600082a    ; 02f68: ds_bpermute_b32 v6, v42, v8
    dd 0xbfc60000    ; 02f70: s_wait_dscnt 0x0
    dd 0xd5010006, 0x00110106    ; 02f74: v_cndmask_b32_e64 v6, v6, 0, s4
    dd 0xbf870001    ; 02f7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a101106    ; 02f80: v_add_nc_u32_e32 v8, v6, v8
    dd 0xbe9f2005    ; 02f84: s_and_saveexec_b32 s31, s5
    dd 0x84238207    ; 02f88: s_lshl_b32 s35, s7, 2
    dd 0xbf870009    ; 02f8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e120223    ; 02f90: v_mov_b32_e32 v9, s35
    dd 0xd8340000, 0x00000809    ; 02f94: ds_store_b32 v9, v8
    dd 0x8c7e1f7e    ; 02f9c: s_or_b32 exec_lo, exec_lo, s31
    dd 0xbfc60000    ; 02fa0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02fa4: s_barrier_signal -1
    dd 0xbf078007    ; 02fa8: s_cmp_lg_u32 s7, 0
    dd 0x986a80c1    ; 02fac: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf06    ; 02fb0: s_cmp_gt_u32 s6, 63
    dd 0xbf94ffff    ; 02fb4: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x0e000023    ; 02fb8: ds_load_b128 v[14:17], v35
    dd 0xdbfc0010, 0x12000023    ; 02fc0: ds_load_b128 v[18:21], v35 offset:16
    dd 0xbfc60001    ; 02fc8: s_wait_dscnt 0x1
    dd 0x02121c80    ; 02fcc: v_cndmask_b32_e32 v9, 0, v14, vcc_lo
    dd 0x986a80c1    ; 02fd0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 02fd4: s_cmp_gt_u32 s6, 0x5f
    dd 0x02141e80    ; 02fdc: v_cndmask_b32_e32 v10, 0, v15, vcc_lo
    dd 0x986a80c1    ; 02fe0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca602080, 0x0b0c120d    ; 02fe4: v_dual_cndmask_b32 v11, 0, v16 :: v_dual_add_nc_u32 v12, s13, v9
    dd 0xbf08ff06, 0x0000007f    ; 02fec: s_cmp_gt_u32 s6, 0x7f
    dd 0x4a1c1d0f    ; 02ff4: v_add_nc_u32_e32 v14, v15, v14
    dd 0x986a80c1    ; 02ff8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf8700c2    ; 02ffc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xca602280, 0x0c0c150c    ; 03000: v_dual_cndmask_b32 v12, 0, v17 :: v_dual_add_nc_u32 v13, v12, v10
    dd 0xbf08ff06, 0x0000009f    ; 03008: s_cmp_gt_u32 s6, 0x9f
    dd 0x986a80c1    ; 03010: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 03014: s_wait_dscnt 0x0
    dd 0xca602480, 0x0d16170d    ; 03018: v_dual_cndmask_b32 v13, 0, v18 :: v_dual_add_nc_u32 v22, v13, v11
    dd 0xbf08ff06, 0x000000bf    ; 03020: s_cmp_gt_u32 s6, 0xbf
    dd 0x986a80c1    ; 03028: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870141    ; 0302c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x4a1e1916    ; 03030: v_add_nc_u32_e32 v15, v22, v12
    dd 0xbf08ff06, 0x000000df    ; 03034: s_cmp_gt_u32 s6, 0xdf
    dd 0xcf40910e, 0x00100080, 0x0e6a1310    ; 0303c: v_dual_add_nc_u32 v16, v14, v16 :: v_dual_cndmask_b32 v14, 0, v19, vcc_lo
    dd 0x986a80c1    ; 03048: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca602880, 0x0f161b0f    ; 0304c: v_dual_cndmask_b32 v15, 0, v20 :: v_dual_add_nc_u32 v22, v15, v13
    dd 0xbf8701a2    ; 03054: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x4a202310    ; 03058: v_add_nc_u32_e32 v16, v16, v17
    dd 0x7c9a4880    ; 0305c: v_cmp_ne_u32_e32 vcc_lo, 0, v36
    dd 0x4a221d16    ; 03060: v_add_nc_u32_e32 v17, v22, v14
    dd 0xbf870091    ; 03064: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410110, 0x00120111, 0x11000f10    ; 03068: v_dual_add_nc_u32 v16, v16, v18 :: v_dual_add_nc_u32 v17, v17, v15
    dd 0x4c0e0f11    ; 03074: v_sub_nc_u32_e32 v7, v17, v7
    dd 0xbf870091    ; 03078: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf410110, 0x00130107, 0x07000810    ; 0307c: v_dual_add_nc_u32 v16, v16, v19 :: v_dual_add_nc_u32 v7, v7, v8
    dd 0x4a202910    ; 03088: v_add_nc_u32_e32 v16, v16, v20
    dd 0xbf870112    ; 0308c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44c0006, 0x02020e0f    ; 03090: v_cmp_gt_u32_e64 s6, s15, v7
    dd 0x4a102b10    ; 03098: v_add_nc_u32_e32 v8, v16, v21
    dd 0x8b06066a    ; 0309c: s_and_b32 s6, vcc_lo, s6
    dd 0xbf870001    ; 030a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e0e0508    ; 030a4: v_readfirstlane_b32 s7, v8
    dd 0xbe9f2006    ; 030a8: s_and_saveexec_b32 s31, s6
    dd 0xbfa50027    ; 030ac: s_cbranch_execz 39
    dd 0x4a0e1f0a    ; 030b0: v_add_nc_u32_e32 v7, v10, v15
    dd 0xbea30080    ; 030b4: s_mov_b32 s35, 0
    dd 0xbf870091    ; 030b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1d07    ; 030bc: v_add_nc_u32_e32 v7, v7, v14
    dd 0x4a0e1b07    ; 030c0: v_add_nc_u32_e32 v7, v7, v13
    dd 0xbf870091    ; 030c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1907    ; 030c8: v_add_nc_u32_e32 v7, v7, v12
    dd 0x4a0e1707    ; 030cc: v_add_nc_u32_e32 v7, v7, v11
    dd 0xbf870091    ; 030d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e1307    ; 030d4: v_add_nc_u32_e32 v7, v7, v9
    dd 0x4a0e0e81    ; 030d8: v_add_nc_u32_e32 v7, 1, v7
    dd 0xbf870091    ; 030dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x040a0d07    ; 030e0: v_add3_u32 v2, v7, v6, v2
    dd 0xd6550002, 0x04120702    ; 030e8: v_add3_u32 v2, v2, v3, v4
    dd 0xbf870001    ; 030f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6550002, 0x00360b02    ; 030f4: v_add3_u32 v2, v2, v5, s13
    dd 0xcf510080, 0x002400c1, 0x04002403    ; 030fc: v_dual_sub_nc_u32 v3, 0, v36 :: v_dual_add_nc_u32 v4, -1, v36
    dd 0xbf8701a2    ; 03108: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7c96040f    ; 0310c: v_cmp_le_u32_e32 vcc_lo, s15, v2
    dd 0x4a040481    ; 03110: v_add_nc_u32_e32 v2, 1, v2
    dd 0xd6570022, 0x048a0724    ; 03114: v_and_or_b32 v34, v36, v3, v34
    dd 0xbf870094    ; 0311c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36484904    ; 03120: v_and_b32_e32 v36, v4, v36
    dd 0xd44a0006, 0x02024880    ; 03124: v_cmp_eq_u32_e64 s6, 0, v36
    dd 0x8c066a06    ; 0312c: s_or_b32 s6, s6, vcc_lo
    dd 0xbf870499    ; 03130: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b06067e    ; 03134: s_and_b32 s6, exec_lo, s6
    dd 0x8c232306    ; 03138: s_or_b32 s35, s6, s35
    dd 0xbf870009    ; 0313c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x917e237e    ; 03140: s_and_not1_b32 exec_lo, exec_lo, s35
    dd 0xbfa6ffed    ; 03144: s_cbranch_execnz 65517
    dd 0x8c7e237e    ; 03148: s_or_b32 exec_lo, exec_lo, s35
    dd 0xbf870009    ; 0314c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e1f7e    ; 03150: s_or_b32 exec_lo, exec_lo, s31
    dd 0xd71e000a, 0x02010122    ; 03154: v_bcnt_u32_b32 v10, v34, 0
    dd 0xbe804ec1    ; 0315c: s_barrier_signal -1
    dd 0x7e0c0500    ; 03160: v_readfirstlane_b32 s6, v0
    dd 0xdacc0000, 0x02000a26    ; 03164: ds_bpermute_b32 v2, v38, v10
    dd 0x85248506    ; 0316c: s_lshr_b32 s36, s6, 5
    dd 0xbf94ffff    ; 03170: s_barrier_wait 0xffff
    dd 0xbfc60000    ; 03174: s_wait_dscnt 0x0
    dd 0xd5010002, 0x00010102    ; 03178: v_cndmask_b32_e64 v2, v2, 0, s0
    dd 0xbf8700c1    ; 03180: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd71e0002, 0x02020522    ; 03184: v_bcnt_u32_b32 v2, v34, v2
    dd 0xdacc0000, 0x03000227    ; 0318c: ds_bpermute_b32 v3, v39, v2
    dd 0xbfc60000    ; 03194: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00050103    ; 03198: v_cndmask_b32_e64 v3, v3, 0, s1
    dd 0x4a040503    ; 031a0: v_add_nc_u32_e32 v2, v3, v2
    dd 0xdacc0000, 0x03000228    ; 031a4: ds_bpermute_b32 v3, v40, v2
    dd 0xbfc60000    ; 031ac: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00090103    ; 031b0: v_cndmask_b32_e64 v3, v3, 0, s2
    dd 0xbf8700c1    ; 031b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a040503    ; 031bc: v_add_nc_u32_e32 v2, v3, v2
    dd 0xdacc0000, 0x03000229    ; 031c0: ds_bpermute_b32 v3, v41, v2
    dd 0xbfc60000    ; 031c8: s_wait_dscnt 0x0
    dd 0xd5010003, 0x000d0103    ; 031cc: v_cndmask_b32_e64 v3, v3, 0, s3
    dd 0x4a040503    ; 031d4: v_add_nc_u32_e32 v2, v3, v2
    dd 0xdacc0000, 0x0300022a    ; 031d8: ds_bpermute_b32 v3, v42, v2
    dd 0xbfc60000    ; 031e0: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00110103    ; 031e4: v_cndmask_b32_e64 v3, v3, 0, s4
    dd 0xbf870001    ; 031ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a160503    ; 031f0: v_add_nc_u32_e32 v11, v3, v2
    dd 0xbe9f2005    ; 031f4: s_and_saveexec_b32 s31, s5
    dd 0x84238224    ; 031f8: s_lshl_b32 s35, s36, 2
    dd 0xbf870009    ; 031fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e040223    ; 03200: v_mov_b32_e32 v2, s35
    dd 0xd8340000, 0x00000b02    ; 03204: ds_store_b32 v2, v11
    dd 0x8c7e1f7e    ; 0320c: s_or_b32 exec_lo, exec_lo, s31
    dd 0xbfc60000    ; 03210: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03214: s_barrier_signal -1
    dd 0xbea3007e    ; 03218: s_mov_b32 s35, exec_lo
    dd 0xbf94ffff    ; 0321c: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x06000023    ; 03220: ds_load_b128 v[6:9], v35
    dd 0xdbfc0010, 0x02000023    ; 03228: ds_load_b128 v[2:5], v35 offset:16
    dd 0xbfc60001    ; 03230: s_wait_dscnt 0x1
    dd 0x4a180d07    ; 03234: v_add_nc_u32_e32 v12, v7, v6
    dd 0xbf870091    ; 03238: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18110c    ; 0323c: v_add_nc_u32_e32 v12, v12, v8
    dd 0x4a18130c    ; 03240: v_add_nc_u32_e32 v12, v12, v9
    dd 0xbfc60000    ; 03244: s_wait_dscnt 0x0
    dd 0xbf870091    ; 03248: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18050c    ; 0324c: v_add_nc_u32_e32 v12, v12, v2
    dd 0x4a18070c    ; 03250: v_add_nc_u32_e32 v12, v12, v3
    dd 0xbf870091    ; 03254: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a18090c    ; 03258: v_add_nc_u32_e32 v12, v12, v4
    dd 0x4a0a0b0c    ; 0325c: v_add_nc_u32_e32 v5, v12, v5
    dd 0xbf870001    ; 03260: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e3e0505    ; 03264: v_readfirstlane_b32 s31, v5
    dd 0x7d9a4480    ; 03268: v_cmpx_ne_u32_e32 0, v34
    dd 0xbfa5f847    ; 0326c: s_cbranch_execz 63559
    dd 0xbf08bf06    ; 03270: s_cmp_gt_u32 s6, 63
    dd 0x986a80c1    ; 03274: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf078024    ; 03278: s_cmp_lg_u32 s36, 0
    dd 0x020a0e80    ; 0327c: v_cndmask_b32_e32 v5, 0, v7, vcc_lo
    dd 0x986a80c1    ; 03280: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 03284: s_cmp_gt_u32 s6, 0x5f
    dd 0x020c0c80    ; 0328c: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x986a80c1    ; 03290: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000007f    ; 03294: s_cmp_gt_u32 s6, 0x7f
    dd 0x020e1080    ; 0329c: v_cndmask_b32_e32 v7, 0, v8, vcc_lo
    dd 0x986a80c1    ; 032a0: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a0c0c0c    ; 032a4: v_add_nc_u32_e32 v6, s12, v6
    dd 0xbf08ff06, 0x0000009f    ; 032a8: s_cmp_gt_u32 s6, 0x9f
    dd 0xbf870141    ; 032b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0x4a0a0b06    ; 032b4: v_add_nc_u32_e32 v5, v6, v5
    dd 0x020c1280    ; 032b8: v_cndmask_b32_e32 v6, 0, v9, vcc_lo
    dd 0x986a80c1    ; 032bc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x000000bf    ; 032c0: s_cmp_gt_u32 s6, 0xbf
    dd 0xca600480, 0x02040f05    ; 032c8: v_dual_cndmask_b32 v2, 0, v2 :: v_dual_add_nc_u32 v5, v5, v7
    dd 0x986a80c1    ; 032d0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x000000df    ; 032d4: s_cmp_gt_u32 s6, 0xdf
    dd 0xbe860080    ; 032dc: s_mov_b32 s6, 0
    dd 0xbf870001    ; 032e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf250080, 0x6a030105, 0x05000603    ; 032e4: v_dual_cndmask_b32 v3, 0, v3, vcc_lo :: v_dual_add_nc_u32 v5, v5, v6
    dd 0x986a80c1    ; 032f0: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870481    ; 032f4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf250080, 0x6a040105, 0x02000204    ; 032f8: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_add_nc_u32 v2, v5, v2
    dd 0xbf870091    ; 03304: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040702    ; 03308: v_add_nc_u32_e32 v2, v2, v3
    dd 0x4a040902    ; 0330c: v_add_nc_u32_e32 v2, v2, v4
    dd 0xbf870091    ; 03310: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c041502    ; 03314: v_sub_nc_u32_e32 v2, v2, v10
    dd 0x4a041702    ; 03318: v_add_nc_u32_e32 v2, v2, v11
    dd 0x7e087522    ; 0331c: v_ctz_i32_b32_e32 v4, v34
    dd 0xbf870091    ; 03320: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4120c1, 0x00220104, 0x04542d03    ; 03324: v_dual_add_nc_u32 v3, -1, v34 :: v_dual_bitop2_b32 v4, v4, v45 bitop3:0x54
    dd 0x36444503    ; 03330: v_and_b32_e32 v34, v3, v34
    dd 0xbf870094    ; 03334: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360604ff, 0x000007ff    ; 03338: v_and_b32_e32 v3, 0x7ff, v2
    dd 0xcf411081, 0x00020082, 0x03000302    ; 03340: v_dual_add_nc_u32 v2, 1, v2 :: v_dual_lshlrev_b32 v3, 2, v3
    dd 0xbf8704b3    ; 0334c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x7c944480    ; 03350: v_cmp_eq_u32_e32 vcc_lo, 0, v34
    dd 0xd8341148, 0x00000403    ; 03354: ds_store_b32 v3, v4 offset:4424
    dd 0x8c06066a    ; 0335c: s_or_b32 s6, vcc_lo, s6
    dd 0x917e067e    ; 03360: s_and_not1_b32 exec_lo, exec_lo, s6
    dd 0xbfa6ffed    ; 03364: s_cbranch_execnz 65517
    dd 0xbfa0f808    ; 03368: s_branch 63496
    dd 0xbf068408    ; 0336c: s_cmp_eq_u32 s8, 4
    dd 0xbfa20086    ; 03370: s_cbranch_scc1 134
    dd 0xbfc60000    ; 03374: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03378: s_barrier_signal -1
    dd 0x7e0c0500    ; 0337c: v_readfirstlane_b32 s6, v0
    dd 0x85078506    ; 03380: s_lshr_b32 s7, s6, 5
    dd 0xbf94ffff    ; 03384: s_barrier_wait 0xffff
    dd 0xd8e01511, 0x02000001    ; 03388: ds_load_2addr_stride64_b32 v[2:3], v1 offset0:17 offset1:21
    dd 0xd8e01d19, 0x04000001    ; 03390: ds_load_2addr_stride64_b32 v[4:5], v1 offset0:25 offset1:29
    dd 0xd8e02521, 0x06000001    ; 03398: ds_load_2addr_stride64_b32 v[6:7], v1 offset0:33 offset1:37
    dd 0xd8e02d29, 0x08000001    ; 033a0: ds_load_2addr_stride64_b32 v[8:9], v1 offset0:41 offset1:45
    dd 0xd83c1511, 0x00232301    ; 033a8: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:17 offset1:21
    dd 0xd83c1d19, 0x00232301    ; 033b0: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:25 offset1:29
    dd 0xd83c2521, 0x00232301    ; 033b8: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:33 offset1:37
    dd 0xd83c2d29, 0x00232301    ; 033c0: ds_store_2addr_stride64_b32 v1, v35, v35 offset0:41 offset1:45
    dd 0xbfc60007    ; 033c8: s_wait_dscnt 0x7
    dd 0x4a040503    ; 033cc: v_add_nc_u32_e32 v2, v3, v2
    dd 0xbfc60006    ; 033d0: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 033d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x04160902    ; 033d8: v_add3_u32 v2, v2, v4, v5
    dd 0xbfc60005    ; 033e0: s_wait_dscnt 0x5
    dd 0xd6550002, 0x041e0d02    ; 033e4: v_add3_u32 v2, v2, v6, v7
    dd 0xbfc60004    ; 033ec: s_wait_dscnt 0x4
    dd 0xbf8700c1    ; 033f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xd6550002, 0x04261102    ; 033f4: v_add3_u32 v2, v2, v8, v9
    dd 0xdacc0000, 0x03000226    ; 033fc: ds_bpermute_b32 v3, v38, v2
    dd 0xbfc60000    ; 03404: s_wait_dscnt 0x0
    dd 0xd5010003, 0x00010103    ; 03408: v_cndmask_b32_e64 v3, v3, 0, s0
    dd 0x4a060503    ; 03410: v_add_nc_u32_e32 v3, v3, v2
    dd 0xdacc0000, 0x04000327    ; 03414: ds_bpermute_b32 v4, v39, v3
    dd 0xbfc60000    ; 0341c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00050104    ; 03420: v_cndmask_b32_e64 v4, v4, 0, s1
    dd 0xbf8700c1    ; 03428: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a060704    ; 0342c: v_add_nc_u32_e32 v3, v4, v3
    dd 0xdacc0000, 0x04000328    ; 03430: ds_bpermute_b32 v4, v40, v3
    dd 0xbfc60000    ; 03438: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00090104    ; 0343c: v_cndmask_b32_e64 v4, v4, 0, s2
    dd 0x4a060704    ; 03444: v_add_nc_u32_e32 v3, v4, v3
    dd 0xdacc0000, 0x04000329    ; 03448: ds_bpermute_b32 v4, v41, v3
    dd 0xbfc60000    ; 03450: s_wait_dscnt 0x0
    dd 0xd5010004, 0x000d0104    ; 03454: v_cndmask_b32_e64 v4, v4, 0, s3
    dd 0xbf8700c1    ; 0345c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x4a060704    ; 03460: v_add_nc_u32_e32 v3, v4, v3
    dd 0xdacc0000, 0x0400032a    ; 03464: ds_bpermute_b32 v4, v42, v3
    dd 0xbfc60000    ; 0346c: s_wait_dscnt 0x0
    dd 0xd5010004, 0x00110104    ; 03470: v_cndmask_b32_e64 v4, v4, 0, s4
    dd 0x4a060704    ; 03478: v_add_nc_u32_e32 v3, v4, v3
    dd 0xbe932005    ; 0347c: s_and_saveexec_b32 s19, s5
    dd 0x841e8207    ; 03480: s_lshl_b32 s30, s7, 2
    dd 0xbf870009    ; 03484: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e08021e    ; 03488: v_mov_b32_e32 v4, s30
    dd 0xd8340000, 0x00000304    ; 0348c: ds_store_b32 v4, v3
    dd 0x8c7e137e    ; 03494: s_or_b32 exec_lo, exec_lo, s19
    dd 0xbfc60000    ; 03498: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0349c: s_barrier_signal -1
    dd 0xbf078007    ; 034a0: s_cmp_lg_u32 s7, 0
    dd 0x986a80c1    ; 034a4: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08bf06    ; 034a8: s_cmp_gt_u32 s6, 63
    dd 0xbf94ffff    ; 034ac: s_barrier_wait 0xffff
    dd 0xdbfc0000, 0x04000023    ; 034b0: ds_load_b128 v[4:7], v35
    dd 0xdbf80010, 0x08000023    ; 034b8: ds_load_b96 v[8:10], v35 offset:16
    dd 0xbfc60001    ; 034c0: s_wait_dscnt 0x1
    dd 0x02080880    ; 034c4: v_cndmask_b32_e32 v4, 0, v4, vcc_lo
    dd 0x986a80c1    ; 034c8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000005f    ; 034cc: s_cmp_gt_u32 s6, 0x5f
    dd 0x020a0a80    ; 034d4: v_cndmask_b32_e32 v5, 0, v5, vcc_lo
    dd 0x986a80c1    ; 034d8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf08ff06, 0x0000007f    ; 034dc: s_cmp_gt_u32 s6, 0x7f
    dd 0x020c0c80    ; 034e4: v_cndmask_b32_e32 v6, 0, v6, vcc_lo
    dd 0x986a80c1    ; 034e8: s_cselect_b32 vcc_lo, -1, 0
    dd 0xca600e80, 0x05040905    ; 034ec: v_dual_cndmask_b32 v5, 0, v7 :: v_dual_add_nc_u32 v4, v5, v4
    dd 0xbf08ff06, 0x0000009f    ; 034f4: s_cmp_gt_u32 s6, 0x9f
    dd 0x986a80c1    ; 034fc: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbfc60000    ; 03500: s_wait_dscnt 0x0
    dd 0xbf8700b1    ; 03504: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xcf409104, 0x00060080, 0x066a0804    ; 03508: v_dual_add_nc_u32 v4, v4, v6 :: v_dual_cndmask_b32 v6, 0, v8, vcc_lo
    dd 0xbf08ff06, 0x000000bf    ; 03514: s_cmp_gt_u32 s6, 0xbf
    dd 0x986a80c1    ; 0351c: s_cselect_b32 vcc_lo, -1, 0
    dd 0x4a080b04    ; 03520: v_add_nc_u32_e32 v4, v4, v5
    dd 0x020a1280    ; 03524: v_cndmask_b32_e32 v5, 0, v9, vcc_lo
    dd 0xbf08ff06, 0x000000df    ; 03528: s_cmp_gt_u32 s6, 0xdf
    dd 0x986a80c1    ; 03530: s_cselect_b32 vcc_lo, -1, 0
    dd 0xbf870092    ; 03534: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a080d04    ; 03538: v_add_nc_u32_e32 v4, v4, v6
    dd 0xcf250080, 0x6a0a0104, 0x04000506    ; 0353c: v_dual_cndmask_b32 v6, 0, v10, vcc_lo :: v_dual_add_nc_u32 v4, v4, v5
    dd 0xbf870091    ; 03548: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550003, 0x040e0d04    ; 0354c: v_add3_u32 v3, v4, v6, v3
    dd 0x4c040503    ; 03554: v_sub_nc_u32_e32 v2, v3, v2
    dd 0xd44b0006, 0x0202060f    ; 03558: v_cmp_le_u32_e64 s6, s15, v3
    dd 0xbf8704a2    ; 03560: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c98040f    ; 03564: v_cmp_gt_u32_e32 vcc_lo, s15, v2
    dd 0x8b076a06    ; 03568: s_and_b32 s7, s6, vcc_lo
    dd 0xbe862007    ; 0356c: s_and_saveexec_b32 s6, s7
    dd 0xbfa5f76d    ; 03570: s_cbranch_execz 63341
    dd 0xd6560003, 0x0044252b    ; 03574: v_lshl_or_b32 v3, v43, s18, s17
    dd 0x4c04040f    ; 0357c: v_sub_nc_u32_e32 v2, s15, v2
    dd 0xd8380e0c, 0x00020323    ; 03580: ds_store_2addr_b32 v35, v3, v2 offset0:12 offset1:14
    dd 0xbfa0f767    ; 03588: s_branch 63335
    dd 0xbe80007e    ; 0358c: s_mov_b32 s0, exec_lo
    dd 0x7d98003d    ; 03590: v_cmpx_gt_u32_e32 s61, v0
    dd 0xbfa50a0e    ; 03594: s_cbranch_execz 2574
    dd 0xbf108018    ; 03598: s_cmp_eq_u64 s[24:25], 0
    dd 0xcf208080, 0x00000150, 0x01000051    ; 0359c: v_dual_mov_b32 v81, 0 :: v_dual_mov_b32 v1, v80
    dd 0x980080c1    ; 035a8: s_cselect_b32 s0, -1, 0
    dd 0xbf0c813e    ; 035ac: s_bitcmp0_b32 s62, 1
    dd 0xbe830080    ; 035b0: s_mov_b32 s3, 0
    dd 0x980180c1    ; 035b4: s_cselect_b32 s1, -1, 0
    dd 0xbf0c833e    ; 035b8: s_bitcmp0_b32 s62, 3
    dd 0x5004a01a    ; 035bc: v_add_nc_u64_e32 v[2:3], s[26:27], v[80:81]
    dd 0x98028384    ; 035c0: s_cselect_b32 s2, 4, 3
    dd 0xbf0d823e    ; 035c4: s_bitcmp1_b32 s62, 2
    dd 0x5008a018    ; 035c8: v_add_nc_u64_e32 v[4:5], s[24:25], v[80:81]
    dd 0x98028102    ; 035cc: s_cselect_b32 s2, s2, 1
    dd 0xbf870499    ; 035d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x840402c1    ; 035d4: s_lshl_b32 s4, -1, s2
    dd 0xbe841e04    ; 035d8: s_not_b32 s4, s4
    dd 0xbfa0001d    ; 035dc: s_branch 29
    dd 0xbf870241    ; 035e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf552002, 0x00060004, 0x06400650    ; 035e4: v_dual_lshrrev_b32 v80, s2, v6 :: v_dual_bitop2_b32 v6, s4, v6 bitop3:0x40
    dd 0x4a0000ff, 0x00000100    ; 035f0: v_add_nc_u32_e32 v0, 0x100, v0
    dd 0x500808ff, 0x00000400    ; 035f8: v_add_nc_u64_e32 v[4:5], 0x400, v[4:5]
    dd 0x4a0202ff, 0x00000400    ; 03600: v_add_nc_u32_e32 v1, 0x400, v1
    dd 0xd6520008, 0x00710550    ; 03608: v_lshl_add_u64 v[8:9], v[80:81], 2, s[28:29]
    dd 0xbf870004    ; 03610: s_delay_alu instid0(VALU_DEP_4)
    dd 0x7c96003d    ; 03614: v_cmp_le_u32_e32 vcc_lo, s61, v0
    dd 0xee05007c, 0x00000007, 0x00000008    ; 03618: global_load_b32 v7, v[8:9], off
    dd 0x8c03036a    ; 03624: s_or_b32 s3, vcc_lo, s3
    dd 0xbfc00000    ; 03628: s_wait_loadcnt 0x0
    dd 0xd6460006, 0x04180507    ; 0362c: v_lshl_add_u32 v6, v7, s2, v6
    dd 0xee06807c, 0x03000000, 0x00000002    ; 03634: global_store_b32 v[2:3], v6, off
    dd 0xbfc50000    ; 03640: s_wait_xcnt 0x0
    dd 0x500404ff, 0x00000400    ; 03644: v_add_nc_u64_e32 v[2:3], 0x400, v[2:3]
    dd 0x917e037e    ; 0364c: s_and_not1_b32 exec_lo, exec_lo, s3
    dd 0xbfa509df    ; 03650: s_cbranch_execz 2527
    dd 0xd8d81148, 0x06000001    ; 03654: ds_load_b32 v6, v1 offset:4424
    dd 0x8b6a017e    ; 0365c: s_and_b32 vcc_lo, exec_lo, s1
    dd 0xbfc60000    ; 03660: s_wait_dscnt 0x0
    dd 0x260c0c21    ; 03664: v_min_u32_e32 v6, s33, v6
    dd 0xbfa4000c    ; 03668: s_cbranch_vccnz 12
    dd 0xbf870091    ; 0366c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552081, 0x00060087, 0x06400607    ; 03670: v_dual_lshrrev_b32 v7, 1, v6 :: v_dual_bitop2_b32 v6, 7, v6 bitop3:0x40
    dd 0x360e0eff, 0x7ffffffc    ; 0367c: v_and_b32_e32 v7, 0x7ffffffc, v7
    dd 0xee050016, 0x00000007, 0x00000007    ; 03684: global_load_b32 v7, v7, s[22:23]
    dd 0xbfc00000    ; 03690: s_wait_loadcnt 0x0
    dd 0xd6560006, 0x04190707    ; 03694: v_lshl_or_b32 v6, v7, 3, v6
    dd 0x8b6a007e    ; 0369c: s_and_b32 vcc_lo, exec_lo, s0
    dd 0xbfa4ffcf    ; 036a0: s_cbranch_vccnz 65487
    dd 0xee06807c, 0x03000000, 0x00000004    ; 036a4: global_store_b32 v[4:5], v6, off
    dd 0xbfa0ffcb    ; 036b0: s_branch 65483
    dd 0xbf850003    ; 036b4: s_clause 0x3
    dd 0xee05407c, 0x00080018, 0x00000002    ; 036b8: global_load_b64 v[24:25], v[2:3], off scope:SCOPE_DEV
    dd 0xee05407c, 0x00080004, 0x00080002    ; 036c4: global_load_b64 v[4:5], v[2:3], off offset:2048 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080052, 0x00100002    ; 036d0: global_load_b64 v[82:83], v[2:3], off offset:4096 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080006, 0x00180002    ; 036dc: global_load_b64 v[6:7], v[2:3], off offset:6144 scope:SCOPE_DEV
    dd 0xcf20813d, 0x0000013d, 0x3e00003c    ; 036e8: v_dual_mov_b32 v60, v61 :: v_dual_mov_b32 v62, v61
    dd 0xca10013d, 0x3f40013d    ; 036f4: v_dual_mov_b32 v63, v61 :: v_dual_mov_b32 v64, v61
    dd 0xca10013d, 0x4142013d    ; 036fc: v_dual_mov_b32 v65, v61 :: v_dual_mov_b32 v66, v61
    dd 0xca10013d, 0x4344013d    ; 03704: v_dual_mov_b32 v67, v61 :: v_dual_mov_b32 v68, v61
    dd 0xca10013d, 0x4546013d    ; 0370c: v_dual_mov_b32 v69, v61 :: v_dual_mov_b32 v70, v61
    dd 0xca10013d, 0x4748013d    ; 03714: v_dual_mov_b32 v71, v61 :: v_dual_mov_b32 v72, v61
    dd 0xca10013d, 0x494a013d    ; 0371c: v_dual_mov_b32 v73, v61 :: v_dual_mov_b32 v74, v61
    dd 0xca10013d, 0x4b4c013d    ; 03724: v_dual_mov_b32 v75, v61 :: v_dual_mov_b32 v76, v61
    dd 0xca10013d, 0x4d4e013d    ; 0372c: v_dual_mov_b32 v77, v61 :: v_dual_mov_b32 v78, v61
    dd 0xca10013d, 0x4f08013d    ; 03734: v_dual_mov_b32 v79, v61 :: v_dual_mov_b32 v8, v61
    dd 0xca10013d, 0x090a013d    ; 0373c: v_dual_mov_b32 v9, v61 :: v_dual_mov_b32 v10, v61
    dd 0xca10013d, 0x0b0c013d    ; 03744: v_dual_mov_b32 v11, v61 :: v_dual_mov_b32 v12, v61
    dd 0xca10013d, 0x0d0e013d    ; 0374c: v_dual_mov_b32 v13, v61 :: v_dual_mov_b32 v14, v61
    dd 0xca10013d, 0x0f10013d    ; 03754: v_dual_mov_b32 v15, v61 :: v_dual_mov_b32 v16, v61
    dd 0xca10013d, 0x1112013d    ; 0375c: v_dual_mov_b32 v17, v61 :: v_dual_mov_b32 v18, v61
    dd 0xca10013d, 0x1314013d    ; 03764: v_dual_mov_b32 v19, v61 :: v_dual_mov_b32 v20, v61
    dd 0xca10013d, 0x1516013d    ; 0376c: v_dual_mov_b32 v21, v61 :: v_dual_mov_b32 v22, v61
    dd 0xca10013d, 0x1a1a013d    ; 03774: v_dual_mov_b32 v26, v61 :: v_dual_mov_b32 v27, v61
    dd 0xbfc00003    ; 0377c: s_wait_loadcnt 0x3
    dd 0xca10013d, 0x17380118    ; 03780: v_dual_mov_b32 v23, v61 :: v_dual_mov_b32 v56, v24
    dd 0xbfc00002    ; 03788: s_wait_loadcnt 0x2
    dd 0xca100104, 0x39040119    ; 0378c: v_dual_mov_b32 v57, v4 :: v_dual_mov_b32 v4, v25
    dd 0xbfc00000    ; 03794: s_wait_loadcnt 0x0
    dd 0xca100152, 0x3a3a0106    ; 03798: v_dual_mov_b32 v58, v82 :: v_dual_mov_b32 v59, v6
    dd 0x7e403b3c    ; 037a0: v_mov_b64_e32 v[32:33], v[60:61]
    dd 0xbf870003    ; 037a4: s_delay_alu instid0(VALU_DEP_3)
    dd 0x7e383b38    ; 037a8: v_mov_b64_e32 v[28:29], v[56:57]
    dd 0x7e443b3e    ; 037ac: v_mov_b64_e32 v[34:35], v[62:63]
    dd 0x7e483b40    ; 037b0: v_mov_b64_e32 v[36:37], v[64:65]
    dd 0x7e3c3b3a    ; 037b4: v_mov_b64_e32 v[30:31], v[58:59]
    dd 0x7e4c3b42    ; 037b8: v_mov_b64_e32 v[38:39], v[66:67]
    dd 0x7e503b44    ; 037bc: v_mov_b64_e32 v[40:41], v[68:69]
    dd 0x7e543b46    ; 037c0: v_mov_b64_e32 v[42:43], v[70:71]
    dd 0x7e583b48    ; 037c4: v_mov_b64_e32 v[44:45], v[72:73]
    dd 0x7e5c3b4a    ; 037c8: v_mov_b64_e32 v[46:47], v[74:75]
    dd 0x7e603b4c    ; 037cc: v_mov_b64_e32 v[48:49], v[76:77]
    dd 0x7e643b4e    ; 037d0: v_mov_b64_e32 v[50:51], v[78:79]
    dd 0xca10013d, 0x1818013d    ; 037d4: v_dual_mov_b32 v24, v61 :: v_dual_mov_b32 v25, v61
    dd 0x7e0c0353    ; 037dc: v_mov_b32_e32 v6, v83
    dd 0x7e683b50    ; 037e0: v_mov_b64_e32 v[52:53], v[80:81]
    dd 0x7e6c3b52    ; 037e4: v_mov_b64_e32 v[54:55], v[82:83]
    dd 0x7e703b54    ; 037e8: v_mov_b64_e32 v[56:57], v[84:85]
    dd 0x7e743b56    ; 037ec: v_mov_b64_e32 v[58:59], v[86:87]
    dd 0xbf08ff01, 0x000004ff    ; 037f0: s_cmp_gt_u32 s1, 0x4ff
    dd 0x982880c1    ; 037f8: s_cselect_b32 s40, -1, 0
    dd 0xbf0aff01, 0x00000500    ; 037fc: s_cmp_lt_u32 s1, 0x500
    dd 0xbfa2f2c8    ; 03804: s_cbranch_scc1 62152
    dd 0xbf850003    ; 03808: s_clause 0x3
    dd 0xee05407c, 0x00080022, 0x00200002    ; 0380c: global_load_b64 v[34:35], v[2:3], off offset:8192 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080008, 0x00280002    ; 03818: global_load_b64 v[8:9], v[2:3], off offset:10240 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080034, 0x00300002    ; 03824: global_load_b64 v[52:53], v[2:3], off offset:12288 scope:SCOPE_DEV
    dd 0xee05407c, 0x0008000a, 0x00380002    ; 03830: global_load_b64 v[10:11], v[2:3], off offset:14336 scope:SCOPE_DEV
    dd 0xbfc00002    ; 0383c: s_wait_loadcnt 0x2
    dd 0xca100122, 0x20200108    ; 03840: v_dual_mov_b32 v32, v34 :: v_dual_mov_b32 v33, v8
    dd 0xbfc00001    ; 03848: s_wait_loadcnt 0x1
    dd 0xcf208123, 0x00000134, 0x22000008    ; 0384c: v_dual_mov_b32 v8, v35 :: v_dual_mov_b32 v34, v52
    dd 0xbfc00000    ; 03858: s_wait_loadcnt 0x0
    dd 0xca10010a, 0x230a0135    ; 0385c: v_dual_mov_b32 v35, v10 :: v_dual_mov_b32 v10, v53
    dd 0xbf08ff01, 0x000008ff    ; 03864: s_cmp_gt_u32 s1, 0x8ff
    dd 0x982780c1    ; 0386c: s_cselect_b32 s39, -1, 0
    dd 0xbf0aff01, 0x00000900    ; 03870: s_cmp_lt_u32 s1, 0x900
    dd 0xbfa2f2b1    ; 03878: s_cbranch_scc1 62129
    dd 0xbf850003    ; 0387c: s_clause 0x3
    dd 0xee05407c, 0x00080026, 0x00400002    ; 03880: global_load_b64 v[38:39], v[2:3], off offset:16384 scope:SCOPE_DEV
    dd 0xee05407c, 0x0008000c, 0x00480002    ; 0388c: global_load_b64 v[12:13], v[2:3], off offset:18432 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080034, 0x00500002    ; 03898: global_load_b64 v[52:53], v[2:3], off offset:20480 scope:SCOPE_DEV
    dd 0xee05407c, 0x0008000e, 0x00580002    ; 038a4: global_load_b64 v[14:15], v[2:3], off offset:22528 scope:SCOPE_DEV
    dd 0xbfc00002    ; 038b0: s_wait_loadcnt 0x2
    dd 0xca100126, 0x2424010c    ; 038b4: v_dual_mov_b32 v36, v38 :: v_dual_mov_b32 v37, v12
    dd 0xbfc00001    ; 038bc: s_wait_loadcnt 0x1
    dd 0xcf208127, 0x00000134, 0x2600000c    ; 038c0: v_dual_mov_b32 v12, v39 :: v_dual_mov_b32 v38, v52
    dd 0xbfc00000    ; 038cc: s_wait_loadcnt 0x0
    dd 0xca10010e, 0x270e0135    ; 038d0: v_dual_mov_b32 v39, v14 :: v_dual_mov_b32 v14, v53
    dd 0xbf08ff01, 0x00000cff    ; 038d8: s_cmp_gt_u32 s1, 0xcff
    dd 0x982680c1    ; 038e0: s_cselect_b32 s38, -1, 0
    dd 0xbf0aff01, 0x00000d00    ; 038e4: s_cmp_lt_u32 s1, 0xd00
    dd 0xbfa2f29a    ; 038ec: s_cbranch_scc1 62106
    dd 0xbf850003    ; 038f0: s_clause 0x3
    dd 0xee05407c, 0x0008002a, 0x00600002    ; 038f4: global_load_b64 v[42:43], v[2:3], off offset:24576 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080010, 0x00680002    ; 03900: global_load_b64 v[16:17], v[2:3], off offset:26624 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080034, 0x00700002    ; 0390c: global_load_b64 v[52:53], v[2:3], off offset:28672 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080012, 0x00780002    ; 03918: global_load_b64 v[18:19], v[2:3], off offset:30720 scope:SCOPE_DEV
    dd 0xbfc00002    ; 03924: s_wait_loadcnt 0x2
    dd 0xca10012a, 0x28280110    ; 03928: v_dual_mov_b32 v40, v42 :: v_dual_mov_b32 v41, v16
    dd 0xbfc00001    ; 03930: s_wait_loadcnt 0x1
    dd 0xcf20812b, 0x00000134, 0x2a000010    ; 03934: v_dual_mov_b32 v16, v43 :: v_dual_mov_b32 v42, v52
    dd 0xbfc00000    ; 03940: s_wait_loadcnt 0x0
    dd 0xca100112, 0x2b120135    ; 03944: v_dual_mov_b32 v43, v18 :: v_dual_mov_b32 v18, v53
    dd 0xbf08ff01, 0x000010ff    ; 0394c: s_cmp_gt_u32 s1, 0x10ff
    dd 0x982580c1    ; 03954: s_cselect_b32 s37, -1, 0
    dd 0xbf0aff01, 0x00001100    ; 03958: s_cmp_lt_u32 s1, 0x1100
    dd 0xbfa2f283    ; 03960: s_cbranch_scc1 62083
    dd 0xbf850003    ; 03964: s_clause 0x3
    dd 0xee05407c, 0x0008002e, 0x00800002    ; 03968: global_load_b64 v[46:47], v[2:3], off offset:32768 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080014, 0x00880002    ; 03974: global_load_b64 v[20:21], v[2:3], off offset:34816 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080034, 0x00900002    ; 03980: global_load_b64 v[52:53], v[2:3], off offset:36864 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080016, 0x00980002    ; 0398c: global_load_b64 v[22:23], v[2:3], off offset:38912 scope:SCOPE_DEV
    dd 0xbfc00002    ; 03998: s_wait_loadcnt 0x2
    dd 0xca10012e, 0x2c2c0114    ; 0399c: v_dual_mov_b32 v44, v46 :: v_dual_mov_b32 v45, v20
    dd 0xbfc00001    ; 039a4: s_wait_loadcnt 0x1
    dd 0xcf20812f, 0x00000134, 0x2e000014    ; 039a8: v_dual_mov_b32 v20, v47 :: v_dual_mov_b32 v46, v52
    dd 0xbfc00000    ; 039b4: s_wait_loadcnt 0x0
    dd 0xca100116, 0x2f160135    ; 039b8: v_dual_mov_b32 v47, v22 :: v_dual_mov_b32 v22, v53
    dd 0xbf08ff01, 0x000014ff    ; 039c0: s_cmp_gt_u32 s1, 0x14ff
    dd 0x982380c1    ; 039c8: s_cselect_b32 s35, -1, 0
    dd 0xbf0aff01, 0x00001500    ; 039cc: s_cmp_lt_u32 s1, 0x1500
    dd 0xbfa2f26c    ; 039d4: s_cbranch_scc1 62060
    dd 0xbf850003    ; 039d8: s_clause 0x3
    dd 0xee05407c, 0x00080032, 0x00a00002    ; 039dc: global_load_b64 v[50:51], v[2:3], off offset:40960 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080018, 0x00a80002    ; 039e8: global_load_b64 v[24:25], v[2:3], off offset:43008 scope:SCOPE_DEV
    dd 0xee05407c, 0x00080034, 0x00b00002    ; 039f4: global_load_b64 v[52:53], v[2:3], off offset:45056 scope:SCOPE_DEV
    dd 0xee05407c, 0x0008001a, 0x00b80002    ; 03a00: global_load_b64 v[26:27], v[2:3], off offset:47104 scope:SCOPE_DEV
    dd 0xbfc00002    ; 03a0c: s_wait_loadcnt 0x2
    dd 0xca100132, 0x30300118    ; 03a10: v_dual_mov_b32 v48, v50 :: v_dual_mov_b32 v49, v24
    dd 0xbfc00001    ; 03a18: s_wait_loadcnt 0x1
    dd 0xcf208133, 0x00000134, 0x32000018    ; 03a1c: v_dual_mov_b32 v24, v51 :: v_dual_mov_b32 v50, v52
    dd 0xbfc00000    ; 03a28: s_wait_loadcnt 0x0
    dd 0xca10011a, 0x331a0135    ; 03a2c: v_dual_mov_b32 v51, v26 :: v_dual_mov_b32 v26, v53
    dd 0x840104c1    ; 03a34: s_lshl_b32 s1, -1, s4
    dd 0x8b6a297e    ; 03a38: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbe861e01    ; 03a3c: s_not_b32 s6, s1
    dd 0xbfa4f255    ; 03a40: s_cbranch_vccnz 62037
    dd 0xbe8100ff, 0x00000100    ; 03a44: s_mov_b32 s1, 0x100
    dd 0xbf8704d9    ; 03a4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf552004, 0x00000001, 0x01540034    ; 03a50: v_dual_lshrrev_b32 v52, s4, v0 :: v_dual_bitop2_b32 v1, s1, v0 bitop3:0x54
    dd 0x380400ff, 0x00000200    ; 03a5c: v_or_b32_e32 v2, 0x200, v0
    dd 0xd6340136, 0x1bfc0d00, 0x00000100    ; 03a64: v_bitop3_b32 v54, v0, s6, 0x100 bitop3:0xc8
    dd 0xd6340137, 0x1bfc0d00, 0x00000200    ; 03a70: v_bitop3_b32 v55, v0, s6, 0x200 bitop3:0xc8
    dd 0xbe8100ff, 0x00000300    ; 03a7c: s_mov_b32 s1, 0x300
    dd 0xcf552004, 0x00010001, 0x03540001    ; 03a84: v_dual_lshrrev_b32 v1, s4, v1 :: v_dual_bitop2_b32 v3, s1, v0 bitop3:0x54
    dd 0x32040404    ; 03a90: v_lshrrev_b32_e32 v2, s4, v2
    dd 0xd6340138, 0x1bfc0d00, 0x00000300    ; 03a94: v_bitop3_b32 v56, v0, s6, 0x300 bitop3:0xc8
    dd 0xbf870193    ; 03aa0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf451082, 0x00340082, 0x01000134    ; 03aa4: v_dual_lshlrev_b32 v52, 2, v52 :: v_dual_lshlrev_b32 v1, 2, v1
    dd 0xcf551004, 0x00030082, 0x02000203    ; 03ab0: v_dual_lshrrev_b32 v3, s4, v3 :: v_dual_lshlrev_b32 v2, 2, v2
    dd 0xbf870001    ; 03abc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf452082, 0x00030006, 0x35400003    ; 03ac0: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_bitop2_b32 v53, s6, v0 bitop3:0x40
    dd 0xd8d80044, 0x34000034    ; 03acc: ds_load_b32 v52, v52 offset:68
    dd 0xd8d80044, 0x01000001    ; 03ad4: ds_load_b32 v1, v1 offset:68
    dd 0xd8d80044, 0x02000002    ; 03adc: ds_load_b32 v2, v2 offset:68
    dd 0xd8d80044, 0x03000003    ; 03ae4: ds_load_b32 v3, v3 offset:68
    dd 0xbfc60003    ; 03aec: s_wait_dscnt 0x3
    dd 0x7c926935    ; 03af0: v_cmp_lt_u32_e32 vcc_lo, v53, v52
    dd 0xbfc60002    ; 03af4: s_wait_dscnt 0x2
    dd 0xd4490001, 0x02020336    ; 03af8: v_cmp_lt_u32_e64 s1, v54, v1
    dd 0xbfc60001    ; 03b00: s_wait_dscnt 0x1
    dd 0xd4490002, 0x02020537    ; 03b04: v_cmp_lt_u32_e64 s2, v55, v2
    dd 0xbfc60000    ; 03b0c: s_wait_dscnt 0x0
    dd 0xd4490003, 0x02020738    ; 03b10: v_cmp_lt_u32_e64 s3, v56, v3
    dd 0xcf249080, 0x6a040080, 0x05010504    ; 03b18: v_dual_cndmask_b32 v4, 0, v4, vcc_lo :: v_dual_cndmask_b32 v5, 0, v5, s1
    dd 0xbf870193    ; 03b24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf249080, 0x6a1c0080, 0x0602061c    ; 03b28: v_dual_cndmask_b32 v28, 0, v28, vcc_lo :: v_dual_cndmask_b32 v6, 0, v6, s2
    dd 0xcf249080, 0x03070080, 0x1d011d07    ; 03b34: v_dual_cndmask_b32 v7, 0, v7, s3 :: v_dual_cndmask_b32 v29, 0, v29, s1
    dd 0xcf249080, 0x021e0080, 0x1f031f1e    ; 03b40: v_dual_cndmask_b32 v30, 0, v30, s2 :: v_dual_cndmask_b32 v31, 0, v31, s3
    dd 0x8b017e28    ; 03b4c: s_and_b32 s1, s40, exec_lo
    dd 0xbfa1f213    ; 03b50: s_cbranch_scc0 61971
    dd 0x380400ff, 0x00000700    ; 03b54: v_or_b32_e32 v2, 0x700, v0
    dd 0x380200ff, 0x00000600    ; 03b5c: v_or_b32_e32 v1, 0x600, v0
    dd 0xd6340135, 0x1bfc0d00, 0x00000400    ; 03b64: v_bitop3_b32 v53, v0, s6, 0x400 bitop3:0xc8
    dd 0xd6340136, 0x1bfc0d00, 0x00000500    ; 03b70: v_bitop3_b32 v54, v0, s6, 0x500 bitop3:0xc8
    dd 0xd6340137, 0x1bfc0d00, 0x00000600    ; 03b7c: v_bitop3_b32 v55, v0, s6, 0x600 bitop3:0xc8
    dd 0xbf8701b4    ; 03b88: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf555004, 0x00020004, 0x01000102    ; 03b8c: v_dual_lshrrev_b32 v2, s4, v2 :: v_dual_lshrrev_b32 v1, s4, v1
    dd 0x380600ff, 0x00000400    ; 03b98: v_or_b32_e32 v3, 0x400, v0
    dd 0xd6340138, 0x1bfc0d00, 0x00000700    ; 03ba0: v_bitop3_b32 v56, v0, s6, 0x700 bitop3:0xc8
    dd 0xcf451082, 0x00020082, 0x01000102    ; 03bac: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v1, 2, v1
    dd 0x386800ff, 0x00000500    ; 03bb8: v_or_b32_e32 v52, 0x500, v0
    dd 0xbf870091    ; 03bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555004, 0x00030004, 0x34003403    ; 03bc4: v_dual_lshrrev_b32 v3, s4, v3 :: v_dual_lshrrev_b32 v52, s4, v52
    dd 0xcf451082, 0x00030082, 0x34003403    ; 03bd0: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_lshlrev_b32 v52, 2, v52
    dd 0xd8d80044, 0x01000001    ; 03bdc: ds_load_b32 v1, v1 offset:68
    dd 0xd8d80044, 0x02000002    ; 03be4: ds_load_b32 v2, v2 offset:68
    dd 0xd8d80044, 0x03000003    ; 03bec: ds_load_b32 v3, v3 offset:68
    dd 0xd8d80044, 0x34000034    ; 03bf4: ds_load_b32 v52, v52 offset:68
    dd 0xbfc60003    ; 03bfc: s_wait_dscnt 0x3
    dd 0xd4490002, 0x02020337    ; 03c00: v_cmp_lt_u32_e64 s2, v55, v1
    dd 0xbfc60002    ; 03c08: s_wait_dscnt 0x2
    dd 0xd4490003, 0x02020538    ; 03c0c: v_cmp_lt_u32_e64 s3, v56, v2
    dd 0xbfc60001    ; 03c14: s_wait_dscnt 0x1
    dd 0x7c920735    ; 03c18: v_cmp_lt_u32_e32 vcc_lo, v53, v3
    dd 0xbfc60000    ; 03c1c: s_wait_dscnt 0x0
    dd 0xd4490001, 0x02026936    ; 03c20: v_cmp_lt_u32_e64 s1, v54, v52
    dd 0xcf249080, 0x020a0080, 0x0b030b0a    ; 03c28: v_dual_cndmask_b32 v10, 0, v10, s2 :: v_dual_cndmask_b32 v11, 0, v11, s3
    dd 0xbf870002    ; 03c34: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249080, 0x6a080080, 0x09010908    ; 03c38: v_dual_cndmask_b32 v8, 0, v8, vcc_lo :: v_dual_cndmask_b32 v9, 0, v9, s1
    dd 0xcf249080, 0x6a200080, 0x21012120    ; 03c44: v_dual_cndmask_b32 v32, 0, v32, vcc_lo :: v_dual_cndmask_b32 v33, 0, v33, s1
    dd 0xcf249080, 0x02220080, 0x23032322    ; 03c50: v_dual_cndmask_b32 v34, 0, v34, s2 :: v_dual_cndmask_b32 v35, 0, v35, s3
    dd 0x8b017e27    ; 03c5c: s_and_b32 s1, s39, exec_lo
    dd 0xbfa1f1d1    ; 03c60: s_cbranch_scc0 61905
    dd 0x380400ff, 0x00000b00    ; 03c64: v_or_b32_e32 v2, 0xb00, v0
    dd 0x380200ff, 0x00000a00    ; 03c6c: v_or_b32_e32 v1, 0xa00, v0
    dd 0xd6340135, 0x1bfc0d00, 0x00000800    ; 03c74: v_bitop3_b32 v53, v0, s6, 0x800 bitop3:0xc8
    dd 0xd6340136, 0x1bfc0d00, 0x00000900    ; 03c80: v_bitop3_b32 v54, v0, s6, 0x900 bitop3:0xc8
    dd 0xd6340137, 0x1bfc0d00, 0x00000a00    ; 03c8c: v_bitop3_b32 v55, v0, s6, 0xa00 bitop3:0xc8
    dd 0xbf8701b4    ; 03c98: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf555004, 0x00020004, 0x01000102    ; 03c9c: v_dual_lshrrev_b32 v2, s4, v2 :: v_dual_lshrrev_b32 v1, s4, v1
    dd 0x380600ff, 0x00000800    ; 03ca8: v_or_b32_e32 v3, 0x800, v0
    dd 0xd6340138, 0x1bfc0d00, 0x00000b00    ; 03cb0: v_bitop3_b32 v56, v0, s6, 0xb00 bitop3:0xc8
    dd 0xcf451082, 0x00020082, 0x01000102    ; 03cbc: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v1, 2, v1
    dd 0x386800ff, 0x00000900    ; 03cc8: v_or_b32_e32 v52, 0x900, v0
    dd 0xbf870091    ; 03cd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555004, 0x00030004, 0x34003403    ; 03cd4: v_dual_lshrrev_b32 v3, s4, v3 :: v_dual_lshrrev_b32 v52, s4, v52
    dd 0xcf451082, 0x00030082, 0x34003403    ; 03ce0: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_lshlrev_b32 v52, 2, v52
    dd 0xd8d80044, 0x01000001    ; 03cec: ds_load_b32 v1, v1 offset:68
    dd 0xd8d80044, 0x02000002    ; 03cf4: ds_load_b32 v2, v2 offset:68
    dd 0xd8d80044, 0x03000003    ; 03cfc: ds_load_b32 v3, v3 offset:68
    dd 0xd8d80044, 0x34000034    ; 03d04: ds_load_b32 v52, v52 offset:68
    dd 0xbfc60003    ; 03d0c: s_wait_dscnt 0x3
    dd 0xd4490002, 0x02020337    ; 03d10: v_cmp_lt_u32_e64 s2, v55, v1
    dd 0xbfc60002    ; 03d18: s_wait_dscnt 0x2
    dd 0xd4490003, 0x02020538    ; 03d1c: v_cmp_lt_u32_e64 s3, v56, v2
    dd 0xbfc60001    ; 03d24: s_wait_dscnt 0x1
    dd 0x7c920735    ; 03d28: v_cmp_lt_u32_e32 vcc_lo, v53, v3
    dd 0xbfc60000    ; 03d2c: s_wait_dscnt 0x0
    dd 0xd4490001, 0x02026936    ; 03d30: v_cmp_lt_u32_e64 s1, v54, v52
    dd 0xcf249080, 0x020e0080, 0x0f030f0e    ; 03d38: v_dual_cndmask_b32 v14, 0, v14, s2 :: v_dual_cndmask_b32 v15, 0, v15, s3
    dd 0xbf870002    ; 03d44: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249080, 0x6a0c0080, 0x0d010d0c    ; 03d48: v_dual_cndmask_b32 v12, 0, v12, vcc_lo :: v_dual_cndmask_b32 v13, 0, v13, s1
    dd 0xcf249080, 0x6a240080, 0x25012524    ; 03d54: v_dual_cndmask_b32 v36, 0, v36, vcc_lo :: v_dual_cndmask_b32 v37, 0, v37, s1
    dd 0xcf249080, 0x02260080, 0x27032726    ; 03d60: v_dual_cndmask_b32 v38, 0, v38, s2 :: v_dual_cndmask_b32 v39, 0, v39, s3
    dd 0x8b017e26    ; 03d6c: s_and_b32 s1, s38, exec_lo
    dd 0xbfa1f18f    ; 03d70: s_cbranch_scc0 61839
    dd 0x380400ff, 0x00000f00    ; 03d74: v_or_b32_e32 v2, 0xf00, v0
    dd 0x380200ff, 0x00000e00    ; 03d7c: v_or_b32_e32 v1, 0xe00, v0
    dd 0xd6340135, 0x1bfc0d00, 0x00000c00    ; 03d84: v_bitop3_b32 v53, v0, s6, 0xc00 bitop3:0xc8
    dd 0xd6340136, 0x1bfc0d00, 0x00000d00    ; 03d90: v_bitop3_b32 v54, v0, s6, 0xd00 bitop3:0xc8
    dd 0xd6340137, 0x1bfc0d00, 0x00000e00    ; 03d9c: v_bitop3_b32 v55, v0, s6, 0xe00 bitop3:0xc8
    dd 0xbf8701b4    ; 03da8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf555004, 0x00020004, 0x01000102    ; 03dac: v_dual_lshrrev_b32 v2, s4, v2 :: v_dual_lshrrev_b32 v1, s4, v1
    dd 0x380600ff, 0x00000c00    ; 03db8: v_or_b32_e32 v3, 0xc00, v0
    dd 0xd6340138, 0x1bfc0d00, 0x00000f00    ; 03dc0: v_bitop3_b32 v56, v0, s6, 0xf00 bitop3:0xc8
    dd 0xcf451082, 0x00020082, 0x01000102    ; 03dcc: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v1, 2, v1
    dd 0x386800ff, 0x00000d00    ; 03dd8: v_or_b32_e32 v52, 0xd00, v0
    dd 0xbf870091    ; 03de0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555004, 0x00030004, 0x34003403    ; 03de4: v_dual_lshrrev_b32 v3, s4, v3 :: v_dual_lshrrev_b32 v52, s4, v52
    dd 0xcf451082, 0x00030082, 0x34003403    ; 03df0: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_lshlrev_b32 v52, 2, v52
    dd 0xd8d80044, 0x01000001    ; 03dfc: ds_load_b32 v1, v1 offset:68
    dd 0xd8d80044, 0x02000002    ; 03e04: ds_load_b32 v2, v2 offset:68
    dd 0xd8d80044, 0x03000003    ; 03e0c: ds_load_b32 v3, v3 offset:68
    dd 0xd8d80044, 0x34000034    ; 03e14: ds_load_b32 v52, v52 offset:68
    dd 0xbfc60003    ; 03e1c: s_wait_dscnt 0x3
    dd 0xd4490002, 0x02020337    ; 03e20: v_cmp_lt_u32_e64 s2, v55, v1
    dd 0xbfc60002    ; 03e28: s_wait_dscnt 0x2
    dd 0xd4490003, 0x02020538    ; 03e2c: v_cmp_lt_u32_e64 s3, v56, v2
    dd 0xbfc60001    ; 03e34: s_wait_dscnt 0x1
    dd 0x7c920735    ; 03e38: v_cmp_lt_u32_e32 vcc_lo, v53, v3
    dd 0xbfc60000    ; 03e3c: s_wait_dscnt 0x0
    dd 0xd4490001, 0x02026936    ; 03e40: v_cmp_lt_u32_e64 s1, v54, v52
    dd 0xcf249080, 0x02120080, 0x13031312    ; 03e48: v_dual_cndmask_b32 v18, 0, v18, s2 :: v_dual_cndmask_b32 v19, 0, v19, s3
    dd 0xbf870002    ; 03e54: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249080, 0x6a100080, 0x11011110    ; 03e58: v_dual_cndmask_b32 v16, 0, v16, vcc_lo :: v_dual_cndmask_b32 v17, 0, v17, s1
    dd 0xcf249080, 0x6a280080, 0x29012928    ; 03e64: v_dual_cndmask_b32 v40, 0, v40, vcc_lo :: v_dual_cndmask_b32 v41, 0, v41, s1
    dd 0xcf249080, 0x022a0080, 0x2b032b2a    ; 03e70: v_dual_cndmask_b32 v42, 0, v42, s2 :: v_dual_cndmask_b32 v43, 0, v43, s3
    dd 0x8b017e25    ; 03e7c: s_and_b32 s1, s37, exec_lo
    dd 0xbfa1f14d    ; 03e80: s_cbranch_scc0 61773
    dd 0x380400ff, 0x00001300    ; 03e84: v_or_b32_e32 v2, 0x1300, v0
    dd 0x380200ff, 0x00001200    ; 03e8c: v_or_b32_e32 v1, 0x1200, v0
    dd 0xd6340135, 0x1bfc0d00, 0x00001000    ; 03e94: v_bitop3_b32 v53, v0, s6, 0x1000 bitop3:0xc8
    dd 0xd6340136, 0x1bfc0d00, 0x00001100    ; 03ea0: v_bitop3_b32 v54, v0, s6, 0x1100 bitop3:0xc8
    dd 0xd6340137, 0x1bfc0d00, 0x00001200    ; 03eac: v_bitop3_b32 v55, v0, s6, 0x1200 bitop3:0xc8
    dd 0xbf8701b4    ; 03eb8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf555004, 0x00020004, 0x01000102    ; 03ebc: v_dual_lshrrev_b32 v2, s4, v2 :: v_dual_lshrrev_b32 v1, s4, v1
    dd 0x380600ff, 0x00001000    ; 03ec8: v_or_b32_e32 v3, 0x1000, v0
    dd 0xd6340138, 0x1bfc0d00, 0x00001300    ; 03ed0: v_bitop3_b32 v56, v0, s6, 0x1300 bitop3:0xc8
    dd 0xcf451082, 0x00020082, 0x01000102    ; 03edc: v_dual_lshlrev_b32 v2, 2, v2 :: v_dual_lshlrev_b32 v1, 2, v1
    dd 0x386800ff, 0x00001100    ; 03ee8: v_or_b32_e32 v52, 0x1100, v0
    dd 0xbf870091    ; 03ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555004, 0x00030004, 0x34003403    ; 03ef4: v_dual_lshrrev_b32 v3, s4, v3 :: v_dual_lshrrev_b32 v52, s4, v52
    dd 0xcf451082, 0x00030082, 0x34003403    ; 03f00: v_dual_lshlrev_b32 v3, 2, v3 :: v_dual_lshlrev_b32 v52, 2, v52
    dd 0xd8d80044, 0x01000001    ; 03f0c: ds_load_b32 v1, v1 offset:68
    dd 0xd8d80044, 0x02000002    ; 03f14: ds_load_b32 v2, v2 offset:68
    dd 0xd8d80044, 0x03000003    ; 03f1c: ds_load_b32 v3, v3 offset:68
    dd 0xd8d80044, 0x34000034    ; 03f24: ds_load_b32 v52, v52 offset:68
    dd 0xbfc60003    ; 03f2c: s_wait_dscnt 0x3
    dd 0xd4490002, 0x02020337    ; 03f30: v_cmp_lt_u32_e64 s2, v55, v1
    dd 0xbfc60002    ; 03f38: s_wait_dscnt 0x2
    dd 0xd4490003, 0x02020538    ; 03f3c: v_cmp_lt_u32_e64 s3, v56, v2
    dd 0xbfc60001    ; 03f44: s_wait_dscnt 0x1
    dd 0x7c920735    ; 03f48: v_cmp_lt_u32_e32 vcc_lo, v53, v3
    dd 0xbfc60000    ; 03f4c: s_wait_dscnt 0x0
    dd 0xd4490001, 0x02026936    ; 03f50: v_cmp_lt_u32_e64 s1, v54, v52
    dd 0xcf249080, 0x02160080, 0x17031716    ; 03f58: v_dual_cndmask_b32 v22, 0, v22, s2 :: v_dual_cndmask_b32 v23, 0, v23, s3
    dd 0xbf870002    ; 03f64: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf249080, 0x6a140080, 0x15011514    ; 03f68: v_dual_cndmask_b32 v20, 0, v20, vcc_lo :: v_dual_cndmask_b32 v21, 0, v21, s1
    dd 0xcf249080, 0x6a2c0080, 0x2d012d2c    ; 03f74: v_dual_cndmask_b32 v44, 0, v44, vcc_lo :: v_dual_cndmask_b32 v45, 0, v45, s1
    dd 0xcf249080, 0x022e0080, 0x2f032f2e    ; 03f80: v_dual_cndmask_b32 v46, 0, v46, s2 :: v_dual_cndmask_b32 v47, 0, v47, s3
    dd 0x8b017e23    ; 03f8c: s_and_b32 s1, s35, exec_lo
    dd 0xbfa2f10b    ; 03f90: s_cbranch_scc1 61707
    dd 0xbfa0f14c    ; 03f94: s_branch 61772
    dd 0x8b6a297e    ; 03f98: s_and_b32 vcc_lo, exec_lo, s41
    dd 0xbfa3000b    ; 03f9c: s_cbranch_vccz 11
    dd 0x8b007e28    ; 03fa0: s_and_b32 s0, s40, exec_lo
    dd 0xbfa200e7    ; 03fa4: s_cbranch_scc1 231
    dd 0x8b007e27    ; 03fa8: s_and_b32 s0, s39, exec_lo
    dd 0xbfa201c3    ; 03fac: s_cbranch_scc1 451
    dd 0x8b007e26    ; 03fb0: s_and_b32 s0, s38, exec_lo
    dd 0xbfa2029f    ; 03fb4: s_cbranch_scc1 671
    dd 0x8b007e25    ; 03fb8: s_and_b32 s0, s37, exec_lo
    dd 0xbfa2037b    ; 03fbc: s_cbranch_scc1 891
    dd 0x8b007e23    ; 03fc0: s_and_b32 s0, s35, exec_lo
    dd 0xbfa20457    ; 03fc4: s_cbranch_scc1 1111
    dd 0xbfa00530    ; 03fc8: s_branch 1328
    dd 0xbe80007e    ; 03fcc: s_mov_b32 s0, exec_lo
    dd 0x7d9ca60b    ; 03fd0: v_cmpx_ge_u32_e32 s11, v83
    dd 0x8d00007e    ; 03fd4: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 03fd8: s_cbranch_execz 26
    dd 0xbe81007e    ; 03fdc: s_mov_b32 s1, exec_lo
    dd 0x7d96a624    ; 03fe0: v_cmpx_le_u32_e32 s36, v83
    dd 0xbfa50016    ; 03fe4: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 03fe8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 03ff0: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 03ff4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 03ff8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 03ffc: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04000: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04004: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x1c000002    ; 04008: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v28, s3
    dd 0xd880003c, 0x02001c02    ; 04014: ds_add_rtn_u32 v2, v2, v28 offset:60
    dd 0x8c7e027e    ; 0401c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04020: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04024: v_readfirstlane_b32 s2, v2
    dd 0x7ea46f04    ; 04028: v_not_b32_e32 v82, v4
    dd 0xbf870002    ; 0402c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04030: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00005201    ; 04038: ds_store_b64 v1, v[82:83] offset:328
    dd 0x8c7e017e    ; 04040: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04044: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04048: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 0404c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04054: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04058: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0405c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04060: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04064: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04068: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x1c000002    ; 0406c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v28, s2
    dd 0xd8800040, 0x02001c02    ; 04078: ds_add_rtn_u32 v2, v2, v28 offset:64
    dd 0x8c7e017e    ; 04080: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04084: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04088: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 0408c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04090: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000401    ; 04098: ds_store_b32 v1, v4 offset:4424
    dd 0x8c7e007e    ; 040a0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 040a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 040a8: s_mov_b32 s0, exec_lo
    dd 0x7d9c9e0b    ; 040ac: v_cmpx_ge_u32_e32 s11, v79
    dd 0x8d00007e    ; 040b0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 040b4: s_cbranch_execz 26
    dd 0xbe81007e    ; 040b8: s_mov_b32 s1, exec_lo
    dd 0x7d969e24    ; 040bc: v_cmpx_le_u32_e32 s36, v79
    dd 0xbfa50016    ; 040c0: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 040c4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 040cc: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 040d0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 040d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 040d8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 040dc: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 040e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 040e4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 040f0: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 040f8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 040fc: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04100: v_readfirstlane_b32 s2, v2
    dd 0x7e9c6f05    ; 04104: v_not_b32_e32 v78, v5
    dd 0xbf870002    ; 04108: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 0410c: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004e01    ; 04114: ds_store_b64 v1, v[78:79] offset:328
    dd 0x8c7e017e    ; 0411c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04120: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04124: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04128: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04130: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04134: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04138: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0413c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04140: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04144: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04148: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04154: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 0415c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04160: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04164: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04168: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 0416c: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000501    ; 04174: ds_store_b32 v1, v5 offset:4424
    dd 0x8c7e007e    ; 0417c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04180: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04184: s_mov_b32 s0, exec_lo
    dd 0x7d9c9a0b    ; 04188: v_cmpx_ge_u32_e32 s11, v77
    dd 0x8d00007e    ; 0418c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04190: s_cbranch_execz 26
    dd 0xbe81007e    ; 04194: s_mov_b32 s1, exec_lo
    dd 0x7d969a24    ; 04198: v_cmpx_le_u32_e32 s36, v77
    dd 0xbfa50016    ; 0419c: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 041a0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 041a8: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 041ac: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 041b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 041b4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 041b8: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 041bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 041c0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 041cc: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 041d4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 041d8: s_wait_dscnt 0x0
    dd 0x7e040502    ; 041dc: v_readfirstlane_b32 s2, v2
    dd 0x7e986f06    ; 041e0: v_not_b32_e32 v76, v6
    dd 0xbf870002    ; 041e4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 041e8: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004c01    ; 041f0: ds_store_b64 v1, v[76:77] offset:328
    dd 0x8c7e017e    ; 041f8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 041fc: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04200: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04204: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 0420c: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04210: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04214: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04218: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 0421c: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04220: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04224: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04230: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04238: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0423c: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04240: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04244: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04248: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000601    ; 04250: ds_store_b32 v1, v6 offset:4424
    dd 0x8c7e007e    ; 04258: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 0425c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04260: s_mov_b32 s0, exec_lo
    dd 0x7d9c960b    ; 04264: v_cmpx_ge_u32_e32 s11, v75
    dd 0x8d00007e    ; 04268: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 0426c: s_cbranch_execz 26
    dd 0xbe81007e    ; 04270: s_mov_b32 s1, exec_lo
    dd 0x7d969624    ; 04274: v_cmpx_le_u32_e32 s36, v75
    dd 0xbfa50016    ; 04278: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 0427c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04284: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04288: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0428c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04290: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04294: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04298: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 0429c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 042a8: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 042b0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 042b4: s_wait_dscnt 0x0
    dd 0x7e040502    ; 042b8: v_readfirstlane_b32 s2, v2
    dd 0x7e946f07    ; 042bc: v_not_b32_e32 v74, v7
    dd 0xbf870002    ; 042c0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 042c4: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004a01    ; 042cc: ds_store_b64 v1, v[74:75] offset:328
    dd 0x8c7e017e    ; 042d4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 042d8: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 042dc: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 042e0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 042e8: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 042ec: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 042f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 042f4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 042f8: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 042fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04300: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 0430c: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04314: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04318: s_wait_dscnt 0x0
    dd 0x7e020502    ; 0431c: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04320: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04324: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000701    ; 0432c: ds_store_b32 v1, v7 offset:4424
    dd 0x8c7e007e    ; 04334: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04338: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e28    ; 0433c: s_and_b32 s0, s40, exec_lo
    dd 0xbfa1ff19    ; 04340: s_cbranch_scc0 65305
    dd 0xbe80007e    ; 04344: s_mov_b32 s0, exec_lo
    dd 0x7d9c920b    ; 04348: v_cmpx_ge_u32_e32 s11, v73
    dd 0x8d00007e    ; 0434c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04350: s_cbranch_execz 26
    dd 0xbe81007e    ; 04354: s_mov_b32 s1, exec_lo
    dd 0x7d969224    ; 04358: v_cmpx_le_u32_e32 s36, v73
    dd 0xbfa50016    ; 0435c: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04360: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04368: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 0436c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04370: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04374: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04378: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 0437c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04380: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 0438c: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04394: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04398: s_wait_dscnt 0x0
    dd 0x7e040502    ; 0439c: v_readfirstlane_b32 s2, v2
    dd 0x7e906f08    ; 043a0: v_not_b32_e32 v72, v8
    dd 0xbf870002    ; 043a4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 043a8: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004801    ; 043b0: ds_store_b64 v1, v[72:73] offset:328
    dd 0x8c7e017e    ; 043b8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 043bc: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 043c0: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 043c4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 043cc: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 043d0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 043d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 043d8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 043dc: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 043e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 043e4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 043f0: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 043f8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 043fc: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04400: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04404: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04408: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000801    ; 04410: ds_store_b32 v1, v8 offset:4424
    dd 0x8c7e007e    ; 04418: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 0441c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04420: s_mov_b32 s0, exec_lo
    dd 0x7d9c8e0b    ; 04424: v_cmpx_ge_u32_e32 s11, v71
    dd 0x8d00007e    ; 04428: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 0442c: s_cbranch_execz 26
    dd 0xbe81007e    ; 04430: s_mov_b32 s1, exec_lo
    dd 0x7d968e24    ; 04434: v_cmpx_le_u32_e32 s36, v71
    dd 0xbfa50016    ; 04438: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 0443c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04444: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04448: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0444c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04450: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04454: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04458: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 0445c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04468: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04470: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04474: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04478: v_readfirstlane_b32 s2, v2
    dd 0x7e8c6f09    ; 0447c: v_not_b32_e32 v70, v9
    dd 0xbf870002    ; 04480: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04484: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004601    ; 0448c: ds_store_b64 v1, v[70:71] offset:328
    dd 0x8c7e017e    ; 04494: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04498: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 0449c: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 044a0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 044a8: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 044ac: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 044b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 044b4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 044b8: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 044bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 044c0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 044cc: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 044d4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 044d8: s_wait_dscnt 0x0
    dd 0x7e020502    ; 044dc: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 044e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 044e4: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000901    ; 044ec: ds_store_b32 v1, v9 offset:4424
    dd 0x8c7e007e    ; 044f4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 044f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 044fc: s_mov_b32 s0, exec_lo
    dd 0x7d9c8a0b    ; 04500: v_cmpx_ge_u32_e32 s11, v69
    dd 0x8d00007e    ; 04504: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04508: s_cbranch_execz 26
    dd 0xbe81007e    ; 0450c: s_mov_b32 s1, exec_lo
    dd 0x7d968a24    ; 04510: v_cmpx_le_u32_e32 s36, v69
    dd 0xbfa50016    ; 04514: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04518: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04520: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04524: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04528: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0452c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04530: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04534: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04538: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04544: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 0454c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04550: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04554: v_readfirstlane_b32 s2, v2
    dd 0x7e886f0a    ; 04558: v_not_b32_e32 v68, v10
    dd 0xbf870002    ; 0455c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04560: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004401    ; 04568: ds_store_b64 v1, v[68:69] offset:328
    dd 0x8c7e017e    ; 04570: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04574: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04578: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 0457c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04584: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04588: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0458c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04590: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04594: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04598: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 0459c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 045a8: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 045b0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 045b4: s_wait_dscnt 0x0
    dd 0x7e020502    ; 045b8: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 045bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 045c0: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000a01    ; 045c8: ds_store_b32 v1, v10 offset:4424
    dd 0x8c7e007e    ; 045d0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 045d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 045d8: s_mov_b32 s0, exec_lo
    dd 0x7d9c860b    ; 045dc: v_cmpx_ge_u32_e32 s11, v67
    dd 0x8d00007e    ; 045e0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 045e4: s_cbranch_execz 26
    dd 0xbe81007e    ; 045e8: s_mov_b32 s1, exec_lo
    dd 0x7d968624    ; 045ec: v_cmpx_le_u32_e32 s36, v67
    dd 0xbfa50016    ; 045f0: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 045f4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 045fc: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04600: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04604: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04608: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 0460c: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04610: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04614: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04620: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04628: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0462c: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04630: v_readfirstlane_b32 s2, v2
    dd 0x7e846f0b    ; 04634: v_not_b32_e32 v66, v11
    dd 0xbf870002    ; 04638: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 0463c: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004201    ; 04644: ds_store_b64 v1, v[66:67] offset:328
    dd 0x8c7e017e    ; 0464c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04650: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04654: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04658: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04660: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04664: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04668: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0466c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04670: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04674: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04678: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04684: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 0468c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04690: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04694: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04698: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 0469c: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000b01    ; 046a4: ds_store_b32 v1, v11 offset:4424
    dd 0x8c7e007e    ; 046ac: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 046b0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e27    ; 046b4: s_and_b32 s0, s39, exec_lo
    dd 0xbfa1fe3d    ; 046b8: s_cbranch_scc0 65085
    dd 0xbe80007e    ; 046bc: s_mov_b32 s0, exec_lo
    dd 0x7d9c820b    ; 046c0: v_cmpx_ge_u32_e32 s11, v65
    dd 0x8d00007e    ; 046c4: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 046c8: s_cbranch_execz 26
    dd 0xbe81007e    ; 046cc: s_mov_b32 s1, exec_lo
    dd 0x7d968224    ; 046d0: v_cmpx_le_u32_e32 s36, v65
    dd 0xbfa50016    ; 046d4: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 046d8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 046e0: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 046e4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 046e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 046ec: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 046f0: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 046f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 046f8: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04704: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 0470c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04710: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04714: v_readfirstlane_b32 s2, v2
    dd 0x7e806f0c    ; 04718: v_not_b32_e32 v64, v12
    dd 0xbf870002    ; 0471c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04720: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00004001    ; 04728: ds_store_b64 v1, v[64:65] offset:328
    dd 0x8c7e017e    ; 04730: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04734: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04738: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 0473c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04744: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04748: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0474c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04750: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04754: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04758: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 0475c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04768: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04770: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04774: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04778: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 0477c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04780: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000c01    ; 04788: ds_store_b32 v1, v12 offset:4424
    dd 0x8c7e007e    ; 04790: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04794: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04798: s_mov_b32 s0, exec_lo
    dd 0x7d9c7e0b    ; 0479c: v_cmpx_ge_u32_e32 s11, v63
    dd 0x8d00007e    ; 047a0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 047a4: s_cbranch_execz 26
    dd 0xbe81007e    ; 047a8: s_mov_b32 s1, exec_lo
    dd 0x7d967e24    ; 047ac: v_cmpx_le_u32_e32 s36, v63
    dd 0xbfa50016    ; 047b0: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 047b4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 047bc: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 047c0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 047c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 047c8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 047cc: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 047d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 047d4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 047e0: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 047e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 047ec: s_wait_dscnt 0x0
    dd 0x7e040502    ; 047f0: v_readfirstlane_b32 s2, v2
    dd 0x7e7c6f0d    ; 047f4: v_not_b32_e32 v62, v13
    dd 0xbf870002    ; 047f8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 047fc: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00003e01    ; 04804: ds_store_b64 v1, v[62:63] offset:328
    dd 0x8c7e017e    ; 0480c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04810: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04814: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04818: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04820: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04824: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04828: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0482c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04830: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04834: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04838: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04844: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 0484c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04850: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04854: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04858: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 0485c: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000d01    ; 04864: ds_store_b32 v1, v13 offset:4424
    dd 0x8c7e007e    ; 0486c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04870: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04874: s_mov_b32 s0, exec_lo
    dd 0x7d9c7a0b    ; 04878: v_cmpx_ge_u32_e32 s11, v61
    dd 0x8d00007e    ; 0487c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04880: s_cbranch_execz 26
    dd 0xbe81007e    ; 04884: s_mov_b32 s1, exec_lo
    dd 0x7d967a24    ; 04888: v_cmpx_le_u32_e32 s36, v61
    dd 0xbfa50016    ; 0488c: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04890: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04898: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 0489c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 048a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 048a4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 048a8: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 048ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 048b0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 048bc: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 048c4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 048c8: s_wait_dscnt 0x0
    dd 0x7e040502    ; 048cc: v_readfirstlane_b32 s2, v2
    dd 0x7e786f0e    ; 048d0: v_not_b32_e32 v60, v14
    dd 0xbf870002    ; 048d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 048d8: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00003c01    ; 048e0: ds_store_b64 v1, v[60:61] offset:328
    dd 0x8c7e017e    ; 048e8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 048ec: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 048f0: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 048f4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 048fc: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04900: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04904: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04908: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 0490c: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04910: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04914: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04920: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04928: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0492c: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04930: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04934: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04938: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000e01    ; 04940: ds_store_b32 v1, v14 offset:4424
    dd 0x8c7e007e    ; 04948: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 0494c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04950: s_mov_b32 s0, exec_lo
    dd 0x7d9c760b    ; 04954: v_cmpx_ge_u32_e32 s11, v59
    dd 0x8d00007e    ; 04958: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 0495c: s_cbranch_execz 26
    dd 0xbe81007e    ; 04960: s_mov_b32 s1, exec_lo
    dd 0x7d967624    ; 04964: v_cmpx_le_u32_e32 s36, v59
    dd 0xbfa50016    ; 04968: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 0496c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04974: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04978: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0497c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04980: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04984: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04988: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 0498c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04998: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 049a0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 049a4: s_wait_dscnt 0x0
    dd 0x7e040502    ; 049a8: v_readfirstlane_b32 s2, v2
    dd 0x7e746f0f    ; 049ac: v_not_b32_e32 v58, v15
    dd 0xbf870002    ; 049b0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 049b4: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00003a01    ; 049bc: ds_store_b64 v1, v[58:59] offset:328
    dd 0x8c7e017e    ; 049c4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 049c8: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 049cc: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 049d0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 049d8: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 049dc: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 049e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 049e4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 049e8: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 049ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 049f0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 049fc: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04a04: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04a08: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04a0c: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04a10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04a14: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00000f01    ; 04a1c: ds_store_b32 v1, v15 offset:4424
    dd 0x8c7e007e    ; 04a24: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04a28: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e26    ; 04a2c: s_and_b32 s0, s38, exec_lo
    dd 0xbfa1fd61    ; 04a30: s_cbranch_scc0 64865
    dd 0xbe80007e    ; 04a34: s_mov_b32 s0, exec_lo
    dd 0x7d9c720b    ; 04a38: v_cmpx_ge_u32_e32 s11, v57
    dd 0x8d00007e    ; 04a3c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04a40: s_cbranch_execz 26
    dd 0xbe81007e    ; 04a44: s_mov_b32 s1, exec_lo
    dd 0x7d967224    ; 04a48: v_cmpx_le_u32_e32 s36, v57
    dd 0xbfa50016    ; 04a4c: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04a50: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04a58: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04a5c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04a60: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04a64: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04a68: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04a6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04a70: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04a7c: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04a84: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04a88: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04a8c: v_readfirstlane_b32 s2, v2
    dd 0x7e706f10    ; 04a90: v_not_b32_e32 v56, v16
    dd 0xbf870002    ; 04a94: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04a98: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00003801    ; 04aa0: ds_store_b64 v1, v[56:57] offset:328
    dd 0x8c7e017e    ; 04aa8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04aac: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04ab0: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04ab4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04abc: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04ac0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04ac4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04ac8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04acc: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04ad0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04ad4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04ae0: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04ae8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04aec: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04af0: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04af4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04af8: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001001    ; 04b00: ds_store_b32 v1, v16 offset:4424
    dd 0x8c7e007e    ; 04b08: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04b0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04b10: s_mov_b32 s0, exec_lo
    dd 0x7d9c6e0b    ; 04b14: v_cmpx_ge_u32_e32 s11, v55
    dd 0x8d00007e    ; 04b18: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04b1c: s_cbranch_execz 26
    dd 0xbe81007e    ; 04b20: s_mov_b32 s1, exec_lo
    dd 0x7d966e24    ; 04b24: v_cmpx_le_u32_e32 s36, v55
    dd 0xbfa50016    ; 04b28: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04b2c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04b34: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04b38: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04b3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04b40: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04b44: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04b48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04b4c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04b58: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04b60: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04b64: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04b68: v_readfirstlane_b32 s2, v2
    dd 0x7e6c6f11    ; 04b6c: v_not_b32_e32 v54, v17
    dd 0xbf870002    ; 04b70: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04b74: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00003601    ; 04b7c: ds_store_b64 v1, v[54:55] offset:328
    dd 0x8c7e017e    ; 04b84: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04b88: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04b8c: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04b90: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04b98: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04b9c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04ba0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04ba4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04ba8: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04bac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04bb0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04bbc: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04bc4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04bc8: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04bcc: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04bd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04bd4: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001101    ; 04bdc: ds_store_b32 v1, v17 offset:4424
    dd 0x8c7e007e    ; 04be4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04be8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04bec: s_mov_b32 s0, exec_lo
    dd 0x7d9c6a0b    ; 04bf0: v_cmpx_ge_u32_e32 s11, v53
    dd 0x8d00007e    ; 04bf4: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04bf8: s_cbranch_execz 26
    dd 0xbe81007e    ; 04bfc: s_mov_b32 s1, exec_lo
    dd 0x7d966a24    ; 04c00: v_cmpx_le_u32_e32 s36, v53
    dd 0xbfa50016    ; 04c04: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04c08: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04c10: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04c14: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04c18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04c1c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04c20: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04c24: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04c28: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04c34: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04c3c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04c40: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04c44: v_readfirstlane_b32 s2, v2
    dd 0x7e686f12    ; 04c48: v_not_b32_e32 v52, v18
    dd 0xbf870002    ; 04c4c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04c50: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00003401    ; 04c58: ds_store_b64 v1, v[52:53] offset:328
    dd 0x8c7e017e    ; 04c60: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04c64: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04c68: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04c6c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04c74: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04c78: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04c7c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04c80: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04c84: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04c88: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04c8c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04c98: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04ca0: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04ca4: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04ca8: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04cac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04cb0: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001201    ; 04cb8: ds_store_b32 v1, v18 offset:4424
    dd 0x8c7e007e    ; 04cc0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04cc4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04cc8: s_mov_b32 s0, exec_lo
    dd 0x7d9c560b    ; 04ccc: v_cmpx_ge_u32_e32 s11, v43
    dd 0x8d00007e    ; 04cd0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04cd4: s_cbranch_execz 26
    dd 0xbe81007e    ; 04cd8: s_mov_b32 s1, exec_lo
    dd 0x7d965624    ; 04cdc: v_cmpx_le_u32_e32 s36, v43
    dd 0xbfa50016    ; 04ce0: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04ce4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04cec: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04cf0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04cf4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04cf8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04cfc: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04d00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04d04: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04d10: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04d18: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04d1c: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04d20: v_readfirstlane_b32 s2, v2
    dd 0x7e546f13    ; 04d24: v_not_b32_e32 v42, v19
    dd 0xbf870002    ; 04d28: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04d2c: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00002a01    ; 04d34: ds_store_b64 v1, v[42:43] offset:328
    dd 0x8c7e017e    ; 04d3c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04d40: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04d44: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04d48: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04d50: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04d54: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04d58: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04d5c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04d60: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04d64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04d68: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04d74: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04d7c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04d80: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04d84: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04d88: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04d8c: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001301    ; 04d94: ds_store_b32 v1, v19 offset:4424
    dd 0x8c7e007e    ; 04d9c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04da0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e25    ; 04da4: s_and_b32 s0, s37, exec_lo
    dd 0xbfa1fc85    ; 04da8: s_cbranch_scc0 64645
    dd 0xbe80007e    ; 04dac: s_mov_b32 s0, exec_lo
    dd 0x7d9c520b    ; 04db0: v_cmpx_ge_u32_e32 s11, v41
    dd 0x8d00007e    ; 04db4: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04db8: s_cbranch_execz 26
    dd 0xbe81007e    ; 04dbc: s_mov_b32 s1, exec_lo
    dd 0x7d965224    ; 04dc0: v_cmpx_le_u32_e32 s36, v41
    dd 0xbfa50016    ; 04dc4: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04dc8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04dd0: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04dd4: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04dd8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04ddc: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04de0: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04de4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04de8: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04df4: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04dfc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04e00: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04e04: v_readfirstlane_b32 s2, v2
    dd 0x7e506f14    ; 04e08: v_not_b32_e32 v40, v20
    dd 0xbf870002    ; 04e0c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04e10: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00002801    ; 04e18: ds_store_b64 v1, v[40:41] offset:328
    dd 0x8c7e017e    ; 04e20: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04e24: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04e28: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04e2c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04e34: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04e38: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04e3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04e40: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04e44: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04e48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04e4c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04e58: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04e60: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04e64: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04e68: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04e6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04e70: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001401    ; 04e78: ds_store_b32 v1, v20 offset:4424
    dd 0x8c7e007e    ; 04e80: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04e84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04e88: s_mov_b32 s0, exec_lo
    dd 0x7d9c4e0b    ; 04e8c: v_cmpx_ge_u32_e32 s11, v39
    dd 0x8d00007e    ; 04e90: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04e94: s_cbranch_execz 26
    dd 0xbe81007e    ; 04e98: s_mov_b32 s1, exec_lo
    dd 0x7d964e24    ; 04e9c: v_cmpx_le_u32_e32 s36, v39
    dd 0xbfa50016    ; 04ea0: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04ea4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04eac: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04eb0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04eb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04eb8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04ebc: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04ec0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04ec4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04ed0: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04ed8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04edc: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04ee0: v_readfirstlane_b32 s2, v2
    dd 0x7e4c6f15    ; 04ee4: v_not_b32_e32 v38, v21
    dd 0xbf870002    ; 04ee8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04eec: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00002601    ; 04ef4: ds_store_b64 v1, v[38:39] offset:328
    dd 0x8c7e017e    ; 04efc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04f00: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04f04: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04f08: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04f10: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04f14: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04f1c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04f20: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 04f24: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 04f28: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 04f34: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 04f3c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 04f40: s_wait_dscnt 0x0
    dd 0x7e020502    ; 04f44: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 04f48: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 04f4c: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001501    ; 04f54: ds_store_b32 v1, v21 offset:4424
    dd 0x8c7e007e    ; 04f5c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 04f60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 04f64: s_mov_b32 s0, exec_lo
    dd 0x7d9c4a0b    ; 04f68: v_cmpx_ge_u32_e32 s11, v37
    dd 0x8d00007e    ; 04f6c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 04f70: s_cbranch_execz 26
    dd 0xbe81007e    ; 04f74: s_mov_b32 s1, exec_lo
    dd 0x7d964a24    ; 04f78: v_cmpx_le_u32_e32 s36, v37
    dd 0xbfa50016    ; 04f7c: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 04f80: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 04f88: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 04f8c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 04f90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04f94: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 04f98: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 04f9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 04fa0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 04fac: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 04fb4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 04fb8: s_wait_dscnt 0x0
    dd 0x7e040502    ; 04fbc: v_readfirstlane_b32 s2, v2
    dd 0x7e486f16    ; 04fc0: v_not_b32_e32 v36, v22
    dd 0xbf870002    ; 04fc4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 04fc8: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00002401    ; 04fd0: ds_store_b64 v1, v[36:37] offset:328
    dd 0x8c7e017e    ; 04fd8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 04fdc: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 04fe0: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 04fe4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 04fec: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 04ff0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 04ff4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 04ff8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 04ffc: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 05000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 05004: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 05010: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 05018: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0501c: s_wait_dscnt 0x0
    dd 0x7e020502    ; 05020: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 05024: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 05028: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001601    ; 05030: ds_store_b32 v1, v22 offset:4424
    dd 0x8c7e007e    ; 05038: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 0503c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 05040: s_mov_b32 s0, exec_lo
    dd 0x7d9c460b    ; 05044: v_cmpx_ge_u32_e32 s11, v35
    dd 0x8d00007e    ; 05048: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 0504c: s_cbranch_execz 26
    dd 0xbe81007e    ; 05050: s_mov_b32 s1, exec_lo
    dd 0x7d964624    ; 05054: v_cmpx_le_u32_e32 s36, v35
    dd 0xbfa50016    ; 05058: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 0505c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 05064: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 05068: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0506c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 05070: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 05074: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 05078: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 0507c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 05088: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 05090: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05094: s_wait_dscnt 0x0
    dd 0x7e040502    ; 05098: v_readfirstlane_b32 s2, v2
    dd 0x7e446f17    ; 0509c: v_not_b32_e32 v34, v23
    dd 0xbf870002    ; 050a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 050a4: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00002201    ; 050ac: ds_store_b64 v1, v[34:35] offset:328
    dd 0x8c7e017e    ; 050b4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 050b8: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 050bc: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 050c0: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 050c8: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 050cc: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 050d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 050d4: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 050d8: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 050dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 050e0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 050ec: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 050f4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 050f8: s_wait_dscnt 0x0
    dd 0x7e020502    ; 050fc: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 05100: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 05104: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001701    ; 0510c: ds_store_b32 v1, v23 offset:4424
    dd 0x8c7e007e    ; 05114: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 05118: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e23    ; 0511c: s_and_b32 s0, s35, exec_lo
    dd 0xbfa100da    ; 05120: s_cbranch_scc0 218
    dd 0xbe80007e    ; 05124: s_mov_b32 s0, exec_lo
    dd 0x7d9c420b    ; 05128: v_cmpx_ge_u32_e32 s11, v33
    dd 0x8d00007e    ; 0512c: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 05130: s_cbranch_execz 26
    dd 0xbe81007e    ; 05134: s_mov_b32 s1, exec_lo
    dd 0x7d964224    ; 05138: v_cmpx_le_u32_e32 s36, v33
    dd 0xbfa50016    ; 0513c: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 05140: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 05148: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 0514c: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05150: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 05154: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 05158: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 0515c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 05160: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 0516c: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 05174: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05178: s_wait_dscnt 0x0
    dd 0x7e040502    ; 0517c: v_readfirstlane_b32 s2, v2
    dd 0x7e406f18    ; 05180: v_not_b32_e32 v32, v24
    dd 0xbf870002    ; 05184: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 05188: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00002001    ; 05190: ds_store_b64 v1, v[32:33] offset:328
    dd 0x8c7e017e    ; 05198: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 0519c: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 051a0: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 051a4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 051ac: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 051b0: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 051b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 051b8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 051bc: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 051c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 051c4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 051d0: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 051d8: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 051dc: s_wait_dscnt 0x0
    dd 0x7e020502    ; 051e0: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 051e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 051e8: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001801    ; 051f0: ds_store_b32 v1, v24 offset:4424
    dd 0x8c7e007e    ; 051f8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 051fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 05200: s_mov_b32 s0, exec_lo
    dd 0x7d9c3e0b    ; 05204: v_cmpx_ge_u32_e32 s11, v31
    dd 0x8d00007e    ; 05208: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 0520c: s_cbranch_execz 26
    dd 0xbe81007e    ; 05210: s_mov_b32 s1, exec_lo
    dd 0x7d963e24    ; 05214: v_cmpx_le_u32_e32 s36, v31
    dd 0xbfa50016    ; 05218: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 0521c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 05224: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 05228: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 0522c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 05230: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 05234: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 05238: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 0523c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 05248: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 05250: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05254: s_wait_dscnt 0x0
    dd 0x7e040502    ; 05258: v_readfirstlane_b32 s2, v2
    dd 0x7e3c6f19    ; 0525c: v_not_b32_e32 v30, v25
    dd 0xbf870002    ; 05260: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 05264: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00001e01    ; 0526c: ds_store_b64 v1, v[30:31] offset:328
    dd 0x8c7e017e    ; 05274: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 05278: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 0527c: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 05280: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 05288: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 0528c: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05290: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 05294: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 05298: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 0529c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 052a0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 052ac: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 052b4: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 052b8: s_wait_dscnt 0x0
    dd 0x7e020502    ; 052bc: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 052c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 052c4: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001901    ; 052cc: ds_store_b32 v1, v25 offset:4424
    dd 0x8c7e007e    ; 052d4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 052d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 052dc: s_mov_b32 s0, exec_lo
    dd 0x7d9c3a0b    ; 052e0: v_cmpx_ge_u32_e32 s11, v29
    dd 0x8d00007e    ; 052e4: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 052e8: s_cbranch_execz 26
    dd 0xbe81007e    ; 052ec: s_mov_b32 s1, exec_lo
    dd 0x7d963a24    ; 052f0: v_cmpx_le_u32_e32 s36, v29
    dd 0xbfa50016    ; 052f4: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 052f8: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 05300: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 05304: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 05308: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0530c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 05310: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 05314: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 05318: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 05324: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 0532c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 05330: s_wait_dscnt 0x0
    dd 0x7e040502    ; 05334: v_readfirstlane_b32 s2, v2
    dd 0x7e386f1a    ; 05338: v_not_b32_e32 v28, v26
    dd 0xbf870002    ; 0533c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 05340: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00001c01    ; 05348: ds_store_b64 v1, v[28:29] offset:328
    dd 0x8c7e017e    ; 05350: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 05354: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50015    ; 05358: s_cbranch_execz 21
    dd 0xd71f0001, 0x0201007e    ; 0535c: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 05364: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 05368: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 0536c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 05370: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 05374: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 05378: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000002, 0x04000002    ; 0537c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s2
    dd 0xd8800040, 0x02000402    ; 05388: ds_add_rtn_u32 v2, v2, v4 offset:64
    dd 0x8c7e017e    ; 05390: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 05394: s_wait_dscnt 0x0
    dd 0x7e020502    ; 05398: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 0539c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 053a0: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001a01    ; 053a8: ds_store_b32 v1, v26 offset:4424
    dd 0x8c7e007e    ; 053b0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 053b4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 053b8: s_mov_b32 s0, exec_lo
    dd 0x7d9c060b    ; 053bc: v_cmpx_ge_u32_e32 s11, v3
    dd 0x8d00007e    ; 053c0: s_xor_b32 s0, exec_lo, s0
    dd 0xbfa5001a    ; 053c4: s_cbranch_execz 26
    dd 0xbe81007e    ; 053c8: s_mov_b32 s1, exec_lo
    dd 0x7d960624    ; 053cc: v_cmpx_le_u32_e32 s36, v3
    dd 0xbfa50016    ; 053d0: s_cbranch_execz 22
    dd 0xd71f0001, 0x0201007e    ; 053d4: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe83007e    ; 053dc: s_mov_b32 s3, exec_lo
    dd 0xbe82007e    ; 053e0: s_mov_b32 s2, exec_lo
    dd 0xbf870001    ; 053e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 053e8: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe831803    ; 053ec: s_bcnt1_i32_b32 s3, s3
    dd 0xbf870009    ; 053f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208080, 0x00000003, 0x04000002    ; 053f4: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v4, s3
    dd 0xd880003c, 0x02000402    ; 05400: ds_add_rtn_u32 v2, v2, v4 offset:60
    dd 0x8c7e027e    ; 05408: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 0540c: s_wait_dscnt 0x0
    dd 0x7e040502    ; 05410: v_readfirstlane_b32 s2, v2
    dd 0x7e046f1b    ; 05414: v_not_b32_e32 v2, v27
    dd 0xbf870002    ; 05418: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470001, 0x020e0202    ; 0541c: v_add_lshl_u32 v1, s2, v1, 3
    dd 0xd9340148, 0x00000201    ; 05424: ds_store_b64 v1, v[2:3] offset:328
    dd 0x8c7e017e    ; 0542c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe803000    ; 05430: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50014    ; 05434: s_cbranch_execz 20
    dd 0xd71f0001, 0x0201007e    ; 05438: v_mbcnt_lo_u32_b32 v1, exec_lo, 0
    dd 0xbe82007e    ; 05440: s_mov_b32 s2, exec_lo
    dd 0xbe81007e    ; 05444: s_mov_b32 s1, exec_lo
    dd 0xbf870001    ; 05448: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940280    ; 0544c: v_cmpx_eq_u32_e32 0, v1
    dd 0xbe821802    ; 05450: s_bcnt1_i32_b32 s2, s2
    dd 0xbf870009    ; 05454: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xca100080, 0x02020002    ; 05458: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, s2
    dd 0xd8800040, 0x02000302    ; 05460: ds_add_rtn_u32 v2, v2, v3 offset:64
    dd 0x8c7e017e    ; 05468: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfc60000    ; 0546c: s_wait_dscnt 0x0
    dd 0x7e020502    ; 05470: v_readfirstlane_b32 s1, v2
    dd 0xbf870001    ; 05474: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470001, 0x020a0201    ; 05478: v_add_lshl_u32 v1, s1, v1, 2
    dd 0xd8341148, 0x00001b01    ; 05480: ds_store_b32 v1, v27 offset:4424
    dd 0x8c7e007e    ; 05488: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 0548c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05490: s_barrier_signal -1
    dd 0xbe80007e    ; 05494: s_mov_b32 s0, exec_lo
    dd 0xbf94ffff    ; 05498: s_barrier_wait 0xffff
    dd 0x7d980008    ; 0549c: v_cmpx_gt_u32_e32 s8, v0
    dd 0xbfa5006d    ; 054a0: s_cbranch_execz 109
    dd 0xca100080, 0x01040100    ; 054a4: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v4, v0
    dd 0xbf0a8808    ; 054ac: s_cmp_lt_u32 s8, 8
    dd 0xbe810080    ; 054b0: s_mov_b32 s1, 0
    dd 0x980280c1    ; 054b4: s_cselect_b32 s2, -1, 0
    dd 0xbfa00011    ; 054b8: s_branch 17
    dd 0x8c7e047e    ; 054bc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbfc60000    ; 054c0: s_wait_dscnt 0x0
    dd 0x7e080505    ; 054c4: v_readfirstlane_b32 s4, v5
    dd 0x7e046f02    ; 054c8: v_not_b32_e32 v2, v2
    dd 0xbf870002    ; 054cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6470003, 0x020a0604    ; 054d0: v_add_lshl_u32 v3, s4, v3, 2
    dd 0xd8341148, 0x00000203    ; 054d8: ds_store_b32 v3, v2 offset:4424
    dd 0x8c7e037e    ; 054e0: s_or_b32 exec_lo, exec_lo, s3
    dd 0x4a0808ff, 0x00000100    ; 054e4: v_add_nc_u32_e32 v4, 0x100, v4
    dd 0xbf8704a1    ; 054ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x7c960808    ; 054f0: v_cmp_le_u32_e32 vcc_lo, s8, v4
    dd 0x8c01016a    ; 054f4: s_or_b32 s1, vcc_lo, s1
    dd 0x917e017e    ; 054f8: s_and_not1_b32 exec_lo, exec_lo, s1
    dd 0xbfa50056    ; 054fc: s_cbranch_execz 86
    dd 0xbfc60000    ; 05500: s_wait_dscnt 0x0
    dd 0xca220080, 0x05020883    ; 05504: v_dual_mov_b32 v5, 0 :: v_dual_lshlrev_b32 v2, 3, v4
    dd 0x8b6a027e    ; 0550c: s_and_b32 vcc_lo, exec_lo, s2
    dd 0xbe840080    ; 05510: s_mov_b32 s4, 0
    dd 0xd9d80148, 0x02000002    ; 05514: ds_load_b64 v[2:3], v2 offset:328
    dd 0xbfa4002e    ; 0551c: s_cbranch_vccnz 46
    dd 0x7e0a0280    ; 05520: v_mov_b32_e32 v5, 0
    dd 0xbe830080    ; 05524: s_mov_b32 s3, 0
    dd 0xbf870009    ; 05528: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e240203    ; 0552c: v_mov_b32_e32 v18, s3
    dd 0x81059004    ; 05530: s_add_co_i32 s5, s4, 16
    dd 0x8103c003    ; 05534: s_add_co_i32 s3, s3, 64
    dd 0x81048804    ; 05538: s_add_co_i32 s4, s4, 8
    dd 0xbf080805    ; 0553c: s_cmp_gt_u32 s5, s8
    dd 0xd9dc2a29, 0x06000012    ; 05540: ds_load_2addr_b64 v[6:9], v18 offset0:41 offset1:42
    dd 0xd9dc2c2b, 0x0a000012    ; 05548: ds_load_2addr_b64 v[10:13], v18 offset0:43 offset1:44
    dd 0xd9dc2e2d, 0x0e000012    ; 05550: ds_load_2addr_b64 v[14:17], v18 offset0:45 offset1:46
    dd 0xd9dc302f, 0x12000012    ; 05558: ds_load_2addr_b64 v[18:21], v18 offset0:47 offset1:48
    dd 0xbfc60003    ; 05560: s_wait_dscnt 0x3
    dd 0x7cb80506    ; 05564: v_cmp_gt_u64_e32 vcc_lo, v[6:7], v[2:3]
    dd 0xd5010006, 0x01a90280    ; 05568: v_cndmask_b32_e64 v6, 0, 1, vcc_lo
    dd 0xbfc60002    ; 05570: s_wait_dscnt 0x2
    dd 0x7cb8050a    ; 05574: v_cmp_gt_u64_e32 vcc_lo, v[10:11], v[2:3]
    dd 0xd5010007, 0x01a90280    ; 05578: v_cndmask_b32_e64 v7, 0, 1, vcc_lo
    dd 0x7cb80508    ; 05580: v_cmp_gt_u64_e32 vcc_lo, v[8:9], v[2:3]
    dd 0xd5207c05, 0x01aa0d05    ; 05584: v_add_co_ci_u32_e64 v5, null, v5, v6, vcc_lo
    dd 0xbfc60001    ; 0558c: s_wait_dscnt 0x1
    dd 0x7cb8050e    ; 05590: v_cmp_gt_u64_e32 vcc_lo, v[14:15], v[2:3]
    dd 0xd5010006, 0x01a90280    ; 05594: v_cndmask_b32_e64 v6, 0, 1, vcc_lo
    dd 0x7cb8050c    ; 0559c: v_cmp_gt_u64_e32 vcc_lo, v[12:13], v[2:3]
    dd 0xd5207c05, 0x01aa0f05    ; 055a0: v_add_co_ci_u32_e64 v5, null, v5, v7, vcc_lo
    dd 0xbfc60000    ; 055a8: s_wait_dscnt 0x0
    dd 0x7cb80512    ; 055ac: v_cmp_gt_u64_e32 vcc_lo, v[18:19], v[2:3]
    dd 0xd5010007, 0x01a90280    ; 055b0: v_cndmask_b32_e64 v7, 0, 1, vcc_lo
    dd 0x7cb80510    ; 055b8: v_cmp_gt_u64_e32 vcc_lo, v[16:17], v[2:3]
    dd 0xd5207c05, 0x01aa0d05    ; 055bc: v_add_co_ci_u32_e64 v5, null, v5, v6, vcc_lo
    dd 0x7cb80514    ; 055c4: v_cmp_gt_u64_e32 vcc_lo, v[20:21], v[2:3]
    dd 0xbf870002    ; 055c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd5207c05, 0x01aa0f05    ; 055cc: v_add_co_ci_u32_e64 v5, null, v5, v7, vcc_lo
    dd 0xbfa1ffd4    ; 055d4: s_cbranch_scc0 65492
    dd 0xbf0b0408    ; 055d8: s_cmp_le_u32 s8, s4
    dd 0xbfa2000d    ; 055dc: s_cbranch_scc1 13
    dd 0x84038304    ; 055e0: s_lshl_b32 s3, s4, 3
    dd 0x81840408    ; 055e4: s_sub_co_i32 s4, s8, s4
    dd 0x7e0c0203    ; 055e8: v_mov_b32_e32 v6, s3
    dd 0x8104c104    ; 055ec: s_add_co_i32 s4, s4, -1
    dd 0x81038803    ; 055f0: s_add_co_i32 s3, s3, 8
    dd 0xbf078004    ; 055f4: s_cmp_lg_u32 s4, 0
    dd 0xd9d80148, 0x06000006    ; 055f8: ds_load_b64 v[6:7], v6 offset:328
    dd 0xbfc60000    ; 05600: s_wait_dscnt 0x0
    dd 0x7cb80506    ; 05604: v_cmp_gt_u64_e32 vcc_lo, v[6:7], v[2:3]
    dd 0xd5207c05, 0x01aa0a80    ; 05608: v_add_co_ci_u32_e64 v5, null, 0, v5, vcc_lo
    dd 0xbfa2fff5    ; 05610: s_cbranch_scc1 65525
    dd 0xbe83007e    ; 05614: s_mov_b32 s3, exec_lo
    dd 0x7d980a0a    ; 05618: v_cmpx_gt_u32_e32 s10, v5
    dd 0xbfa5ffb0    ; 0561c: s_cbranch_execz 65456
    dd 0xbfc60000    ; 05620: s_wait_dscnt 0x0
    dd 0xd71f0003, 0x0201007e    ; 05624: v_mbcnt_lo_u32_b32 v3, exec_lo, 0
    dd 0xbe85007e    ; 0562c: s_mov_b32 s5, exec_lo
    dd 0xbe84007e    ; 05630: s_mov_b32 s4, exec_lo
    dd 0xbf870001    ; 05634: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d940680    ; 05638: v_cmpx_eq_u32_e32 0, v3
    dd 0xbfa5ff9f    ; 0563c: s_cbranch_execz 65439
    dd 0xbe851805    ; 05640: s_bcnt1_i32_b32 s5, s5
    dd 0xbf870009    ; 05644: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7e0a0205    ; 05648: v_mov_b32_e32 v5, s5
    dd 0xd8800040, 0x05000501    ; 0564c: ds_add_rtn_u32 v5, v1, v5 offset:64
    dd 0xbfa0ff99    ; 05654: s_branch 65433
    dd 0x8c7e007e    ; 05658: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 0565c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05660: s_barrier_signal -1
    dd 0x7e1c0500    ; 05664: v_readfirstlane_b32 s14, v0
    dd 0x8514863d    ; 05668: s_lshr_b32 s20, s61, 6
    dd 0x30025882    ; 0566c: v_lshlrev_b32_e32 v1, 2, v44
    dd 0x8515850e    ; 05670: s_lshr_b32 s21, s14, 5
    dd 0xbf870009    ; 05674: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a1415    ; 05678: s_cmp_lt_u32 s21, s20
    dd 0x981e80c1    ; 0567c: s_cselect_b32 s30, -1, 0
    dd 0xbf091415    ; 05680: s_cmp_ge_u32 s21, s20
    dd 0xbf94ffff    ; 05684: s_barrier_wait 0xffff
    dd 0xbfa20157    ; 05688: s_cbranch_scc1 343
    dd 0x36080088    ; 0568c: v_and_b32_e32 v4, 8, v0
    dd 0x360a0084    ; 05690: v_and_b32_e32 v5, 4, v0
    dd 0x360c0090    ; 05694: v_and_b32_e32 v6, 16, v0
    dd 0x360e0081    ; 05698: v_and_b32_e32 v7, 1, v0
    dd 0x36100082    ; 0569c: v_and_b32_e32 v8, 2, v0
    dd 0x7c9a0880    ; 056a0: v_cmp_ne_u32_e32 vcc_lo, 0, v4
    dd 0xd44a000a, 0x02020a80    ; 056a4: v_cmp_eq_u32_e64 s10, 0, v5
    dd 0xd44d0000, 0x02020c80    ; 056ac: v_cmp_ne_u32_e64 s0, 0, v6
    dd 0xd44a0001, 0x02020e80    ; 056b4: v_cmp_eq_u32_e64 s1, 0, v7
    dd 0xd44a000c, 0x02021080    ; 056bc: v_cmp_eq_u32_e64 s12, 0, v8
    dd 0xd44d0002, 0x02020a80    ; 056c4: v_cmp_ne_u32_e64 s2, 0, v5
    dd 0xd44d0003, 0x02021080    ; 056cc: v_cmp_ne_u32_e64 s3, 0, v8
    dd 0xd449000f, 0x0202588f    ; 056d4: v_cmp_lt_u32_e64 s15, 15, v44
    dd 0x8d040100    ; 056dc: s_xor_b32 s4, s0, s1
    dd 0x8d050c00    ; 056e0: s_xor_b32 s5, s0, s12
    dd 0x8d060a00    ; 056e4: s_xor_b32 s6, s0, s10
    dd 0x8d07006a    ; 056e8: s_xor_b32 s7, vcc_lo, s0
    dd 0x8d08016a    ; 056ec: s_xor_b32 s8, vcc_lo, s1
    dd 0x8d090c6a    ; 056f0: s_xor_b32 s9, vcc_lo, s12
    dd 0x8d0a0a6a    ; 056f4: s_xor_b32 s10, vcc_lo, s10
    dd 0x8d0b0102    ; 056f8: s_xor_b32 s11, s2, s1
    dd 0x8d0c0c02    ; 056fc: s_xor_b32 s12, s2, s12
    dd 0x8d0d0103    ; 05700: s_xor_b32 s13, s3, s1
    dd 0xd44a0013, 0x02020e81    ; 05704: v_cmp_eq_u32_e64 s19, 1, v7
    dd 0xbf0c850e    ; 0570c: s_bitcmp0_b32 s14, 5
    dd 0x3a0402c0    ; 05710: v_xor_b32_e32 v2, 64, v1
    dd 0x3a0602a0    ; 05714: v_xor_b32_e32 v3, 32, v1
    dd 0x3a080290    ; 05718: v_xor_b32_e32 v4, 16, v1
    dd 0x3a0a0288    ; 0571c: v_xor_b32_e32 v5, 8, v1
    dd 0x3a0c0284    ; 05720: v_xor_b32_e32 v6, 4, v1
    dd 0x980e80c1    ; 05724: s_cselect_b32 s14, -1, 0
    dd 0xbe9f0015    ; 05728: s_mov_b32 s31, s21
    dd 0x8d0f0e0f    ; 0572c: s_xor_b32 s15, s15, s14
    dd 0x8d100e6a    ; 05730: s_xor_b32 s16, vcc_lo, s14
    dd 0x8d110e02    ; 05734: s_xor_b32 s17, s2, s14
    dd 0x8d120e03    ; 05738: s_xor_b32 s18, s3, s14
    dd 0x8d13130e    ; 0573c: s_xor_b32 s19, s14, s19
    dd 0xd6560007, 0x0405101f    ; 05740: v_lshl_or_b32 v7, s31, 8, v1
    dd 0x811f881f    ; 05748: s_add_co_i32 s31, s31, 8
    dd 0xbf870099    ; 0574c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xbf0a141f    ; 05750: s_cmp_lt_u32 s31, s20
    dd 0x4a0e0eff, 0x00001000    ; 05754: v_add_nc_u32_e32 v7, 0x1000, v7
    dd 0xd8dc7252, 0x08000007    ; 0575c: ds_load_2addr_b32 v[8:9], v7 offset0:82 offset1:114
    dd 0xbfc60000    ; 05764: s_wait_dscnt 0x0
    dd 0xdacc0000, 0x0a000806    ; 05768: ds_bpermute_b32 v10, v6, v8
    dd 0xdacc0000, 0x0b000906    ; 05770: ds_bpermute_b32 v11, v6, v9
    dd 0xbfc60001    ; 05778: s_wait_dscnt 0x1
    dd 0x26181508    ; 0577c: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05780: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 05784: s_wait_dscnt 0x0
    dd 0x26141709    ; 05788: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 0578c: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05790: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x0d0c0109, 0x090d0a08    ; 05794: v_dual_cndmask_b32 v8, v8, v12, s13 :: v_dual_cndmask_b32 v9, v9, v10, s13
    dd 0xdacc0000, 0x0a000805    ; 057a0: ds_bpermute_b32 v10, v5, v8
    dd 0xdacc0000, 0x0b000905    ; 057a8: ds_bpermute_b32 v11, v5, v9
    dd 0xbfc60001    ; 057b0: s_wait_dscnt 0x1
    dd 0x26181508    ; 057b4: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 057b8: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 057bc: s_wait_dscnt 0x0
    dd 0x26141709    ; 057c0: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 057c4: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 057c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x0c0c0109, 0x090c0a08    ; 057cc: v_dual_cndmask_b32 v8, v8, v12, s12 :: v_dual_cndmask_b32 v9, v9, v10, s12
    dd 0xdacc0000, 0x0a000806    ; 057d8: ds_bpermute_b32 v10, v6, v8
    dd 0xdacc0000, 0x0b000906    ; 057e0: ds_bpermute_b32 v11, v6, v9
    dd 0xbfc60001    ; 057e8: s_wait_dscnt 0x1
    dd 0x26181508    ; 057ec: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 057f0: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 057f4: s_wait_dscnt 0x0
    dd 0x26141709    ; 057f8: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 057fc: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05800: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x0b0c0109, 0x090b0a08    ; 05804: v_dual_cndmask_b32 v8, v8, v12, s11 :: v_dual_cndmask_b32 v9, v9, v10, s11
    dd 0xdacc0000, 0x0a000804    ; 05810: ds_bpermute_b32 v10, v4, v8
    dd 0xdacc0000, 0x0b000904    ; 05818: ds_bpermute_b32 v11, v4, v9
    dd 0xbfc60001    ; 05820: s_wait_dscnt 0x1
    dd 0x26181508    ; 05824: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05828: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 0582c: s_wait_dscnt 0x0
    dd 0x26141709    ; 05830: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 05834: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05838: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x0a0c0109, 0x090a0a08    ; 0583c: v_dual_cndmask_b32 v8, v8, v12, s10 :: v_dual_cndmask_b32 v9, v9, v10, s10
    dd 0xdacc0000, 0x0a000805    ; 05848: ds_bpermute_b32 v10, v5, v8
    dd 0xdacc0000, 0x0b000905    ; 05850: ds_bpermute_b32 v11, v5, v9
    dd 0xbfc60001    ; 05858: s_wait_dscnt 0x1
    dd 0x26181508    ; 0585c: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05860: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 05864: s_wait_dscnt 0x0
    dd 0x26141709    ; 05868: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 0586c: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05870: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x090c0109, 0x09090a08    ; 05874: v_dual_cndmask_b32 v8, v8, v12, s9 :: v_dual_cndmask_b32 v9, v9, v10, s9
    dd 0xdacc0000, 0x0a000806    ; 05880: ds_bpermute_b32 v10, v6, v8
    dd 0xdacc0000, 0x0b000906    ; 05888: ds_bpermute_b32 v11, v6, v9
    dd 0xbfc60001    ; 05890: s_wait_dscnt 0x1
    dd 0x26181508    ; 05894: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05898: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 0589c: s_wait_dscnt 0x0
    dd 0x26141709    ; 058a0: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 058a4: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 058a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x080c0109, 0x09080a08    ; 058ac: v_dual_cndmask_b32 v8, v8, v12, s8 :: v_dual_cndmask_b32 v9, v9, v10, s8
    dd 0xdacc0000, 0x0a000803    ; 058b8: ds_bpermute_b32 v10, v3, v8
    dd 0xdacc0000, 0x0b000903    ; 058c0: ds_bpermute_b32 v11, v3, v9
    dd 0xbfc60001    ; 058c8: s_wait_dscnt 0x1
    dd 0x26181508    ; 058cc: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 058d0: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 058d4: s_wait_dscnt 0x0
    dd 0x26141709    ; 058d8: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 058dc: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 058e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf24910c, 0x0708010a, 0x09070908    ; 058e4: v_dual_cndmask_b32 v8, v12, v8, s7 :: v_dual_cndmask_b32 v9, v10, v9, s7
    dd 0xdacc0000, 0x0a000804    ; 058f0: ds_bpermute_b32 v10, v4, v8
    dd 0xdacc0000, 0x0b000904    ; 058f8: ds_bpermute_b32 v11, v4, v9
    dd 0xbfc60001    ; 05900: s_wait_dscnt 0x1
    dd 0x26181508    ; 05904: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05908: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 0590c: s_wait_dscnt 0x0
    dd 0x26141709    ; 05910: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 05914: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05918: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x060c0109, 0x09060a08    ; 0591c: v_dual_cndmask_b32 v8, v8, v12, s6 :: v_dual_cndmask_b32 v9, v9, v10, s6
    dd 0xdacc0000, 0x0a000805    ; 05928: ds_bpermute_b32 v10, v5, v8
    dd 0xdacc0000, 0x0b000905    ; 05930: ds_bpermute_b32 v11, v5, v9
    dd 0xbfc60001    ; 05938: s_wait_dscnt 0x1
    dd 0x26181508    ; 0593c: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05940: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 05944: s_wait_dscnt 0x0
    dd 0x26141709    ; 05948: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 0594c: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05950: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x050c0109, 0x09050a08    ; 05954: v_dual_cndmask_b32 v8, v8, v12, s5 :: v_dual_cndmask_b32 v9, v9, v10, s5
    dd 0xdacc0000, 0x0a000806    ; 05960: ds_bpermute_b32 v10, v6, v8
    dd 0xdacc0000, 0x0b000906    ; 05968: ds_bpermute_b32 v11, v6, v9
    dd 0xbfc60001    ; 05970: s_wait_dscnt 0x1
    dd 0x26181508    ; 05974: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05978: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 0597c: s_wait_dscnt 0x0
    dd 0x26141709    ; 05980: v_min_u32_e32 v10, v9, v11
    dd 0x28121709    ; 05984: v_max_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05988: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x040c0109, 0x09040a08    ; 0598c: v_dual_cndmask_b32 v8, v8, v12, s4 :: v_dual_cndmask_b32 v9, v9, v10, s4
    dd 0xdacc0000, 0x0a000802    ; 05998: ds_bpermute_b32 v10, v2, v8
    dd 0xdacc0000, 0x0b000902    ; 059a0: ds_bpermute_b32 v11, v2, v9
    dd 0xbfc60001    ; 059a8: s_wait_dscnt 0x1
    dd 0x26181508    ; 059ac: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 059b0: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 059b4: s_wait_dscnt 0x0
    dd 0x28141709    ; 059b8: v_max_u32_e32 v10, v9, v11
    dd 0x26121709    ; 059bc: v_min_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 059c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf24910c, 0x0008010a, 0x09000908    ; 059c4: v_dual_cndmask_b32 v8, v12, v8, s0 :: v_dual_cndmask_b32 v9, v10, v9, s0
    dd 0xdacc0000, 0x0a000803    ; 059d0: ds_bpermute_b32 v10, v3, v8
    dd 0xdacc0000, 0x0b000903    ; 059d8: ds_bpermute_b32 v11, v3, v9
    dd 0xbfc60001    ; 059e0: s_wait_dscnt 0x1
    dd 0x26181508    ; 059e4: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 059e8: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 059ec: s_wait_dscnt 0x0
    dd 0x28141709    ; 059f0: v_max_u32_e32 v10, v9, v11
    dd 0x26121709    ; 059f4: v_min_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 059f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca52110c, 0x0808130a    ; 059fc: v_dual_cndmask_b32 v8, v12, v8 :: v_dual_cndmask_b32 v9, v10, v9
    dd 0xdacc0000, 0x0a000804    ; 05a04: ds_bpermute_b32 v10, v4, v8
    dd 0xdacc0000, 0x0b000904    ; 05a0c: ds_bpermute_b32 v11, v4, v9
    dd 0xbfc60001    ; 05a14: s_wait_dscnt 0x1
    dd 0x26181508    ; 05a18: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05a1c: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 05a20: s_wait_dscnt 0x0
    dd 0x28141709    ; 05a24: v_max_u32_e32 v10, v9, v11
    dd 0x26121709    ; 05a28: v_min_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05a2c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf24910c, 0x0208010a, 0x09020908    ; 05a30: v_dual_cndmask_b32 v8, v12, v8, s2 :: v_dual_cndmask_b32 v9, v10, v9, s2
    dd 0xdacc0000, 0x0a000805    ; 05a3c: ds_bpermute_b32 v10, v5, v8
    dd 0xdacc0000, 0x0b000905    ; 05a44: ds_bpermute_b32 v11, v5, v9
    dd 0xbfc60001    ; 05a4c: s_wait_dscnt 0x1
    dd 0x26181508    ; 05a50: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05a54: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 05a58: s_wait_dscnt 0x0
    dd 0x28141709    ; 05a5c: v_max_u32_e32 v10, v9, v11
    dd 0x26121709    ; 05a60: v_min_u32_e32 v9, v9, v11
    dd 0xbf870001    ; 05a64: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf24910c, 0x0308010a, 0x09030908    ; 05a68: v_dual_cndmask_b32 v8, v12, v8, s3 :: v_dual_cndmask_b32 v9, v10, v9, s3
    dd 0xdacc0000, 0x0a000806    ; 05a74: ds_bpermute_b32 v10, v6, v8
    dd 0xdacc0000, 0x0b000906    ; 05a7c: ds_bpermute_b32 v11, v6, v9
    dd 0xbfc60001    ; 05a84: s_wait_dscnt 0x1
    dd 0x26181508    ; 05a88: v_min_u32_e32 v12, v8, v10
    dd 0x28101508    ; 05a8c: v_max_u32_e32 v8, v8, v10
    dd 0xbfc60000    ; 05a90: s_wait_dscnt 0x0
    dd 0x28141709    ; 05a94: v_max_u32_e32 v10, v9, v11
    dd 0x26121709    ; 05a98: v_min_u32_e32 v9, v9, v11
    dd 0xbf870091    ; 05a9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249108, 0x010c0109, 0x09010a08    ; 05aa0: v_dual_cndmask_b32 v8, v8, v12, s1 :: v_dual_cndmask_b32 v9, v9, v10, s1
    dd 0x26141308    ; 05aac: v_min_u32_e32 v10, v8, v9
    dd 0x28101308    ; 05ab0: v_max_u32_e32 v8, v8, v9
    dd 0xbf870001    ; 05ab4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x0e0a010a, 0x080e0809    ; 05ab8: v_dual_cndmask_b32 v9, v8, v10, s14 :: v_dual_cndmask_b32 v8, v10, v8, s14
    dd 0xdacc0000, 0x0a000902    ; 05ac4: ds_bpermute_b32 v10, v2, v9
    dd 0xdacc0000, 0x0b000802    ; 05acc: ds_bpermute_b32 v11, v2, v8
    dd 0xbfc60001    ; 05ad4: s_wait_dscnt 0x1
    dd 0x26181509    ; 05ad8: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05adc: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05ae0: s_wait_dscnt 0x0
    dd 0x26141708    ; 05ae4: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05ae8: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05aec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x0f0c0108, 0x080f0a09    ; 05af0: v_dual_cndmask_b32 v9, v9, v12, s15 :: v_dual_cndmask_b32 v8, v8, v10, s15
    dd 0xdacc0000, 0x0a000903    ; 05afc: ds_bpermute_b32 v10, v3, v9
    dd 0xdacc0000, 0x0b000803    ; 05b04: ds_bpermute_b32 v11, v3, v8
    dd 0xbfc60001    ; 05b0c: s_wait_dscnt 0x1
    dd 0x26181509    ; 05b10: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05b14: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05b18: s_wait_dscnt 0x0
    dd 0x26141708    ; 05b1c: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05b20: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05b24: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x100c0108, 0x08100a09    ; 05b28: v_dual_cndmask_b32 v9, v9, v12, s16 :: v_dual_cndmask_b32 v8, v8, v10, s16
    dd 0xdacc0000, 0x0a000904    ; 05b34: ds_bpermute_b32 v10, v4, v9
    dd 0xdacc0000, 0x0b000804    ; 05b3c: ds_bpermute_b32 v11, v4, v8
    dd 0xbfc60001    ; 05b44: s_wait_dscnt 0x1
    dd 0x26181509    ; 05b48: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05b4c: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05b50: s_wait_dscnt 0x0
    dd 0x26141708    ; 05b54: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05b58: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05b5c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x110c0108, 0x08110a09    ; 05b60: v_dual_cndmask_b32 v9, v9, v12, s17 :: v_dual_cndmask_b32 v8, v8, v10, s17
    dd 0xdacc0000, 0x0a000905    ; 05b6c: ds_bpermute_b32 v10, v5, v9
    dd 0xdacc0000, 0x0b000805    ; 05b74: ds_bpermute_b32 v11, v5, v8
    dd 0xbfc60001    ; 05b7c: s_wait_dscnt 0x1
    dd 0x26181509    ; 05b80: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05b84: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05b88: s_wait_dscnt 0x0
    dd 0x26141708    ; 05b8c: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05b90: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05b94: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x120c0108, 0x08120a09    ; 05b98: v_dual_cndmask_b32 v9, v9, v12, s18 :: v_dual_cndmask_b32 v8, v8, v10, s18
    dd 0xdacc0000, 0x0a000906    ; 05ba4: ds_bpermute_b32 v10, v6, v9
    dd 0xdacc0000, 0x0b000806    ; 05bac: ds_bpermute_b32 v11, v6, v8
    dd 0xbfc60001    ; 05bb4: s_wait_dscnt 0x1
    dd 0x26181509    ; 05bb8: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05bbc: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05bc0: s_wait_dscnt 0x0
    dd 0x26141708    ; 05bc4: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05bc8: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05bcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x130c0108, 0x08130a09    ; 05bd0: v_dual_cndmask_b32 v9, v9, v12, s19 :: v_dual_cndmask_b32 v8, v8, v10, s19
    dd 0xd8387252, 0x00080907    ; 05bdc: ds_store_2addr_b32 v7, v9, v8 offset0:82 offset1:114
    dd 0xbfa2fed6    ; 05be4: s_cbranch_scc1 65238
    dd 0xbf0aff3d, 0x00000080    ; 05be8: s_cmp_lt_u32 s61, 0x80
    dd 0xb0070080    ; 05bf0: s_movk_i32 s7, 0x80
    dd 0xbfa10078    ; 05bf4: s_cbranch_scc0 120
    dd 0xbfc60000    ; 05bf8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05bfc: s_barrier_signal -1
    dd 0xbf0c833e    ; 05c00: s_bitcmp0_b32 s62, 3
    dd 0xbe800080    ; 05c04: s_mov_b32 s0, 0
    dd 0x98018384    ; 05c08: s_cselect_b32 s1, 4, 3
    dd 0xbf0d823e    ; 05c0c: s_bitcmp1_b32 s62, 2
    dd 0x98018101    ; 05c10: s_cselect_b32 s1, s1, 1
    dd 0x8502883d    ; 05c14: s_lshr_b32 s2, s61, 8
    dd 0xbf94ffff    ; 05c18: s_barrier_wait 0xffff
    dd 0xbfa1006c    ; 05c1c: s_cbranch_scc0 108
    dd 0x840301c1    ; 05c20: s_lshl_b32 s3, -1, s1
    dd 0x7e020280    ; 05c24: v_mov_b32_e32 v1, 0
    dd 0xbe831e03    ; 05c28: s_not_b32 s3, s3
    dd 0xbf108018    ; 05c2c: s_cmp_eq_u64 s[24:25], 0
    dd 0x980480c1    ; 05c30: s_cselect_b32 s4, -1, 0
    dd 0xbf0c813e    ; 05c34: s_bitcmp0_b32 s62, 1
    dd 0x980580c1    ; 05c38: s_cselect_b32 s5, -1, 0
    dd 0xbfa00008    ; 05c3c: s_branch 8
    dd 0x4aa0a0ff, 0x00000800    ; 05c40: v_add_nc_u32_e32 v80, 0x800, v80
    dd 0x4a0000ff, 0x00000200    ; 05c48: v_add_nc_u32_e32 v0, 0x200, v0
    dd 0x81008200    ; 05c50: s_add_co_i32 s0, s0, 2
    dd 0xbf870009    ; 05c54: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf0a0200    ; 05c58: s_cmp_lt_u32 s0, s2
    dd 0xbfa1005c    ; 05c5c: s_cbranch_scc0 92
    dd 0x4a04a0ff, 0x00000048    ; 05c60: v_add_nc_u32_e32 v2, 0x48, v80
    dd 0x8b6a057e    ; 05c68: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xd8e01511, 0x02000002    ; 05c6c: ds_load_2addr_stride64_b32 v[2:3], v2 offset0:17 offset1:21
    dd 0xbfc60000    ; 05c74: s_wait_dscnt 0x0
    dd 0x26080421    ; 05c78: v_min_u32_e32 v4, s33, v2
    dd 0x260a0621    ; 05c7c: v_min_u32_e32 v5, s33, v3
    dd 0xbfa4001b    ; 05c80: s_cbranch_vccnz 27
    dd 0xbf870091    ; 05c84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555081, 0x00040081, 0x03000502    ; 05c88: v_dual_lshrrev_b32 v2, 1, v4 :: v_dual_lshrrev_b32 v3, 1, v5
    dd 0x360404ff, 0x7ffffffc    ; 05c94: v_and_b32_e32 v2, 0x7ffffffc, v2
    dd 0xbf870002    ; 05c9c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x360606ff, 0x7ffffffc    ; 05ca0: v_and_b32_e32 v3, 0x7ffffffc, v3
    dd 0xbf850001    ; 05ca8: s_clause 0x1
    dd 0xee050016, 0x00000006, 0x00000002    ; 05cac: global_load_b32 v6, v2, s[22:23]
    dd 0xee050016, 0x00000007, 0x00000003    ; 05cb8: global_load_b32 v7, v3, s[22:23]
    dd 0xbfc50001    ; 05cc4: s_wait_xcnt 0x1
    dd 0x36040887    ; 05cc8: v_and_b32_e32 v2, 7, v4
    dd 0xbfc50000    ; 05ccc: s_wait_xcnt 0x0
    dd 0x36060a87    ; 05cd0: v_and_b32_e32 v3, 7, v5
    dd 0xbfc00001    ; 05cd4: s_wait_loadcnt 0x1
    dd 0xbf870122    ; 05cd8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6560004, 0x04090706    ; 05cdc: v_lshl_or_b32 v4, v6, 3, v2
    dd 0xbfc00000    ; 05ce4: s_wait_loadcnt 0x0
    dd 0xd6560005, 0x040d0707    ; 05ce8: v_lshl_or_b32 v5, v7, 3, v3
    dd 0xbf870112    ; 05cf0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca2a0101, 0x03020801    ; 05cf4: v_dual_mov_b32 v3, v1 :: v_dual_lshrrev_b32 v2, s1, v4
    dd 0xca2a0101, 0x07060a01    ; 05cfc: v_dual_mov_b32 v7, v1 :: v_dual_lshrrev_b32 v6, s1, v5
    dd 0x36180803    ; 05d04: v_and_b32_e32 v12, s3, v4
    dd 0x361a0a03    ; 05d08: v_and_b32_e32 v13, s3, v5
    dd 0xbf870004    ; 05d0c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6520002, 0x00710502    ; 05d10: v_lshl_add_u64 v[2:3], v[2:3], 2, s[28:29]
    dd 0x8b6a047e    ; 05d18: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xd6520006, 0x00710506    ; 05d1c: v_lshl_add_u64 v[6:7], v[6:7], 2, s[28:29]
    dd 0xbf850001    ; 05d24: s_clause 0x1
    dd 0xee05007c, 0x0000000a, 0x00000002    ; 05d28: global_load_b32 v10, v[2:3], off
    dd 0xee05007c, 0x0000000b, 0x00000006    ; 05d34: global_load_b32 v11, v[6:7], off
    dd 0xbfc50001    ; 05d40: s_wait_xcnt 0x1
    dd 0xca200101, 0x030200ff, 0x00000100    ; 05d44: v_dual_mov_b32 v3, v1 :: v_dual_add_nc_u32 v2, 0x100, v0
    dd 0xbfc50000    ; 05d50: s_wait_xcnt 0x0
    dd 0xd6520006, 0x00690500    ; 05d54: v_lshl_add_u64 v[6:7], v[0:1], 2, s[26:27]
    dd 0xbf870002    ; 05d5c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6520008, 0x00690502    ; 05d60: v_lshl_add_u64 v[8:9], v[2:3], 2, s[26:27]
    dd 0xbfc00001    ; 05d68: s_wait_loadcnt 0x1
    dd 0xd646000a, 0x0430030a    ; 05d6c: v_lshl_add_u32 v10, v10, s1, v12
    dd 0xbfc00000    ; 05d74: s_wait_loadcnt 0x0
    dd 0xd646000b, 0x0434030b    ; 05d78: v_lshl_add_u32 v11, v11, s1, v13
    dd 0xbf850001    ; 05d80: s_clause 0x1
    dd 0xee06807c, 0x05000000, 0x00000006    ; 05d84: global_store_b32 v[6:7], v10, off
    dd 0xee06807c, 0x05800000, 0x00000008    ; 05d90: global_store_b32 v[8:9], v11, off
    dd 0xbfa4ffa8    ; 05d9c: s_cbranch_vccnz 65448
    dd 0xd6520006, 0x00610500    ; 05da0: v_lshl_add_u64 v[6:7], v[0:1], 2, s[24:25]
    dd 0xd6520002, 0x00610502    ; 05da8: v_lshl_add_u64 v[2:3], v[2:3], 2, s[24:25]
    dd 0xbf850001    ; 05db0: s_clause 0x1
    dd 0xee06807c, 0x02000000, 0x00000006    ; 05db4: global_store_b32 v[6:7], v4, off
    dd 0xee06807c, 0x02800000, 0x00000002    ; 05dc0: global_store_b32 v[2:3], v5, off
    dd 0xbfa0ff9c    ; 05dcc: s_branch 65436
    dd 0xbfb60003    ; 05dd0: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 05dd4: s_endpgm
    dd 0x36080088    ; 05dd8: v_and_b32_e32 v4, 8, v0
    dd 0x360a0084    ; 05ddc: v_and_b32_e32 v5, 4, v0
    dd 0x360c0082    ; 05de0: v_and_b32_e32 v6, 2, v0
    dd 0x360e0081    ; 05de4: v_and_b32_e32 v7, 1, v0
    dd 0x3a0402c0    ; 05de8: v_xor_b32_e32 v2, 64, v1
    dd 0xd4490000, 0x0202588f    ; 05dec: v_cmp_lt_u32_e64 s0, 15, v44
    dd 0x3a0602a0    ; 05df4: v_xor_b32_e32 v3, 32, v1
    dd 0xd44d0001, 0x02020880    ; 05df8: v_cmp_ne_u32_e64 s1, 0, v4
    dd 0x3a080290    ; 05e00: v_xor_b32_e32 v4, 16, v1
    dd 0xd44d0002, 0x02020a80    ; 05e04: v_cmp_ne_u32_e64 s2, 0, v5
    dd 0x3a0a0288    ; 05e0c: v_xor_b32_e32 v5, 8, v1
    dd 0xd44d0003, 0x02020c80    ; 05e10: v_cmp_ne_u32_e64 s3, 0, v6
    dd 0x3a0c0284    ; 05e18: v_xor_b32_e32 v6, 4, v1
    dd 0xd44a0004, 0x02020e81    ; 05e1c: v_cmp_eq_u32_e64 s4, 1, v7
    dd 0x8508813d    ; 05e24: s_lshr_b32 s8, s61, 1
    dd 0xbf870009    ; 05e28: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x7c980008    ; 05e2c: v_cmp_gt_u32_e32 vcc_lo, s8, v0
    dd 0xbfa00004    ; 05e30: s_branch 4
    dd 0x84078107    ; 05e34: s_lshl_b32 s7, s7, 1
    dd 0xbf870009    ; 05e38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf083d07    ; 05e3c: s_cmp_gt_u32 s7, s61
    dd 0xbfa2ff6d    ; 05e40: s_cbranch_scc1 65389
    dd 0xbf068007    ; 05e44: s_cmp_eq_u32 s7, 0
    dd 0xbe890007    ; 05e48: s_mov_b32 s9, s7
    dd 0xbfa1006d    ; 05e4c: s_cbranch_scc0 109
    dd 0xbfc60000    ; 05e50: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 05e54: s_barrier_signal -1
    dd 0xbe890015    ; 05e58: s_mov_b32 s9, s21
    dd 0x8b057e1e    ; 05e5c: s_and_b32 s5, s30, exec_lo
    dd 0xbf94ffff    ; 05e60: s_barrier_wait 0xffff
    dd 0xbfa1fff3    ; 05e64: s_cbranch_scc0 65523
    dd 0xd6560007, 0x04051009    ; 05e68: v_lshl_or_b32 v7, s9, 8, v1
    dd 0x84058609    ; 05e70: s_lshl_b32 s5, s9, 6
    dd 0xbf8700a9    ; 05e74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x8b050705    ; 05e78: s_and_b32 s5, s5, s7
    dd 0x9805c180    ; 05e7c: s_cselect_b32 s5, 0, -1
    dd 0x4a0e0eff, 0x00001000    ; 05e80: v_add_nc_u32_e32 v7, 0x1000, v7
    dd 0x8d060500    ; 05e88: s_xor_b32 s6, s0, s5
    dd 0x81098809    ; 05e8c: s_add_co_i32 s9, s9, 8
    dd 0xd8dc7252, 0x08000007    ; 05e90: ds_load_2addr_b32 v[8:9], v7 offset0:82 offset1:114
    dd 0xbfc60000    ; 05e98: s_wait_dscnt 0x0
    dd 0x26141308    ; 05e9c: v_min_u32_e32 v10, v8, v9
    dd 0x28101308    ; 05ea0: v_max_u32_e32 v8, v8, v9
    dd 0xbf870001    ; 05ea4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249108, 0x050a010a, 0x08050809    ; 05ea8: v_dual_cndmask_b32 v9, v8, v10, s5 :: v_dual_cndmask_b32 v8, v10, v8, s5
    dd 0xdacc0000, 0x0a000902    ; 05eb4: ds_bpermute_b32 v10, v2, v9
    dd 0xdacc0000, 0x0b000802    ; 05ebc: ds_bpermute_b32 v11, v2, v8
    dd 0xbfc60001    ; 05ec4: s_wait_dscnt 0x1
    dd 0x26181509    ; 05ec8: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05ecc: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05ed0: s_wait_dscnt 0x0
    dd 0x26141708    ; 05ed4: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05ed8: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05edc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x060c0108, 0x08060a09    ; 05ee0: v_dual_cndmask_b32 v9, v9, v12, s6 :: v_dual_cndmask_b32 v8, v8, v10, s6
    dd 0x8d060501    ; 05eec: s_xor_b32 s6, s1, s5
    dd 0xdacc0000, 0x0a000903    ; 05ef0: ds_bpermute_b32 v10, v3, v9
    dd 0xdacc0000, 0x0b000803    ; 05ef8: ds_bpermute_b32 v11, v3, v8
    dd 0xbfc60001    ; 05f00: s_wait_dscnt 0x1
    dd 0x26181509    ; 05f04: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05f08: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05f0c: s_wait_dscnt 0x0
    dd 0x26141708    ; 05f10: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05f14: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05f18: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x060c0108, 0x08060a09    ; 05f1c: v_dual_cndmask_b32 v9, v9, v12, s6 :: v_dual_cndmask_b32 v8, v8, v10, s6
    dd 0x8d060502    ; 05f28: s_xor_b32 s6, s2, s5
    dd 0xdacc0000, 0x0a000904    ; 05f2c: ds_bpermute_b32 v10, v4, v9
    dd 0xdacc0000, 0x0b000804    ; 05f34: ds_bpermute_b32 v11, v4, v8
    dd 0xbfc60001    ; 05f3c: s_wait_dscnt 0x1
    dd 0x26181509    ; 05f40: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05f44: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05f48: s_wait_dscnt 0x0
    dd 0x26141708    ; 05f4c: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05f50: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05f54: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x060c0108, 0x08060a09    ; 05f58: v_dual_cndmask_b32 v9, v9, v12, s6 :: v_dual_cndmask_b32 v8, v8, v10, s6
    dd 0x8d060503    ; 05f64: s_xor_b32 s6, s3, s5
    dd 0x8d050405    ; 05f68: s_xor_b32 s5, s5, s4
    dd 0xdacc0000, 0x0a000905    ; 05f6c: ds_bpermute_b32 v10, v5, v9
    dd 0xbf0a1409    ; 05f74: s_cmp_lt_u32 s9, s20
    dd 0xdacc0000, 0x0b000805    ; 05f78: ds_bpermute_b32 v11, v5, v8
    dd 0xbfc60001    ; 05f80: s_wait_dscnt 0x1
    dd 0x26181509    ; 05f84: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05f88: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05f8c: s_wait_dscnt 0x0
    dd 0x26141708    ; 05f90: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05f94: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05f98: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x060c0108, 0x08060a09    ; 05f9c: v_dual_cndmask_b32 v9, v9, v12, s6 :: v_dual_cndmask_b32 v8, v8, v10, s6
    dd 0xdacc0000, 0x0a000906    ; 05fa8: ds_bpermute_b32 v10, v6, v9
    dd 0xdacc0000, 0x0b000806    ; 05fb0: ds_bpermute_b32 v11, v6, v8
    dd 0xbfc60001    ; 05fb8: s_wait_dscnt 0x1
    dd 0x26181509    ; 05fbc: v_min_u32_e32 v12, v9, v10
    dd 0x28121509    ; 05fc0: v_max_u32_e32 v9, v9, v10
    dd 0xbfc60000    ; 05fc4: s_wait_dscnt 0x0
    dd 0x26141708    ; 05fc8: v_min_u32_e32 v10, v8, v11
    dd 0x28101708    ; 05fcc: v_max_u32_e32 v8, v8, v11
    dd 0xbf870001    ; 05fd0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf249109, 0x050c0108, 0x08050a09    ; 05fd4: v_dual_cndmask_b32 v9, v9, v12, s5 :: v_dual_cndmask_b32 v8, v8, v10, s5
    dd 0xd8387252, 0x00080907    ; 05fe0: ds_store_2addr_b32 v7, v9, v8 offset0:82 offset1:114
    dd 0xbfa2ff9f    ; 05fe8: s_cbranch_scc1 65439
    dd 0xbfa0ff91    ; 05fec: s_branch 65425
    dd 0x8c7e0b7e    ; 05ff0: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf08ff09, 0x000000ff    ; 05ff4: s_cmp_gt_u32 s9, 0xff
    dd 0xbe89000a    ; 05ffc: s_mov_b32 s9, s10
    dd 0xbfa1ff93    ; 06000: s_cbranch_scc0 65427
    dd 0xbfc60000    ; 06004: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 06008: s_barrier_signal -1
    dd 0x850a8109    ; 0600c: s_lshr_b32 s10, s9, 1
    dd 0xbf94ffff    ; 06010: s_barrier_wait 0xffff
    dd 0xbe8b206a    ; 06014: s_and_saveexec_b32 s11, vcc_lo
    dd 0xbfa5fff5    ; 06018: s_cbranch_execz 65525
    dd 0x7e0e0300    ; 0601c: v_mov_b32_e32 v7, v0
    dd 0x810cc10a    ; 06020: s_add_co_i32 s12, s10, -1
    dd 0xbe8d0080    ; 06024: s_mov_b32 s13, 0
    dd 0x818e0a80    ; 06028: s_sub_co_i32 s14, 0, s10
    dd 0xbf870481    ; 0602c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0x36100e0e    ; 06030: v_and_b32_e32 v8, s14, v7
    dd 0x36120e0c    ; 06034: v_and_b32_e32 v9, s12, v7
    dd 0xbe8500ff, 0x00000100    ; 06038: s_mov_b32 s5, 0x100
    dd 0xbf870482    ; 06040: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf411005, 0x00070081, 0x08000807    ; 06044: v_dual_add_nc_u32 v7, s5, v7 :: v_dual_lshlrev_b32 v8, 1, v8
    dd 0xbf870111    ; 06050: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd44b0006, 0x02020e08    ; 06054: v_cmp_le_u32_e64 s6, s8, v7
    dd 0x38141308    ; 0605c: v_or_b32_e32 v10, v8, v9
    dd 0xd6340108, 0x1c240f08    ; 06060: v_bitop3_b32 v8, v8, s7, v9 bitop3:0xc8
    dd 0x8c0d0d06    ; 06068: s_or_b32 s13, s6, s13
    dd 0xbf870112    ; 0606c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x3816140a    ; 06070: v_or_b32_e32 v11, s10, v10
    dd 0xd44a0005, 0x02021080    ; 06074: v_cmp_eq_u32_e64 s5, 0, v8
    dd 0xbf870002    ; 0607c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcf451082, 0x000b0082, 0x0a000a0b    ; 06080: v_dual_lshlrev_b32 v11, 2, v11 :: v_dual_lshlrev_b32 v10, 2, v10
    dd 0xd8d81148, 0x0c00000a    ; 0608c: ds_load_b32 v12, v10 offset:4424
    dd 0xd8d81148, 0x0d00000b    ; 06094: ds_load_b32 v13, v11 offset:4424
    dd 0xbfc60000    ; 0609c: s_wait_dscnt 0x0
    dd 0x26121b0c    ; 060a0: v_min_u32_e32 v9, v12, v13
    dd 0x28181b0c    ; 060a4: v_max_u32_e32 v12, v12, v13
    dd 0xbf870001    ; 060a8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf24910c, 0x05090109, 0x09050c08    ; 060ac: v_dual_cndmask_b32 v8, v12, v9, s5 :: v_dual_cndmask_b32 v9, v9, v12, s5
    dd 0xd8341148, 0x0000080a    ; 060b8: ds_store_b32 v10, v8 offset:4424
    dd 0xd8341148, 0x0000090b    ; 060c0: ds_store_b32 v11, v9 offset:4424
    dd 0x917e0d7e    ; 060c8: s_and_not1_b32 exec_lo, exec_lo, s13
    dd 0xbfa6ffd7    ; 060cc: s_cbranch_execnz 65495
    dd 0xbfa0ffc7    ; 060d0: s_branch 65479
