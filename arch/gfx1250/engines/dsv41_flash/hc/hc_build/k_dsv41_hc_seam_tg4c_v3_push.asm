; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
;
; Hyper-connection seam, 4-token groups in clusters of 10 workgroups, TDM loads, push. Arguments of k_dsv41_hc_seam.
; LDS 81312 B, kernarg 216 B, code 37268 B.
bits 64

    db 0xa0, 0x3d, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x07, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

; ---- code ----
    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbe830080    ; 00024: s_mov_b32 s3, 0
    dd 0xf4009100, 0xf8000000    ; 00028: s_load_b512 s[68:83], s[0:1], 0x0
    dd 0xf4008900, 0xf8000040    ; 00030: s_load_b512 s[36:51], s[0:1], 0x40
    dd 0xf4008d00, 0xf8000080    ; 00038: s_load_b512 s[52:67], s[0:1], 0x80
    dd 0xf4004300, 0xf80000c0    ; 00040: s_load_b128 s[12:15], s[0:1], 0xc0
    dd 0xf4002700, 0xf80000d0    ; 00048: s_load_b64 s[28:29], s[0:1], 0xd0
    dd 0xbfc70000    ; 00050: s_wait_kmcnt 0x0
    dd 0xbf078442    ; 00054: s_cmp_lg_u32 s66, 4
    dd 0xbfa20011    ; 00058: s_cbranch_scc1 17
    dd 0x8b02830f    ; 0005c: s_and_b32 s2, s15, 3
    dd 0xbf870009    ; 00060: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 00064: s_cmp_eq_u32 s2, 1
    dd 0x980280c1    ; 00068: s_cselect_b32 s2, -1, 0
    dd 0xbf118026    ; 0006c: s_cmp_lg_u64 s[38:39], 0
    dd 0x980380c1    ; 00070: s_cselect_b32 s3, -1, 0
    dd 0xbf11802c    ; 00074: s_cmp_lg_u64 s[44:45], 0
    dd 0x980480c1    ; 00078: s_cselect_b32 s4, -1, 0
    dd 0xbf870499    ; 0007c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030403    ; 00080: s_and_b32 s3, s3, s4
    dd 0x8b020203    ; 00084: s_and_b32 s2, s3, s2
    dd 0xbf118032    ; 00088: s_cmp_lg_u64 s[50:51], 0
    dd 0x980380c1    ; 0008c: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 00090: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b020302    ; 00094: s_and_b32 s2, s2, s3
    dd 0x8b027e02    ; 00098: s_and_b32 s2, s2, exec_lo
    dd 0x98038081    ; 0009c: s_cselect_b32 s3, 1, 0
    dd 0x8b058f72    ; 000a0: s_and_b32 s5, ttmp6, 15
    dd 0x9302ff72, 0x0004000c    ; 000a4: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xb886199c    ; 000ac: s_getreg_b32 s6, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81078102    ; 000b0: s_add_co_i32 s7, s2, 1
    dd 0xb884199c    ; 000b4: s_getreg_b32 s4, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96070775    ; 000b8: s_mul_i32 s7, ttmp9, s7
    dd 0xbf8704b9    ; 000bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81050705    ; 000c0: s_add_co_i32 s5, s5, s7
    dd 0xbf068006    ; 000c4: s_cmp_eq_u32 s6, 0
    dd 0x98060575    ; 000c8: s_cselect_b32 s6, ttmp9, s5
    dd 0x9685ff06, 0xcccccccd    ; 000cc: s_mul_hi_u32 s5, s6, 0xcccccccd
    dd 0xbf870499    ; 000d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85058305    ; 000d8: s_lshr_b32 s5, s5, 3
    dd 0x96078a05    ; 000dc: s_mul_i32 s7, s5, 10
    dd 0xbf870009    ; 000e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81a20706    ; 000e4: s_sub_co_i32 s34, s6, s7
    dd 0xbf068003    ; 000e8: s_cmp_eq_u32 s3, 0
    dd 0xbfa2110a    ; 000ec: s_cbranch_scc1 4362
    dd 0xbf078004    ; 000f0: s_cmp_lg_u32 s4, 0
    dd 0x7c9a0080    ; 000f4: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x980080c1    ; 000f8: s_cselect_b32 s0, -1, 0
    dd 0xbf068902    ; 000fc: s_cmp_eq_u32 s2, 9
    dd 0x980180c1    ; 00100: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 00104: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 00108: s_and_b32 s0, s1, s0
    dd 0x8c01006a    ; 0010c: s_or_b32 s1, vcc_lo, s0
    dd 0xbf10801c    ; 00110: s_cmp_eq_u64 s[28:29], 0
    dd 0x986880c1    ; 00114: s_cselect_b32 s104, -1, 0
    dd 0xbf870499    ; 00118: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f026801    ; 0011c: s_nor_b32 s2, s1, s104
    dd 0xbe812002    ; 00120: s_and_saveexec_b32 s1, s2
    dd 0xbfa50006    ; 00124: s_cbranch_execz 6
    dd 0xca100080, 0x01020081    ; 00128: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 1
    dd 0xbf880f9f    ; 00130: s_wait_alu depctr_va_vdst(0)
    dd 0xee06801c, 0x010c0000, 0x00000001    ; 00134: global_store_b32 v1, v2, s[28:29] scope:SCOPE_SYS
    dd 0xbfc50000    ; 00140: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 00144: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 00148: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 0014c: s_and_b32 s0, s0, exec_lo
    dd 0xbe880081    ; 00150: s_mov_b32 s8, 1
    dd 0xbfa1240d    ; 00154: s_cbranch_scc0 9229
    dd 0xd7610066, 0x0201000c    ; 00158: v_writelane_b32 v102, s12, 0
    dd 0xd7610066, 0x0201020d    ; 00160: v_writelane_b32 v102, s13, 1
    dd 0xd7610066, 0x0201040e    ; 00168: v_writelane_b32 v102, s14, 2
    dd 0xd7610066, 0x0201060f    ; 00170: v_writelane_b32 v102, s15, 3
    dd 0x84218205    ; 00178: s_lshl_b32 s33, s5, 2
    dd 0x8109c143    ; 0017c: s_add_co_i32 s9, s67, -1
    dd 0x84388922    ; 00180: s_lshl_b32 s56, s34, 9
    dd 0xbeb90080    ; 00184: s_mov_b32 s57, 0
    dd 0xbe800022    ; 00188: s_mov_b32 s0, s34
    dd 0xbf870009    ; 0018c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd7610066, 0x02010800    ; 00190: v_writelane_b32 v102, s0, 4
    dd 0xd7610066, 0x02010a01    ; 00198: v_writelane_b32 v102, s1, 5
    dd 0x840c8a22    ; 001a0: s_lshl_b32 s12, s34, 10
    dd 0x8c5dff45, 0xfe000000    ; 001a4: s_or_b32 s93, s69, 0xfe000000
    dd 0x8c61ff47, 0xfe000000    ; 001ac: s_or_b32 s97, s71, 0xfe000000
    dd 0x8c49ff49, 0xfe000000    ; 001b4: s_or_b32 s73, s73, 0xfe000000
    dd 0x8ce4fe4a, 0x00000000, 0xfe000000    ; 001bc: s_or_b64 s[100:101], s[74:75], 0xfe00000000000000
    dd 0xbede00ff, 0x00ffffff    ; 001c8: s_mov_b32 s94, 0xffffff
    dd 0xbe8600ff, 0x00010000    ; 001d0: s_mov_b32 s6, 0x10000
    dd 0xbe8500ff, 0x00014000    ; 001d8: s_mov_b32 s5, 0x14000
    dd 0xbe840098    ; 001e0: s_mov_b32 s4, 24
    dd 0xbe8200ff, 0x00180000    ; 001e4: s_mov_b32 s2, 0x180000
    dd 0xbe8100ff, 0x00800000    ; 001ec: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 001f4: s_mov_b32 s0, 0x7100000
    dd 0x849a8238    ; 001fc: s_lshl_b64 s[26:27], s[56:57], 2
    dd 0xbedc0044    ; 00200: s_mov_b32 s92, s68
    dd 0xbee00046    ; 00204: s_mov_b32 s96, s70
    dd 0xbe8d0039    ; 00208: s_mov_b32 s13, s57
    dd 0xbea30039    ; 0020c: s_mov_b32 s35, s57
    dd 0xa98a0c32    ; 00210: s_add_nc_u64 s[10:11], s[50:51], s[12:13]
    dd 0xbeeb0039    ; 00214: s_mov_b32 vcc_hi, s57
    dd 0xbe8f0039    ; 00218: s_mov_b32 s15, s57
    dd 0xbedf0039    ; 0021c: s_mov_b32 s95, s57
    dd 0xbee2005e    ; 00220: s_mov_b32 s98, s94
    dd 0xbee30039    ; 00224: s_mov_b32 s99, s57
    dd 0xbeca005e    ; 00228: s_mov_b32 s74, s94
    dd 0xbecb0039    ; 0022c: s_mov_b32 s75, s57
    dd 0xbee6005e    ; 00230: s_mov_b32 s102, s94
    dd 0xbee70039    ; 00234: s_mov_b32 s103, s57
    dd 0xbe830001    ; 00238: s_mov_b32 s3, s1
    dd 0xbe870039    ; 0023c: s_mov_b32 s7, s57
    dd 0x7e1c0500    ; 00240: v_readfirstlane_b32 s14, v0
    dd 0xbf88ff83    ; 00244: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf448083, 0x00000080, 0x37000001    ; 00248: v_dual_lshlrev_b32 v1, 3, v0 :: v_dual_mov_b32 v55, 0
    dd 0x8542850e    ; 00254: s_lshr_b32 s66, s14, 5
    dd 0x856a860e    ; 00258: s_lshr_b32 vcc_lo, s14, 6
    dd 0x840e830e    ; 0025c: s_lshl_b32 s14, s14, 3
    dd 0x8c16216a    ; 00260: s_or_b32 s22, vcc_lo, s33
    dd 0x8b17ff0e, 0x00000100    ; 00264: s_and_b32 s23, s14, 0x100
    dd 0x9612ff42, 0x00001b00    ; 0026c: s_mul_i32 s18, s66, 0x1b00
    dd 0xaa90ff6a, 0x00005000    ; 00274: s_mul_u64 s[16:17], vcc, 0x5000
    dd 0x891e0916    ; 0027c: s_min_i32 s30, s22, s9
    dd 0x84228117    ; 00280: s_lshl_b32 s34, s23, 1
    dd 0x8109ff12, 0x00006480    ; 00284: s_add_co_i32 s9, s18, 0x6480
    dd 0x840e8217    ; 0028c: s_lshl_b32 s14, s23, 2
    dd 0x8118ff12, 0x00007200    ; 00290: s_add_co_i32 s24, s18, 0x7200
    dd 0x861f9f1e    ; 00298: s_ashr_i32 s31, s30, 31
    dd 0x9614401e    ; 0029c: s_mul_i32 s20, s30, s64
    dd 0xa992220a    ; 002a0: s_add_nc_u64 s[18:19], s[10:11], s[34:35]
    dd 0xa98a102c    ; 002a4: s_add_nc_u64 s[10:11], s[44:45], s[16:17]
    dd 0xaa90ff1e, 0x00000060    ; 002a8: s_mul_u64 s[16:17], s[30:31], 0x60
    dd 0x81193814    ; 002b0: s_add_co_i32 s25, s20, s56
    dd 0xaac0ff1e, 0x0000a000    ; 002b4: s_mul_u64 s[64:65], s[30:31], 0xa000
    dd 0xd7610066, 0x02010c1a    ; 002bc: v_writelane_b32 v102, s26, 6
    dd 0xd7610066, 0x02010e1b    ; 002c4: v_writelane_b32 v102, s27, 7
    dd 0xa98a1a0a    ; 002cc: s_add_nc_u64 s[10:11], s[10:11], s[26:27]
    dd 0x366c02ff, 0x000000f8    ; 002d0: v_and_b32_e32 v54, 0xf8, v1
    dd 0xa98a0e0a    ; 002d8: s_add_nc_u64 s[10:11], s[10:11], s[14:15]
    dd 0xa98e1028    ; 002dc: s_add_nc_u64 s[14:15], s[40:41], s[16:17]
    dd 0xa9904024    ; 002e0: s_add_nc_u64 s[16:17], s[36:37], s[64:65]
    dd 0x8b1aff0b, 0x01ffffff    ; 002e4: s_and_b32 s26, s11, 0x1ffffff
    dd 0xa994ff0a, 0x00000080    ; 002ec: s_add_nc_u64 s[20:21], s[10:11], 0x80
    dd 0xa98c0c10    ; 002f4: s_add_nc_u64 s[12:13], s[16:17], s[12:13]
    dd 0x8c0bff1a, 0x80000000    ; 002f8: s_or_b32 s11, s26, 0x80000000
    dd 0x8b10ff15, 0x01ffffff    ; 00300: s_and_b32 s16, s21, 0x1ffffff
    dd 0x38026c17    ; 00308: v_or_b32_e32 v1, s23, v54
    dd 0xa98c220c    ; 0030c: s_add_nc_u64 s[12:13], s[12:13], s[34:35]
    dd 0x30706c81    ; 00310: v_lshlrev_b32_e32 v56, 1, v54
    dd 0xbe90129f    ; 00314: s_bitset1_b32 s16, 31
    dd 0xbf044316    ; 00318: s_cmp_lt_i32 s22, s67
    dd 0xd6470039, 0x02060219    ; 0031c: v_add_lshl_u32 v57, s25, v1, 1
    dd 0xbf881f9f    ; 00324: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850002    ; 00328: s_clause 0x2
    dd 0xee05c012, 0x00000012, 0x00000038    ; 0032c: global_load_b128 v[18:21], v56, s[18:19]
    dd 0xee05c00c, 0x00000016, 0x00280038    ; 00338: global_load_b128 v[22:25], v56, s[12:13] offset:10240
    dd 0xee05c00c, 0x0000000e, 0x00000038    ; 00344: global_load_b128 v[14:17], v56, s[12:13]
    dd 0xbf880f9f    ; 00350: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408cb822, 0x00000039    ; 00354: buffer_load_b128 v[34:37], v57, s[92:95], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408cc002, 0x00000039    ; 00360: buffer_load_b128 v[2:5], v57, s[96:99], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c9026, 0x00000039    ; 0036c: buffer_load_b128 v[38:41], v57, s[72:75], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408cc80a, 0x00000039    ; 00378: buffer_load_b128 v[10:13], v57, s[100:103], null offen scope:SCOPE_SYS
    dd 0xbf850001    ; 00384: s_clause 0x1
    dd 0xee05c00c, 0x0000001a, 0x00500038    ; 00388: global_load_b128 v[26:29], v56, s[12:13] offset:20480
    dd 0xee05c00c, 0x0000001e, 0x00780038    ; 00394: global_load_b128 v[30:33], v56, s[12:13] offset:30720
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 003a0: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 003ac: v_nop
    dd 0xbe890018    ; 003b0: s_mov_b32 s9, s24
    dd 0xbe8a0014    ; 003b4: s_mov_b32 s10, s20
    dd 0xbe8b0010    ; 003b8: s_mov_b32 s11, s16
    dd 0xbfcb000a    ; 003bc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 003c0: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 003cc: v_nop
    dd 0xf4009307, 0xf8000000    ; 003d0: s_load_b512 s[76:91], s[14:15], 0x0
    dd 0xf4006507, 0xf8000040    ; 003d8: s_load_b256 s[20:27], s[14:15], 0x40
    dd 0xbfa1023c    ; 003e0: s_cbranch_scc0 572
    dd 0xbea8006a    ; 003e4: s_mov_b32 s40, vcc_lo
    dd 0xbfc00005    ; 003e8: s_wait_loadcnt 0x5
    dd 0x360c44ff, 0x0000ffff    ; 003ec: v_and_b32_e32 v6, 0xffff, v34
    dd 0x7c8844ff, 0x80010000    ; 003f4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v34
    dd 0x360e46ff, 0x0000ffff    ; 003fc: v_and_b32_e32 v7, 0xffff, v35
    dd 0xd4440000, 0x020246ff, 0x80010000    ; 00404: v_cmp_gt_i32_e64 s0, 0x80010000, v35
    dd 0x361048ff, 0x0000ffff    ; 00410: v_and_b32_e32 v8, 0xffff, v36
    dd 0xd4440001, 0x020248ff, 0x80010000    ; 00418: v_cmp_gt_i32_e64 s1, 0x80010000, v36
    dd 0x36124aff, 0x0000ffff    ; 00424: v_and_b32_e32 v9, 0xffff, v37
    dd 0xd4440002, 0x02024aff, 0x80010000    ; 0042c: v_cmp_gt_i32_e64 s2, 0x80010000, v37
    dd 0xbfc00004    ; 00438: s_wait_loadcnt 0x4
    dd 0x365404ff, 0x0000ffff    ; 0043c: v_and_b32_e32 v42, 0xffff, v2
    dd 0xd4440003, 0x020204ff, 0x80010000    ; 00444: v_cmp_gt_i32_e64 s3, 0x80010000, v2
    dd 0x365606ff, 0x0000ffff    ; 00450: v_and_b32_e32 v43, 0xffff, v3
    dd 0xd4440004, 0x020206ff, 0x80010000    ; 00458: v_cmp_gt_i32_e64 s4, 0x80010000, v3
    dd 0x365808ff, 0x0000ffff    ; 00464: v_and_b32_e32 v44, 0xffff, v4
    dd 0xd4440005, 0x020208ff, 0x80010000    ; 0046c: v_cmp_gt_i32_e64 s5, 0x80010000, v4
    dd 0x365a0aff, 0x0000ffff    ; 00478: v_and_b32_e32 v45, 0xffff, v5
    dd 0xbede01ff, 0x00ffffff    ; 00480: s_mov_b64 s[94:95], 0xffffff
    dd 0xd4440006, 0x02020aff, 0x80010000    ; 00488: v_cmp_gt_i32_e64 s6, 0x80010000, v5
    dd 0xbfc00003    ; 00494: s_wait_loadcnt 0x3
    dd 0x365c4cff, 0x0000ffff    ; 00498: v_and_b32_e32 v46, 0xffff, v38
    dd 0xd4440007, 0x02024cff, 0x80010000    ; 004a0: v_cmp_gt_i32_e64 s7, 0x80010000, v38
    dd 0x365e4eff, 0x0000ffff    ; 004ac: v_and_b32_e32 v47, 0xffff, v39
    dd 0xd4440008, 0x02024eff, 0x80010000    ; 004b4: v_cmp_gt_i32_e64 s8, 0x80010000, v39
    dd 0x366050ff, 0x0000ffff    ; 004c0: v_and_b32_e32 v48, 0xffff, v40
    dd 0xd4440009, 0x020250ff, 0x80010000    ; 004c8: v_cmp_gt_i32_e64 s9, 0x80010000, v40
    dd 0x366252ff, 0x0000ffff    ; 004d4: v_and_b32_e32 v49, 0xffff, v41
    dd 0xd444000a, 0x020252ff, 0x80010000    ; 004dc: v_cmp_gt_i32_e64 s10, 0x80010000, v41
    dd 0xbfc00002    ; 004e8: s_wait_loadcnt 0x2
    dd 0x366414ff, 0x0000ffff    ; 004ec: v_and_b32_e32 v50, 0xffff, v10
    dd 0xd444000b, 0x020214ff, 0x80010000    ; 004f4: v_cmp_gt_i32_e64 s11, 0x80010000, v10
    dd 0x366616ff, 0x0000ffff    ; 00500: v_and_b32_e32 v51, 0xffff, v11
    dd 0xd444000c, 0x020216ff, 0x80010000    ; 00508: v_cmp_gt_i32_e64 s12, 0x80010000, v11
    dd 0x366818ff, 0x0000ffff    ; 00514: v_and_b32_e32 v52, 0xffff, v12
    dd 0xd444000d, 0x020218ff, 0x80010000    ; 0051c: v_cmp_gt_i32_e64 s13, 0x80010000, v12
    dd 0x366a1aff, 0x0000ffff    ; 00528: v_and_b32_e32 v53, 0xffff, v13
    dd 0xd444000e, 0x02021aff, 0x80010000    ; 00530: v_cmp_gt_i32_e64 s14, 0x80010000, v13
    dd 0xd44a000f, 0x02020cff, 0x00008000    ; 0053c: v_cmp_eq_u32_e64 s15, 0x8000, v6
    dd 0xd44a0010, 0x02020eff, 0x00008000    ; 00548: v_cmp_eq_u32_e64 s16, 0x8000, v7
    dd 0xd44a0011, 0x020210ff, 0x00008000    ; 00554: v_cmp_eq_u32_e64 s17, 0x8000, v8
    dd 0xd44a0012, 0x020212ff, 0x00008000    ; 00560: v_cmp_eq_u32_e64 s18, 0x8000, v9
    dd 0xd44a0013, 0x020254ff, 0x00008000    ; 0056c: v_cmp_eq_u32_e64 s19, 0x8000, v42
    dd 0x8c0f0f6a    ; 00578: s_or_b32 s15, vcc_lo, s15
    dd 0x8c001000    ; 0057c: s_or_b32 s0, s0, s16
    dd 0x8c011101    ; 00580: s_or_b32 s1, s1, s17
    dd 0x8c021202    ; 00584: s_or_b32 s2, s2, s18
    dd 0x8c031303    ; 00588: s_or_b32 s3, s3, s19
    dd 0x8c00000f    ; 0058c: s_or_b32 s0, s15, s0
    dd 0x7c9456ff, 0x00008000    ; 00590: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v43
    dd 0x8c010001    ; 00598: s_or_b32 s1, s1, s0
    dd 0xd44a0000, 0x020258ff, 0x00008000    ; 0059c: v_cmp_eq_u32_e64 s0, 0x8000, v44
    dd 0x8c020102    ; 005a8: s_or_b32 s2, s2, s1
    dd 0xd44a0001, 0x02025aff, 0x00008000    ; 005ac: v_cmp_eq_u32_e64 s1, 0x8000, v45
    dd 0x8c046a04    ; 005b8: s_or_b32 s4, s4, vcc_lo
    dd 0x7c945cff, 0x00008000    ; 005bc: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v46
    dd 0x8c000005    ; 005c4: s_or_b32 s0, s5, s0
    dd 0x8c030403    ; 005c8: s_or_b32 s3, s3, s4
    dd 0x8c010106    ; 005cc: s_or_b32 s1, s6, s1
    dd 0x8c000300    ; 005d0: s_or_b32 s0, s0, s3
    dd 0x8c036a07    ; 005d4: s_or_b32 s3, s7, vcc_lo
    dd 0x8c000001    ; 005d8: s_or_b32 s0, s1, s0
    dd 0x7c945eff, 0x00008000    ; 005dc: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c040002    ; 005e4: s_or_b32 s4, s2, s0
    dd 0xd44a0000, 0x020260ff, 0x00008000    ; 005e8: v_cmp_eq_u32_e64 s0, 0x8000, v48
    dd 0xd44a0001, 0x020262ff, 0x00008000    ; 005f4: v_cmp_eq_u32_e64 s1, 0x8000, v49
    dd 0xd44a0002, 0x020264ff, 0x00008000    ; 00600: v_cmp_eq_u32_e64 s2, 0x8000, v50
    dd 0x8c056a08    ; 0060c: s_or_b32 s5, s8, vcc_lo
    dd 0x7c9466ff, 0x00008000    ; 00610: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c000009    ; 00618: s_or_b32 s0, s9, s0
    dd 0x8c01010a    ; 0061c: s_or_b32 s1, s10, s1
    dd 0x8c02020b    ; 00620: s_or_b32 s2, s11, s2
    dd 0x8c030503    ; 00624: s_or_b32 s3, s3, s5
    dd 0x8c056a0c    ; 00628: s_or_b32 s5, s12, vcc_lo
    dd 0x8c000300    ; 0062c: s_or_b32 s0, s0, s3
    dd 0x8c020502    ; 00630: s_or_b32 s2, s2, s5
    dd 0x8c000001    ; 00634: s_or_b32 s0, s1, s0
    dd 0x7c9468ff, 0x00008000    ; 00638: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v52
    dd 0x8c010004    ; 00640: s_or_b32 s1, s4, s0
    dd 0xd44a0000, 0x02026aff, 0x00008000    ; 00644: v_cmp_eq_u32_e64 s0, 0x8000, v53
    dd 0xbfc70000    ; 00650: s_wait_kmcnt 0x0
    dd 0x8c036a0d    ; 00654: s_or_b32 s3, s13, vcc_lo
    dd 0x8c00000e    ; 00658: s_or_b32 s0, s14, s0
    dd 0x8c020203    ; 0065c: s_or_b32 s2, s3, s2
    dd 0xbf870499    ; 00660: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000200    ; 00664: s_or_b32 s0, s0, s2
    dd 0x8f000001    ; 00668: s_nor_b32 s0, s1, s0
    dd 0xbf870499    ; 0066c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe812000    ; 00670: s_and_saveexec_b32 s1, s0
    dd 0x8d00017e    ; 00674: s_xor_b32 s0, exec_lo, s1
    dd 0xca100122, 0x2a2a0102    ; 00678: v_dual_mov_b32 v42, v34 :: v_dual_mov_b32 v43, v2
    dd 0xca100126, 0x2c2c010a    ; 00680: v_dual_mov_b32 v44, v38 :: v_dual_mov_b32 v45, v10
    dd 0xca100123, 0x08080103    ; 00688: v_dual_mov_b32 v8, v35 :: v_dual_mov_b32 v9, v3
    dd 0xcf208127, 0x00000124, 0x2e00000a    ; 00690: v_dual_mov_b32 v10, v39 :: v_dual_mov_b32 v46, v36
    dd 0xca100104, 0x2f300128    ; 0069c: v_dual_mov_b32 v47, v4 :: v_dual_mov_b32 v48, v40
    dd 0xca10010c, 0x31040125    ; 006a4: v_dual_mov_b32 v49, v12 :: v_dual_mov_b32 v4, v37
    dd 0xca100129, 0x0606010d    ; 006ac: v_dual_mov_b32 v6, v41 :: v_dual_mov_b32 v7, v13
    dd 0xbf8701a4    ; 006b4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e683b0a    ; 006b8: v_mov_b64_e32 v[52:53], v[10:11]
    dd 0x7e643b08    ; 006bc: v_mov_b64_e32 v[50:51], v[8:9]
    dd 0x7e103b06    ; 006c0: v_mov_b64_e32 v[8:9], v[6:7]
    dd 0x7e0c3b04    ; 006c4: v_mov_b64_e32 v[6:7], v[4:5]
    dd 0xbe903000    ; 006c8: s_and_not1_saveexec_b32 s16, s0
    dd 0xbfa501e7    ; 006cc: s_cbranch_execz 487
    dd 0xbe9200ff, 0x00100000    ; 006d0: s_mov_b32 s18, 0x100000
    dd 0xbe910080    ; 006d8: s_mov_b32 s17, 0
    dd 0xbfa00009    ; 006dc: s_branch 9
    dd 0x8c7e007e    ; 006e0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 006e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b00257e    ; 006e8: s_and_b32 s0, exec_lo, s37
    dd 0x91017e13    ; 006ec: s_and_not1_b32 s1, s19, exec_lo
    dd 0x8b027e23    ; 006f0: s_and_b32 s2, s35, exec_lo
    dd 0x8c111100    ; 006f4: s_or_b32 s17, s0, s17
    dd 0x8c130201    ; 006f8: s_or_b32 s19, s1, s2
    dd 0x917e117e    ; 006fc: s_and_not1_b32 exec_lo, exec_lo, s17
    dd 0xbfa501a4    ; 00700: s_cbranch_execz 420
    dd 0x360c44ff, 0x0000ffff    ; 00704: v_and_b32_e32 v6, 0xffff, v34
    dd 0x7c8844ff, 0x80010000    ; 0070c: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v34
    dd 0x360e46ff, 0x0000ffff    ; 00714: v_and_b32_e32 v7, 0xffff, v35
    dd 0xd4440000, 0x020246ff, 0x80010000    ; 0071c: v_cmp_gt_i32_e64 s0, 0x80010000, v35
    dd 0x361048ff, 0x0000ffff    ; 00728: v_and_b32_e32 v8, 0xffff, v36
    dd 0xd4440001, 0x020248ff, 0x80010000    ; 00730: v_cmp_gt_i32_e64 s1, 0x80010000, v36
    dd 0x36124aff, 0x0000ffff    ; 0073c: v_and_b32_e32 v9, 0xffff, v37
    dd 0xd4440002, 0x02024aff, 0x80010000    ; 00744: v_cmp_gt_i32_e64 s2, 0x80010000, v37
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00750: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 0075c: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00768: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00774: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00780: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00784: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00788: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 0078c: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00790: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00794: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00798: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 0079c: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 007a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 007a4: s_and_saveexec_b32 s0, s1
    dd 0xbfa50005    ; 007a8: s_cbranch_execz 5
    dd 0xbedc0044    ; 007ac: s_mov_b32 s92, s68
    dd 0xbf884f9f    ; 007b0: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cb822, 0x00000039    ; 007b4: buffer_load_b128 v[34:37], v57, s[92:95], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 007c0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 007c4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c04ff, 0x0000ffff    ; 007c8: v_and_b32_e32 v6, 0xffff, v2
    dd 0x7c8804ff, 0x80010000    ; 007d0: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v2
    dd 0x360e06ff, 0x0000ffff    ; 007d8: v_and_b32_e32 v7, 0xffff, v3
    dd 0xd4440000, 0x020206ff, 0x80010000    ; 007e0: v_cmp_gt_i32_e64 s0, 0x80010000, v3
    dd 0x361008ff, 0x0000ffff    ; 007ec: v_and_b32_e32 v8, 0xffff, v4
    dd 0xd4440001, 0x020208ff, 0x80010000    ; 007f4: v_cmp_gt_i32_e64 s1, 0x80010000, v4
    dd 0x36120aff, 0x0000ffff    ; 00800: v_and_b32_e32 v9, 0xffff, v5
    dd 0xd4440002, 0x02020aff, 0x80010000    ; 00808: v_cmp_gt_i32_e64 s2, 0x80010000, v5
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00814: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00820: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 0082c: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00838: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00844: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00848: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 0084c: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00850: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00854: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00858: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 0085c: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 00860: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00864: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00868: s_and_saveexec_b32 s0, s1
    dd 0xbfa50007    ; 0086c: s_cbranch_execz 7
    dd 0xbee00046    ; 00870: s_mov_b32 s96, s70
    dd 0xbee2005e    ; 00874: s_mov_b32 s98, s94
    dd 0xbee3005f    ; 00878: s_mov_b32 s99, s95
    dd 0xbf884f9f    ; 0087c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cc002, 0x00000039    ; 00880: buffer_load_b128 v[2:5], v57, s[96:99], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 0088c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00890: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c4cff, 0x0000ffff    ; 00894: v_and_b32_e32 v6, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 0089c: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x360e4eff, 0x0000ffff    ; 008a4: v_and_b32_e32 v7, 0xffff, v39
    dd 0xd4440000, 0x02024eff, 0x80010000    ; 008ac: v_cmp_gt_i32_e64 s0, 0x80010000, v39
    dd 0x361050ff, 0x0000ffff    ; 008b8: v_and_b32_e32 v8, 0xffff, v40
    dd 0xd4440001, 0x020250ff, 0x80010000    ; 008c0: v_cmp_gt_i32_e64 s1, 0x80010000, v40
    dd 0x361252ff, 0x0000ffff    ; 008cc: v_and_b32_e32 v9, 0xffff, v41
    dd 0xd4440002, 0x020252ff, 0x80010000    ; 008d4: v_cmp_gt_i32_e64 s2, 0x80010000, v41
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 008e0: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 008ec: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 008f8: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00904: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00910: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00914: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00918: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 0091c: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00920: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00924: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00928: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 0092c: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00930: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00934: s_and_saveexec_b32 s0, s1
    dd 0xbfa50006    ; 00938: s_cbranch_execz 6
    dd 0xbeca005e    ; 0093c: s_mov_b32 s74, s94
    dd 0xbecb005f    ; 00940: s_mov_b32 s75, s95
    dd 0xbf884f9f    ; 00944: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c9026, 0x00000039    ; 00948: buffer_load_b128 v[38:41], v57, s[72:75], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 00954: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00958: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c14ff, 0x0000ffff    ; 0095c: v_and_b32_e32 v6, 0xffff, v10
    dd 0x7c8814ff, 0x80010000    ; 00964: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v10
    dd 0x360e16ff, 0x0000ffff    ; 0096c: v_and_b32_e32 v7, 0xffff, v11
    dd 0xd4440000, 0x020216ff, 0x80010000    ; 00974: v_cmp_gt_i32_e64 s0, 0x80010000, v11
    dd 0x361018ff, 0x0000ffff    ; 00980: v_and_b32_e32 v8, 0xffff, v12
    dd 0xbea40080    ; 00988: s_mov_b32 s36, 0
    dd 0xd4440001, 0x020218ff, 0x80010000    ; 0098c: v_cmp_gt_i32_e64 s1, 0x80010000, v12
    dd 0x36121aff, 0x0000ffff    ; 00998: v_and_b32_e32 v9, 0xffff, v13
    dd 0xd4440002, 0x02021aff, 0x80010000    ; 009a0: v_cmp_gt_i32_e64 s2, 0x80010000, v13
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 009ac: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 009b8: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 009c4: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 009d0: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 009dc: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 009e0: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 009e4: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 009e8: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 009ec: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 009f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 009f4: s_or_b32 s0, s1, s0
    dd 0x8c000002    ; 009f8: s_or_b32 s0, s2, s0
    dd 0xbf870009    ; 009fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe872000    ; 00a00: s_and_saveexec_b32 s7, s0
    dd 0xbfa5002e    ; 00a04: s_cbranch_execz 46
    dd 0xbee6005e    ; 00a08: s_mov_b32 s102, s94
    dd 0xbee7005f    ; 00a0c: s_mov_b32 s103, s95
    dd 0xbf884f9f    ; 00a10: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cc80a, 0x00000039    ; 00a14: buffer_load_b128 v[10:13], v57, s[100:103], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 00a20: s_wait_loadcnt 0x0
    dd 0x360c14ff, 0x0000ffff    ; 00a24: v_and_b32_e32 v6, 0xffff, v10
    dd 0x360e16ff, 0x0000ffff    ; 00a2c: v_and_b32_e32 v7, 0xffff, v11
    dd 0x361018ff, 0x0000ffff    ; 00a34: v_and_b32_e32 v8, 0xffff, v12
    dd 0x36121aff, 0x0000ffff    ; 00a3c: v_and_b32_e32 v9, 0xffff, v13
    dd 0x7c8814ff, 0x80010000    ; 00a44: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v10
    dd 0xd4440000, 0x020216ff, 0x80010000    ; 00a4c: v_cmp_gt_i32_e64 s0, 0x80010000, v11
    dd 0xd4440001, 0x020218ff, 0x80010000    ; 00a58: v_cmp_gt_i32_e64 s1, 0x80010000, v12
    dd 0xd4440002, 0x02021aff, 0x80010000    ; 00a64: v_cmp_gt_i32_e64 s2, 0x80010000, v13
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00a70: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00a7c: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00a88: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00a94: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00aa0: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00aa4: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00aa8: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00aac: s_or_b32 s2, s2, s6
    dd 0x8c000003    ; 00ab0: s_or_b32 s0, s3, s0
    dd 0xbf870499    ; 00ab4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00ab8: s_or_b32 s0, s1, s0
    dd 0x8c240002    ; 00abc: s_or_b32 s36, s2, s0
    dd 0xbfc50000    ; 00ac0: s_wait_xcnt 0x0
    dd 0x8c7e077e    ; 00ac4: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc00000    ; 00ac8: s_wait_loadcnt 0x0
    dd 0x360c44ff, 0x0000ffff    ; 00acc: v_and_b32_e32 v6, 0xffff, v34
    dd 0x7c8844ff, 0x80010000    ; 00ad4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v34
    dd 0x360e46ff, 0x0000ffff    ; 00adc: v_and_b32_e32 v7, 0xffff, v35
    dd 0xd4440000, 0x020246ff, 0x80010000    ; 00ae4: v_cmp_gt_i32_e64 s0, 0x80010000, v35
    dd 0x361048ff, 0x0000ffff    ; 00af0: v_and_b32_e32 v8, 0xffff, v36
    dd 0xd4440001, 0x020248ff, 0x80010000    ; 00af8: v_cmp_gt_i32_e64 s1, 0x80010000, v36
    dd 0x36124aff, 0x0000ffff    ; 00b04: v_and_b32_e32 v9, 0xffff, v37
    dd 0xd4440002, 0x02024aff, 0x80010000    ; 00b0c: v_cmp_gt_i32_e64 s2, 0x80010000, v37
    dd 0x365404ff, 0x0000ffff    ; 00b18: v_and_b32_e32 v42, 0xffff, v2
    dd 0xd4440003, 0x020204ff, 0x80010000    ; 00b20: v_cmp_gt_i32_e64 s3, 0x80010000, v2
    dd 0x365606ff, 0x0000ffff    ; 00b2c: v_and_b32_e32 v43, 0xffff, v3
    dd 0xbea500c1    ; 00b34: s_mov_b32 s37, -1
    dd 0xd4440004, 0x020206ff, 0x80010000    ; 00b38: v_cmp_gt_i32_e64 s4, 0x80010000, v3
    dd 0x8c237e23    ; 00b44: s_or_b32 s35, s35, exec_lo
    dd 0x365808ff, 0x0000ffff    ; 00b48: v_and_b32_e32 v44, 0xffff, v4
    dd 0xd4440005, 0x020208ff, 0x80010000    ; 00b50: v_cmp_gt_i32_e64 s5, 0x80010000, v4
    dd 0x365a0aff, 0x0000ffff    ; 00b5c: v_and_b32_e32 v45, 0xffff, v5
    dd 0xd4440006, 0x02020aff, 0x80010000    ; 00b64: v_cmp_gt_i32_e64 s6, 0x80010000, v5
    dd 0x365c4cff, 0x0000ffff    ; 00b70: v_and_b32_e32 v46, 0xffff, v38
    dd 0xd4440007, 0x02024cff, 0x80010000    ; 00b78: v_cmp_gt_i32_e64 s7, 0x80010000, v38
    dd 0x365e4eff, 0x0000ffff    ; 00b84: v_and_b32_e32 v47, 0xffff, v39
    dd 0xd4440008, 0x02024eff, 0x80010000    ; 00b8c: v_cmp_gt_i32_e64 s8, 0x80010000, v39
    dd 0x366050ff, 0x0000ffff    ; 00b98: v_and_b32_e32 v48, 0xffff, v40
    dd 0xd4440009, 0x020250ff, 0x80010000    ; 00ba0: v_cmp_gt_i32_e64 s9, 0x80010000, v40
    dd 0x366252ff, 0x0000ffff    ; 00bac: v_and_b32_e32 v49, 0xffff, v41
    dd 0xd444000a, 0x020252ff, 0x80010000    ; 00bb4: v_cmp_gt_i32_e64 s10, 0x80010000, v41
    dd 0xd44a000b, 0x02020cff, 0x00008000    ; 00bc0: v_cmp_eq_u32_e64 s11, 0x8000, v6
    dd 0xd44a000c, 0x02020eff, 0x00008000    ; 00bcc: v_cmp_eq_u32_e64 s12, 0x8000, v7
    dd 0xd44a000d, 0x020210ff, 0x00008000    ; 00bd8: v_cmp_eq_u32_e64 s13, 0x8000, v8
    dd 0xd44a000e, 0x020212ff, 0x00008000    ; 00be4: v_cmp_eq_u32_e64 s14, 0x8000, v9
    dd 0xd44a000f, 0x020254ff, 0x00008000    ; 00bf0: v_cmp_eq_u32_e64 s15, 0x8000, v42
    dd 0x8c0b0b6a    ; 00bfc: s_or_b32 s11, vcc_lo, s11
    dd 0x8c000c00    ; 00c00: s_or_b32 s0, s0, s12
    dd 0x8c010d01    ; 00c04: s_or_b32 s1, s1, s13
    dd 0x8c020e02    ; 00c08: s_or_b32 s2, s2, s14
    dd 0x8c030f03    ; 00c0c: s_or_b32 s3, s3, s15
    dd 0x8c000b00    ; 00c10: s_or_b32 s0, s0, s11
    dd 0x7c9456ff, 0x00008000    ; 00c14: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v43
    dd 0x8c010001    ; 00c1c: s_or_b32 s1, s1, s0
    dd 0xd44a0000, 0x020258ff, 0x00008000    ; 00c20: v_cmp_eq_u32_e64 s0, 0x8000, v44
    dd 0x8c020102    ; 00c2c: s_or_b32 s2, s2, s1
    dd 0xd44a0001, 0x02025aff, 0x00008000    ; 00c30: v_cmp_eq_u32_e64 s1, 0x8000, v45
    dd 0x8c046a04    ; 00c3c: s_or_b32 s4, s4, vcc_lo
    dd 0x7c945cff, 0x00008000    ; 00c40: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v46
    dd 0x8c000005    ; 00c48: s_or_b32 s0, s5, s0
    dd 0x8c030304    ; 00c4c: s_or_b32 s3, s4, s3
    dd 0x8c010106    ; 00c50: s_or_b32 s1, s6, s1
    dd 0x8c000300    ; 00c54: s_or_b32 s0, s0, s3
    dd 0x8c036a07    ; 00c58: s_or_b32 s3, s7, vcc_lo
    dd 0x8c000001    ; 00c5c: s_or_b32 s0, s1, s0
    dd 0x7c945eff, 0x00008000    ; 00c60: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c020002    ; 00c68: s_or_b32 s2, s2, s0
    dd 0xd44a0000, 0x020260ff, 0x00008000    ; 00c6c: v_cmp_eq_u32_e64 s0, 0x8000, v48
    dd 0xd44a0001, 0x020262ff, 0x00008000    ; 00c78: v_cmp_eq_u32_e64 s1, 0x8000, v49
    dd 0x8c046a08    ; 00c84: s_or_b32 s4, s8, vcc_lo
    dd 0x8c000009    ; 00c88: s_or_b32 s0, s9, s0
    dd 0x8c01010a    ; 00c8c: s_or_b32 s1, s10, s1
    dd 0x8c030304    ; 00c90: s_or_b32 s3, s4, s3
    dd 0xbf870499    ; 00c94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000300    ; 00c98: s_or_b32 s0, s0, s3
    dd 0x8c000001    ; 00c9c: s_or_b32 s0, s1, s0
    dd 0xbf870499    ; 00ca0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000002    ; 00ca4: s_or_b32 s0, s2, s0
    dd 0x8c012400    ; 00ca8: s_or_b32 s1, s0, s36
    dd 0xbf870009    ; 00cac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00cb0: s_and_saveexec_b32 s0, s1
    dd 0xbfa5fe8a    ; 00cb4: s_cbranch_execz 65162
    dd 0x8112c112    ; 00cb8: s_add_co_i32 s18, s18, -1
    dd 0xbf870009    ; 00cbc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068012    ; 00cc0: s_cmp_eq_u32 s18, 0
    dd 0x980180c1    ; 00cc4: s_cselect_b32 s1, -1, 0
    dd 0x91237e23    ; 00cc8: s_and_not1_b32 s35, s35, exec_lo
    dd 0x92257e01    ; 00ccc: s_or_not1_b32 s37, s1, exec_lo
    dd 0xbfa0fe83    ; 00cd0: s_branch 65155
    dd 0xbfc00004    ; 00cd4: s_wait_loadcnt 0x4
    dd 0xcf455081, 0x00010081, 0x01000102    ; 00cd8: v_dual_lshlrev_b32 v2, 1, v1 :: v_dual_lshrrev_b32 v1, 1, v1
    dd 0xbfc70000    ; 00ce4: s_wait_kmcnt 0x0
    dd 0xbe800039    ; 00ce8: s_mov_b32 s0, s57
    dd 0x7e2e0280    ; 00cec: v_mov_b32_e32 v23, 0
    dd 0xbf870002    ; 00cf0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6350006, 0x0409fe6a, 0x00001020    ; 00cf4: v_mad_u32 v6, vcc_lo, 0x1020, v2
    dd 0xbe810039    ; 00d00: s_mov_b32 s1, s57
    dd 0x7e300280    ; 00d04: v_mov_b32_e32 v24, 0
    dd 0x8b048642    ; 00d08: s_and_b32 s4, s66, 6
    dd 0xbe820039    ; 00d0c: s_mov_b32 s2, s57
    dd 0x7e320280    ; 00d10: v_mov_b32_e32 v25, 0
    dd 0x84058242    ; 00d14: s_lshl_b32 s5, s66, 2
    dd 0xbe830039    ; 00d18: s_mov_b32 s3, s57
    dd 0x84048204    ; 00d1c: s_lshl_b32 s4, s4, 2
    dd 0x7e2c0337    ; 00d20: v_mov_b32_e32 v22, v55
    dd 0xd60b0007, 0x00114901    ; 00d24: v_mad_u32_u24 v7, v1, 36, s4
    dd 0x8c048405    ; 00d2c: s_or_b32 s4, s5, 4
    dd 0x7e083a02    ; 00d30: v_mov_b64_e32 v[4:5], s[2:3]
    dd 0x7e043a00    ; 00d34: v_mov_b64_e32 v[2:3], s[0:1]
    dd 0xd60b0001, 0x00114901    ; 00d38: v_mad_u32_u24 v1, v1, 36, s4
    dd 0xbf881f9f    ; 00d40: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c2400, 0x00000206    ; 00d44: ds_store_b128 v6, v[2:5] offset:9216
    dd 0xdb7c2800, 0x00000206    ; 00d4c: ds_store_b128 v6, v[2:5] offset:10240
    dd 0xdb7c2c00, 0x00000206    ; 00d54: ds_store_b128 v6, v[2:5] offset:11264
    dd 0xdb7c3000, 0x00000206    ; 00d5c: ds_store_b128 v6, v[2:5] offset:12288
    dd 0xbf880f9f    ; 00d64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001701    ; 00d68: ds_store_b32 v1, v23
    dd 0xd8380900, 0x00171707    ; 00d70: ds_store_2addr_b32 v7, v23, v23 offset1:9
    dd 0xd8381209, 0x00171701    ; 00d78: ds_store_2addr_b32 v1, v23, v23 offset0:9 offset1:18
    dd 0xd8381b12, 0x00171707    ; 00d80: ds_store_2addr_b32 v7, v23, v23 offset0:18 offset1:27
    dd 0xd834006c, 0x00001701    ; 00d88: ds_store_b32 v1, v23 offset:108
    dd 0xbfa004ad    ; 00d90: s_branch 1197
    dd 0x8c7e117e    ; 00d94: s_or_b32 exec_lo, exec_lo, s17
    dd 0x8d00c113    ; 00d98: s_xor_b32 s0, s19, -1
    dd 0xbf870499    ; 00d9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe812000    ; 00da0: s_and_saveexec_b32 s1, s0
    dd 0x8d00017e    ; 00da4: s_xor_b32 s0, exec_lo, s1
    dd 0xbfa50018    ; 00da8: s_cbranch_execz 24
    dd 0xca100122, 0x2a2a0102    ; 00dac: v_dual_mov_b32 v42, v34 :: v_dual_mov_b32 v43, v2
    dd 0xca100126, 0x2c2c010a    ; 00db4: v_dual_mov_b32 v44, v38 :: v_dual_mov_b32 v45, v10
    dd 0xca100123, 0x32320103    ; 00dbc: v_dual_mov_b32 v50, v35 :: v_dual_mov_b32 v51, v3
    dd 0xca100127, 0x3434010b    ; 00dc4: v_dual_mov_b32 v52, v39 :: v_dual_mov_b32 v53, v11
    dd 0xca100124, 0x2e2e0104    ; 00dcc: v_dual_mov_b32 v46, v36 :: v_dual_mov_b32 v47, v4
    dd 0xca100128, 0x3030010c    ; 00dd4: v_dual_mov_b32 v48, v40 :: v_dual_mov_b32 v49, v12
    dd 0xca100125, 0x06060105    ; 00ddc: v_dual_mov_b32 v6, v37 :: v_dual_mov_b32 v7, v5
    dd 0xca100129, 0x0808010d    ; 00de4: v_dual_mov_b32 v8, v41 :: v_dual_mov_b32 v9, v13
    dd 0x8b6a687e    ; 00dec: s_and_b32 vcc_lo, exec_lo, s104
    dd 0xbfa40006    ; 00df0: s_cbranch_vccnz 6
    dd 0xca100080, 0x3a3a0081    ; 00df4: v_dual_mov_b32 v58, 0 :: v_dual_mov_b32 v59, 1
    dd 0xbf880f9f    ; 00dfc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06801c, 0x1d8c0000, 0x0000003a    ; 00e00: global_store_b32 v58, v59, s[28:29] scope:SCOPE_SYS
    dd 0xbfc50000    ; 00e0c: s_wait_xcnt 0x0
    dd 0xbe803000    ; 00e10: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50014    ; 00e14: s_cbranch_execz 20
    dd 0xca100122, 0x2a2a0102    ; 00e18: v_dual_mov_b32 v42, v34 :: v_dual_mov_b32 v43, v2
    dd 0xca100126, 0x2c2c010a    ; 00e20: v_dual_mov_b32 v44, v38 :: v_dual_mov_b32 v45, v10
    dd 0xca100123, 0x08080103    ; 00e28: v_dual_mov_b32 v8, v35 :: v_dual_mov_b32 v9, v3
    dd 0xcf208127, 0x00000124, 0x2e00000a    ; 00e30: v_dual_mov_b32 v10, v39 :: v_dual_mov_b32 v46, v36
    dd 0xca100104, 0x2f300128    ; 00e3c: v_dual_mov_b32 v47, v4 :: v_dual_mov_b32 v48, v40
    dd 0xca10010c, 0x31040125    ; 00e44: v_dual_mov_b32 v49, v12 :: v_dual_mov_b32 v4, v37
    dd 0xca100129, 0x0606010d    ; 00e4c: v_dual_mov_b32 v6, v41 :: v_dual_mov_b32 v7, v13
    dd 0xbf8701a4    ; 00e54: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e683b0a    ; 00e58: v_mov_b64_e32 v[52:53], v[10:11]
    dd 0x7e643b08    ; 00e5c: v_mov_b64_e32 v[50:51], v[8:9]
    dd 0x7e103b06    ; 00e60: v_mov_b64_e32 v[8:9], v[6:7]
    dd 0x7e0c3b04    ; 00e64: v_mov_b64_e32 v[6:7], v[4:5]
    dd 0x8c7e007e    ; 00e68: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 00e6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e107e    ; 00e70: s_or_b32 exec_lo, exec_lo, s16
    dd 0x328e0281    ; 00e74: v_lshrrev_b32_e32 v71, 1, v1
    dd 0xcc3d1002, 0x1a01e52a    ; 00e78: v_fma_mix_f32_bf16 v2, v42, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1a01e52a    ; 00e80: v_fma_mix_f32_bf16 v3, v42, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1a01e532    ; 00e88: v_fma_mix_f32_bf16 v4, v50, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1a01e532    ; 00e90: v_fma_mix_f32_bf16 v5, v50, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1a01e52e    ; 00e98: v_fma_mix_f32_bf16 v10, v46, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1a01e52e    ; 00ea0: v_fma_mix_f32_bf16 v11, v46, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1a01e506    ; 00ea8: v_fma_mix_f32_bf16 v12, v6, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1a01e506    ; 00eb0: v_fma_mix_f32_bf16 v6, v6, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e52b    ; 00eb8: v_fma_mix_f32_bf16 v2, v43, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c0de52b    ; 00ec0: v_fma_mix_f32_bf16 v3, v43, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e533    ; 00ec8: v_fma_mix_f32_bf16 v4, v51, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c15e533    ; 00ed0: v_fma_mix_f32_bf16 v5, v51, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c29e52f    ; 00ed8: v_fma_mix_f32_bf16 v10, v47, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1c2de52f    ; 00ee0: v_fma_mix_f32_bf16 v11, v47, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1c31e507    ; 00ee8: v_fma_mix_f32_bf16 v12, v7, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c19e507    ; 00ef0: v_fma_mix_f32_bf16 v6, v7, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e52c    ; 00ef8: v_fma_mix_f32_bf16 v2, v44, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c0de52c    ; 00f00: v_fma_mix_f32_bf16 v3, v44, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e534    ; 00f08: v_fma_mix_f32_bf16 v4, v52, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c15e534    ; 00f10: v_fma_mix_f32_bf16 v5, v52, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c29e530    ; 00f18: v_fma_mix_f32_bf16 v7, v48, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbedc0044    ; 00f20: s_mov_b32 s92, s68
    dd 0xcc3d180a, 0x1c2de530    ; 00f24: v_fma_mix_f32_bf16 v10, v48, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee00046    ; 00f2c: s_mov_b32 s96, s70
    dd 0xcc3d100b, 0x1c31e508    ; 00f30: v_fma_mix_f32_bf16 v11, v8, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbee2005e    ; 00f38: s_mov_b32 s98, s94
    dd 0xcc3d1806, 0x1c19e508    ; 00f3c: v_fma_mix_f32_bf16 v6, v8, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee3005f    ; 00f44: s_mov_b32 s99, s95
    dd 0xcc3d1008, 0x1c09e52d    ; 00f48: v_fma_mix_f32_bf16 v8, v45, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbeca005e    ; 00f50: s_mov_b32 s74, s94
    dd 0xcc3d1803, 0x1c0de52d    ; 00f54: v_fma_mix_f32_bf16 v3, v45, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbecb005f    ; 00f5c: s_mov_b32 s75, s95
    dd 0xcc3d1004, 0x1c11e535    ; 00f60: v_fma_mix_f32_bf16 v4, v53, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbee6005e    ; 00f68: s_mov_b32 s102, s94
    dd 0xcc3d1805, 0x1c15e535    ; 00f6c: v_fma_mix_f32_bf16 v5, v53, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee7005f    ; 00f74: s_mov_b32 s103, s95
    dd 0xcc3d1049, 0x1c1de531    ; 00f78: v_fma_mix_f32_bf16 v73, v49, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8400ff, 0x80008000    ; 00f80: s_mov_b32 s4, 0x80008000
    dd 0xcc3d1856, 0x1c29e531    ; 00f88: v_fma_mix_f32_bf16 v86, v49, 1.0, v10 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe850004    ; 00f90: s_mov_b32 s5, s4
    dd 0xbe810080    ; 00f94: s_mov_b32 s1, 0
    dd 0xbe860004    ; 00f98: s_mov_b32 s6, s4
    dd 0xcc3d105c, 0x1c2de509    ; 00f9c: v_fma_mix_f32_bf16 v92, v9, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0x8b028642    ; 00fa4: s_and_b32 s2, s66, 6
    dd 0xbe870004    ; 00fa8: s_mov_b32 s7, s4
    dd 0xcc3d185d, 0x1c19e509    ; 00fac: v_fma_mix_f32_bf16 v93, v9, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x84008242    ; 00fb4: s_lshl_b32 s0, s66, 2
    dd 0x7e583a06    ; 00fb8: v_mov_b64_e32 v[44:45], s[6:7]
    dd 0x7e543a04    ; 00fbc: v_mov_b64_e32 v[42:43], s[4:5]
    dd 0xbf880f9f    ; 00fc0: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408cb82a, 0x00000039    ; 00fc4: buffer_store_b128 v[42:45], v57, s[92:95], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408cc02a, 0x00000039    ; 00fd0: buffer_store_b128 v[42:45], v57, s[96:99], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c902a, 0x00000039    ; 00fdc: buffer_store_b128 v[42:45], v57, s[72:75], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408cc82a, 0x00000039    ; 00fe8: buffer_store_b128 v[42:45], v57, s[100:103], null offen scope:SCOPE_SYS
    dd 0xd6100007, 0x02052108    ; 00ff4: v_bfe_u32 v7, v8, 16, 1
    dd 0xd6100009, 0x02052103    ; 00ffc: v_bfe_u32 v9, v3, 16, 1
    dd 0xbfc00000    ; 01004: s_wait_loadcnt 0x0
    dd 0x30043c90    ; 01008: v_lshlrev_b32_e32 v2, 16, v30
    dd 0x300c3490    ; 0100c: v_lshlrev_b32_e32 v6, 16, v26
    dd 0x30142c90    ; 01010: v_lshlrev_b32_e32 v10, 16, v22
    dd 0x30501c90    ; 01014: v_lshlrev_b32_e32 v40, 16, v14
    dd 0x363c3cff, 0xffff0000    ; 01018: v_and_b32_e32 v30, 0xffff0000, v30
    dd 0x363434ff, 0xffff0000    ; 01020: v_and_b32_e32 v26, 0xffff0000, v26
    dd 0x362c2cff, 0xffff0000    ; 01028: v_and_b32_e32 v22, 0xffff0000, v22
    dd 0x361c1cff, 0xffff0000    ; 01030: v_and_b32_e32 v14, 0xffff0000, v14
    dd 0xd610000b, 0x02052104    ; 01038: v_bfe_u32 v11, v4, 16, 1
    dd 0xd610000c, 0x02052105    ; 01040: v_bfe_u32 v12, v5, 16, 1
    dd 0x305c3e90    ; 01048: v_lshlrev_b32_e32 v46, 16, v31
    dd 0x30603690    ; 0104c: v_lshlrev_b32_e32 v48, 16, v27
    dd 0x30642e90    ; 01050: v_lshlrev_b32_e32 v50, 16, v23
    dd 0x30681e90    ; 01054: v_lshlrev_b32_e32 v52, 16, v15
    dd 0xbf88ff83    ; 01058: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36743eff, 0xffff0000    ; 0105c: v_and_b32_e32 v58, 0xffff0000, v31
    dd 0x367836ff, 0xffff0000    ; 01064: v_and_b32_e32 v60, 0xffff0000, v27
    dd 0x367c2eff, 0xffff0000    ; 0106c: v_and_b32_e32 v62, 0xffff0000, v23
    dd 0x36801eff, 0xffff0000    ; 01074: v_and_b32_e32 v64, 0xffff0000, v15
    dd 0xd6550007, 0x03fe0f08, 0x00007fff    ; 0107c: v_add3_u32 v7, v8, v7, 0x7fff
    dd 0xd6550003, 0x03fe1303, 0x00007fff    ; 01088: v_add3_u32 v3, v3, v9, 0x7fff
    dd 0xd6550008, 0x03fe1704, 0x00007fff    ; 01094: v_add3_u32 v8, v4, v11, 0x7fff
    dd 0xd6550009, 0x03fe1905, 0x00007fff    ; 010a0: v_add3_u32 v9, v5, v12, 0x7fff
    dd 0x7e083a56    ; 010ac: v_mov_b64_e32 v[4:5], s[86:87]
    dd 0x36840eff, 0xffff0000    ; 010b0: v_and_b32_e32 v66, 0xffff0000, v7
    dd 0x368806ff, 0xffff0000    ; 010b8: v_and_b32_e32 v68, 0xffff0000, v3
    dd 0x368c10ff, 0xffff0000    ; 010c0: v_and_b32_e32 v70, 0xffff0000, v8
    dd 0x369012ff, 0xffff0000    ; 010c8: v_and_b32_e32 v72, 0xffff0000, v9
    dd 0xcc28404a, 0x0a025104    ; 010d0: v_pk_mul_f32 v[74:75], v[4:5], v[40:41] op_sel_hi:[1,0]
    dd 0xbfc50000    ; 010d8: s_wait_xcnt 0x0
    dd 0xcc28402a, 0x0a021d04    ; 010dc: v_pk_mul_f32 v[42:43], v[4:5], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a026904    ; 010e4: v_pk_mul_f32 v[44:45], v[4:5], v[52:53] op_sel_hi:[1,0]
    dd 0xcc28404c, 0x0a028104    ; 010ec: v_pk_mul_f32 v[76:77], v[4:5], v[64:65] op_sel_hi:[1,0]
    dd 0x7e483a54    ; 010f4: v_mov_b64_e32 v[36:37], s[84:85]
    dd 0x7e103a5a    ; 010f8: v_mov_b64_e32 v[8:9], s[90:91]
    dd 0x7e4c3a58    ; 010fc: v_mov_b64_e32 v[38:39], s[88:89]
    dd 0x7e183a16    ; 01100: v_mov_b64_e32 v[12:13], s[22:23]
    dd 0x7e443a14    ; 01104: v_mov_b64_e32 v[34:35], s[20:21]
    dd 0xcc284028, 0x0a025124    ; 01108: v_pk_mul_f32 v[40:41], v[36:37], v[40:41] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a021d24    ; 01110: v_pk_mul_f32 v[14:15], v[36:37], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28404e, 0x0a021526    ; 01118: v_pk_mul_f32 v[78:79], v[38:39], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284050, 0x0a022d26    ; 01120: v_pk_mul_f32 v[80:81], v[38:39], v[22:23] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a021508    ; 01128: v_pk_mul_f32 v[10:11], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284052, 0x0a020d22    ; 01130: v_pk_mul_f32 v[82:83], v[34:35], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284054, 0x0a023522    ; 01138: v_pk_mul_f32 v[84:85], v[34:35], v[26:27] op_sel_hi:[1,0]
    dd 0xcc284016, 0x0a022d08    ; 01140: v_pk_mul_f32 v[22:23], v[8:9], v[22:23] op_sel_hi:[1,0]
    dd 0xcc29400e, 0x1a02a10e    ; 01148: v_pk_add_f32 v[14:15], v[14:15], v[80:81]
    dd 0xcc294028, 0x1a029d28    ; 01150: v_pk_add_f32 v[40:41], v[40:41], v[78:79]
    dd 0xcc284006, 0x0a020d0c    ; 01158: v_pk_mul_f32 v[6:7], v[12:13], v[6:7] op_sel_hi:[1,0]
    dd 0xcc29400a, 0x1a02154a    ; 01160: v_pk_add_f32 v[10:11], v[74:75], v[10:11]
    dd 0xcc294016, 0x1a022d2a    ; 01168: v_pk_add_f32 v[22:23], v[42:43], v[22:23]
    dd 0xcc28401a, 0x0a02350c    ; 01170: v_pk_mul_f32 v[26:27], v[12:13], v[26:27] op_sel_hi:[1,0]
    dd 0xcc29404a, 0x1a025152    ; 01178: v_pk_add_f32 v[74:75], v[82:83], v[40:41]
    dd 0xcc29400e, 0x1a021d54    ; 01180: v_pk_add_f32 v[14:15], v[84:85], v[14:15]
    dd 0xcc294006, 0x1a021506    ; 01188: v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    dd 0xcc28400a, 0x0a026924    ; 01190: v_pk_mul_f32 v[10:11], v[36:37], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294016, 0x1a022d1a    ; 01198: v_pk_add_f32 v[22:23], v[26:27], v[22:23]
    dd 0xcc28401a, 0x0a026508    ; 011a0: v_pk_mul_f32 v[26:27], v[8:9], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a026526    ; 011a8: v_pk_mul_f32 v[40:41], v[38:39], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a02610c    ; 011b0: v_pk_mul_f32 v[50:51], v[12:13], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a026122    ; 011b8: v_pk_mul_f32 v[48:49], v[34:35], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a028124    ; 011c0: v_pk_mul_f32 v[52:53], v[36:37], v[64:65] op_sel_hi:[1,0]
    dd 0xcc29401a, 0x1a02352c    ; 011c8: v_pk_add_f32 v[26:27], v[44:45], v[26:27]
    dd 0xcc29400a, 0x1a02510a    ; 011d0: v_pk_add_f32 v[10:11], v[10:11], v[40:41]
    dd 0xcc284028, 0x0a027d26    ; 011d8: v_pk_mul_f32 v[40:41], v[38:39], v[62:63] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a027d08    ; 011e0: v_pk_mul_f32 v[62:63], v[8:9], v[62:63] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a02790c    ; 011e8: v_pk_mul_f32 v[64:65], v[12:13], v[60:61] op_sel_hi:[1,0]
    dd 0xcc29401a, 0x1a023532    ; 011f0: v_pk_add_f32 v[26:27], v[50:51], v[26:27]
    dd 0xcc29400a, 0x1a021530    ; 011f8: v_pk_add_f32 v[10:11], v[48:49], v[10:11]
    dd 0xcc294030, 0x1a025134    ; 01200: v_pk_add_f32 v[48:49], v[52:53], v[40:41]
    dd 0xcc294032, 0x1a027d4c    ; 01208: v_pk_add_f32 v[50:51], v[76:77], v[62:63]
    dd 0xcc284034, 0x0a027922    ; 01210: v_pk_mul_f32 v[52:53], v[34:35], v[60:61] op_sel_hi:[1,0]
    dd 0x7e783a1a    ; 01218: v_mov_b64_e32 v[60:61], s[26:27]
    dd 0x7e7c3a18    ; 0121c: v_mov_b64_e32 v[62:63], s[24:25]
    dd 0x7e503a50    ; 01220: v_mov_b64_e32 v[40:41], s[80:81]
    dd 0xcc294032, 0x1a026540    ; 01224: v_pk_add_f32 v[50:51], v[64:65], v[50:51]
    dd 0xcc294030, 0x1a026134    ; 0122c: v_pk_add_f32 v[48:49], v[52:53], v[48:49]
    dd 0xcc284034, 0x0a02053c    ; 01234: v_pk_mul_f32 v[52:53], v[60:61], v[2:3] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a02053e    ; 0123c: v_pk_mul_f32 v[2:3], v[62:63], v[2:3] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a023d3e    ; 01244: v_pk_mul_f32 v[64:65], v[62:63], v[30:31] op_sel_hi:[1,0]
    dd 0xcc28404c, 0x0a028528    ; 0124c: v_pk_mul_f32 v[76:77], v[40:41], v[66:67] op_sel_hi:[1,0]
    dd 0xcc28404e, 0x0a028928    ; 01254: v_pk_mul_f32 v[78:79], v[40:41], v[68:69] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a023d3c    ; 0125c: v_pk_mul_f32 v[30:31], v[60:61], v[30:31] op_sel_hi:[1,0]
    dd 0xcc294002, 0x1a029502    ; 01264: v_pk_add_f32 v[2:3], v[2:3], v[74:75]
    dd 0xcc29400e, 0x1a021d40    ; 0126c: v_pk_add_f32 v[14:15], v[64:65], v[14:15]
    dd 0xcc294034, 0x1a020d34    ; 01274: v_pk_add_f32 v[52:53], v[52:53], v[6:7]
    dd 0xcc284006, 0x0a025d3c    ; 0127c: v_pk_mul_f32 v[6:7], v[60:61], v[46:47] op_sel_hi:[1,0]
    dd 0xcc294016, 0x1a022d1e    ; 01284: v_pk_add_f32 v[22:23], v[30:31], v[22:23]
    dd 0xcc294002, 0x1a029902    ; 0128c: v_pk_add_f32 v[2:3], v[2:3], v[76:77]
    dd 0xcc29400e, 0x1a029d0e    ; 01294: v_pk_add_f32 v[14:15], v[14:15], v[78:79]
    dd 0xcc28401e, 0x0a025d3e    ; 0129c: v_pk_mul_f32 v[30:31], v[62:63], v[46:47] op_sel_hi:[1,0]
    dd 0xcc29402e, 0x1a023506    ; 012a4: v_pk_add_f32 v[46:47], v[6:7], v[26:27]
    dd 0xcc284006, 0x0a028d28    ; 012ac: v_pk_mul_f32 v[6:7], v[40:41], v[70:71] op_sel_hi:[1,0]
    dd 0xd610001a, 0x02052102    ; 012b4: v_bfe_u32 v26, v2, 16, 1
    dd 0xd610001b, 0x02052103    ; 012bc: v_bfe_u32 v27, v3, 16, 1
    dd 0xd610003b, 0x0205210f    ; 012c4: v_bfe_u32 v59, v15, 16, 1
    dd 0xd6100040, 0x0205210e    ; 012cc: v_bfe_u32 v64, v14, 16, 1
    dd 0xcc29400a, 0x1a02151e    ; 012d4: v_pk_add_f32 v[10:11], v[30:31], v[10:11]
    dd 0xd6550002, 0x03fe3502, 0x00007fff    ; 012dc: v_add3_u32 v2, v2, v26, 0x7fff
    dd 0xd6550003, 0x03fe3703, 0x00007fff    ; 012e8: v_add3_u32 v3, v3, v27, 0x7fff
    dd 0xd655001a, 0x03fe770f, 0x00007fff    ; 012f4: v_add3_u32 v26, v15, v59, 0x7fff
    dd 0xd655001b, 0x03fe810e, 0x00007fff    ; 01300: v_add3_u32 v27, v14, v64, 0x7fff
    dd 0xcc29400a, 0x1a020d0a    ; 0130c: v_pk_add_f32 v[10:11], v[10:11], v[6:7]
    dd 0xcc3d1806, 0x9a020502    ; 01314: v_fma_mix_f32_bf16 v6, v2, v2, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x9a020703    ; 0131c: v_fma_mix_f32_bf16 v7, v3, v3, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d181e, 0x9a02351a    ; 01324: v_fma_mix_f32_bf16 v30, v26, v26, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d181f, 0x9a02371b    ; 0132c: v_fma_mix_f32_bf16 v31, v27, v27, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8300ff, 0xffff0000    ; 01334: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 0133c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0f40033b    ; 01340: v_dual_lshrrev_b32 v59, 16, v2 :: v_dual_bitop2_b32 v15, s3, v3 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 0134c: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x00030003, 0x0e400202    ; 01354: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v14, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01360: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 01368: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf112106, 0x001f0003, 0x41401a03    ; 0136c: v_dual_add_f32 v3, v6, v31 :: v_dual_bitop2_b32 v65, s3, v26 bitop3:0x40
    dd 0x368036ff, 0xffff0000    ; 01378: v_and_b32_e32 v64, 0xffff0000, v27
    dd 0xd610001a, 0x0205210a    ; 01380: v_bfe_u32 v26, v10, 16, 1
    dd 0xd610001b, 0x0205210b    ; 01388: v_bfe_u32 v27, v11, 16, 1
    dd 0xcf112107, 0x00030141, 0x02540203    ; 01390: v_dual_add_f32 v3, v7, v3 :: v_dual_bitop2_b32 v2, v65, v2 bitop3:0x54
    dd 0xbf870214    ; 0139c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x380c7740    ; 013a0: v_or_b32_e32 v6, v64, v59
    dd 0xd6550007, 0x03fe350a, 0x00007fff    ; 013a4: v_add3_u32 v7, v10, v26, 0x7fff
    dd 0xbf870214    ; 013b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd655001f, 0x03fe370b, 0x00007fff    ; 013b4: v_add3_u32 v31, v11, v27, 0x7fff
    dd 0x0606071e    ; 013c0: v_add_f32_e32 v3, v30, v3
    dd 0xcc28400a, 0x0a02753e    ; 013c4: v_pk_mul_f32 v[10:11], v[62:63], v[58:59] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a02753c    ; 013cc: v_pk_mul_f32 v[26:27], v[60:61], v[58:59] op_sel_hi:[1,0]
    dd 0xbe8300ff, 0xffff0000    ; 013d4: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 013dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x3a40074c    ; 013e0: v_dual_lshrrev_b32 v76, 16, v7 :: v_dual_bitop2_b32 v58, s3, v7 bitop3:0x40
    dd 0x36763eff, 0xffff0000    ; 013ec: v_and_b32_e32 v59, 0xffff0000, v31
    dd 0xcc3d184d, 0x9a020f07    ; 013f4: v_fma_mix_f32_bf16 v77, v7, v7, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x329c3e90    ; 013fc: v_lshrrev_b32_e32 v78, 16, v31
    dd 0xcc3d184f, 0x9a023f1f    ; 01400: v_fma_mix_f32_bf16 v79, v31, v31, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc294032, 0x1a02651a    ; 01408: v_pk_add_f32 v[50:51], v[26:27], v[50:51]
    dd 0xcc29400a, 0x1a02610a    ; 01410: v_pk_add_f32 v[10:11], v[10:11], v[48:49]
    dd 0xcc284030, 0x0a029128    ; 01418: v_pk_mul_f32 v[48:49], v[40:41], v[72:73] op_sel_hi:[1,0]
    dd 0x7e943a52    ; 01420: v_mov_b64_e32 v[74:75], s[82:83]
    dd 0x7e343a4e    ; 01424: v_mov_b64_e32 v[26:27], s[78:79]
    dd 0x7e3c3a4c    ; 01428: v_mov_b64_e32 v[30:31], s[76:77]
    dd 0x84028202    ; 0142c: s_lshl_b32 s2, s2, 2
    dd 0xcc294030, 0x1a02610a    ; 01430: v_pk_add_f32 v[48:49], v[10:11], v[48:49]
    dd 0xd60b0064, 0x00094947    ; 01438: v_mad_u32_u24 v100, v71, 36, s2
    dd 0xcc28400a, 0x0a02894a    ; 01440: v_pk_mul_f32 v[10:11], v[74:75], v[68:69] op_sel_hi:[1,0]
    dd 0xbf870004    ; 01448: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284044, 0x1a021d1e    ; 0144c: v_pk_mul_f32 v[68:69], v[30:31], v[14:15]
    dd 0xcc28403a, 0x1a02751e    ; 01454: v_pk_mul_f32 v[58:59], v[30:31], v[58:59]
    dd 0xcc28400e, 0x0a02854a    ; 0145c: v_pk_mul_f32 v[14:15], v[74:75], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284040, 0x1a02811e    ; 01464: v_pk_mul_f32 v[64:65], v[30:31], v[64:65]
    dd 0xcc29400a, 0x1a021516    ; 0146c: v_pk_add_f32 v[10:11], v[22:23], v[10:11]
    dd 0xcc284016, 0x0a028d4a    ; 01474: v_pk_mul_f32 v[22:23], v[74:75], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284042, 0x0a02914a    ; 0147c: v_pk_mul_f32 v[66:67], v[74:75], v[72:73] op_sel_hi:[1,0]
    dd 0xcc29400e, 0x1a021d34    ; 01484: v_pk_add_f32 v[14:15], v[52:53], v[14:15]
    dd 0xd6100007, 0x02052131    ; 0148c: v_bfe_u32 v7, v49, 16, 1
    dd 0xd6100034, 0x0205210b    ; 01494: v_bfe_u32 v52, v11, 16, 1
    dd 0xd6100035, 0x0205210a    ; 0149c: v_bfe_u32 v53, v10, 16, 1
    dd 0xcc294016, 0x1a022d2e    ; 014a4: v_pk_add_f32 v[22:23], v[46:47], v[22:23]
    dd 0xd610002e, 0x0205210f    ; 014ac: v_bfe_u32 v46, v15, 16, 1
    dd 0xd610002f, 0x0205210e    ; 014b4: v_bfe_u32 v47, v14, 16, 1
    dd 0xd655000b, 0x03fe690b, 0x00007fff    ; 014bc: v_add3_u32 v11, v11, v52, 0x7fff
    dd 0xd6550034, 0x03fe6b0a, 0x00007fff    ; 014c8: v_add3_u32 v52, v10, v53, 0x7fff
    dd 0xd6100046, 0x02052117    ; 014d4: v_bfe_u32 v70, v23, 16, 1
    dd 0xd655000f, 0x03fe5d0f, 0x00007fff    ; 014dc: v_add3_u32 v15, v15, v46, 0x7fff
    dd 0xd655000e, 0x03fe5f0e, 0x00007fff    ; 014e8: v_add3_u32 v14, v14, v47, 0x7fff
    dd 0xcc3d1848, 0x9a02170b    ; 014f4: v_fma_mix_f32_bf16 v72, v11, v11, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1850, 0x9a026934    ; 014fc: v_fma_mix_f32_bf16 v80, v52, v52, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x365e16ff, 0xffff0000    ; 01504: v_and_b32_e32 v47, 0xffff0000, v11
    dd 0xcc3d1851, 0x9a021f0f    ; 0150c: v_fma_mix_f32_bf16 v81, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x9a021d0e    ; 01514: v_fma_mix_f32_bf16 v46, v14, v14, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x36161eff, 0xffff0000    ; 0151c: v_and_b32_e32 v11, 0xffff0000, v15
    dd 0x36141cff, 0xffff0000    ; 01524: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xcf555090, 0x000e0090, 0x0f000f0e    ; 0152c: v_dual_lshrrev_b32 v14, 16, v14 :: v_dual_lshrrev_b32 v15, 16, v15
    dd 0xbe8200ff, 0xffff0000    ; 01538: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 01540: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf11212e, 0x00030002, 0x2e403403    ; 01544: v_dual_add_f32 v3, v46, v3 :: v_dual_bitop2_b32 v46, s2, v52 bitop3:0x40
    dd 0xcc284034, 0x1a02151a    ; 01550: v_pk_mul_f32 v[52:53], v[26:27], v[10:11]
    dd 0xd610000b, 0x02052116    ; 01558: v_bfe_u32 v11, v22, 16, 1
    dd 0x38141f2f    ; 01560: v_or_b32_e32 v10, v47, v15
    dd 0xbf870224    ; 01564: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf112150, 0x0003012e, 0x0e540e03    ; 01568: v_dual_add_f32 v3, v80, v3 :: v_dual_bitop2_b32 v14, v46, v14 bitop3:0x54
    dd 0xcc28402e, 0x1a025d1a    ; 01574: v_pk_mul_f32 v[46:47], v[26:27], v[46:47]
    dd 0xd655000b, 0x03fe1716, 0x00007fff    ; 0157c: v_add3_u32 v11, v22, v11, 0x7fff
    dd 0xd655000f, 0x03fe8d17, 0x00007fff    ; 01588: v_add3_u32 v15, v23, v70, 0x7fff
    dd 0xbf870004    ; 01594: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06060751    ; 01598: v_add_f32_e32 v3, v81, v3
    dd 0xcc294016, 0x1a028532    ; 0159c: v_pk_add_f32 v[22:23], v[50:51], v[66:67]
    dd 0xd6100042, 0x02052130    ; 015a4: v_bfe_u32 v66, v48, 16, 1
    dd 0x366416ff, 0xffff0000    ; 015ac: v_and_b32_e32 v50, 0xffff0000, v11
    dd 0x36661eff, 0xffff0000    ; 015b4: v_and_b32_e32 v51, 0xffff0000, v15
    dd 0x068c0748    ; 015bc: v_add_f32_e32 v70, v72, v3
    dd 0x32901690    ; 015c0: v_lshrrev_b32_e32 v72, 16, v11
    dd 0xcc3d1850, 0x9a02170b    ; 015c4: v_fma_mix_f32_bf16 v80, v11, v11, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32161e90    ; 015cc: v_lshrrev_b32_e32 v11, 16, v15
    dd 0xcc3d1851, 0x9a021f0f    ; 015d0: v_fma_mix_f32_bf16 v81, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc284032, 0x1a02651a    ; 015d8: v_pk_mul_f32 v[50:51], v[26:27], v[50:51]
    dd 0xd6100003, 0x02052117    ; 015e0: v_bfe_u32 v3, v23, 16, 1
    dd 0xd610000f, 0x02052116    ; 015e8: v_bfe_u32 v15, v22, 16, 1
    dd 0xd6550042, 0x03fe8530, 0x00007fff    ; 015f0: v_add3_u32 v66, v48, v66, 0x7fff
    dd 0xd6550031, 0x03fe0f31, 0x00007fff    ; 015fc: v_add3_u32 v49, v49, v7, 0x7fff
    dd 0x7e600344    ; 01608: v_mov_b32_e32 v48, v68
    dd 0xd6550044, 0x03fe0717, 0x00007fff    ; 0160c: v_add3_u32 v68, v23, v3, 0x7fff
    dd 0xd655000f, 0x03fe1f16, 0x00007fff    ; 01618: v_add3_u32 v15, v22, v15, 0x7fff
    dd 0x362c84ff, 0xffff0000    ; 01624: v_and_b32_e32 v22, 0xffff0000, v66
    dd 0x362e62ff, 0xffff0000    ; 0162c: v_and_b32_e32 v23, 0xffff0000, v49
    dd 0xcc3d1803, 0x9a028542    ; 01634: v_fma_mix_f32_bf16 v3, v66, v66, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x368688ff, 0xffff0000    ; 0163c: v_and_b32_e32 v67, 0xffff0000, v68
    dd 0x36841eff, 0xffff0000    ; 01644: v_and_b32_e32 v66, 0xffff0000, v15
    dd 0x380e9916    ; 0164c: v_or_b32_e32 v7, v22, v76
    dd 0xcc3d184c, 0x9a026331    ; 01650: v_fma_mix_f32_bf16 v76, v49, v49, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf11214d, 0x00030117, 0x03544e31    ; 01658: v_dual_add_f32 v49, v77, v3 :: v_dual_bitop2_b32 v3, v23, v78 bitop3:0x54
    dd 0xcc3d184d, 0x9a021f0f    ; 01664: v_fma_mix_f32_bf16 v77, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x381e9142    ; 0166c: v_or_b32_e32 v15, v66, v72
    dd 0xcc3d1848, 0x9a028944    ; 01670: v_fma_mix_f32_bf16 v72, v68, v68, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870244    ; 01678: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x0688634f    ; 0167c: v_add_f32_e32 v68, v79, v49
    dd 0x38161743    ; 01680: v_or_b32_e32 v11, v67, v11
    dd 0xcc284042, 0x1a02851a    ; 01684: v_pk_mul_f32 v[66:67], v[26:27], v[66:67]
    dd 0xcc284016, 0x1a022d1e    ; 0168c: v_pk_mul_f32 v[22:23], v[30:31], v[22:23]
    dd 0xca08013a, 0x314c894c    ; 01694: v_dual_mov_b32 v49, v58 :: v_dual_add_f32 v76, v76, v68
    dd 0xcf208145, 0x00000134, 0x4400003a    ; 0169c: v_dual_mov_b32 v58, v69 :: v_dual_mov_b32 v68, v52
    dd 0xca100132, 0x45320135    ; 016a8: v_dual_mov_b32 v69, v50 :: v_dual_mov_b32 v50, v53
    dd 0xbf870193    ; 016b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06989950    ; 016b4: v_add_f32_e32 v76, v80, v76
    dd 0xcc294030, 0x1a027530    ; 016b8: v_pk_add_f32 v[48:49], v[48:49], v[58:59]
    dd 0xca100140, 0x34340116    ; 016c0: v_dual_mov_b32 v52, v64 :: v_dual_mov_b32 v53, v22
    dd 0x7e2c0341    ; 016c8: v_mov_b32_e32 v22, v65
    dd 0xbf870214    ; 016cc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x0676994d    ; 016d0: v_add_f32_e32 v59, v77, v76
    dd 0xcc294030, 0x1a026144    ; 016d4: v_pk_add_f32 v[48:49], v[68:69], v[48:49]
    dd 0x7e74032e    ; 016dc: v_mov_b32_e32 v58, v46
    dd 0xbf88ef9f    ; 016e0: s_wait_alu depctr_va_vdst(14)
    dd 0xd8340000, 0x00004664    ; 016e4: ds_store_b32 v100, v70
    dd 0xcc294016, 0x1a022d34    ; 016ec: v_pk_add_f32 v[22:23], v[52:53], v[22:23]
    dd 0x065c7751    ; 016f4: v_add_f32_e32 v46, v81, v59
    dd 0xcc294030, 0x1a026132    ; 016f8: v_pk_add_f32 v[48:49], v[50:51], v[48:49]
    dd 0x7e760342    ; 01700: v_mov_b32_e32 v59, v66
    dd 0x8c008400    ; 01704: s_or_b32 s0, s0, 4
    dd 0x7e84032f    ; 01708: v_mov_b32_e32 v66, v47
    dd 0xd60b004d, 0x00014947    ; 0170c: v_mad_u32_u24 v77, v71, 36, s0
    dd 0x325e6290    ; 01714: v_lshrrev_b32_e32 v47, 16, v49
    dd 0xcc294016, 0x1a022d3a    ; 01718: v_pk_add_f32 v[22:23], v[58:59], v[22:23]
    dd 0xc92a5d48, 0x33326090    ; 01720: v_dual_add_f32 v51, v72, v46 :: v_dual_lshrrev_b32 v50, 16, v48
    dd 0xbf870193    ; 01728: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x365c5e81    ; 0172c: v_and_b32_e32 v46, 1, v47
    dd 0xcc294016, 0x1a022d42    ; 01730: v_pk_add_f32 v[22:23], v[66:67], v[22:23]
    dd 0xbf870193    ; 01738: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x365e6481    ; 0173c: v_and_b32_e32 v47, 1, v50
    dd 0xd6550031, 0x03fe5d31, 0x00007fff    ; 01740: v_add3_u32 v49, v49, v46, 0x7fff
    dd 0xbf870193    ; 0174c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf555090, 0x00170090, 0x3200162e    ; 01750: v_dual_lshrrev_b32 v46, 16, v23 :: v_dual_lshrrev_b32 v50, 16, v22
    dd 0xd6550030, 0x03fe5f30, 0x00007fff    ; 0175c: v_add3_u32 v48, v48, v47, 0x7fff
    dd 0xbf870193    ; 01768: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x365e62ff, 0xffff0000    ; 0176c: v_and_b32_e32 v47, 0xffff0000, v49
    dd 0x36685c81    ; 01774: v_and_b32_e32 v52, 1, v46
    dd 0xbf870214    ; 01778: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36646481    ; 0177c: v_and_b32_e32 v50, 1, v50
    dd 0x365c60ff, 0xffff0000    ; 01780: v_and_b32_e32 v46, 0xffff0000, v48
    dd 0xcf555090, 0x00310090, 0x3a003035    ; 01788: v_dual_lshrrev_b32 v53, 16, v49 :: v_dual_lshrrev_b32 v58, 16, v48
    dd 0xbf870214    ; 01794: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550017, 0x03fe6917, 0x00007fff    ; 01798: v_add3_u32 v23, v23, v52, 0x7fff
    dd 0xd6550016, 0x03fe6516, 0x00007fff    ; 017a4: v_add3_u32 v22, v22, v50, 0x7fff
    dd 0xbf870194    ; 017b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28402e, 0x1a025d2e    ; 017b4: v_pk_mul_f32 v[46:47], v[46:47], v[46:47]
    dd 0x36622eff, 0xffff0000    ; 017bc: v_and_b32_e32 v49, 0xffff0000, v23
    dd 0xbf870113    ; 017c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36602cff, 0xffff0000    ; 017c8: v_and_b32_e32 v48, 0xffff0000, v22
    dd 0x382e6b31    ; 017d0: v_or_b32_e32 v23, v49, v53
    dd 0xbf8700a2    ; 017d4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x382c7530    ; 017d8: v_or_b32_e32 v22, v48, v58
    dd 0xcc284030, 0x1a026130    ; 017dc: v_pk_mul_f32 v[48:49], v[48:49], v[48:49]
    dd 0xcc29402e, 0x1a02612e    ; 017e4: v_pk_add_f32 v[46:47], v[46:47], v[48:49]
    dd 0xbf880f9f    ; 017ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00002e4d    ; 017f0: ds_store_b32 v77, v46
    dd 0xd8340024, 0x00003364    ; 017f8: ds_store_b32 v100, v51 offset:36
    dd 0xd8340024, 0x00002f4d    ; 01800: ds_store_b32 v77, v47 offset:36
    dd 0xbf88ff83    ; 01808: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610002f, 0x02052149    ; 0180c: v_bfe_u32 v47, v73, 16, 1
    dd 0xd6100031, 0x02052156    ; 01814: v_bfe_u32 v49, v86, 16, 1
    dd 0x305c4090    ; 0181c: v_lshlrev_b32_e32 v46, 16, v32
    dd 0x30603890    ; 01820: v_lshlrev_b32_e32 v48, 16, v28
    dd 0x30643090    ; 01824: v_lshlrev_b32_e32 v50, 16, v24
    dd 0x30682090    ; 01828: v_lshlrev_b32_e32 v52, 16, v16
    dd 0x364040ff, 0xffff0000    ; 0182c: v_and_b32_e32 v32, 0xffff0000, v32
    dd 0x363838ff, 0xffff0000    ; 01834: v_and_b32_e32 v28, 0xffff0000, v28
    dd 0x363030ff, 0xffff0000    ; 0183c: v_and_b32_e32 v24, 0xffff0000, v24
    dd 0x362020ff, 0xffff0000    ; 01844: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0xd610003b, 0x0205215c    ; 0184c: v_bfe_u32 v59, v92, 16, 1
    dd 0xd6100041, 0x0205215d    ; 01854: v_bfe_u32 v65, v93, 16, 1
    dd 0x30744290    ; 0185c: v_lshlrev_b32_e32 v58, 16, v33
    dd 0x30803a90    ; 01860: v_lshlrev_b32_e32 v64, 16, v29
    dd 0x30843290    ; 01864: v_lshlrev_b32_e32 v66, 16, v25
    dd 0x30882290    ; 01868: v_lshlrev_b32_e32 v68, 16, v17
    dd 0x368c42ff, 0xffff0000    ; 0186c: v_and_b32_e32 v70, 0xffff0000, v33
    dd 0x36903aff, 0xffff0000    ; 01874: v_and_b32_e32 v72, 0xffff0000, v29
    dd 0x369832ff, 0xffff0000    ; 0187c: v_and_b32_e32 v76, 0xffff0000, v25
    dd 0x369c22ff, 0xffff0000    ; 01884: v_and_b32_e32 v78, 0xffff0000, v17
    dd 0xd6550047, 0x03fe5f49, 0x00007fff    ; 0188c: v_add3_u32 v71, v73, v47, 0x7fff
    dd 0xd6550049, 0x03fe6356, 0x00007fff    ; 01898: v_add3_u32 v73, v86, v49, 0x7fff
    dd 0xcc284050, 0x0a026904    ; 018a4: v_pk_mul_f32 v[80:81], v[4:5], v[52:53] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a026924    ; 018ac: v_pk_mul_f32 v[52:53], v[36:37], v[52:53] op_sel_hi:[1,0]
    dd 0xcc284052, 0x0a026508    ; 018b4: v_pk_mul_f32 v[82:83], v[8:9], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a026526    ; 018bc: v_pk_mul_f32 v[50:51], v[38:39], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284054, 0x0a02610c    ; 018c4: v_pk_mul_f32 v[84:85], v[12:13], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a026122    ; 018cc: v_pk_mul_f32 v[48:49], v[34:35], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284056, 0x0a025d3c    ; 018d4: v_pk_mul_f32 v[86:87], v[60:61], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a025d3e    ; 018dc: v_pk_mul_f32 v[46:47], v[62:63], v[46:47] op_sel_hi:[1,0]
    dd 0xcc284058, 0x0a022124    ; 018e4: v_pk_mul_f32 v[88:89], v[36:37], v[16:17] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a022104    ; 018ec: v_pk_mul_f32 v[16:17], v[4:5], v[16:17] op_sel_hi:[1,0]
    dd 0xcc28405a, 0x0a023126    ; 018f4: v_pk_mul_f32 v[90:91], v[38:39], v[24:25] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a023108    ; 018fc: v_pk_mul_f32 v[24:25], v[8:9], v[24:25] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a02390c    ; 01904: v_pk_mul_f32 v[42:43], v[12:13], v[28:29] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a023922    ; 0190c: v_pk_mul_f32 v[28:29], v[34:35], v[28:29] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a02413e    ; 01914: v_pk_mul_f32 v[44:45], v[62:63], v[32:33] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a02413c    ; 0191c: v_pk_mul_f32 v[32:33], v[60:61], v[32:33] op_sel_hi:[1,0]
    dd 0xd655004f, 0x03fe775c, 0x00007fff    ; 01924: v_add3_u32 v79, v92, v59, 0x7fff
    dd 0xd6550065, 0x03fe835d, 0x00007fff    ; 01930: v_add3_u32 v101, v93, v65, 0x7fff
    dd 0xcc28405c, 0x0a028904    ; 0193c: v_pk_mul_f32 v[92:93], v[4:5], v[68:69] op_sel_hi:[1,0]
    dd 0xcc284044, 0x0a028924    ; 01944: v_pk_mul_f32 v[68:69], v[36:37], v[68:69] op_sel_hi:[1,0]
    dd 0xcc28405e, 0x0a028508    ; 0194c: v_pk_mul_f32 v[94:95], v[8:9], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284042, 0x0a028526    ; 01954: v_pk_mul_f32 v[66:67], v[38:39], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284060, 0x0a02810c    ; 0195c: v_pk_mul_f32 v[96:97], v[12:13], v[64:65] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a028122    ; 01964: v_pk_mul_f32 v[64:65], v[34:35], v[64:65] op_sel_hi:[1,0]
    dd 0xcc284062, 0x0a02753c    ; 0196c: v_pk_mul_f32 v[98:99], v[60:61], v[58:59] op_sel_hi:[1,0]
    dd 0xcc28403a, 0x0a02753e    ; 01974: v_pk_mul_f32 v[58:59], v[62:63], v[58:59] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029d24    ; 0197c: v_pk_mul_f32 v[36:37], v[36:37], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029d04    ; 01984: v_pk_mul_f32 v[4:5], v[4:5], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029926    ; 0198c: v_pk_mul_f32 v[38:39], v[38:39], v[76:77] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029908    ; 01994: v_pk_mul_f32 v[8:9], v[8:9], v[76:77] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02910c    ; 0199c: v_pk_mul_f32 v[12:13], v[12:13], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029122    ; 019a4: v_pk_mul_f32 v[34:35], v[34:35], v[72:73] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a028d3e    ; 019ac: v_pk_mul_f32 v[62:63], v[62:63], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a028d3c    ; 019b4: v_pk_mul_f32 v[60:61], v[60:61], v[70:71] op_sel_hi:[1,0]
    dd 0x368c8eff, 0xffff0000    ; 019bc: v_and_b32_e32 v70, 0xffff0000, v71
    dd 0xcc294032, 0x1a026534    ; 019c4: v_pk_add_f32 v[50:51], v[52:53], v[50:51]
    dd 0xcc294034, 0x1a02a550    ; 019cc: v_pk_add_f32 v[52:53], v[80:81], v[82:83]
    dd 0x369092ff, 0xffff0000    ; 019d4: v_and_b32_e32 v72, 0xffff0000, v73
    dd 0xcc294010, 0x1a023110    ; 019dc: v_pk_add_f32 v[16:17], v[16:17], v[24:25]
    dd 0xcc294018, 0x1a02b558    ; 019e4: v_pk_add_f32 v[24:25], v[88:89], v[90:91]
    dd 0x36989eff, 0xffff0000    ; 019ec: v_and_b32_e32 v76, 0xffff0000, v79
    dd 0xcc294042, 0x1a028544    ; 019f4: v_pk_add_f32 v[66:67], v[68:69], v[66:67]
    dd 0xcc294044, 0x1a02bd5c    ; 019fc: v_pk_add_f32 v[68:69], v[92:93], v[94:95]
    dd 0x369ccaff, 0xffff0000    ; 01a04: v_and_b32_e32 v78, 0xffff0000, v101
    dd 0xcc294004, 0x1a021104    ; 01a0c: v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    dd 0xcc294008, 0x1a024d24    ; 01a14: v_pk_add_f32 v[8:9], v[36:37], v[38:39]
    dd 0xcc294024, 0x1a026954    ; 01a1c: v_pk_add_f32 v[36:37], v[84:85], v[52:53]
    dd 0xcc294026, 0x1a026530    ; 01a24: v_pk_add_f32 v[38:39], v[48:49], v[50:51]
    dd 0xcc284030, 0x0a028d28    ; 01a2c: v_pk_mul_f32 v[48:49], v[40:41], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a028d4a    ; 01a34: v_pk_mul_f32 v[50:51], v[74:75], v[70:71] op_sel_hi:[1,0]
    dd 0xcc294018, 0x1a02311c    ; 01a3c: v_pk_add_f32 v[24:25], v[28:29], v[24:25]
    dd 0xcc294010, 0x1a02212a    ; 01a44: v_pk_add_f32 v[16:17], v[42:43], v[16:17]
    dd 0xcc28401c, 0x0a02914a    ; 01a4c: v_pk_mul_f32 v[28:29], v[74:75], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029128    ; 01a54: v_pk_mul_f32 v[52:53], v[40:41], v[72:73] op_sel_hi:[1,0]
    dd 0xcc294044, 0x1a028960    ; 01a5c: v_pk_add_f32 v[68:69], v[96:97], v[68:69]
    dd 0xcc294040, 0x1a028540    ; 01a64: v_pk_add_f32 v[64:65], v[64:65], v[66:67]
    dd 0xcc284042, 0x0a029928    ; 01a6c: v_pk_mul_f32 v[66:67], v[40:41], v[76:77] op_sel_hi:[1,0]
    dd 0xcc284046, 0x0a02994a    ; 01a74: v_pk_mul_f32 v[70:71], v[74:75], v[76:77] op_sel_hi:[1,0]
    dd 0xcc294008, 0x1a021122    ; 01a7c: v_pk_add_f32 v[8:9], v[34:35], v[8:9]
    dd 0xcc294004, 0x1a02090c    ; 01a84: v_pk_add_f32 v[4:5], v[12:13], v[4:5]
    dd 0xcc28400c, 0x0a029d4a    ; 01a8c: v_pk_mul_f32 v[12:13], v[74:75], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a029d28    ; 01a94: v_pk_mul_f32 v[34:35], v[40:41], v[78:79] op_sel_hi:[1,0]
    dd 0xcc294026, 0x1a024d2e    ; 01a9c: v_pk_add_f32 v[38:39], v[46:47], v[38:39]
    dd 0xcc294024, 0x1a024956    ; 01aa4: v_pk_add_f32 v[36:37], v[86:87], v[36:37]
    dd 0xcc294010, 0x1a022120    ; 01aac: v_pk_add_f32 v[16:17], v[32:33], v[16:17]
    dd 0xcc294018, 0x1a02312c    ; 01ab4: v_pk_add_f32 v[24:25], v[44:45], v[24:25]
    dd 0xcc294020, 0x1a02813a    ; 01abc: v_pk_add_f32 v[32:33], v[58:59], v[64:65]
    dd 0xcc294028, 0x1a028962    ; 01ac4: v_pk_add_f32 v[40:41], v[98:99], v[68:69]
    dd 0xcc294004, 0x1a02093c    ; 01acc: v_pk_add_f32 v[4:5], v[60:61], v[4:5]
    dd 0xcc294008, 0x1a02113e    ; 01ad4: v_pk_add_f32 v[8:9], v[62:63], v[8:9]
    dd 0xcc294024, 0x1a026524    ; 01adc: v_pk_add_f32 v[36:37], v[36:37], v[50:51]
    dd 0xcc294026, 0x1a026126    ; 01ae4: v_pk_add_f32 v[38:39], v[38:39], v[48:49]
    dd 0xcc294018, 0x1a026918    ; 01aec: v_pk_add_f32 v[24:25], v[24:25], v[52:53]
    dd 0xcc294010, 0x1a023910    ; 01af4: v_pk_add_f32 v[16:17], v[16:17], v[28:29]
    dd 0xcc29401c, 0x1a028d28    ; 01afc: v_pk_add_f32 v[28:29], v[40:41], v[70:71]
    dd 0xcc294020, 0x1a028520    ; 01b04: v_pk_add_f32 v[32:33], v[32:33], v[66:67]
    dd 0xcc294008, 0x1a024508    ; 01b0c: v_pk_add_f32 v[8:9], v[8:9], v[34:35]
    dd 0xcc294004, 0x1a021904    ; 01b14: v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    dd 0xd610000c, 0x02052126    ; 01b1c: v_bfe_u32 v12, v38, 16, 1
    dd 0xd610000d, 0x02052127    ; 01b24: v_bfe_u32 v13, v39, 16, 1
    dd 0xd6100022, 0x02052125    ; 01b2c: v_bfe_u32 v34, v37, 16, 1
    dd 0xd6100023, 0x02052124    ; 01b34: v_bfe_u32 v35, v36, 16, 1
    dd 0xd6100028, 0x02052111    ; 01b3c: v_bfe_u32 v40, v17, 16, 1
    dd 0xd6100029, 0x02052110    ; 01b44: v_bfe_u32 v41, v16, 16, 1
    dd 0xd610002a, 0x02052119    ; 01b4c: v_bfe_u32 v42, v25, 16, 1
    dd 0xd610002b, 0x02052118    ; 01b54: v_bfe_u32 v43, v24, 16, 1
    dd 0xd610002c, 0x02052120    ; 01b5c: v_bfe_u32 v44, v32, 16, 1
    dd 0xd610002d, 0x02052121    ; 01b64: v_bfe_u32 v45, v33, 16, 1
    dd 0xd610002e, 0x0205211d    ; 01b6c: v_bfe_u32 v46, v29, 16, 1
    dd 0xd610002f, 0x0205211c    ; 01b74: v_bfe_u32 v47, v28, 16, 1
    dd 0xd6100030, 0x02052105    ; 01b7c: v_bfe_u32 v48, v5, 16, 1
    dd 0xd6100031, 0x02052104    ; 01b84: v_bfe_u32 v49, v4, 16, 1
    dd 0xd6100032, 0x02052109    ; 01b8c: v_bfe_u32 v50, v9, 16, 1
    dd 0xd6100033, 0x02052108    ; 01b94: v_bfe_u32 v51, v8, 16, 1
    dd 0xd6550023, 0x03fe4724, 0x00007fff    ; 01b9c: v_add3_u32 v35, v36, v35, 0x7fff
    dd 0xd6550022, 0x03fe4525, 0x00007fff    ; 01ba8: v_add3_u32 v34, v37, v34, 0x7fff
    dd 0xd655000d, 0x03fe1b27, 0x00007fff    ; 01bb4: v_add3_u32 v13, v39, v13, 0x7fff
    dd 0xd655000c, 0x03fe1926, 0x00007fff    ; 01bc0: v_add3_u32 v12, v38, v12, 0x7fff
    dd 0xd6550024, 0x03fe5718, 0x00007fff    ; 01bcc: v_add3_u32 v36, v24, v43, 0x7fff
    dd 0xd6550025, 0x03fe5519, 0x00007fff    ; 01bd8: v_add3_u32 v37, v25, v42, 0x7fff
    dd 0xd6550010, 0x03fe5310, 0x00007fff    ; 01be4: v_add3_u32 v16, v16, v41, 0x7fff
    dd 0xd6550011, 0x03fe5111, 0x00007fff    ; 01bf0: v_add3_u32 v17, v17, v40, 0x7fff
    dd 0xd6550026, 0x03fe5f1c, 0x00007fff    ; 01bfc: v_add3_u32 v38, v28, v47, 0x7fff
    dd 0xd6550027, 0x03fe5d1d, 0x00007fff    ; 01c08: v_add3_u32 v39, v29, v46, 0x7fff
    dd 0xd6550028, 0x03fe5b21, 0x00007fff    ; 01c14: v_add3_u32 v40, v33, v45, 0x7fff
    dd 0xd6550029, 0x03fe5920, 0x00007fff    ; 01c20: v_add3_u32 v41, v32, v44, 0x7fff
    dd 0xd655002a, 0x03fe6708, 0x00007fff    ; 01c2c: v_add3_u32 v42, v8, v51, 0x7fff
    dd 0xd655002b, 0x03fe6509, 0x00007fff    ; 01c38: v_add3_u32 v43, v9, v50, 0x7fff
    dd 0xd655002c, 0x03fe6304, 0x00007fff    ; 01c44: v_add3_u32 v44, v4, v49, 0x7fff
    dd 0xd655002d, 0x03fe6105, 0x00007fff    ; 01c50: v_add3_u32 v45, v5, v48, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01c5c: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01c64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000c0000, 0x05400d30    ; 01c68: v_dual_lshrrev_b32 v48, 16, v12 :: v_dual_bitop2_b32 v5, s0, v13 bitop3:0x40
    dd 0x360818ff, 0xffff0000    ; 01c74: v_and_b32_e32 v4, 0xffff0000, v12
    dd 0x361244ff, 0xffff0000    ; 01c7c: v_and_b32_e32 v9, 0xffff0000, v34
    dd 0x361046ff, 0xffff0000    ; 01c84: v_and_b32_e32 v8, 0xffff0000, v35
    dd 0xcc3d180c, 0x9a02190c    ; 01c8c: v_fma_mix_f32_bf16 v12, v12, v12, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32621a90    ; 01c94: v_lshrrev_b32_e32 v49, 16, v13
    dd 0xcc3d1832, 0x9a021b0d    ; 01c98: v_fma_mix_f32_bf16 v50, v13, v13, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x321a4690    ; 01ca0: v_lshrrev_b32_e32 v13, 16, v35
    dd 0xcc3d1833, 0x9a024723    ; 01ca4: v_fma_mix_f32_bf16 v51, v35, v35, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32684490    ; 01cac: v_lshrrev_b32_e32 v52, 16, v34
    dd 0xcc3d1835, 0x9a024522    ; 01cb0: v_fma_mix_f32_bf16 v53, v34, v34, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x363222ff, 0xffff0000    ; 01cb8: v_and_b32_e32 v25, 0xffff0000, v17
    dd 0x363020ff, 0xffff0000    ; 01cc0: v_and_b32_e32 v24, 0xffff0000, v16
    dd 0x363a4aff, 0xffff0000    ; 01cc8: v_and_b32_e32 v29, 0xffff0000, v37
    dd 0x363848ff, 0xffff0000    ; 01cd0: v_and_b32_e32 v28, 0xffff0000, v36
    dd 0xcc3d1839, 0x9a024924    ; 01cd8: v_fma_mix_f32_bf16 v57, v36, v36, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183a, 0x9a024b25    ; 01ce0: v_fma_mix_f32_bf16 v58, v37, v37, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183b, 0x9a022110    ; 01ce8: v_fma_mix_f32_bf16 v59, v16, v16, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183c, 0x9a022311    ; 01cf0: v_fma_mix_f32_bf16 v60, v17, v17, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8000ff, 0xffff0000    ; 01cf8: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01d00: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290000, 0x21402811    ; 01d04: v_dual_lshrrev_b32 v17, 16, v41 :: v_dual_bitop2_b32 v33, s0, v40 bitop3:0x40
    dd 0x364052ff, 0xffff0000    ; 01d10: v_and_b32_e32 v32, 0xffff0000, v41
    dd 0x36464eff, 0xffff0000    ; 01d18: v_and_b32_e32 v35, 0xffff0000, v39
    dd 0x36444cff, 0xffff0000    ; 01d20: v_and_b32_e32 v34, 0xffff0000, v38
    dd 0xcc3d183d, 0x9a025329    ; 01d28: v_fma_mix_f32_bf16 v61, v41, v41, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x327c5090    ; 01d30: v_lshrrev_b32_e32 v62, 16, v40
    dd 0xcc3d183f, 0x9a025128    ; 01d34: v_fma_mix_f32_bf16 v63, v40, v40, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32804c90    ; 01d3c: v_lshrrev_b32_e32 v64, 16, v38
    dd 0xcc3d1841, 0x9a024d26    ; 01d40: v_fma_mix_f32_bf16 v65, v38, v38, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32844e90    ; 01d48: v_lshrrev_b32_e32 v66, 16, v39
    dd 0xcc3d1843, 0x9a024f27    ; 01d4c: v_fma_mix_f32_bf16 v67, v39, v39, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x364a5aff, 0xffff0000    ; 01d54: v_and_b32_e32 v37, 0xffff0000, v45
    dd 0x364858ff, 0xffff0000    ; 01d5c: v_and_b32_e32 v36, 0xffff0000, v44
    dd 0x364e56ff, 0xffff0000    ; 01d64: v_and_b32_e32 v39, 0xffff0000, v43
    dd 0x364c54ff, 0xffff0000    ; 01d6c: v_and_b32_e32 v38, 0xffff0000, v42
    dd 0xcc3d182a, 0x9a02552a    ; 01d74: v_fma_mix_f32_bf16 v42, v42, v42, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x9a02572b    ; 01d7c: v_fma_mix_f32_bf16 v43, v43, v43, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x9a02592c    ; 01d84: v_fma_mix_f32_bf16 v44, v44, v44, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x9a025b2d    ; 01d8c: v_fma_mix_f32_bf16 v45, v45, v45, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc284028, 0x1a02111a    ; 01d94: v_pk_mul_f32 v[40:41], v[26:27], v[8:9]
    dd 0xcc28402e, 0x1a02091e    ; 01d9c: v_pk_mul_f32 v[46:47], v[30:31], v[4:5]
    dd 0x0672730c    ; 01da4: v_add_f32_e32 v57, v12, v57
    dd 0x3810611c    ; 01da8: v_or_b32_e32 v8, v28, v48
    dd 0x3808631d    ; 01dac: v_or_b32_e32 v4, v29, v49
    dd 0x38201b18    ; 01db0: v_or_b32_e32 v16, v24, v13
    dd 0x38186919    ; 01db4: v_or_b32_e32 v12, v25, v52
    dd 0xcc284018, 0x1a02311a    ; 01db8: v_pk_mul_f32 v[24:25], v[26:27], v[24:25]
    dd 0xcc28401c, 0x1a02391e    ; 01dc0: v_pk_mul_f32 v[28:29], v[30:31], v[28:29]
    dd 0xcc284022, 0x1a02451a    ; 01dc8: v_pk_mul_f32 v[34:35], v[26:27], v[34:35]
    dd 0xcc284020, 0x1a02411e    ; 01dd0: v_pk_mul_f32 v[32:33], v[30:31], v[32:33]
    dd 0xcf11213d, 0x002a0126, 0x0954112a    ; 01dd8: v_dual_add_f32 v42, v61, v42 :: v_dual_bitop2_b32 v9, v38, v17 bitop3:0x54
    dd 0x380a7d27    ; 01de4: v_or_b32_e32 v5, v39, v62
    dd 0x38228124    ; 01de8: v_or_b32_e32 v17, v36, v64
    dd 0x381a8525    ; 01dec: v_or_b32_e32 v13, v37, v66
    dd 0xcc28401a, 0x1a02491a    ; 01df0: v_pk_mul_f32 v[26:27], v[26:27], v[36:37]
    dd 0xcc28401e, 0x1a024d1e    ; 01df8: v_pk_mul_f32 v[30:31], v[30:31], v[38:39]
    dd 0xc9087332, 0x2626553f    ; 01e00: v_dual_add_f32 v38, v50, v57 :: v_dual_add_f32 v39, v63, v42
    dd 0xca10012e, 0x24240120    ; 01e08: v_dual_mov_b32 v36, v46 :: v_dual_mov_b32 v37, v32
    dd 0xbf870192    ; 01e10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20412f, 0x0000013a, 0x2a002620    ; 01e14: v_dual_mov_b32 v32, v47 :: v_dual_add_f32 v42, v58, v38
    dd 0xc9104f2b, 0x2b260128    ; 01e20: v_dual_add_f32 v43, v43, v39 :: v_dual_mov_b32 v38, v40
    dd 0x7e4e0322    ; 01e28: v_mov_b32_e32 v39, v34
    dd 0xbf870193    ; 01e2c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294020, 0x1a024124    ; 01e30: v_pk_add_f32 v[32:33], v[36:37], v[32:33]
    dd 0xc9085533, 0x25285741    ; 01e38: v_dual_add_f32 v37, v51, v42 :: v_dual_add_f32 v40, v65, v43
    dd 0xcf208129, 0x0000011c, 0x24000022    ; 01e40: v_dual_mov_b32 v34, v41 :: v_dual_mov_b32 v36, v28
    dd 0xbf870193    ; 01e4c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294020, 0x1a024126    ; 01e50: v_pk_add_f32 v[32:33], v[38:39], v[32:33]
    dd 0xc9084b3b, 0x2626512c    ; 01e58: v_dual_add_f32 v38, v59, v37 :: v_dual_add_f32 v39, v44, v40
    dd 0xca10011e, 0x251e011d    ; 01e60: v_dual_mov_b32 v37, v30 :: v_dual_mov_b32 v30, v29
    dd 0xbf870193    ; 01e68: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc29401c, 0x1a024122    ; 01e6c: v_pk_add_f32 v[28:29], v[34:35], v[32:33]
    dd 0xc9084d35, 0x21224f43    ; 01e74: v_dual_add_f32 v33, v53, v38 :: v_dual_add_f32 v34, v67, v39
    dd 0x7e400318    ; 01e7c: v_mov_b32_e32 v32, v24
    dd 0xbf870214    ; 01e80: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc29401e, 0x1a023d24    ; 01e84: v_pk_add_f32 v[30:31], v[36:37], v[30:31]
    dd 0x32303a90    ; 01e8c: v_lshrrev_b32_e32 v24, 16, v29
    dd 0xbf8701a4    ; 01e90: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0xc908433c, 0x2322452d    ; 01e94: v_dual_add_f32 v35, v60, v33 :: v_dual_add_f32 v34, v45, v34
    dd 0xca2a011a, 0x21243890    ; 01e9c: v_dual_mov_b32 v33, v26 :: v_dual_lshrrev_b32 v36, 16, v28
    dd 0x364a3081    ; 01ea4: v_and_b32_e32 v37, 1, v24
    dd 0xbf882f9f    ; 01ea8: s_wait_alu depctr_va_vdst(2)
    dd 0xd8340048, 0x00002364    ; 01eac: ds_store_b32 v100, v35 offset:72
    dd 0xbf88ff83    ; 01eb4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf212119, 0x00000081, 0x2340241a    ; 01eb8: v_dual_mov_b32 v26, v25 :: v_dual_bitop2_b32 v35, 1, v36 bitop3:0x40
    dd 0xcc294018, 0x1a023d20    ; 01ec4: v_pk_add_f32 v[24:25], v[32:33], v[30:31]
    dd 0xd655001d, 0x03fe4b1d, 0x00007fff    ; 01ecc: v_add3_u32 v29, v29, v37, 0x7fff
    dd 0xbf870193    ; 01ed8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655001c, 0x03fe471c, 0x00007fff    ; 01edc: v_add3_u32 v28, v28, v35, 0x7fff
    dd 0xcc294018, 0x1a02311a    ; 01ee8: v_pk_add_f32 v[24:25], v[26:27], v[24:25]
    dd 0xbe8000ff, 0xffff0000    ; 01ef0: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 01ef8: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001d0000, 0x1b401d1e    ; 01efc: v_dual_lshrrev_b32 v30, 16, v29 :: v_dual_bitop2_b32 v27, s0, v29 bitop3:0x40
    dd 0xbf870193    ; 01f08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x363438ff, 0xffff0000    ; 01f0c: v_and_b32_e32 v26, 0xffff0000, v28
    dd 0xcf555090, 0x00190090, 0x1f00181d    ; 01f14: v_dual_lshrrev_b32 v29, 16, v25 :: v_dual_lshrrev_b32 v31, 16, v24
    dd 0x32403890    ; 01f20: v_lshrrev_b32_e32 v32, 16, v28
    dd 0xbf870193    ; 01f24: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28401a, 0x1a02351a    ; 01f28: v_pk_mul_f32 v[26:27], v[26:27], v[26:27]
    dd 0x36383a81    ; 01f30: v_and_b32_e32 v28, 1, v29
    dd 0xbf870114    ; 01f34: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x363a3e81    ; 01f38: v_and_b32_e32 v29, 1, v31
    dd 0xd6550019, 0x03fe3919, 0x00007fff    ; 01f3c: v_add3_u32 v25, v25, v28, 0x7fff
    dd 0xbf870112    ; 01f48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550018, 0x03fe3b18, 0x00007fff    ; 01f4c: v_add3_u32 v24, v24, v29, 0x7fff
    dd 0x363a32ff, 0xffff0000    ; 01f58: v_and_b32_e32 v29, 0xffff0000, v25
    dd 0xbf870112    ; 01f60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x363830ff, 0xffff0000    ; 01f64: v_and_b32_e32 v28, 0xffff0000, v24
    dd 0x38323d1d    ; 01f6c: v_or_b32_e32 v25, v29, v30
    dd 0xbf8700a2    ; 01f70: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3830411c    ; 01f74: v_or_b32_e32 v24, v28, v32
    dd 0xcc28401c, 0x1a02391c    ; 01f78: v_pk_mul_f32 v[28:29], v[28:29], v[28:29]
    dd 0xcc29401a, 0x1a02391a    ; 01f80: v_pk_add_f32 v[26:27], v[26:27], v[28:29]
    dd 0xbf880f9f    ; 01f88: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340048, 0x00001a4d    ; 01f8c: ds_store_b32 v77, v26 offset:72
    dd 0xa9824026    ; 01f94: s_add_nc_u64 s[2:3], s[38:39], s[64:65]
    dd 0xd834006c, 0x00002264    ; 01f98: ds_store_b32 v100, v34 offset:108
    dd 0xd834006c, 0x00001b4d    ; 01fa0: ds_store_b32 v77, v27 offset:108
    dd 0x84008138    ; 01fa8: s_lshl_b32 s0, s56, 1
    dd 0xaa84ff1e, 0x00002800    ; 01fac: s_mul_u64 s[4:5], s[30:31], 0x2800
    dd 0xa9820002    ; 01fb4: s_add_nc_u64 s[2:3], s[2:3], s[0:1]
    dd 0x30020281    ; 01fb8: v_lshlrev_b32_e32 v1, 1, v1
    dd 0xbea30001    ; 01fbc: s_mov_b32 s35, s1
    dd 0xbf8700a9    ; 01fc0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xa9822202    ; 01fc4: s_add_nc_u64 s[2:3], s[2:3], s[34:35]
    dd 0xa9840434    ; 01fc8: s_add_nc_u64 s[4:5], s[52:53], s[4:5]
    dd 0xd6350001, 0x0405fe28, 0x00001020    ; 01fcc: v_mad_u32 v1, s40, 0x1020, v1
    dd 0xbf850003    ; 01fd8: s_clause 0x3
    dd 0xee074002, 0x03000000, 0x00000038    ; 01fdc: global_store_b128 v56, v[6:9], s[2:3]
    dd 0xee074002, 0x01000000, 0x00280038    ; 01fe8: global_store_b128 v56, v[2:5], s[2:3] offset:10240
    dd 0xee074002, 0x07000000, 0x00500038    ; 01ff4: global_store_b128 v56, v[14:17], s[2:3] offset:20480
    dd 0xee074002, 0x05000000, 0x00780038    ; 02000: global_store_b128 v56, v[10:13], s[2:3] offset:30720
    dd 0xa9800004    ; 0200c: s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    dd 0xbf870009    ; 02010: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9802200    ; 02014: s_add_nc_u64 s[0:1], s[0:1], s[34:35]
    dd 0xbf880f9f    ; 02018: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c2400, 0x00000601    ; 0201c: ds_store_b128 v1, v[6:9] offset:9216
    dd 0xee074000, 0x0b000000, 0x00000038    ; 02024: global_store_b128 v56, v[22:25], s[0:1]
    dd 0xdb7c2800, 0x00000201    ; 02030: ds_store_b128 v1, v[2:5] offset:10240
    dd 0xdb7c2c00, 0x00000e01    ; 02038: ds_store_b128 v1, v[14:17] offset:11264
    dd 0xdb7c3000, 0x00000a01    ; 02040: ds_store_b128 v1, v[10:13] offset:12288
    dd 0xbfc60000    ; 02048: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0204c: s_barrier_signal -1
    dd 0xbfc00001    ; 02050: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 02054: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3634009f    ; 02058: v_and_b32_e32 v26, 31, v0
    dd 0x7c9800ff, 0x00000100    ; 0205c: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0x32360085    ; 02064: v_lshrrev_b32_e32 v27, 5, v0
    dd 0xbf870003    ; 02068: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd44c0000, 0x02023488    ; 0206c: v_cmp_gt_u32_e64 s0, 8, v26
    dd 0x8b01006a    ; 02074: s_and_b32 s1, vcc_lo, s0
    dd 0xbf94ffff    ; 02078: s_barrier_wait 0xffff
    dd 0xbe802001    ; 0207c: s_and_saveexec_b32 s0, s1
    dd 0xd7600012, 0x02010966    ; 02080: v_readlane_b32 s18, v102, 4
    dd 0xd7600013, 0x02010b66    ; 02088: v_readlane_b32 s19, v102, 5
    dd 0xd7600014, 0x02010166    ; 02090: v_readlane_b32 s20, v102, 0
    dd 0xd7600015, 0x02010366    ; 02098: v_readlane_b32 s21, v102, 1
    dd 0xd7600016, 0x02010566    ; 020a0: v_readlane_b32 s22, v102, 2
    dd 0xd7600017, 0x02010766    ; 020a8: v_readlane_b32 s23, v102, 3
    dd 0xbfa50076    ; 020b0: s_cbranch_execz 118
    dd 0x360200ff, 0x000000e0    ; 020b4: v_and_b32_e32 v1, 0xe0, v0
    dd 0xcf452082, 0x001a009f, 0x0254002a    ; 020bc: v_dual_lshlrev_b32 v42, 2, v26 :: v_dual_bitop2_b32 v2, 31, v0 bitop3:0x54
    dd 0xbf870112    ; 020c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x160202a4    ; 020cc: v_mul_u32_u24_e32 v1, 36, v1
    dd 0xd60b0002, 0x04a94902    ; 020d0: v_mad_u32_u24 v2, v2, 36, v42
    dd 0xbf870002    ; 020d8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3802032a    ; 020dc: v_or_b32_e32 v1, v42, v1
    dd 0xbf881f9f    ; 020e0: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x2b000002    ; 020e4: ds_load_b32 v43, v2
    dd 0xbf880f83    ; 020ec: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8dc0900, 0x02000001    ; 020f0: ds_load_2addr_b32 v[2:3], v1 offset1:9
    dd 0xd8dc1b12, 0x04000001    ; 020f8: ds_load_2addr_b32 v[4:5], v1 offset0:18 offset1:27
    dd 0xd8dc2d24, 0x06000001    ; 02100: ds_load_2addr_b32 v[6:7], v1 offset0:36 offset1:45
    dd 0xd8dc3f36, 0x08000001    ; 02108: ds_load_2addr_b32 v[8:9], v1 offset0:54 offset1:63
    dd 0xd8dc5148, 0x0a000001    ; 02110: ds_load_2addr_b32 v[10:11], v1 offset0:72 offset1:81
    dd 0xd8dc635a, 0x0c000001    ; 02118: ds_load_2addr_b32 v[12:13], v1 offset0:90 offset1:99
    dd 0xd8dc756c, 0x0e000001    ; 02120: ds_load_2addr_b32 v[14:15], v1 offset0:108 offset1:117
    dd 0xd8dc877e, 0x10000001    ; 02128: ds_load_2addr_b32 v[16:17], v1 offset0:126 offset1:135
    dd 0xd8dc9990, 0x1c000001    ; 02130: ds_load_2addr_b32 v[28:29], v1 offset0:144 offset1:153
    dd 0xbfc00000    ; 02138: s_wait_loadcnt 0x0
    dd 0xd8dcaba2, 0x1e000001    ; 0213c: ds_load_2addr_b32 v[30:31], v1 offset0:162 offset1:171
    dd 0xd8dcbdb4, 0x20000001    ; 02144: ds_load_2addr_b32 v[32:33], v1 offset0:180 offset1:189
    dd 0xd8dccfc6, 0x22000001    ; 0214c: ds_load_2addr_b32 v[34:35], v1 offset0:198 offset1:207
    dd 0xd8dce1d8, 0x24000001    ; 02154: ds_load_2addr_b32 v[36:37], v1 offset0:216 offset1:225
    dd 0xd8dcf3ea, 0x26000001    ; 0215c: ds_load_2addr_b32 v[38:39], v1 offset0:234 offset1:243
    dd 0xd8d80438, 0x2c000001    ; 02164: ds_load_b32 v44, v1 offset:1080
    dd 0xbf88ff83    ; 0216c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a0202ff, 0x00000200    ; 02170: v_add_nc_u32_e32 v1, 0x200, v1
    dd 0xbf880f9f    ; 02178: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc857c, 0x28000001    ; 0217c: ds_load_2addr_b32 v[40:41], v1 offset0:124 offset1:133
    dd 0xbfc6000f    ; 02184: s_wait_dscnt 0xf
    dd 0xbf88ff83    ; 02188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xc9080480, 0x01020680    ; 0218c: v_dual_add_f32 v1, 0, v2 :: v_dual_add_f32 v2, 0, v3
    dd 0xbfc6000e    ; 02194: s_wait_dscnt 0xe
    dd 0xbf870111    ; 02198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf444085, 0x001b0101, 0x01000403    ; 0219c: v_dual_lshlrev_b32 v3, 5, v27 :: v_dual_add_f32 v1, v1, v4
    dd 0x06040b02    ; 021a8: v_add_f32_e32 v2, v2, v5
    dd 0xbf870122    ; 021ac: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6550003, 0x03fe5503, 0x00013c80    ; 021b0: v_add3_u32 v3, v3, v42, 0x13c80
    dd 0xbfc6000d    ; 021bc: s_wait_dscnt 0xd
    dd 0xc9080d01, 0x01020f02    ; 021c0: v_dual_add_f32 v1, v1, v6 :: v_dual_add_f32 v2, v2, v7
    dd 0xbfc6000c    ; 021c8: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 021cc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9081101, 0x01021302    ; 021d0: v_dual_add_f32 v1, v1, v8 :: v_dual_add_f32 v2, v2, v9
    dd 0xbfc6000b    ; 021d8: s_wait_dscnt 0xb
    dd 0xc9081501, 0x01021702    ; 021dc: v_dual_add_f32 v1, v1, v10 :: v_dual_add_f32 v2, v2, v11
    dd 0xbfc6000a    ; 021e4: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 021e8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9081901, 0x01021b02    ; 021ec: v_dual_add_f32 v1, v1, v12 :: v_dual_add_f32 v2, v2, v13
    dd 0xbfc60009    ; 021f4: s_wait_dscnt 0x9
    dd 0xc9081d01, 0x01021f02    ; 021f8: v_dual_add_f32 v1, v1, v14 :: v_dual_add_f32 v2, v2, v15
    dd 0xbfc60008    ; 02200: s_wait_dscnt 0x8
    dd 0xbf8700a1    ; 02204: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9082101, 0x01022302    ; 02208: v_dual_add_f32 v1, v1, v16 :: v_dual_add_f32 v2, v2, v17
    dd 0xbfc60007    ; 02210: s_wait_dscnt 0x7
    dd 0xc9083901, 0x01023b02    ; 02214: v_dual_add_f32 v1, v1, v28 :: v_dual_add_f32 v2, v2, v29
    dd 0xbfc60006    ; 0221c: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 02220: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083d01, 0x01023f02    ; 02224: v_dual_add_f32 v1, v1, v30 :: v_dual_add_f32 v2, v2, v31
    dd 0xbfc60005    ; 0222c: s_wait_dscnt 0x5
    dd 0xc9084101, 0x01024302    ; 02230: v_dual_add_f32 v1, v1, v32 :: v_dual_add_f32 v2, v2, v33
    dd 0xbfc60004    ; 02238: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0223c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084501, 0x01024702    ; 02240: v_dual_add_f32 v1, v1, v34 :: v_dual_add_f32 v2, v2, v35
    dd 0xbfc60003    ; 02248: s_wait_dscnt 0x3
    dd 0xc9084901, 0x01024b02    ; 0224c: v_dual_add_f32 v1, v1, v36 :: v_dual_add_f32 v2, v2, v37
    dd 0xbfc60002    ; 02254: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 02258: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084d01, 0x01024f02    ; 0225c: v_dual_add_f32 v1, v1, v38 :: v_dual_add_f32 v2, v2, v39
    dd 0xbfc60000    ; 02264: s_wait_dscnt 0x0
    dd 0xc9085101, 0x01025302    ; 02268: v_dual_add_f32 v1, v1, v40 :: v_dual_add_f32 v2, v2, v41
    dd 0xbf870091    ; 02270: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9085901, 0x01025702    ; 02274: v_dual_add_f32 v1, v1, v44 :: v_dual_add_f32 v2, v2, v43
    dd 0x06020501    ; 0227c: v_add_f32_e32 v1, v1, v2
    dd 0xbf880f9f    ; 02280: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000103    ; 02284: ds_store_b32 v3, v1
    dd 0x8c7e007e    ; 0228c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfcb0001    ; 02290: s_wait_tensorcnt 0x1
    dd 0x7e04051b    ; 02294: v_readfirstlane_b32 s2, v27
    dd 0xcf552084, 0x001a008f, 0x1d400039    ; 02298: v_dual_lshrrev_b32 v57, 4, v26 :: v_dual_bitop2_b32 v29, 15, v0 bitop3:0x40
    dd 0x36380083    ; 022a4: v_and_b32_e32 v28, 3, v0
    dd 0xbf88ff83    ; 022a8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36020087    ; 022ac: v_and_b32_e32 v1, 7, v0
    dd 0xbe880081    ; 022b0: s_mov_b32 s8, 1
    dd 0xbe870080    ; 022b4: s_mov_b32 s7, 0
    dd 0x30047285    ; 022b8: v_lshlrev_b32_e32 v2, 5, v57
    dd 0x160638ff, 0x00001020    ; 022bc: v_mul_u32_u24_e32 v3, 0x1020, v28
    dd 0x160802ff, 0x00000090    ; 022c4: v_mul_u32_u24_e32 v4, 0x90, v1
    dd 0x960dff02, 0x00001b00    ; 022cc: s_mul_i32 s13, s2, 0x1b00
    dd 0x85068102    ; 022d4: s_lshr_b32 s6, s2, 1
    dd 0xd60b0001, 0x0035ff1d, 0x00000090    ; 022d8: v_mad_u32_u24 v1, v29, 0x90, s13
    dd 0xd6570003, 0x040d211a    ; 022e4: v_and_or_b32 v3, v26, 16, v3
    dd 0xd655003a, 0x040a080d    ; 022ec: v_add3_u32 v58, s13, v4, v2
    dd 0x8109ff0d, 0x00006480    ; 022f4: s_add_co_i32 s9, s13, 0x6480
    dd 0xaa80ff06, 0x00005000    ; 022fc: s_mul_u64 s[0:1], s[6:7], 0x5000
    dd 0x4a760501    ; 02304: v_add_nc_u32_e32 v59, v1, v2
    dd 0xd646003c, 0x040d1202    ; 02308: v_lshl_add_u32 v60, s2, 9, v3
    dd 0xbfc00000    ; 02310: s_wait_loadcnt 0x0
    dd 0xbf882f9f    ; 02314: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc6d80, 0x1e00003a    ; 02318: ds_load_b128 v[30:33], v58 offset:28032
    dd 0xdbfc6d90, 0x2200003a    ; 02320: ds_load_b128 v[34:37], v58 offset:28048
    dd 0xbf881f9f    ; 02328: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6480, 0x2600003b    ; 0232c: ds_load_b128 v[38:41], v59 offset:25728
    dd 0xbf880f9f    ; 02334: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x2a00003c    ; 02338: ds_load_b128 v[42:45], v60 offset:9216
    dd 0xdbfc6490, 0x2e00003b    ; 02340: ds_load_b128 v[46:49], v59 offset:25744
    dd 0xbe8300ff, 0xffff0000    ; 02348: s_mov_b32 s3, 0xffff0000
    dd 0xbfc60001    ; 02350: s_wait_dscnt 0x1
    dd 0xcf452090, 0x002a0003, 0x33402a32    ; 02354: v_dual_lshlrev_b32 v50, 16, v42 :: v_dual_bitop2_b32 v51, s3, v42 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 02360: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 02368: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002b0003, 0x2b402b2a    ; 0236c: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s3, v43 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 02378: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x002c0003, 0x35402c34    ; 02380: v_dual_lshlrev_b32 v52, 16, v44 :: v_dual_bitop2_b32 v53, s3, v44 bitop3:0x40
    dd 0xcc5d0002, 0x1a024d32    ; 0238c: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[38:39], 0
    dd 0xcc5d000a, 0x1a023d32    ; 02394: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[30:31], 0
    dd 0xbe8300ff, 0xffff0000    ; 0239c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870199    ; 023a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x002d0003, 0x1f402d1e    ; 023a8: v_dual_lshlrev_b32 v30, 16, v45 :: v_dual_bitop2_b32 v31, s3, v45 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a512a    ; 023b4: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[40:41], v[2:9]
    dd 0xbf870123    ; 023bc: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a412a    ; 023c0: v_wmma_f32_16x16x4_f32 v[10:17], v[42:43], v[32:33], v[10:17]
    dd 0xbfc60000    ; 023c8: s_wait_dscnt 0x0
    dd 0xcc5d0002, 0x1c0a5d34    ; 023cc: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[46:47], v[2:9]
    dd 0xbf870112    ; 023d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a4534    ; 023d8: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[34:35], v[10:17]
    dd 0xcc5d0002, 0x1c0a611e    ; 023e0: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[48:49], v[2:9]
    dd 0xbf870002    ; 023e8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a491e    ; 023ec: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[36:37], v[10:17]
    dd 0xbf880f9f    ; 023f4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2420, 0x1e00003c    ; 023f8: ds_load_b128 v[30:33], v60 offset:9248
    dd 0xdbfc64c0, 0x2200003b    ; 02400: ds_load_b128 v[34:37], v59 offset:25792
    dd 0xdbfc64d0, 0x2600003b    ; 02408: ds_load_b128 v[38:41], v59 offset:25808
    dd 0xdbfc6dc0, 0x2a00003a    ; 02410: ds_load_b128 v[42:45], v58 offset:28096
    dd 0xdbfc6dd0, 0x2e00003a    ; 02418: ds_load_b128 v[46:49], v58 offset:28112
    dd 0xbe8300ff, 0xffff0000    ; 02420: s_mov_b32 s3, 0xffff0000
    dd 0xbfc60004    ; 02428: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0003, 0x33401e32    ; 0242c: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s3, v30 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 02438: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 02440: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0003, 0x1f401f1e    ; 02444: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s3, v31 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 02450: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00200003, 0x35402034    ; 02458: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s3, v32 bitop3:0x40
    dd 0xbfc60003    ; 02464: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02468: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02470: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02474: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8300ff, 0xffff0000    ; 0247c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870199    ; 02484: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210003, 0x21402120    ; 02488: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s3, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02494: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 0249c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 024a0: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 024a8: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 024b0: s_wait_dscnt 0x0
    dd 0xbf870112    ; 024b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 024b8: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 024c0: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 024c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 024cc: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xa98a002c    ; 024d4: s_add_nc_u64 s[10:11], s[44:45], s[0:1]
    dd 0x84038a02    ; 024d8: s_lshl_b32 s3, s2, 10
    dd 0xbe8500ff, 0x00014000    ; 024dc: s_mov_b32 s5, 0x14000
    dd 0xbe840098    ; 024e4: s_mov_b32 s4, 24
    dd 0xbe8200ff, 0x00180000    ; 024e8: s_mov_b32 s2, 0x180000
    dd 0xbfc60000    ; 024f0: s_wait_dscnt 0x0
    dd 0xbe8100ff, 0x00800000    ; 024f4: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 024fc: s_mov_b32 s0, 0x7100000
    dd 0xd760000e, 0x02010d66    ; 02504: v_readlane_b32 s14, v102, 6
    dd 0xd760000f, 0x02010f66    ; 0250c: v_readlane_b32 s15, v102, 7
    dd 0xa98a0e0a    ; 02514: s_add_nc_u64 s[10:11], s[10:11], s[14:15]
    dd 0x8b06ff03, 0x00000400    ; 02518: s_and_b32 s6, s3, 0x400
    dd 0xbe830001    ; 02520: s_mov_b32 s3, s1
    dd 0xa990060a    ; 02524: s_add_nc_u64 s[16:17], s[10:11], s[6:7]
    dd 0xbe8600ff, 0x00010000    ; 02528: s_mov_b32 s6, 0x10000
    dd 0xa98aff10, 0x00000100    ; 02530: s_add_nc_u64 s[10:11], s[16:17], 0x100
    dd 0xbf870499    ; 02538: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 0253c: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 02544: s_bitset1_b32 s11, 31
    dd 0xbf870009    ; 02548: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 0254c: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02558: v_nop
    dd 0xbfcb0001    ; 0255c: s_wait_tensorcnt 0x1
    dd 0xbf882f9f    ; 02560: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2440, 0x1e00003c    ; 02564: ds_load_b128 v[30:33], v60 offset:9280
    dd 0xdbfc7200, 0x2200003b    ; 0256c: ds_load_b128 v[34:37], v59 offset:29184
    dd 0xdbfc7210, 0x2600003b    ; 02574: ds_load_b128 v[38:41], v59 offset:29200
    dd 0xdbfc7b00, 0x2a00003a    ; 0257c: ds_load_b128 v[42:45], v58 offset:31488
    dd 0xdbfc7b10, 0x2e00003a    ; 02584: ds_load_b128 v[46:49], v58 offset:31504
    dd 0xbe8a00ff, 0xffff0000    ; 0258c: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02594: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02598: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 025a4: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 025ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 025b0: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 025bc: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 025c4: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 025d0: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 025d4: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 025dc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 025e0: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 025e8: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 025f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 025f4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02600: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02608: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 0260c: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02614: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 0261c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02620: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02624: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 0262c: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 02634: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 02638: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 02640: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2460, 0x1e00003c    ; 02644: ds_load_b128 v[30:33], v60 offset:9312
    dd 0xdbfc7240, 0x2200003b    ; 0264c: ds_load_b128 v[34:37], v59 offset:29248
    dd 0xdbfc7250, 0x2600003b    ; 02654: ds_load_b128 v[38:41], v59 offset:29264
    dd 0xdbfc7b40, 0x2a00003a    ; 0265c: ds_load_b128 v[42:45], v58 offset:31552
    dd 0xdbfc7b50, 0x2e00003a    ; 02664: ds_load_b128 v[46:49], v58 offset:31568
    dd 0xbe8a00ff, 0xffff0000    ; 0266c: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02674: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02678: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02684: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 0268c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 02690: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 0269c: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 026a4: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 026b0: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 026b4: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 026bc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 026c0: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 026c8: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 026d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 026d4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 026e0: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 026e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 026ec: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 026f4: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 026fc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02700: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02704: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 0270c: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf8704d2    ; 02714: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6120    ; 02718: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfc60000    ; 02720: s_wait_dscnt 0x0
    dd 0xbe8c0008    ; 02724: s_mov_b32 s12, s8
    dd 0xb78d7200    ; 02728: s_addk_co_i32 s13, 0x7200
    dd 0xa98eff10, 0x00000180    ; 0272c: s_add_nc_u64 s[14:15], s[16:17], 0x180
    dd 0x8b0aff0f, 0x01ffffff    ; 02734: s_and_b32 s10, s15, 0x1ffffff
    dd 0xbf870499    ; 0273c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0fff0a, 0x80000000    ; 02740: s_or_b32 s15, s10, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c000c    ; 02748: tensor_load_to_lds s[12:15], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02754: v_nop
    dd 0xbfcb0001    ; 02758: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0275c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2480, 0x1e00003c    ; 02760: ds_load_b128 v[30:33], v60 offset:9344
    dd 0xdbfc6480, 0x2200003b    ; 02768: ds_load_b128 v[34:37], v59 offset:25728
    dd 0xdbfc6490, 0x2600003b    ; 02770: ds_load_b128 v[38:41], v59 offset:25744
    dd 0xdbfc6d80, 0x2a00003a    ; 02778: ds_load_b128 v[42:45], v58 offset:28032
    dd 0xdbfc6d90, 0x2e00003a    ; 02780: ds_load_b128 v[46:49], v58 offset:28048
    dd 0xbe8a00ff, 0xffff0000    ; 02788: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02790: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02794: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 027a0: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 027a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 027ac: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 027b8: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 027c0: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 027cc: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 027d0: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 027d8: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 027dc: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 027e4: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 027ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 027f0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 027fc: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02804: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02808: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02810: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02818: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0281c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02820: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02828: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 02830: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 02834: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 0283c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24a0, 0x1e00003c    ; 02840: ds_load_b128 v[30:33], v60 offset:9376
    dd 0xdbfc64c0, 0x2200003b    ; 02848: ds_load_b128 v[34:37], v59 offset:25792
    dd 0xdbfc64d0, 0x2600003b    ; 02850: ds_load_b128 v[38:41], v59 offset:25808
    dd 0xdbfc6dc0, 0x2a00003a    ; 02858: ds_load_b128 v[42:45], v58 offset:28096
    dd 0xdbfc6dd0, 0x2e00003a    ; 02860: ds_load_b128 v[46:49], v58 offset:28112
    dd 0xbe8a00ff, 0xffff0000    ; 02868: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02870: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02874: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02880: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 02888: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 0288c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02898: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 028a0: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 028ac: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 028b0: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 028b8: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 028bc: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 028c4: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 028cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 028d0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 028dc: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 028e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 028e8: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 028f0: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 028f8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 028fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02900: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02908: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf8704b2    ; 02910: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6120    ; 02914: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfc60000    ; 0291c: s_wait_dscnt 0x0
    dd 0xa98aff10, 0x00000200    ; 02920: s_add_nc_u64 s[10:11], s[16:17], 0x200
    dd 0x8b0bff0b, 0x01ffffff    ; 02928: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbf870499    ; 02930: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8b129f    ; 02934: s_bitset1_b32 s11, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 02938: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02944: v_nop
    dd 0xbfcb0001    ; 02948: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0294c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24c0, 0x1e00003c    ; 02950: ds_load_b128 v[30:33], v60 offset:9408
    dd 0xdbfc7200, 0x2200003b    ; 02958: ds_load_b128 v[34:37], v59 offset:29184
    dd 0xdbfc7210, 0x2600003b    ; 02960: ds_load_b128 v[38:41], v59 offset:29200
    dd 0xdbfc7b00, 0x2a00003a    ; 02968: ds_load_b128 v[42:45], v58 offset:31488
    dd 0xdbfc7b10, 0x2e00003a    ; 02970: ds_load_b128 v[46:49], v58 offset:31504
    dd 0xbe8a00ff, 0xffff0000    ; 02978: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02980: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02984: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02990: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 02998: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 0299c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 029a8: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 029b0: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 029bc: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 029c0: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 029c8: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 029cc: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 029d4: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 029dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 029e0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 029ec: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 029f4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 029f8: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02a00: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02a08: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02a0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02a10: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02a18: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 02a20: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 02a24: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 02a2c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24e0, 0x1e00003c    ; 02a30: ds_load_b128 v[30:33], v60 offset:9440
    dd 0xdbfc7240, 0x2200003b    ; 02a38: ds_load_b128 v[34:37], v59 offset:29248
    dd 0xdbfc7250, 0x2600003b    ; 02a40: ds_load_b128 v[38:41], v59 offset:29264
    dd 0xdbfc7b40, 0x2a00003a    ; 02a48: ds_load_b128 v[42:45], v58 offset:31552
    dd 0xdbfc7b50, 0x2e00003a    ; 02a50: ds_load_b128 v[46:49], v58 offset:31568
    dd 0xbe8a00ff, 0xffff0000    ; 02a58: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02a60: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02a64: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02a70: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 02a78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 02a7c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02a88: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 02a90: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 02a9c: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02aa0: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02aa8: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02aac: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 02ab4: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 02abc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 02ac0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02acc: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02ad4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02ad8: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02ae0: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02ae8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02aec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02af0: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02af8: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf8704b2    ; 02b00: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6120    ; 02b04: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfc60000    ; 02b0c: s_wait_dscnt 0x0
    dd 0xa98eff10, 0x00000280    ; 02b10: s_add_nc_u64 s[14:15], s[16:17], 0x280
    dd 0x8b0aff0f, 0x01ffffff    ; 02b18: s_and_b32 s10, s15, 0x1ffffff
    dd 0xbf870499    ; 02b20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0fff0a, 0x80000000    ; 02b24: s_or_b32 s15, s10, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c000c    ; 02b2c: tensor_load_to_lds s[12:15], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02b38: v_nop
    dd 0xbfcb0001    ; 02b3c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 02b40: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2500, 0x1e00003c    ; 02b44: ds_load_b128 v[30:33], v60 offset:9472
    dd 0xdbfc6480, 0x2200003b    ; 02b4c: ds_load_b128 v[34:37], v59 offset:25728
    dd 0xdbfc6490, 0x2600003b    ; 02b54: ds_load_b128 v[38:41], v59 offset:25744
    dd 0xdbfc6d80, 0x2a00003a    ; 02b5c: ds_load_b128 v[42:45], v58 offset:28032
    dd 0xdbfc6d90, 0x2e00003a    ; 02b64: ds_load_b128 v[46:49], v58 offset:28048
    dd 0xbe8a00ff, 0xffff0000    ; 02b6c: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02b74: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02b78: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02b84: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 02b8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 02b90: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02b9c: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 02ba4: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 02bb0: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02bb4: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02bbc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02bc0: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 02bc8: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 02bd0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 02bd4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02be0: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02be8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02bec: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02bf4: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02bfc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02c00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02c04: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02c0c: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 02c14: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 02c18: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 02c20: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2520, 0x1e00003c    ; 02c24: ds_load_b128 v[30:33], v60 offset:9504
    dd 0xdbfc64c0, 0x2200003b    ; 02c2c: ds_load_b128 v[34:37], v59 offset:25792
    dd 0xdbfc64d0, 0x2600003b    ; 02c34: ds_load_b128 v[38:41], v59 offset:25808
    dd 0xdbfc6dc0, 0x2a00003a    ; 02c3c: ds_load_b128 v[42:45], v58 offset:28096
    dd 0xdbfc6dd0, 0x2e00003a    ; 02c44: ds_load_b128 v[46:49], v58 offset:28112
    dd 0xbe8a00ff, 0xffff0000    ; 02c4c: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60004    ; 02c54: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e000a, 0x33401e32    ; 02c58: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s10, v30 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02c64: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 02c6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f000a, 0x1f401f1e    ; 02c70: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s10, v31 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 02c7c: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x0020000a, 0x35402034    ; 02c84: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s10, v32 bitop3:0x40
    dd 0xbfc60003    ; 02c90: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02c94: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02c9c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02ca0: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8a00ff, 0xffff0000    ; 02ca8: s_mov_b32 s10, 0xffff0000
    dd 0xbf870199    ; 02cb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0021000a, 0x21402120    ; 02cb4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s10, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02cc0: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02cc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02ccc: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02cd4: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02cdc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02ce0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02ce4: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02cec: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf8704b2    ; 02cf4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6120    ; 02cf8: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfc60000    ; 02d00: s_wait_dscnt 0x0
    dd 0xa98aff10, 0x00000300    ; 02d04: s_add_nc_u64 s[10:11], s[16:17], 0x300
    dd 0x8b0bff0b, 0x01ffffff    ; 02d0c: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbf870499    ; 02d14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8b129f    ; 02d18: s_bitset1_b32 s11, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 02d1c: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02d28: v_nop
    dd 0xbfcb0001    ; 02d2c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 02d30: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2540, 0x1e00003c    ; 02d34: ds_load_b128 v[30:33], v60 offset:9536
    dd 0xdbfc7200, 0x2200003b    ; 02d3c: ds_load_b128 v[34:37], v59 offset:29184
    dd 0xdbfc7210, 0x2600003b    ; 02d44: ds_load_b128 v[38:41], v59 offset:29200
    dd 0xdbfc7b00, 0x2a00003a    ; 02d4c: ds_load_b128 v[42:45], v58 offset:31488
    dd 0xdbfc7b10, 0x2e00003a    ; 02d54: ds_load_b128 v[46:49], v58 offset:31504
    dd 0xbe8900ff, 0xffff0000    ; 02d5c: s_mov_b32 s9, 0xffff0000
    dd 0xbfc60004    ; 02d64: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0009, 0x33401e32    ; 02d68: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s9, v30 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 02d74: s_mov_b32 s9, 0xffff0000
    dd 0xbf8704a9    ; 02d7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0009, 0x1f401f1e    ; 02d80: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s9, v31 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 02d8c: s_mov_b32 s9, 0xffff0000
    dd 0xcf452090, 0x00200009, 0x35402034    ; 02d94: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s9, v32 bitop3:0x40
    dd 0xbfc60003    ; 02da0: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02da4: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02dac: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02db0: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8900ff, 0xffff0000    ; 02db8: s_mov_b32 s9, 0xffff0000
    dd 0xbf870199    ; 02dc0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210009, 0x21402120    ; 02dc4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s9, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02dd0: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02dd8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02ddc: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02de4: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02dec: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02df0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02df4: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02dfc: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 02e04: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 02e08: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 02e10: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2560, 0x1e00003c    ; 02e14: ds_load_b128 v[30:33], v60 offset:9568
    dd 0xdbfc7240, 0x2200003b    ; 02e1c: ds_load_b128 v[34:37], v59 offset:29248
    dd 0xdbfc7250, 0x2600003b    ; 02e24: ds_load_b128 v[38:41], v59 offset:29264
    dd 0xdbfc7b40, 0x2a00003a    ; 02e2c: ds_load_b128 v[42:45], v58 offset:31552
    dd 0xdbfc7b50, 0x2e00003a    ; 02e34: ds_load_b128 v[46:49], v58 offset:31568
    dd 0xbe8900ff, 0xffff0000    ; 02e3c: s_mov_b32 s9, 0xffff0000
    dd 0xbfc60004    ; 02e44: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0009, 0x33401e32    ; 02e48: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s9, v30 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 02e54: s_mov_b32 s9, 0xffff0000
    dd 0xbf8704a9    ; 02e5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0009, 0x1f401f1e    ; 02e60: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s9, v31 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 02e6c: s_mov_b32 s9, 0xffff0000
    dd 0xcf452090, 0x00200009, 0x35402034    ; 02e74: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s9, v32 bitop3:0x40
    dd 0xbfc60003    ; 02e80: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02e84: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02e8c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02e90: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8900ff, 0xffff0000    ; 02e98: s_mov_b32 s9, 0xffff0000
    dd 0xbf870199    ; 02ea0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210009, 0x21402120    ; 02ea4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s9, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02eb0: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02eb8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02ebc: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02ec4: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02ecc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02ed0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02ed4: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02edc: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf8704c2    ; 02ee4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6120    ; 02ee8: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfc60000    ; 02ef0: s_wait_dscnt 0x0
    dd 0xbe89000d    ; 02ef4: s_mov_b32 s9, s13
    dd 0xa98aff10, 0x00000380    ; 02ef8: s_add_nc_u64 s[10:11], s[16:17], 0x380
    dd 0x8b0bff0b, 0x01ffffff    ; 02f00: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbf870499    ; 02f08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8b129f    ; 02f0c: s_bitset1_b32 s11, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 02f10: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02f1c: v_nop
    dd 0xbfcb0001    ; 02f20: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 02f24: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2580, 0x1e00003c    ; 02f28: ds_load_b128 v[30:33], v60 offset:9600
    dd 0xdbfc6480, 0x2200003b    ; 02f30: ds_load_b128 v[34:37], v59 offset:25728
    dd 0xdbfc6490, 0x2600003b    ; 02f38: ds_load_b128 v[38:41], v59 offset:25744
    dd 0xdbfc6d80, 0x2a00003a    ; 02f40: ds_load_b128 v[42:45], v58 offset:28032
    dd 0xdbfc6d90, 0x2e00003a    ; 02f48: ds_load_b128 v[46:49], v58 offset:28048
    dd 0xbe8000ff, 0xffff0000    ; 02f50: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60004    ; 02f58: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0000, 0x33401e32    ; 02f5c: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s0, v30 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 02f68: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 02f70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0000, 0x1f401f1e    ; 02f74: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s0, v31 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 02f80: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00200000, 0x35402034    ; 02f88: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s0, v32 bitop3:0x40
    dd 0xbfc60003    ; 02f94: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 02f98: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 02fa0: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 02fa4: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 02fac: s_mov_b32 s0, 0xffff0000
    dd 0xbf870199    ; 02fb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210000, 0x21402120    ; 02fb8: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s0, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 02fc4: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 02fcc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 02fd0: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 02fd8: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 02fe0: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02fe4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 02fe8: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 02ff0: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 02ff8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 02ffc: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 03004: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25a0, 0x1e00003c    ; 03008: ds_load_b128 v[30:33], v60 offset:9632
    dd 0xdbfc64c0, 0x2200003b    ; 03010: ds_load_b128 v[34:37], v59 offset:25792
    dd 0xdbfc64d0, 0x2600003b    ; 03018: ds_load_b128 v[38:41], v59 offset:25808
    dd 0xdbfc6dc0, 0x2a00003a    ; 03020: ds_load_b128 v[42:45], v58 offset:28096
    dd 0xdbfc6dd0, 0x2e00003a    ; 03028: ds_load_b128 v[46:49], v58 offset:28112
    dd 0xbe8000ff, 0xffff0000    ; 03030: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60004    ; 03038: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0000, 0x33401e32    ; 0303c: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s0, v30 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03048: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 03050: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0000, 0x1f401f1e    ; 03054: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s0, v31 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03060: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00200000, 0x35402034    ; 03068: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s0, v32 bitop3:0x40
    dd 0xbfc60003    ; 03074: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 03078: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 03080: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 03084: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 0308c: s_mov_b32 s0, 0xffff0000
    dd 0xbf870199    ; 03094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210000, 0x21402120    ; 03098: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s0, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 030a4: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 030ac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 030b0: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 030b8: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 030c0: s_wait_dscnt 0x0
    dd 0xbf870112    ; 030c4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 030c8: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 030d0: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 030d8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 030dc: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfcb0000    ; 030e4: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 030e8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25c0, 0x1e00003c    ; 030ec: ds_load_b128 v[30:33], v60 offset:9664
    dd 0xdbfc7200, 0x2200003b    ; 030f4: ds_load_b128 v[34:37], v59 offset:29184
    dd 0xdbfc7210, 0x2600003b    ; 030fc: ds_load_b128 v[38:41], v59 offset:29200
    dd 0xdbfc7b00, 0x2a00003a    ; 03104: ds_load_b128 v[42:45], v58 offset:31488
    dd 0xdbfc7b10, 0x2e00003a    ; 0310c: ds_load_b128 v[46:49], v58 offset:31504
    dd 0xbe8000ff, 0xffff0000    ; 03114: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60004    ; 0311c: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0000, 0x33401e32    ; 03120: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s0, v30 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0312c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 03134: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0000, 0x1f401f1e    ; 03138: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s0, v31 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03144: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00200000, 0x35402034    ; 0314c: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s0, v32 bitop3:0x40
    dd 0xbfc60003    ; 03158: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 0315c: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 03164: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 03168: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 03170: s_mov_b32 s0, 0xffff0000
    dd 0xbf870199    ; 03178: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210000, 0x21402120    ; 0317c: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s0, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 03188: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 03190: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 03194: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 0319c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 031a4: s_wait_dscnt 0x0
    dd 0xbf870112    ; 031a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 031ac: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 031b4: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 031bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 031c0: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbf880f9f    ; 031c8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25e0, 0x1e00003c    ; 031cc: ds_load_b128 v[30:33], v60 offset:9696
    dd 0xdbfc7240, 0x2200003b    ; 031d4: ds_load_b128 v[34:37], v59 offset:29248
    dd 0xdbfc7250, 0x2600003b    ; 031dc: ds_load_b128 v[38:41], v59 offset:29264
    dd 0xdbfc7b40, 0x2a00003a    ; 031e4: ds_load_b128 v[42:45], v58 offset:31552
    dd 0xdbfc7b50, 0x2e00003a    ; 031ec: ds_load_b128 v[46:49], v58 offset:31568
    dd 0xbe8000ff, 0xffff0000    ; 031f4: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60004    ; 031fc: s_wait_dscnt 0x4
    dd 0xcf452090, 0x001e0000, 0x33401e32    ; 03200: v_dual_lshlrev_b32 v50, 16, v30 :: v_dual_bitop2_b32 v51, s0, v30 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 0320c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 03214: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0000, 0x1f401f1e    ; 03218: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s0, v31 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03224: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00200000, 0x35402034    ; 0322c: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s0, v32 bitop3:0x40
    dd 0xbfc60003    ; 03238: s_wait_dscnt 0x3
    dd 0xcc5d0002, 0x1c0a4532    ; 0323c: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[34:35], v[2:9]
    dd 0xbfc60001    ; 03244: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5532    ; 03248: v_wmma_f32_16x16x4_f32 v[10:17], v[50:51], v[42:43], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 03250: s_mov_b32 s0, 0xffff0000
    dd 0xbf870199    ; 03258: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00210000, 0x21402120    ; 0325c: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s0, v33 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a491e    ; 03268: v_wmma_f32_16x16x4_f32 v[2:9], v[30:31], v[36:37], v[2:9]
    dd 0xbf870113    ; 03270: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a591e    ; 03274: v_wmma_f32_16x16x4_f32 v[10:17], v[30:31], v[44:45], v[10:17]
    dd 0xcc5d0002, 0x1c0a4d34    ; 0327c: v_wmma_f32_16x16x4_f32 v[2:9], v[52:53], v[38:39], v[2:9]
    dd 0xbfc60000    ; 03284: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03288: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d34    ; 0328c: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[46:47], v[10:17]
    dd 0xcc5d0002, 0x1c0a5120    ; 03294: v_wmma_f32_16x16x4_f32 v[2:9], v[32:33], v[40:41], v[2:9]
    dd 0xbf870002    ; 0329c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6120    ; 032a0: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[48:49], v[10:17]
    dd 0xbfc60000    ; 032a8: s_wait_dscnt 0x0
    dd 0xbe80007e    ; 032ac: s_mov_b32 s0, exec_lo
    dd 0x7d947280    ; 032b0: v_cmpx_eq_u32_e32 0, v57
    dd 0xbfa50024    ; 032b4: s_cbranch_execz 36
    dd 0x300e3a87    ; 032b8: v_lshlrev_b32_e32 v7, 7, v29
    dd 0x7c923a87    ; 032bc: v_cmp_lt_u32_e32 vcc_lo, 7, v29
    dd 0xbf8704c2    ; 032c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf514080, 0x00070101, 0x07000706    ; 032c4: v_dual_sub_nc_u32 v6, 0, v7 :: v_dual_sub_nc_u32 v7, v1, v7
    dd 0xbf880f9f    ; 032d0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346480, 0x00000207    ; 032d4: ds_store_b32 v7, v2 offset:25728
    dd 0xbe81206a    ; 032dc: s_and_saveexec_b32 s1, vcc_lo
    dd 0x8d01017e    ; 032e0: s_xor_b32 s1, exec_lo, s1
    dd 0xbf870009    ; 032e4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe812201    ; 032e8: s_or_saveexec_b32 s1, s1
    dd 0x4a3a0d01    ; 032ec: v_add_nc_u32_e32 v29, v1, v6
    dd 0x8d7e017e    ; 032f0: s_xor_b32 exec_lo, exec_lo, s1
    dd 0xbf880f9f    ; 032f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd9346580, 0x00000a1d    ; 032f8: ds_store_b64 v29, v[10:11] offset:25984
    dd 0x8c7e017e    ; 03300: s_or_b32 exec_lo, exec_lo, s1
    dd 0xd6550001, 0x03fe0d01, 0x00006484    ; 03304: v_add3_u32 v1, v1, v6, 0x6484
    dd 0xbf880f9f    ; 03310: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x00040301    ; 03314: ds_store_2addr_b32 v1, v3, v4 offset1:1
    dd 0xbe81206a    ; 0331c: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbf870009    ; 03320: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d01017e    ; 03324: s_xor_b32 s1, exec_lo, s1
    dd 0xd834648c, 0x0000051d    ; 03328: ds_store_b32 v29, v5 offset:25740
    dd 0xbe813001    ; 03330: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50004    ; 03334: s_cbranch_execz 4
    dd 0xd834648c, 0x0000051d    ; 03338: ds_store_b32 v29, v5 offset:25740
    dd 0xd9346588, 0x00000c1d    ; 03340: ds_store_b64 v29, v[12:13] offset:25992
    dd 0x8c7e007e    ; 03348: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 0334c: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 03350: s_barrier_signal -1
    dd 0xbf88ff83    ; 03354: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 03358: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf94ffff    ; 03364: s_barrier_wait 0xffff
    dd 0xbe80007e    ; 03368: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 0336c: v_cmpx_gt_u32_e32 0x68, v0
    dd 0xbfa5008b    ; 03374: s_cbranch_execz 139
    dd 0xd7394001, 0x0202028b    ; 03378: v_lshrrev_b16 v1.h, 11, v1.l op_sel:[0,0,1]
    dd 0xbf8700a1    ; 03380: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e06d781    ; 03384: v_cvt_u32_u16_e32 v3, v1.h
    dd 0xd7054801, 0x02013501    ; 03388: v_mul_lo_u16 v1.h, v1.h, 26 op_sel:[1,0,1]
    dd 0xd7041002, 0x02020300    ; 03390: v_sub_nc_u16 v2.l, v0.l, v1.h op_sel:[0,1,0]
    dd 0xbf870131    ; 03398: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd7624001, 0x0201ff02, 0x000000ff    ; 0339c: v_and_b16 v1.h, v2.l, 0xff op_sel:[0,0,1]
    dd 0x360804ff, 0x000000ff    ; 033a8: v_and_b32_e32 v4, 0xff, v2
    dd 0xbe81007e    ; 033b0: s_mov_b32 s1, exec_lo
    dd 0x7d730297    ; 033b4: v_cmpx_lt_u16_e32 23, v1.h
    dd 0x8d01017e    ; 033b8: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5002f    ; 033bc: s_cbranch_execz 47
    dd 0x300a0683    ; 033c0: v_lshlrev_b32_e32 v5, 3, v3
    dd 0xbf870091    ; 033c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460005, 0x04150504    ; 033c8: v_lshl_add_u32 v5, v4, 2, v5
    dd 0x4a140aff, 0x00013c80    ; 033d0: v_add_nc_u32_e32 v10, 0x13c80, v5
    dd 0x4a100aff, 0x00013c20    ; 033d8: v_add_nc_u32_e32 v8, 0x13c20, v5
    dd 0x4a120aff, 0x00013c40    ; 033e0: v_add_nc_u32_e32 v9, 0x13c40, v5
    dd 0x4a0a0aff, 0x00013c60    ; 033e8: v_add_nc_u32_e32 v5, 0x13c60, v5
    dd 0xbf883f9f    ; 033f0: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0800, 0x0600000a    ; 033f4: ds_load_2addr_b32 v[6:7], v10 offset1:8
    dd 0xbf882f9f    ; 033fc: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d80000, 0x0b000008    ; 03400: ds_load_b32 v11, v8
    dd 0xbf881f9f    ; 03408: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x0c000009    ; 0340c: ds_load_b32 v12, v9
    dd 0xbf880f9f    ; 03414: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x05000005    ; 03418: ds_load_b32 v5, v5
    dd 0xbf88ff87    ; 03420: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8dc1810, 0x0800000a    ; 03424: ds_load_2addr_b32 v[8:9], v10 offset0:16 offset1:24
    dd 0xbf88ff83    ; 0342c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d80080, 0x0a00000a    ; 03430: ds_load_b32 v10, v10 offset:128
    dd 0xbfc60004    ; 03438: s_wait_dscnt 0x4
    dd 0x06161680    ; 0343c: v_add_f32_e32 v11, 0, v11
    dd 0xbfc60003    ; 03440: s_wait_dscnt 0x3
    dd 0xbf8700a1    ; 03444: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0616190b    ; 03448: v_add_f32_e32 v11, v11, v12
    dd 0xbfc60002    ; 0344c: s_wait_dscnt 0x2
    dd 0x060a0b0b    ; 03450: v_add_f32_e32 v5, v11, v5
    dd 0xbf870091    ; 03454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0d05    ; 03458: v_add_f32_e32 v5, v5, v6
    dd 0x060a0f05    ; 0345c: v_add_f32_e32 v5, v5, v7
    dd 0xbfc60001    ; 03460: s_wait_dscnt 0x1
    dd 0xbf870091    ; 03464: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a1105    ; 03468: v_add_f32_e32 v5, v5, v8
    dd 0x060a1305    ; 0346c: v_add_f32_e32 v5, v5, v9
    dd 0xbfc60000    ; 03470: s_wait_dscnt 0x0
    dd 0xbf870001    ; 03474: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060a1505    ; 03478: v_add_f32_e32 v5, v5, v10
    dd 0xbe813001    ; 0347c: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50026    ; 03480: s_cbranch_execz 38
    dd 0xbf10802c    ; 03484: s_cmp_eq_u64 s[44:45], 0
    dd 0xbfa20023    ; 03488: s_cbranch_scc1 35
    dd 0x300a0682    ; 0348c: v_lshlrev_b32_e32 v5, 2, v3
    dd 0xbf870091    ; 03490: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460004, 0x04150904    ; 03494: v_lshl_add_u32 v4, v4, 4, v5
    dd 0x4a0a08ff, 0x00006480    ; 0349c: v_add_nc_u32_e32 v5, 0x6480, v4
    dd 0xbf88ff83    ; 034a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a1408ff, 0x00000080    ; 034a8: v_add_nc_u32_e32 v10, 0x80, v4
    dd 0xbf880f9f    ; 034b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e0bda2, 0x04000005    ; 034b4: ds_load_2addr_stride64_b32 v[4:5], v5 offset0:162 offset1:189
    dd 0xd8e07f64, 0x0600000a    ; 034bc: ds_load_2addr_stride64_b32 v[6:7], v10 offset0:100 offset1:127
    dd 0xd8e0b59a, 0x0800000a    ; 034c4: ds_load_2addr_stride64_b32 v[8:9], v10 offset0:154 offset1:181
    dd 0xbf88ff83    ; 034cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8e0ebd0, 0x0a00000a    ; 034d0: ds_load_2addr_stride64_b32 v[10:11], v10 offset0:208 offset1:235
    dd 0xbfc60002    ; 034d8: s_wait_dscnt 0x2
    dd 0x060c0c80    ; 034dc: v_add_f32_e32 v6, 0, v6
    dd 0xbf8700a1    ; 034e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 034e4: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60001    ; 034e8: s_wait_dscnt 0x1
    dd 0x060c1106    ; 034ec: v_add_f32_e32 v6, v6, v8
    dd 0xbf8700a1    ; 034f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 034f4: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60000    ; 034f8: s_wait_dscnt 0x0
    dd 0x060c1506    ; 034fc: v_add_f32_e32 v6, v6, v10
    dd 0xbf870091    ; 03500: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 03504: v_add_f32_e32 v6, v6, v11
    dd 0x06080906    ; 03508: v_add_f32_e32 v4, v6, v4
    dd 0xbf870001    ; 0350c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060a0b04    ; 03510: v_add_f32_e32 v5, v4, v5
    dd 0xbfa00001    ; 03514: s_branch 1
    dd 0x7e0a0280    ; 03518: v_mov_b32_e32 v5, 0
    dd 0x8c7e017e    ; 0351c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x4a060621    ; 03520: v_add_nc_u32_e32 v3, s33, v3
    dd 0xbf870001    ; 03524: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c880643    ; 03528: v_cmp_gt_i32_e32 vcc_lo, s67, v3
    dd 0x8b7e6a7e    ; 0352c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5001c    ; 03530: s_cbranch_execz 28
    dd 0xbe8100ff, 0x000000ff    ; 03534: s_mov_b32 s1, 0xff
    dd 0xbf8704b9    ; 0353c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000001, 0x04400207    ; 03540: v_dual_mov_b32 v7, 0 :: v_dual_bitop2_b32 v4, s1, v2 bitop3:0x40
    dd 0x7c9a0ac1    ; 0354c: v_cmp_ne_u32_e32 vcc_lo, -1, v5
    dd 0xbe930080    ; 03550: s_mov_b32 s19, 0
    dd 0xd6fa0002, 0x00491503    ; 03554: v_mad_nc_u64_u32 v[2:3], v3, 10, s[18:19]
    dd 0xbe8100ff, 0x7fc00000    ; 0355c: s_mov_b32 s1, 0x7fc00000
    dd 0xbf870119    ; 03564: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf449082, 0x00040001, 0x086a0506    ; 03568: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_cndmask_b32 v8, s1, v5, vcc_lo
    dd 0xd6fa0004, 0x00d9ff02, 0x00000068    ; 03574: v_mad_nc_u64_u32 v[4:5], v2, 0x68, s[54:55]
    dd 0xbf870091    ; 03580: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0005, 0x0415ff03, 0x00000068    ; 03584: v_mad_u32_u24 v5, v3, 0x68, v5
    dd 0x50040d04    ; 03590: v_add_nc_u64_e32 v[2:3], v[4:5], v[6:7]
    dd 0xbf880f9f    ; 03594: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000002    ; 03598: global_store_b32 v[2:3], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 035a4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 035a8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc10000    ; 035ac: s_wait_storecnt 0x0
    dd 0xbf068080    ; 035b0: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 035b4: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 035b8: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 035bc: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 035c0: s_barrier_signal -3
    dd 0xbf94fffd    ; 035c4: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 035c8: global_inv scope:SCOPE_SE
    dd 0x7e000500    ; 035d4: v_readfirstlane_b32 s0, v0
    dd 0x85008600    ; 035d8: s_lshr_b32 s0, s0, 6
    dd 0xbf870499    ; 035dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81002100    ; 035e0: s_add_co_i32 s0, s0, s33
    dd 0xbf034300    ; 035e4: s_cmp_ge_i32 s0, s67
    dd 0xbfa2008d    ; 035e8: s_cbranch_scc1 141
    dd 0xbe810080    ; 035ec: s_mov_b32 s1, 0
    dd 0x7e080500    ; 035f0: v_readfirstlane_b32 s4, v0
    dd 0xaa80ff00, 0x00000410    ; 035f4: s_mul_u64 s[0:1], s[0:1], 0x410
    dd 0x85058604    ; 035fc: s_lshr_b32 s5, s4, 6
    dd 0xbf11802c    ; 03600: s_cmp_lg_u64 s[44:45], 0
    dd 0xa9820036    ; 03604: s_add_nc_u64 s[2:3], s[54:55], s[0:1]
    dd 0x980080c1    ; 03608: s_cselect_b32 s0, -1, 0
    dd 0xbf068912    ; 0360c: s_cmp_eq_u32 s18, 9
    dd 0x980180c1    ; 03610: s_cselect_b32 s1, -1, 0
    dd 0xbf0c8504    ; 03614: s_bitcmp0_b32 s4, 5
    dd 0x980480c1    ; 03618: s_cselect_b32 s4, -1, 0
    dd 0x81052105    ; 0361c: s_add_co_i32 s5, s5, s33
    dd 0x8b010401    ; 03620: s_and_b32 s1, s1, s4
    dd 0xbf8704b9    ; 03624: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 03628: s_and_b32 s0, s1, s0
    dd 0xbf0a4305    ; 0362c: s_cmp_lt_u32 s5, s67
    dd 0x980180c1    ; 03630: s_cselect_b32 s1, -1, 0
    dd 0x8b000100    ; 03634: s_and_b32 s0, s0, s1
    dd 0xbf870009    ; 03638: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 0363c: s_and_b32 s0, s0, exec_lo
    dd 0xbfa10081    ; 03640: s_cbranch_scc0 129
    dd 0xbf88ff83    ; 03644: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7010102, 0x0201211a    ; 03648: v_sub_co_u32 v2, s1, v26, 16
    dd 0x4a063488    ; 03650: v_add_nc_u32_e32 v3, 8, v26
    dd 0xd44c0000, 0x02023498    ; 03654: v_cmp_gt_u32_e64 s0, 24, v26
    dd 0x7c98349a    ; 0365c: v_cmp_gt_u32_e32 vcc_lo, 26, v26
    dd 0xca100080, 0x06060080    ; 03660: v_dual_mov_b32 v6, 0 :: v_dual_mov_b32 v7, 0
    dd 0xca100080, 0x08080080    ; 03668: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xca100080, 0x0b0c0080    ; 03670: v_dual_mov_b32 v11, 0 :: v_dual_mov_b32 v12, 0
    dd 0xca100080, 0x0d0e0080    ; 03678: v_dual_mov_b32 v13, 0 :: v_dual_mov_b32 v14, 0
    dd 0xcf208080, 0x00000080, 0x0500000f    ; 03680: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v5, 0
    dd 0xcf209080, 0x0000011a, 0x02000210    ; 0368c: v_dual_mov_b32 v16, 0 :: v_dual_cndmask_b32 v2, v26, v2, s0
    dd 0xbf870001    ; 03698: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010002, 0x00060702    ; 0369c: v_cndmask_b32_e64 v2, v2, v3, s1
    dd 0xbe81206a    ; 036a4: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa50024    ; 036a8: s_cbranch_execz 36
    dd 0x7e060280    ; 036ac: v_mov_b32_e32 v3, 0
    dd 0xbf870001    ; 036b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652001e, 0x00090502    ; 036b4: v_lshl_add_u64 v[30:31], v[2:3], 2, s[2:3]
    dd 0xbf880f9f    ; 036bc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 036c0: s_clause 0x9
    dd 0xee05007c, 0x00080006, 0x0000001e    ; 036c4: global_load_b32 v6, v[30:31], off scope:SCOPE_DEV
    dd 0xee05007c, 0x00080007, 0x0000681e    ; 036d0: global_load_b32 v7, v[30:31], off offset:104 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080008, 0x0000d01e    ; 036dc: global_load_b32 v8, v[30:31], off offset:208 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080009, 0x0001381e    ; 036e8: global_load_b32 v9, v[30:31], off offset:312 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000b, 0x0001a01e    ; 036f4: global_load_b32 v11, v[30:31], off offset:416 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000c, 0x0002081e    ; 03700: global_load_b32 v12, v[30:31], off offset:520 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000d, 0x0002701e    ; 0370c: global_load_b32 v13, v[30:31], off offset:624 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000e, 0x0002d81e    ; 03718: global_load_b32 v14, v[30:31], off offset:728 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000f, 0x0003401e    ; 03724: global_load_b32 v15, v[30:31], off offset:832 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080010, 0x0003a81e    ; 03730: global_load_b32 v16, v[30:31], off offset:936 scope:SCOPE_DEV
    dd 0xbfc50000    ; 0373c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03740: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe812000    ; 03744: s_and_saveexec_b32 s1, s0
    dd 0xbfa50008    ; 03748: s_cbranch_execz 8
    dd 0x7e060280    ; 0374c: v_mov_b32_e32 v3, 0
    dd 0xbf870001    ; 03750: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00b90502    ; 03754: v_lshl_add_u64 v[2:3], v[2:3], 2, s[46:47]
    dd 0xbf880f9f    ; 0375c: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000005, 0x00000002    ; 03760: global_load_b32 v5, v[2:3], off
    dd 0xbfc50000    ; 0376c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03770: s_or_b32 exec_lo, exec_lo, s1
    dd 0x7e140280    ; 03774: v_mov_b32_e32 v10, 0
    dd 0xbf880f83    ; 03778: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee058030, 0x00000002, 0x0000000a    ; 0377c: global_load_b96 v[2:4], v10, s[48:49]
    dd 0xbfc50000    ; 03788: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 0378c: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5001a    ; 03790: s_cbranch_execz 26
    dd 0xbfc0000a    ; 03794: s_wait_loadcnt 0xa
    dd 0x060c0c80    ; 03798: v_add_f32_e32 v6, 0, v6
    dd 0xbfc00009    ; 0379c: s_wait_loadcnt 0x9
    dd 0xbf8700a1    ; 037a0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d07    ; 037a4: v_add_f32_e32 v6, v7, v6
    dd 0xbfc00008    ; 037a8: s_wait_loadcnt 0x8
    dd 0x060c0d08    ; 037ac: v_add_f32_e32 v6, v8, v6
    dd 0xbfc00007    ; 037b0: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 037b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d09    ; 037b8: v_add_f32_e32 v6, v9, v6
    dd 0xbfc00006    ; 037bc: s_wait_loadcnt 0x6
    dd 0x060c0d0b    ; 037c0: v_add_f32_e32 v6, v11, v6
    dd 0xbfc00005    ; 037c4: s_wait_loadcnt 0x5
    dd 0xbf8700a1    ; 037c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d0c    ; 037cc: v_add_f32_e32 v6, v12, v6
    dd 0xbfc00004    ; 037d0: s_wait_loadcnt 0x4
    dd 0x060c0d0d    ; 037d4: v_add_f32_e32 v6, v13, v6
    dd 0xbfc00003    ; 037d8: s_wait_loadcnt 0x3
    dd 0xbf8700a1    ; 037dc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0d0e    ; 037e0: v_add_f32_e32 v6, v14, v6
    dd 0xbfc00002    ; 037e4: s_wait_loadcnt 0x2
    dd 0x060c0d0f    ; 037e8: v_add_f32_e32 v6, v15, v6
    dd 0xbfc00001    ; 037ec: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 037f0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 037f4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06140d10    ; 037f8: v_add_f32_e32 v10, v16, v6
    dd 0x8c7e007e    ; 037fc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870001    ; 03800: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600000, 0x0201310a    ; 03804: v_readlane_b32 s0, v10, 24
    dd 0xd7600003, 0x0201330a    ; 0380c: v_readlane_b32 s3, v10, 25
    dd 0xa201ff00, 0x384ccccd    ; 03814: s_mul_f32 s1, s0, 0x384ccccd
    dd 0xbfa00041    ; 0381c: s_branch 65
    dd 0xbf88ff83    ; 03820: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02020080    ; 03824: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xcf208080, 0x00000080, 0x0a000004    ; 0382c: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v10, 0
    dd 0xbe810080    ; 03838: s_mov_b32 s1, 0
    dd 0x7e0a0280    ; 0383c: v_mov_b32_e32 v5, 0
    dd 0xbe830080    ; 03840: s_mov_b32 s3, 0
    dd 0xbfa00037    ; 03844: s_branch 55
    dd 0xbf88ff83    ; 03848: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208080, 0x00000080, 0x0200000a    ; 0384c: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v2, 0
    dd 0xbe80007e    ; 03858: s_mov_b32 s0, exec_lo
    dd 0x7d98348a    ; 0385c: v_cmpx_gt_u32_e32 10, v26
    dd 0xbfa50005    ; 03860: s_cbranch_execz 5
    dd 0x1604349a    ; 03864: v_mul_u32_u24_e32 v2, 26, v26
    dd 0xbf880f9f    ; 03868: s_wait_alu depctr_va_vdst(0)
    dd 0xee050002, 0x00090002, 0x00006402    ; 0386c: global_load_b32 v2, v2, s[2:3] offset:100 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 03878: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0387c: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 03880: s_wait_loadcnt 0x0
    dd 0xd7600000, 0x02010102    ; 03884: v_readlane_b32 s0, v2, 0
    dd 0xd7600002, 0x02010302    ; 0388c: v_readlane_b32 s2, v2, 1
    dd 0xd7600003, 0x02010502    ; 03894: v_readlane_b32 s3, v2, 2
    dd 0xd7600004, 0x02010702    ; 0389c: v_readlane_b32 s4, v2, 3
    dd 0xbe810080    ; 038a4: s_mov_b32 s1, 0
    dd 0xd7600005, 0x02010902    ; 038a8: v_readlane_b32 s5, v2, 4
    dd 0xa0008000    ; 038b0: s_add_f32 s0, s0, 0
    dd 0xd7600006, 0x02010b02    ; 038b4: v_readlane_b32 s6, v2, 5
    dd 0xd7600007, 0x02010d02    ; 038bc: v_readlane_b32 s7, v2, 6
    dd 0xd7600008, 0x02010f02    ; 038c4: v_readlane_b32 s8, v2, 7
    dd 0xa0000200    ; 038cc: s_add_f32 s0, s0, s2
    dd 0xd7600002, 0x02011102    ; 038d0: v_readlane_b32 s2, v2, 8
    dd 0xd7600009, 0x02011302    ; 038d8: v_readlane_b32 s9, v2, 9
    dd 0x7e0a0280    ; 038e0: v_mov_b32_e32 v5, 0
    dd 0xa0000300    ; 038e4: s_add_f32 s0, s0, s3
    dd 0xbf88ff83    ; 038e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208080, 0x00000080, 0x02000004    ; 038ec: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v2, 0
    dd 0x7e060280    ; 038f8: v_mov_b32_e32 v3, 0
    dd 0xa0000400    ; 038fc: s_add_f32 s0, s0, s4
    dd 0xbf87059b    ; 03900: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0000500    ; 03904: s_add_f32 s0, s0, s5
    dd 0xa0000600    ; 03908: s_add_f32 s0, s0, s6
    dd 0xbf87059b    ; 0390c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0000700    ; 03910: s_add_f32 s0, s0, s7
    dd 0xa0000800    ; 03914: s_add_f32 s0, s0, s8
    dd 0xbf87059b    ; 03918: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0000200    ; 0391c: s_add_f32 s0, s0, s2
    dd 0xa0030900    ; 03920: s_add_f32 s3, s0, s9
    dd 0xbf068080    ; 03924: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 03928: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0392c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 03930: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 03934: s_barrier_signal -3
    dd 0x7e000500    ; 03938: v_readfirstlane_b32 s0, v0
    dd 0x85028600    ; 0393c: s_lshr_b32 s2, s0, 6
    dd 0xbf8704d9    ; 03940: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81022102    ; 03944: s_add_co_i32 s2, s2, s33
    dd 0xbf118032    ; 03948: s_cmp_lg_u64 s[50:51], 0
    dd 0x980480c1    ; 0394c: s_cselect_b32 s4, -1, 0
    dd 0xbf044302    ; 03950: s_cmp_lt_i32 s2, s67
    dd 0x980580c1    ; 03954: s_cselect_b32 s5, -1, 0
    dd 0x8b040504    ; 03958: s_and_b32 s4, s4, s5
    dd 0xbf870009    ; 0395c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a047e    ; 03960: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa30165    ; 03964: s_cbranch_vccz 357
    dd 0xbfc00009    ; 03968: s_wait_loadcnt 0x9
    dd 0xcf451090, 0x00170090, 0x06001607    ; 0396c: v_dual_lshlrev_b32 v7, 16, v23 :: v_dual_lshlrev_b32 v6, 16, v22
    dd 0xbfc00007    ; 03978: s_wait_loadcnt 0x7
    dd 0xcf451090, 0x00130090, 0x08001209    ; 0397c: v_dual_lshlrev_b32 v9, 16, v19 :: v_dual_lshlrev_b32 v8, 16, v18
    dd 0xbfc00004    ; 03988: s_wait_loadcnt 0x4
    dd 0x361a2eff, 0xffff0000    ; 0398c: v_and_b32_e32 v13, 0xffff0000, v23
    dd 0x36182cff, 0xffff0000    ; 03994: v_and_b32_e32 v12, 0xffff0000, v22
    dd 0xbfc00002    ; 0399c: s_wait_loadcnt 0x2
    dd 0x361e26ff, 0xffff0000    ; 039a0: v_and_b32_e32 v15, 0xffff0000, v19
    dd 0xbe8400ff, 0xffff0000    ; 039a8: s_mov_b32 s4, 0xffff0000
    dd 0xbf8704c9    ; 039b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00190004, 0x0e401211    ; 039b4: v_dual_lshlrev_b32 v17, 16, v25 :: v_dual_bitop2_b32 v14, s4, v18 bitop3:0x40
    dd 0xbfc00001    ; 039c0: s_wait_loadcnt 0x1
    dd 0xcf451090, 0x00180090, 0x13001510    ; 039c4: v_dual_lshlrev_b32 v16, 16, v24 :: v_dual_lshlrev_b32 v19, 16, v21
    dd 0xbe8400ff, 0xffff0000    ; 039d0: s_mov_b32 s4, 0xffff0000
    dd 0xcf452090, 0x00140004, 0x17401912    ; 039d8: v_dual_lshlrev_b32 v18, 16, v20 :: v_dual_bitop2_b32 v23, s4, v25 bitop3:0x40
    dd 0x362c30ff, 0xffff0000    ; 039e4: v_and_b32_e32 v22, 0xffff0000, v24
    dd 0x362a2aff, 0xffff0000    ; 039ec: v_and_b32_e32 v21, 0xffff0000, v21
    dd 0x362828ff, 0xffff0000    ; 039f4: v_and_b32_e32 v20, 0xffff0000, v20
    dd 0xa204ff03, 0x394ccccd    ; 039fc: s_mul_f32 s4, s3, 0x394ccccd
    dd 0xbe830080    ; 03a04: s_mov_b32 s3, 0
    dd 0xbf87059a    ; 03a08: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0040414    ; 03a0c: s_add_f32 s4, s20, s4
    dd 0xa205ff04, 0x4f800000    ; 03a10: s_mul_f32 s5, s4, 0x4f800000
    dd 0xbf41ff04, 0x0f800000    ; 03a18: s_cmp_lt_f32 s4, 0xf800000
    dd 0xbf87049a    ; 03a20: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98050405    ; 03a24: s_cselect_b32 s5, s5, s4
    dd 0xd6880006, 0x02010005    ; 03a28: v_s_sqrt_f32 s6, s5
    dd 0xd47e0007, 0x0201fe05, 0x00000260    ; 03a30: v_cmp_class_f32_e64 s7, s5, 0x260
    dd 0xbe880005    ; 03a3c: s_mov_b32 s8, s5
    dd 0xbe890005    ; 03a40: s_mov_b32 s9, s5
    dd 0xbf870495    ; 03a44: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x810ac106    ; 03a48: s_add_co_i32 s10, s6, -1
    dd 0x8d0bff0a, 0x80000000    ; 03a4c: s_xor_b32 s11, s10, 0x80000000
    dd 0xbf870599    ; 03a54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa388060b    ; 03a58: s_fmac_f32 s8, s11, s6
    dd 0xbf438008    ; 03a5c: s_cmp_le_f32 s8, 0
    dd 0x9808060a    ; 03a60: s_cselect_b32 s8, s10, s6
    dd 0x810a8106    ; 03a64: s_add_co_i32 s10, s6, 1
    dd 0xbf870499    ; 03a68: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d0bff0a, 0x80000000    ; 03a6c: s_xor_b32 s11, s10, 0x80000000
    dd 0xa389060b    ; 03a74: s_fmac_f32 s9, s11, s6
    dd 0xbf8705cb    ; 03a78: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf448009    ; 03a7c: s_cmp_gt_f32 s9, 0
    dd 0x9806080a    ; 03a80: s_cselect_b32 s6, s10, s8
    dd 0xbf41ff04, 0x0f800000    ; 03a84: s_cmp_lt_f32 s4, 0xf800000
    dd 0xa204ff06, 0x37800000    ; 03a8c: s_mul_f32 s4, s6, 0x37800000
    dd 0x98040604    ; 03a94: s_cselect_b32 s4, s4, s6
    dd 0x84008300    ; 03a98: s_lshl_b32 s0, s0, 3
    dd 0xbf870009    ; 03a9c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b00ff00, 0x00000100    ; 03aa0: s_and_b32 s0, s0, 0x100
    dd 0xbf078007    ; 03aa8: s_cmp_lg_u32 s7, 0
    dd 0x98050405    ; 03aac: s_cselect_b32 s5, s5, s4
    dd 0x8c043800    ; 03ab0: s_or_b32 s4, s0, s56
    dd 0xd6fc7c0b, 0x03c80a05    ; 03ab4: v_div_scale_f32 v11, null, s5, s5, 1.0
    dd 0xd6fc6a18, 0x03c80af2    ; 03abc: v_div_scale_f32 v24, vcc_lo, 1.0, s5, 1.0
    dd 0xbf11803e    ; 03ac4: s_cmp_lg_u64 s[62:63], 0
    dd 0x7e32550b    ; 03ac8: v_rcp_f32_e32 v25, v11
    dd 0x7e000000    ; 03acc: v_nop
    dd 0x3a1616ff, 0x80000000    ; 03ad0: v_xor_b32_e32 v11, 0x80000000, v11
    dd 0xbf870085    ; 03ad8: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd613001d, 0x03ca330b    ; 03adc: v_fma_f32 v29, v11, v25, 1.0
    dd 0xbf870091    ; 03ae4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5632331d    ; 03ae8: v_fmac_f32_e32 v25, v29, v25
    dd 0x103a3318    ; 03aec: v_mul_f32_e32 v29, v24, v25
    dd 0xbf870091    ; 03af0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001e, 0x04623b0b    ; 03af4: v_fma_f32 v30, v11, v29, v24
    dd 0x563a331e    ; 03afc: v_fmac_f32_e32 v29, v30, v25
    dd 0xbf870091    ; 03b00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56303b0b    ; 03b04: v_fmac_f32_e32 v24, v11, v29
    dd 0xd637000b, 0x04763318    ; 03b08: v_div_fmas_f32 v11, v24, v25, v29
    dd 0xbf870091    ; 03b10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270018, 0x03c80b0b    ; 03b14: v_div_fixup_f32 v24, v11, s5, 1.0
    dd 0xcc284006, 0x12020d18    ; 03b1c: v_pk_mul_f32 v[6:7], v[24:25], v[6:7] op_sel_hi:[0,1]
    dd 0xcc28400c, 0x12021918    ; 03b24: v_pk_mul_f32 v[12:13], v[24:25], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284010, 0x12022118    ; 03b2c: v_pk_mul_f32 v[16:17], v[24:25], v[16:17] op_sel_hi:[0,1]
    dd 0xcc284016, 0x12022d18    ; 03b34: v_pk_mul_f32 v[22:23], v[24:25], v[22:23] op_sel_hi:[0,1]
    dd 0xbf870214    ; 03b3c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284006, 0x1a021106    ; 03b40: v_pk_mul_f32 v[6:7], v[6:7], v[8:9]
    dd 0xcc284008, 0x1a021d0c    ; 03b48: v_pk_mul_f32 v[8:9], v[12:13], v[14:15]
    dd 0xbf870214    ; 03b50: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400e, 0x1a022510    ; 03b54: v_pk_mul_f32 v[14:15], v[16:17], v[18:19]
    dd 0xcc284010, 0x1a022916    ; 03b5c: v_pk_mul_f32 v[16:17], v[22:23], v[20:21]
    dd 0xbf870214    ; 03b64: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00070090, 0x0c00060b    ; 03b68: v_dual_lshrrev_b32 v11, 16, v7 :: v_dual_lshrrev_b32 v12, 16, v6
    dd 0xcf555090, 0x00090090, 0x1200080d    ; 03b74: v_dual_lshrrev_b32 v13, 16, v9 :: v_dual_lshrrev_b32 v18, 16, v8
    dd 0xbf870214    ; 03b80: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000f0090, 0x14000e13    ; 03b84: v_dual_lshrrev_b32 v19, 16, v15 :: v_dual_lshrrev_b32 v20, 16, v14
    dd 0xcf555090, 0x00110090, 0x16001015    ; 03b90: v_dual_lshrrev_b32 v21, 16, v17 :: v_dual_lshrrev_b32 v22, 16, v16
    dd 0xbf870004    ; 03b9c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x36161681    ; 03ba0: v_and_b32_e32 v11, 1, v11
    dd 0x36181881    ; 03ba4: v_and_b32_e32 v12, 1, v12
    dd 0x361a1a81    ; 03ba8: v_and_b32_e32 v13, 1, v13
    dd 0x36242481    ; 03bac: v_and_b32_e32 v18, 1, v18
    dd 0x36262681    ; 03bb0: v_and_b32_e32 v19, 1, v19
    dd 0x36282881    ; 03bb4: v_and_b32_e32 v20, 1, v20
    dd 0x362a2a81    ; 03bb8: v_and_b32_e32 v21, 1, v21
    dd 0x362c2c81    ; 03bbc: v_and_b32_e32 v22, 1, v22
    dd 0xd655000b, 0x03fe1707, 0x00007fff    ; 03bc0: v_add3_u32 v11, v7, v11, 0x7fff
    dd 0xd655000c, 0x03fe1906, 0x00007fff    ; 03bcc: v_add3_u32 v12, v6, v12, 0x7fff
    dd 0xd6550006, 0x03fe1b09, 0x00007fff    ; 03bd8: v_add3_u32 v6, v9, v13, 0x7fff
    dd 0xd6550008, 0x03fe2508, 0x00007fff    ; 03be4: v_add3_u32 v8, v8, v18, 0x7fff
    dd 0xd655000d, 0x03fe270f, 0x00007fff    ; 03bf0: v_add3_u32 v13, v15, v19, 0x7fff
    dd 0xd655000e, 0x03fe290e, 0x00007fff    ; 03bfc: v_add3_u32 v14, v14, v20, 0x7fff
    dd 0xd6550009, 0x03fe2b11, 0x00007fff    ; 03c08: v_add3_u32 v9, v17, v21, 0x7fff
    dd 0xd655000f, 0x03fe2d10, 0x00007fff    ; 03c14: v_add3_u32 v15, v16, v22, 0x7fff
    dd 0x360e0cff, 0xffff0000    ; 03c20: v_and_b32_e32 v7, 0xffff0000, v6
    dd 0x360c10ff, 0xffff0000    ; 03c28: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0xbf870214    ; 03c30: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x361212ff, 0xffff0000    ; 03c34: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x36101eff, 0xffff0000    ; 03c3c: v_and_b32_e32 v8, 0xffff0000, v15
    dd 0xbfa10018    ; 03c44: s_cbranch_scc0 24
    dd 0xcf555090, 0x000c0090, 0x11000b0f    ; 03c48: v_dual_lshrrev_b32 v15, 16, v12 :: v_dual_lshrrev_b32 v17, 16, v11
    dd 0xcf555090, 0x000e0090, 0x13000d12    ; 03c54: v_dual_lshrrev_b32 v18, 16, v14 :: v_dual_lshrrev_b32 v19, 16, v13
    dd 0xaa86ff02, 0x00002800    ; 03c60: s_mul_u64 s[6:7], s[2:3], 0x2800
    dd 0xbf870192    ; 03c68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38201f06    ; 03c6c: v_or_b32_e32 v16, v6, v15
    dd 0x38222307    ; 03c70: v_or_b32_e32 v17, v7, v17
    dd 0x84088104    ; 03c74: s_lshl_b32 s8, s4, 1
    dd 0x38242508    ; 03c78: v_or_b32_e32 v18, v8, v18
    dd 0xa986063e    ; 03c7c: s_add_nc_u64 s[6:7], s[62:63], s[6:7]
    dd 0xbe850003    ; 03c80: s_mov_b32 s5, s3
    dd 0x38262709    ; 03c84: v_or_b32_e32 v19, v9, v19
    dd 0xbe890003    ; 03c88: s_mov_b32 s9, s3
    dd 0xbf870009    ; 03c8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9860806    ; 03c90: s_add_nc_u64 s[6:7], s[6:7], s[8:9]
    dd 0xbf880f9f    ; 03c94: s_wait_alu depctr_va_vdst(0)
    dd 0xee074006, 0x08000000, 0x00000038    ; 03c98: global_store_b128 v56, v[16:19], s[6:7]
    dd 0xbfa00001    ; 03ca4: s_branch 1
    dd 0xbe850003    ; 03ca8: s_mov_b32 s5, s3
    dd 0xbf88ff83    ; 03cac: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362216ff, 0xffff0000    ; 03cb0: v_and_b32_e32 v17, 0xffff0000, v11
    dd 0x362018ff, 0xffff0000    ; 03cb8: v_and_b32_e32 v16, 0xffff0000, v12
    dd 0x361a1aff, 0xffff0000    ; 03cc0: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x36181cff, 0xffff0000    ; 03cc8: v_and_b32_e32 v12, 0xffff0000, v14
    dd 0xbe8000ff, 0xffffff81    ; 03cd0: s_mov_b32 s0, 0xffffff81
    dd 0xbf8701c9    ; 03cd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf208000, 0x00000080, 0x1300000b    ; 03cdc: v_dual_mov_b32 v11, s0 :: v_dual_mov_b32 v19, 0
    dd 0x7c943880    ; 03ce8: v_cmp_eq_u32_e32 vcc_lo, 0, v28
    dd 0xd62a050e, 0x04190110    ; 03cec: v_max3_num_f32 v14, |v16|, 0, |v6|
    dd 0xbe8800ff, 0xc3e00000    ; 03cf4: s_mov_b32 s8, 0xc3e00000
    dd 0x362826ff, 0xffff0000    ; 03cfc: v_and_b32_e32 v20, 0xffff0000, v19
    dd 0xaa86ff02, 0x00001400    ; 03d04: s_mul_u64 s[6:7], s[2:3], 0x1400
    dd 0xbf8700b1    ; 03d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7e263914    ; 03d10: v_mov_b16_e32 v19.l, v20.l
    dd 0xd62a060e, 0x041e230e    ; 03d14: v_max3_num_f32 v14, v14, |v17|, |v7|
    dd 0xa986063a    ; 03d1c: s_add_nc_u64 s[6:7], s[58:59], s[6:7]
    dd 0xd62a0612, 0x0422190e    ; 03d20: v_max3_num_f32 v18, v14, |v12|, |v8|
    dd 0xa9860406    ; 03d28: s_add_nc_u64 s[6:7], s[6:7], s[4:5]
    dd 0xbf870119    ; 03d2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x501c6c06    ; 03d30: v_add_nc_u64_e32 v[14:15], s[6:7], v[54:55]
    dd 0xd62a0612, 0x04261b12    ; 03d34: v_max3_num_f32 v18, v18, |v13|, |v9|
    dd 0xbf8701c1    ; 03d3c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2a02fa, 0xff000012    ; 03d40: v_mov_b32_dpp v21, v18 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff005512    ; 03d48: v_mov_b32_dpp v22, v18 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff00aa12    ; 03d50: v_mov_b32_dpp v23, v18 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff00ff12    ; 03d58: v_mov_b32_dpp v18, v18 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x2c2a2d15    ; 03d60: v_max_num_f32_e32 v21, v21, v22
    dd 0xbf870092    ; 03d64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c242517    ; 03d68: v_max_num_f32_e32 v18, v23, v18
    dd 0xd62a0012, 0x03fe2515, 0x38d1b717    ; 03d6c: v_max3_num_f32 v18, v21, v18, 0x38d1b717
    dd 0xbf870001    ; 03d78: s_delay_alu instid0(VALU_DEP_1)
    dd 0x102424ff, 0x3b124925    ; 03d7c: v_mul_f32_e32 v18, 0x3b124925, v18
    dd 0xbe8000ff, 0x007fffff    ; 03d84: s_mov_b32 s0, 0x7fffff
    dd 0xbf870481    ; 03d8c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x00120000, 0x12401215    ; 03d90: v_dual_lshrrev_b32 v21, 23, v18 :: v_dual_bitop2_b32 v18, s0, v18 bitop3:0x40
    dd 0xbf870091    ; 03d9c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0000, 0x02022480    ; 03da0: v_cmp_eq_u32_e64 s0, 0, v18
    dd 0xd501000b, 0x000216ff, 0xffffff82    ; 03da8: v_cndmask_b32_e64 v11, 0xffffff82, v11, s0
    dd 0xbf870091    ; 03db4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a162b0b    ; 03db8: v_add_nc_u32_e32 v11, v11, v21
    dd 0x30241697    ; 03dbc: v_lshlrev_b32_e32 v18, 23, v11
    dd 0xbf870091    ; 03dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2424f2    ; 03dc4: v_sub_nc_u32_e32 v18, 1.0, v18
    dd 0xcc284010, 0x12022112    ; 03dc8: v_pk_mul_f32 v[16:17], v[18:19], v[16:17] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d12    ; 03dd0: v_pk_mul_f32 v[6:7], v[18:19], v[6:7] op_sel_hi:[0,1]
    dd 0xcc28400c, 0x12021912    ; 03dd8: v_pk_mul_f32 v[12:13], v[18:19], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284008, 0x12021112    ; 03de0: v_pk_mul_f32 v[8:9], v[18:19], v[8:9] op_sel_hi:[0,1]
    dd 0xbf870004    ; 03de8: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6310011, 0x03fc1111, 0x43e00000    ; 03dec: v_med3_num_f32 v17, v17, s8, 0x43e00000
    dd 0xd6310010, 0x03fc1110, 0x43e00000    ; 03df8: v_med3_num_f32 v16, v16, s8, 0x43e00000
    dd 0xd6310007, 0x03fc1107, 0x43e00000    ; 03e04: v_med3_num_f32 v7, v7, s8, 0x43e00000
    dd 0xd6310006, 0x03fc1106, 0x43e00000    ; 03e10: v_med3_num_f32 v6, v6, s8, 0x43e00000
    dd 0xd631000d, 0x03fc110d, 0x43e00000    ; 03e1c: v_med3_num_f32 v13, v13, s8, 0x43e00000
    dd 0xd631000c, 0x03fc110c, 0x43e00000    ; 03e28: v_med3_num_f32 v12, v12, s8, 0x43e00000
    dd 0xd6310009, 0x03fc1109, 0x43e00000    ; 03e34: v_med3_num_f32 v9, v9, s8, 0x43e00000
    dd 0xd6310008, 0x03fc1108, 0x43e00000    ; 03e40: v_med3_num_f32 v8, v8, s8, 0x43e00000
    dd 0xd7690013, 0x02020d10    ; 03e4c: v_cvt_pk_fp8_f32 v19.l, v16, v6
    dd 0xbf8700a1    ; 03e54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360c26ff, 0x0000ffff    ; 03e58: v_and_b32_e32 v6, 0xffff, v19
    dd 0x7e263914    ; 03e60: v_mov_b16_e32 v19.l, v20.l
    dd 0xd7690013, 0x02020f11    ; 03e64: v_cvt_pk_fp8_f32 v19.l, v17, v7
    dd 0xbf870131    ; 03e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560006, 0x04192113    ; 03e70: v_lshl_or_b32 v6, v19, 16, v6
    dd 0x7e263914    ; 03e78: v_mov_b16_e32 v19.l, v20.l
    dd 0xd7690014, 0x0202130d    ; 03e7c: v_cvt_pk_fp8_f32 v20.l, v13, v9
    dd 0xd7690013, 0x0202110c    ; 03e84: v_cvt_pk_fp8_f32 v19.l, v12, v8
    dd 0xbf870091    ; 03e8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360e26ff, 0x0000ffff    ; 03e90: v_and_b32_e32 v7, 0xffff, v19
    dd 0xd6560007, 0x041d2114    ; 03e98: v_lshl_or_b32 v7, v20, 16, v7
    dd 0xbf880f9f    ; 03ea0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x03000000, 0x0000000e    ; 03ea4: global_store_b64 v[14:15], v[6:7], off
    dd 0xbfc50000    ; 03eb0: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 03eb4: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5000e    ; 03eb8: s_cbranch_execz 14
    dd 0xbf88ff83    ; 03ebc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x380c6c04    ; 03ec0: v_or_b32_e32 v6, s4, v54
    dd 0xd7034001, 0x0201ff0b, 0x0000007f    ; 03ec4: v_add_nc_u16 v1.h, v11.l, 0x7f op_sel:[0,0,1]
    dd 0xaa82ff02, 0x000000a0    ; 03ed0: s_mul_u64 s[2:3], s[2:3], 0xa0
    dd 0xbf870002    ; 03ed8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x320c0c85    ; 03edc: v_lshrrev_b32_e32 v6, 5, v6
    dd 0xa982023c    ; 03ee0: s_add_nc_u64 s[2:3], s[60:61], s[2:3]
    dd 0xbf880f9f    ; 03ee4: s_wait_alu depctr_va_vdst(0)
    dd 0xee090002, 0x00800000, 0x00000006    ; 03ee8: global_store_d16_hi_b8 v6, v1, s[2:3]
    dd 0xbfc50000    ; 03ef4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03ef8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf94fffd    ; 03efc: s_barrier_wait 0xfffd
    dd 0x7c9800ff, 0x00000068    ; 03f00: v_cmp_gt_u32_e32 vcc_lo, 0x68, v0
    dd 0xbf88ff83    ; 03f08: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7390001, 0x0202028b    ; 03f0c: v_lshrrev_b16 v1.l, 11, v1.l
    dd 0xbfc0000a    ; 03f14: s_wait_loadcnt 0xa
    dd 0xbf870091    ; 03f18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e0cd701    ; 03f1c: v_cvt_u32_u16_e32 v6, v1.l
    dd 0x4a0c0c21    ; 03f20: v_add_nc_u32_e32 v6, s33, v6
    dd 0xbf8704a1    ; 03f24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd4440000, 0x02020c43    ; 03f28: v_cmp_gt_i32_e64 s0, s67, v6
    dd 0x8b02006a    ; 03f30: s_and_b32 s2, vcc_lo, s0
    dd 0xbe802002    ; 03f34: s_and_saveexec_b32 s0, s2
    dd 0xbfa5001d    ; 03f38: s_cbranch_execz 29
    dd 0xd7050001, 0x02013501    ; 03f3c: v_mul_lo_u16 v1.l, v1.l, 26
    dd 0xbfc00006    ; 03f44: s_wait_loadcnt 0x6
    dd 0xcf208080, 0x000000c1, 0x0b000007    ; 03f48: v_dual_mov_b32 v7, 0 :: v_dual_mov_b32 v11, -1
    dd 0xbe930080    ; 03f54: s_mov_b32 s19, 0
    dd 0xbf8700a9    ; 03f58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6fa0008, 0x00491506    ; 03f5c: v_mad_nc_u64_u32 v[8:9], v6, 10, s[18:19]
    dd 0xd7040001, 0x02020300    ; 03f64: v_sub_nc_u16 v1.l, v0.l, v1.l
    dd 0x360202ff, 0x000000ff    ; 03f6c: v_and_b32_e32 v1, 0xff, v1
    dd 0xbfc00004    ; 03f74: s_wait_loadcnt 0x4
    dd 0xbf870113    ; 03f78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa000c, 0x00d9ff08, 0x00000068    ; 03f7c: v_mad_nc_u64_u32 v[12:13], v8, 0x68, s[54:55]
    dd 0x300c0282    ; 03f88: v_lshlrev_b32_e32 v6, 2, v1
    dd 0xbf870092    ; 03f8c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b000d, 0x0435ff09, 0x00000068    ; 03f90: v_mad_u32_u24 v13, v9, 0x68, v13
    dd 0x500c0d0c    ; 03f9c: v_add_nc_u64_e32 v[6:7], v[12:13], v[6:7]
    dd 0xbf880f9f    ; 03fa0: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x05880000, 0x00000006    ; 03fa4: global_store_b32 v[6:7], v11, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 03fb0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03fb4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7e000500    ; 03fb8: v_readfirstlane_b32 s0, v0
    dd 0x85028600    ; 03fbc: s_lshr_b32 s2, s0, 6
    dd 0xbf11802c    ; 03fc0: s_cmp_lg_u64 s[44:45], 0
    dd 0x980380c1    ; 03fc4: s_cselect_b32 s3, -1, 0
    dd 0xbf068912    ; 03fc8: s_cmp_eq_u32 s18, 9
    dd 0x980480c1    ; 03fcc: s_cselect_b32 s4, -1, 0
    dd 0xbf0c8500    ; 03fd0: s_bitcmp0_b32 s0, 5
    dd 0x980080c1    ; 03fd4: s_cselect_b32 s0, -1, 0
    dd 0x81022102    ; 03fd8: s_add_co_i32 s2, s2, s33
    dd 0x8b000004    ; 03fdc: s_and_b32 s0, s4, s0
    dd 0xbf8704b9    ; 03fe0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b000300    ; 03fe4: s_and_b32 s0, s0, s3
    dd 0xbf044302    ; 03fe8: s_cmp_lt_i32 s2, s67
    dd 0x980280c1    ; 03fec: s_cselect_b32 s2, -1, 0
    dd 0x8b000200    ; 03ff0: s_and_b32 s0, s0, s2
    dd 0xbf870009    ; 03ff4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 03ff8: s_and_b32 s0, s0, exec_lo
    dd 0xbfa11463    ; 03ffc: s_cbranch_scc0 5219
    dd 0xa0010114    ; 04000: s_add_f32 s1, s20, s1
    dd 0x7e04051b    ; 04004: v_readfirstlane_b32 s2, v27
    dd 0x36000098    ; 04008: v_and_b32_e32 v0, 24, v0
    dd 0xbf8700a9    ; 0400c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xa203ff01, 0x4f800000    ; 04010: s_mul_f32 s3, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 04018: s_cmp_lt_f32 s1, 0xf800000
    dd 0xd44a0000, 0x02020090    ; 04020: v_cmp_eq_u32_e64 s0, 16, v0
    dd 0xbf870499    ; 04028: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98030103    ; 0402c: s_cselect_b32 s3, s3, s1
    dd 0xd6880004, 0x02010003    ; 04030: v_s_sqrt_f32 s4, s3
    dd 0xd47e0005, 0x0201fe03, 0x00000260    ; 04038: v_cmp_class_f32_e64 s5, s3, 0x260
    dd 0xbe860003    ; 04044: s_mov_b32 s6, s3
    dd 0xbe870003    ; 04048: s_mov_b32 s7, s3
    dd 0xbf870495    ; 0404c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8108c104    ; 04050: s_add_co_i32 s8, s4, -1
    dd 0x8d09ff08, 0x80000000    ; 04054: s_xor_b32 s9, s8, 0x80000000
    dd 0xbf870599    ; 0405c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa3860409    ; 04060: s_fmac_f32 s6, s9, s4
    dd 0xbf438006    ; 04064: s_cmp_le_f32 s6, 0
    dd 0x98060408    ; 04068: s_cselect_b32 s6, s8, s4
    dd 0x81088104    ; 0406c: s_add_co_i32 s8, s4, 1
    dd 0xbf870499    ; 04070: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d09ff08, 0x80000000    ; 04074: s_xor_b32 s9, s8, 0x80000000
    dd 0xa3870409    ; 0407c: s_fmac_f32 s7, s9, s4
    dd 0xbf8705cb    ; 04080: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf448007    ; 04084: s_cmp_gt_f32 s7, 0
    dd 0x98040608    ; 04088: s_cselect_b32 s4, s8, s6
    dd 0xbf41ff01, 0x0f800000    ; 0408c: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff04, 0x37800000    ; 04094: s_mul_f32 s1, s4, 0x37800000
    dd 0x98010401    ; 0409c: s_cselect_b32 s1, s1, s4
    dd 0x85028102    ; 040a0: s_lshr_b32 s2, s2, 1
    dd 0xbf870009    ; 040a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81022102    ; 040a8: s_add_co_i32 s2, s2, s33
    dd 0xbf078005    ; 040ac: s_cmp_lg_u32 s5, 0
    dd 0x98010103    ; 040b0: s_cselect_b32 s1, s3, s1
    dd 0x86039f02    ; 040b4: s_ashr_i32 s3, s2, 31
    dd 0xd6fc7c00, 0x03c80201    ; 040b8: v_div_scale_f32 v0, null, s1, s1, 1.0
    dd 0xd6fc6a01, 0x03c802f2    ; 040c0: v_div_scale_f32 v1, vcc_lo, 1.0, s1, 1.0
    dd 0xaa82ff02, 0x00000060    ; 040c8: s_mul_u64 s[2:3], s[2:3], 0x60
    dd 0xbf88ff83    ; 040d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0c5500    ; 040d4: v_rcp_f32_e32 v6, v0
    dd 0x7e000000    ; 040d8: v_nop
    dd 0x3a0000ff, 0x80000000    ; 040dc: v_xor_b32_e32 v0, 0x80000000, v0
    dd 0xa982022a    ; 040e4: s_add_nc_u64 s[2:3], s[42:43], s[2:3]
    dd 0xbfc00009    ; 040e8: s_wait_loadcnt 0x9
    dd 0xbf870085    ; 040ec: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x03ca0d00    ; 040f0: v_fma_f32 v7, v0, v6, 1.0
    dd 0xbf870091    ; 040f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x560c0d07    ; 040fc: v_fmac_f32_e32 v6, v7, v6
    dd 0x100e0d01    ; 04100: v_mul_f32_e32 v7, v1, v6
    dd 0xbfc00008    ; 04104: s_wait_loadcnt 0x8
    dd 0xbf870091    ; 04108: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130008, 0x04060f00    ; 0410c: v_fma_f32 v8, v0, v7, v1
    dd 0x560e0d08    ; 04114: v_fmac_f32_e32 v7, v8, v6
    dd 0xbf870091    ; 04118: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56020f00    ; 0411c: v_fmac_f32_e32 v1, v0, v7
    dd 0xd6370000, 0x041e0d01    ; 04120: v_div_fmas_f32 v0, v1, v6, v7
    dd 0xbf870091    ; 04128: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270000, 0x03c80300    ; 0412c: v_div_fixup_f32 v0, v0, s1, 1.0
    dd 0x1000010a    ; 04134: v_mul_f32_e32 v0, v10, v0
    dd 0xbe812000    ; 04138: s_and_saveexec_b32 s1, s0
    dd 0xbfa50056    ; 0413c: s_cbranch_execz 86
    dd 0xbe80007e    ; 04140: s_mov_b32 s0, exec_lo
    dd 0x7d923493    ; 04144: v_cmpx_lt_u32_e32 19, v26
    dd 0x8d04007e    ; 04148: s_xor_b32 s4, exec_lo, s0
    dd 0xbfa50026    ; 0414c: s_cbranch_execz 38
    dd 0xbfc00000    ; 04150: s_wait_loadcnt 0x0
    dd 0x10020700    ; 04154: v_mul_f32_e32 v1, v0, v3
    dd 0xbf870091    ; 04158: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020305    ; 0415c: v_add_f32_e32 v1, v5, v1
    dd 0x100602ff, 0xbfb8aa3b    ; 04160: v_mul_f32_e32 v3, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 04168: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0000, 0x020202ff, 0xc2b17218    ; 04170: v_cmp_ngt_f32_e64 s0, 0xc2b17218, v1
    dd 0xbf870123    ; 0417c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130006, 0x840dff01, 0xbfb8aa3b    ; 04180: v_fma_f32 v6, v1, 0xbfb8aa3b, -v3
    dd 0x7e0e4703    ; 0418c: v_rndne_f32_e32 v7, v3
    dd 0x58020d01, 0xb2a5705f    ; 04190: v_fmamk_f32 v1, v1, 0xb2a5705f, v6
    dd 0xbf870122    ; 04198: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x08060f03    ; 0419c: v_sub_f32_e32 v3, v3, v7
    dd 0x7e0c1107    ; 041a0: v_cvt_i32_f32_e32 v6, v7
    dd 0x06020303    ; 041a4: v_add_f32_e32 v1, v3, v1
    dd 0xbf8702a1    ; 041a8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e024b01    ; 041ac: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 041b0: v_nop
    dd 0xd71c0001, 0x02020d01    ; 041b4: v_ldexp_f32 v1, v1, v6
    dd 0xbf870091    ; 041bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02020280    ; 041c0: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xd5010001, 0x000202ff, 0x7f800000    ; 041c4: v_cndmask_b32_e64 v1, 0x7f800000, v1, s0
    dd 0xbf870091    ; 041d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060202f2    ; 041d4: v_add_f32_e32 v1, 1.0, v1
    dd 0x7e025501    ; 041d8: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 041dc: v_nop
    dd 0xbf870005    ; 041e0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x06020301    ; 041e4: v_add_f32_e32 v1, v1, v1
    dd 0xbe843004    ; 041e8: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50025    ; 041ec: s_cbranch_execz 37
    dd 0xbfc00000    ; 041f0: s_wait_loadcnt 0x0
    dd 0x10020102    ; 041f4: v_mul_f32_e32 v1, v2, v0
    dd 0xbf870091    ; 041f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020305    ; 041fc: v_add_f32_e32 v1, v5, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 04200: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 04208: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0000, 0x020202ff, 0xc2b17218    ; 04210: v_cmp_ngt_f32_e64 s0, 0xc2b17218, v1
    dd 0xbf8700a3    ; 0421c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 04220: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e0c4702    ; 0422c: v_rndne_f32_e32 v6, v2
    dd 0xc88a0701, 0x01020d02, 0xb2a5705f    ; 04230: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v6
    dd 0x7e061106    ; 0423c: v_cvt_i32_f32_e32 v3, v6
    dd 0xbf870092    ; 04240: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 04244: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 04248: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 0424c: v_nop
    dd 0xbf870095    ; 04250: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 04254: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 0425c: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 04260: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000202ff, 0x7f800000    ; 04264: v_cndmask_b32_e64 v1, 0x7f800000, v1, s0
    dd 0x060202f2    ; 04270: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 04274: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 04278: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0427c: v_nop
    dd 0x06020215    ; 04280: v_add_f32_e32 v1, s21, v1
    dd 0x8c7e047e    ; 04284: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf880f9f    ; 04288: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x00810000, 0xffffc01a    ; 0428c: global_store_b32 v26, v1, s[2:3] offset:-64 scale_offset
    dd 0xbfc50000    ; 04298: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0429c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 042a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe80007e    ; 042a4: s_mov_b32 s0, exec_lo
    dd 0x7d983490    ; 042a8: v_cmpx_gt_u32_e32 16, v26
    dd 0xbfa513b7    ; 042ac: s_cbranch_execz 5047
    dd 0xbfc00000    ; 042b0: s_wait_loadcnt 0x0
    dd 0x10000900    ; 042b4: v_mul_f32_e32 v0, v0, v4
    dd 0xbf048116    ; 042b8: s_cmp_lt_i32 s22, 1
    dd 0xbf8700a1    ; 042bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06000105    ; 042c0: v_add_f32_e32 v0, v5, v0
    dd 0xbf88ff83    ; 042c4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202fa, 0xff000000    ; 042c8: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 042d0: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 042d8: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 042e0: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 042e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x040e0501    ; 042ec: v_max3_num_f32 v1, v1, v2, v3
    dd 0x2c020901    ; 042f4: v_max_num_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 042f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08000300    ; 042fc: v_sub_f32_e32 v0, v0, v1
    dd 0x100200ff, 0x3fb8aa3b    ; 04300: v_mul_f32_e32 v1, 0x3fb8aa3b, v0
    dd 0x7c3600ff, 0xc2ce8ed0    ; 04308: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v0
    dd 0xd41e0000, 0x020200ff, 0x42b17218    ; 04310: v_cmp_nlt_f32_e64 s0, 0x42b17218, v0
    dd 0xbf8700a3    ; 0431c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130002, 0x8405ff00, 0x3fb8aa3b    ; 04320: v_fma_f32 v2, v0, 0x3fb8aa3b, -v1
    dd 0x7e064701    ; 0432c: v_rndne_f32_e32 v3, v1
    dd 0xc88a0500, 0x00000701, 0x32a5705f    ; 04330: v_dual_fmamk_f32 v0, v0, 0x32a5705f, v2 :: v_dual_sub_f32 v1, v1, v3
    dd 0x7e041103    ; 0433c: v_cvt_i32_f32_e32 v2, v3
    dd 0xbf870092    ; 04340: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06000101    ; 04344: v_add_f32_e32 v0, v1, v0
    dd 0x7e004b00    ; 04348: v_exp_f32_e32 v0, v0
    dd 0x7e000000    ; 0434c: v_nop
    dd 0xbf870095    ; 04350: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0000, 0x02020500    ; 04354: v_ldexp_f32 v0, v0, v2
    dd 0x02000080    ; 0435c: v_cndmask_b32_e32 v0, 0, v0, vcc_lo
    dd 0xbf870091    ; 04360: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x000200ff, 0x7f800000    ; 04364: v_cndmask_b32_e64 v0, 0x7f800000, v0, s0
    dd 0x7e0202fa, 0xff000000    ; 04370: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 04378: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 04380: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 04388: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 04390: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 04394: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 04398: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 0439c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 043a0: v_add_f32_e32 v1, v1, v4
    dd 0x7e025501    ; 043a4: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 043a8: v_nop
    dd 0xbf870095    ; 043ac: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 043b0: v_mul_f32_e32 v0, v0, v1
    dd 0x06000015    ; 043b4: v_add_f32_e32 v0, s21, v0
    dd 0xbfa20051    ; 043b8: s_cbranch_scc1 81
    dd 0xbf8701c1    ; 043bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xca100100, 0x01020100    ; 043c0: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0x7e060300    ; 043c8: v_mov_b32_e32 v3, v0
    dd 0xbf068116    ; 043cc: s_cmp_eq_u32 s22, 1
    dd 0x7e080300    ; 043d0: v_mov_b32_e32 v4, v0
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 043d4: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 043e0: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 043ec: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xbf870194    ; 043f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 043fc: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0x06020501    ; 04408: v_add_f32_e32 v1, v1, v2
    dd 0xbf870091    ; 0440c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 04410: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 04414: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 04418: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020215    ; 0441c: v_add_f32_e32 v1, s21, v1
    dd 0x7e025501    ; 04420: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 04424: v_nop
    dd 0xbf870005    ; 04428: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10000300    ; 0442c: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa20033    ; 04430: s_cbranch_scc1 51
    dd 0x8100c116    ; 04434: s_add_co_i32 s0, s22, -1
    dd 0xbf8701d1    ; 04438: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e0202fa, 0xff000000    ; 0443c: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 04444: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 0444c: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 04454: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x8100c100    ; 0445c: s_add_co_i32 s0, s0, -1
    dd 0x06020501    ; 04460: v_add_f32_e32 v1, v1, v2
    dd 0xbf068000    ; 04464: s_cmp_eq_u32 s0, 0
    dd 0xbf870091    ; 04468: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 0446c: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 04470: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 04474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020215    ; 04478: v_add_f32_e32 v1, s21, v1
    dd 0x7e025501    ; 0447c: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 04480: v_nop
    dd 0xbf870095    ; 04484: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 04488: v_mul_f32_e32 v0, v0, v1
    dd 0xca100100, 0x01020100    ; 0448c: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0xca100100, 0x03040100    ; 04494: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v4, v0
    dd 0xbf870192    ; 0449c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 044a0: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 044ac: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xbf870213    ; 044b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 044bc: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 044c8: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870093    ; 044d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 044d8: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 044dc: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 044e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 044e4: v_add_f32_e32 v1, v1, v4
    dd 0x06020215    ; 044e8: v_add_f32_e32 v1, s21, v1
    dd 0xbf8702a1    ; 044ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 044f0: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 044f4: v_nop
    dd 0x10000300    ; 044f8: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa1ffce    ; 044fc: s_cbranch_scc0 65486
    dd 0xbf880f9f    ; 04500: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x00010000, 0x0000201a    ; 04504: global_store_b32 v26, v0, s[2:3] offset:32 scale_offset
    dd 0xbfb60003    ; 04510: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04514: s_endpgm
    dd 0xbf068004    ; 04518: s_cmp_eq_u32 s4, 0
    dd 0x7c940080    ; 0451c: v_cmp_eq_u32_e32 vcc_lo, 0, v0
    dd 0x980380c1    ; 04520: s_cselect_b32 s3, -1, 0
    dd 0xbf078902    ; 04524: s_cmp_lg_u32 s2, 9
    dd 0x980280c1    ; 04528: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 0452c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040302    ; 04530: s_or_b32 s4, s2, s3
    dd 0x8b02046a    ; 04534: s_and_b32 s2, vcc_lo, s4
    dd 0xbf870009    ; 04538: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862002    ; 0453c: s_and_saveexec_b32 s6, s2
    dd 0xbfa5000b    ; 04540: s_cbranch_execz 11
    dd 0xf4102080, 0xf80000d0    ; 04544: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xbfc70000    ; 0454c: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 04550: s_cmp_eq_u64 s[2:3], 0
    dd 0xbfa20006    ; 04554: s_cbranch_scc1 6
    dd 0xca100080, 0x01020081    ; 04558: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 1
    dd 0xbf880f9f    ; 04560: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x010c0000, 0x00000001    ; 04564: global_store_b32 v1, v2, s[2:3] scope:SCOPE_SYS
    dd 0xbfc50000    ; 04570: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 04574: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 04578: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a047e    ; 0457c: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa41302    ; 04580: s_cbranch_vccnz 4866
    dd 0xbf850003    ; 04584: s_clause 0x3
    dd 0xf4104200, 0xf80000b0    ; 04588: s_load_b128 s[8:11], s[0:1], 0xb0 nv
    dd 0xf4100100, 0xf80000cc    ; 04590: s_load_b32 s4, s[0:1], 0xcc nv
    dd 0xf4102380, 0xf8000040    ; 04598: s_load_b64 s[14:15], s[0:1], 0x40 nv
    dd 0xf4102080, 0xf8000078    ; 045a0: s_load_b64 s[2:3], s[0:1], 0x78 nv
    dd 0x84218205    ; 045a8: s_lshl_b32 s33, s5, 2
    dd 0x84448922    ; 045ac: s_lshl_b32 s68, s34, 9
    dd 0xbec50080    ; 045b0: s_mov_b32 s69, 0
    dd 0x84188a22    ; 045b4: s_lshl_b32 s24, s34, 10
    dd 0xbe990045    ; 045b8: s_mov_b32 s25, s69
    dd 0xbec90045    ; 045bc: s_mov_b32 s73, s69
    dd 0xbe900045    ; 045c0: s_mov_b32 s16, s69
    dd 0xbe910045    ; 045c4: s_mov_b32 s17, s69
    dd 0xbe920045    ; 045c8: s_mov_b32 s18, s69
    dd 0xbe930045    ; 045cc: s_mov_b32 s19, s69
    dd 0x7e180500    ; 045d0: v_readfirstlane_b32 s12, v0
    dd 0xbe940045    ; 045d4: s_mov_b32 s20, s69
    dd 0xbf88ff83    ; 045d8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020083    ; 045dc: v_lshlrev_b32_e32 v1, 3, v0
    dd 0xbe950045    ; 045e0: s_mov_b32 s21, s69
    dd 0x7e860280    ; 045e4: v_mov_b32_e32 v67, 0
    dd 0x854e860c    ; 045e8: s_lshr_b32 s78, s12, 6
    dd 0x8406830c    ; 045ec: s_lshl_b32 s6, s12, 3
    dd 0x8c05214e    ; 045f0: s_or_b32 s5, s78, s33
    dd 0x8b07ff06, 0x00000100    ; 045f4: s_and_b32 s7, s6, 0x100
    dd 0xbfc70000    ; 045fc: s_wait_kmcnt 0x0
    dd 0x8106c10b    ; 04600: s_add_co_i32 s6, s11, -1
    dd 0x84488107    ; 04604: s_lshl_b32 s72, s7, 1
    dd 0x894a0605    ; 04608: s_min_i32 s74, s5, s6
    dd 0xbe960045    ; 0460c: s_mov_b32 s22, s69
    dd 0x864b9f4a    ; 04610: s_ashr_i32 s75, s74, 31
    dd 0xbf118002    ; 04614: s_cmp_lg_u64 s[2:3], 0
    dd 0xaaccff4a, 0x0000a000    ; 04618: s_mul_u64 s[76:77], s[74:75], 0xa000
    dd 0x985180c1    ; 04620: s_cselect_b32 s81, -1, 0
    dd 0xbf108002    ; 04624: s_cmp_eq_u64 s[2:3], 0
    dd 0x368402ff, 0x000000f8    ; 04628: v_and_b32_e32 v66, 0xf8, v1
    dd 0xbe970045    ; 04630: s_mov_b32 s23, s69
    dd 0xa98e4c0e    ; 04634: s_add_nc_u64 s[14:15], s[14:15], s[76:77]
    dd 0x7e043a10    ; 04638: v_mov_b64_e32 v[2:3], s[16:17]
    dd 0x7e083a12    ; 0463c: v_mov_b64_e32 v[4:5], s[18:19]
    dd 0x7e0c3a14    ; 04640: v_mov_b64_e32 v[6:7], s[20:21]
    dd 0x7e103a16    ; 04644: v_mov_b64_e32 v[8:9], s[22:23]
    dd 0xa98e180e    ; 04648: s_add_nc_u64 s[14:15], s[14:15], s[24:25]
    dd 0x30028481    ; 0464c: v_lshlrev_b32_e32 v1, 1, v66
    dd 0xa98e480e    ; 04650: s_add_nc_u64 s[14:15], s[14:15], s[72:73]
    dd 0xbf880f9f    ; 04654: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 04658: s_clause 0x3
    dd 0xee05c00e, 0x0000000a, 0x00000001    ; 0465c: global_load_b128 v[10:13], v1, s[14:15]
    dd 0xee05c00e, 0x0000000e, 0x00280001    ; 04668: global_load_b128 v[14:17], v1, s[14:15] offset:10240
    dd 0xee05c00e, 0x00000012, 0x00500001    ; 04674: global_load_b128 v[18:21], v1, s[14:15] offset:20480
    dd 0xee05c00e, 0x00000016, 0x00780001    ; 04680: global_load_b128 v[22:25], v1, s[14:15] offset:30720
    dd 0xbfa2000b    ; 0468c: s_cbranch_scc1 11
    dd 0xbe8f0045    ; 04690: s_mov_b32 s15, s69
    dd 0x7e0c0343    ; 04694: v_mov_b32_e32 v6, v67
    dd 0x840e8144    ; 04698: s_lshl_b32 s14, s68, 1
    dd 0x7e0e0343    ; 0469c: v_mov_b32_e32 v7, v67
    dd 0xa9820e02    ; 046a0: s_add_nc_u64 s[2:3], s[2:3], s[14:15]
    dd 0x7e100343    ; 046a4: v_mov_b32_e32 v8, v67
    dd 0xa9824802    ; 046a8: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0x7e120343    ; 046ac: v_mov_b32_e32 v9, v67
    dd 0xee05c002, 0x00000002, 0x00000001    ; 046b0: global_load_b128 v[2:5], v1, s[2:3]
    dd 0xf4103180, 0xf8000060    ; 046bc: s_load_b64 s[70:71], s[0:1], 0x60 nv
    dd 0x8b028304    ; 046c4: s_and_b32 s2, s4, 3
    dd 0x9603084a    ; 046c8: s_mul_i32 s3, s74, s8
    dd 0xbf06840a    ; 046cc: s_cmp_eq_u32 s10, 4
    dd 0x38888407    ; 046d0: v_or_b32_e32 v68, s7, v66
    dd 0x980d80c1    ; 046d4: s_cselect_b32 s13, -1, 0
    dd 0xbf068102    ; 046d8: s_cmp_eq_u32 s2, 1
    dd 0x980680c1    ; 046dc: s_cselect_b32 s6, -1, 0
    dd 0xbf8704a1    ; 046e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x38548844    ; 046e4: v_or_b32_e32 v42, s68, v68
    dd 0x8b0d0d06    ; 046e8: s_and_b32 s13, s6, s13
    dd 0x8b027e0d    ; 046ec: s_and_b32 s2, s13, exec_lo
    dd 0xbf870001    ; 046f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470045, 0x02065403    ; 046f4: v_add_lshl_u32 v69, s3, v42, 1
    dd 0xbfa10023    ; 046fc: s_cbranch_scc0 35
    dd 0xf4106400, 0xf8000000    ; 04700: s_load_b256 s[16:23], s[0:1], 0x0 nv
    dd 0xbe9b0080    ; 04708: s_mov_b32 s27, 0
    dd 0xbe9a00ff, 0x00ffffff    ; 0470c: s_mov_b32 s26, 0xffffff
    dd 0xbfc70000    ; 04714: s_wait_kmcnt 0x0
    dd 0x8c19ff11, 0xfe000000    ; 04718: s_or_b32 s25, s17, 0xfe000000
    dd 0xbe980010    ; 04720: s_mov_b32 s24, s16
    dd 0xbf880f9f    ; 04724: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c3026, 0x00000045    ; 04728: buffer_load_b128 v[38:41], v69, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 04734: s_wait_xcnt 0x0
    dd 0x8c19ff13, 0xfe000000    ; 04738: s_or_b32 s25, s19, 0xfe000000
    dd 0xbe980012    ; 04740: s_mov_b32 s24, s18
    dd 0xc405c07c, 0x408c3022, 0x00000045    ; 04744: buffer_load_b128 v[34:37], v69, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 04750: s_wait_xcnt 0x0
    dd 0x8c19ff15, 0xfe000000    ; 04754: s_or_b32 s25, s21, 0xfe000000
    dd 0xbe980014    ; 0475c: s_mov_b32 s24, s20
    dd 0xc405c07c, 0x408c301e, 0x00000045    ; 04760: buffer_load_b128 v[30:33], v69, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 0476c: s_wait_xcnt 0x0
    dd 0x8c98fe16, 0x00000000, 0xfe000000    ; 04770: s_or_b64 s[24:25], s[22:23], 0xfe00000000000000
    dd 0xc405c07c, 0x408c301a, 0x00000045    ; 0477c: buffer_load_b128 v[26:29], v69, s[24:27], null offen scope:SCOPE_SYS
    dd 0xbfa00000    ; 04788: s_branch 0
    dd 0xf4102080, 0xf8000050    ; 0478c: s_load_b64 s[2:3], s[0:1], 0x50 nv
    dd 0x8552850c    ; 04794: s_lshr_b32 s82, s12, 5
    dd 0xbfc70000    ; 04798: s_wait_kmcnt 0x0
    dd 0xbf118046    ; 0479c: s_cmp_lg_u64 s[70:71], 0
    dd 0x985080c1    ; 047a0: s_cselect_b32 s80, -1, 0
    dd 0xbf108046    ; 047a4: s_cmp_eq_u64 s[70:71], 0
    dd 0xbfa20034    ; 047a8: s_cbranch_scc1 52
    dd 0x960cff52, 0x00001b00    ; 047ac: s_mul_i32 s12, s82, 0x1b00
    dd 0xbecf0080    ; 047b4: s_mov_b32 s79, 0
    dd 0x848e8244    ; 047b8: s_lshl_b64 s[14:15], s[68:69], 2
    dd 0x841a8207    ; 047bc: s_lshl_b32 s26, s7, 2
    dd 0xbe980081    ; 047c0: s_mov_b32 s24, 1
    dd 0xbe9600ff, 0x00010000    ; 047c4: s_mov_b32 s22, 0x10000
    dd 0xbe9500ff, 0x00014000    ; 047cc: s_mov_b32 s21, 0x14000
    dd 0xbe940098    ; 047d4: s_mov_b32 s20, 24
    dd 0xbe9200ff, 0x00180000    ; 047d8: s_mov_b32 s18, 0x180000
    dd 0xbe9100ff, 0x00800000    ; 047e0: s_mov_b32 s17, 0x800000
    dd 0xbe9000ff, 0x07100000    ; 047e8: s_mov_b32 s16, 0x7100000
    dd 0x8119ff0c, 0x00006480    ; 047f0: s_add_co_i32 s25, s12, 0x6480
    dd 0xaa9cff4e, 0x00005000    ; 047f8: s_mul_u64 s[28:29], s[78:79], 0x5000
    dd 0xbe9b004f    ; 04800: s_mov_b32 s27, s79
    dd 0xbe930011    ; 04804: s_mov_b32 s19, s17
    dd 0xbe97004f    ; 04808: s_mov_b32 s23, s79
    dd 0xa99c1c46    ; 0480c: s_add_nc_u64 s[28:29], s[70:71], s[28:29]
    dd 0xbf870499    ; 04810: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa98e0e1c    ; 04814: s_add_nc_u64 s[14:15], s[28:29], s[14:15]
    dd 0xa98e1a0e    ; 04818: s_add_nc_u64 s[14:15], s[14:15], s[26:27]
    dd 0xbf8704b9    ; 0481c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b07ff0f, 0x01ffffff    ; 04820: s_and_b32 s7, s15, 0x1ffffff
    dd 0xbe9a000e    ; 04828: s_mov_b32 s26, s14
    dd 0x8c1bff07, 0x80000000    ; 0482c: s_or_b32 s27, s7, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 04834: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 04840: v_nop
    dd 0x8119ff0c, 0x00007200    ; 04844: s_add_co_i32 s25, s12, 0x7200
    dd 0xa99aff0e, 0x00000080    ; 0484c: s_add_nc_u64 s[26:27], s[14:15], 0x80
    dd 0xbf870499    ; 04854: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b07ff1b, 0x01ffffff    ; 04858: s_and_b32 s7, s27, 0x1ffffff
    dd 0x8c1bff07, 0x80000000    ; 04860: s_or_b32 s27, s7, 0x80000000
    dd 0xbfcb000a    ; 04868: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1018    ; 0486c: tensor_load_to_lds s[24:27], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 04878: v_nop
    dd 0xaa8eff4a, 0x00000060    ; 0487c: s_mul_u64 s[14:15], s[74:75], 0x60
    dd 0xbf040b05    ; 04884: s_cmp_lt_i32 s5, s11
    dd 0xa9820e02    ; 04888: s_add_nc_u64 s[2:3], s[2:3], s[14:15]
    dd 0xf4008901, 0xf8000000    ; 0488c: s_load_b512 s[36:51], s[2:3], 0x0
    dd 0xf4006601, 0xf8000040    ; 04894: s_load_b256 s[24:31], s[2:3], 0x40
    dd 0xbfa10264    ; 0489c: s_cbranch_scc0 612
    dd 0xbf0c8104    ; 048a0: s_bitcmp0_b32 s4, 1
    dd 0xbfc70000    ; 048a4: s_wait_kmcnt 0x0
    dd 0x984980c1    ; 048a8: s_cselect_b32 s73, -1, 0
    dd 0x8b027e0d    ; 048ac: s_and_b32 s2, s13, exec_lo
    dd 0xbfa1028b    ; 048b0: s_cbranch_scc0 651
    dd 0xbed40022    ; 048b4: s_mov_b32 s84, s34
    dd 0xbfc00003    ; 048b8: s_wait_loadcnt 0x3
    dd 0x36544cff, 0x0000ffff    ; 048bc: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 048c4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 048cc: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 048d4: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 048e0: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 048e8: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 048f4: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 048fc: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0xbfc00002    ; 04908: s_wait_loadcnt 0x2
    dd 0x365c44ff, 0x0000ffff    ; 0490c: v_and_b32_e32 v46, 0xffff, v34
    dd 0xd4440005, 0x020244ff, 0x80010000    ; 04914: v_cmp_gt_i32_e64 s5, 0x80010000, v34
    dd 0x365e46ff, 0x0000ffff    ; 04920: v_and_b32_e32 v47, 0xffff, v35
    dd 0xd4440006, 0x020246ff, 0x80010000    ; 04928: v_cmp_gt_i32_e64 s6, 0x80010000, v35
    dd 0x366048ff, 0x0000ffff    ; 04934: v_and_b32_e32 v48, 0xffff, v36
    dd 0xd4440007, 0x020248ff, 0x80010000    ; 0493c: v_cmp_gt_i32_e64 s7, 0x80010000, v36
    dd 0x36624aff, 0x0000ffff    ; 04948: v_and_b32_e32 v49, 0xffff, v37
    dd 0xd4440008, 0x02024aff, 0x80010000    ; 04950: v_cmp_gt_i32_e64 s8, 0x80010000, v37
    dd 0xbfc00001    ; 0495c: s_wait_loadcnt 0x1
    dd 0x36643cff, 0x0000ffff    ; 04960: v_and_b32_e32 v50, 0xffff, v30
    dd 0xd4440009, 0x02023cff, 0x80010000    ; 04968: v_cmp_gt_i32_e64 s9, 0x80010000, v30
    dd 0x36663eff, 0x0000ffff    ; 04974: v_and_b32_e32 v51, 0xffff, v31
    dd 0xd444000a, 0x02023eff, 0x80010000    ; 0497c: v_cmp_gt_i32_e64 s10, 0x80010000, v31
    dd 0x366840ff, 0x0000ffff    ; 04988: v_and_b32_e32 v52, 0xffff, v32
    dd 0xd444000b, 0x020240ff, 0x80010000    ; 04990: v_cmp_gt_i32_e64 s11, 0x80010000, v32
    dd 0x366a42ff, 0x0000ffff    ; 0499c: v_and_b32_e32 v53, 0xffff, v33
    dd 0xd444000c, 0x020242ff, 0x80010000    ; 049a4: v_cmp_gt_i32_e64 s12, 0x80010000, v33
    dd 0xbfc00000    ; 049b0: s_wait_loadcnt 0x0
    dd 0x366c34ff, 0x0000ffff    ; 049b4: v_and_b32_e32 v54, 0xffff, v26
    dd 0xd444000d, 0x020234ff, 0x80010000    ; 049bc: v_cmp_gt_i32_e64 s13, 0x80010000, v26
    dd 0x366e36ff, 0x0000ffff    ; 049c8: v_and_b32_e32 v55, 0xffff, v27
    dd 0xd444000e, 0x020236ff, 0x80010000    ; 049d0: v_cmp_gt_i32_e64 s14, 0x80010000, v27
    dd 0xf4102580, 0xf8000000    ; 049dc: s_load_b64 s[22:23], s[0:1], 0x0 nv
    dd 0x367038ff, 0x0000ffff    ; 049e4: v_and_b32_e32 v56, 0xffff, v28
    dd 0xd444000f, 0x020238ff, 0x80010000    ; 049ec: v_cmp_gt_i32_e64 s15, 0x80010000, v28
    dd 0x36723aff, 0x0000ffff    ; 049f8: v_and_b32_e32 v57, 0xffff, v29
    dd 0xd4440010, 0x02023aff, 0x80010000    ; 04a00: v_cmp_gt_i32_e64 s16, 0x80010000, v29
    dd 0xd44a0011, 0x020254ff, 0x00008000    ; 04a0c: v_cmp_eq_u32_e64 s17, 0x8000, v42
    dd 0xd44a0012, 0x020256ff, 0x00008000    ; 04a18: v_cmp_eq_u32_e64 s18, 0x8000, v43
    dd 0xd44a0013, 0x020258ff, 0x00008000    ; 04a24: v_cmp_eq_u32_e64 s19, 0x8000, v44
    dd 0xd44a0014, 0x02025aff, 0x00008000    ; 04a30: v_cmp_eq_u32_e64 s20, 0x8000, v45
    dd 0xd44a0015, 0x02025cff, 0x00008000    ; 04a3c: v_cmp_eq_u32_e64 s21, 0x8000, v46
    dd 0x8c11116a    ; 04a48: s_or_b32 s17, vcc_lo, s17
    dd 0x8c021202    ; 04a4c: s_or_b32 s2, s2, s18
    dd 0x8c031303    ; 04a50: s_or_b32 s3, s3, s19
    dd 0x8c041404    ; 04a54: s_or_b32 s4, s4, s20
    dd 0x8c051505    ; 04a58: s_or_b32 s5, s5, s21
    dd 0x8c021102    ; 04a5c: s_or_b32 s2, s2, s17
    dd 0x7c945eff, 0x00008000    ; 04a60: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c030203    ; 04a68: s_or_b32 s3, s3, s2
    dd 0xd44a0002, 0x020260ff, 0x00008000    ; 04a6c: v_cmp_eq_u32_e64 s2, 0x8000, v48
    dd 0x8c040304    ; 04a78: s_or_b32 s4, s4, s3
    dd 0xd44a0003, 0x020262ff, 0x00008000    ; 04a7c: v_cmp_eq_u32_e64 s3, 0x8000, v49
    dd 0x8c066a06    ; 04a88: s_or_b32 s6, s6, vcc_lo
    dd 0x7c9464ff, 0x00008000    ; 04a8c: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v50
    dd 0x8c020207    ; 04a94: s_or_b32 s2, s7, s2
    dd 0x8c050506    ; 04a98: s_or_b32 s5, s6, s5
    dd 0x8c030308    ; 04a9c: s_or_b32 s3, s8, s3
    dd 0x8c020502    ; 04aa0: s_or_b32 s2, s2, s5
    dd 0x8c056a09    ; 04aa4: s_or_b32 s5, s9, vcc_lo
    dd 0x8c020203    ; 04aa8: s_or_b32 s2, s3, s2
    dd 0x7c9466ff, 0x00008000    ; 04aac: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c060402    ; 04ab4: s_or_b32 s6, s2, s4
    dd 0xd44a0002, 0x020268ff, 0x00008000    ; 04ab8: v_cmp_eq_u32_e64 s2, 0x8000, v52
    dd 0xd44a0003, 0x02026aff, 0x00008000    ; 04ac4: v_cmp_eq_u32_e64 s3, 0x8000, v53
    dd 0xd44a0004, 0x02026cff, 0x00008000    ; 04ad0: v_cmp_eq_u32_e64 s4, 0x8000, v54
    dd 0x8c076a0a    ; 04adc: s_or_b32 s7, s10, vcc_lo
    dd 0x7c946eff, 0x00008000    ; 04ae0: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v55
    dd 0x8c02020b    ; 04ae8: s_or_b32 s2, s11, s2
    dd 0x8c03030c    ; 04aec: s_or_b32 s3, s12, s3
    dd 0x8c04040d    ; 04af0: s_or_b32 s4, s13, s4
    dd 0x8c050507    ; 04af4: s_or_b32 s5, s7, s5
    dd 0x8c076a0e    ; 04af8: s_or_b32 s7, s14, vcc_lo
    dd 0x8c020502    ; 04afc: s_or_b32 s2, s2, s5
    dd 0x8c070407    ; 04b00: s_or_b32 s7, s7, s4
    dd 0x8c020203    ; 04b04: s_or_b32 s2, s3, s2
    dd 0x7c9470ff, 0x00008000    ; 04b08: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v56
    dd 0x8c030602    ; 04b10: s_or_b32 s3, s2, s6
    dd 0xd44a0002, 0x020272ff, 0x00008000    ; 04b14: v_cmp_eq_u32_e64 s2, 0x8000, v57
    dd 0x8c066a0f    ; 04b20: s_or_b32 s6, s15, vcc_lo
    dd 0x8c020210    ; 04b24: s_or_b32 s2, s16, s2
    dd 0x8c060706    ; 04b28: s_or_b32 s6, s6, s7
    dd 0xbf870499    ; 04b2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020602    ; 04b30: s_or_b32 s2, s2, s6
    dd 0x8f020302    ; 04b34: s_nor_b32 s2, s2, s3
    dd 0xbf870499    ; 04b38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 04b3c: s_and_saveexec_b32 s3, s2
    dd 0x8d02037e    ; 04b40: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5001b    ; 04b44: s_cbranch_execz 27
    dd 0xbf850001    ; 04b48: s_clause 0x1
    dd 0xf4104100, 0xf8000008    ; 04b4c: s_load_b128 s[4:7], s[0:1], 0x8 nv
    dd 0xf4102200, 0xf8000018    ; 04b54: s_load_b64 s[8:9], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 04b5c: s_wait_kmcnt 0x0
    dd 0x8c8afe16, 0x00000000, 0xfe000000    ; 04b60: s_or_b64 s[10:11], s[22:23], 0xfe00000000000000
    dd 0xbe8c01ff, 0x00ffffff    ; 04b6c: s_mov_b64 s[12:13], 0xffffff
    dd 0xbe9201ff, 0x00ffffff    ; 04b74: s_mov_b64 s[18:19], 0xffffff
    dd 0xbe9401ff, 0x00ffffff    ; 04b7c: s_mov_b64 s[20:21], 0xffffff
    dd 0xbea201ff, 0x00ffffff    ; 04b84: s_mov_b64 s[34:35], 0xffffff
    dd 0xca100129, 0x2a2a0125    ; 04b8c: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 04b94: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0x8c05ff05, 0xfe000000    ; 04b9c: s_or_b32 s5, s5, 0xfe000000
    dd 0x8c07ff07, 0xfe000000    ; 04ba4: s_or_b32 s7, s7, 0xfe000000
    dd 0x8c09ff09, 0xfe000000    ; 04bac: s_or_b32 s9, s9, 0xfe000000
    dd 0xbecf2202    ; 04bb4: s_or_saveexec_b32 s79, s2
    dd 0x7e743a0a    ; 04bb8: v_mov_b64_e32 v[58:59], s[10:11]
    dd 0x7e783a0c    ; 04bbc: v_mov_b64_e32 v[60:61], s[12:13]
    dd 0x7e6c3a04    ; 04bc0: v_mov_b64_e32 v[54:55], s[4:5]
    dd 0x7e703a12    ; 04bc4: v_mov_b64_e32 v[56:57], s[18:19]
    dd 0x7e643a06    ; 04bc8: v_mov_b64_e32 v[50:51], s[6:7]
    dd 0x7e683a14    ; 04bcc: v_mov_b64_e32 v[52:53], s[20:21]
    dd 0x7e5c3a08    ; 04bd0: v_mov_b64_e32 v[46:47], s[8:9]
    dd 0x7e603a22    ; 04bd4: v_mov_b64_e32 v[48:49], s[34:35]
    dd 0x8d7e4f7e    ; 04bd8: s_xor_b32 exec_lo, exec_lo, s79
    dd 0xbfa50368    ; 04bdc: s_cbranch_execz 872
    dd 0xbf850001    ; 04be0: s_clause 0x1
    dd 0xf4104d00, 0xf8000008    ; 04be4: s_load_b128 s[52:55], s[0:1], 0x8 nv
    dd 0xf4102500, 0xf8000018    ; 04bec: s_load_b64 s[20:21], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 04bf4: s_wait_kmcnt 0x0
    dd 0x8cb8fe16, 0x00000000, 0xfe000000    ; 04bf8: s_or_b64 s[56:57], s[22:23], 0xfe00000000000000
    dd 0xbeba01ff, 0x00ffffff    ; 04c04: s_mov_b64 s[58:59], 0xffffff
    dd 0xbebe01ff, 0x00ffffff    ; 04c0c: s_mov_b64 s[62:63], 0xffffff
    dd 0xbe9300ff, 0x00100000    ; 04c14: s_mov_b32 s19, 0x100000
    dd 0xbe920080    ; 04c1c: s_mov_b32 s18, 0
    dd 0x8c3dff35, 0xfe000000    ; 04c20: s_or_b32 s61, s53, 0xfe000000
    dd 0x8c41ff37, 0xfe000000    ; 04c28: s_or_b32 s65, s55, 0xfe000000
    dd 0xbeb5003d    ; 04c30: s_mov_b32 s53, s61
    dd 0x8c15ff15, 0xfe000000    ; 04c34: s_or_b32 s21, s21, 0xfe000000
    dd 0xbeb70041    ; 04c3c: s_mov_b32 s55, s65
    dd 0xbfa00009    ; 04c40: s_branch 9
    dd 0x8c7e027e    ; 04c44: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 04c48: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02177e    ; 04c4c: s_and_b32 s2, exec_lo, s23
    dd 0x91037e22    ; 04c50: s_and_not1_b32 s3, s34, exec_lo
    dd 0x8b047e23    ; 04c54: s_and_b32 s4, s35, exec_lo
    dd 0x8c121202    ; 04c58: s_or_b32 s18, s2, s18
    dd 0x8c220403    ; 04c5c: s_or_b32 s34, s3, s4
    dd 0x917e127e    ; 04c60: s_and_not1_b32 exec_lo, exec_lo, s18
    dd 0xbfa5031d    ; 04c64: s_cbranch_execz 797
    dd 0x36544cff, 0x0000ffff    ; 04c68: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 04c70: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 04c78: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 04c80: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 04c8c: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 04c94: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 04ca0: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 04ca8: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 04cb4: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 04cc0: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 04ccc: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 04cd8: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 04ce4: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 04ce8: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 04cec: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 04cf0: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 04cf4: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 04cf8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 04cfc: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 04d00: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 04d04: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 04d08: s_and_saveexec_b32 s2, s3
    dd 0xbfa50004    ; 04d0c: s_cbranch_execz 4
    dd 0xbf884f9f    ; 04d10: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c7026, 0x00000045    ; 04d14: buffer_load_b128 v[38:41], v69, s[56:59], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 04d20: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04d24: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365444ff, 0x0000ffff    ; 04d28: v_and_b32_e32 v42, 0xffff, v34
    dd 0x7c8844ff, 0x80010000    ; 04d30: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v34
    dd 0x365646ff, 0x0000ffff    ; 04d38: v_and_b32_e32 v43, 0xffff, v35
    dd 0xd4440002, 0x020246ff, 0x80010000    ; 04d40: v_cmp_gt_i32_e64 s2, 0x80010000, v35
    dd 0x365848ff, 0x0000ffff    ; 04d4c: v_and_b32_e32 v44, 0xffff, v36
    dd 0xd4440003, 0x020248ff, 0x80010000    ; 04d54: v_cmp_gt_i32_e64 s3, 0x80010000, v36
    dd 0x365a4aff, 0x0000ffff    ; 04d60: v_and_b32_e32 v45, 0xffff, v37
    dd 0xd4440004, 0x02024aff, 0x80010000    ; 04d68: v_cmp_gt_i32_e64 s4, 0x80010000, v37
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 04d74: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 04d80: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 04d8c: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 04d98: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 04da4: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 04da8: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 04dac: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 04db0: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 04db4: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 04db8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 04dbc: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 04dc0: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 04dc4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 04dc8: s_and_saveexec_b32 s2, s3
    dd 0xbfa50005    ; 04dcc: s_cbranch_execz 5
    dd 0xbebc0034    ; 04dd0: s_mov_b32 s60, s52
    dd 0xbf884f9f    ; 04dd4: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c7822, 0x00000045    ; 04dd8: buffer_load_b128 v[34:37], v69, s[60:63], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 04de4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04de8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x36543cff, 0x0000ffff    ; 04dec: v_and_b32_e32 v42, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 04df4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x36563eff, 0x0000ffff    ; 04dfc: v_and_b32_e32 v43, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 04e04: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365840ff, 0x0000ffff    ; 04e10: v_and_b32_e32 v44, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 04e18: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365a42ff, 0x0000ffff    ; 04e24: v_and_b32_e32 v45, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 04e2c: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 04e38: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 04e44: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 04e50: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 04e5c: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 04e68: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 04e6c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 04e70: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 04e74: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 04e78: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 04e7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 04e80: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 04e84: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 04e88: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 04e8c: s_and_saveexec_b32 s2, s3
    dd 0xbfa50007    ; 04e90: s_cbranch_execz 7
    dd 0xbec00036    ; 04e94: s_mov_b32 s64, s54
    dd 0xbec2003e    ; 04e98: s_mov_b32 s66, s62
    dd 0xbec3003f    ; 04e9c: s_mov_b32 s67, s63
    dd 0xbf884f9f    ; 04ea0: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c801e, 0x00000045    ; 04ea4: buffer_load_b128 v[30:33], v69, s[64:67], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 04eb0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 04eb4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365434ff, 0x0000ffff    ; 04eb8: v_and_b32_e32 v42, 0xffff, v26
    dd 0x7c8834ff, 0x80010000    ; 04ec0: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v26
    dd 0x365636ff, 0x0000ffff    ; 04ec8: v_and_b32_e32 v43, 0xffff, v27
    dd 0xd4440002, 0x020236ff, 0x80010000    ; 04ed0: v_cmp_gt_i32_e64 s2, 0x80010000, v27
    dd 0x365838ff, 0x0000ffff    ; 04edc: v_and_b32_e32 v44, 0xffff, v28
    dd 0xbe960080    ; 04ee4: s_mov_b32 s22, 0
    dd 0xd4440003, 0x020238ff, 0x80010000    ; 04ee8: v_cmp_gt_i32_e64 s3, 0x80010000, v28
    dd 0x365a3aff, 0x0000ffff    ; 04ef4: v_and_b32_e32 v45, 0xffff, v29
    dd 0xd4440004, 0x02023aff, 0x80010000    ; 04efc: v_cmp_gt_i32_e64 s4, 0x80010000, v29
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 04f08: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 04f14: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 04f20: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 04f2c: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 04f38: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 04f3c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 04f40: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 04f44: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 04f48: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 04f4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 04f50: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 04f54: s_or_b32 s2, s4, s2
    dd 0xbf870009    ; 04f58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe892002    ; 04f5c: s_and_saveexec_b32 s9, s2
    dd 0xbfa5002f    ; 04f60: s_cbranch_execz 47
    dd 0xbe96003e    ; 04f64: s_mov_b32 s22, s62
    dd 0xbe97003f    ; 04f68: s_mov_b32 s23, s63
    dd 0xbf884f9f    ; 04f6c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c281a, 0x00000045    ; 04f70: buffer_load_b128 v[26:29], v69, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 04f7c: s_wait_loadcnt 0x0
    dd 0x365434ff, 0x0000ffff    ; 04f80: v_and_b32_e32 v42, 0xffff, v26
    dd 0x365636ff, 0x0000ffff    ; 04f88: v_and_b32_e32 v43, 0xffff, v27
    dd 0x365838ff, 0x0000ffff    ; 04f90: v_and_b32_e32 v44, 0xffff, v28
    dd 0x365a3aff, 0x0000ffff    ; 04f98: v_and_b32_e32 v45, 0xffff, v29
    dd 0x7c8834ff, 0x80010000    ; 04fa0: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v26
    dd 0xd4440002, 0x020236ff, 0x80010000    ; 04fa8: v_cmp_gt_i32_e64 s2, 0x80010000, v27
    dd 0xd4440003, 0x020238ff, 0x80010000    ; 04fb4: v_cmp_gt_i32_e64 s3, 0x80010000, v28
    dd 0xd4440004, 0x02023aff, 0x80010000    ; 04fc0: v_cmp_gt_i32_e64 s4, 0x80010000, v29
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 04fcc: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 04fd8: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 04fe4: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 04ff0: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 04ffc: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05000: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05004: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05008: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 0500c: s_or_b32 s2, s5, s2
    dd 0xbf870009    ; 05010: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c020203    ; 05014: s_or_b32 s2, s3, s2
    dd 0xbfc50000    ; 05018: s_wait_xcnt 0x0
    dd 0x8c160204    ; 0501c: s_or_b32 s22, s4, s2
    dd 0x8c7e097e    ; 05020: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbfc00000    ; 05024: s_wait_loadcnt 0x0
    dd 0x36544cff, 0x0000ffff    ; 05028: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 05030: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 05038: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 05040: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 0504c: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 05054: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 05060: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 05068: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0x365c44ff, 0x0000ffff    ; 05074: v_and_b32_e32 v46, 0xffff, v34
    dd 0xd4440005, 0x020244ff, 0x80010000    ; 0507c: v_cmp_gt_i32_e64 s5, 0x80010000, v34
    dd 0x365e46ff, 0x0000ffff    ; 05088: v_and_b32_e32 v47, 0xffff, v35
    dd 0xbe9700c1    ; 05090: s_mov_b32 s23, -1
    dd 0xd4440006, 0x020246ff, 0x80010000    ; 05094: v_cmp_gt_i32_e64 s6, 0x80010000, v35
    dd 0x8c237e23    ; 050a0: s_or_b32 s35, s35, exec_lo
    dd 0x366048ff, 0x0000ffff    ; 050a4: v_and_b32_e32 v48, 0xffff, v36
    dd 0xd4440007, 0x020248ff, 0x80010000    ; 050ac: v_cmp_gt_i32_e64 s7, 0x80010000, v36
    dd 0x36624aff, 0x0000ffff    ; 050b8: v_and_b32_e32 v49, 0xffff, v37
    dd 0xd4440008, 0x02024aff, 0x80010000    ; 050c0: v_cmp_gt_i32_e64 s8, 0x80010000, v37
    dd 0x36643cff, 0x0000ffff    ; 050cc: v_and_b32_e32 v50, 0xffff, v30
    dd 0xd4440009, 0x02023cff, 0x80010000    ; 050d4: v_cmp_gt_i32_e64 s9, 0x80010000, v30
    dd 0x36663eff, 0x0000ffff    ; 050e0: v_and_b32_e32 v51, 0xffff, v31
    dd 0xd444000a, 0x02023eff, 0x80010000    ; 050e8: v_cmp_gt_i32_e64 s10, 0x80010000, v31
    dd 0x366840ff, 0x0000ffff    ; 050f4: v_and_b32_e32 v52, 0xffff, v32
    dd 0xd444000b, 0x020240ff, 0x80010000    ; 050fc: v_cmp_gt_i32_e64 s11, 0x80010000, v32
    dd 0x366a42ff, 0x0000ffff    ; 05108: v_and_b32_e32 v53, 0xffff, v33
    dd 0xd444000c, 0x020242ff, 0x80010000    ; 05110: v_cmp_gt_i32_e64 s12, 0x80010000, v33
    dd 0xd44a000d, 0x020254ff, 0x00008000    ; 0511c: v_cmp_eq_u32_e64 s13, 0x8000, v42
    dd 0xd44a000e, 0x020256ff, 0x00008000    ; 05128: v_cmp_eq_u32_e64 s14, 0x8000, v43
    dd 0xd44a000f, 0x020258ff, 0x00008000    ; 05134: v_cmp_eq_u32_e64 s15, 0x8000, v44
    dd 0xd44a0010, 0x02025aff, 0x00008000    ; 05140: v_cmp_eq_u32_e64 s16, 0x8000, v45
    dd 0xd44a0011, 0x02025cff, 0x00008000    ; 0514c: v_cmp_eq_u32_e64 s17, 0x8000, v46
    dd 0x8c0d0d6a    ; 05158: s_or_b32 s13, vcc_lo, s13
    dd 0x8c020e02    ; 0515c: s_or_b32 s2, s2, s14
    dd 0x8c030f03    ; 05160: s_or_b32 s3, s3, s15
    dd 0x8c041004    ; 05164: s_or_b32 s4, s4, s16
    dd 0x8c051105    ; 05168: s_or_b32 s5, s5, s17
    dd 0x8c020d02    ; 0516c: s_or_b32 s2, s2, s13
    dd 0x7c945eff, 0x00008000    ; 05170: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c030203    ; 05178: s_or_b32 s3, s3, s2
    dd 0xd44a0002, 0x020260ff, 0x00008000    ; 0517c: v_cmp_eq_u32_e64 s2, 0x8000, v48
    dd 0x8c040304    ; 05188: s_or_b32 s4, s4, s3
    dd 0xd44a0003, 0x020262ff, 0x00008000    ; 0518c: v_cmp_eq_u32_e64 s3, 0x8000, v49
    dd 0x8c066a06    ; 05198: s_or_b32 s6, s6, vcc_lo
    dd 0x7c9464ff, 0x00008000    ; 0519c: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v50
    dd 0x8c020207    ; 051a4: s_or_b32 s2, s7, s2
    dd 0x8c050506    ; 051a8: s_or_b32 s5, s6, s5
    dd 0x8c030308    ; 051ac: s_or_b32 s3, s8, s3
    dd 0x8c020502    ; 051b0: s_or_b32 s2, s2, s5
    dd 0x8c056a09    ; 051b4: s_or_b32 s5, s9, vcc_lo
    dd 0x8c020203    ; 051b8: s_or_b32 s2, s3, s2
    dd 0x7c9466ff, 0x00008000    ; 051bc: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c040204    ; 051c4: s_or_b32 s4, s4, s2
    dd 0xd44a0002, 0x020268ff, 0x00008000    ; 051c8: v_cmp_eq_u32_e64 s2, 0x8000, v52
    dd 0xd44a0003, 0x02026aff, 0x00008000    ; 051d4: v_cmp_eq_u32_e64 s3, 0x8000, v53
    dd 0x8c066a0a    ; 051e0: s_or_b32 s6, s10, vcc_lo
    dd 0x8c02020b    ; 051e4: s_or_b32 s2, s11, s2
    dd 0x8c03030c    ; 051e8: s_or_b32 s3, s12, s3
    dd 0x8c050506    ; 051ec: s_or_b32 s5, s6, s5
    dd 0xbf870499    ; 051f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020502    ; 051f4: s_or_b32 s2, s2, s5
    dd 0x8c020203    ; 051f8: s_or_b32 s2, s3, s2
    dd 0xbf870499    ; 051fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020204    ; 05200: s_or_b32 s2, s4, s2
    dd 0x8c031602    ; 05204: s_or_b32 s3, s2, s22
    dd 0xbf870009    ; 05208: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 0520c: s_and_saveexec_b32 s2, s3
    dd 0xbfa5fe8c    ; 05210: s_cbranch_execz 65164
    dd 0x8113c113    ; 05214: s_add_co_i32 s19, s19, -1
    dd 0xbf870009    ; 05218: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068013    ; 0521c: s_cmp_eq_u32 s19, 0
    dd 0x980380c1    ; 05220: s_cselect_b32 s3, -1, 0
    dd 0x91237e23    ; 05224: s_and_not1_b32 s35, s35, exec_lo
    dd 0x92177e03    ; 05228: s_or_not1_b32 s23, s3, exec_lo
    dd 0xbfa0fe85    ; 0522c: s_branch 65157
    dd 0xbfc00003    ; 05230: s_wait_loadcnt 0x3
    dd 0x30148881    ; 05234: v_lshlrev_b32_e32 v10, 1, v68
    dd 0xbe840080    ; 05238: s_mov_b32 s4, 0
    dd 0xbfc00002    ; 0523c: s_wait_loadcnt 0x2
    dd 0x321c8881    ; 05240: v_lshrrev_b32_e32 v14, 1, v68
    dd 0x8b028652    ; 05244: s_and_b32 s2, s82, 6
    dd 0xbfc70000    ; 05248: s_wait_kmcnt 0x0
    dd 0xd635000f, 0x0429fe4e, 0x00001020    ; 0524c: v_mad_u32 v15, s78, 0x1020, v10
    dd 0xbe850004    ; 05258: s_mov_b32 s5, s4
    dd 0x7e200280    ; 0525c: v_mov_b32_e32 v16, 0
    dd 0x84038252    ; 05260: s_lshl_b32 s3, s82, 2
    dd 0xbe860004    ; 05264: s_mov_b32 s6, s4
    dd 0x84028202    ; 05268: s_lshl_b32 s2, s2, 2
    dd 0xbe870004    ; 0526c: s_mov_b32 s7, s4
    dd 0xd60b0011, 0x0009490e    ; 05270: v_mad_u32_u24 v17, v14, 36, s2
    dd 0x8c028403    ; 05278: s_or_b32 s2, s3, 4
    dd 0x7e183a06    ; 0527c: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 05280: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xd60b000e, 0x0009490e    ; 05284: v_mad_u32_u24 v14, v14, 36, s2
    dd 0xbf881f9f    ; 0528c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c2400, 0x00000a0f    ; 05290: ds_store_b128 v15, v[10:13] offset:9216
    dd 0xdb7c2800, 0x00000a0f    ; 05298: ds_store_b128 v15, v[10:13] offset:10240
    dd 0xdb7c2c00, 0x00000a0f    ; 052a0: ds_store_b128 v15, v[10:13] offset:11264
    dd 0xdb7c3000, 0x00000a0f    ; 052a8: ds_store_b128 v15, v[10:13] offset:12288
    dd 0xbf880f9f    ; 052b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x0000100e    ; 052b4: ds_store_b32 v14, v16
    dd 0xd8380900, 0x00101011    ; 052bc: ds_store_2addr_b32 v17, v16, v16 offset1:9
    dd 0xd8381209, 0x0010100e    ; 052c4: ds_store_2addr_b32 v14, v16, v16 offset0:9 offset1:18
    dd 0xd8381b12, 0x00101011    ; 052cc: ds_store_2addr_b32 v17, v16, v16 offset0:18 offset1:27
    dd 0xd834006c, 0x0000100e    ; 052d4: ds_store_b32 v14, v16 offset:108
    dd 0xbfa008f8    ; 052dc: s_branch 2296
    dd 0xbeba0022    ; 052e0: s_mov_b32 s58, s34
    dd 0xbf02800a    ; 052e4: s_cmp_gt_i32 s10, 0
    dd 0x980280c1    ; 052e8: s_cselect_b32 s2, -1, 0
    dd 0x8b037e06    ; 052ec: s_and_b32 s3, s6, exec_lo
    dd 0xbfa10265    ; 052f0: s_cbranch_scc0 613
    dd 0x8b027e02    ; 052f4: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10297    ; 052f8: s_cbranch_scc0 663
    dd 0xf4102500, 0xf80000d0    ; 052fc: s_load_b64 s[20:21], s[0:1], 0xd0 nv
    dd 0xbfc00003    ; 05304: s_wait_loadcnt 0x3
    dd 0xca100080, 0x2a280080    ; 05308: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x26260080    ; 05310: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xbfc00002    ; 05318: s_wait_loadcnt 0x2
    dd 0x7e480280    ; 0531c: v_mov_b32_e32 v36, 0
    dd 0xbe970080    ; 05320: s_mov_b32 s23, 0
    dd 0x7e4a0280    ; 05324: v_mov_b32_e32 v37, 0
    dd 0xbe8e00ff, 0x00ffffff    ; 05328: s_mov_b32 s14, 0xffffff
    dd 0x7e440280    ; 05330: v_mov_b32_e32 v34, 0
    dd 0xbe9201ff, 0x00ffffff    ; 05334: s_mov_b64 s[18:19], 0xffffff
    dd 0x7e460280    ; 0533c: v_mov_b32_e32 v35, 0
    dd 0xbe960017    ; 05340: s_mov_b32 s22, s23
    dd 0xbfc00000    ; 05344: s_wait_loadcnt 0x0
    dd 0xca100081, 0x2b1a00ff, 0x80008000    ; 05348: v_dual_mov_b32 v43, 1 :: v_dual_mov_b32 v26, 0x80008000
    dd 0xbf870001    ; 05354: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca100080, 0x281a011a    ; 05358: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v27, v26
    dd 0xbfc70000    ; 05360: s_wait_kmcnt 0x0
    dd 0xbf108014    ; 05364: s_cmp_eq_u64 s[20:21], 0
    dd 0x7e38031a    ; 05368: v_mov_b32_e32 v28, v26
    dd 0x980980c1    ; 0536c: s_cselect_b32 s9, -1, 0
    dd 0x7e3a031a    ; 05370: v_mov_b32_e32 v29, v26
    dd 0xbea2003a    ; 05374: s_mov_b32 s34, s58
    dd 0x84828316    ; 05378: s_lshl_b64 s[2:3], s[22:23], 3
    dd 0xbe8f0017    ; 0537c: s_mov_b32 s15, s23
    dd 0xa9820200    ; 05380: s_add_nc_u64 s[2:3], s[0:1], s[2:3]
    dd 0xf4102081, 0xf8000000    ; 05384: s_load_b64 s[2:3], s[2:3], 0x0 nv
    dd 0xbfc70000    ; 0538c: s_wait_kmcnt 0x0
    dd 0x8c90fe02, 0x00000000, 0xfe000000    ; 05390: s_or_b64 s[16:17], s[2:3], 0xfe00000000000000
    dd 0xbf870009    ; 0539c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe8c0010    ; 053a0: s_mov_b32 s12, s16
    dd 0xbe8d0011    ; 053a4: s_mov_b32 s13, s17
    dd 0xbf880f9f    ; 053a8: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c181e, 0x00000045    ; 053ac: buffer_load_b128 v[30:33], v69, s[12:15], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 053b8: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 053bc: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 053c4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 053cc: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 053d4: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 053e0: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 053e8: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 053f4: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 053fc: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 05408: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05414: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05420: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 0542c: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 05438: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 0543c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05440: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05444: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 05448: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 0544c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05450: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05454: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 05458: s_wait_xcnt 0x0
    dd 0xbe8b2002    ; 0545c: s_and_saveexec_b32 s11, s2
    dd 0xbfa60027    ; 05460: s_cbranch_execnz 39
    dd 0x8c7e0b7e    ; 05464: s_or_b32 exec_lo, exec_lo, s11
    dd 0xbf88cf9f    ; 05468: s_wait_alu depctr_va_vdst(12)
    dd 0xc407407c, 0x408c201a, 0x00000045    ; 0546c: buffer_store_b128 v[26:29], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbe8200ff, 0xffff0000    ; 05478: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05480: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001e0002, 0x2d401e2c    ; 05484: v_dual_lshlrev_b32 v44, 16, v30 :: v_dual_bitop2_b32 v45, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05490: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001f0002, 0x1f401f1e    ; 05498: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 054a4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 054ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00200002, 0x2f40202e    ; 054b0: v_dual_lshlrev_b32 v46, 16, v32 :: v_dual_bitop2_b32 v47, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 054bc: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00210002, 0x21402120    ; 054c4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xcc294026, 0x1a023d26    ; 054d0: v_pk_add_f32 v[38:39], v[38:39], v[30:31]
    dd 0xcc294028, 0x1a025928    ; 054d8: v_pk_add_f32 v[40:41], v[40:41], v[44:45]
    dd 0xcc294024, 0x1a025d24    ; 054e0: v_pk_add_f32 v[36:37], v[36:37], v[46:47]
    dd 0x81168116    ; 054e8: s_add_co_i32 s22, s22, 1
    dd 0xcc294022, 0x1a024122    ; 054ec: v_pk_add_f32 v[34:35], v[34:35], v[32:33]
    dd 0xbf060a16    ; 054f4: s_cmp_eq_u32 s22, s10
    dd 0xbfa1ff9f    ; 054f8: s_cbranch_scc0 65439
    dd 0xbfa00221    ; 054fc: s_branch 545
    dd 0xbe8d00ff, 0x00100000    ; 05500: s_mov_b32 s13, 0x100000
    dd 0xbe8c0080    ; 05508: s_mov_b32 s12, 0
    dd 0xbfa00019    ; 0550c: s_branch 25
    dd 0x8c7e027e    ; 05510: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05514: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x92397e38    ; 05518: s_or_not1_b32 s57, s56, exec_lo
    dd 0x92387e37    ; 0551c: s_or_not1_b32 s56, s55, exec_lo
    dd 0x8c7e367e    ; 05520: s_or_b32 exec_lo, exec_lo, s54
    dd 0xbf870009    ; 05524: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x92377e39    ; 05528: s_or_not1_b32 s55, s57, exec_lo
    dd 0x92367e38    ; 0552c: s_or_not1_b32 s54, s56, exec_lo
    dd 0x8c7e357e    ; 05530: s_or_b32 exec_lo, exec_lo, s53
    dd 0xbf870009    ; 05534: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x91027e23    ; 05538: s_and_not1_b32 s2, s35, exec_lo
    dd 0x8b037e37    ; 0553c: s_and_b32 s3, s55, exec_lo
    dd 0x91047e22    ; 05540: s_and_not1_b32 s4, s34, exec_lo
    dd 0x8b057e36    ; 05544: s_and_b32 s5, s54, exec_lo
    dd 0x8c230302    ; 05548: s_or_b32 s35, s2, s3
    dd 0x8c220504    ; 0554c: s_or_b32 s34, s4, s5
    dd 0x8c7e347e    ; 05550: s_or_b32 exec_lo, exec_lo, s52
    dd 0xbf870009    ; 05554: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02227e    ; 05558: s_and_b32 s2, exec_lo, s34
    dd 0x91037e0f    ; 0555c: s_and_not1_b32 s3, s15, exec_lo
    dd 0x8b047e23    ; 05560: s_and_b32 s4, s35, exec_lo
    dd 0x8c0c0c02    ; 05564: s_or_b32 s12, s2, s12
    dd 0x8c0f0403    ; 05568: s_or_b32 s15, s3, s4
    dd 0x917e0c7e    ; 0556c: s_and_not1_b32 exec_lo, exec_lo, s12
    dd 0xbfa500cb    ; 05570: s_cbranch_execz 203
    dd 0x8c237e23    ; 05574: s_or_b32 s35, s35, exec_lo
    dd 0x8c227e22    ; 05578: s_or_b32 s34, s34, exec_lo
    dd 0xbf884f9f    ; 0557c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 05580: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 0558c: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 05590: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 05598: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 055a0: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 055a8: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 055b4: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 055bc: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 055c8: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 055d0: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 055dc: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 055e8: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 055f4: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05600: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 0560c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05610: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05614: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05618: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 0561c: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 05620: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05624: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05628: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 0562c: s_wait_xcnt 0x0
    dd 0xbe832002    ; 05630: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 05634: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d34037e    ; 05638: s_xor_b32 s52, exec_lo, s3
    dd 0xbfa5ffc4    ; 0563c: s_cbranch_execz 65476
    dd 0xbeb600c1    ; 05640: s_mov_b32 s54, -1
    dd 0xbeb700c1    ; 05644: s_mov_b32 s55, -1
    dd 0xbf884f9f    ; 05648: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 0564c: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 05658: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 0565c: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 05664: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 0566c: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 05674: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 05680: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 05688: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 05694: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 0569c: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 056a8: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 056b4: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 056c0: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 056cc: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 056d8: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 056dc: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 056e0: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 056e4: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 056e8: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 056ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 056f0: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 056f4: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 056f8: s_wait_xcnt 0x0
    dd 0xbeb52002    ; 056fc: s_and_saveexec_b32 s53, s2
    dd 0xbfa5ff8b    ; 05700: s_cbranch_execz 65419
    dd 0xbeb800c1    ; 05704: s_mov_b32 s56, -1
    dd 0xbeb900c1    ; 05708: s_mov_b32 s57, -1
    dd 0xbf884f9f    ; 0570c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 05710: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 0571c: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 05720: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 05728: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 05730: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 05738: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 05744: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 0574c: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 05758: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 05760: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 0576c: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05778: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05784: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05790: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 0579c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 057a0: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 057a4: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 057a8: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 057ac: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 057b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 057b4: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 057b8: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 057bc: s_wait_xcnt 0x0
    dd 0xbeb62002    ; 057c0: s_and_saveexec_b32 s54, s2
    dd 0xbfa5ff56    ; 057c4: s_cbranch_execz 65366
    dd 0xbf884f9f    ; 057c8: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 057cc: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 057d8: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 057dc: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 057e4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 057ec: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 057f4: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 05800: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 05808: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 05814: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 0581c: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 05828: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05834: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05840: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 0584c: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 05858: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 0585c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05860: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05864: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 05868: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 0586c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05870: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 05874: s_or_b32 s3, s4, s2
    dd 0xbfc50000    ; 05878: s_wait_xcnt 0x0
    dd 0xbe822003    ; 0587c: s_and_saveexec_b32 s2, s3
    dd 0xbfa5ff23    ; 05880: s_cbranch_execz 65315
    dd 0x810dc40d    ; 05884: s_add_co_i32 s13, s13, -4
    dd 0xbf870009    ; 05888: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf06800d    ; 0588c: s_cmp_eq_u32 s13, 0
    dd 0x980380c1    ; 05890: s_cselect_b32 s3, -1, 0
    dd 0x8d38c17e    ; 05894: s_xor_b32 s56, exec_lo, -1
    dd 0x92377e03    ; 05898: s_or_not1_b32 s55, s3, exec_lo
    dd 0xbfa0ff1c    ; 0589c: s_branch 65308
    dd 0x8c7e0c7e    ; 058a0: s_or_b32 exec_lo, exec_lo, s12
    dd 0x8d02c10f    ; 058a4: s_xor_b32 s2, s15, -1
    dd 0xbf870499    ; 058a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 058ac: s_and_saveexec_b32 s3, s2
    dd 0x8d02037e    ; 058b0: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa50005    ; 058b4: s_cbranch_execz 5
    dd 0x8b6a097e    ; 058b8: s_and_b32 vcc_lo, exec_lo, s9
    dd 0xbfa40003    ; 058bc: s_cbranch_vccnz 3
    dd 0xee068014, 0x158c0000, 0x0000002a    ; 058c0: global_store_b32 v42, v43, s[20:21] scope:SCOPE_SYS
    dd 0xbfc50000    ; 058cc: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 058d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbea2003a    ; 058d4: s_mov_b32 s34, s58
    dd 0xbfa0fee2    ; 058d8: s_branch 65250
    dd 0x8c7e127e    ; 058dc: s_or_b32 exec_lo, exec_lo, s18
    dd 0x8d02c122    ; 058e0: s_xor_b32 s2, s34, -1
    dd 0xbf870499    ; 058e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 058e8: s_and_saveexec_b32 s3, s2
    dd 0x8d04037e    ; 058ec: s_xor_b32 s4, exec_lo, s3
    dd 0xbfa5000f    ; 058f0: s_cbranch_execz 15
    dd 0xf4102080, 0xf80000d0    ; 058f4: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xca100129, 0x2a2a0125    ; 058fc: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 05904: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0xbfc70000    ; 0590c: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 05910: s_cmp_eq_u64 s[2:3], 0
    dd 0xbfa20006    ; 05914: s_cbranch_scc1 6
    dd 0xca100080, 0x2e2e0081    ; 05918: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 1
    dd 0xbf880f9f    ; 05920: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x178c0000, 0x0000002e    ; 05924: global_store_b32 v46, v47, s[2:3] scope:SCOPE_SYS
    dd 0xbfc50000    ; 05930: s_wait_xcnt 0x0
    dd 0xbe823004    ; 05934: s_and_not1_saveexec_b32 s2, s4
    dd 0xca100129, 0x2a2a0125    ; 05938: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 05940: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0x8c7e027e    ; 05948: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e783aff, 0x00ffffff    ; 0594c: v_mov_b64_e32 v[60:61], 0xffffff
    dd 0x7e743a38    ; 05954: v_mov_b64_e32 v[58:59], s[56:57]
    dd 0x7e703aff, 0x00ffffff    ; 05958: v_mov_b64_e32 v[56:57], 0xffffff
    dd 0x7e6c3a34    ; 05960: v_mov_b64_e32 v[54:55], s[52:53]
    dd 0x7e683aff, 0x00ffffff    ; 05964: v_mov_b64_e32 v[52:53], 0xffffff
    dd 0x7e643a36    ; 0596c: v_mov_b64_e32 v[50:51], s[54:55]
    dd 0x7e603aff, 0x00ffffff    ; 05970: v_mov_b64_e32 v[48:49], 0xffffff
    dd 0xbf88ff83    ; 05978: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e5c3a14    ; 0597c: v_mov_b64_e32 v[46:47], s[20:21]
    dd 0x8c7e4f7e    ; 05980: s_or_b32 exec_lo, exec_lo, s79
    dd 0xbe8400ff, 0x80008000    ; 05984: s_mov_b32 s4, 0x80008000
    dd 0xbe82007e    ; 0598c: s_mov_b32 s2, exec_lo
    dd 0xbe850004    ; 05990: s_mov_b32 s5, s4
    dd 0xbe860004    ; 05994: s_mov_b32 s6, s4
    dd 0xbe870004    ; 05998: s_mov_b32 s7, s4
    dd 0xbe830002    ; 0599c: s_mov_b32 s3, s2
    dd 0x7e803a06    ; 059a0: v_mov_b64_e32 v[64:65], s[6:7]
    dd 0x7e7c3a04    ; 059a4: v_mov_b64_e32 v[62:63], s[4:5]
    dd 0x7e10053a    ; 059a8: v_readfirstlane_b32 s8, v58
    dd 0x7e12053b    ; 059ac: v_readfirstlane_b32 s9, v59
    dd 0x7e14053c    ; 059b0: v_readfirstlane_b32 s10, v60
    dd 0x7e16053d    ; 059b4: v_readfirstlane_b32 s11, v61
    dd 0xbf870113    ; 059b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db47408    ; 059bc: v_cmpx_eq_u64_e32 s[8:9], v[58:59]
    dd 0x7db4780a    ; 059c0: v_cmpx_eq_u64_e32 s[10:11], v[60:61]
    dd 0xbf880f9f    ; 059c4: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c103e, 0x00000045    ; 059c8: buffer_store_b128 v[62:65], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 059d4: s_wait_xcnt 0x0
    dd 0xbe833603    ; 059d8: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 059dc: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 059e0: s_mov_b32 exec_lo, s2
    dd 0x7e783a06    ; 059e4: v_mov_b64_e32 v[60:61], s[6:7]
    dd 0x7e743a04    ; 059e8: v_mov_b64_e32 v[58:59], s[4:5]
    dd 0xbe82007e    ; 059ec: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 059f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 059f4: s_mov_b32 s3, s2
    dd 0x7e100536    ; 059f8: v_readfirstlane_b32 s8, v54
    dd 0x7e120537    ; 059fc: v_readfirstlane_b32 s9, v55
    dd 0x7e140538    ; 05a00: v_readfirstlane_b32 s10, v56
    dd 0x7e160539    ; 05a04: v_readfirstlane_b32 s11, v57
    dd 0xbf870113    ; 05a08: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db46c08    ; 05a0c: v_cmpx_eq_u64_e32 s[8:9], v[54:55]
    dd 0x7db4700a    ; 05a10: v_cmpx_eq_u64_e32 s[10:11], v[56:57]
    dd 0xbf880f9f    ; 05a14: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c103a, 0x00000045    ; 05a18: buffer_store_b128 v[58:61], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05a24: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05a28: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05a2c: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05a30: s_mov_b32 exec_lo, s2
    dd 0x7e703a06    ; 05a34: v_mov_b64_e32 v[56:57], s[6:7]
    dd 0x7e6c3a04    ; 05a38: v_mov_b64_e32 v[54:55], s[4:5]
    dd 0xbe82007e    ; 05a3c: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 05a40: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 05a44: s_mov_b32 s3, s2
    dd 0x7e100532    ; 05a48: v_readfirstlane_b32 s8, v50
    dd 0x7e120533    ; 05a4c: v_readfirstlane_b32 s9, v51
    dd 0x7e140534    ; 05a50: v_readfirstlane_b32 s10, v52
    dd 0x7e160535    ; 05a54: v_readfirstlane_b32 s11, v53
    dd 0xbf870113    ; 05a58: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db46408    ; 05a5c: v_cmpx_eq_u64_e32 s[8:9], v[50:51]
    dd 0x7db4680a    ; 05a60: v_cmpx_eq_u64_e32 s[10:11], v[52:53]
    dd 0xbf880f9f    ; 05a64: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c1036, 0x00000045    ; 05a68: buffer_store_b128 v[54:57], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05a74: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05a78: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05a7c: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05a80: s_mov_b32 exec_lo, s2
    dd 0x7e683a06    ; 05a84: v_mov_b64_e32 v[52:53], s[6:7]
    dd 0x7e643a04    ; 05a88: v_mov_b64_e32 v[50:51], s[4:5]
    dd 0xbe82007e    ; 05a8c: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 05a90: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 05a94: s_mov_b32 s3, s2
    dd 0x7e08052e    ; 05a98: v_readfirstlane_b32 s4, v46
    dd 0x7e0a052f    ; 05a9c: v_readfirstlane_b32 s5, v47
    dd 0x7e0c0530    ; 05aa0: v_readfirstlane_b32 s6, v48
    dd 0x7e0e0531    ; 05aa4: v_readfirstlane_b32 s7, v49
    dd 0xbf870113    ; 05aa8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db45c04    ; 05aac: v_cmpx_eq_u64_e32 s[4:5], v[46:47]
    dd 0x7db46006    ; 05ab0: v_cmpx_eq_u64_e32 s[6:7], v[48:49]
    dd 0xbf880f9f    ; 05ab4: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c0832, 0x00000045    ; 05ab8: buffer_store_b128 v[50:53], v69, s[4:7], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05ac4: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05ac8: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05acc: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05ad0: s_mov_b32 exec_lo, s2
    dd 0xbe8200ff, 0xffff0000    ; 05ad4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05adc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00260002, 0x2f40262e    ; 05ae0: v_dual_lshlrev_b32 v46, 16, v38 :: v_dual_bitop2_b32 v47, s2, v38 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05aec: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00270002, 0x27402726    ; 05af4: v_dual_lshlrev_b32 v38, 16, v39 :: v_dual_bitop2_b32 v39, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b00: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05b08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00280002, 0x31402830    ; 05b0c: v_dual_lshlrev_b32 v48, 16, v40 :: v_dual_bitop2_b32 v49, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b18: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x29402228    ; 05b20: v_dual_lshlrev_b32 v40, 16, v34 :: v_dual_bitop2_b32 v41, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b2c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 05b34: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05b38: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b44: s_mov_b32 s2, 0xffff0000
    dd 0xbf88ff83    ; 05b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452090, 0x00240002, 0x33402432    ; 05b50: v_dual_lshlrev_b32 v50, 16, v36 :: v_dual_bitop2_b32 v51, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b5c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001e0002, 0x25401e24    ; 05b64: v_dual_lshlrev_b32 v36, 16, v30 :: v_dual_bitop2_b32 v37, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b70: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05b78: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0002, 0x1f401f1e    ; 05b7c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b88: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00200002, 0x35402034    ; 05b90: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05b9c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05ba4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001a0002, 0x21401a20    ; 05ba8: v_dual_lshlrev_b32 v32, 16, v26 :: v_dual_bitop2_b32 v33, s2, v26 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05bb4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001b0002, 0x1b401b1a    ; 05bbc: v_dual_lshlrev_b32 v26, 16, v27 :: v_dual_bitop2_b32 v27, s2, v27 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05bc8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 05bd0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x001c0002, 0x37401c36    ; 05bd4: v_dual_lshlrev_b32 v54, 16, v28 :: v_dual_bitop2_b32 v55, s2, v28 bitop3:0x40
    dd 0xcc3d1038, 0x1a01e52a    ; 05be0: v_fma_mix_f32_bf16 v56, v42, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1a01e52a    ; 05be8: v_fma_mix_f32_bf16 v42, v42, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x0a01012e    ; 05bf0: v_pk_add_f32 v[28:29], v[46:47], 0 op_sel_hi:[1,0]
    dd 0xcc294026, 0x0a010126    ; 05bf8: v_pk_add_f32 v[38:39], v[38:39], 0 op_sel_hi:[1,0]
    dd 0xcc29402e, 0x0a010130    ; 05c00: v_pk_add_f32 v[46:47], v[48:49], 0 op_sel_hi:[1,0]
    dd 0xcc3d1030, 0x1ce1e52b    ; 05c08: v_fma_mix_f32_bf16 v48, v43, 1.0, v56 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e52b    ; 05c10: v_fma_mix_f32_bf16 v42, v43, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x1a02511c    ; 05c18: v_pk_add_f32 v[28:29], v[28:29], v[40:41]
    dd 0xcc294022, 0x1a024526    ; 05c20: v_pk_add_f32 v[34:35], v[38:39], v[34:35]
    dd 0xcc294026, 0x1a02652e    ; 05c28: v_pk_add_f32 v[38:39], v[46:47], v[50:51]
    dd 0xcc3d1028, 0x1cc1e52c    ; 05c30: v_fma_mix_f32_bf16 v40, v44, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1829, 0x1ca9e52c    ; 05c38: v_fma_mix_f32_bf16 v41, v44, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x1a02491c    ; 05c40: v_pk_add_f32 v[28:29], v[28:29], v[36:37]
    dd 0xcc29401e, 0x1a023d22    ; 05c48: v_pk_add_f32 v[30:31], v[34:35], v[30:31]
    dd 0xcc294024, 0x1a026926    ; 05c50: v_pk_add_f32 v[36:37], v[38:39], v[52:53]
    dd 0xcc3d1022, 0x1ca1e52d    ; 05c58: v_fma_mix_f32_bf16 v34, v45, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1823, 0x1ca5e52d    ; 05c60: v_fma_mix_f32_bf16 v35, v45, 1.0, v41 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc294028, 0x1a02411c    ; 05c68: v_pk_add_f32 v[40:41], v[28:29], v[32:33]
    dd 0xcc294026, 0x1a02351e    ; 05c70: v_pk_add_f32 v[38:39], v[30:31], v[26:27]
    dd 0xcc294024, 0x1a026d24    ; 05c78: v_pk_add_f32 v[36:37], v[36:37], v[54:55]
    dd 0xbea20054    ; 05c80: s_mov_b32 s34, s84
    dd 0xbfa0003f    ; 05c84: s_branch 63
    dd 0x8b020249    ; 05c88: s_and_b32 s2, s73, s2
    dd 0xbf870009    ; 05c8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 05c90: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10030    ; 05c94: s_cbranch_scc0 48
    dd 0xbe820100    ; 05c98: s_mov_b64 s[2:3], s[0:1]
    dd 0xaa844a08    ; 05c9c: s_mul_u64 s[4:5], s[8:9], s[74:75]
    dd 0x7e560280    ; 05ca0: v_mov_b32_e32 v43, 0
    dd 0x84848204    ; 05ca4: s_lshl_b64 s[4:5], s[4:5], 2
    dd 0xbfc00003    ; 05ca8: s_wait_loadcnt 0x3
    dd 0xbf870001    ; 05cac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca10012b, 0x2828012b    ; 05cb0: v_dual_mov_b32 v40, v43 :: v_dual_mov_b32 v41, v43
    dd 0xca10012b, 0x2626012b    ; 05cb8: v_dual_mov_b32 v38, v43 :: v_dual_mov_b32 v39, v43
    dd 0xbfc00002    ; 05cc0: s_wait_loadcnt 0x2
    dd 0xca10012b, 0x2424012b    ; 05cc4: v_dual_mov_b32 v36, v43 :: v_dual_mov_b32 v37, v43
    dd 0xca10012b, 0x2222012b    ; 05ccc: v_dual_mov_b32 v34, v43 :: v_dual_mov_b32 v35, v43
    dd 0xbea2003a    ; 05cd4: s_mov_b32 s34, s58
    dd 0xf4102181, 0xf8000000    ; 05cd8: s_load_b64 s[6:7], s[2:3], 0x0 nv
    dd 0x810ac10a    ; 05ce0: s_add_co_i32 s10, s10, -1
    dd 0xbfc50000    ; 05ce4: s_wait_xcnt 0x0
    dd 0xa9828802    ; 05ce8: s_add_nc_u64 s[2:3], s[2:3], 8
    dd 0xbf07800a    ; 05cec: s_cmp_lg_u32 s10, 0
    dd 0xbfc70000    ; 05cf0: s_wait_kmcnt 0x0
    dd 0xa9860406    ; 05cf4: s_add_nc_u64 s[6:7], s[6:7], s[4:5]
    dd 0xbf88ff83    ; 05cf8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd652002c, 0x0019052a    ; 05cfc: v_lshl_add_u64 v[44:45], v[42:43], 2, s[6:7]
    dd 0xbfc00000    ; 05d04: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 05d08: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 05d0c: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000002c    ; 05d10: global_load_b128 v[26:29], v[44:45], off
    dd 0xee05c07c, 0x0000001e, 0x0000102c    ; 05d1c: global_load_b128 v[30:33], v[44:45], off offset:16
    dd 0xbfc00001    ; 05d28: s_wait_loadcnt 0x1
    dd 0xcc294026, 0x1a023926    ; 05d2c: v_pk_add_f32 v[38:39], v[38:39], v[28:29]
    dd 0xbfc00000    ; 05d34: s_wait_loadcnt 0x0
    dd 0xcc294022, 0x1a024122    ; 05d38: v_pk_add_f32 v[34:35], v[34:35], v[32:33]
    dd 0xcc294024, 0x1a023d24    ; 05d40: v_pk_add_f32 v[36:37], v[36:37], v[30:31]
    dd 0xcc294028, 0x1a023528    ; 05d48: v_pk_add_f32 v[40:41], v[40:41], v[26:27]
    dd 0xbfa2ffe1    ; 05d50: s_cbranch_scc1 65505
    dd 0xbfa0000b    ; 05d54: s_branch 11
    dd 0xbfc00003    ; 05d58: s_wait_loadcnt 0x3
    dd 0xca100080, 0x28280080    ; 05d5c: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x26260080    ; 05d64: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xbfc00002    ; 05d6c: s_wait_loadcnt 0x2
    dd 0xca100080, 0x24240080    ; 05d70: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xca100080, 0x22220080    ; 05d78: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xbea2003a    ; 05d80: s_mov_b32 s34, s58
    dd 0xbfc00000    ; 05d84: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 05d88: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610001c, 0x02052128    ; 05d8c: v_bfe_u32 v28, v40, 16, 1
    dd 0x30362c90    ; 05d94: v_lshlrev_b32_e32 v27, 16, v22
    dd 0x30342490    ; 05d98: v_lshlrev_b32_e32 v26, 16, v18
    dd 0x303e1c90    ; 05d9c: v_lshlrev_b32_e32 v31, 16, v14
    dd 0x303c1490    ; 05da0: v_lshlrev_b32_e32 v30, 16, v10
    dd 0xd655001c, 0x03fe3928, 0x00007fff    ; 05da4: v_add3_u32 v28, v40, v28, 0x7fff
    dd 0x8b027e49    ; 05db0: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 05db4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 05dbc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf21211e, 0x00000002, 0x2e401c28    ; 05dc0: v_dual_mov_b32 v40, v30 :: v_dual_bitop2_b32 v46, s2, v28 bitop3:0x40
    dd 0xbfa10015    ; 05dcc: s_cbranch_scc0 21
    dd 0xc8c63c2c, 0x1c1c3e30    ; 05dd0: v_dual_mul_f32 v28, s44, v30 :: v_dual_mul_f32 v29, s48, v31
    dd 0xc8c63418, 0x2020361c    ; 05dd8: v_dual_mul_f32 v32, s24, v26 :: v_dual_mul_f32 v33, s28, v27
    dd 0xbf870092    ; 05de0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x002e011c, 0x1c001d28    ; 05de4: v_dual_mul_f32 v40, s40, v46 :: v_dual_add_f32 v28, v28, v29
    dd 0x06383920    ; 05df0: v_add_f32_e32 v28, v32, v28
    dd 0xbf870091    ; 05df4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06383921    ; 05df8: v_add_f32_e32 v28, v33, v28
    dd 0x0638511c    ; 05dfc: v_add_f32_e32 v28, v28, v40
    dd 0xbf870091    ; 05e00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610001d, 0x0205211c    ; 05e04: v_bfe_u32 v29, v28, 16, 1
    dd 0xd655001c, 0x03fe3b1c, 0x00007fff    ; 05e0c: v_add3_u32 v28, v28, v29, 0x7fff
    dd 0xbf870001    ; 05e18: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365038ff, 0xffff0000    ; 05e1c: v_and_b32_e32 v40, 0xffff0000, v28
    dd 0xd610002a, 0x02052129    ; 05e24: v_bfe_u32 v42, v41, 16, 1
    dd 0x363a2cff, 0xffff0000    ; 05e2c: v_and_b32_e32 v29, 0xffff0000, v22
    dd 0x363824ff, 0xffff0000    ; 05e34: v_and_b32_e32 v28, 0xffff0000, v18
    dd 0x36421cff, 0xffff0000    ; 05e3c: v_and_b32_e32 v33, 0xffff0000, v14
    dd 0x364014ff, 0xffff0000    ; 05e44: v_and_b32_e32 v32, 0xffff0000, v10
    dd 0xd655000a, 0x03fe5529, 0x00007fff    ; 05e4c: v_add3_u32 v10, v41, v42, 0x7fff
    dd 0x8b027e49    ; 05e58: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 05e5c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 05e64: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x0a400a29    ; 05e68: v_dual_mov_b32 v41, v32 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbfa20044    ; 05e74: s_cbranch_scc1 68
    dd 0x8b027e49    ; 05e78: s_and_b32 s2, s73, exec_lo
    dd 0x7e54031f    ; 05e7c: v_mov_b32_e32 v42, v31
    dd 0xbfa20059    ; 05e80: s_cbranch_scc1 89
    dd 0x8b027e49    ; 05e84: s_and_b32 s2, s73, exec_lo
    dd 0x7e560321    ; 05e88: v_mov_b32_e32 v43, v33
    dd 0xbfa2006f    ; 05e8c: s_cbranch_scc1 111
    dd 0x8b027e49    ; 05e90: s_and_b32 s2, s73, exec_lo
    dd 0x7e58031a    ; 05e94: v_mov_b32_e32 v44, v26
    dd 0xbfa20084    ; 05e98: s_cbranch_scc1 132
    dd 0x8b027e49    ; 05e9c: s_and_b32 s2, s73, exec_lo
    dd 0x7e5a031c    ; 05ea0: v_mov_b32_e32 v45, v28
    dd 0xbfa2009a    ; 05ea4: s_cbranch_scc1 154
    dd 0x8b027e49    ; 05ea8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200af    ; 05eac: s_cbranch_scc1 175
    dd 0x8b027e49    ; 05eb0: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c9    ; 05eb4: s_cbranch_scc1 201
    dd 0x8b027e51    ; 05eb8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100e3    ; 05ebc: s_cbranch_scc0 227
    dd 0xcf0c3024, 0x00280025, 0x0a002a06    ; 05ec0: v_dual_mul_f32 v6, s36, v40 :: v_dual_mul_f32 v10, s37, v42
    dd 0xcf0c3026, 0x002c0027, 0x12001b0e    ; 05ecc: v_dual_mul_f32 v14, s38, v44 :: v_dual_mul_f32 v18, s39, v27
    dd 0xcf0c3024, 0x00290025, 0x1a002b16    ; 05ed8: v_dual_mul_f32 v22, s36, v41 :: v_dual_mul_f32 v26, s37, v43
    dd 0x10385a26    ; 05ee4: v_mul_f32_e32 v28, s38, v45
    dd 0xbf870194    ; 05ee8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf0c4027, 0x001d0106, 0x06000a1e    ; 05eec: v_dual_mul_f32 v30, s39, v29 :: v_dual_add_f32 v6, v6, v10
    dd 0x06143516    ; 05ef8: v_add_f32_e32 v10, v22, v26
    dd 0xbf870112    ; 05efc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060c1d06    ; 05f00: v_add_f32_e32 v6, v6, v14
    dd 0x0614390a    ; 05f04: v_add_f32_e32 v10, v10, v28
    dd 0xbf870112    ; 05f08: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060c2506    ; 05f0c: v_add_f32_e32 v6, v6, v18
    dd 0x06143d0a    ; 05f10: v_add_f32_e32 v10, v10, v30
    dd 0xbf870112    ; 05f14: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x321c0c90    ; 05f18: v_lshrrev_b32_e32 v14, 16, v6
    dd 0x32241490    ; 05f1c: v_lshrrev_b32_e32 v18, 16, v10
    dd 0xbf870112    ; 05f20: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361c1c81    ; 05f24: v_and_b32_e32 v14, 1, v14
    dd 0x36242481    ; 05f28: v_and_b32_e32 v18, 1, v18
    dd 0xbf870112    ; 05f2c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550006, 0x03fe1d06, 0x00007fff    ; 05f30: v_add3_u32 v6, v6, v14, 0x7fff
    dd 0xd655000a, 0x03fe250a, 0x00007fff    ; 05f3c: v_add3_u32 v10, v10, v18, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 05f48: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 05f50: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060002, 0x1e40060e    ; 05f54: v_dual_lshrrev_b32 v14, 16, v6 :: v_dual_bitop2_b32 v30, s2, v6 bitop3:0x40
    dd 0xbf870092    ; 05f60: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e14ff, 0xffff0000    ; 05f64: v_and_b32_e32 v31, 0xffff0000, v10
    dd 0xcc284020, 0x1a023d1e    ; 05f6c: v_pk_mul_f32 v[32:33], v[30:31], v[30:31]
    dd 0xbf870001    ; 05f74: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x0021011f, 0x06540e0a    ; 05f78: v_dual_add_f32 v10, v32, v33 :: v_dual_bitop2_b32 v6, v31, v14 bitop3:0x54
    dd 0xbfa000b2    ; 05f84: s_branch 178
    dd 0xcf0c302c, 0x00200030, 0x1200210e    ; 05f88: v_dual_mul_f32 v14, s44, v32 :: v_dual_mul_f32 v18, s48, v33
    dd 0xc8c63818, 0x16283a1c    ; 05f94: v_dual_mul_f32 v22, s24, v28 :: v_dual_mul_f32 v41, s28, v29
    dd 0xbf870193    ; 05f9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10541428    ; 05fa0: v_mul_f32_e32 v42, s40, v10
    dd 0x061c250e    ; 05fa4: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 05fa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d16    ; 05fac: v_add_f32_e32 v14, v22, v14
    dd 0x061c1d29    ; 05fb0: v_add_f32_e32 v14, v41, v14
    dd 0xbf870091    ; 05fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c550e    ; 05fb8: v_add_f32_e32 v14, v14, v42
    dd 0xd6100012, 0x0205210e    ; 05fbc: v_bfe_u32 v18, v14, 16, 1
    dd 0xbf870091    ; 05fc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 05fc8: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0x36521cff, 0xffff0000    ; 05fd4: v_and_b32_e32 v41, 0xffff0000, v14
    dd 0x8b027e49    ; 05fdc: s_and_b32 s2, s73, exec_lo
    dd 0x7e54031f    ; 05fe0: v_mov_b32_e32 v42, v31
    dd 0xbfa1ffa7    ; 05fe4: s_cbranch_scc0 65447
    dd 0xcf0c302d, 0x001e0031, 0x12001f0e    ; 05fe8: v_dual_mul_f32 v14, s45, v30 :: v_dual_mul_f32 v18, s49, v31
    dd 0xcf0c3019, 0x001a001d, 0x2a001b16    ; 05ff4: v_dual_mul_f32 v22, s25, v26 :: v_dual_mul_f32 v42, s29, v27
    dd 0x10565c29    ; 06000: v_mul_f32_e32 v43, s41, v46
    dd 0xbf870093    ; 06004: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 06008: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 0600c: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06010: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2a    ; 06014: v_add_f32_e32 v14, v42, v14
    dd 0x061c570e    ; 06018: v_add_f32_e32 v14, v14, v43
    dd 0xbf870091    ; 0601c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 06020: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 06028: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 06034: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36541cff, 0xffff0000    ; 06038: v_and_b32_e32 v42, 0xffff0000, v14
    dd 0x8b027e49    ; 06040: s_and_b32 s2, s73, exec_lo
    dd 0x7e560321    ; 06044: v_mov_b32_e32 v43, v33
    dd 0xbfa1ff91    ; 06048: s_cbranch_scc0 65425
    dd 0xcf0c302d, 0x00200031, 0x1200210e    ; 0604c: v_dual_mul_f32 v14, s45, v32 :: v_dual_mul_f32 v18, s49, v33
    dd 0xc8c63819, 0x162a3a1d    ; 06058: v_dual_mul_f32 v22, s25, v28 :: v_dual_mul_f32 v43, s29, v29
    dd 0x10581429    ; 06060: v_mul_f32_e32 v44, s41, v10
    dd 0xbf870093    ; 06064: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 06068: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 0606c: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06070: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2b    ; 06074: v_add_f32_e32 v14, v43, v14
    dd 0x061c590e    ; 06078: v_add_f32_e32 v14, v14, v44
    dd 0xbf870091    ; 0607c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 06080: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 06088: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 06094: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36561cff, 0xffff0000    ; 06098: v_and_b32_e32 v43, 0xffff0000, v14
    dd 0x8b027e49    ; 060a0: s_and_b32 s2, s73, exec_lo
    dd 0x7e58031a    ; 060a4: v_mov_b32_e32 v44, v26
    dd 0xbfa1ff7c    ; 060a8: s_cbranch_scc0 65404
    dd 0xcf0c302e, 0x001e0032, 0x12001f0e    ; 060ac: v_dual_mul_f32 v14, s46, v30 :: v_dual_mul_f32 v18, s50, v31
    dd 0xcf0c301a, 0x001a001e, 0x2c001b16    ; 060b8: v_dual_mul_f32 v22, s26, v26 :: v_dual_mul_f32 v44, s30, v27
    dd 0x105a5c2a    ; 060c4: v_mul_f32_e32 v45, s42, v46
    dd 0xbf870093    ; 060c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 060cc: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 060d0: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 060d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2c    ; 060d8: v_add_f32_e32 v14, v44, v14
    dd 0x061c5b0e    ; 060dc: v_add_f32_e32 v14, v14, v45
    dd 0xbf870091    ; 060e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 060e4: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 060ec: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 060f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36581cff, 0xffff0000    ; 060fc: v_and_b32_e32 v44, 0xffff0000, v14
    dd 0x8b027e49    ; 06104: s_and_b32 s2, s73, exec_lo
    dd 0x7e5a031c    ; 06108: v_mov_b32_e32 v45, v28
    dd 0xbfa1ff66    ; 0610c: s_cbranch_scc0 65382
    dd 0xcf0c302e, 0x00200032, 0x1200210e    ; 06110: v_dual_mul_f32 v14, s46, v32 :: v_dual_mul_f32 v18, s50, v33
    dd 0xc8c6381a, 0x162c3a1e    ; 0611c: v_dual_mul_f32 v22, s26, v28 :: v_dual_mul_f32 v45, s30, v29
    dd 0x105e142a    ; 06124: v_mul_f32_e32 v47, s42, v10
    dd 0xbf870093    ; 06128: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 0612c: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 06130: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2d    ; 06138: v_add_f32_e32 v14, v45, v14
    dd 0x061c5f0e    ; 0613c: v_add_f32_e32 v14, v14, v47
    dd 0xbf870091    ; 06140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 06144: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 0614c: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 06158: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365a1cff, 0xffff0000    ; 0615c: v_and_b32_e32 v45, 0xffff0000, v14
    dd 0x8b027e49    ; 06164: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff51    ; 06168: s_cbranch_scc0 65361
    dd 0xcf0c802b, 0x002e001b, 0x2e00000e    ; 0616c: v_dual_mul_f32 v14, s43, v46 :: v_dual_mov_b32 v46, s27
    dd 0xca10001f, 0x2f30002f    ; 06178: v_dual_mov_b32 v47, s31 :: v_dual_mov_b32 v48, s47
    dd 0x7e620233    ; 06180: v_mov_b32_e32 v49, s51
    dd 0xbf870112    ; 06184: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28401a, 0x1a02352e    ; 06188: v_pk_mul_f32 v[26:27], v[46:47], v[26:27]
    dd 0xcc28401e, 0x1a023d30    ; 06190: v_pk_mul_f32 v[30:31], v[48:49], v[30:31]
    dd 0xbf870091    ; 06198: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06243f1e    ; 0619c: v_add_f32_e32 v18, v30, v31
    dd 0x0624251a    ; 061a0: v_add_f32_e32 v18, v26, v18
    dd 0xbf870091    ; 061a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0624251b    ; 061a8: v_add_f32_e32 v18, v27, v18
    dd 0x061c1d12    ; 061ac: v_add_f32_e32 v14, v18, v14
    dd 0xbf870091    ; 061b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 061b4: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 061bc: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 061c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36361cff, 0xffff0000    ; 061cc: v_and_b32_e32 v27, 0xffff0000, v14
    dd 0x8b027e49    ; 061d4: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff37    ; 061d8: s_cbranch_scc0 65335
    dd 0xcf0c802b, 0x000a001b, 0x1e00000a    ; 061dc: v_dual_mul_f32 v10, s43, v10 :: v_dual_mov_b32 v30, s27
    dd 0xca10001f, 0x1f2e002f    ; 061e8: v_dual_mov_b32 v31, s31 :: v_dual_mov_b32 v46, s47
    dd 0x7e5e0233    ; 061f0: v_mov_b32_e32 v47, s51
    dd 0xbf870112    ; 061f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28401c, 0x1a02391e    ; 061f8: v_pk_mul_f32 v[28:29], v[30:31], v[28:29]
    dd 0xcc28401e, 0x1a02412e    ; 06200: v_pk_mul_f32 v[30:31], v[46:47], v[32:33]
    dd 0xbf870091    ; 06208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c3f1e    ; 0620c: v_add_f32_e32 v14, v30, v31
    dd 0x061c1d1c    ; 06210: v_add_f32_e32 v14, v28, v14
    dd 0xbf870091    ; 06214: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d1d    ; 06218: v_add_f32_e32 v14, v29, v14
    dd 0x0614150e    ; 0621c: v_add_f32_e32 v10, v14, v10
    dd 0xbf870091    ; 06220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210a    ; 06224: v_bfe_u32 v14, v10, 16, 1
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 0622c: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0xbf870001    ; 06238: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363a14ff, 0xffff0000    ; 0623c: v_and_b32_e32 v29, 0xffff0000, v10
    dd 0x8b027e51    ; 06244: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff1d    ; 06248: s_cbranch_scc1 65309
    dd 0x7e140280    ; 0624c: v_mov_b32_e32 v10, 0
    dd 0xcf0c3128, 0x00280129, 0x1200290e    ; 06250: v_dual_mul_f32 v14, v40, v40 :: v_dual_mul_f32 v18, v41, v41
    dd 0xcf0c312a, 0x002a012b, 0x1e002b16    ; 0625c: v_dual_mul_f32 v22, v42, v42 :: v_dual_mul_f32 v30, v43, v43
    dd 0xc8c6592c, 0x1f205b2d    ; 06268: v_dual_mul_f32 v31, v44, v44 :: v_dual_mul_f32 v32, v45, v45
    dd 0xc8c6371b, 0x212e3b1d    ; 06270: v_dual_mul_f32 v33, v27, v27 :: v_dual_mul_f32 v46, v29, v29
    dd 0xbf870004    ; 06278: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf544081, 0x0044010e, 0x0e00121c    ; 0627c: v_dual_lshrrev_b32 v28, 1, v68 :: v_dual_add_f32 v14, v14, v18
    dd 0x8b028652    ; 06288: s_and_b32 s2, s82, 6
    dd 0x84038252    ; 0628c: s_lshl_b32 s3, s82, 2
    dd 0x84028202    ; 06290: s_lshl_b32 s2, s2, 2
    dd 0x8c038403    ; 06294: s_or_b32 s3, s3, 4
    dd 0xd60b001a, 0x0009491c    ; 06298: v_mad_u32_u24 v26, v28, 36, s2
    dd 0xd60b001c, 0x000d491c    ; 062a0: v_mad_u32_u24 v28, v28, 36, s3
    dd 0x061c2d0e    ; 062a8: v_add_f32_e32 v14, v14, v22
    dd 0xbf881f9f    ; 062ac: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a1c    ; 062b0: ds_store_b32 v28, v10
    dd 0xbf88ff83    ; 062b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06143d0e    ; 062bc: v_add_f32_e32 v10, v14, v30
    dd 0xbf870091    ; 062c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06143f0a    ; 062c4: v_add_f32_e32 v10, v10, v31
    dd 0x0614410a    ; 062c8: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 062cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614430a    ; 062d0: v_add_f32_e32 v10, v10, v33
    dd 0x06145d0a    ; 062d4: v_add_f32_e32 v10, v10, v46
    dd 0xbf880f9f    ; 062d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000a1a    ; 062dc: ds_store_b32 v26, v10
    dd 0xbf88ff83    ; 062e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610000a, 0x02052126    ; 062e8: v_bfe_u32 v10, v38, 16, 1
    dd 0x303e2e90    ; 062f0: v_lshlrev_b32_e32 v31, 16, v23
    dd 0x303c2690    ; 062f4: v_lshlrev_b32_e32 v30, 16, v19
    dd 0x30421e90    ; 062f8: v_lshlrev_b32_e32 v33, 16, v15
    dd 0x30401690    ; 062fc: v_lshlrev_b32_e32 v32, 16, v11
    dd 0xd655000a, 0x03fe1526, 0x00007fff    ; 06300: v_add3_u32 v10, v38, v10, 0x7fff
    dd 0x8b027e49    ; 0630c: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 06310: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06318: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x0a400a26    ; 0631c: v_dual_mov_b32 v38, v32 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbfa10016    ; 06328: s_cbranch_scc0 22
    dd 0xcf0c302c, 0x00200030, 0x1200210e    ; 0632c: v_dual_mul_f32 v14, s44, v32 :: v_dual_mul_f32 v18, s48, v33
    dd 0xcf0c3018, 0x001e001c, 0x26001f16    ; 06338: v_dual_mul_f32 v22, s24, v30 :: v_dual_mul_f32 v38, s28, v31
    dd 0xbf870193    ; 06344: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x105c1428    ; 06348: v_mul_f32_e32 v46, s40, v10
    dd 0x061c250e    ; 0634c: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 06350: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d16    ; 06354: v_add_f32_e32 v14, v22, v14
    dd 0x061c1d26    ; 06358: v_add_f32_e32 v14, v38, v14
    dd 0xbf870091    ; 0635c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c5d0e    ; 06360: v_add_f32_e32 v14, v14, v46
    dd 0xd6100012, 0x0205210e    ; 06364: v_bfe_u32 v18, v14, 16, 1
    dd 0xbf870091    ; 0636c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 06370: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0x364c1cff, 0xffff0000    ; 0637c: v_and_b32_e32 v38, 0xffff0000, v14
    dd 0xd6100012, 0x02052127    ; 06384: v_bfe_u32 v18, v39, 16, 1
    dd 0x362e2eff, 0xffff0000    ; 0638c: v_and_b32_e32 v23, 0xffff0000, v23
    dd 0x362c26ff, 0xffff0000    ; 06394: v_and_b32_e32 v22, 0xffff0000, v19
    dd 0x361e1eff, 0xffff0000    ; 0639c: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x361c16ff, 0xffff0000    ; 063a4: v_and_b32_e32 v14, 0xffff0000, v11
    dd 0xd655000b, 0x03fe2527, 0x00007fff    ; 063ac: v_add3_u32 v11, v39, v18, 0x7fff
    dd 0x8b027e49    ; 063b8: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 063bc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 063c4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf21210e, 0x00000002, 0x0b400b27    ; 063c8: v_dual_mov_b32 v39, v14 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0xbfa20040    ; 063d4: s_cbranch_scc1 64
    dd 0x8b027e49    ; 063d8: s_and_b32 s2, s73, exec_lo
    dd 0x7e5c0321    ; 063dc: v_mov_b32_e32 v46, v33
    dd 0xbfa20054    ; 063e0: s_cbranch_scc1 84
    dd 0x8b027e49    ; 063e4: s_and_b32 s2, s73, exec_lo
    dd 0x7e5e030f    ; 063e8: v_mov_b32_e32 v47, v15
    dd 0xbfa20069    ; 063ec: s_cbranch_scc1 105
    dd 0x8b027e49    ; 063f0: s_and_b32 s2, s73, exec_lo
    dd 0x7e60031e    ; 063f4: v_mov_b32_e32 v48, v30
    dd 0xbfa2007d    ; 063f8: s_cbranch_scc1 125
    dd 0x8b027e49    ; 063fc: s_and_b32 s2, s73, exec_lo
    dd 0x7e620316    ; 06400: v_mov_b32_e32 v49, v22
    dd 0xbfa20092    ; 06404: s_cbranch_scc1 146
    dd 0x8b027e49    ; 06408: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200a6    ; 0640c: s_cbranch_scc1 166
    dd 0x8b027e49    ; 06410: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c0    ; 06414: s_cbranch_scc1 192
    dd 0x8b027e51    ; 06418: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100da    ; 0641c: s_cbranch_scc0 218
    dd 0x100e4c24    ; 06420: v_mul_f32_e32 v7, s36, v38
    dd 0xc8c65c25, 0x0a0a6026    ; 06424: v_dual_mul_f32 v10, s37, v46 :: v_dual_mul_f32 v11, s38, v48
    dd 0x101c3e27    ; 0642c: v_mul_f32_e32 v14, s39, v31
    dd 0x101e4e24    ; 06430: v_mul_f32_e32 v15, s36, v39
    dd 0xc8c65e25, 0x12126226    ; 06434: v_dual_mul_f32 v18, s37, v47 :: v_dual_mul_f32 v19, s38, v49
    dd 0xbf870114    ; 0643c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c82e27, 0x16061507    ; 06440: v_dual_mul_f32 v22, s39, v23 :: v_dual_add_f32 v7, v7, v10
    dd 0x0614250f    ; 06448: v_add_f32_e32 v10, v15, v18
    dd 0xbf870092    ; 0644c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e1707    ; 06450: v_add_f32_e32 v7, v7, v11
    dd 0xc908270a, 0x0a061d07    ; 06454: v_dual_add_f32 v10, v10, v19 :: v_dual_add_f32 v7, v7, v14
    dd 0xbf870091    ; 0645c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc92a2d0a, 0x0a0a0e90    ; 06460: v_dual_add_f32 v10, v10, v22 :: v_dual_lshrrev_b32 v11, 16, v7
    dd 0xcf552090, 0x000a0081, 0x0b400b0e    ; 06468: v_dual_lshrrev_b32 v14, 16, v10 :: v_dual_bitop2_b32 v11, 1, v11 bitop3:0x40
    dd 0xbf870111    ; 06474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361c1c81    ; 06478: v_and_b32_e32 v14, 1, v14
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 0647c: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbf870002    ; 06488: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000b, 0x03fe1d0a, 0x00007fff    ; 0648c: v_add3_u32 v11, v10, v14, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 06498: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 064a0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070002, 0x0a400712    ; 064a4: v_dual_lshrrev_b32 v18, 16, v7 :: v_dual_bitop2_b32 v10, s2, v7 bitop3:0x40
    dd 0xbf870092    ; 064b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361616ff, 0xffff0000    ; 064b4: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xcc28400e, 0x1a02150a    ; 064bc: v_pk_mul_f32 v[14:15], v[10:11], v[10:11]
    dd 0xbf870001    ; 064c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf11210e, 0x000f010b, 0x0754120a    ; 064c8: v_dual_add_f32 v10, v14, v15 :: v_dual_bitop2_b32 v7, v11, v18 bitop3:0x54
    dd 0xbfa000ad    ; 064d4: s_branch 173
    dd 0xc8c61c2c, 0x12121e30    ; 064d8: v_dual_mul_f32 v18, s44, v14 :: v_dual_mul_f32 v19, s48, v15
    dd 0xc8c62c18, 0x272e2e1c    ; 064e0: v_dual_mul_f32 v39, s24, v22 :: v_dual_mul_f32 v46, s28, v23
    dd 0xbf870193    ; 064e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x105e1628    ; 064ec: v_mul_f32_e32 v47, s40, v11
    dd 0x06242712    ; 064f0: v_add_f32_e32 v18, v18, v19
    dd 0xbf870091    ; 064f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242527    ; 064f8: v_add_f32_e32 v18, v39, v18
    dd 0x0624252e    ; 064fc: v_add_f32_e32 v18, v46, v18
    dd 0xbf870091    ; 06500: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06245f12    ; 06504: v_add_f32_e32 v18, v18, v47
    dd 0xd6100013, 0x02052112    ; 06508: v_bfe_u32 v19, v18, 16, 1
    dd 0xbf870091    ; 06510: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06514: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0x364e24ff, 0xffff0000    ; 06520: v_and_b32_e32 v39, 0xffff0000, v18
    dd 0x8b027e49    ; 06528: s_and_b32 s2, s73, exec_lo
    dd 0x7e5c0321    ; 0652c: v_mov_b32_e32 v46, v33
    dd 0xbfa1ffac    ; 06530: s_cbranch_scc0 65452
    dd 0xc8c6402d, 0x12124231    ; 06534: v_dual_mul_f32 v18, s45, v32 :: v_dual_mul_f32 v19, s49, v33
    dd 0xc8c63c19, 0x2e2e3e1d    ; 0653c: v_dual_mul_f32 v46, s25, v30 :: v_dual_mul_f32 v47, s29, v31
    dd 0xbf870092    ; 06544: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x000a0112, 0x12001330    ; 06548: v_dual_mul_f32 v48, s41, v10 :: v_dual_add_f32 v18, v18, v19
    dd 0x0624252e    ; 06554: v_add_f32_e32 v18, v46, v18
    dd 0xbf870091    ; 06558: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0624252f    ; 0655c: v_add_f32_e32 v18, v47, v18
    dd 0x06246112    ; 06560: v_add_f32_e32 v18, v18, v48
    dd 0xbf870091    ; 06564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 06568: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06570: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 0657c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365c24ff, 0xffff0000    ; 06580: v_and_b32_e32 v46, 0xffff0000, v18
    dd 0x8b027e49    ; 06588: s_and_b32 s2, s73, exec_lo
    dd 0x7e5e030f    ; 0658c: v_mov_b32_e32 v47, v15
    dd 0xbfa1ff97    ; 06590: s_cbranch_scc0 65431
    dd 0xc8c61c2d, 0x12121e31    ; 06594: v_dual_mul_f32 v18, s45, v14 :: v_dual_mul_f32 v19, s49, v15
    dd 0xc8c62c19, 0x2f302e1d    ; 0659c: v_dual_mul_f32 v47, s25, v22 :: v_dual_mul_f32 v48, s29, v23
    dd 0x10621629    ; 065a4: v_mul_f32_e32 v49, s41, v11
    dd 0xbf870093    ; 065a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 065ac: v_add_f32_e32 v18, v18, v19
    dd 0x0624252f    ; 065b0: v_add_f32_e32 v18, v47, v18
    dd 0xbf870091    ; 065b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242530    ; 065b8: v_add_f32_e32 v18, v48, v18
    dd 0x06246312    ; 065bc: v_add_f32_e32 v18, v18, v49
    dd 0xbf870091    ; 065c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 065c4: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 065cc: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 065d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365e24ff, 0xffff0000    ; 065dc: v_and_b32_e32 v47, 0xffff0000, v18
    dd 0x8b027e49    ; 065e4: s_and_b32 s2, s73, exec_lo
    dd 0x7e60031e    ; 065e8: v_mov_b32_e32 v48, v30
    dd 0xbfa1ff83    ; 065ec: s_cbranch_scc0 65411
    dd 0xc8c6402e, 0x12124232    ; 065f0: v_dual_mul_f32 v18, s46, v32 :: v_dual_mul_f32 v19, s50, v33
    dd 0xc8c63c1a, 0x30303e1e    ; 065f8: v_dual_mul_f32 v48, s26, v30 :: v_dual_mul_f32 v49, s30, v31
    dd 0xbf870092    ; 06600: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x000a0112, 0x12001332    ; 06604: v_dual_mul_f32 v50, s42, v10 :: v_dual_add_f32 v18, v18, v19
    dd 0x06242530    ; 06610: v_add_f32_e32 v18, v48, v18
    dd 0xbf870091    ; 06614: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242531    ; 06618: v_add_f32_e32 v18, v49, v18
    dd 0x06246512    ; 0661c: v_add_f32_e32 v18, v18, v50
    dd 0xbf870091    ; 06620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 06624: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 0662c: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 06638: s_delay_alu instid0(VALU_DEP_1)
    dd 0x366024ff, 0xffff0000    ; 0663c: v_and_b32_e32 v48, 0xffff0000, v18
    dd 0x8b027e49    ; 06644: s_and_b32 s2, s73, exec_lo
    dd 0x7e620316    ; 06648: v_mov_b32_e32 v49, v22
    dd 0xbfa1ff6e    ; 0664c: s_cbranch_scc0 65390
    dd 0xc8c61c2e, 0x12121e32    ; 06650: v_dual_mul_f32 v18, s46, v14 :: v_dual_mul_f32 v19, s50, v15
    dd 0xc8c62c1a, 0x31322e1e    ; 06658: v_dual_mul_f32 v49, s26, v22 :: v_dual_mul_f32 v50, s30, v23
    dd 0x1066162a    ; 06660: v_mul_f32_e32 v51, s42, v11
    dd 0xbf870093    ; 06664: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 06668: v_add_f32_e32 v18, v18, v19
    dd 0x06242531    ; 0666c: v_add_f32_e32 v18, v49, v18
    dd 0xbf870091    ; 06670: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242532    ; 06674: v_add_f32_e32 v18, v50, v18
    dd 0x06246712    ; 06678: v_add_f32_e32 v18, v18, v51
    dd 0xbf870091    ; 0667c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 06680: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06688: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 06694: s_delay_alu instid0(VALU_DEP_1)
    dd 0x366224ff, 0xffff0000    ; 06698: v_and_b32_e32 v49, 0xffff0000, v18
    dd 0x8b027e49    ; 066a0: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff5a    ; 066a4: s_cbranch_scc0 65370
    dd 0xcf0c802b, 0x000a001b, 0x1200000a    ; 066a8: v_dual_mul_f32 v10, s43, v10 :: v_dual_mov_b32 v18, s27
    dd 0xca10001f, 0x1332002f    ; 066b4: v_dual_mov_b32 v19, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 066bc: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 066c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284012, 0x1a023d12    ; 066c4: v_pk_mul_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc28401e, 0x1a024132    ; 066cc: v_pk_mul_f32 v[30:31], v[50:51], v[32:33]
    dd 0xbf870091    ; 066d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x063c3f1e    ; 066d8: v_add_f32_e32 v30, v30, v31
    dd 0x06243d12    ; 066dc: v_add_f32_e32 v18, v18, v30
    dd 0xbf870091    ; 066e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242513    ; 066e4: v_add_f32_e32 v18, v19, v18
    dd 0x06141512    ; 066e8: v_add_f32_e32 v10, v18, v10
    dd 0xbf870091    ; 066ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210a    ; 066f0: v_bfe_u32 v18, v10, 16, 1
    dd 0xd655000a, 0x03fe250a, 0x00007fff    ; 066f8: v_add3_u32 v10, v10, v18, 0x7fff
    dd 0xbf870001    ; 06704: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363e14ff, 0xffff0000    ; 06708: v_and_b32_e32 v31, 0xffff0000, v10
    dd 0x8b027e49    ; 06710: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff40    ; 06714: s_cbranch_scc0 65344
    dd 0xcf0c802b, 0x000b001b, 0x0a00001e    ; 06718: v_dual_mul_f32 v30, s43, v11 :: v_dual_mov_b32 v10, s27
    dd 0xca10001f, 0x0b12002f    ; 06724: v_dual_mov_b32 v11, s31 :: v_dual_mov_b32 v18, s47
    dd 0x7e260233    ; 0672c: v_mov_b32_e32 v19, s51
    dd 0xbf870112    ; 06730: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400a, 0x1a022d0a    ; 06734: v_pk_mul_f32 v[10:11], v[10:11], v[22:23]
    dd 0xcc28400e, 0x1a021d12    ; 0673c: v_pk_mul_f32 v[14:15], v[18:19], v[14:15]
    dd 0xbf870091    ; 06744: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1f0e    ; 06748: v_add_f32_e32 v14, v14, v15
    dd 0x06141d0a    ; 0674c: v_add_f32_e32 v10, v10, v14
    dd 0xbf870091    ; 06750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614150b    ; 06754: v_add_f32_e32 v10, v11, v10
    dd 0x06143d0a    ; 06758: v_add_f32_e32 v10, v10, v30
    dd 0xbf870091    ; 0675c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 06760: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 06768: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870001    ; 06774: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362e14ff, 0xffff0000    ; 06778: v_and_b32_e32 v23, 0xffff0000, v10
    dd 0x8b027e51    ; 06780: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff26    ; 06784: s_cbranch_scc1 65318
    dd 0x7e140280    ; 06788: v_mov_b32_e32 v10, 0
    dd 0xc8c64d26, 0x0b0e4f27    ; 0678c: v_dual_mul_f32 v11, v38, v38 :: v_dual_mul_f32 v14, v39, v39
    dd 0xc8c65d2e, 0x0f125f2f    ; 06794: v_dual_mul_f32 v15, v46, v46 :: v_dual_mul_f32 v18, v47, v47
    dd 0xc8c66130, 0x13166331    ; 0679c: v_dual_mul_f32 v19, v48, v48 :: v_dual_mul_f32 v22, v49, v49
    dd 0x103c3f1f    ; 067a4: v_mul_f32_e32 v30, v31, v31
    dd 0x10402f17    ; 067a8: v_mul_f32_e32 v32, v23, v23
    dd 0x06161d0b    ; 067ac: v_add_f32_e32 v11, v11, v14
    dd 0xbf886f9f    ; 067b0: s_wait_alu depctr_va_vdst(6)
    dd 0xd8340024, 0x00000a1c    ; 067b4: ds_store_b32 v28, v10 offset:36
    dd 0xbf88ff83    ; 067bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06141f0b    ; 067c0: v_add_f32_e32 v10, v11, v15
    dd 0xbf870091    ; 067c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614250a    ; 067c8: v_add_f32_e32 v10, v10, v18
    dd 0x0614270a    ; 067cc: v_add_f32_e32 v10, v10, v19
    dd 0xbf870091    ; 067d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06142d0a    ; 067d4: v_add_f32_e32 v10, v10, v22
    dd 0x06143d0a    ; 067d8: v_add_f32_e32 v10, v10, v30
    dd 0xbf870001    ; 067dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0614410a    ; 067e0: v_add_f32_e32 v10, v10, v32
    dd 0xbf880f9f    ; 067e4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340024, 0x00000a1a    ; 067e8: ds_store_b32 v26, v10 offset:36
    dd 0xd610000e, 0x02052124    ; 067f0: v_bfe_u32 v14, v36, 16, 1
    dd 0x30163090    ; 067f8: v_lshlrev_b32_e32 v11, 16, v24
    dd 0xbf88ff83    ; 067fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30142890    ; 06800: v_lshlrev_b32_e32 v10, 16, v20
    dd 0x30262090    ; 06804: v_lshlrev_b32_e32 v19, 16, v16
    dd 0x30241890    ; 06808: v_lshlrev_b32_e32 v18, 16, v12
    dd 0xd655000e, 0x03fe1d24, 0x00007fff    ; 0680c: v_add3_u32 v14, v36, v14, 0x7fff
    dd 0x8b027e49    ; 06818: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 0681c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06824: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212112, 0x00000002, 0x32400e16    ; 06828: v_dual_mov_b32 v22, v18 :: v_dual_bitop2_b32 v50, s2, v14 bitop3:0x40
    dd 0xbfa10016    ; 06834: s_cbranch_scc0 22
    dd 0xc8c6242c, 0x0e0e2630    ; 06838: v_dual_mul_f32 v14, s44, v18 :: v_dual_mul_f32 v15, s48, v19
    dd 0xcf0c3018, 0x000a001c, 0x1e000b16    ; 06840: v_dual_mul_f32 v22, s24, v10 :: v_dual_mul_f32 v30, s28, v11
    dd 0xbf870092    ; 0684c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x0032010e, 0x0e000f20    ; 06850: v_dual_mul_f32 v32, s40, v50 :: v_dual_add_f32 v14, v14, v15
    dd 0x061c1d16    ; 0685c: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06860: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d1e    ; 06864: v_add_f32_e32 v14, v30, v14
    dd 0x061c410e    ; 06868: v_add_f32_e32 v14, v14, v32
    dd 0xbf870091    ; 0686c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000f, 0x0205210e    ; 06870: v_bfe_u32 v15, v14, 16, 1
    dd 0xd655000e, 0x03fe1f0e, 0x00007fff    ; 06878: v_add3_u32 v14, v14, v15, 0x7fff
    dd 0xbf870001    ; 06884: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362c1cff, 0xffff0000    ; 06888: v_and_b32_e32 v22, 0xffff0000, v14
    dd 0xd610001e, 0x02052125    ; 06890: v_bfe_u32 v30, v37, 16, 1
    dd 0x361e30ff, 0xffff0000    ; 06898: v_and_b32_e32 v15, 0xffff0000, v24
    dd 0x361c28ff, 0xffff0000    ; 068a0: v_and_b32_e32 v14, 0xffff0000, v20
    dd 0x364220ff, 0xffff0000    ; 068a8: v_and_b32_e32 v33, 0xffff0000, v16
    dd 0x364018ff, 0xffff0000    ; 068b0: v_and_b32_e32 v32, 0xffff0000, v12
    dd 0xd6550010, 0x03fe3d25, 0x00007fff    ; 068b8: v_add3_u32 v16, v37, v30, 0x7fff
    dd 0x8b027e49    ; 068c4: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 068c8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 068d0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x1040100c    ; 068d4: v_dual_mov_b32 v12, v32 :: v_dual_bitop2_b32 v16, s2, v16 bitop3:0x40
    dd 0xbfa20045    ; 068e0: s_cbranch_scc1 69
    dd 0x8b027e49    ; 068e4: s_and_b32 s2, s73, exec_lo
    dd 0x7e280313    ; 068e8: v_mov_b32_e32 v20, v19
    dd 0xbfa2005b    ; 068ec: s_cbranch_scc1 91
    dd 0x8b027e49    ; 068f0: s_and_b32 s2, s73, exec_lo
    dd 0x7e3c0321    ; 068f4: v_mov_b32_e32 v30, v33
    dd 0xbfa20071    ; 068f8: s_cbranch_scc1 113
    dd 0x8b027e49    ; 068fc: s_and_b32 s2, s73, exec_lo
    dd 0x7e48030a    ; 06900: v_mov_b32_e32 v36, v10
    dd 0xbfa20086    ; 06904: s_cbranch_scc1 134
    dd 0x8b027e49    ; 06908: s_and_b32 s2, s73, exec_lo
    dd 0x7e4a030e    ; 0690c: v_mov_b32_e32 v37, v14
    dd 0xbfa2009d    ; 06910: s_cbranch_scc1 157
    dd 0x8b027e49    ; 06914: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200b1    ; 06918: s_cbranch_scc1 177
    dd 0x8b027e49    ; 0691c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200cb    ; 06920: s_cbranch_scc1 203
    dd 0x8b027e51    ; 06924: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100e5    ; 06928: s_cbranch_scc0 229
    dd 0xcf0c3024, 0x00160025, 0x0a001408    ; 0692c: v_dual_mul_f32 v8, s36, v22 :: v_dual_mul_f32 v10, s37, v20
    dd 0xcf0c3026, 0x00240027, 0x10000b0e    ; 06938: v_dual_mul_f32 v14, s38, v36 :: v_dual_mul_f32 v16, s39, v11
    dd 0xc8c61824, 0x12123c25    ; 06944: v_dual_mul_f32 v18, s36, v12 :: v_dual_mul_f32 v19, s37, v30
    dd 0xcf0c3026, 0x00250027, 0x20000f18    ; 0694c: v_dual_mul_f32 v24, s38, v37 :: v_dual_mul_f32 v32, s39, v15
    dd 0xbf870092    ; 06958: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104108, 0x000a0112, 0x0a001308    ; 0695c: v_dual_add_f32 v8, v8, v10 :: v_dual_add_f32 v10, v18, v19
    dd 0xcf104108, 0x000e010a, 0x0a001808    ; 06968: v_dual_add_f32 v8, v8, v14 :: v_dual_add_f32 v10, v10, v24
    dd 0xbf870111    ; 06974: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06102108    ; 06978: v_add_f32_e32 v8, v8, v16
    dd 0x0614410a    ; 0697c: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 06980: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555090, 0x00080090, 0x10000a0e    ; 06984: v_dual_lshrrev_b32 v14, 16, v8 :: v_dual_lshrrev_b32 v16, 16, v10
    dd 0x361c1c81    ; 06990: v_and_b32_e32 v14, 1, v14
    dd 0xbf870112    ; 06994: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36202081    ; 06998: v_and_b32_e32 v16, 1, v16
    dd 0xd6550008, 0x03fe1d08, 0x00007fff    ; 0699c: v_add3_u32 v8, v8, v14, 0x7fff
    dd 0xbf870002    ; 069a8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000a, 0x03fe210a, 0x00007fff    ; 069ac: v_add3_u32 v10, v10, v16, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 069b8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 069c0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x1240080e    ; 069c4: v_dual_lshrrev_b32 v14, 16, v8 :: v_dual_bitop2_b32 v18, s2, v8 bitop3:0x40
    dd 0xbf870092    ; 069d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362614ff, 0xffff0000    ; 069d4: v_and_b32_e32 v19, 0xffff0000, v10
    dd 0xcc284020, 0x1a022512    ; 069dc: v_pk_mul_f32 v[32:33], v[18:19], v[18:19]
    dd 0xbf870001    ; 069e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x00210113, 0x08540e0a    ; 069e8: v_dual_add_f32 v10, v32, v33 :: v_dual_bitop2_b32 v8, v19, v14 bitop3:0x54
    dd 0xbfa000b3    ; 069f4: s_branch 179
    dd 0xcf0c302c, 0x00200030, 0x1400210c    ; 069f8: v_dual_mul_f32 v12, s44, v32 :: v_dual_mul_f32 v20, s48, v33
    dd 0xcf0c3018, 0x000e001c, 0x1e000f18    ; 06a04: v_dual_mul_f32 v24, s24, v14 :: v_dual_mul_f32 v30, s28, v15
    dd 0xbf870193    ; 06a10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10482028    ; 06a14: v_mul_f32_e32 v36, s40, v16
    dd 0x0618290c    ; 06a18: v_add_f32_e32 v12, v12, v20
    dd 0xbf870091    ; 06a1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06181918    ; 06a20: v_add_f32_e32 v12, v24, v12
    dd 0x0618191e    ; 06a24: v_add_f32_e32 v12, v30, v12
    dd 0xbf870091    ; 06a28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0618490c    ; 06a2c: v_add_f32_e32 v12, v12, v36
    dd 0xd6100014, 0x0205210c    ; 06a30: v_bfe_u32 v20, v12, 16, 1
    dd 0xbf870091    ; 06a38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000c, 0x03fe290c, 0x00007fff    ; 06a3c: v_add3_u32 v12, v12, v20, 0x7fff
    dd 0x361818ff, 0xffff0000    ; 06a48: v_and_b32_e32 v12, 0xffff0000, v12
    dd 0x8b027e49    ; 06a50: s_and_b32 s2, s73, exec_lo
    dd 0x7e280313    ; 06a54: v_mov_b32_e32 v20, v19
    dd 0xbfa1ffa5    ; 06a58: s_cbranch_scc0 65445
    dd 0xcf0c302d, 0x00120031, 0x18001314    ; 06a5c: v_dual_mul_f32 v20, s45, v18 :: v_dual_mul_f32 v24, s49, v19
    dd 0xcf0c3019, 0x000a001d, 0x24000b1e    ; 06a68: v_dual_mul_f32 v30, s25, v10 :: v_dual_mul_f32 v36, s29, v11
    dd 0xbf870092    ; 06a74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c86429, 0x25143114    ; 06a78: v_dual_mul_f32 v37, s41, v50 :: v_dual_add_f32 v20, v20, v24
    dd 0x0628291e    ; 06a80: v_add_f32_e32 v20, v30, v20
    dd 0xbf870091    ; 06a84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06282924    ; 06a88: v_add_f32_e32 v20, v36, v20
    dd 0x06284b14    ; 06a8c: v_add_f32_e32 v20, v20, v37
    dd 0xbf870091    ; 06a90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100018, 0x02052114    ; 06a94: v_bfe_u32 v24, v20, 16, 1
    dd 0xd6550014, 0x03fe3114, 0x00007fff    ; 06a9c: v_add3_u32 v20, v20, v24, 0x7fff
    dd 0xbf870001    ; 06aa8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362828ff, 0xffff0000    ; 06aac: v_and_b32_e32 v20, 0xffff0000, v20
    dd 0x8b027e49    ; 06ab4: s_and_b32 s2, s73, exec_lo
    dd 0x7e3c0321    ; 06ab8: v_mov_b32_e32 v30, v33
    dd 0xbfa1ff8f    ; 06abc: s_cbranch_scc0 65423
    dd 0xcf0c302d, 0x00200031, 0x1e002118    ; 06ac0: v_dual_mul_f32 v24, s45, v32 :: v_dual_mul_f32 v30, s49, v33
    dd 0xc8c61c19, 0x24241e1d    ; 06acc: v_dual_mul_f32 v36, s25, v14 :: v_dual_mul_f32 v37, s29, v15
    dd 0xbf870092    ; 06ad4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c82029, 0x33183d18    ; 06ad8: v_dual_mul_f32 v51, s41, v16 :: v_dual_add_f32 v24, v24, v30
    dd 0x06303124    ; 06ae0: v_add_f32_e32 v24, v36, v24
    dd 0xbf870091    ; 06ae4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303125    ; 06ae8: v_add_f32_e32 v24, v37, v24
    dd 0x06306718    ; 06aec: v_add_f32_e32 v24, v24, v51
    dd 0xbf870091    ; 06af0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610001e, 0x02052118    ; 06af4: v_bfe_u32 v30, v24, 16, 1
    dd 0xd6550018, 0x03fe3d18, 0x00007fff    ; 06afc: v_add3_u32 v24, v24, v30, 0x7fff
    dd 0xbf870001    ; 06b08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363c30ff, 0xffff0000    ; 06b0c: v_and_b32_e32 v30, 0xffff0000, v24
    dd 0x8b027e49    ; 06b14: s_and_b32 s2, s73, exec_lo
    dd 0x7e48030a    ; 06b18: v_mov_b32_e32 v36, v10
    dd 0xbfa1ff7a    ; 06b1c: s_cbranch_scc0 65402
    dd 0xcf0c302e, 0x00120032, 0x24001318    ; 06b20: v_dual_mul_f32 v24, s46, v18 :: v_dual_mul_f32 v36, s50, v19
    dd 0xcf0c301a, 0x000a001e, 0x33000b25    ; 06b2c: v_dual_mul_f32 v37, s26, v10 :: v_dual_mul_f32 v51, s30, v11
    dd 0xbf870092    ; 06b38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00320118, 0x18002434    ; 06b3c: v_dual_mul_f32 v52, s42, v50 :: v_dual_add_f32 v24, v24, v36
    dd 0x06303125    ; 06b48: v_add_f32_e32 v24, v37, v24
    dd 0xbf870091    ; 06b4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303133    ; 06b50: v_add_f32_e32 v24, v51, v24
    dd 0x06306918    ; 06b54: v_add_f32_e32 v24, v24, v52
    dd 0xbf870091    ; 06b58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100024, 0x02052118    ; 06b5c: v_bfe_u32 v36, v24, 16, 1
    dd 0xd6550018, 0x03fe4918, 0x00007fff    ; 06b64: v_add3_u32 v24, v24, v36, 0x7fff
    dd 0xbf870001    ; 06b70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364830ff, 0xffff0000    ; 06b74: v_and_b32_e32 v36, 0xffff0000, v24
    dd 0x8b027e49    ; 06b7c: s_and_b32 s2, s73, exec_lo
    dd 0x7e4a030e    ; 06b80: v_mov_b32_e32 v37, v14
    dd 0xbfa1ff63    ; 06b84: s_cbranch_scc0 65379
    dd 0xc8c6402e, 0x18244232    ; 06b88: v_dual_mul_f32 v24, s46, v32 :: v_dual_mul_f32 v37, s50, v33
    dd 0xc8c61c1a, 0x33341e1e    ; 06b90: v_dual_mul_f32 v51, s26, v14 :: v_dual_mul_f32 v52, s30, v15
    dd 0xbf870092    ; 06b98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c8202a, 0x35184b18    ; 06b9c: v_dual_mul_f32 v53, s42, v16 :: v_dual_add_f32 v24, v24, v37
    dd 0x06303133    ; 06ba4: v_add_f32_e32 v24, v51, v24
    dd 0xbf870091    ; 06ba8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303134    ; 06bac: v_add_f32_e32 v24, v52, v24
    dd 0x06306b18    ; 06bb0: v_add_f32_e32 v24, v24, v53
    dd 0xbf870091    ; 06bb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100025, 0x02052118    ; 06bb8: v_bfe_u32 v37, v24, 16, 1
    dd 0xd6550018, 0x03fe4b18, 0x00007fff    ; 06bc0: v_add3_u32 v24, v24, v37, 0x7fff
    dd 0xbf870001    ; 06bcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364a30ff, 0xffff0000    ; 06bd0: v_and_b32_e32 v37, 0xffff0000, v24
    dd 0x8b027e49    ; 06bd8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff4f    ; 06bdc: s_cbranch_scc0 65359
    dd 0xcf0c802b, 0x0032001b, 0x32000018    ; 06be0: v_dual_mul_f32 v24, s43, v50 :: v_dual_mov_b32 v50, s27
    dd 0xca10001f, 0x3334002f    ; 06bec: v_dual_mov_b32 v51, s31 :: v_dual_mov_b32 v52, s47
    dd 0x7e6a0233    ; 06bf4: v_mov_b32_e32 v53, s51
    dd 0xbf870112    ; 06bf8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400a, 0x1a021532    ; 06bfc: v_pk_mul_f32 v[10:11], v[50:51], v[10:11]
    dd 0xcc284012, 0x1a022534    ; 06c04: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xbf870091    ; 06c0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 06c10: v_add_f32_e32 v18, v18, v19
    dd 0x0614250a    ; 06c14: v_add_f32_e32 v10, v10, v18
    dd 0xbf870091    ; 06c18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614150b    ; 06c1c: v_add_f32_e32 v10, v11, v10
    dd 0x0614310a    ; 06c20: v_add_f32_e32 v10, v10, v24
    dd 0xbf870091    ; 06c24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 06c28: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 06c30: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870001    ; 06c3c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361614ff, 0xffff0000    ; 06c40: v_and_b32_e32 v11, 0xffff0000, v10
    dd 0x8b027e49    ; 06c48: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff35    ; 06c4c: s_cbranch_scc0 65333
    dd 0xcf0c802b, 0x0010001b, 0x1200000a    ; 06c50: v_dual_mul_f32 v10, s43, v16 :: v_dual_mov_b32 v18, s27
    dd 0xca10001f, 0x1332002f    ; 06c5c: v_dual_mov_b32 v19, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 06c64: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 06c68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400e, 0x1a021d12    ; 06c6c: v_pk_mul_f32 v[14:15], v[18:19], v[14:15]
    dd 0xcc284012, 0x1a024132    ; 06c74: v_pk_mul_f32 v[18:19], v[50:51], v[32:33]
    dd 0xbf870091    ; 06c7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202712    ; 06c80: v_add_f32_e32 v16, v18, v19
    dd 0x061c210e    ; 06c84: v_add_f32_e32 v14, v14, v16
    dd 0xbf870091    ; 06c88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d0f    ; 06c8c: v_add_f32_e32 v14, v15, v14
    dd 0x0614150e    ; 06c90: v_add_f32_e32 v10, v14, v10
    dd 0xbf870091    ; 06c94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210a    ; 06c98: v_bfe_u32 v14, v10, 16, 1
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 06ca0: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0xbf870001    ; 06cac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361e14ff, 0xffff0000    ; 06cb0: v_and_b32_e32 v15, 0xffff0000, v10
    dd 0x8b027e51    ; 06cb8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff1b    ; 06cbc: s_cbranch_scc1 65307
    dd 0x7e140280    ; 06cc0: v_mov_b32_e32 v10, 0
    dd 0xcf0c3116, 0x0016010c, 0x10000c0e    ; 06cc4: v_dual_mul_f32 v14, v22, v22 :: v_dual_mul_f32 v16, v12, v12
    dd 0xc8c62914, 0x12123d1e    ; 06cd0: v_dual_mul_f32 v18, v20, v20 :: v_dual_mul_f32 v19, v30, v30
    dd 0xcf0c3124, 0x00240125, 0x20002518    ; 06cd8: v_dual_mul_f32 v24, v36, v36 :: v_dual_mul_f32 v32, v37, v37
    dd 0x1042170b    ; 06ce4: v_mul_f32_e32 v33, v11, v11
    dd 0xbf8700d4    ; 06ce8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf0c410f, 0x000f010e, 0x0e001032    ; 06cec: v_dual_mul_f32 v50, v15, v15 :: v_dual_add_f32 v14, v14, v16
    dd 0xbf885f9f    ; 06cf8: s_wait_alu depctr_va_vdst(5)
    dd 0xd8340048, 0x00000a1c    ; 06cfc: ds_store_b32 v28, v10 offset:72
    dd 0xbf88ff83    ; 06d04: s_wait_alu depctr_vm_vsrc(0)
    dd 0x0614250e    ; 06d08: v_add_f32_e32 v10, v14, v18
    dd 0x0614270a    ; 06d0c: v_add_f32_e32 v10, v10, v19
    dd 0xbf870091    ; 06d10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614310a    ; 06d14: v_add_f32_e32 v10, v10, v24
    dd 0x0614410a    ; 06d18: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 06d1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614430a    ; 06d20: v_add_f32_e32 v10, v10, v33
    dd 0x0614650a    ; 06d24: v_add_f32_e32 v10, v10, v50
    dd 0xbf880f9f    ; 06d28: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340048, 0x00000a1a    ; 06d2c: ds_store_b32 v26, v10 offset:72
    dd 0xbf88ff83    ; 06d34: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610000a, 0x02052122    ; 06d38: v_bfe_u32 v10, v34, 16, 1
    dd 0x30263290    ; 06d40: v_lshlrev_b32_e32 v19, 16, v25
    dd 0x30242a90    ; 06d44: v_lshlrev_b32_e32 v18, 16, v21
    dd 0x30422290    ; 06d48: v_lshlrev_b32_e32 v33, 16, v17
    dd 0x30401a90    ; 06d4c: v_lshlrev_b32_e32 v32, 16, v13
    dd 0xd655000e, 0x03fe1522, 0x00007fff    ; 06d50: v_add3_u32 v14, v34, v10, 0x7fff
    dd 0x8b027e49    ; 06d5c: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 06d60: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06d68: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x32400e0a    ; 06d6c: v_dual_mov_b32 v10, v32 :: v_dual_bitop2_b32 v50, s2, v14 bitop3:0x40
    dd 0xbfa10016    ; 06d78: s_cbranch_scc0 22
    dd 0xcf0c302c, 0x00200030, 0x0e00210a    ; 06d7c: v_dual_mul_f32 v10, s44, v32 :: v_dual_mul_f32 v14, s48, v33
    dd 0xcf0c3018, 0x0012001c, 0x18001310    ; 06d88: v_dual_mul_f32 v16, s24, v18 :: v_dual_mul_f32 v24, s28, v19
    dd 0xbf870193    ; 06d94: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10446428    ; 06d98: v_mul_f32_e32 v34, s40, v50
    dd 0x06141d0a    ; 06d9c: v_add_f32_e32 v10, v10, v14
    dd 0xbf870091    ; 06da0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06141510    ; 06da4: v_add_f32_e32 v10, v16, v10
    dd 0x06141518    ; 06da8: v_add_f32_e32 v10, v24, v10
    dd 0xbf870091    ; 06dac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614450a    ; 06db0: v_add_f32_e32 v10, v10, v34
    dd 0xd610000e, 0x0205210a    ; 06db4: v_bfe_u32 v14, v10, 16, 1
    dd 0xbf870091    ; 06dbc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 06dc0: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 06dcc: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0xd610000e, 0x02052123    ; 06dd4: v_bfe_u32 v14, v35, 16, 1
    dd 0x363232ff, 0xffff0000    ; 06ddc: v_and_b32_e32 v25, 0xffff0000, v25
    dd 0x36302aff, 0xffff0000    ; 06de4: v_and_b32_e32 v24, 0xffff0000, v21
    dd 0x362222ff, 0xffff0000    ; 06dec: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x36201aff, 0xffff0000    ; 06df4: v_and_b32_e32 v16, 0xffff0000, v13
    dd 0xd655000e, 0x03fe1d23, 0x00007fff    ; 06dfc: v_add3_u32 v14, v35, v14, 0x7fff
    dd 0x8b027e49    ; 06e08: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 06e0c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06e14: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212110, 0x00000002, 0x33400e0d    ; 06e18: v_dual_mov_b32 v13, v16 :: v_dual_bitop2_b32 v51, s2, v14 bitop3:0x40
    dd 0xbfa2003f    ; 06e24: s_cbranch_scc1 63
    dd 0x8b027e49    ; 06e28: s_and_b32 s2, s73, exec_lo
    dd 0x7e1c0321    ; 06e2c: v_mov_b32_e32 v14, v33
    dd 0xbfa20054    ; 06e30: s_cbranch_scc1 84
    dd 0x8b027e49    ; 06e34: s_and_b32 s2, s73, exec_lo
    dd 0x7e2a0311    ; 06e38: v_mov_b32_e32 v21, v17
    dd 0xbfa20069    ; 06e3c: s_cbranch_scc1 105
    dd 0x8b027e49    ; 06e40: s_and_b32 s2, s73, exec_lo
    dd 0x7e440312    ; 06e44: v_mov_b32_e32 v34, v18
    dd 0xbfa2007e    ; 06e48: s_cbranch_scc1 126
    dd 0x8b027e49    ; 06e4c: s_and_b32 s2, s73, exec_lo
    dd 0x7e460318    ; 06e50: v_mov_b32_e32 v35, v24
    dd 0xbfa20093    ; 06e54: s_cbranch_scc1 147
    dd 0x8b027e49    ; 06e58: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200a8    ; 06e5c: s_cbranch_scc1 168
    dd 0x8b027e49    ; 06e60: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c2    ; 06e64: s_cbranch_scc1 194
    dd 0x8b027e51    ; 06e68: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100dc    ; 06e6c: s_cbranch_scc0 220
    dd 0x10121424    ; 06e70: v_mul_f32_e32 v9, s36, v10
    dd 0x10201c25    ; 06e74: v_mul_f32_e32 v16, s37, v14
    dd 0xc8c64426, 0x11122627    ; 06e78: v_dual_mul_f32 v17, s38, v34 :: v_dual_mul_f32 v18, s39, v19
    dd 0x10301a24    ; 06e80: v_mul_f32_e32 v24, s36, v13
    dd 0xc8c62a25, 0x20204626    ; 06e84: v_dual_mul_f32 v32, s37, v21 :: v_dual_mul_f32 v33, s38, v35
    dd 0xbf870094    ; 06e8c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c83227, 0x32082109    ; 06e90: v_dual_mul_f32 v50, s39, v25 :: v_dual_add_f32 v9, v9, v16
    dd 0xc9084118, 0x10082309    ; 06e98: v_dual_add_f32 v16, v24, v32 :: v_dual_add_f32 v9, v9, v17
    dd 0xbf870091    ; 06ea0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9084310, 0x10082509    ; 06ea4: v_dual_add_f32 v16, v16, v33 :: v_dual_add_f32 v9, v9, v18
    dd 0xc92a6510, 0x10101290    ; 06eac: v_dual_add_f32 v16, v16, v50 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbf870091    ; 06eb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00100081, 0x11401112    ; 06eb8: v_dual_lshrrev_b32 v18, 16, v16 :: v_dual_bitop2_b32 v17, 1, v17 bitop3:0x40
    dd 0x36242481    ; 06ec4: v_and_b32_e32 v18, 1, v18
    dd 0xbf870112    ; 06ec8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 06ecc: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550011, 0x03fe2510, 0x00007fff    ; 06ed8: v_add3_u32 v17, v16, v18, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 06ee4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 06eec: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090002, 0x10400912    ; 06ef0: v_dual_lshrrev_b32 v18, 16, v9 :: v_dual_bitop2_b32 v16, s2, v9 bitop3:0x40
    dd 0xbf870092    ; 06efc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0xffff0000    ; 06f00: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0xcc284020, 0x1a022110    ; 06f08: v_pk_mul_f32 v[32:33], v[16:17], v[16:17]
    dd 0xbf870001    ; 06f10: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x00210111, 0x09541218    ; 06f14: v_dual_add_f32 v24, v32, v33 :: v_dual_bitop2_b32 v9, v17, v18 bitop3:0x54
    dd 0xbfa000b0    ; 06f20: s_branch 176
    dd 0xc8c6202c, 0x0d0e2230    ; 06f24: v_dual_mul_f32 v13, s44, v16 :: v_dual_mul_f32 v14, s48, v17
    dd 0xc8c63018, 0x1522321c    ; 06f2c: v_dual_mul_f32 v21, s24, v24 :: v_dual_mul_f32 v34, s28, v25
    dd 0xbf870092    ; 06f34: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x0033010d, 0x0d000e23    ; 06f38: v_dual_mul_f32 v35, s40, v51 :: v_dual_add_f32 v13, v13, v14
    dd 0x061a1b15    ; 06f44: v_add_f32_e32 v13, v21, v13
    dd 0xbf870091    ; 06f48: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a1b22    ; 06f4c: v_add_f32_e32 v13, v34, v13
    dd 0x061a470d    ; 06f50: v_add_f32_e32 v13, v13, v35
    dd 0xbf870091    ; 06f54: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210d    ; 06f58: v_bfe_u32 v14, v13, 16, 1
    dd 0xd655000d, 0x03fe1d0d, 0x00007fff    ; 06f60: v_add3_u32 v13, v13, v14, 0x7fff
    dd 0xbf870001    ; 06f6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361a1aff, 0xffff0000    ; 06f70: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x8b027e49    ; 06f78: s_and_b32 s2, s73, exec_lo
    dd 0x7e1c0321    ; 06f7c: v_mov_b32_e32 v14, v33
    dd 0xbfa1ffac    ; 06f80: s_cbranch_scc0 65452
    dd 0xc8c6402d, 0x0e144231    ; 06f84: v_dual_mul_f32 v14, s45, v32 :: v_dual_mul_f32 v21, s49, v33
    dd 0xc8c62419, 0x2222261d    ; 06f8c: v_dual_mul_f32 v34, s25, v18 :: v_dual_mul_f32 v35, s29, v19
    dd 0xbf870092    ; 06f94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x0032010e, 0x0e001534    ; 06f98: v_dual_mul_f32 v52, s41, v50 :: v_dual_add_f32 v14, v14, v21
    dd 0x061c1d22    ; 06fa4: v_add_f32_e32 v14, v34, v14
    dd 0xbf870091    ; 06fa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d23    ; 06fac: v_add_f32_e32 v14, v35, v14
    dd 0x061c690e    ; 06fb0: v_add_f32_e32 v14, v14, v52
    dd 0xbf870091    ; 06fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100015, 0x0205210e    ; 06fb8: v_bfe_u32 v21, v14, 16, 1
    dd 0xd655000e, 0x03fe2b0e, 0x00007fff    ; 06fc0: v_add3_u32 v14, v14, v21, 0x7fff
    dd 0xbf870001    ; 06fcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361c1cff, 0xffff0000    ; 06fd0: v_and_b32_e32 v14, 0xffff0000, v14
    dd 0x8b027e49    ; 06fd8: s_and_b32 s2, s73, exec_lo
    dd 0x7e2a0311    ; 06fdc: v_mov_b32_e32 v21, v17
    dd 0xbfa1ff97    ; 06fe0: s_cbranch_scc0 65431
    dd 0xc8c6202d, 0x15222231    ; 06fe4: v_dual_mul_f32 v21, s45, v16 :: v_dual_mul_f32 v34, s49, v17
    dd 0xc8c63019, 0x2334321d    ; 06fec: v_dual_mul_f32 v35, s25, v24 :: v_dual_mul_f32 v52, s29, v25
    dd 0xbf870092    ; 06ff4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x00330115, 0x15002235    ; 06ff8: v_dual_mul_f32 v53, s41, v51 :: v_dual_add_f32 v21, v21, v34
    dd 0x062a2b23    ; 07004: v_add_f32_e32 v21, v35, v21
    dd 0xbf870091    ; 07008: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062a2b34    ; 0700c: v_add_f32_e32 v21, v52, v21
    dd 0x062a6b15    ; 07010: v_add_f32_e32 v21, v21, v53
    dd 0xbf870091    ; 07014: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100022, 0x02052115    ; 07018: v_bfe_u32 v34, v21, 16, 1
    dd 0xd6550015, 0x03fe4515, 0x00007fff    ; 07020: v_add3_u32 v21, v21, v34, 0x7fff
    dd 0xbf870001    ; 0702c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362a2aff, 0xffff0000    ; 07030: v_and_b32_e32 v21, 0xffff0000, v21
    dd 0x8b027e49    ; 07038: s_and_b32 s2, s73, exec_lo
    dd 0x7e440312    ; 0703c: v_mov_b32_e32 v34, v18
    dd 0xbfa1ff82    ; 07040: s_cbranch_scc0 65410
    dd 0xc8c6402e, 0x22224232    ; 07044: v_dual_mul_f32 v34, s46, v32 :: v_dual_mul_f32 v35, s50, v33
    dd 0xc8c6241a, 0x3434261e    ; 0704c: v_dual_mul_f32 v52, s26, v18 :: v_dual_mul_f32 v53, s30, v19
    dd 0xbf870092    ; 07054: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00320122, 0x22002336    ; 07058: v_dual_mul_f32 v54, s42, v50 :: v_dual_add_f32 v34, v34, v35
    dd 0x06444534    ; 07064: v_add_f32_e32 v34, v52, v34
    dd 0xbf870091    ; 07068: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06444535    ; 0706c: v_add_f32_e32 v34, v53, v34
    dd 0x06446d22    ; 07070: v_add_f32_e32 v34, v34, v54
    dd 0xbf870091    ; 07074: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100023, 0x02052122    ; 07078: v_bfe_u32 v35, v34, 16, 1
    dd 0xd6550022, 0x03fe4722, 0x00007fff    ; 07080: v_add3_u32 v34, v34, v35, 0x7fff
    dd 0xbf870001    ; 0708c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364444ff, 0xffff0000    ; 07090: v_and_b32_e32 v34, 0xffff0000, v34
    dd 0x8b027e49    ; 07098: s_and_b32 s2, s73, exec_lo
    dd 0x7e460318    ; 0709c: v_mov_b32_e32 v35, v24
    dd 0xbfa1ff6d    ; 070a0: s_cbranch_scc0 65389
    dd 0xc8c6202e, 0x23342232    ; 070a4: v_dual_mul_f32 v35, s46, v16 :: v_dual_mul_f32 v52, s50, v17
    dd 0xc8c6301a, 0x3536321e    ; 070ac: v_dual_mul_f32 v53, s26, v24 :: v_dual_mul_f32 v54, s30, v25
    dd 0xbf870092    ; 070b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00330123, 0x23003437    ; 070b8: v_dual_mul_f32 v55, s42, v51 :: v_dual_add_f32 v35, v35, v52
    dd 0x06464735    ; 070c4: v_add_f32_e32 v35, v53, v35
    dd 0xbf870091    ; 070c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06464736    ; 070cc: v_add_f32_e32 v35, v54, v35
    dd 0x06466f23    ; 070d0: v_add_f32_e32 v35, v35, v55
    dd 0xbf870091    ; 070d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100034, 0x02052123    ; 070d8: v_bfe_u32 v52, v35, 16, 1
    dd 0xd6550023, 0x03fe6923, 0x00007fff    ; 070e0: v_add3_u32 v35, v35, v52, 0x7fff
    dd 0xbf870001    ; 070ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364646ff, 0xffff0000    ; 070f0: v_and_b32_e32 v35, 0xffff0000, v35
    dd 0x8b027e49    ; 070f8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff58    ; 070fc: s_cbranch_scc0 65368
    dd 0xcf0c802b, 0x0032001b, 0x34000032    ; 07100: v_dual_mul_f32 v50, s43, v50 :: v_dual_mov_b32 v52, s27
    dd 0xca10001f, 0x3536002f    ; 0710c: v_dual_mov_b32 v53, s31 :: v_dual_mov_b32 v54, s47
    dd 0x7e6e0233    ; 07114: v_mov_b32_e32 v55, s51
    dd 0xbf870112    ; 07118: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284012, 0x1a022534    ; 0711c: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xcc284020, 0x1a024136    ; 07124: v_pk_mul_f32 v[32:33], v[54:55], v[32:33]
    dd 0xbf870091    ; 0712c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06404320    ; 07130: v_add_f32_e32 v32, v32, v33
    dd 0x06244112    ; 07134: v_add_f32_e32 v18, v18, v32
    dd 0xbf870091    ; 07138: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242513    ; 0713c: v_add_f32_e32 v18, v19, v18
    dd 0x06246512    ; 07140: v_add_f32_e32 v18, v18, v50
    dd 0xbf870091    ; 07144: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 07148: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 07150: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 0715c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362624ff, 0xffff0000    ; 07160: v_and_b32_e32 v19, 0xffff0000, v18
    dd 0x8b027e49    ; 07168: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff3e    ; 0716c: s_cbranch_scc0 65342
    dd 0xcf0c802b, 0x0033001b, 0x20000012    ; 07170: v_dual_mul_f32 v18, s43, v51 :: v_dual_mov_b32 v32, s27
    dd 0xca10001f, 0x2132002f    ; 0717c: v_dual_mov_b32 v33, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 07184: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 07188: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284018, 0x1a023120    ; 0718c: v_pk_mul_f32 v[24:25], v[32:33], v[24:25]
    dd 0xcc284010, 0x1a022132    ; 07194: v_pk_mul_f32 v[16:17], v[50:51], v[16:17]
    dd 0xbf870091    ; 0719c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202310    ; 071a0: v_add_f32_e32 v16, v16, v17
    dd 0x06202118    ; 071a4: v_add_f32_e32 v16, v24, v16
    dd 0xbf870091    ; 071a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202119    ; 071ac: v_add_f32_e32 v16, v25, v16
    dd 0x06202510    ; 071b0: v_add_f32_e32 v16, v16, v18
    dd 0xbf870091    ; 071b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100011, 0x02052110    ; 071b8: v_bfe_u32 v17, v16, 16, 1
    dd 0xd6550010, 0x03fe2310, 0x00007fff    ; 071c0: v_add3_u32 v16, v16, v17, 0x7fff
    dd 0xbf870001    ; 071cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363220ff, 0xffff0000    ; 071d0: v_and_b32_e32 v25, 0xffff0000, v16
    dd 0x8b027e51    ; 071d8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff24    ; 071dc: s_cbranch_scc1 65316
    dd 0x7e300280    ; 071e0: v_mov_b32_e32 v24, 0
    dd 0xc8c6150a, 0x10101b0d    ; 071e4: v_dual_mul_f32 v16, v10, v10 :: v_dual_mul_f32 v17, v13, v13
    dd 0xcf0c310e, 0x000e0115, 0x20001512    ; 071ec: v_dual_mul_f32 v18, v14, v14 :: v_dual_mul_f32 v32, v21, v21
    dd 0xc8c64522, 0x21324723    ; 071f8: v_dual_mul_f32 v33, v34, v34 :: v_dual_mul_f32 v50, v35, v35
    dd 0xd6100033, 0x02052113    ; 07200: v_bfe_u32 v51, v19, 16, 1
    dd 0x10682713    ; 07208: v_mul_f32_e32 v52, v19, v19
    dd 0xd6100035, 0x0205210b    ; 0720c: v_bfe_u32 v53, v11, 16, 1
    dd 0xd6100036, 0x0205211f    ; 07214: v_bfe_u32 v54, v31, 16, 1
    dd 0xd6100037, 0x0205211b    ; 0721c: v_bfe_u32 v55, v27, 16, 1
    dd 0xd6100038, 0x0205211d    ; 07224: v_bfe_u32 v56, v29, 16, 1
    dd 0xd6100039, 0x02052117    ; 0722c: v_bfe_u32 v57, v23, 16, 1
    dd 0xd610003a, 0x0205210f    ; 07234: v_bfe_u32 v58, v15, 16, 1
    dd 0xd610003b, 0x02052119    ; 0723c: v_bfe_u32 v59, v25, 16, 1
    dd 0x10783319    ; 07244: v_mul_f32_e32 v60, v25, v25
    dd 0xd610003d, 0x02052122    ; 07248: v_bfe_u32 v61, v34, 16, 1
    dd 0xd610003e, 0x02052124    ; 07250: v_bfe_u32 v62, v36, 16, 1
    dd 0xd610003f, 0x02052130    ; 07258: v_bfe_u32 v63, v48, 16, 1
    dd 0xd6100040, 0x0205212c    ; 07260: v_bfe_u32 v64, v44, 16, 1
    dd 0xd6100041, 0x0205212d    ; 07268: v_bfe_u32 v65, v45, 16, 1
    dd 0xd6100045, 0x02052131    ; 07270: v_bfe_u32 v69, v49, 16, 1
    dd 0xd6100046, 0x02052125    ; 07278: v_bfe_u32 v70, v37, 16, 1
    dd 0xd6100047, 0x02052123    ; 07280: v_bfe_u32 v71, v35, 16, 1
    dd 0xd6100048, 0x0205210e    ; 07288: v_bfe_u32 v72, v14, 16, 1
    dd 0xd6100049, 0x02052114    ; 07290: v_bfe_u32 v73, v20, 16, 1
    dd 0xd610004a, 0x0205212e    ; 07298: v_bfe_u32 v74, v46, 16, 1
    dd 0xd610004b, 0x0205212a    ; 072a0: v_bfe_u32 v75, v42, 16, 1
    dd 0xd610004c, 0x0205212b    ; 072a8: v_bfe_u32 v76, v43, 16, 1
    dd 0xd610004d, 0x0205212f    ; 072b0: v_bfe_u32 v77, v47, 16, 1
    dd 0xd610004e, 0x0205211e    ; 072b8: v_bfe_u32 v78, v30, 16, 1
    dd 0xd610004f, 0x02052115    ; 072c0: v_bfe_u32 v79, v21, 16, 1
    dd 0xd6100050, 0x0205210a    ; 072c8: v_bfe_u32 v80, v10, 16, 1
    dd 0xd6100051, 0x02052116    ; 072d0: v_bfe_u32 v81, v22, 16, 1
    dd 0xd6100052, 0x02052126    ; 072d8: v_bfe_u32 v82, v38, 16, 1
    dd 0xd6100053, 0x02052128    ; 072e0: v_bfe_u32 v83, v40, 16, 1
    dd 0xd6100054, 0x02052129    ; 072e8: v_bfe_u32 v84, v41, 16, 1
    dd 0xd6100055, 0x02052127    ; 072f0: v_bfe_u32 v85, v39, 16, 1
    dd 0xd6100056, 0x0205210c    ; 072f8: v_bfe_u32 v86, v12, 16, 1
    dd 0xd6100057, 0x0205210d    ; 07300: v_bfe_u32 v87, v13, 16, 1
    dd 0xcf444081, 0x00440110, 0x10001144    ; 07308: v_dual_lshlrev_b32 v68, 1, v68 :: v_dual_add_f32 v16, v16, v17
    dd 0xd6550011, 0x03fe6713, 0x00007fff    ; 07314: v_add3_u32 v17, v19, v51, 0x7fff
    dd 0xd655000b, 0x03fe6b0b, 0x00007fff    ; 07320: v_add3_u32 v11, v11, v53, 0x7fff
    dd 0xd6550013, 0x03fe6d1f, 0x00007fff    ; 0732c: v_add3_u32 v19, v31, v54, 0x7fff
    dd 0xbf870004    ; 07338: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd635001f, 0x0511fe4e, 0x00001020    ; 0733c: v_mad_u32 v31, s78, 0x1020, v68
    dd 0xd655001b, 0x03fe6f1b, 0x00007fff    ; 07348: v_add3_u32 v27, v27, v55, 0x7fff
    dd 0xd655001d, 0x03fe711d, 0x00007fff    ; 07354: v_add3_u32 v29, v29, v56, 0x7fff
    dd 0xd6550017, 0x03fe7317, 0x00007fff    ; 07360: v_add3_u32 v23, v23, v57, 0x7fff
    dd 0xd655000f, 0x03fe750f, 0x00007fff    ; 0736c: v_add3_u32 v15, v15, v58, 0x7fff
    dd 0xd6550019, 0x03fe7719, 0x00007fff    ; 07378: v_add3_u32 v25, v25, v59, 0x7fff
    dd 0xd6550022, 0x03fe7b22, 0x00007fff    ; 07384: v_add3_u32 v34, v34, v61, 0x7fff
    dd 0xd6550024, 0x03fe7d24, 0x00007fff    ; 07390: v_add3_u32 v36, v36, v62, 0x7fff
    dd 0xd6550030, 0x03fe7f30, 0x00007fff    ; 0739c: v_add3_u32 v48, v48, v63, 0x7fff
    dd 0xd655002c, 0x03fe812c, 0x00007fff    ; 073a8: v_add3_u32 v44, v44, v64, 0x7fff
    dd 0xd655002d, 0x03fe832d, 0x00007fff    ; 073b4: v_add3_u32 v45, v45, v65, 0x7fff
    dd 0xd6550031, 0x03fe8b31, 0x00007fff    ; 073c0: v_add3_u32 v49, v49, v69, 0x7fff
    dd 0xd6550025, 0x03fe8d25, 0x00007fff    ; 073cc: v_add3_u32 v37, v37, v70, 0x7fff
    dd 0xd6550023, 0x03fe8f23, 0x00007fff    ; 073d8: v_add3_u32 v35, v35, v71, 0x7fff
    dd 0xd655000e, 0x03fe910e, 0x00007fff    ; 073e4: v_add3_u32 v14, v14, v72, 0x7fff
    dd 0xd6550014, 0x03fe9314, 0x00007fff    ; 073f0: v_add3_u32 v20, v20, v73, 0x7fff
    dd 0xd655002e, 0x03fe952e, 0x00007fff    ; 073fc: v_add3_u32 v46, v46, v74, 0x7fff
    dd 0xd655002a, 0x03fe972a, 0x00007fff    ; 07408: v_add3_u32 v42, v42, v75, 0x7fff
    dd 0xd655002b, 0x03fe992b, 0x00007fff    ; 07414: v_add3_u32 v43, v43, v76, 0x7fff
    dd 0xd655002f, 0x03fe9b2f, 0x00007fff    ; 07420: v_add3_u32 v47, v47, v77, 0x7fff
    dd 0xd655001e, 0x03fe9d1e, 0x00007fff    ; 0742c: v_add3_u32 v30, v30, v78, 0x7fff
    dd 0xd6550015, 0x03fe9f15, 0x00007fff    ; 07438: v_add3_u32 v21, v21, v79, 0x7fff
    dd 0xd655000a, 0x03fea10a, 0x00007fff    ; 07444: v_add3_u32 v10, v10, v80, 0x7fff
    dd 0xd6550016, 0x03fea316, 0x00007fff    ; 07450: v_add3_u32 v22, v22, v81, 0x7fff
    dd 0xd6550026, 0x03fea526, 0x00007fff    ; 0745c: v_add3_u32 v38, v38, v82, 0x7fff
    dd 0xd6550028, 0x03fea728, 0x00007fff    ; 07468: v_add3_u32 v40, v40, v83, 0x7fff
    dd 0xd6550029, 0x03fea929, 0x00007fff    ; 07474: v_add3_u32 v41, v41, v84, 0x7fff
    dd 0xd6550027, 0x03feab27, 0x00007fff    ; 07480: v_add3_u32 v39, v39, v85, 0x7fff
    dd 0xd6550033, 0x03fead0c, 0x00007fff    ; 0748c: v_add3_u32 v51, v12, v86, 0x7fff
    dd 0xd6550035, 0x03feaf0d, 0x00007fff    ; 07498: v_add3_u32 v53, v13, v87, 0x7fff
    dd 0xc92a2510, 0x0c0c2290    ; 074a4: v_dual_add_f32 v12, v16, v18 :: v_dual_lshrrev_b32 v13, 16, v17
    dd 0x32201690    ; 074ac: v_lshrrev_b32_e32 v16, 16, v11
    dd 0x32162690    ; 074b0: v_lshrrev_b32_e32 v11, 16, v19
    dd 0xcf555090, 0x001b0090, 0x12002211    ; 074b4: v_dual_lshrrev_b32 v17, 16, v27 :: v_dual_lshrrev_b32 v18, 16, v34
    dd 0x32264890    ; 074c0: v_lshrrev_b32_e32 v19, 16, v36
    dd 0x32366090    ; 074c4: v_lshrrev_b32_e32 v27, 16, v48
    dd 0xcf555090, 0x002c0090, 0x24000e22    ; 074c8: v_dual_lshrrev_b32 v34, 16, v44 :: v_dual_lshrrev_b32 v36, 16, v14
    dd 0xcf555090, 0x00140090, 0x2c002e14    ; 074d4: v_dual_lshrrev_b32 v20, 16, v20 :: v_dual_lshrrev_b32 v44, 16, v46
    dd 0x32545490    ; 074e0: v_lshrrev_b32_e32 v42, 16, v42
    dd 0x325c1490    ; 074e4: v_lshrrev_b32_e32 v46, 16, v10
    dd 0x32602c90    ; 074e8: v_lshrrev_b32_e32 v48, 16, v22
    dd 0xcf555090, 0x00260090, 0x16002826    ; 074ec: v_dual_lshrrev_b32 v38, 16, v38 :: v_dual_lshrrev_b32 v22, 16, v40
    dd 0x0640410c    ; 074f8: v_add_f32_e32 v32, v12, v32
    dd 0xf4102080, 0xf8000048    ; 074fc: s_load_b64 s[2:3], s[0:1], 0x48 nv
    dd 0xd657000a, 0x0445ff1d, 0xffff0000    ; 07504: v_and_or_b32 v10, v29, 0xffff0000, v17
    dd 0xd657000b, 0x042dff17, 0xffff0000    ; 07510: v_and_or_b32 v11, v23, 0xffff0000, v11
    dd 0xd657000c, 0x0441ff0f, 0xffff0000    ; 0751c: v_and_or_b32 v12, v15, 0xffff0000, v16
    dd 0xd657000d, 0x0435ff19, 0xffff0000    ; 07528: v_and_or_b32 v13, v25, 0xffff0000, v13
    dd 0xd657000e, 0x0489ff2d, 0xffff0000    ; 07534: v_and_or_b32 v14, v45, 0xffff0000, v34
    dd 0xd657000f, 0x046dff31, 0xffff0000    ; 07540: v_and_or_b32 v15, v49, 0xffff0000, v27
    dd 0xd6570010, 0x044dff25, 0xffff0000    ; 0754c: v_and_or_b32 v16, v37, 0xffff0000, v19
    dd 0xd6570011, 0x0449ff23, 0xffff0000    ; 07558: v_and_or_b32 v17, v35, 0xffff0000, v18
    dd 0xd6570012, 0x04a9ff2b, 0xffff0000    ; 07564: v_and_or_b32 v18, v43, 0xffff0000, v42
    dd 0xd6570013, 0x04b1ff2f, 0xffff0000    ; 07570: v_and_or_b32 v19, v47, 0xffff0000, v44
    dd 0xd6570014, 0x0451ff1e, 0xffff0000    ; 0757c: v_and_or_b32 v20, v30, 0xffff0000, v20
    dd 0xd6570015, 0x0491ff15, 0xffff0000    ; 07588: v_and_or_b32 v21, v21, 0xffff0000, v36
    dd 0xd6570016, 0x0459ff29, 0xffff0000    ; 07594: v_and_or_b32 v22, v41, 0xffff0000, v22
    dd 0xbf88ef9f    ; 075a0: s_wait_alu depctr_va_vdst(14)
    dd 0xd834006c, 0x0000181c    ; 075a4: ds_store_b32 v28, v24 offset:108
    dd 0xd6570017, 0x0499ff27, 0xffff0000    ; 075ac: v_and_or_b32 v23, v39, 0xffff0000, v38
    dd 0xbf88ff83    ; 075b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6570018, 0x04c1ff33, 0xffff0000    ; 075bc: v_and_or_b32 v24, v51, 0xffff0000, v48
    dd 0xd6570019, 0x04b9ff35, 0xffff0000    ; 075c8: v_and_or_b32 v25, v53, 0xffff0000, v46
    dd 0x06364320    ; 075d4: v_add_f32_e32 v27, v32, v33
    dd 0xbfc70000    ; 075d8: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 075dc: s_cmp_eq_u64 s[2:3], 0
    dd 0xbf870091    ; 075e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0636651b    ; 075e4: v_add_f32_e32 v27, v27, v50
    dd 0x0636691b    ; 075e8: v_add_f32_e32 v27, v27, v52
    dd 0xbf870001    ; 075ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0636791b    ; 075f0: v_add_f32_e32 v27, v27, v60
    dd 0xbf880f9f    ; 075f4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834006c, 0x00001b1a    ; 075f8: ds_store_b32 v26, v27 offset:108
    dd 0xdb7c2400, 0x0000161f    ; 07600: ds_store_b128 v31, v[22:25] offset:9216
    dd 0xdb7c2800, 0x0000121f    ; 07608: ds_store_b128 v31, v[18:21] offset:10240
    dd 0xdb7c2c00, 0x00000e1f    ; 07610: ds_store_b128 v31, v[14:17] offset:11264
    dd 0xdb7c3000, 0x00000a1f    ; 07618: ds_store_b128 v31, v[10:13] offset:12288
    dd 0xbfa20014    ; 07620: s_cbranch_scc1 20
    dd 0xa9824c02    ; 07624: s_add_nc_u64 s[2:3], s[2:3], s[76:77]
    dd 0x84048144    ; 07628: s_lshl_b32 s4, s68, 1
    dd 0xbe850080    ; 0762c: s_mov_b32 s5, 0
    dd 0xbf8704a9    ; 07630: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xa9820402    ; 07634: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xbec90005    ; 07638: s_mov_b32 s73, s5
    dd 0xa9824802    ; 0763c: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0xbf850003    ; 07640: s_clause 0x3
    dd 0xee074002, 0x0b000000, 0x00000001    ; 07644: global_store_b128 v1, v[22:25], s[2:3]
    dd 0xee074002, 0x09000000, 0x00280001    ; 07650: global_store_b128 v1, v[18:21], s[2:3] offset:10240
    dd 0xee074002, 0x07000000, 0x00500001    ; 0765c: global_store_b128 v1, v[14:17], s[2:3] offset:20480
    dd 0xee074002, 0x05000000, 0x00780001    ; 07668: global_store_b128 v1, v[10:13], s[2:3] offset:30720
    dd 0xbfc50000    ; 07674: s_wait_xcnt 0x0
    dd 0x8b027e51    ; 07678: s_and_b32 s2, s81, exec_lo
    dd 0xbfa10010    ; 0767c: s_cbranch_scc0 16
    dd 0xf4102080, 0xf8000080    ; 07680: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0xaa84ff4a, 0x00002800    ; 07688: s_mul_u64 s[4:5], s[74:75], 0x2800
    dd 0x84068144    ; 07690: s_lshl_b32 s6, s68, 1
    dd 0xbe870080    ; 07694: s_mov_b32 s7, 0
    dd 0xbf8704b9    ; 07698: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbec90007    ; 0769c: s_mov_b32 s73, s7
    dd 0xbfc70000    ; 076a0: s_wait_kmcnt 0x0
    dd 0xa9820402    ; 076a4: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xa9820602    ; 076a8: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf870009    ; 076ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9824802    ; 076b0: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0xee074002, 0x03000000, 0x00000001    ; 076b4: global_store_b128 v1, v[6:9], s[2:3]
    dd 0xbfc50000    ; 076c0: s_wait_xcnt 0x0
    dd 0x8c025150    ; 076c4: s_or_b32 s2, s80, s81
    dd 0xbf870009    ; 076c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 076cc: s_and_b32 s2, s2, exec_lo
    dd 0xbfa106ae    ; 076d0: s_cbranch_scc0 1710
    dd 0xbfc60000    ; 076d4: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 076d8: s_barrier_signal -1
    dd 0xbfc00000    ; 076dc: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 076e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3634009f    ; 076e4: v_and_b32_e32 v26, 31, v0
    dd 0x7c9800ff, 0x00000100    ; 076e8: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0xbf870002    ; 076f0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0002, 0x02023488    ; 076f4: v_cmp_gt_u32_e64 s2, 8, v26
    dd 0x8b03026a    ; 076fc: s_and_b32 s3, vcc_lo, s2
    dd 0xbf94ffff    ; 07700: s_barrier_wait 0xffff
    dd 0xbe822003    ; 07704: s_and_saveexec_b32 s2, s3
    dd 0xbfa50071    ; 07708: s_cbranch_execz 113
    dd 0x363600ff, 0x000000e0    ; 0770c: v_and_b32_e32 v27, 0xe0, v0
    dd 0xcf452082, 0x001a009f, 0x0a54002a    ; 07714: v_dual_lshlrev_b32 v42, 2, v26 :: v_dual_bitop2_b32 v10, 31, v0 bitop3:0x54
    dd 0xbf870112    ; 07720: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x161636a4    ; 07724: v_mul_u32_u24_e32 v11, 36, v27
    dd 0xd60b000a, 0x04a9490a    ; 07728: v_mad_u32_u24 v10, v10, 36, v42
    dd 0xbf870002    ; 07730: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3850172a    ; 07734: v_or_b32_e32 v40, v42, v11
    dd 0xbf881f9f    ; 07738: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x2b00000a    ; 0773c: ds_load_b32 v43, v10
    dd 0xbf880f83    ; 07744: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8dc0900, 0x0a000028    ; 07748: ds_load_2addr_b32 v[10:11], v40 offset1:9
    dd 0xd8dc1b12, 0x0c000028    ; 07750: ds_load_2addr_b32 v[12:13], v40 offset0:18 offset1:27
    dd 0xd8dc2d24, 0x0e000028    ; 07758: ds_load_2addr_b32 v[14:15], v40 offset0:36 offset1:45
    dd 0xd8dc3f36, 0x10000028    ; 07760: ds_load_2addr_b32 v[16:17], v40 offset0:54 offset1:63
    dd 0xd8dc5148, 0x12000028    ; 07768: ds_load_2addr_b32 v[18:19], v40 offset0:72 offset1:81
    dd 0xd8dc635a, 0x14000028    ; 07770: ds_load_2addr_b32 v[20:21], v40 offset0:90 offset1:99
    dd 0xd8dc756c, 0x16000028    ; 07778: ds_load_2addr_b32 v[22:23], v40 offset0:108 offset1:117
    dd 0xd8dc877e, 0x18000028    ; 07780: ds_load_2addr_b32 v[24:25], v40 offset0:126 offset1:135
    dd 0xd8dc9990, 0x1c000028    ; 07788: ds_load_2addr_b32 v[28:29], v40 offset0:144 offset1:153
    dd 0xd8dcaba2, 0x1e000028    ; 07790: ds_load_2addr_b32 v[30:31], v40 offset0:162 offset1:171
    dd 0xd8dcbdb4, 0x20000028    ; 07798: ds_load_2addr_b32 v[32:33], v40 offset0:180 offset1:189
    dd 0xd8dccfc6, 0x22000028    ; 077a0: ds_load_2addr_b32 v[34:35], v40 offset0:198 offset1:207
    dd 0xd8dce1d8, 0x24000028    ; 077a8: ds_load_2addr_b32 v[36:37], v40 offset0:216 offset1:225
    dd 0xd8dcf3ea, 0x26000028    ; 077b0: ds_load_2addr_b32 v[38:39], v40 offset0:234 offset1:243
    dd 0xd8d80438, 0x2c000028    ; 077b8: ds_load_b32 v44, v40 offset:1080
    dd 0xbf88ff83    ; 077c0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a5050ff, 0x00000200    ; 077c4: v_add_nc_u32_e32 v40, 0x200, v40
    dd 0xbf880f9f    ; 077cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc857c, 0x28000028    ; 077d0: ds_load_2addr_b32 v[40:41], v40 offset0:124 offset1:133
    dd 0xbfc6000f    ; 077d8: s_wait_dscnt 0xf
    dd 0xc9081480, 0x0a0a1680    ; 077dc: v_dual_add_f32 v10, 0, v10 :: v_dual_add_f32 v11, 0, v11
    dd 0xd655001b, 0x03fe551b, 0x00013c80    ; 077e4: v_add3_u32 v27, v27, v42, 0x13c80
    dd 0xbfc6000e    ; 077f0: s_wait_dscnt 0xe
    dd 0xbf8700a2    ; 077f4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908190a, 0x0a0a1b0b    ; 077f8: v_dual_add_f32 v10, v10, v12 :: v_dual_add_f32 v11, v11, v13
    dd 0xbfc6000d    ; 07800: s_wait_dscnt 0xd
    dd 0xc9081d0a, 0x0a0a1f0b    ; 07804: v_dual_add_f32 v10, v10, v14 :: v_dual_add_f32 v11, v11, v15
    dd 0xbfc6000c    ; 0780c: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 07810: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908210a, 0x0a0a230b    ; 07814: v_dual_add_f32 v10, v10, v16 :: v_dual_add_f32 v11, v11, v17
    dd 0xbfc6000b    ; 0781c: s_wait_dscnt 0xb
    dd 0xc908250a, 0x0a0a270b    ; 07820: v_dual_add_f32 v10, v10, v18 :: v_dual_add_f32 v11, v11, v19
    dd 0xbfc6000a    ; 07828: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 0782c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908290a, 0x0a0a2b0b    ; 07830: v_dual_add_f32 v10, v10, v20 :: v_dual_add_f32 v11, v11, v21
    dd 0xbfc60009    ; 07838: s_wait_dscnt 0x9
    dd 0xc9082d0a, 0x0a0a2f0b    ; 0783c: v_dual_add_f32 v10, v10, v22 :: v_dual_add_f32 v11, v11, v23
    dd 0xbfc60008    ; 07844: s_wait_dscnt 0x8
    dd 0xbf8700a1    ; 07848: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908310a, 0x0a0a330b    ; 0784c: v_dual_add_f32 v10, v10, v24 :: v_dual_add_f32 v11, v11, v25
    dd 0xbfc60007    ; 07854: s_wait_dscnt 0x7
    dd 0xc908390a, 0x0a0a3b0b    ; 07858: v_dual_add_f32 v10, v10, v28 :: v_dual_add_f32 v11, v11, v29
    dd 0xbfc60006    ; 07860: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 07864: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083d0a, 0x0a0a3f0b    ; 07868: v_dual_add_f32 v10, v10, v30 :: v_dual_add_f32 v11, v11, v31
    dd 0xbfc60005    ; 07870: s_wait_dscnt 0x5
    dd 0xc908410a, 0x0a0a430b    ; 07874: v_dual_add_f32 v10, v10, v32 :: v_dual_add_f32 v11, v11, v33
    dd 0xbfc60004    ; 0787c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 07880: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908450a, 0x0a0a470b    ; 07884: v_dual_add_f32 v10, v10, v34 :: v_dual_add_f32 v11, v11, v35
    dd 0xbfc60003    ; 0788c: s_wait_dscnt 0x3
    dd 0xc908490a, 0x0a0a4b0b    ; 07890: v_dual_add_f32 v10, v10, v36 :: v_dual_add_f32 v11, v11, v37
    dd 0xbfc60002    ; 07898: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 0789c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084d0a, 0x0a0a4f0b    ; 078a0: v_dual_add_f32 v10, v10, v38 :: v_dual_add_f32 v11, v11, v39
    dd 0xbfc60000    ; 078a8: s_wait_dscnt 0x0
    dd 0xc908510a, 0x0a0a530b    ; 078ac: v_dual_add_f32 v10, v10, v40 :: v_dual_add_f32 v11, v11, v41
    dd 0xbf870091    ; 078b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc908590a, 0x0a0a570b    ; 078b8: v_dual_add_f32 v10, v10, v44 :: v_dual_add_f32 v11, v11, v43
    dd 0x0614170a    ; 078c0: v_add_f32_e32 v10, v10, v11
    dd 0xbf880f9f    ; 078c4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000a1b    ; 078c8: ds_store_b32 v27, v10
    dd 0x8c7e027e    ; 078d0: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 078d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e50    ; 078d8: s_and_b32 s2, s80, exec_lo
    dd 0xbe8c0081    ; 078dc: s_mov_b32 s12, 1
    dd 0xbfa1017f    ; 078e0: s_cbranch_scc0 383
    dd 0x7e0e0500    ; 078e4: v_readfirstlane_b32 s7, v0
    dd 0xbf88ff83    ; 078e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552084, 0x001a008f, 0x1b40001c    ; 078ec: v_dual_lshrrev_b32 v28, 4, v26 :: v_dual_bitop2_b32 v27, 15, v0 bitop3:0x40
    dd 0x363a0083    ; 078f8: v_and_b32_e32 v29, 3, v0
    dd 0xcf212080, 0x00000087, 0x1f40000a    ; 078fc: v_dual_mov_b32 v10, 0 :: v_dual_bitop2_b32 v31, 7, v0 bitop3:0x40
    dd 0xca100080, 0x0b0c0080    ; 07908: v_dual_mov_b32 v11, 0 :: v_dual_mov_b32 v12, 0
    dd 0xca100080, 0x0d0e0080    ; 07910: v_dual_mov_b32 v13, 0 :: v_dual_mov_b32 v14, 0
    dd 0x7e1e0280    ; 07918: v_mov_b32_e32 v15, 0
    dd 0xbe8b0080    ; 0791c: s_mov_b32 s11, 0
    dd 0x7e200280    ; 07920: v_mov_b32_e32 v16, 0
    dd 0x84828244    ; 07924: s_lshl_b64 s[2:3], s[68:69], 2
    dd 0x7e220280    ; 07928: v_mov_b32_e32 v17, 0
    dd 0xbe8900ff, 0x00014000    ; 0792c: s_mov_b32 s9, 0x14000
    dd 0x7e240280    ; 07934: v_mov_b32_e32 v18, 0
    dd 0xbe880098    ; 07938: s_mov_b32 s8, 24
    dd 0x7e260280    ; 0793c: v_mov_b32_e32 v19, 0
    dd 0xbe8600ff, 0x00180000    ; 07940: s_mov_b32 s6, 0x180000
    dd 0x7e280280    ; 07948: v_mov_b32_e32 v20, 0
    dd 0xbe8500ff, 0x00800000    ; 0794c: s_mov_b32 s5, 0x800000
    dd 0x7e2a0280    ; 07954: v_mov_b32_e32 v21, 0
    dd 0xbe8400ff, 0x07100000    ; 07958: s_mov_b32 s4, 0x7100000
    dd 0x7e2c0280    ; 07960: v_mov_b32_e32 v22, 0
    dd 0x850d8507    ; 07964: s_lshr_b32 s13, s7, 5
    dd 0x7e2e0280    ; 07968: v_mov_b32_e32 v23, 0
    dd 0x850a8607    ; 0796c: s_lshr_b32 s10, s7, 6
    dd 0x7e300280    ; 07970: v_mov_b32_e32 v24, 0
    dd 0x84078507    ; 07974: s_lshl_b32 s7, s7, 5
    dd 0x7e320280    ; 07978: v_mov_b32_e32 v25, 0
    dd 0x9610ff0d, 0x00001b00    ; 0797c: s_mul_i32 s16, s13, 0x1b00
    dd 0x163a3aff, 0x00001020    ; 07984: v_mul_u32_u24_e32 v29, 0x1020, v29
    dd 0xaa8eff0a, 0x00005000    ; 0798c: s_mul_u64 s[14:15], s[10:11], 0x5000
    dd 0x30403883    ; 07994: v_lshlrev_b32_e32 v32, 3, v28
    dd 0x8b0aff07, 0x00000400    ; 07998: s_and_b32 s10, s7, 0x400
    dd 0x163c36ff, 0x00000090    ; 079a0: v_mul_u32_u24_e32 v30, 0x90, v27
    dd 0x8111ff10, 0x00006480    ; 079a8: s_add_co_i32 s17, s16, 0x6480
    dd 0x163e3eff, 0x00000090    ; 079b0: v_mul_u32_u24_e32 v31, 0x90, v31
    dd 0xa98e0e46    ; 079b8: s_add_nc_u64 s[14:15], s[70:71], s[14:15]
    dd 0xd657001d, 0x0475211a    ; 079bc: v_and_or_b32 v29, v26, 16, v29
    dd 0xa982020e    ; 079c4: s_add_nc_u64 s[2:3], s[14:15], s[2:3]
    dd 0x30404082    ; 079c8: v_lshlrev_b32_e32 v32, 2, v32
    dd 0xa9820a02    ; 079cc: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0xbe92000b    ; 079d0: s_mov_b32 s18, s11
    dd 0xd646001d, 0x0475120d    ; 079d4: v_lshl_add_u32 v29, s13, 9, v29
    dd 0xbe8a00ff, 0x00010000    ; 079dc: s_mov_b32 s10, 0x10000
    dd 0xbf870001    ; 079e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7e42031d    ; 079e8: v_mov_b32_e32 v33, v29
    dd 0xbfa00007    ; 079ec: s_branch 7
    dd 0x81128112    ; 079f0: s_add_co_i32 s18, s18, 1
    dd 0xa982ff02, 0x00000080    ; 079f4: s_add_nc_u64 s[2:3], s[2:3], 0x80
    dd 0xbf88ff93    ; 079fc: s_wait_alu depctr_vm_vsrc(4)
    dd 0x4a4242c0    ; 07a00: v_add_nc_u32_e32 v33, 64, v33
    dd 0xbf068712    ; 07a04: s_cmp_eq_u32 s18, 7
    dd 0xbfa2008d    ; 07a08: s_cbranch_scc1 141
    dd 0xbfcb0001    ; 07a0c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 07a10: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x22000021    ; 07a14: ds_load_b128 v[34:37], v33 offset:9216
    dd 0x8b078112    ; 07a1c: s_and_b32 s7, s18, 1
    dd 0xbf870499    ; 07a20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xb8070d80    ; 07a24: s_mulk_i32 s7, 0xd80
    dd 0x810d0710    ; 07a28: s_add_co_i32 s13, s16, s7
    dd 0xbf88ff8f    ; 07a2c: s_wait_alu depctr_vm_vsrc(3)
    dd 0xd655003a, 0x04823c0d    ; 07a30: v_add3_u32 v58, s13, v30, v32
    dd 0xbf88ff87    ; 07a38: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd655003b, 0x04823e0d    ; 07a3c: v_add3_u32 v59, s13, v31, v32
    dd 0xbf881f9f    ; 07a44: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6480, 0x2600003a    ; 07a48: ds_load_b128 v[38:41], v58 offset:25728
    dd 0xdbfc6490, 0x2a00003a    ; 07a50: ds_load_b128 v[42:45], v58 offset:25744
    dd 0xbf880f9f    ; 07a58: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2e00003b    ; 07a5c: ds_load_b128 v[46:49], v59 offset:28032
    dd 0xdbfc6d90, 0x3200003b    ; 07a64: ds_load_b128 v[50:53], v59 offset:28048
    dd 0xbe8d00ff, 0xffff0000    ; 07a6c: s_mov_b32 s13, 0xffff0000
    dd 0xbfc60004    ; 07a74: s_wait_dscnt 0x4
    dd 0xcf452090, 0x0022000d, 0x37402236    ; 07a78: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s13, v34 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 07a84: s_mov_b32 s13, 0xffff0000
    dd 0xbf8704a9    ; 07a8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0023000d, 0x23402322    ; 07a90: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s13, v35 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 07a9c: s_mov_b32 s13, 0xffff0000
    dd 0xcf452090, 0x0024000d, 0x39402438    ; 07aa4: v_dual_lshlrev_b32 v56, 16, v36 :: v_dual_bitop2_b32 v57, s13, v36 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 07ab0: s_mov_b32 s13, 0xffff0000
    dd 0xbf870159    ; 07ab8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0025000d, 0x25402524    ; 07abc: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s13, v37 bitop3:0x40
    dd 0xbfc60003    ; 07ac8: s_wait_dscnt 0x3
    dd 0xcc5d0012, 0x1c4a4d36    ; 07acc: v_wmma_f32_16x16x4_f32 v[18:25], v[54:55], v[38:39], v[18:25]
    dd 0xbfc60001    ; 07ad4: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5d36    ; 07ad8: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[46:47], v[10:17]
    dd 0xcc5d0012, 0x1c4a5122    ; 07ae0: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[40:41], v[18:25]
    dd 0xbf870112    ; 07ae8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6122    ; 07aec: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xcc5d0012, 0x1c4a5538    ; 07af4: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[42:43], v[18:25]
    dd 0xbfc60000    ; 07afc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 07b00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6538    ; 07b04: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a5924    ; 07b0c: v_wmma_f32_16x16x4_f32 v[18:25], v[36:37], v[44:45], v[18:25]
    dd 0xbf870002    ; 07b14: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6924    ; 07b18: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[52:53], v[10:17]
    dd 0xbf880f9f    ; 07b20: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2420, 0x22000021    ; 07b24: ds_load_b128 v[34:37], v33 offset:9248
    dd 0xdbfc64c0, 0x2600003a    ; 07b2c: ds_load_b128 v[38:41], v58 offset:25792
    dd 0xdbfc64d0, 0x2a00003a    ; 07b34: ds_load_b128 v[42:45], v58 offset:25808
    dd 0xdbfc6dc0, 0x2e00003b    ; 07b3c: ds_load_b128 v[46:49], v59 offset:28096
    dd 0xdbfc6dd0, 0x3200003b    ; 07b44: ds_load_b128 v[50:53], v59 offset:28112
    dd 0xbe8d00ff, 0xffff0000    ; 07b4c: s_mov_b32 s13, 0xffff0000
    dd 0xbfc60004    ; 07b54: s_wait_dscnt 0x4
    dd 0xcf452090, 0x0022000d, 0x37402236    ; 07b58: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s13, v34 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 07b64: s_mov_b32 s13, 0xffff0000
    dd 0xbf8704a9    ; 07b6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0023000d, 0x23402322    ; 07b70: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s13, v35 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 07b7c: s_mov_b32 s13, 0xffff0000
    dd 0xcf452090, 0x0024000d, 0x39402438    ; 07b84: v_dual_lshlrev_b32 v56, 16, v36 :: v_dual_bitop2_b32 v57, s13, v36 bitop3:0x40
    dd 0xbfc60003    ; 07b90: s_wait_dscnt 0x3
    dd 0xcc5d0012, 0x1c4a4d36    ; 07b94: v_wmma_f32_16x16x4_f32 v[18:25], v[54:55], v[38:39], v[18:25]
    dd 0xbfc60001    ; 07b9c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5d36    ; 07ba0: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[46:47], v[10:17]
    dd 0xbe8d00ff, 0xffff0000    ; 07ba8: s_mov_b32 s13, 0xffff0000
    dd 0xbf870199    ; 07bb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x0025000d, 0x25402524    ; 07bb4: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s13, v37 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a5122    ; 07bc0: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[40:41], v[18:25]
    dd 0xbf870113    ; 07bc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6122    ; 07bcc: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xcc5d0012, 0x1c4a5538    ; 07bd4: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[42:43], v[18:25]
    dd 0xbfc60000    ; 07bdc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 07be0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6538    ; 07be4: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a5924    ; 07bec: v_wmma_f32_16x16x4_f32 v[18:25], v[36:37], v[44:45], v[18:25]
    dd 0xbf870002    ; 07bf4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6924    ; 07bf8: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[52:53], v[10:17]
    dd 0xbf068612    ; 07c00: s_cmp_eq_u32 s18, 6
    dd 0xbfa2ff7a    ; 07c04: s_cbranch_scc1 65402
    dd 0xbfc60000    ; 07c08: s_wait_dscnt 0x0
    dd 0x810d0711    ; 07c0c: s_add_co_i32 s13, s17, s7
    dd 0xa98eff02, 0x00000100    ; 07c10: s_add_nc_u64 s[14:15], s[2:3], 0x100
    dd 0xbe870005    ; 07c18: s_mov_b32 s7, s5
    dd 0x8b0fff0f, 0x01ffffff    ; 07c1c: s_and_b32 s15, s15, 0x1ffffff
    dd 0xbf870499    ; 07c24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8f129f    ; 07c28: s_bitset1_b32 s15, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 07c2c: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 07c38: v_nop
    dd 0xbfa0ff6c    ; 07c3c: s_branch 65388
    dd 0xbfcb0000    ; 07c40: s_wait_tensorcnt 0x0
    dd 0xd60b001e, 0x0041ff1b, 0x00000090    ; 07c44: v_mad_u32_u24 v30, v27, 0x90, s16
    dd 0xd655001f, 0x04823e10    ; 07c50: v_add3_u32 v31, s16, v31, v32
    dd 0xbf883f9f    ; 07c58: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc25c0, 0x2200001d    ; 07c5c: ds_load_b128 v[34:37], v29 offset:9664
    dd 0x4a70411e    ; 07c64: v_add_nc_u32_e32 v56, v30, v32
    dd 0xbf881f9f    ; 07c68: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc7b00, 0x2600001f    ; 07c6c: ds_load_b128 v[38:41], v31 offset:31488
    dd 0xdbfc7b10, 0x2a00001f    ; 07c74: ds_load_b128 v[42:45], v31 offset:31504
    dd 0xbf880f9f    ; 07c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc7200, 0x2e000038    ; 07c80: ds_load_b128 v[46:49], v56 offset:29184
    dd 0xdbfc7210, 0x32000038    ; 07c88: ds_load_b128 v[50:53], v56 offset:29200
    dd 0xbe8200ff, 0xffff0000    ; 07c90: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60004    ; 07c98: s_wait_dscnt 0x4
    dd 0xcf452090, 0x00220002, 0x21402220    ; 07c9c: v_dual_lshlrev_b32 v32, 16, v34 :: v_dual_bitop2_b32 v33, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07ca8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 07cb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 07cb4: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07cc0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00240002, 0x37402436    ; 07cc8: v_dual_lshlrev_b32 v54, 16, v36 :: v_dual_bitop2_b32 v55, s2, v36 bitop3:0x40
    dd 0xbfc60003    ; 07cd4: s_wait_dscnt 0x3
    dd 0xcc5d000a, 0x1c2a4d20    ; 07cd8: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[38:39], v[10:17]
    dd 0xbfc60001    ; 07ce0: s_wait_dscnt 0x1
    dd 0xcc5d0012, 0x1c4a5d20    ; 07ce4: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[46:47], v[18:25]
    dd 0xbe8200ff, 0xffff0000    ; 07cec: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 07cf4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00250002, 0x21402520    ; 07cf8: v_dual_lshlrev_b32 v32, 16, v37 :: v_dual_bitop2_b32 v33, s2, v37 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 07d04: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 07d0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0012, 0x1c4a6122    ; 07d10: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[48:49], v[18:25]
    dd 0xcc5d000a, 0x1c2a5536    ; 07d18: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[42:43], v[10:17]
    dd 0xbfc60000    ; 07d20: s_wait_dscnt 0x0
    dd 0xbf870112    ; 07d24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0012, 0x1c4a6536    ; 07d28: v_wmma_f32_16x16x4_f32 v[18:25], v[54:55], v[50:51], v[18:25]
    dd 0xcc5d000a, 0x1c2a5920    ; 07d30: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[44:45], v[10:17]
    dd 0xbf870002    ; 07d38: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0012, 0x1c4a6920    ; 07d3c: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[52:53], v[18:25]
    dd 0xbf880f9f    ; 07d44: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25e0, 0x2000001d    ; 07d48: ds_load_b128 v[32:35], v29 offset:9696
    dd 0xdbfc7240, 0x24000038    ; 07d50: ds_load_b128 v[36:39], v56 offset:29248
    dd 0xdbfc7250, 0x28000038    ; 07d58: ds_load_b128 v[40:43], v56 offset:29264
    dd 0xdbfc7b40, 0x2c00001f    ; 07d60: ds_load_b128 v[44:47], v31 offset:31552
    dd 0xdbfc7b50, 0x3000001f    ; 07d68: ds_load_b128 v[48:51], v31 offset:31568
    dd 0xbe8200ff, 0xffff0000    ; 07d70: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60004    ; 07d78: s_wait_dscnt 0x4
    dd 0xcf452090, 0x00200002, 0x35402034    ; 07d7c: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07d88: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 07d90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210002, 0x21402120    ; 07d94: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07da0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x37402236    ; 07da8: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s2, v34 bitop3:0x40
    dd 0xbfc60003    ; 07db4: s_wait_dscnt 0x3
    dd 0xcc5d0012, 0x1c4a4934    ; 07db8: v_wmma_f32_16x16x4_f32 v[18:25], v[52:53], v[36:37], v[18:25]
    dd 0xbfc60001    ; 07dc0: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a5934    ; 07dc4: v_wmma_f32_16x16x4_f32 v[10:17], v[52:53], v[44:45], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 07dcc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 07dd4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 07dd8: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 07de4: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 07dec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d20    ; 07df0: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[46:47], v[10:17]
    dd 0xcc5d0012, 0x1c4a5136    ; 07df8: v_wmma_f32_16x16x4_f32 v[18:25], v[54:55], v[40:41], v[18:25]
    dd 0xbfc60000    ; 07e00: s_wait_dscnt 0x0
    dd 0xbf870112    ; 07e04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6136    ; 07e08: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[48:49], v[10:17]
    dd 0xcc5d0012, 0x1c4a5522    ; 07e10: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[42:43], v[18:25]
    dd 0xbf870002    ; 07e18: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6522    ; 07e1c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[50:51], v[10:17]
    dd 0xbfc60000    ; 07e24: s_wait_dscnt 0x0
    dd 0xbe82007e    ; 07e28: s_mov_b32 s2, exec_lo
    dd 0x7d943880    ; 07e2c: v_cmpx_eq_u32_e32 0, v28
    dd 0xbfa5002a    ; 07e30: s_cbranch_execz 42
    dd 0x301c3687    ; 07e34: v_lshlrev_b32_e32 v14, 7, v27
    dd 0x7c923687    ; 07e38: v_cmp_lt_u32_e32 vcc_lo, 7, v27
    dd 0xbf8704c2    ; 07e3c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0x4c1e1d1e    ; 07e40: v_sub_nc_u32_e32 v15, v30, v14
    dd 0xbf880f9f    ; 07e44: s_wait_alu depctr_va_vdst(0)
    dd 0xd8346480, 0x0000120f    ; 07e48: ds_store_b32 v15, v18 offset:25728
    dd 0xbe83206a    ; 07e50: s_and_saveexec_b32 s3, vcc_lo
    dd 0x8d03037e    ; 07e54: s_xor_b32 s3, exec_lo, s3
    dd 0xbf870009    ; 07e58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe832203    ; 07e5c: s_or_saveexec_b32 s3, s3
    dd 0x4c361c80    ; 07e60: v_sub_nc_u32_e32 v27, 0, v14
    dd 0x8d7e037e    ; 07e64: s_xor_b32 exec_lo, exec_lo, s3
    dd 0xbf870001    ; 07e68: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4a1c371e    ; 07e6c: v_add_nc_u32_e32 v14, v30, v27
    dd 0xbf880f9f    ; 07e70: s_wait_alu depctr_va_vdst(0)
    dd 0xd9346580, 0x00000a0e    ; 07e74: ds_store_b64 v14, v[10:11] offset:25984
    dd 0x8c7e037e    ; 07e7c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbf88ff83    ; 07e80: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd655000a, 0x03fe371e, 0x00006484    ; 07e84: v_add3_u32 v10, v30, v27, 0x6484
    dd 0xbf880f9f    ; 07e90: s_wait_alu depctr_va_vdst(0)
    dd 0xd8380100, 0x0014130a    ; 07e94: ds_store_2addr_b32 v10, v19, v20 offset1:1
    dd 0xbe83206a    ; 07e9c: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbf870009    ; 07ea0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d03037e    ; 07ea4: s_xor_b32 s3, exec_lo, s3
    dd 0x4a24371e    ; 07ea8: v_add_nc_u32_e32 v18, v30, v27
    dd 0xbf880f9f    ; 07eac: s_wait_alu depctr_va_vdst(0)
    dd 0xd834648c, 0x00001512    ; 07eb0: ds_store_b32 v18, v21 offset:25740
    dd 0xbe833003    ; 07eb8: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50007    ; 07ebc: s_cbranch_execz 7
    dd 0xbf88ff83    ; 07ec0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a14371e    ; 07ec4: v_add_nc_u32_e32 v10, v30, v27
    dd 0xbf880f9f    ; 07ec8: s_wait_alu depctr_va_vdst(0)
    dd 0xd834648c, 0x0000150a    ; 07ecc: ds_store_b32 v10, v21 offset:25740
    dd 0xd9346588, 0x00000c0a    ; 07ed4: ds_store_b64 v10, v[12:13] offset:25992
    dd 0x8c7e027e    ; 07edc: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 07ee0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07ee4: s_barrier_signal -1
    dd 0xbf94ffff    ; 07ee8: s_barrier_wait 0xffff
    dd 0xbe82007e    ; 07eec: s_mov_b32 s2, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 07ef0: v_cmpx_gt_u32_e32 0x68, v0
    dd 0x8d02027e    ; 07ef8: s_xor_b32 s2, exec_lo, s2
    dd 0xbfa5009b    ; 07efc: s_cbranch_execz 155
    dd 0xbf88ff83    ; 07f00: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd705000a, 0x0201ff00, 0x0000004f    ; 07f04: v_mul_lo_u16 v10.l, v0.l, 0x4f
    dd 0xbf870091    ; 07f10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd739000a, 0x0202148b    ; 07f14: v_lshrrev_b16 v10.l, 11, v10.l
    dd 0x7e16d70a    ; 07f1c: v_cvt_u32_u16_e32 v11, v10.l
    dd 0xd705000a, 0x0201350a    ; 07f20: v_mul_lo_u16 v10.l, v10.l, 26
    dd 0xbf870091    ; 07f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd704000a, 0x02021500    ; 07f2c: v_sub_nc_u16 v10.l, v0.l, v10.l
    dd 0xd762400a, 0x0201ff0a, 0x000000ff    ; 07f34: v_and_b16 v10.h, v10.l, 0xff op_sel:[0,0,1]
    dd 0xbf870001    ; 07f40: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361a14ff, 0x000000ff    ; 07f44: v_and_b32_e32 v13, 0xff, v10
    dd 0xbe83007e    ; 07f4c: s_mov_b32 s3, exec_lo
    dd 0x7d731497    ; 07f50: v_cmpx_lt_u16_e32 23, v10.h
    dd 0x8d03037e    ; 07f54: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa5002f    ; 07f58: s_cbranch_execz 47
    dd 0x30181683    ; 07f5c: v_lshlrev_b32_e32 v12, 3, v11
    dd 0xbf870091    ; 07f60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd646000c, 0x0431050d    ; 07f64: v_lshl_add_u32 v12, v13, 2, v12
    dd 0x4a2418ff, 0x00013c80    ; 07f6c: v_add_nc_u32_e32 v18, 0x13c80, v12
    dd 0x4a2018ff, 0x00013c20    ; 07f74: v_add_nc_u32_e32 v16, 0x13c20, v12
    dd 0x4a2218ff, 0x00013c40    ; 07f7c: v_add_nc_u32_e32 v17, 0x13c40, v12
    dd 0x4a1818ff, 0x00013c60    ; 07f84: v_add_nc_u32_e32 v12, 0x13c60, v12
    dd 0xbf883f9f    ; 07f8c: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0800, 0x0e000012    ; 07f90: ds_load_2addr_b32 v[14:15], v18 offset1:8
    dd 0xbf882f9f    ; 07f98: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d80000, 0x13000010    ; 07f9c: ds_load_b32 v19, v16
    dd 0xbf881f9f    ; 07fa4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x14000011    ; 07fa8: ds_load_b32 v20, v17
    dd 0xbf880f9f    ; 07fb0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x0c00000c    ; 07fb4: ds_load_b32 v12, v12
    dd 0xbf88ff87    ; 07fbc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8dc1810, 0x10000012    ; 07fc0: ds_load_2addr_b32 v[16:17], v18 offset0:16 offset1:24
    dd 0xbf88ff83    ; 07fc8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d80080, 0x12000012    ; 07fcc: ds_load_b32 v18, v18 offset:128
    dd 0xbfc60004    ; 07fd4: s_wait_dscnt 0x4
    dd 0x06262680    ; 07fd8: v_add_f32_e32 v19, 0, v19
    dd 0xbfc60003    ; 07fdc: s_wait_dscnt 0x3
    dd 0xbf8700a1    ; 07fe0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06262913    ; 07fe4: v_add_f32_e32 v19, v19, v20
    dd 0xbfc60002    ; 07fe8: s_wait_dscnt 0x2
    dd 0x06181913    ; 07fec: v_add_f32_e32 v12, v19, v12
    dd 0xbf870091    ; 07ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06181d0c    ; 07ff4: v_add_f32_e32 v12, v12, v14
    dd 0x06181f0c    ; 07ff8: v_add_f32_e32 v12, v12, v15
    dd 0xbfc60001    ; 07ffc: s_wait_dscnt 0x1
    dd 0xbf870091    ; 08000: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0618210c    ; 08004: v_add_f32_e32 v12, v12, v16
    dd 0x0618230c    ; 08008: v_add_f32_e32 v12, v12, v17
    dd 0xbfc60000    ; 0800c: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08010: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0618250c    ; 08014: v_add_f32_e32 v12, v12, v18
    dd 0xbe833003    ; 08018: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50029    ; 0801c: s_cbranch_execz 41
    dd 0xf4102100, 0xf8000060    ; 08020: s_load_b64 s[4:5], s[0:1], 0x60 nv
    dd 0xbfc70000    ; 08028: s_wait_kmcnt 0x0
    dd 0xbf108004    ; 0802c: s_cmp_eq_u64 s[4:5], 0
    dd 0xbfa20023    ; 08030: s_cbranch_scc1 35
    dd 0x30181682    ; 08034: v_lshlrev_b32_e32 v12, 2, v11
    dd 0xbf870091    ; 08038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd646000c, 0x0431090d    ; 0803c: v_lshl_add_u32 v12, v13, 4, v12
    dd 0x4a1a18ff, 0x00006480    ; 08044: v_add_nc_u32_e32 v13, 0x6480, v12
    dd 0xbf88ff83    ; 0804c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a2418ff, 0x00000080    ; 08050: v_add_nc_u32_e32 v18, 0x80, v12
    dd 0xbf880f9f    ; 08058: s_wait_alu depctr_va_vdst(0)
    dd 0xd8e0bda2, 0x0c00000d    ; 0805c: ds_load_2addr_stride64_b32 v[12:13], v13 offset0:162 offset1:189
    dd 0xd8e07f64, 0x0e000012    ; 08064: ds_load_2addr_stride64_b32 v[14:15], v18 offset0:100 offset1:127
    dd 0xd8e0b59a, 0x10000012    ; 0806c: ds_load_2addr_stride64_b32 v[16:17], v18 offset0:154 offset1:181
    dd 0xbf88ff83    ; 08074: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8e0ebd0, 0x12000012    ; 08078: ds_load_2addr_stride64_b32 v[18:19], v18 offset0:208 offset1:235
    dd 0xbfc60002    ; 08080: s_wait_dscnt 0x2
    dd 0x061c1c80    ; 08084: v_add_f32_e32 v14, 0, v14
    dd 0xbf8700a1    ; 08088: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061c1f0e    ; 0808c: v_add_f32_e32 v14, v14, v15
    dd 0xbfc60001    ; 08090: s_wait_dscnt 0x1
    dd 0x061c210e    ; 08094: v_add_f32_e32 v14, v14, v16
    dd 0xbf8700a1    ; 08098: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061c230e    ; 0809c: v_add_f32_e32 v14, v14, v17
    dd 0xbfc60000    ; 080a0: s_wait_dscnt 0x0
    dd 0x061c250e    ; 080a4: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 080a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c270e    ; 080ac: v_add_f32_e32 v14, v14, v19
    dd 0x0618190e    ; 080b0: v_add_f32_e32 v12, v14, v12
    dd 0xbf870001    ; 080b4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x06181b0c    ; 080b8: v_add_f32_e32 v12, v12, v13
    dd 0xbfa00001    ; 080bc: s_branch 1
    dd 0x7e180280    ; 080c0: v_mov_b32_e32 v12, 0
    dd 0x8c7e037e    ; 080c4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xf41000c0, 0xf80000bc    ; 080c8: s_load_b32 s3, s[0:1], 0xbc nv
    dd 0x4a161621    ; 080d0: v_add_nc_u32_e32 v11, s33, v11
    dd 0xbe84007e    ; 080d4: s_mov_b32 s4, exec_lo
    dd 0xbfc70000    ; 080d8: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 080dc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d881603    ; 080e0: v_cmpx_gt_i32_e32 s3, v11
    dd 0xbfa5001f    ; 080e4: s_cbranch_execz 31
    dd 0xf4102180, 0xf8000088    ; 080e8: s_load_b64 s[6:7], s[0:1], 0x88 nv
    dd 0xbe8500ff, 0x000000ff    ; 080f0: s_mov_b32 s5, 0xff
    dd 0xbf8704b9    ; 080f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x0d400a0f    ; 080fc: v_dual_mov_b32 v15, 0 :: v_dual_bitop2_b32 v13, s5, v10 bitop3:0x40
    dd 0x7c9a18c1    ; 08108: v_cmp_ne_u32_e32 vcc_lo, -1, v12
    dd 0xbea30080    ; 0810c: s_mov_b32 s35, 0
    dd 0xd6fa000a, 0x0089150b    ; 08110: v_mad_nc_u64_u32 v[10:11], v11, 10, s[34:35]
    dd 0xbe8500ff, 0x7fc00000    ; 08118: s_mov_b32 s5, 0x7fc00000
    dd 0xbf870129    ; 08120: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xcf449082, 0x000d0005, 0x106a0c0e    ; 08124: v_dual_lshlrev_b32 v14, 2, v13 :: v_dual_cndmask_b32 v16, s5, v12, vcc_lo
    dd 0xbfc70000    ; 08130: s_wait_kmcnt 0x0
    dd 0xd6fa000c, 0x0019ff0a, 0x00000068    ; 08134: v_mad_nc_u64_u32 v[12:13], v10, 0x68, s[6:7]
    dd 0xbf870091    ; 08140: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b000d, 0x0435ff0b, 0x00000068    ; 08144: v_mad_u32_u24 v13, v11, 0x68, v13
    dd 0x50141d0c    ; 08150: v_add_nc_u64_e32 v[10:11], v[12:13], v[14:15]
    dd 0xbf880f9f    ; 08154: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x08080000, 0x0000000a    ; 08158: global_store_b32 v[10:11], v16, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08164: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08168: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe822202    ; 0816c: s_or_saveexec_b32 s2, s2
    dd 0x7e1c0203    ; 08170: v_mov_b32_e32 v14, s3
    dd 0x8d7e027e    ; 08174: s_xor_b32 exec_lo, exec_lo, s2
    dd 0xbfa50004    ; 08178: s_cbranch_execz 4
    dd 0xf41000c0, 0xf80000bc    ; 0817c: s_load_b32 s3, s[0:1], 0xbc nv
    dd 0xbfc70000    ; 08184: s_wait_kmcnt 0x0
    dd 0x7e1c0203    ; 08188: v_mov_b32_e32 v14, s3
    dd 0x8c7e027e    ; 0818c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 08190: s_wait_storecnt 0x0
    dd 0xbf068080    ; 08194: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 08198: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0819c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 081a0: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 081a4: s_barrier_signal -3
    dd 0xbf94fffd    ; 081a8: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 081ac: global_inv scope:SCOPE_SE
    dd 0x7e040500    ; 081b8: v_readfirstlane_b32 s2, v0
    dd 0xbf88ff83    ; 081bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x10100080    ; 081c0: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xcf208080, 0x00000080, 0x0d00000f    ; 081c8: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v13, 0
    dd 0xcf208080, 0x00000080, 0x0a00000c    ; 081d4: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v10, 0
    dd 0x7e160280    ; 081e0: v_mov_b32_e32 v11, 0
    dd 0x85028602    ; 081e4: s_lshr_b32 s2, s2, 6
    dd 0xbf870009    ; 081e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81022102    ; 081ec: s_add_co_i32 s2, s2, s33
    dd 0xbe86007e    ; 081f0: s_mov_b32 s6, exec_lo
    dd 0x7d821c02    ; 081f4: v_cmpx_lt_i32_e32 s2, v14
    dd 0xbfa500d5    ; 081f8: s_cbranch_execz 213
    dd 0xbf850001    ; 081fc: s_clause 0x1
    dd 0xf4102100, 0xf8000060    ; 08200: s_load_b64 s[4:5], s[0:1], 0x60 nv
    dd 0xf4102200, 0xf8000088    ; 08208: s_load_b64 s[8:9], s[0:1], 0x88 nv
    dd 0xbe830080    ; 08210: s_mov_b32 s3, 0
    dd 0x7e0e0500    ; 08214: v_readfirstlane_b32 s7, v0
    dd 0xaa8aff02, 0x00000410    ; 08218: s_mul_u64 s[10:11], s[2:3], 0x410
    dd 0x85028607    ; 08220: s_lshr_b32 s2, s7, 6
    dd 0xbfc70000    ; 08224: s_wait_kmcnt 0x0
    dd 0xbf108004    ; 08228: s_cmp_eq_u64 s[4:5], 0
    dd 0xa9840a08    ; 0822c: s_add_nc_u64 s[4:5], s[8:9], s[10:11]
    dd 0x980880c1    ; 08230: s_cselect_b32 s8, -1, 0
    dd 0xbe900022    ; 08234: s_mov_b32 s16, s34
    dd 0xbf078922    ; 08238: s_cmp_lg_u32 s34, 9
    dd 0x980980c1    ; 0823c: s_cselect_b32 s9, -1, 0
    dd 0xbf870009    ; 08240: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c080809    ; 08244: s_or_b32 s8, s9, s8
    dd 0xbf0d8507    ; 08248: s_bitcmp1_b32 s7, 5
    dd 0x980780c1    ; 0824c: s_cselect_b32 s7, -1, 0
    dd 0x81022102    ; 08250: s_add_co_i32 s2, s2, s33
    dd 0x8c070708    ; 08254: s_or_b32 s7, s8, s7
    dd 0x7c9c1c02    ; 08258: v_cmp_ge_u32_e32 vcc_lo, s2, v14
    dd 0x8c026a07    ; 0825c: s_or_b32 s2, s7, vcc_lo
    dd 0xbf870499    ; 08260: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe872002    ; 08264: s_and_saveexec_b32 s7, s2
    dd 0x8d02077e    ; 08268: s_xor_b32 s2, exec_lo, s7
    dd 0xbfa5002e    ; 0826c: s_cbranch_execz 46
    dd 0x7e140280    ; 08270: v_mov_b32_e32 v10, 0
    dd 0xbe83007e    ; 08274: s_mov_b32 s3, exec_lo
    dd 0x7d98348a    ; 08278: v_cmpx_gt_u32_e32 10, v26
    dd 0xbfa50005    ; 0827c: s_cbranch_execz 5
    dd 0x1614349a    ; 08280: v_mul_u32_u24_e32 v10, 26, v26
    dd 0xbf880f9f    ; 08284: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x0009000a, 0x0000640a    ; 08288: global_load_b32 v10, v10, s[4:5] offset:100 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08294: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08298: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 0829c: s_wait_loadcnt 0x0
    dd 0xd7600003, 0x0201010a    ; 082a0: v_readlane_b32 s3, v10, 0
    dd 0xd7600007, 0x0201030a    ; 082a8: v_readlane_b32 s7, v10, 1
    dd 0xd7600008, 0x0201050a    ; 082b0: v_readlane_b32 s8, v10, 2
    dd 0xd7600009, 0x0201070a    ; 082b8: v_readlane_b32 s9, v10, 3
    dd 0xd760000a, 0x0201090a    ; 082c0: v_readlane_b32 s10, v10, 4
    dd 0xa0038003    ; 082c8: s_add_f32 s3, s3, 0
    dd 0xd760000b, 0x02010b0a    ; 082cc: v_readlane_b32 s11, v10, 5
    dd 0xd760000c, 0x02010d0a    ; 082d4: v_readlane_b32 s12, v10, 6
    dd 0xd760000d, 0x02010f0a    ; 082dc: v_readlane_b32 s13, v10, 7
    dd 0xa0030703    ; 082e4: s_add_f32 s3, s3, s7
    dd 0xd7600007, 0x0201110a    ; 082e8: v_readlane_b32 s7, v10, 8
    dd 0xd760000e, 0x0201130a    ; 082f0: v_readlane_b32 s14, v10, 9
    dd 0xbf870599    ; 082f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030803    ; 082fc: s_add_f32 s3, s3, s8
    dd 0xa0030903    ; 08300: s_add_f32 s3, s3, s9
    dd 0xbf87059b    ; 08304: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030a03    ; 08308: s_add_f32 s3, s3, s10
    dd 0xa0030b03    ; 0830c: s_add_f32 s3, s3, s11
    dd 0xbf87059b    ; 08310: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030c03    ; 08314: s_add_f32 s3, s3, s12
    dd 0xa0030d03    ; 08318: s_add_f32 s3, s3, s13
    dd 0xbf87059b    ; 0831c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030703    ; 08320: s_add_f32 s3, s3, s7
    dd 0xa0030e03    ; 08324: s_add_f32 s3, s3, s14
    dd 0xbe872202    ; 08328: s_or_saveexec_b32 s7, s2
    dd 0xbf88ff83    ; 0832c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x0b0a0080    ; 08330: v_dual_mov_b32 v11, 0 :: v_dual_mov_b32 v10, 0
    dd 0xca100080, 0x0c0c0080    ; 08338: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0f100080    ; 08340: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v16, 0
    dd 0x7e220203    ; 08348: v_mov_b32_e32 v17, s3
    dd 0x8d7e077e    ; 0834c: s_xor_b32 exec_lo, exec_lo, s7
    dd 0xbfa5007d    ; 08350: s_cbranch_execz 125
    dd 0xd701030a, 0x0201211a    ; 08354: v_sub_co_u32 v10, s3, v26, 16
    dd 0x4a163488    ; 0835c: v_add_nc_u32_e32 v11, 8, v26
    dd 0xd44c0002, 0x02023498    ; 08360: v_cmp_gt_u32_e64 s2, 24, v26
    dd 0x7c98349a    ; 08368: v_cmp_gt_u32_e32 vcc_lo, 26, v26
    dd 0xca100080, 0x10100080    ; 0836c: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v17, 0
    dd 0xca100080, 0x12120080    ; 08374: v_dual_mov_b32 v18, 0 :: v_dual_mov_b32 v19, 0
    dd 0xca100080, 0x14140080    ; 0837c: v_dual_mov_b32 v20, 0 :: v_dual_mov_b32 v21, 0
    dd 0xca100080, 0x16160080    ; 08384: v_dual_mov_b32 v22, 0 :: v_dual_mov_b32 v23, 0
    dd 0xca100080, 0x180c0080    ; 0838c: v_dual_mov_b32 v24, 0 :: v_dual_mov_b32 v13, 0
    dd 0xcf209080, 0x0000011a, 0x0a020a19    ; 08394: v_dual_mov_b32 v25, 0 :: v_dual_cndmask_b32 v10, v26, v10, s2
    dd 0xbf870001    ; 083a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd501000a, 0x000e170a    ; 083a4: v_cndmask_b32_e64 v10, v10, v11, s3
    dd 0xbe83206a    ; 083ac: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbfa50024    ; 083b0: s_cbranch_execz 36
    dd 0x7e160280    ; 083b4: v_mov_b32_e32 v11, 0
    dd 0xbf870001    ; 083b8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652001c, 0x0011050a    ; 083bc: v_lshl_add_u64 v[28:29], v[10:11], 2, s[4:5]
    dd 0xbf880f9f    ; 083c4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 083c8: s_clause 0x9
    dd 0xee05007c, 0x00080010, 0x0000001c    ; 083cc: global_load_b32 v16, v[28:29], off scope:SCOPE_DEV
    dd 0xee05007c, 0x00080011, 0x0000681c    ; 083d8: global_load_b32 v17, v[28:29], off offset:104 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080012, 0x0000d01c    ; 083e4: global_load_b32 v18, v[28:29], off offset:208 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080013, 0x0001381c    ; 083f0: global_load_b32 v19, v[28:29], off offset:312 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080014, 0x0001a01c    ; 083fc: global_load_b32 v20, v[28:29], off offset:416 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080015, 0x0002081c    ; 08408: global_load_b32 v21, v[28:29], off offset:520 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080016, 0x0002701c    ; 08414: global_load_b32 v22, v[28:29], off offset:624 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080017, 0x0002d81c    ; 08420: global_load_b32 v23, v[28:29], off offset:728 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080018, 0x0003401c    ; 0842c: global_load_b32 v24, v[28:29], off offset:832 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080019, 0x0003a81c    ; 08438: global_load_b32 v25, v[28:29], off offset:936 scope:SCOPE_DEV
    dd 0xbfc50000    ; 08444: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08448: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe832002    ; 0844c: s_and_saveexec_b32 s3, s2
    dd 0xbfa5000b    ; 08450: s_cbranch_execz 11
    dd 0xf4102100, 0xf8000068    ; 08454: s_load_b64 s[4:5], s[0:1], 0x68 nv
    dd 0x7e160280    ; 0845c: v_mov_b32_e32 v11, 0
    dd 0xbfc70000    ; 08460: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 08464: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0011050a    ; 08468: v_lshl_add_u64 v[10:11], v[10:11], 2, s[4:5]
    dd 0xbf880f9f    ; 08470: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000000d, 0x0000000a    ; 08474: global_load_b32 v13, v[10:11], off
    dd 0xbfc50000    ; 08480: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08484: s_or_b32 exec_lo, exec_lo, s3
    dd 0xf4102080, 0xf8000070    ; 08488: s_load_b64 s[2:3], s[0:1], 0x70 nv
    dd 0x7e1e0280    ; 08490: v_mov_b32_e32 v15, 0
    dd 0xbfc70000    ; 08494: s_wait_kmcnt 0x0
    dd 0xbf880f83    ; 08498: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee058002, 0x0000000a, 0x0000000f    ; 0849c: global_load_b96 v[10:12], v15, s[2:3]
    dd 0xbfc50000    ; 084a8: s_wait_xcnt 0x0
    dd 0xbe82206a    ; 084ac: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5001a    ; 084b0: s_cbranch_execz 26
    dd 0xbfc0000a    ; 084b4: s_wait_loadcnt 0xa
    dd 0xbf88ff83    ; 084b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x061e2080    ; 084bc: v_add_f32_e32 v15, 0, v16
    dd 0xbfc00009    ; 084c0: s_wait_loadcnt 0x9
    dd 0xbf8700a1    ; 084c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061e1f11    ; 084c8: v_add_f32_e32 v15, v17, v15
    dd 0xbfc00008    ; 084cc: s_wait_loadcnt 0x8
    dd 0x061e1f12    ; 084d0: v_add_f32_e32 v15, v18, v15
    dd 0xbfc00007    ; 084d4: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 084d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061e1f13    ; 084dc: v_add_f32_e32 v15, v19, v15
    dd 0xbfc00006    ; 084e0: s_wait_loadcnt 0x6
    dd 0x061e1f14    ; 084e4: v_add_f32_e32 v15, v20, v15
    dd 0xbfc00005    ; 084e8: s_wait_loadcnt 0x5
    dd 0xbf8700a1    ; 084ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061e1f15    ; 084f0: v_add_f32_e32 v15, v21, v15
    dd 0xbfc00004    ; 084f4: s_wait_loadcnt 0x4
    dd 0x061e1f16    ; 084f8: v_add_f32_e32 v15, v22, v15
    dd 0xbfc00003    ; 084fc: s_wait_loadcnt 0x3
    dd 0xbf8700a1    ; 08500: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061e1f17    ; 08504: v_add_f32_e32 v15, v23, v15
    dd 0xbfc00002    ; 08508: s_wait_loadcnt 0x2
    dd 0x061e1f18    ; 0850c: v_add_f32_e32 v15, v24, v15
    dd 0xbfc00001    ; 08510: s_wait_loadcnt 0x1
    dd 0xbf870001    ; 08514: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061e1f19    ; 08518: v_add_f32_e32 v15, v25, v15
    dd 0x8c7e027e    ; 0851c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870541    ; 08520: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_2)
    dd 0xd7600002, 0x0201310f    ; 08524: v_readlane_b32 s2, v15, 24
    dd 0xd7600003, 0x0201330f    ; 0852c: v_readlane_b32 s3, v15, 25
    dd 0xa202ff02, 0x384ccccd    ; 08534: s_mul_f32 s2, s2, 0x384ccccd
    dd 0xbfc00009    ; 0853c: s_wait_loadcnt 0x9
    dd 0xca100003, 0x11100002    ; 08540: v_dual_mov_b32 v17, s3 :: v_dual_mov_b32 v16, s2
    dd 0x8c7e077e    ; 08548: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbea20010    ; 0854c: s_mov_b32 s34, s16
    dd 0x8c7e067e    ; 08550: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf068080    ; 08554: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 08558: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0855c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 08560: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 08564: s_barrier_signal -3
    dd 0xf4102100, 0xf8000078    ; 08568: s_load_b64 s[4:5], s[0:1], 0x78 nv
    dd 0x7e040500    ; 08570: v_readfirstlane_b32 s2, v0
    dd 0x85038602    ; 08574: s_lshr_b32 s3, s2, 6
    dd 0xbf870499    ; 08578: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81062103    ; 0857c: s_add_co_i32 s6, s3, s33
    dd 0x7c821c06    ; 08580: v_cmp_lt_i32_e32 vcc_lo, s6, v14
    dd 0xbfc70000    ; 08584: s_wait_kmcnt 0x0
    dd 0xbf118004    ; 08588: s_cmp_lg_u64 s[4:5], 0
    dd 0x980380c1    ; 0858c: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08590: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b036a03    ; 08594: s_and_b32 s3, s3, vcc_lo
    dd 0xbe852003    ; 08598: s_and_saveexec_b32 s5, s3
    dd 0xbfa5016e    ; 0859c: s_cbranch_execz 366
    dd 0xbe8300ff, 0x394ccccd    ; 085a0: s_mov_b32 s3, 0x394ccccd
    dd 0xbfc00007    ; 085a8: s_wait_loadcnt 0x7
    dd 0xcf0d1003, 0x00110090, 0x13000711    ; 085ac: v_dual_mul_f32 v17, s3, v17 :: v_dual_lshlrev_b32 v19, 16, v7
    dd 0xbfc00005    ; 085b8: s_wait_loadcnt 0x5
    dd 0xcf451090, 0x00060090, 0x15000312    ; 085bc: v_dual_lshlrev_b32 v18, 16, v6 :: v_dual_lshlrev_b32 v21, 16, v3
    dd 0xbe8300ff, 0xffff0000    ; 085c8: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 085d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x07400714    ; 085d4: v_dual_lshlrev_b32 v20, 16, v2 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0x360c0cff, 0xffff0000    ; 085e0: v_and_b32_e32 v6, 0xffff0000, v6
    dd 0x360606ff, 0xffff0000    ; 085e8: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xbe8300ff, 0xffff0000    ; 085f0: s_mov_b32 s3, 0xffff0000
    dd 0xbfc00003    ; 085f8: s_wait_loadcnt 0x3
    dd 0xcf452090, 0x00090003, 0x02400217    ; 085fc: v_dual_lshlrev_b32 v23, 16, v9 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xbfc00001    ; 08608: s_wait_loadcnt 0x1
    dd 0xcf451090, 0x00080090, 0x19000516    ; 0860c: v_dual_lshlrev_b32 v22, 16, v8 :: v_dual_lshlrev_b32 v25, 16, v5
    dd 0xbe8300ff, 0xffff0000    ; 08618: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 08620: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00040003, 0x09400918    ; 08624: v_dual_lshlrev_b32 v24, 16, v4 :: v_dual_bitop2_b32 v9, s3, v9 bitop3:0x40
    dd 0x361010ff, 0xffff0000    ; 08630: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x360a0aff, 0xffff0000    ; 08638: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 08640: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbf850001    ; 08648: s_clause 0x1
    dd 0xf4102280, 0xf80000a8    ; 0864c: s_load_b64 s[10:11], s[0:1], 0xa8 nv
    dd 0xf41000c0, 0xf80000c0    ; 08654: s_load_b32 s3, s[0:1], 0xc0 nv
    dd 0x84028302    ; 0865c: s_lshl_b32 s2, s2, 3
    dd 0xbe870080    ; 08660: s_mov_b32 s7, 0
    dd 0x8b02ff02, 0x00000100    ; 08664: s_and_b32 s2, s2, 0x100
    dd 0xbf8700c9    ; 0866c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c084402    ; 08670: s_or_b32 s8, s2, s68
    dd 0xbfc70000    ; 08674: s_wait_kmcnt 0x0
    dd 0xbf11800a    ; 08678: s_cmp_lg_u64 s[10:11], 0
    dd 0x06222203    ; 0867c: v_add_f32_e32 v17, s3, v17
    dd 0x7c2822ff, 0x0f800000    ; 08680: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v17
    dd 0x103622ff, 0x4f800000    ; 08688: v_mul_f32_e32 v27, 0x4f800000, v17
    dd 0xbf870091    ; 08690: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02223711    ; 08694: v_cndmask_b32_e32 v17, v17, v27, vcc_lo
    dd 0x7e366711    ; 08698: v_sqrt_f32_e32 v27, v17
    dd 0xd47e0002, 0x0201ff11, 0x00000260    ; 0869c: v_cmp_class_f32_e64 s2, v17, 0x260
    dd 0xbf870095    ; 086a8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x001b0081, 0x1d001b1c    ; 086ac: v_dual_add_nc_u32 v28, -1, v27 :: v_dual_add_nc_u32 v29, 1, v27
    dd 0xcf4d311c, 0x111b131d, 0x1f111b1e    ; 086b8: v_dual_fma_f32 v30, -v28, v27, v17 :: v_dual_fma_f32 v31, -v29, v27, v17
    dd 0xbf870111    ; 086c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160003, 0x02023c80    ; 086c8: v_cmp_ge_f32_e64 s3, 0, v30
    dd 0xd4110004, 0x02023e80    ; 086d0: v_cmp_lt_f32_e64 s4, 0, v31
    dd 0xbf870092    ; 086d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd501001b, 0x000e391b    ; 086dc: v_cndmask_b32_e64 v27, v27, v28, s3
    dd 0xd501001b, 0x00123b1b    ; 086e4: v_cndmask_b32_e64 v27, v27, v29, s4
    dd 0xbf870091    ; 086ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x103836ff, 0x37800000    ; 086f0: v_mul_f32_e32 v28, 0x37800000, v27
    dd 0x0236391b    ; 086f8: v_cndmask_b32_e32 v27, v27, v28, vcc_lo
    dd 0xbf870091    ; 086fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x000a231b    ; 08700: v_cndmask_b32_e64 v17, v27, v17, s2
    dd 0xd6fc7c1b, 0x03ca2311    ; 08708: v_div_scale_f32 v27, null, v17, v17, 1.0
    dd 0xd6fc6a1c, 0x03ca22f2    ; 08710: v_div_scale_f32 v28, vcc_lo, 1.0, v17, 1.0
    dd 0xbf8702a2    ; 08718: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e3a551b    ; 0871c: v_rcp_f32_e32 v29, v27
    dd 0x7e000000    ; 08720: v_nop
    dd 0xd613001e, 0x23ca3b1b    ; 08724: v_fma_f32 v30, -v27, v29, 1.0
    dd 0xbf870091    ; 0872c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x563a3b1e    ; 08730: v_fmac_f32_e32 v29, v30, v29
    dd 0x103c3b1c    ; 08734: v_mul_f32_e32 v30, v28, v29
    dd 0xbf870091    ; 08738: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001f, 0x24723d1b    ; 0873c: v_fma_f32 v31, -v27, v30, v28
    dd 0x563c3b1f    ; 08744: v_fmac_f32_e32 v30, v31, v29
    dd 0xbf870091    ; 08748: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001b, 0x24723d1b    ; 0874c: v_fma_f32 v27, -v27, v30, v28
    dd 0xd637001b, 0x047a3b1b    ; 08754: v_div_fmas_f32 v27, v27, v29, v30
    dd 0xbf870091    ; 0875c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd627001c, 0x03ca231b    ; 08760: v_div_fixup_f32 v28, v27, v17, 1.0
    dd 0xcc284012, 0x1202251c    ; 08768: v_pk_mul_f32 v[18:19], v[28:29], v[18:19] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d1c    ; 08770: v_pk_mul_f32 v[6:7], v[28:29], v[6:7] op_sel_hi:[0,1]
    dd 0xcc284016, 0x12022d1c    ; 08778: v_pk_mul_f32 v[22:23], v[28:29], v[22:23] op_sel_hi:[0,1]
    dd 0xcc284008, 0x1202111c    ; 08780: v_pk_mul_f32 v[8:9], v[28:29], v[8:9] op_sel_hi:[0,1]
    dd 0xbf870214    ; 08788: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a022912    ; 0878c: v_pk_mul_f32 v[18:19], v[18:19], v[20:21]
    dd 0xcc284002, 0x1a020506    ; 08794: v_pk_mul_f32 v[2:3], v[6:7], v[2:3]
    dd 0xbf870214    ; 0879c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284014, 0x1a023116    ; 087a0: v_pk_mul_f32 v[20:21], v[22:23], v[24:25]
    dd 0xcc284004, 0x1a020908    ; 087a8: v_pk_mul_f32 v[4:5], v[8:9], v[4:5]
    dd 0xbf870214    ; 087b0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00130090, 0x07001206    ; 087b4: v_dual_lshrrev_b32 v6, 16, v19 :: v_dual_lshrrev_b32 v7, 16, v18
    dd 0xcf555090, 0x00030090, 0x09000208    ; 087c0: v_dual_lshrrev_b32 v8, 16, v3 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbf870214    ; 087cc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00150090, 0x16001411    ; 087d0: v_dual_lshrrev_b32 v17, 16, v21 :: v_dual_lshrrev_b32 v22, 16, v20
    dd 0xcf555090, 0x00050090, 0x18000417    ; 087dc: v_dual_lshrrev_b32 v23, 16, v5 :: v_dual_lshrrev_b32 v24, 16, v4
    dd 0xbf870004    ; 087e8: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360c0c81    ; 087ec: v_and_b32_e32 v6, 1, v6
    dd 0x360e0e81    ; 087f0: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 087f4: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 087f8: v_and_b32_e32 v9, 1, v9
    dd 0x36222281    ; 087fc: v_and_b32_e32 v17, 1, v17
    dd 0x362c2c81    ; 08800: v_and_b32_e32 v22, 1, v22
    dd 0x362e2e81    ; 08804: v_and_b32_e32 v23, 1, v23
    dd 0x36303081    ; 08808: v_and_b32_e32 v24, 1, v24
    dd 0xd6550006, 0x03fe0d13, 0x00007fff    ; 0880c: v_add3_u32 v6, v19, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f12, 0x00007fff    ; 08818: v_add3_u32 v7, v18, v7, 0x7fff
    dd 0xd6550003, 0x03fe1103, 0x00007fff    ; 08824: v_add3_u32 v3, v3, v8, 0x7fff
    dd 0xd6550002, 0x03fe1302, 0x00007fff    ; 08830: v_add3_u32 v2, v2, v9, 0x7fff
    dd 0xd6550008, 0x03fe2315, 0x00007fff    ; 0883c: v_add3_u32 v8, v21, v17, 0x7fff
    dd 0xd6550009, 0x03fe2d14, 0x00007fff    ; 08848: v_add3_u32 v9, v20, v22, 0x7fff
    dd 0xd6550005, 0x03fe2f05, 0x00007fff    ; 08854: v_add3_u32 v5, v5, v23, 0x7fff
    dd 0xd6550004, 0x03fe3104, 0x00007fff    ; 08860: v_add3_u32 v4, v4, v24, 0x7fff
    dd 0x360606ff, 0xffff0000    ; 0886c: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 08874: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0xbf870214    ; 0887c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 08880: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 08888: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbfa10018    ; 08890: s_cbranch_scc0 24
    dd 0xcf555090, 0x00070090, 0x13000611    ; 08894: v_dual_lshrrev_b32 v17, 16, v7 :: v_dual_lshrrev_b32 v19, 16, v6
    dd 0xcf555090, 0x00090090, 0x15000814    ; 088a0: v_dual_lshrrev_b32 v20, 16, v9 :: v_dual_lshrrev_b32 v21, 16, v8
    dd 0xaa82ff06, 0x00002800    ; 088ac: s_mul_u64 s[2:3], s[6:7], 0x2800
    dd 0xbf870192    ; 088b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38242302    ; 088b8: v_or_b32_e32 v18, v2, v17
    dd 0x38262703    ; 088bc: v_or_b32_e32 v19, v3, v19
    dd 0x840c8108    ; 088c0: s_lshl_b32 s12, s8, 1
    dd 0x38282904    ; 088c4: v_or_b32_e32 v20, v4, v20
    dd 0xa982020a    ; 088c8: s_add_nc_u64 s[2:3], s[10:11], s[2:3]
    dd 0xbe890007    ; 088cc: s_mov_b32 s9, s7
    dd 0x382a2b05    ; 088d0: v_or_b32_e32 v21, v5, v21
    dd 0xbe8d0007    ; 088d4: s_mov_b32 s13, s7
    dd 0xbf870009    ; 088d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820c02    ; 088dc: s_add_nc_u64 s[2:3], s[2:3], s[12:13]
    dd 0xbf880f9f    ; 088e0: s_wait_alu depctr_va_vdst(0)
    dd 0xee074002, 0x09000000, 0x00000001    ; 088e4: global_store_b128 v1, v[18:21], s[2:3]
    dd 0xbfa00001    ; 088f0: s_branch 1
    dd 0xbe890007    ; 088f4: s_mov_b32 s9, s7
    dd 0xbf88ff83    ; 088f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36260cff, 0xffff0000    ; 088fc: v_and_b32_e32 v19, 0xffff0000, v6
    dd 0x36240eff, 0xffff0000    ; 08904: v_and_b32_e32 v18, 0xffff0000, v7
    dd 0x360e10ff, 0xffff0000    ; 0890c: v_and_b32_e32 v7, 0xffff0000, v8
    dd 0x360c12ff, 0xffff0000    ; 08914: v_and_b32_e32 v6, 0xffff0000, v9
    dd 0xbe8200ff, 0xffffff81    ; 0891c: s_mov_b32 s2, 0xffffff81
    dd 0xbf870009    ; 08924: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208002, 0x00000080, 0x11000001    ; 08928: v_dual_mov_b32 v1, s2 :: v_dual_mov_b32 v17, 0
    dd 0x36100083    ; 08934: v_and_b32_e32 v8, 3, v0
    dd 0xd62a0509, 0x04090112    ; 08938: v_max3_num_f32 v9, |v18|, 0, |v2|
    dd 0xf4102080, 0xf8000098    ; 08940: s_load_b64 s[2:3], s[0:1], 0x98 nv
    dd 0xbe8400ff, 0xc3e00000    ; 08948: s_mov_b32 s4, 0xc3e00000
    dd 0x362a22ff, 0xffff0000    ; 08950: v_and_b32_e32 v21, 0xffff0000, v17
    dd 0xbf8700c1    ; 08958: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e223915    ; 0895c: v_mov_b16_e32 v17.l, v21.l
    dd 0x7c941080    ; 08960: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0xd62a0608, 0x040e2709    ; 08964: v_max3_num_f32 v8, v9, |v19|, |v3|
    dd 0xaa8aff06, 0x00001400    ; 0896c: s_mul_u64 s[10:11], s[6:7], 0x1400
    dd 0xd62a0608, 0x04120d08    ; 08974: v_max3_num_f32 v8, v8, |v6|, |v4|
    dd 0xbf870091    ; 0897c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0608, 0x04160f08    ; 08980: v_max3_num_f32 v8, v8, |v7|, |v5|
    dd 0x7e2802fa, 0xff00ff08    ; 08988: v_mov_b32_dpp v20, v8 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff000008    ; 08990: v_mov_b32_dpp v9, v8 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff005508    ; 08998: v_mov_b32_dpp v22, v8 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff00aa08    ; 089a0: v_mov_b32_dpp v23, v8 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0xbfc70000    ; 089a8: s_wait_kmcnt 0x0
    dd 0xa9820a02    ; 089ac: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0xbf8700c9    ; 089b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xa9820802    ; 089b4: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x2c2c2d09    ; 089b8: v_max_num_f32_e32 v22, v9, v22
    dd 0x50108402    ; 089bc: v_add_nc_u64_e32 v[8:9], s[2:3], v[66:67]
    dd 0x2c282917    ; 089c0: v_max_num_f32_e32 v20, v23, v20
    dd 0xd62a0014, 0x03fe2916, 0x38d1b717    ; 089c4: v_max3_num_f32 v20, v22, v20, 0x38d1b717
    dd 0xbf870001    ; 089d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x102828ff, 0x3b124925    ; 089d4: v_mul_f32_e32 v20, 0x3b124925, v20
    dd 0xbe8200ff, 0x007fffff    ; 089dc: s_mov_b32 s2, 0x7fffff
    dd 0xbf870481    ; 089e4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x00140002, 0x14401416    ; 089e8: v_dual_lshrrev_b32 v22, 23, v20 :: v_dual_bitop2_b32 v20, s2, v20 bitop3:0x40
    dd 0xbf870091    ; 089f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0002, 0x02022880    ; 089f8: v_cmp_eq_u32_e64 s2, 0, v20
    dd 0xd5010001, 0x000a02ff, 0xffffff82    ; 08a00: v_cndmask_b32_e64 v1, 0xffffff82, v1, s2
    dd 0xbf870091    ; 08a0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a022d01    ; 08a10: v_add_nc_u32_e32 v1, v1, v22
    dd 0x30280297    ; 08a14: v_lshlrev_b32_e32 v20, 23, v1
    dd 0xbf870091    ; 08a18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2828f2    ; 08a1c: v_sub_nc_u32_e32 v20, 1.0, v20
    dd 0xcc284012, 0x12022514    ; 08a20: v_pk_mul_f32 v[18:19], v[20:21], v[18:19] op_sel_hi:[0,1]
    dd 0xcc284002, 0x12020514    ; 08a28: v_pk_mul_f32 v[2:3], v[20:21], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d14    ; 08a30: v_pk_mul_f32 v[6:7], v[20:21], v[6:7] op_sel_hi:[0,1]
    dd 0xcc284004, 0x12020914    ; 08a38: v_pk_mul_f32 v[4:5], v[20:21], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 08a40: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6310013, 0x03fc0913, 0x43e00000    ; 08a44: v_med3_num_f32 v19, v19, s4, 0x43e00000
    dd 0xd6310012, 0x03fc0912, 0x43e00000    ; 08a50: v_med3_num_f32 v18, v18, s4, 0x43e00000
    dd 0xd6310003, 0x03fc0903, 0x43e00000    ; 08a5c: v_med3_num_f32 v3, v3, s4, 0x43e00000
    dd 0xd6310002, 0x03fc0902, 0x43e00000    ; 08a68: v_med3_num_f32 v2, v2, s4, 0x43e00000
    dd 0xd6310007, 0x03fc0907, 0x43e00000    ; 08a74: v_med3_num_f32 v7, v7, s4, 0x43e00000
    dd 0xd6310006, 0x03fc0906, 0x43e00000    ; 08a80: v_med3_num_f32 v6, v6, s4, 0x43e00000
    dd 0xd6310005, 0x03fc0905, 0x43e00000    ; 08a8c: v_med3_num_f32 v5, v5, s4, 0x43e00000
    dd 0xd6310004, 0x03fc0904, 0x43e00000    ; 08a98: v_med3_num_f32 v4, v4, s4, 0x43e00000
    dd 0xd7690011, 0x02020512    ; 08aa4: v_cvt_pk_fp8_f32 v17.l, v18, v2
    dd 0xbf8700a1    ; 08aac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360422ff, 0x0000ffff    ; 08ab0: v_and_b32_e32 v2, 0xffff, v17
    dd 0x7e223915    ; 08ab8: v_mov_b16_e32 v17.l, v21.l
    dd 0xd7690011, 0x02020713    ; 08abc: v_cvt_pk_fp8_f32 v17.l, v19, v3
    dd 0xbf870131    ; 08ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04092111    ; 08ac8: v_lshl_or_b32 v2, v17, 16, v2
    dd 0x7e223915    ; 08ad0: v_mov_b16_e32 v17.l, v21.l
    dd 0xd7690015, 0x02020b07    ; 08ad4: v_cvt_pk_fp8_f32 v21.l, v7, v5
    dd 0xd7690011, 0x02020906    ; 08adc: v_cvt_pk_fp8_f32 v17.l, v6, v4
    dd 0xbf870091    ; 08ae4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360622ff, 0x0000ffff    ; 08ae8: v_and_b32_e32 v3, 0xffff, v17
    dd 0xd6560003, 0x040d2115    ; 08af0: v_lshl_or_b32 v3, v21, 16, v3
    dd 0xbf880f9f    ; 08af8: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x00000008    ; 08afc: global_store_b64 v[8:9], v[2:3], off
    dd 0xbfc50000    ; 08b08: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 08b0c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 08b10: s_cbranch_execz 17
    dd 0xf4102080, 0xf80000a0    ; 08b14: s_load_b64 s[2:3], s[0:1], 0xa0 nv
    dd 0xbf88ff83    ; 08b1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38048408    ; 08b20: v_or_b32_e32 v2, s8, v66
    dd 0xd7030001, 0x0201ff01, 0x0000007f    ; 08b24: v_add_nc_u16 v1.l, v1.l, 0x7f
    dd 0xaa86ff06, 0x000000a0    ; 08b30: s_mul_u64 s[6:7], s[6:7], 0xa0
    dd 0xbf870002    ; 08b38: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 08b3c: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xbfc70000    ; 08b40: s_wait_kmcnt 0x0
    dd 0xa9820602    ; 08b44: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf880f9f    ; 08b48: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x00800000, 0x00000002    ; 08b4c: global_store_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 08b58: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 08b5c: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf94fffd    ; 08b60: s_barrier_wait 0xfffd
    dd 0x7c9800ff, 0x00000068    ; 08b64: v_cmp_gt_u32_e32 vcc_lo, 0x68, v0
    dd 0xbf88ff83    ; 08b6c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 08b70: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf870091    ; 08b7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7390001, 0x0202028b    ; 08b80: v_lshrrev_b16 v1.l, 11, v1.l
    dd 0x7e04d701    ; 08b88: v_cvt_u32_u16_e32 v2, v1.l
    dd 0xbf870091    ; 08b8c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040421    ; 08b90: v_add_nc_u32_e32 v2, s33, v2
    dd 0xd4410002, 0x02021d02    ; 08b94: v_cmp_lt_i32_e64 s2, v2, v14
    dd 0x8b03026a    ; 08b9c: s_and_b32 s3, vcc_lo, s2
    dd 0xbf870009    ; 08ba0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 08ba4: s_and_saveexec_b32 s2, s3
    dd 0xbfa5001e    ; 08ba8: s_cbranch_execz 30
    dd 0xf4102100, 0xf8000088    ; 08bac: s_load_b64 s[4:5], s[0:1], 0x88 nv
    dd 0xd7050001, 0x02013501    ; 08bb4: v_mul_lo_u16 v1.l, v1.l, 26
    dd 0xca100080, 0x030800c1    ; 08bbc: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v8, -1
    dd 0xbea30080    ; 08bc4: s_mov_b32 s35, 0
    dd 0xbf870199    ; 08bc8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fa0004, 0x00891502    ; 08bcc: v_mad_nc_u64_u32 v[4:5], v2, 10, s[34:35]
    dd 0xd7040001, 0x02020300    ; 08bd4: v_sub_nc_u16 v1.l, v0.l, v1.l
    dd 0xbf870091    ; 08bdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360202ff, 0x000000ff    ; 08be0: v_and_b32_e32 v1, 0xff, v1
    dd 0x30040282    ; 08be8: v_lshlrev_b32_e32 v2, 2, v1
    dd 0xbfc70000    ; 08bec: s_wait_kmcnt 0x0
    dd 0xbf870094    ; 08bf0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0006, 0x0011ff04, 0x00000068    ; 08bf4: v_mad_nc_u64_u32 v[6:7], v4, 0x68, s[4:5]
    dd 0xd60b0007, 0x041dff05, 0x00000068    ; 08c00: v_mad_u32_u24 v7, v5, 0x68, v7
    dd 0xbf870001    ; 08c0c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040506    ; 08c10: v_add_nc_u64_e32 v[2:3], v[6:7], v[2:3]
    dd 0xbf880f9f    ; 08c14: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000002    ; 08c18: global_store_b32 v[2:3], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08c24: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 08c28: s_or_b32 exec_lo, exec_lo, s2
    dd 0xf4102080, 0xf8000060    ; 08c2c: s_load_b64 s[2:3], s[0:1], 0x60 nv
    dd 0xbe850080    ; 08c34: s_mov_b32 s5, 0
    dd 0x7e080500    ; 08c38: v_readfirstlane_b32 s4, v0
    dd 0x85068604    ; 08c3c: s_lshr_b32 s6, s4, 6
    dd 0xbfc70000    ; 08c40: s_wait_kmcnt 0x0
    dd 0xbf118002    ; 08c44: s_cmp_lg_u64 s[2:3], 0
    dd 0x980280c1    ; 08c48: s_cselect_b32 s2, -1, 0
    dd 0xbf068922    ; 08c4c: s_cmp_eq_u32 s34, 9
    dd 0x980380c1    ; 08c50: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8504    ; 08c54: s_bitcmp0_b32 s4, 5
    dd 0x980480c1    ; 08c58: s_cselect_b32 s4, -1, 0
    dd 0x81062106    ; 08c5c: s_add_co_i32 s6, s6, s33
    dd 0x8b030403    ; 08c60: s_and_b32 s3, s3, s4
    dd 0x7c821c06    ; 08c64: v_cmp_lt_i32_e32 vcc_lo, s6, v14
    dd 0x8b020203    ; 08c68: s_and_b32 s2, s3, s2
    dd 0xbf870499    ; 08c6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b026a02    ; 08c70: s_and_b32 s2, s2, vcc_lo
    dd 0xbe832002    ; 08c74: s_and_saveexec_b32 s3, s2
    dd 0xbfa50144    ; 08c78: s_cbranch_execz 324
    dd 0xf4102180, 0xf80000c0    ; 08c7c: s_load_b64 s[6:7], s[0:1], 0xc0 nv
    dd 0x7e040500    ; 08c84: v_readfirstlane_b32 s2, v0
    dd 0x36000098    ; 08c88: v_and_b32_e32 v0, 24, v0
    dd 0xf4102200, 0xf8000058    ; 08c8c: s_load_b64 s[8:9], s[0:1], 0x58 nv
    dd 0x85038602    ; 08c94: s_lshr_b32 s3, s2, 6
    dd 0xbf8704a1    ; 08c98: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0002, 0x02020090    ; 08c9c: v_cmp_eq_u32_e64 s2, 16, v0
    dd 0x81042103    ; 08ca4: s_add_co_i32 s4, s3, s33
    dd 0xaa84ff04, 0x00000060    ; 08ca8: s_mul_u64 s[4:5], s[4:5], 0x60
    dd 0xbfc70000    ; 08cb0: s_wait_kmcnt 0x0
    dd 0x06002006    ; 08cb4: v_add_f32_e32 v0, s6, v16
    dd 0xa9880408    ; 08cb8: s_add_nc_u64 s[8:9], s[8:9], s[4:5]
    dd 0xbf8700a1    ; 08cbc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2800ff, 0x0f800000    ; 08cc0: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x100200ff, 0x4f800000    ; 08cc8: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x02000300    ; 08cd0: v_cndmask_b32_e32 v0, v0, v1, vcc_lo
    dd 0xbf8702b1    ; 08cd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x7e026700    ; 08cd8: v_sqrt_f32_e32 v1, v0
    dd 0xd47e0003, 0x0201ff00, 0x00000260    ; 08cdc: v_cmp_class_f32_e64 s3, v0, 0x260
    dd 0xbf88ff83    ; 08ce8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf4100c1, 0x00010081, 0x03000102    ; 08cec: v_dual_add_nc_u32 v2, -1, v1 :: v_dual_add_nc_u32 v3, 1, v1
    dd 0xbf870091    ; 08cf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3102, 0x00011303, 0x05000104    ; 08cfc: v_dual_fma_f32 v4, -v2, v1, v0 :: v_dual_fma_f32 v5, -v3, v1, v0
    dd 0xd4160004, 0x02020880    ; 08d08: v_cmp_ge_f32_e64 s4, 0, v4
    dd 0xbf870112    ; 08d10: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110005, 0x02020a80    ; 08d14: v_cmp_lt_f32_e64 s5, 0, v5
    dd 0xd5010001, 0x00120501    ; 08d1c: v_cndmask_b32_e64 v1, v1, v2, s4
    dd 0xbf870091    ; 08d24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x00160701    ; 08d28: v_cndmask_b32_e64 v1, v1, v3, s5
    dd 0x100402ff, 0x37800000    ; 08d30: v_mul_f32_e32 v2, 0x37800000, v1
    dd 0xbf870091    ; 08d38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02020501    ; 08d3c: v_cndmask_b32_e32 v1, v1, v2, vcc_lo
    dd 0xd5010000, 0x000e0101    ; 08d40: v_cndmask_b32_e64 v0, v1, v0, s3
    dd 0xbf870121    ; 08d48: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c01, 0x03ca0100    ; 08d4c: v_div_scale_f32 v1, null, v0, v0, 1.0
    dd 0xd6fc6a02, 0x03ca00f2    ; 08d54: v_div_scale_f32 v2, vcc_lo, 1.0, v0, 1.0
    dd 0x7e065501    ; 08d5c: v_rcp_f32_e32 v3, v1
    dd 0x7e000000    ; 08d60: v_nop
    dd 0xbf870095    ; 08d64: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0701    ; 08d68: v_fma_f32 v4, -v1, v3, 1.0
    dd 0x56060704    ; 08d70: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 08d74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080702    ; 08d78: v_mul_f32_e32 v4, v2, v3
    dd 0xd6130005, 0x240a0901    ; 08d7c: v_fma_f32 v5, -v1, v4, v2
    dd 0xbf870091    ; 08d84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080705    ; 08d88: v_fmac_f32_e32 v4, v5, v3
    dd 0xd6130001, 0x240a0901    ; 08d8c: v_fma_f32 v1, -v1, v4, v2
    dd 0xbf870091    ; 08d94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370001, 0x04120701    ; 08d98: v_div_fmas_f32 v1, v1, v3, v4
    dd 0xd6270000, 0x03ca0101    ; 08da0: v_div_fixup_f32 v0, v1, v0, 1.0
    dd 0xbf870001    ; 08da8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1000010f    ; 08dac: v_mul_f32_e32 v0, v15, v0
    dd 0xbe832002    ; 08db0: s_and_saveexec_b32 s3, s2
    dd 0xbfa50055    ; 08db4: s_cbranch_execz 85
    dd 0xbe82007e    ; 08db8: s_mov_b32 s2, exec_lo
    dd 0x7d923493    ; 08dbc: v_cmpx_lt_u32_e32 19, v26
    dd 0x8d04027e    ; 08dc0: s_xor_b32 s4, exec_lo, s2
    dd 0xbfa50025    ; 08dc4: s_cbranch_execz 37
    dd 0xbfc00000    ; 08dc8: s_wait_loadcnt 0x0
    dd 0x1002010b    ; 08dcc: v_mul_f32_e32 v1, v11, v0
    dd 0xbf870091    ; 08dd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0602030d    ; 08dd4: v_add_f32_e32 v1, v13, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 08dd8: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 08de0: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0002, 0x020202ff, 0xc2b17218    ; 08de8: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v1
    dd 0xbf8700a3    ; 08df4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 08df8: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e084702    ; 08e04: v_rndne_f32_e32 v4, v2
    dd 0xc88a0701, 0x01020902, 0xb2a5705f    ; 08e08: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v4
    dd 0x7e061104    ; 08e14: v_cvt_i32_f32_e32 v3, v4
    dd 0xbf870092    ; 08e18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 08e1c: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 08e20: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 08e24: v_nop
    dd 0xbf870095    ; 08e28: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 08e2c: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 08e34: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 08e38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a02ff, 0x7f800000    ; 08e3c: v_cndmask_b32_e64 v1, 0x7f800000, v1, s2
    dd 0x060202f2    ; 08e48: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 08e4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 08e50: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 08e54: v_nop
    dd 0x06020301    ; 08e58: v_add_f32_e32 v1, v1, v1
    dd 0xbe843004    ; 08e5c: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50025    ; 08e60: s_cbranch_execz 37
    dd 0xbfc00000    ; 08e64: s_wait_loadcnt 0x0
    dd 0x1002010a    ; 08e68: v_mul_f32_e32 v1, v10, v0
    dd 0xbf870091    ; 08e6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0602030d    ; 08e70: v_add_f32_e32 v1, v13, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 08e74: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 08e7c: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0002, 0x020202ff, 0xc2b17218    ; 08e84: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v1
    dd 0xbf8700a3    ; 08e90: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 08e94: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e084702    ; 08ea0: v_rndne_f32_e32 v4, v2
    dd 0xc88a0701, 0x01020902, 0xb2a5705f    ; 08ea4: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v4
    dd 0x7e061104    ; 08eb0: v_cvt_i32_f32_e32 v3, v4
    dd 0xbf870092    ; 08eb4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 08eb8: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 08ebc: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 08ec0: v_nop
    dd 0xbf870095    ; 08ec4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 08ec8: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 08ed0: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 08ed4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a02ff, 0x7f800000    ; 08ed8: v_cndmask_b32_e64 v1, 0x7f800000, v1, s2
    dd 0x060202f2    ; 08ee4: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 08ee8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 08eec: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 08ef0: v_nop
    dd 0x06020207    ; 08ef4: v_add_f32_e32 v1, s7, v1
    dd 0x8c7e047e    ; 08ef8: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf880f9f    ; 08efc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068008, 0x00810000, 0xffffc01a    ; 08f00: global_store_b32 v26, v1, s[8:9] offset:-64 scale_offset
    dd 0xbfc50000    ; 08f0c: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08f10: s_or_b32 exec_lo, exec_lo, s3
    dd 0x7c983490    ; 08f14: v_cmp_gt_u32_e32 vcc_lo, 16, v26
    dd 0x8b7e6a7e    ; 08f18: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5009b    ; 08f1c: s_cbranch_execz 155
    dd 0xbfc00000    ; 08f20: s_wait_loadcnt 0x0
    dd 0x1000010c    ; 08f24: v_mul_f32_e32 v0, v12, v0
    dd 0xf4100040, 0xf80000c8    ; 08f28: s_load_b32 s1, s[0:1], 0xc8 nv
    dd 0xbf8700a1    ; 08f30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0600010d    ; 08f34: v_add_f32_e32 v0, v13, v0
    dd 0xbf88ff83    ; 08f38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202fa, 0xff000000    ; 08f3c: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 08f44: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 08f4c: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 08f54: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf8700b2    ; 08f5c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x040e0501    ; 08f60: v_max3_num_f32 v1, v1, v2, v3
    dd 0xbfc70000    ; 08f68: s_wait_kmcnt 0x0
    dd 0xbf048101    ; 08f6c: s_cmp_lt_i32 s1, 1
    dd 0x2c020901    ; 08f70: v_max_num_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 08f74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08000300    ; 08f78: v_sub_f32_e32 v0, v0, v1
    dd 0x100200ff, 0x3fb8aa3b    ; 08f7c: v_mul_f32_e32 v1, 0x3fb8aa3b, v0
    dd 0x7c3600ff, 0xc2ce8ed0    ; 08f84: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v0
    dd 0xd41e0000, 0x020200ff, 0x42b17218    ; 08f8c: v_cmp_nlt_f32_e64 s0, 0x42b17218, v0
    dd 0xbf8700a3    ; 08f98: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130002, 0x8405ff00, 0x3fb8aa3b    ; 08f9c: v_fma_f32 v2, v0, 0x3fb8aa3b, -v1
    dd 0x7e064701    ; 08fa8: v_rndne_f32_e32 v3, v1
    dd 0xc88a0500, 0x00000701, 0x32a5705f    ; 08fac: v_dual_fmamk_f32 v0, v0, 0x32a5705f, v2 :: v_dual_sub_f32 v1, v1, v3
    dd 0x7e041103    ; 08fb8: v_cvt_i32_f32_e32 v2, v3
    dd 0xbf870092    ; 08fbc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06000101    ; 08fc0: v_add_f32_e32 v0, v1, v0
    dd 0x7e004b00    ; 08fc4: v_exp_f32_e32 v0, v0
    dd 0x7e000000    ; 08fc8: v_nop
    dd 0xbf870095    ; 08fcc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0000, 0x02020500    ; 08fd0: v_ldexp_f32 v0, v0, v2
    dd 0x02000080    ; 08fd8: v_cndmask_b32_e32 v0, 0, v0, vcc_lo
    dd 0xbf870091    ; 08fdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x000200ff, 0x7f800000    ; 08fe0: v_cndmask_b32_e64 v0, 0x7f800000, v0, s0
    dd 0x7e0202fa, 0xff000000    ; 08fec: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 08ff4: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 08ffc: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 09004: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 0900c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 09010: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 09014: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 09018: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 0901c: v_add_f32_e32 v1, v1, v4
    dd 0x7e025501    ; 09020: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 09024: v_nop
    dd 0xbf870095    ; 09028: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 0902c: v_mul_f32_e32 v0, v0, v1
    dd 0x06000007    ; 09030: v_add_f32_e32 v0, s7, v0
    dd 0xbfa20051    ; 09034: s_cbranch_scc1 81
    dd 0xbf8701c1    ; 09038: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xca100100, 0x01020100    ; 0903c: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0x7e060300    ; 09044: v_mov_b32_e32 v3, v0
    dd 0xbf068101    ; 09048: s_cmp_eq_u32 s1, 1
    dd 0x7e080300    ; 0904c: v_mov_b32_e32 v4, v0
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 09050: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 0905c: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 09068: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xbf870194    ; 09074: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 09078: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0x06020501    ; 09084: v_add_f32_e32 v1, v1, v2
    dd 0xbf870091    ; 09088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 0908c: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 09090: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 09094: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020207    ; 09098: v_add_f32_e32 v1, s7, v1
    dd 0x7e025501    ; 0909c: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 090a0: v_nop
    dd 0xbf870005    ; 090a4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10000300    ; 090a8: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa20033    ; 090ac: s_cbranch_scc1 51
    dd 0x8100c101    ; 090b0: s_add_co_i32 s0, s1, -1
    dd 0xbf8701d1    ; 090b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e0202fa, 0xff000000    ; 090b8: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 090c0: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 090c8: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 090d0: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x8100c100    ; 090d8: s_add_co_i32 s0, s0, -1
    dd 0x06020501    ; 090dc: v_add_f32_e32 v1, v1, v2
    dd 0xbf068000    ; 090e0: s_cmp_eq_u32 s0, 0
    dd 0xbf870091    ; 090e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 090e8: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 090ec: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 090f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020207    ; 090f4: v_add_f32_e32 v1, s7, v1
    dd 0x7e025501    ; 090f8: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 090fc: v_nop
    dd 0xbf870095    ; 09100: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 09104: v_mul_f32_e32 v0, v0, v1
    dd 0xca100100, 0x01020100    ; 09108: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0xca100100, 0x03040100    ; 09110: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v4, v0
    dd 0xbf870192    ; 09118: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 0911c: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 09128: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xbf870213    ; 09134: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 09138: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 09144: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870093    ; 09150: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 09154: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 09158: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 0915c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 09160: v_add_f32_e32 v1, v1, v4
    dd 0x06020207    ; 09164: v_add_f32_e32 v1, s7, v1
    dd 0xbf8702a1    ; 09168: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 0916c: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 09170: v_nop
    dd 0x10000300    ; 09174: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa1ffce    ; 09178: s_cbranch_scc0 65486
    dd 0xbf880f9f    ; 0917c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068008, 0x00010000, 0x0000201a    ; 09180: global_store_b32 v26, v0, s[8:9] offset:32 scale_offset
    dd 0xbfb60003    ; 0918c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 09190: s_endpgm
