; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Hyper-connection seam, four-workgroup cluster, two rows packed in a load.
; LDS 81312 B, kernarg 216 B, code 55728 B.
bits 64

    db 0xa0, 0x3d, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0xd8, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0xf0, 0x0f, 0x00, 0x00
    db 0x07, 0x00, 0x0f, 0xc0, 0x84, 0x00, 0x00, 0x00, 0x08, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    times (256 - 64) db 0

    dd 0xb9800641, 0x00000001    ; 00000: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_MODE, 25, 1), 1
    dd 0xbec00180    ; 00008: s_mov_b64 s[64:65], 0
    dd 0x7e000000    ; 0000c: v_nop
    dd 0xee174040, 0x00040000, 0x00000000    ; 00010: global_prefetch_b8 v0, s[64:65] scope:SCOPE_SE
    dd 0xb980081a, 0x00000002    ; 0001c: s_setreg_imm32_b32 hwreg(HW_REG_WAVE_SCHED_MODE, 0, 2), 2
    dd 0xbe830080    ; 00024: s_mov_b32 s3, 0
    dd 0xf4009100, 0xf8000000    ; 00028: s_load_b512 s[68:83], s[0:1], 0x0
    dd 0xf4009500, 0xf8000040    ; 00030: s_load_b512 s[84:99], s[0:1], 0x40
    dd 0xf4008d00, 0xf8000080    ; 00038: s_load_b512 s[52:67], s[0:1], 0x80
    dd 0xf4004400, 0xf80000c0    ; 00040: s_load_b128 s[16:19], s[0:1], 0xc0
    dd 0xf4002900, 0xf80000d0    ; 00048: s_load_b64 s[36:37], s[0:1], 0xd0
    dd 0xbfc70000    ; 00050: s_wait_kmcnt 0x0
    dd 0xbecc0154    ; 00054: s_mov_b64 s[76:77], s[84:85]
    dd 0xbece0156    ; 00058: s_mov_b64 s[78:79], s[86:87]
    dd 0xbed00158    ; 0005c: s_mov_b64 s[80:81], s[88:89]
    dd 0xbed2015a    ; 00060: s_mov_b64 s[82:83], s[90:91]
    dd 0xbed4015c    ; 00064: s_mov_b64 s[84:85], s[92:93]
    dd 0xbed6015e    ; 00068: s_mov_b64 s[86:87], s[94:95]
    dd 0xbed80160    ; 0006c: s_mov_b64 s[88:89], s[96:97]
    dd 0xbeda0162    ; 00070: s_mov_b64 s[90:91], s[98:99]
    dd 0xbf078442    ; 00074: s_cmp_lg_u32 s66, 4
    dd 0xbfa20011    ; 00078: s_cbranch_scc1 17
    dd 0x8b028313    ; 0007c: s_and_b32 s2, s19, 3
    dd 0xbf870009    ; 00080: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 00084: s_cmp_eq_u32 s2, 1
    dd 0x980280c1    ; 00088: s_cselect_b32 s2, -1, 0
    dd 0xbf11804e    ; 0008c: s_cmp_lg_u64 s[78:79], 0
    dd 0x980380c1    ; 00090: s_cselect_b32 s3, -1, 0
    dd 0xbf118054    ; 00094: s_cmp_lg_u64 s[84:85], 0
    dd 0x980480c1    ; 00098: s_cselect_b32 s4, -1, 0
    dd 0xbf870499    ; 0009c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030403    ; 000a0: s_and_b32 s3, s3, s4
    dd 0x8b020203    ; 000a4: s_and_b32 s2, s3, s2
    dd 0xbf11805a    ; 000a8: s_cmp_lg_u64 s[90:91], 0
    dd 0x980380c1    ; 000ac: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 000b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b020302    ; 000b4: s_and_b32 s2, s2, s3
    dd 0x8b027e02    ; 000b8: s_and_b32 s2, s2, exec_lo
    dd 0x98038081    ; 000bc: s_cselect_b32 s3, 1, 0
    dd 0x8b048f72    ; 000c0: s_and_b32 s4, ttmp6, 15
    dd 0x9302ff72, 0x0004000c    ; 000c4: s_bfe_u32 s2, ttmp6, 0x4000c
    dd 0xb886199c    ; 000cc: s_getreg_b32 s6, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x81078102    ; 000d0: s_add_co_i32 s7, s2, 1
    dd 0xb885199c    ; 000d4: s_getreg_b32 s5, hwreg(HW_REG_IB_STS2, 6, 4)
    dd 0x96070775    ; 000d8: s_mul_i32 s7, ttmp9, s7
    dd 0xbf8704b9    ; 000dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x81040704    ; 000e0: s_add_co_i32 s4, s4, s7
    dd 0xbf068006    ; 000e4: s_cmp_eq_u32 s6, 0
    dd 0x98060475    ; 000e8: s_cselect_b32 s6, ttmp9, s4
    dd 0x9684ff06, 0xcccccccd    ; 000ec: s_mul_hi_u32 s4, s6, 0xcccccccd
    dd 0xbf870499    ; 000f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85048304    ; 000f8: s_lshr_b32 s4, s4, 3
    dd 0x96078a04    ; 000fc: s_mul_i32 s7, s4, 10
    dd 0xbf870009    ; 00100: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81b00706    ; 00104: s_sub_co_i32 s48, s6, s7
    dd 0xbf068003    ; 00108: s_cmp_eq_u32 s3, 0
    dd 0xbfa21a01    ; 0010c: s_cbranch_scc1 6657
    dd 0xbf078005    ; 00110: s_cmp_lg_u32 s5, 0
    dd 0x7c9a0080    ; 00114: v_cmp_ne_u32_e32 vcc_lo, 0, v0
    dd 0x980080c1    ; 00118: s_cselect_b32 s0, -1, 0
    dd 0xbf068902    ; 0011c: s_cmp_eq_u32 s2, 9
    dd 0x980180c1    ; 00120: s_cselect_b32 s1, -1, 0
    dd 0xbf870499    ; 00124: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000001    ; 00128: s_and_b32 s0, s1, s0
    dd 0x8c01006a    ; 0012c: s_or_b32 s1, vcc_lo, s0
    dd 0xbf108024    ; 00130: s_cmp_eq_u64 s[36:37], 0
    dd 0x982780c1    ; 00134: s_cselect_b32 s39, -1, 0
    dd 0xbf870499    ; 00138: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8f022701    ; 0013c: s_nor_b32 s2, s1, s39
    dd 0xbe812002    ; 00140: s_and_saveexec_b32 s1, s2
    dd 0xbfa50006    ; 00144: s_cbranch_execz 6
    dd 0xca100080, 0x01020081    ; 00148: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 1
    dd 0xbf880f9f    ; 00150: s_wait_alu depctr_va_vdst(0)
    dd 0xee068024, 0x010c0000, 0x00000001    ; 00154: global_store_b32 v1, v2, s[36:37] scope:SCOPE_SYS
    dd 0xbfc50000    ; 00160: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 00164: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 00168: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 0016c: s_and_b32 s0, s0, exec_lo
    dd 0xbfa1360d    ; 00170: s_cbranch_scc0 13837
    dd 0x84218204    ; 00174: s_lshl_b32 s33, s4, 2
    dd 0x8101c143    ; 00178: s_add_co_i32 s1, s67, -1
    dd 0x84288930    ; 0017c: s_lshl_b32 s40, s48, 9
    dd 0xbea90080    ; 00180: s_mov_b32 s41, 0
    dd 0x84028a30    ; 00184: s_lshl_b32 s2, s48, 10
    dd 0x8c5dff45, 0xfe000000    ; 00188: s_or_b32 s93, s69, 0xfe000000
    dd 0xbede00ff, 0x00ffffff    ; 00190: s_mov_b32 s94, 0xffffff
    dd 0x8c61ff47, 0xfe000000    ; 00198: s_or_b32 s97, s71, 0xfe000000
    dd 0x8c49ff49, 0xfe000000    ; 001a0: s_or_b32 s73, s73, 0xfe000000
    dd 0x8ce4fe4a, 0x00000000, 0xfe000000    ; 001a8: s_or_b64 s[100:101], s[74:75], 0xfe00000000000000
    dd 0xbedc0044    ; 001b4: s_mov_b32 s92, s68
    dd 0xbee00046    ; 001b8: s_mov_b32 s96, s70
    dd 0xbe840048    ; 001bc: s_mov_b32 s4, s72
    dd 0xbe830029    ; 001c0: s_mov_b32 s3, s41
    dd 0xbea30029    ; 001c4: s_mov_b32 s35, s41
    dd 0xa98a025a    ; 001c8: s_add_nc_u64 s[10:11], s[90:91], s[2:3]
    dd 0xbedf0029    ; 001cc: s_mov_b32 s95, s41
    dd 0xbee2005e    ; 001d0: s_mov_b32 s98, s94
    dd 0xbee30029    ; 001d4: s_mov_b32 s99, s41
    dd 0xbe850049    ; 001d8: s_mov_b32 s5, s73
    dd 0xbe86005e    ; 001dc: s_mov_b32 s6, s94
    dd 0xbe870029    ; 001e0: s_mov_b32 s7, s41
    dd 0x7e100500    ; 001e4: v_readfirstlane_b32 s8, v0
    dd 0xbee6005e    ; 001e8: s_mov_b32 s102, s94
    dd 0xbf88ff83    ; 001ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020083    ; 001f0: v_lshlrev_b32_e32 v1, 3, v0
    dd 0xbee70029    ; 001f4: s_mov_b32 s103, s41
    dd 0x7e720280    ; 001f8: v_mov_b32_e32 v57, 0
    dd 0x85268508    ; 001fc: s_lshr_b32 s38, s8, 5
    dd 0x851c8608    ; 00200: s_lshr_b32 s28, s8, 6
    dd 0x84008308    ; 00204: s_lshl_b32 s0, s8, 3
    dd 0x8c0c211c    ; 00208: s_or_b32 s12, s28, s33
    dd 0x8b00ff00, 0x00000100    ; 0020c: s_and_b32 s0, s0, 0x100
    dd 0x960dff26, 0x00001200    ; 00214: s_mul_i32 s13, s38, 0x1200
    dd 0x891e010c    ; 0021c: s_min_i32 s30, s12, s1
    dd 0x84228100    ; 00220: s_lshl_b32 s34, s0, 1
    dd 0x8109ff0d, 0x00006480    ; 00224: s_add_co_i32 s9, s13, 0x6480
    dd 0x861f9f1e    ; 0022c: s_ashr_i32 s31, s30, 31
    dd 0x9601401e    ; 00230: s_mul_i32 s1, s30, s64
    dd 0xa98a220a    ; 00234: s_add_nc_u64 s[10:11], s[10:11], s[34:35]
    dd 0x81012801    ; 00238: s_add_co_i32 s1, s1, s40
    dd 0xaab8ff1e, 0x0000a000    ; 0023c: s_mul_u64 s[56:57], s[30:31], 0xa000
    dd 0x367002ff, 0x000000f8    ; 00244: v_and_b32_e32 v56, 0xf8, v1
    dd 0xbf0aff08, 0x00000080    ; 0024c: s_cmp_lt_u32 s8, 0x80
    dd 0xa98e384c    ; 00254: s_add_nc_u64 s[14:15], s[76:77], s[56:57]
    dd 0xbf8704a1    ; 00258: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452081, 0x00380000, 0x0154383a    ; 0025c: v_dual_lshlrev_b32 v58, 1, v56 :: v_dual_bitop2_b32 v1, s0, v56 bitop3:0x54
    dd 0xa982020e    ; 00268: s_add_nc_u64 s[2:3], s[14:15], s[2:3]
    dd 0xa9822202    ; 0026c: s_add_nc_u64 s[2:3], s[2:3], s[34:35]
    dd 0xbf870001    ; 00270: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd647003b, 0x02060201    ; 00274: v_add_lshl_u32 v59, s1, v1, 1
    dd 0xbf881f9f    ; 0027c: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 00280: s_clause 0x3
    dd 0xee05c00a, 0x00000012, 0x0000003a    ; 00284: global_load_b128 v[18:21], v58, s[10:11]
    dd 0xee05c002, 0x0000000e, 0x0000003a    ; 00290: global_load_b128 v[14:17], v58, s[2:3]
    dd 0xee05c002, 0x0000001c, 0x0078003a    ; 0029c: global_load_b128 v[28:31], v58, s[2:3] offset:30720
    dd 0xee05c002, 0x00000018, 0x0050003a    ; 002a8: global_load_b128 v[24:27], v58, s[2:3] offset:20480
    dd 0xbf880f9f    ; 002b4: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408cb824, 0x0000003b    ; 002b8: buffer_load_b128 v[36:39], v59, s[92:95], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408cc002, 0x0000003b    ; 002c4: buffer_load_b128 v[2:5], v59, s[96:99], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c0828, 0x0000003b    ; 002d0: buffer_load_b128 v[40:43], v59, s[4:7], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408cc80a, 0x0000003b    ; 002dc: buffer_load_b128 v[10:13], v59, s[100:103], null offen scope:SCOPE_SYS
    dd 0xee05c002, 0x00000020, 0x0028003a    ; 002e8: global_load_b128 v[32:35], v58, s[2:3] offset:10240
    dd 0xbec20012    ; 002f4: s_mov_b32 s66, s18
    dd 0xbec00110    ; 002f8: s_mov_b64 s[64:65], s[16:17]
    dd 0xbfa10069    ; 002fc: s_cbranch_scc0 105
    dd 0x9606ff1c, 0x00005000    ; 00300: s_mul_i32 s6, s28, 0x5000
    dd 0x8119ff0d, 0x0000f480    ; 00308: s_add_co_i32 s25, s13, 0xf480
    dd 0x960aff26, 0x00005000    ; 00310: s_mul_i32 s10, s38, 0x5000
    dd 0x848e8228    ; 00318: s_lshl_b64 s[14:15], s[40:41], 2
    dd 0x84008200    ; 0031c: s_lshl_b32 s0, s0, 2
    dd 0xbe880081    ; 00320: s_mov_b32 s8, 1
    dd 0xbe9600ff, 0x00010000    ; 00324: s_mov_b32 s22, 0x10000
    dd 0xbe9500ff, 0x00014000    ; 0032c: s_mov_b32 s21, 0x14000
    dd 0xbe940090    ; 00334: s_mov_b32 s20, 16
    dd 0xbe9200ff, 0x00100000    ; 00338: s_mov_b32 s18, 0x100000
    dd 0xbe9100ff, 0x00800000    ; 00340: s_mov_b32 s17, 0x800000
    dd 0xbe9000ff, 0x07100000    ; 00348: s_mov_b32 s16, 0x7100000
    dd 0xbe840088    ; 00350: s_mov_b32 s4, 8
    dd 0xbe8200ff, 0x00080000    ; 00354: s_mov_b32 s2, 0x80000
    dd 0x812dff0d, 0x0000f900    ; 0035c: s_add_co_i32 s45, s13, 0xf900
    dd 0xbe870029    ; 00364: s_mov_b32 s7, s41
    dd 0xbe8b0029    ; 00368: s_mov_b32 s11, s41
    dd 0xa9860654    ; 0036c: s_add_nc_u64 s[6:7], s[84:85], s[6:7]
    dd 0xa98a0a54    ; 00370: s_add_nc_u64 s[10:11], s[84:85], s[10:11]
    dd 0xa9860e06    ; 00374: s_add_nc_u64 s[6:7], s[6:7], s[14:15]
    dd 0xa98e0e0a    ; 00378: s_add_nc_u64 s[14:15], s[10:11], s[14:15]
    dd 0xbe810029    ; 0037c: s_mov_b32 s1, s41
    dd 0xa99aff0e, 0x00140000    ; 00380: s_add_nc_u64 s[26:27], s[14:15], 0x140000
    dd 0xa9aa0006    ; 00388: s_add_nc_u64 s[42:43], s[6:7], s[0:1]
    dd 0xa9aeff0e, 0x00140400    ; 0038c: s_add_nc_u64 s[46:47], s[14:15], 0x140400
    dd 0x8b00ff2b, 0x01ffffff    ; 00394: s_and_b32 s0, s43, 0x1ffffff
    dd 0x8b01ff1b, 0x01ffffff    ; 0039c: s_and_b32 s1, s27, 0x1ffffff
    dd 0x8b03ff2f, 0x01ffffff    ; 003a4: s_and_b32 s3, s47, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 003ac: s_or_b32 s11, s0, 0x80000000
    dd 0x8c1bff01, 0x80000000    ; 003b4: s_or_b32 s27, s1, 0x80000000
    dd 0x8c2fff03, 0x80000000    ; 003bc: s_or_b32 s47, s3, 0x80000000
    dd 0xbe970029    ; 003c4: s_mov_b32 s23, s41
    dd 0xbe870029    ; 003c8: s_mov_b32 s7, s41
    dd 0xbe930011    ; 003cc: s_mov_b32 s19, s17
    dd 0xbe980008    ; 003d0: s_mov_b32 s24, s8
    dd 0xbe800010    ; 003d4: s_mov_b32 s0, s16
    dd 0xbe810011    ; 003d8: s_mov_b32 s1, s17
    dd 0xbe830011    ; 003dc: s_mov_b32 s3, s17
    dd 0xbe850015    ; 003e0: s_mov_b32 s5, s21
    dd 0xbe860016    ; 003e4: s_mov_b32 s6, s22
    dd 0xbeac0008    ; 003e8: s_mov_b32 s44, s8
    dd 0xbe8a002a    ; 003ec: s_mov_b32 s10, s42
    dd 0xbf870009    ; 003f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c1008    ; 003f4: tensor_load_to_lds s[8:11], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00400: v_nop
    dd 0xbfcb000a    ; 00404: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0018    ; 00408: tensor_load_to_lds s[24:27], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00414: v_nop
    dd 0xbfcb000a    ; 00418: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c002c    ; 0041c: tensor_load_to_lds s[44:47], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00428: v_nop
    dd 0xb7890900    ; 0042c: s_addk_co_i32 s9, 0x900
    dd 0xa98aff2a, 0x00000080    ; 00430: s_add_nc_u64 s[10:11], s[42:43], 0x80
    dd 0xbf870499    ; 00438: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 0043c: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 00444: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 00448: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1008    ; 0044c: tensor_load_to_lds s[8:11], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00458: v_nop
    dd 0x8109ff0d, 0x0000fd80    ; 0045c: s_add_co_i32 s9, s13, 0xfd80
    dd 0xa98aff0e, 0x00140080    ; 00464: s_add_nc_u64 s[10:11], s[14:15], 0x140080
    dd 0xbf870499    ; 0046c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 00470: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 00478: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 0047c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 00480: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 0048c: v_nop
    dd 0x8109ff0d, 0x00010200    ; 00490: s_add_co_i32 s9, s13, 0x10200
    dd 0xa98aff0e, 0x00140480    ; 00498: s_add_nc_u64 s[10:11], s[14:15], 0x140480
    dd 0xbfa00024    ; 004a0: s_branch 36
    dd 0x848a8228    ; 004a4: s_lshl_b64 s[10:11], s[40:41], 2
    dd 0x840e8200    ; 004a8: s_lshl_b32 s14, s0, 2
    dd 0xbe880081    ; 004ac: s_mov_b32 s8, 1
    dd 0xbe8600ff, 0x00010000    ; 004b0: s_mov_b32 s6, 0x10000
    dd 0xbe8500ff, 0x00014000    ; 004b8: s_mov_b32 s5, 0x14000
    dd 0xbe840090    ; 004c0: s_mov_b32 s4, 16
    dd 0xbe8200ff, 0x00100000    ; 004c4: s_mov_b32 s2, 0x100000
    dd 0xbe8100ff, 0x00800000    ; 004cc: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 004d4: s_mov_b32 s0, 0x7100000
    dd 0xbe9d0029    ; 004dc: s_mov_b32 s29, s41
    dd 0xbe8f0029    ; 004e0: s_mov_b32 s15, s41
    dd 0xaa90ff1c, 0x00005000    ; 004e4: s_mul_u64 s[16:17], s[28:29], 0x5000
    dd 0xbe870029    ; 004ec: s_mov_b32 s7, s41
    dd 0xbe830001    ; 004f0: s_mov_b32 s3, s1
    dd 0xa9901054    ; 004f4: s_add_nc_u64 s[16:17], s[84:85], s[16:17]
    dd 0xbf870499    ; 004f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa98a0a10    ; 004fc: s_add_nc_u64 s[10:11], s[16:17], s[10:11]
    dd 0xa98e0e0a    ; 00500: s_add_nc_u64 s[14:15], s[10:11], s[14:15]
    dd 0xbf8704b9    ; 00504: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0f, 0x01ffffff    ; 00508: s_and_b32 s11, s15, 0x1ffffff
    dd 0xbe8a000e    ; 00510: s_mov_b32 s10, s14
    dd 0xbe8b129f    ; 00514: s_bitset1_b32 s11, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 00518: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00524: v_nop
    dd 0xb7890900    ; 00528: s_addk_co_i32 s9, 0x900
    dd 0xa98aff0e, 0x00000080    ; 0052c: s_add_nc_u64 s[10:11], s[14:15], 0x80
    dd 0xbf870499    ; 00534: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 00538: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 00540: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 00544: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 00548: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00554: v_nop
    dd 0xaa80ff1e, 0x00000060    ; 00558: s_mul_u64 s[0:1], s[30:31], 0x60
    dd 0xbeac0134    ; 00560: s_mov_b64 s[44:45], s[52:53]
    dd 0xbeae0136    ; 00564: s_mov_b64 s[46:47], s[54:55]
    dd 0xbeb4013c    ; 00568: s_mov_b64 s[52:53], s[60:61]
    dd 0xbeb6013e    ; 0056c: s_mov_b64 s[54:55], s[62:63]
    dd 0xbeb2013a    ; 00570: s_mov_b64 s[50:51], s[58:59]
    dd 0xbebb0043    ; 00574: s_mov_b32 s59, s67
    dd 0xbf04430c    ; 00578: s_cmp_lt_i32 s12, s67
    dd 0x7e2c0280    ; 0057c: v_mov_b32_e32 v22, 0
    dd 0xd7610066, 0x0201004c    ; 00580: v_writelane_b32 v102, s76, 0
    dd 0xd7610066, 0x0201024d    ; 00588: v_writelane_b32 v102, s77, 1
    dd 0xd7610066, 0x0201044e    ; 00590: v_writelane_b32 v102, s78, 2
    dd 0xd7610066, 0x0201064f    ; 00598: v_writelane_b32 v102, s79, 3
    dd 0xd7610066, 0x02010850    ; 005a0: v_writelane_b32 v102, s80, 4
    dd 0xd7610066, 0x02010a51    ; 005a8: v_writelane_b32 v102, s81, 5
    dd 0xd7610066, 0x02010c52    ; 005b0: v_writelane_b32 v102, s82, 6
    dd 0xd7610066, 0x02010e53    ; 005b8: v_writelane_b32 v102, s83, 7
    dd 0xd7610066, 0x02011054    ; 005c0: v_writelane_b32 v102, s84, 8
    dd 0xd7610066, 0x02011255    ; 005c8: v_writelane_b32 v102, s85, 9
    dd 0xd7610066, 0x02011456    ; 005d0: v_writelane_b32 v102, s86, 10
    dd 0xd7610066, 0x02011657    ; 005d8: v_writelane_b32 v102, s87, 11
    dd 0xd7610066, 0x02011858    ; 005e0: v_writelane_b32 v102, s88, 12
    dd 0xd7610066, 0x02011a59    ; 005e8: v_writelane_b32 v102, s89, 13
    dd 0xd7610066, 0x02011c5a    ; 005f0: v_writelane_b32 v102, s90, 14
    dd 0xd7610066, 0x02011e5b    ; 005f8: v_writelane_b32 v102, s91, 15
    dd 0xa9800050    ; 00600: s_add_nc_u64 s[0:1], s[80:81], s[0:1]
    dd 0xf4009300, 0xf8000000    ; 00604: s_load_b512 s[76:91], s[0:1], 0x0
    dd 0xf4006500, 0xf8000040    ; 0060c: s_load_b256 s[20:27], s[0:1], 0x40
    dd 0xbfa1023b    ; 00614: s_cbranch_scc0 571
    dd 0xbfc00004    ; 00618: s_wait_loadcnt 0x4
    dd 0x360c48ff, 0x0000ffff    ; 0061c: v_and_b32_e32 v6, 0xffff, v36
    dd 0x7c8848ff, 0x80010000    ; 00624: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v36
    dd 0x360e4aff, 0x0000ffff    ; 0062c: v_and_b32_e32 v7, 0xffff, v37
    dd 0xd4440000, 0x02024aff, 0x80010000    ; 00634: v_cmp_gt_i32_e64 s0, 0x80010000, v37
    dd 0x36104cff, 0x0000ffff    ; 00640: v_and_b32_e32 v8, 0xffff, v38
    dd 0xd4440001, 0x02024cff, 0x80010000    ; 00648: v_cmp_gt_i32_e64 s1, 0x80010000, v38
    dd 0x36124eff, 0x0000ffff    ; 00654: v_and_b32_e32 v9, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 0065c: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0xbfc00003    ; 00668: s_wait_loadcnt 0x3
    dd 0x362c04ff, 0x0000ffff    ; 0066c: v_and_b32_e32 v22, 0xffff, v2
    dd 0xd4440003, 0x020204ff, 0x80010000    ; 00674: v_cmp_gt_i32_e64 s3, 0x80010000, v2
    dd 0x362e06ff, 0x0000ffff    ; 00680: v_and_b32_e32 v23, 0xffff, v3
    dd 0xd4440004, 0x020206ff, 0x80010000    ; 00688: v_cmp_gt_i32_e64 s4, 0x80010000, v3
    dd 0x365808ff, 0x0000ffff    ; 00694: v_and_b32_e32 v44, 0xffff, v4
    dd 0xd4440005, 0x020208ff, 0x80010000    ; 0069c: v_cmp_gt_i32_e64 s5, 0x80010000, v4
    dd 0x365a0aff, 0x0000ffff    ; 006a8: v_and_b32_e32 v45, 0xffff, v5
    dd 0xbede01ff, 0x00ffffff    ; 006b0: s_mov_b64 s[94:95], 0xffffff
    dd 0xd4440006, 0x02020aff, 0x80010000    ; 006b8: v_cmp_gt_i32_e64 s6, 0x80010000, v5
    dd 0xbfc00002    ; 006c4: s_wait_loadcnt 0x2
    dd 0x365c50ff, 0x0000ffff    ; 006c8: v_and_b32_e32 v46, 0xffff, v40
    dd 0xd4440007, 0x020250ff, 0x80010000    ; 006d0: v_cmp_gt_i32_e64 s7, 0x80010000, v40
    dd 0x365e52ff, 0x0000ffff    ; 006dc: v_and_b32_e32 v47, 0xffff, v41
    dd 0xd4440008, 0x020252ff, 0x80010000    ; 006e4: v_cmp_gt_i32_e64 s8, 0x80010000, v41
    dd 0x366054ff, 0x0000ffff    ; 006f0: v_and_b32_e32 v48, 0xffff, v42
    dd 0xd4440009, 0x020254ff, 0x80010000    ; 006f8: v_cmp_gt_i32_e64 s9, 0x80010000, v42
    dd 0x366256ff, 0x0000ffff    ; 00704: v_and_b32_e32 v49, 0xffff, v43
    dd 0xd444000a, 0x020256ff, 0x80010000    ; 0070c: v_cmp_gt_i32_e64 s10, 0x80010000, v43
    dd 0xbfc00001    ; 00718: s_wait_loadcnt 0x1
    dd 0x366414ff, 0x0000ffff    ; 0071c: v_and_b32_e32 v50, 0xffff, v10
    dd 0xd444000b, 0x020214ff, 0x80010000    ; 00724: v_cmp_gt_i32_e64 s11, 0x80010000, v10
    dd 0x366616ff, 0x0000ffff    ; 00730: v_and_b32_e32 v51, 0xffff, v11
    dd 0xd444000c, 0x020216ff, 0x80010000    ; 00738: v_cmp_gt_i32_e64 s12, 0x80010000, v11
    dd 0x366818ff, 0x0000ffff    ; 00744: v_and_b32_e32 v52, 0xffff, v12
    dd 0xd444000d, 0x020218ff, 0x80010000    ; 0074c: v_cmp_gt_i32_e64 s13, 0x80010000, v12
    dd 0x366a1aff, 0x0000ffff    ; 00758: v_and_b32_e32 v53, 0xffff, v13
    dd 0xd444000e, 0x02021aff, 0x80010000    ; 00760: v_cmp_gt_i32_e64 s14, 0x80010000, v13
    dd 0xd44a000f, 0x02020cff, 0x00008000    ; 0076c: v_cmp_eq_u32_e64 s15, 0x8000, v6
    dd 0xd44a0010, 0x02020eff, 0x00008000    ; 00778: v_cmp_eq_u32_e64 s16, 0x8000, v7
    dd 0xd44a0011, 0x020210ff, 0x00008000    ; 00784: v_cmp_eq_u32_e64 s17, 0x8000, v8
    dd 0xd44a0012, 0x020212ff, 0x00008000    ; 00790: v_cmp_eq_u32_e64 s18, 0x8000, v9
    dd 0xd44a0013, 0x02022cff, 0x00008000    ; 0079c: v_cmp_eq_u32_e64 s19, 0x8000, v22
    dd 0x8c0f0f6a    ; 007a8: s_or_b32 s15, vcc_lo, s15
    dd 0x8c001000    ; 007ac: s_or_b32 s0, s0, s16
    dd 0x8c011101    ; 007b0: s_or_b32 s1, s1, s17
    dd 0x8c021202    ; 007b4: s_or_b32 s2, s2, s18
    dd 0x8c031303    ; 007b8: s_or_b32 s3, s3, s19
    dd 0x8c00000f    ; 007bc: s_or_b32 s0, s15, s0
    dd 0x7c942eff, 0x00008000    ; 007c0: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v23
    dd 0x8c010001    ; 007c8: s_or_b32 s1, s1, s0
    dd 0xd44a0000, 0x020258ff, 0x00008000    ; 007cc: v_cmp_eq_u32_e64 s0, 0x8000, v44
    dd 0x8c020102    ; 007d8: s_or_b32 s2, s2, s1
    dd 0xd44a0001, 0x02025aff, 0x00008000    ; 007dc: v_cmp_eq_u32_e64 s1, 0x8000, v45
    dd 0x8c046a04    ; 007e8: s_or_b32 s4, s4, vcc_lo
    dd 0x7c945cff, 0x00008000    ; 007ec: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v46
    dd 0x8c000005    ; 007f4: s_or_b32 s0, s5, s0
    dd 0x8c030403    ; 007f8: s_or_b32 s3, s3, s4
    dd 0x8c010106    ; 007fc: s_or_b32 s1, s6, s1
    dd 0x8c000300    ; 00800: s_or_b32 s0, s0, s3
    dd 0x8c036a07    ; 00804: s_or_b32 s3, s7, vcc_lo
    dd 0x8c000001    ; 00808: s_or_b32 s0, s1, s0
    dd 0x7c945eff, 0x00008000    ; 0080c: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c040002    ; 00814: s_or_b32 s4, s2, s0
    dd 0xd44a0000, 0x020260ff, 0x00008000    ; 00818: v_cmp_eq_u32_e64 s0, 0x8000, v48
    dd 0xd44a0001, 0x020262ff, 0x00008000    ; 00824: v_cmp_eq_u32_e64 s1, 0x8000, v49
    dd 0xd44a0002, 0x020264ff, 0x00008000    ; 00830: v_cmp_eq_u32_e64 s2, 0x8000, v50
    dd 0x8c056a08    ; 0083c: s_or_b32 s5, s8, vcc_lo
    dd 0x7c9466ff, 0x00008000    ; 00840: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c000009    ; 00848: s_or_b32 s0, s9, s0
    dd 0x8c01010a    ; 0084c: s_or_b32 s1, s10, s1
    dd 0x8c02020b    ; 00850: s_or_b32 s2, s11, s2
    dd 0x8c030503    ; 00854: s_or_b32 s3, s3, s5
    dd 0x8c056a0c    ; 00858: s_or_b32 s5, s12, vcc_lo
    dd 0x8c000300    ; 0085c: s_or_b32 s0, s0, s3
    dd 0x8c020502    ; 00860: s_or_b32 s2, s2, s5
    dd 0x8c000001    ; 00864: s_or_b32 s0, s1, s0
    dd 0x7c9468ff, 0x00008000    ; 00868: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v52
    dd 0x8c010004    ; 00870: s_or_b32 s1, s4, s0
    dd 0xd44a0000, 0x02026aff, 0x00008000    ; 00874: v_cmp_eq_u32_e64 s0, 0x8000, v53
    dd 0xbfc70000    ; 00880: s_wait_kmcnt 0x0
    dd 0x8c036a0d    ; 00884: s_or_b32 s3, s13, vcc_lo
    dd 0x8c00000e    ; 00888: s_or_b32 s0, s14, s0
    dd 0x8c020203    ; 0088c: s_or_b32 s2, s3, s2
    dd 0xbf870499    ; 00890: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000200    ; 00894: s_or_b32 s0, s0, s2
    dd 0x8f000001    ; 00898: s_nor_b32 s0, s1, s0
    dd 0xbf870499    ; 0089c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe812000    ; 008a0: s_and_saveexec_b32 s1, s0
    dd 0x8d00017e    ; 008a4: s_xor_b32 s0, exec_lo, s1
    dd 0xca100124, 0x2c2c0102    ; 008a8: v_dual_mov_b32 v44, v36 :: v_dual_mov_b32 v45, v2
    dd 0xca100128, 0x2e2e010a    ; 008b0: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v47, v10
    dd 0xca100125, 0x08080103    ; 008b8: v_dual_mov_b32 v8, v37 :: v_dual_mov_b32 v9, v3
    dd 0xcf208129, 0x00000126, 0x3000000a    ; 008c0: v_dual_mov_b32 v10, v41 :: v_dual_mov_b32 v48, v38
    dd 0xca100104, 0x3132012a    ; 008cc: v_dual_mov_b32 v49, v4 :: v_dual_mov_b32 v50, v42
    dd 0xca10010c, 0x33040127    ; 008d4: v_dual_mov_b32 v51, v12 :: v_dual_mov_b32 v4, v39
    dd 0xca10012b, 0x0606010d    ; 008dc: v_dual_mov_b32 v6, v43 :: v_dual_mov_b32 v7, v13
    dd 0xbf8701a4    ; 008e4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6c3b0a    ; 008e8: v_mov_b64_e32 v[54:55], v[10:11]
    dd 0x7e683b08    ; 008ec: v_mov_b64_e32 v[52:53], v[8:9]
    dd 0x7e103b06    ; 008f0: v_mov_b64_e32 v[8:9], v[6:7]
    dd 0x7e0c3b04    ; 008f4: v_mov_b64_e32 v[6:7], v[4:5]
    dd 0xbe903000    ; 008f8: s_and_not1_saveexec_b32 s16, s0
    dd 0xbfa501eb    ; 008fc: s_cbranch_execz 491
    dd 0xbe9200ff, 0x00100000    ; 00900: s_mov_b32 s18, 0x100000
    dd 0xbe910080    ; 00908: s_mov_b32 s17, 0
    dd 0xbfa00009    ; 0090c: s_branch 9
    dd 0x8c7e007e    ; 00910: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 00914: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b002a7e    ; 00918: s_and_b32 s0, exec_lo, s42
    dd 0x91017e13    ; 0091c: s_and_not1_b32 s1, s19, exec_lo
    dd 0x8b027e1d    ; 00920: s_and_b32 s2, s29, exec_lo
    dd 0x8c111100    ; 00924: s_or_b32 s17, s0, s17
    dd 0x8c130201    ; 00928: s_or_b32 s19, s1, s2
    dd 0x917e117e    ; 0092c: s_and_not1_b32 exec_lo, exec_lo, s17
    dd 0xbfa501a8    ; 00930: s_cbranch_execz 424
    dd 0x360c48ff, 0x0000ffff    ; 00934: v_and_b32_e32 v6, 0xffff, v36
    dd 0x7c8848ff, 0x80010000    ; 0093c: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v36
    dd 0x360e4aff, 0x0000ffff    ; 00944: v_and_b32_e32 v7, 0xffff, v37
    dd 0xd4440000, 0x02024aff, 0x80010000    ; 0094c: v_cmp_gt_i32_e64 s0, 0x80010000, v37
    dd 0x36104cff, 0x0000ffff    ; 00958: v_and_b32_e32 v8, 0xffff, v38
    dd 0xd4440001, 0x02024cff, 0x80010000    ; 00960: v_cmp_gt_i32_e64 s1, 0x80010000, v38
    dd 0x36124eff, 0x0000ffff    ; 0096c: v_and_b32_e32 v9, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 00974: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00980: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 0098c: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00998: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 009a4: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 009b0: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 009b4: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 009b8: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 009bc: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 009c0: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 009c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 009c8: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 009cc: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 009d0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 009d4: s_and_saveexec_b32 s0, s1
    dd 0xbfa50005    ; 009d8: s_cbranch_execz 5
    dd 0xbedc0044    ; 009dc: s_mov_b32 s92, s68
    dd 0xbf884f9f    ; 009e0: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cb824, 0x0000003b    ; 009e4: buffer_load_b128 v[36:39], v59, s[92:95], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 009f0: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 009f4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c04ff, 0x0000ffff    ; 009f8: v_and_b32_e32 v6, 0xffff, v2
    dd 0x7c8804ff, 0x80010000    ; 00a00: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v2
    dd 0x360e06ff, 0x0000ffff    ; 00a08: v_and_b32_e32 v7, 0xffff, v3
    dd 0xd4440000, 0x020206ff, 0x80010000    ; 00a10: v_cmp_gt_i32_e64 s0, 0x80010000, v3
    dd 0x361008ff, 0x0000ffff    ; 00a1c: v_and_b32_e32 v8, 0xffff, v4
    dd 0xd4440001, 0x020208ff, 0x80010000    ; 00a24: v_cmp_gt_i32_e64 s1, 0x80010000, v4
    dd 0x36120aff, 0x0000ffff    ; 00a30: v_and_b32_e32 v9, 0xffff, v5
    dd 0xd4440002, 0x02020aff, 0x80010000    ; 00a38: v_cmp_gt_i32_e64 s2, 0x80010000, v5
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00a44: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00a50: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00a5c: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00a68: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00a74: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00a78: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00a7c: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00a80: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00a84: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00a88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00a8c: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 00a90: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00a94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00a98: s_and_saveexec_b32 s0, s1
    dd 0xbfa50007    ; 00a9c: s_cbranch_execz 7
    dd 0xbee00046    ; 00aa0: s_mov_b32 s96, s70
    dd 0xbee2005e    ; 00aa4: s_mov_b32 s98, s94
    dd 0xbee3005f    ; 00aa8: s_mov_b32 s99, s95
    dd 0xbf884f9f    ; 00aac: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cc002, 0x0000003b    ; 00ab0: buffer_load_b128 v[2:5], v59, s[96:99], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 00abc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00ac0: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c50ff, 0x0000ffff    ; 00ac4: v_and_b32_e32 v6, 0xffff, v40
    dd 0x7c8850ff, 0x80010000    ; 00acc: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v40
    dd 0x360e52ff, 0x0000ffff    ; 00ad4: v_and_b32_e32 v7, 0xffff, v41
    dd 0xd4440000, 0x020252ff, 0x80010000    ; 00adc: v_cmp_gt_i32_e64 s0, 0x80010000, v41
    dd 0x361054ff, 0x0000ffff    ; 00ae8: v_and_b32_e32 v8, 0xffff, v42
    dd 0xd4440001, 0x020254ff, 0x80010000    ; 00af0: v_cmp_gt_i32_e64 s1, 0x80010000, v42
    dd 0x361256ff, 0x0000ffff    ; 00afc: v_and_b32_e32 v9, 0xffff, v43
    dd 0xd4440002, 0x020256ff, 0x80010000    ; 00b04: v_cmp_gt_i32_e64 s2, 0x80010000, v43
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00b10: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00b1c: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00b28: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00b34: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00b40: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00b44: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00b48: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00b4c: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00b50: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00b54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00b58: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 00b5c: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00b60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00b64: s_and_saveexec_b32 s0, s1
    dd 0xbfa50006    ; 00b68: s_cbranch_execz 6
    dd 0xbeca005e    ; 00b6c: s_mov_b32 s74, s94
    dd 0xbecb005f    ; 00b70: s_mov_b32 s75, s95
    dd 0xbf884f9f    ; 00b74: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c9028, 0x0000003b    ; 00b78: buffer_load_b128 v[40:43], v59, s[72:75], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 00b84: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00b88: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c14ff, 0x0000ffff    ; 00b8c: v_and_b32_e32 v6, 0xffff, v10
    dd 0x7c8814ff, 0x80010000    ; 00b94: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v10
    dd 0x360e16ff, 0x0000ffff    ; 00b9c: v_and_b32_e32 v7, 0xffff, v11
    dd 0xd4440000, 0x020216ff, 0x80010000    ; 00ba4: v_cmp_gt_i32_e64 s0, 0x80010000, v11
    dd 0x361018ff, 0x0000ffff    ; 00bb0: v_and_b32_e32 v8, 0xffff, v12
    dd 0xbea30080    ; 00bb8: s_mov_b32 s35, 0
    dd 0xd4440001, 0x020218ff, 0x80010000    ; 00bbc: v_cmp_gt_i32_e64 s1, 0x80010000, v12
    dd 0x36121aff, 0x0000ffff    ; 00bc8: v_and_b32_e32 v9, 0xffff, v13
    dd 0xd4440002, 0x02021aff, 0x80010000    ; 00bd0: v_cmp_gt_i32_e64 s2, 0x80010000, v13
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00bdc: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00be8: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00bf4: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00c00: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00c0c: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00c10: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00c14: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00c18: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00c1c: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00c20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00c24: s_or_b32 s0, s1, s0
    dd 0x8c000002    ; 00c28: s_or_b32 s0, s2, s0
    dd 0xbf870009    ; 00c2c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe872000    ; 00c30: s_and_saveexec_b32 s7, s0
    dd 0xbfa5002e    ; 00c34: s_cbranch_execz 46
    dd 0xbee6005e    ; 00c38: s_mov_b32 s102, s94
    dd 0xbee7005f    ; 00c3c: s_mov_b32 s103, s95
    dd 0xbf884f9f    ; 00c40: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cc80a, 0x0000003b    ; 00c44: buffer_load_b128 v[10:13], v59, s[100:103], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 00c50: s_wait_loadcnt 0x0
    dd 0x360c14ff, 0x0000ffff    ; 00c54: v_and_b32_e32 v6, 0xffff, v10
    dd 0x360e16ff, 0x0000ffff    ; 00c5c: v_and_b32_e32 v7, 0xffff, v11
    dd 0x361018ff, 0x0000ffff    ; 00c64: v_and_b32_e32 v8, 0xffff, v12
    dd 0x36121aff, 0x0000ffff    ; 00c6c: v_and_b32_e32 v9, 0xffff, v13
    dd 0x7c8814ff, 0x80010000    ; 00c74: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v10
    dd 0xd4440000, 0x020216ff, 0x80010000    ; 00c7c: v_cmp_gt_i32_e64 s0, 0x80010000, v11
    dd 0xd4440001, 0x020218ff, 0x80010000    ; 00c88: v_cmp_gt_i32_e64 s1, 0x80010000, v12
    dd 0xd4440002, 0x02021aff, 0x80010000    ; 00c94: v_cmp_gt_i32_e64 s2, 0x80010000, v13
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00ca0: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00cac: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00cb8: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00cc4: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00cd0: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00cd4: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00cd8: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00cdc: s_or_b32 s2, s2, s6
    dd 0x8c000003    ; 00ce0: s_or_b32 s0, s3, s0
    dd 0xbf870499    ; 00ce4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00ce8: s_or_b32 s0, s1, s0
    dd 0x8c230002    ; 00cec: s_or_b32 s35, s2, s0
    dd 0xbfc50000    ; 00cf0: s_wait_xcnt 0x0
    dd 0x8c7e077e    ; 00cf4: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc00000    ; 00cf8: s_wait_loadcnt 0x0
    dd 0x360c48ff, 0x0000ffff    ; 00cfc: v_and_b32_e32 v6, 0xffff, v36
    dd 0x7c8848ff, 0x80010000    ; 00d04: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v36
    dd 0x360e4aff, 0x0000ffff    ; 00d0c: v_and_b32_e32 v7, 0xffff, v37
    dd 0xd4440000, 0x02024aff, 0x80010000    ; 00d14: v_cmp_gt_i32_e64 s0, 0x80010000, v37
    dd 0x36104cff, 0x0000ffff    ; 00d20: v_and_b32_e32 v8, 0xffff, v38
    dd 0xd4440001, 0x02024cff, 0x80010000    ; 00d28: v_cmp_gt_i32_e64 s1, 0x80010000, v38
    dd 0x36124eff, 0x0000ffff    ; 00d34: v_and_b32_e32 v9, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 00d3c: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x362c04ff, 0x0000ffff    ; 00d48: v_and_b32_e32 v22, 0xffff, v2
    dd 0xd4440003, 0x020204ff, 0x80010000    ; 00d50: v_cmp_gt_i32_e64 s3, 0x80010000, v2
    dd 0x362e06ff, 0x0000ffff    ; 00d5c: v_and_b32_e32 v23, 0xffff, v3
    dd 0xbeaa00c1    ; 00d64: s_mov_b32 s42, -1
    dd 0xd4440004, 0x020206ff, 0x80010000    ; 00d68: v_cmp_gt_i32_e64 s4, 0x80010000, v3
    dd 0x8c1d7e1d    ; 00d74: s_or_b32 s29, s29, exec_lo
    dd 0x365808ff, 0x0000ffff    ; 00d78: v_and_b32_e32 v44, 0xffff, v4
    dd 0xd4440005, 0x020208ff, 0x80010000    ; 00d80: v_cmp_gt_i32_e64 s5, 0x80010000, v4
    dd 0x365a0aff, 0x0000ffff    ; 00d8c: v_and_b32_e32 v45, 0xffff, v5
    dd 0xd4440006, 0x02020aff, 0x80010000    ; 00d94: v_cmp_gt_i32_e64 s6, 0x80010000, v5
    dd 0x365c50ff, 0x0000ffff    ; 00da0: v_and_b32_e32 v46, 0xffff, v40
    dd 0xd4440007, 0x020250ff, 0x80010000    ; 00da8: v_cmp_gt_i32_e64 s7, 0x80010000, v40
    dd 0x365e52ff, 0x0000ffff    ; 00db4: v_and_b32_e32 v47, 0xffff, v41
    dd 0xd4440008, 0x020252ff, 0x80010000    ; 00dbc: v_cmp_gt_i32_e64 s8, 0x80010000, v41
    dd 0x366054ff, 0x0000ffff    ; 00dc8: v_and_b32_e32 v48, 0xffff, v42
    dd 0xd4440009, 0x020254ff, 0x80010000    ; 00dd0: v_cmp_gt_i32_e64 s9, 0x80010000, v42
    dd 0x366256ff, 0x0000ffff    ; 00ddc: v_and_b32_e32 v49, 0xffff, v43
    dd 0xd444000a, 0x020256ff, 0x80010000    ; 00de4: v_cmp_gt_i32_e64 s10, 0x80010000, v43
    dd 0xd44a000b, 0x02020cff, 0x00008000    ; 00df0: v_cmp_eq_u32_e64 s11, 0x8000, v6
    dd 0xd44a000c, 0x02020eff, 0x00008000    ; 00dfc: v_cmp_eq_u32_e64 s12, 0x8000, v7
    dd 0xd44a000d, 0x020210ff, 0x00008000    ; 00e08: v_cmp_eq_u32_e64 s13, 0x8000, v8
    dd 0xd44a000e, 0x020212ff, 0x00008000    ; 00e14: v_cmp_eq_u32_e64 s14, 0x8000, v9
    dd 0xd44a000f, 0x02022cff, 0x00008000    ; 00e20: v_cmp_eq_u32_e64 s15, 0x8000, v22
    dd 0x8c0b0b6a    ; 00e2c: s_or_b32 s11, vcc_lo, s11
    dd 0x8c000c00    ; 00e30: s_or_b32 s0, s0, s12
    dd 0x8c010d01    ; 00e34: s_or_b32 s1, s1, s13
    dd 0x8c020e02    ; 00e38: s_or_b32 s2, s2, s14
    dd 0x8c030f03    ; 00e3c: s_or_b32 s3, s3, s15
    dd 0x8c000b00    ; 00e40: s_or_b32 s0, s0, s11
    dd 0x7c942eff, 0x00008000    ; 00e44: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v23
    dd 0x8c010001    ; 00e4c: s_or_b32 s1, s1, s0
    dd 0xd44a0000, 0x020258ff, 0x00008000    ; 00e50: v_cmp_eq_u32_e64 s0, 0x8000, v44
    dd 0x8c020102    ; 00e5c: s_or_b32 s2, s2, s1
    dd 0xd44a0001, 0x02025aff, 0x00008000    ; 00e60: v_cmp_eq_u32_e64 s1, 0x8000, v45
    dd 0x8c046a04    ; 00e6c: s_or_b32 s4, s4, vcc_lo
    dd 0x7c945cff, 0x00008000    ; 00e70: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v46
    dd 0x8c000005    ; 00e78: s_or_b32 s0, s5, s0
    dd 0x8c030304    ; 00e7c: s_or_b32 s3, s4, s3
    dd 0x8c010106    ; 00e80: s_or_b32 s1, s6, s1
    dd 0x8c000300    ; 00e84: s_or_b32 s0, s0, s3
    dd 0x8c036a07    ; 00e88: s_or_b32 s3, s7, vcc_lo
    dd 0x8c000001    ; 00e8c: s_or_b32 s0, s1, s0
    dd 0x7c945eff, 0x00008000    ; 00e90: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c020002    ; 00e98: s_or_b32 s2, s2, s0
    dd 0xd44a0000, 0x020260ff, 0x00008000    ; 00e9c: v_cmp_eq_u32_e64 s0, 0x8000, v48
    dd 0xd44a0001, 0x020262ff, 0x00008000    ; 00ea8: v_cmp_eq_u32_e64 s1, 0x8000, v49
    dd 0x8c046a08    ; 00eb4: s_or_b32 s4, s8, vcc_lo
    dd 0x8c000009    ; 00eb8: s_or_b32 s0, s9, s0
    dd 0x8c01010a    ; 00ebc: s_or_b32 s1, s10, s1
    dd 0x8c030304    ; 00ec0: s_or_b32 s3, s4, s3
    dd 0xbf870499    ; 00ec4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000300    ; 00ec8: s_or_b32 s0, s0, s3
    dd 0x8c000001    ; 00ecc: s_or_b32 s0, s1, s0
    dd 0xbf870499    ; 00ed0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000002    ; 00ed4: s_or_b32 s0, s2, s0
    dd 0x8c012300    ; 00ed8: s_or_b32 s1, s0, s35
    dd 0xbf870009    ; 00edc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00ee0: s_and_saveexec_b32 s0, s1
    dd 0xbfa5fe8a    ; 00ee4: s_cbranch_execz 65162
    dd 0x8112c112    ; 00ee8: s_add_co_i32 s18, s18, -1
    dd 0xbf870009    ; 00eec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068012    ; 00ef0: s_cmp_eq_u32 s18, 0
    dd 0x980180c1    ; 00ef4: s_cselect_b32 s1, -1, 0
    dd 0x911d7e1d    ; 00ef8: s_and_not1_b32 s29, s29, exec_lo
    dd 0x922a7e01    ; 00efc: s_or_not1_b32 s42, s1, exec_lo
    dd 0xbfa0fe83    ; 00f00: s_branch 65155
    dd 0xbfc00003    ; 00f04: s_wait_loadcnt 0x3
    dd 0xcf455081, 0x00010081, 0x01000102    ; 00f08: v_dual_lshlrev_b32 v2, 1, v1 :: v_dual_lshrrev_b32 v1, 1, v1
    dd 0x7e2e0280    ; 00f14: v_mov_b32_e32 v23, 0
    dd 0xbe800080    ; 00f18: s_mov_b32 s0, 0
    dd 0x7e300280    ; 00f1c: v_mov_b32_e32 v24, 0
    dd 0xbf870003    ; 00f20: s_delay_alu instid0(VALU_DEP_3)
    dd 0xd6350006, 0x0409fe1c, 0x00001020    ; 00f24: v_mad_u32 v6, s28, 0x1020, v2
    dd 0x8b038626    ; 00f30: s_and_b32 s3, s38, 6
    dd 0xbfc70000    ; 00f34: s_wait_kmcnt 0x0
    dd 0xbe810000    ; 00f38: s_mov_b32 s1, s0
    dd 0x7e320280    ; 00f3c: v_mov_b32_e32 v25, 0
    dd 0x84048226    ; 00f40: s_lshl_b32 s4, s38, 2
    dd 0xbe820000    ; 00f44: s_mov_b32 s2, s0
    dd 0x84058203    ; 00f48: s_lshl_b32 s5, s3, 2
    dd 0xbe830000    ; 00f4c: s_mov_b32 s3, s0
    dd 0xd60b0007, 0x00154901    ; 00f50: v_mad_u32_u24 v7, v1, 36, s5
    dd 0x8c048404    ; 00f58: s_or_b32 s4, s4, 4
    dd 0x7e083a02    ; 00f5c: v_mov_b64_e32 v[4:5], s[2:3]
    dd 0x7e043a00    ; 00f60: v_mov_b64_e32 v[2:3], s[0:1]
    dd 0xd60b0001, 0x00114901    ; 00f64: v_mad_u32_u24 v1, v1, 36, s4
    dd 0xbf881f9f    ; 00f6c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c2400, 0x00000206    ; 00f70: ds_store_b128 v6, v[2:5] offset:9216
    dd 0xdb7c2800, 0x00000206    ; 00f78: ds_store_b128 v6, v[2:5] offset:10240
    dd 0xdb7c2c00, 0x00000206    ; 00f80: ds_store_b128 v6, v[2:5] offset:11264
    dd 0xdb7c3000, 0x00000206    ; 00f88: ds_store_b128 v6, v[2:5] offset:12288
    dd 0xbf880f9f    ; 00f90: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001701    ; 00f94: ds_store_b32 v1, v23
    dd 0xd8380900, 0x00171707    ; 00f9c: ds_store_2addr_b32 v7, v23, v23 offset1:9
    dd 0xd8381209, 0x00171701    ; 00fa4: ds_store_2addr_b32 v1, v23, v23 offset0:9 offset1:18
    dd 0xd8381b12, 0x00171707    ; 00fac: ds_store_2addr_b32 v7, v23, v23 offset0:18 offset1:27
    dd 0xd834006c, 0x00001701    ; 00fb4: ds_store_b32 v1, v23 offset:108
    dd 0xbed60136    ; 00fbc: s_mov_b64 s[86:87], s[54:55]
    dd 0xbed40134    ; 00fc0: s_mov_b64 s[84:85], s[52:53]
    dd 0xbece012e    ; 00fc4: s_mov_b64 s[78:79], s[46:47]
    dd 0xbed20132    ; 00fc8: s_mov_b64 s[82:83], s[50:51]
    dd 0xbedb003b    ; 00fcc: s_mov_b32 s91, s59
    dd 0xbfa004d7    ; 00fd0: s_branch 1239
    dd 0x8c7e117e    ; 00fd4: s_or_b32 exec_lo, exec_lo, s17
    dd 0x8d00c113    ; 00fd8: s_xor_b32 s0, s19, -1
    dd 0xbf870499    ; 00fdc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe812000    ; 00fe0: s_and_saveexec_b32 s1, s0
    dd 0x8d00017e    ; 00fe4: s_xor_b32 s0, exec_lo, s1
    dd 0xbfa50018    ; 00fe8: s_cbranch_execz 24
    dd 0xca100124, 0x2c2c0102    ; 00fec: v_dual_mov_b32 v44, v36 :: v_dual_mov_b32 v45, v2
    dd 0xca100128, 0x2e2e010a    ; 00ff4: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v47, v10
    dd 0xca100125, 0x34340103    ; 00ffc: v_dual_mov_b32 v52, v37 :: v_dual_mov_b32 v53, v3
    dd 0xca100129, 0x3636010b    ; 01004: v_dual_mov_b32 v54, v41 :: v_dual_mov_b32 v55, v11
    dd 0xca100126, 0x30300104    ; 0100c: v_dual_mov_b32 v48, v38 :: v_dual_mov_b32 v49, v4
    dd 0xca10012a, 0x3232010c    ; 01014: v_dual_mov_b32 v50, v42 :: v_dual_mov_b32 v51, v12
    dd 0xca100127, 0x06060105    ; 0101c: v_dual_mov_b32 v6, v39 :: v_dual_mov_b32 v7, v5
    dd 0xca10012b, 0x0808010d    ; 01024: v_dual_mov_b32 v8, v43 :: v_dual_mov_b32 v9, v13
    dd 0x8b6a277e    ; 0102c: s_and_b32 vcc_lo, exec_lo, s39
    dd 0xbfa40006    ; 01030: s_cbranch_vccnz 6
    dd 0xca100080, 0x16160081    ; 01034: v_dual_mov_b32 v22, 0 :: v_dual_mov_b32 v23, 1
    dd 0xbf880f9f    ; 0103c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068024, 0x0b8c0000, 0x00000016    ; 01040: global_store_b32 v22, v23, s[36:37] scope:SCOPE_SYS
    dd 0xbfc50000    ; 0104c: s_wait_xcnt 0x0
    dd 0xbe803000    ; 01050: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50014    ; 01054: s_cbranch_execz 20
    dd 0xca100124, 0x2c2c0102    ; 01058: v_dual_mov_b32 v44, v36 :: v_dual_mov_b32 v45, v2
    dd 0xca100128, 0x2e2e010a    ; 01060: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v47, v10
    dd 0xca100125, 0x08080103    ; 01068: v_dual_mov_b32 v8, v37 :: v_dual_mov_b32 v9, v3
    dd 0xcf208129, 0x00000126, 0x3000000a    ; 01070: v_dual_mov_b32 v10, v41 :: v_dual_mov_b32 v48, v38
    dd 0xca100104, 0x3132012a    ; 0107c: v_dual_mov_b32 v49, v4 :: v_dual_mov_b32 v50, v42
    dd 0xca10010c, 0x33040127    ; 01084: v_dual_mov_b32 v51, v12 :: v_dual_mov_b32 v4, v39
    dd 0xca10012b, 0x0606010d    ; 0108c: v_dual_mov_b32 v6, v43 :: v_dual_mov_b32 v7, v13
    dd 0xbf8701a4    ; 01094: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6c3b0a    ; 01098: v_mov_b64_e32 v[54:55], v[10:11]
    dd 0x7e683b08    ; 0109c: v_mov_b64_e32 v[52:53], v[8:9]
    dd 0x7e103b06    ; 010a0: v_mov_b64_e32 v[8:9], v[6:7]
    dd 0x7e0c3b04    ; 010a4: v_mov_b64_e32 v[6:7], v[4:5]
    dd 0x8c7e007e    ; 010a8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 010ac: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e107e    ; 010b0: s_or_b32 exec_lo, exec_lo, s16
    dd 0x328e0281    ; 010b4: v_lshrrev_b32_e32 v71, 1, v1
    dd 0xcc3d1002, 0x1a01e52c    ; 010b8: v_fma_mix_f32_bf16 v2, v44, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1a01e52c    ; 010c0: v_fma_mix_f32_bf16 v3, v44, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1a01e534    ; 010c8: v_fma_mix_f32_bf16 v4, v52, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1a01e534    ; 010d0: v_fma_mix_f32_bf16 v5, v52, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1a01e530    ; 010d8: v_fma_mix_f32_bf16 v10, v48, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1a01e530    ; 010e0: v_fma_mix_f32_bf16 v11, v48, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1a01e506    ; 010e8: v_fma_mix_f32_bf16 v12, v6, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1a01e506    ; 010f0: v_fma_mix_f32_bf16 v6, v6, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e52d    ; 010f8: v_fma_mix_f32_bf16 v2, v45, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c0de52d    ; 01100: v_fma_mix_f32_bf16 v3, v45, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e535    ; 01108: v_fma_mix_f32_bf16 v4, v53, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c15e535    ; 01110: v_fma_mix_f32_bf16 v5, v53, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c29e531    ; 01118: v_fma_mix_f32_bf16 v10, v49, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1c2de531    ; 01120: v_fma_mix_f32_bf16 v11, v49, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1c31e507    ; 01128: v_fma_mix_f32_bf16 v12, v7, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c19e507    ; 01130: v_fma_mix_f32_bf16 v6, v7, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e52e    ; 01138: v_fma_mix_f32_bf16 v2, v46, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c0de52e    ; 01140: v_fma_mix_f32_bf16 v3, v46, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e536    ; 01148: v_fma_mix_f32_bf16 v4, v54, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c15e536    ; 01150: v_fma_mix_f32_bf16 v5, v54, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c29e532    ; 01158: v_fma_mix_f32_bf16 v7, v50, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbedc0044    ; 01160: s_mov_b32 s92, s68
    dd 0xcc3d180a, 0x1c2de532    ; 01164: v_fma_mix_f32_bf16 v10, v50, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee00046    ; 0116c: s_mov_b32 s96, s70
    dd 0xcc3d100b, 0x1c31e508    ; 01170: v_fma_mix_f32_bf16 v11, v8, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbee2005e    ; 01178: s_mov_b32 s98, s94
    dd 0xcc3d1806, 0x1c19e508    ; 0117c: v_fma_mix_f32_bf16 v6, v8, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee3005f    ; 01184: s_mov_b32 s99, s95
    dd 0xcc3d1008, 0x1c09e52f    ; 01188: v_fma_mix_f32_bf16 v8, v47, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbeca005e    ; 01190: s_mov_b32 s74, s94
    dd 0xcc3d1803, 0x1c0de52f    ; 01194: v_fma_mix_f32_bf16 v3, v47, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbecb005f    ; 0119c: s_mov_b32 s75, s95
    dd 0xcc3d1004, 0x1c11e537    ; 011a0: v_fma_mix_f32_bf16 v4, v55, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbee6005e    ; 011a8: s_mov_b32 s102, s94
    dd 0xcc3d1805, 0x1c15e537    ; 011ac: v_fma_mix_f32_bf16 v5, v55, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee7005f    ; 011b4: s_mov_b32 s103, s95
    dd 0xcc3d1049, 0x1c1de533    ; 011b8: v_fma_mix_f32_bf16 v73, v51, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8400ff, 0x80008000    ; 011c0: s_mov_b32 s4, 0x80008000
    dd 0xcc3d1856, 0x1c29e533    ; 011c8: v_fma_mix_f32_bf16 v86, v51, 1.0, v10 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe850004    ; 011d0: s_mov_b32 s5, s4
    dd 0xbe810080    ; 011d4: s_mov_b32 s1, 0
    dd 0xbe860004    ; 011d8: s_mov_b32 s6, s4
    dd 0xcc3d105c, 0x1c2de509    ; 011dc: v_fma_mix_f32_bf16 v92, v9, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0x8b028626    ; 011e4: s_and_b32 s2, s38, 6
    dd 0xbe870004    ; 011e8: s_mov_b32 s7, s4
    dd 0xcc3d185d, 0x1c19e509    ; 011ec: v_fma_mix_f32_bf16 v93, v9, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x84008226    ; 011f4: s_lshl_b32 s0, s38, 2
    dd 0x7e583a06    ; 011f8: v_mov_b64_e32 v[44:45], s[6:7]
    dd 0x7e543a04    ; 011fc: v_mov_b64_e32 v[42:43], s[4:5]
    dd 0xbf880f9f    ; 01200: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408cb82a, 0x0000003b    ; 01204: buffer_store_b128 v[42:45], v59, s[92:95], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408cc02a, 0x0000003b    ; 01210: buffer_store_b128 v[42:45], v59, s[96:99], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c902a, 0x0000003b    ; 0121c: buffer_store_b128 v[42:45], v59, s[72:75], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408cc82a, 0x0000003b    ; 01228: buffer_store_b128 v[42:45], v59, s[100:103], null offen scope:SCOPE_SYS
    dd 0xd6100007, 0x02052108    ; 01234: v_bfe_u32 v7, v8, 16, 1
    dd 0xd6100009, 0x02052103    ; 0123c: v_bfe_u32 v9, v3, 16, 1
    dd 0x30043890    ; 01244: v_lshlrev_b32_e32 v2, 16, v28
    dd 0x300c3090    ; 01248: v_lshlrev_b32_e32 v6, 16, v24
    dd 0xbfc00000    ; 0124c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 01250: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf451090, 0x00200090, 0x16000e0a    ; 01254: v_dual_lshlrev_b32 v10, 16, v32 :: v_dual_lshlrev_b32 v22, 16, v14
    dd 0x363838ff, 0xffff0000    ; 01260: v_and_b32_e32 v28, 0xffff0000, v28
    dd 0x363030ff, 0xffff0000    ; 01268: v_and_b32_e32 v24, 0xffff0000, v24
    dd 0x365040ff, 0xffff0000    ; 01270: v_and_b32_e32 v40, 0xffff0000, v32
    dd 0x361c1cff, 0xffff0000    ; 01278: v_and_b32_e32 v14, 0xffff0000, v14
    dd 0xd610000b, 0x02052104    ; 01280: v_bfe_u32 v11, v4, 16, 1
    dd 0xd610000c, 0x02052105    ; 01288: v_bfe_u32 v12, v5, 16, 1
    dd 0x305c3a90    ; 01290: v_lshlrev_b32_e32 v46, 16, v29
    dd 0x30603290    ; 01294: v_lshlrev_b32_e32 v48, 16, v25
    dd 0xcf451090, 0x00210090, 0x34000f32    ; 01298: v_dual_lshlrev_b32 v50, 16, v33 :: v_dual_lshlrev_b32 v52, 16, v15
    dd 0x366c3aff, 0xffff0000    ; 012a4: v_and_b32_e32 v54, 0xffff0000, v29
    dd 0x367832ff, 0xffff0000    ; 012ac: v_and_b32_e32 v60, 0xffff0000, v25
    dd 0x367c42ff, 0xffff0000    ; 012b4: v_and_b32_e32 v62, 0xffff0000, v33
    dd 0x36801eff, 0xffff0000    ; 012bc: v_and_b32_e32 v64, 0xffff0000, v15
    dd 0xd6550007, 0x03fe0f08, 0x00007fff    ; 012c4: v_add3_u32 v7, v8, v7, 0x7fff
    dd 0xd6550003, 0x03fe1303, 0x00007fff    ; 012d0: v_add3_u32 v3, v3, v9, 0x7fff
    dd 0xd6550008, 0x03fe1704, 0x00007fff    ; 012dc: v_add3_u32 v8, v4, v11, 0x7fff
    dd 0xd6550009, 0x03fe1905, 0x00007fff    ; 012e8: v_add3_u32 v9, v5, v12, 0x7fff
    dd 0x7e083a56    ; 012f4: v_mov_b64_e32 v[4:5], s[86:87]
    dd 0x36840eff, 0xffff0000    ; 012f8: v_and_b32_e32 v66, 0xffff0000, v7
    dd 0x368806ff, 0xffff0000    ; 01300: v_and_b32_e32 v68, 0xffff0000, v3
    dd 0x368c10ff, 0xffff0000    ; 01308: v_and_b32_e32 v70, 0xffff0000, v8
    dd 0x369012ff, 0xffff0000    ; 01310: v_and_b32_e32 v72, 0xffff0000, v9
    dd 0xcc28404a, 0x0a022d04    ; 01318: v_pk_mul_f32 v[74:75], v[4:5], v[22:23] op_sel_hi:[1,0]
    dd 0xbfc50000    ; 01320: s_wait_xcnt 0x0
    dd 0xcc28402a, 0x0a021d04    ; 01324: v_pk_mul_f32 v[42:43], v[4:5], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a026904    ; 0132c: v_pk_mul_f32 v[44:45], v[4:5], v[52:53] op_sel_hi:[1,0]
    dd 0xcc28404c, 0x0a028104    ; 01334: v_pk_mul_f32 v[76:77], v[4:5], v[64:65] op_sel_hi:[1,0]
    dd 0x7e483a54    ; 0133c: v_mov_b64_e32 v[36:37], s[84:85]
    dd 0x7e103a5a    ; 01340: v_mov_b64_e32 v[8:9], s[90:91]
    dd 0x7e4c3a58    ; 01344: v_mov_b64_e32 v[38:39], s[88:89]
    dd 0x7e183a16    ; 01348: v_mov_b64_e32 v[12:13], s[22:23]
    dd 0x7e403a14    ; 0134c: v_mov_b64_e32 v[32:33], s[20:21]
    dd 0xcc284016, 0x0a022d24    ; 01350: v_pk_mul_f32 v[22:23], v[36:37], v[22:23] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a021d24    ; 01358: v_pk_mul_f32 v[14:15], v[36:37], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28404e, 0x0a021526    ; 01360: v_pk_mul_f32 v[78:79], v[38:39], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284050, 0x0a025126    ; 01368: v_pk_mul_f32 v[80:81], v[38:39], v[40:41] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a021508    ; 01370: v_pk_mul_f32 v[10:11], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284052, 0x0a020d20    ; 01378: v_pk_mul_f32 v[82:83], v[32:33], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284054, 0x0a023120    ; 01380: v_pk_mul_f32 v[84:85], v[32:33], v[24:25] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a025108    ; 01388: v_pk_mul_f32 v[40:41], v[8:9], v[40:41] op_sel_hi:[1,0]
    dd 0xcc29400e, 0x1a02a10e    ; 01390: v_pk_add_f32 v[14:15], v[14:15], v[80:81]
    dd 0xcc294016, 0x1a029d16    ; 01398: v_pk_add_f32 v[22:23], v[22:23], v[78:79]
    dd 0xcc284006, 0x0a020d0c    ; 013a0: v_pk_mul_f32 v[6:7], v[12:13], v[6:7] op_sel_hi:[1,0]
    dd 0xcc29400a, 0x1a02154a    ; 013a8: v_pk_add_f32 v[10:11], v[74:75], v[10:11]
    dd 0xcc294028, 0x1a02512a    ; 013b0: v_pk_add_f32 v[40:41], v[42:43], v[40:41]
    dd 0xcc284018, 0x0a02310c    ; 013b8: v_pk_mul_f32 v[24:25], v[12:13], v[24:25] op_sel_hi:[1,0]
    dd 0xcc294016, 0x1a022d52    ; 013c0: v_pk_add_f32 v[22:23], v[82:83], v[22:23]
    dd 0xcc29400e, 0x1a021d54    ; 013c8: v_pk_add_f32 v[14:15], v[84:85], v[14:15]
    dd 0xcc294006, 0x1a021506    ; 013d0: v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    dd 0xcc28400a, 0x0a026924    ; 013d8: v_pk_mul_f32 v[10:11], v[36:37], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294018, 0x1a025118    ; 013e0: v_pk_add_f32 v[24:25], v[24:25], v[40:41]
    dd 0xcc284028, 0x0a026508    ; 013e8: v_pk_mul_f32 v[40:41], v[8:9], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a026526    ; 013f0: v_pk_mul_f32 v[50:51], v[38:39], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a02610c    ; 013f8: v_pk_mul_f32 v[52:53], v[12:13], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a026120    ; 01400: v_pk_mul_f32 v[48:49], v[32:33], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a028124    ; 01408: v_pk_mul_f32 v[64:65], v[36:37], v[64:65] op_sel_hi:[1,0]
    dd 0xcc294028, 0x1a02512c    ; 01410: v_pk_add_f32 v[40:41], v[44:45], v[40:41]
    dd 0xcc29400a, 0x1a02650a    ; 01418: v_pk_add_f32 v[10:11], v[10:11], v[50:51]
    dd 0xcc284032, 0x0a027d26    ; 01420: v_pk_mul_f32 v[50:51], v[38:39], v[62:63] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a027d08    ; 01428: v_pk_mul_f32 v[62:63], v[8:9], v[62:63] op_sel_hi:[1,0]
    dd 0xcc28404a, 0x0a02790c    ; 01430: v_pk_mul_f32 v[74:75], v[12:13], v[60:61] op_sel_hi:[1,0]
    dd 0xcc294034, 0x1a025134    ; 01438: v_pk_add_f32 v[52:53], v[52:53], v[40:41]
    dd 0xcc29400a, 0x1a021530    ; 01440: v_pk_add_f32 v[10:11], v[48:49], v[10:11]
    dd 0xcc294030, 0x1a026540    ; 01448: v_pk_add_f32 v[48:49], v[64:65], v[50:51]
    dd 0xcc294032, 0x1a027d4c    ; 01450: v_pk_add_f32 v[50:51], v[76:77], v[62:63]
    dd 0xcc28403c, 0x0a027920    ; 01458: v_pk_mul_f32 v[60:61], v[32:33], v[60:61] op_sel_hi:[1,0]
    dd 0x7e7c3a1a    ; 01460: v_mov_b64_e32 v[62:63], s[26:27]
    dd 0x7e803a18    ; 01464: v_mov_b64_e32 v[64:65], s[24:25]
    dd 0x7e503a50    ; 01468: v_mov_b64_e32 v[40:41], s[80:81]
    dd 0xcc294032, 0x1a02654a    ; 0146c: v_pk_add_f32 v[50:51], v[74:75], v[50:51]
    dd 0xcc294030, 0x1a02613c    ; 01474: v_pk_add_f32 v[48:49], v[60:61], v[48:49]
    dd 0xcc28403c, 0x0a02053e    ; 0147c: v_pk_mul_f32 v[60:61], v[62:63], v[2:3] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a020540    ; 01484: v_pk_mul_f32 v[2:3], v[64:65], v[2:3] op_sel_hi:[1,0]
    dd 0xcc28404a, 0x0a023940    ; 0148c: v_pk_mul_f32 v[74:75], v[64:65], v[28:29] op_sel_hi:[1,0]
    dd 0xcc28404c, 0x0a028528    ; 01494: v_pk_mul_f32 v[76:77], v[40:41], v[66:67] op_sel_hi:[1,0]
    dd 0xcc28404e, 0x0a028928    ; 0149c: v_pk_mul_f32 v[78:79], v[40:41], v[68:69] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a02393e    ; 014a4: v_pk_mul_f32 v[28:29], v[62:63], v[28:29] op_sel_hi:[1,0]
    dd 0xcc294002, 0x1a022d02    ; 014ac: v_pk_add_f32 v[2:3], v[2:3], v[22:23]
    dd 0xcc29400e, 0x1a021d4a    ; 014b4: v_pk_add_f32 v[14:15], v[74:75], v[14:15]
    dd 0xcc294016, 0x1a020d3c    ; 014bc: v_pk_add_f32 v[22:23], v[60:61], v[6:7]
    dd 0xcc284006, 0x0a025d3e    ; 014c4: v_pk_mul_f32 v[6:7], v[62:63], v[46:47] op_sel_hi:[1,0]
    dd 0xcc29403c, 0x1a02311c    ; 014cc: v_pk_add_f32 v[60:61], v[28:29], v[24:25]
    dd 0xcc294002, 0x1a029902    ; 014d4: v_pk_add_f32 v[2:3], v[2:3], v[76:77]
    dd 0xcc29400e, 0x1a029d0e    ; 014dc: v_pk_add_f32 v[14:15], v[14:15], v[78:79]
    dd 0xcc284018, 0x0a025d40    ; 014e4: v_pk_mul_f32 v[24:25], v[64:65], v[46:47] op_sel_hi:[1,0]
    dd 0xcc29402e, 0x1a026906    ; 014ec: v_pk_add_f32 v[46:47], v[6:7], v[52:53]
    dd 0xcc284006, 0x0a028d28    ; 014f4: v_pk_mul_f32 v[6:7], v[40:41], v[70:71] op_sel_hi:[1,0]
    dd 0xd610001c, 0x02052102    ; 014fc: v_bfe_u32 v28, v2, 16, 1
    dd 0xd610001d, 0x02052103    ; 01504: v_bfe_u32 v29, v3, 16, 1
    dd 0xd6100034, 0x0205210f    ; 0150c: v_bfe_u32 v52, v15, 16, 1
    dd 0xd6100035, 0x0205210e    ; 01514: v_bfe_u32 v53, v14, 16, 1
    dd 0xcc29400a, 0x1a021518    ; 0151c: v_pk_add_f32 v[10:11], v[24:25], v[10:11]
    dd 0xd6550002, 0x03fe3902, 0x00007fff    ; 01524: v_add3_u32 v2, v2, v28, 0x7fff
    dd 0xd6550003, 0x03fe3b03, 0x00007fff    ; 01530: v_add3_u32 v3, v3, v29, 0x7fff
    dd 0xd6550018, 0x03fe690f, 0x00007fff    ; 0153c: v_add3_u32 v24, v15, v52, 0x7fff
    dd 0xd6550019, 0x03fe6b0e, 0x00007fff    ; 01548: v_add3_u32 v25, v14, v53, 0x7fff
    dd 0xcc29400a, 0x1a020d0a    ; 01554: v_pk_add_f32 v[10:11], v[10:11], v[6:7]
    dd 0xcc3d1806, 0x9a020502    ; 0155c: v_fma_mix_f32_bf16 v6, v2, v2, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x9a020703    ; 01564: v_fma_mix_f32_bf16 v7, v3, v3, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d181c, 0x9a023118    ; 0156c: v_fma_mix_f32_bf16 v28, v24, v24, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d181d, 0x9a023319    ; 01574: v_fma_mix_f32_bf16 v29, v25, v25, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8300ff, 0xffff0000    ; 0157c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 01584: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0f400337    ; 01588: v_dual_lshrrev_b32 v55, 16, v2 :: v_dual_bitop2_b32 v15, s3, v3 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01594: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x00030003, 0x0e400202    ; 0159c: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v14, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 015a8: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 015b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf112106, 0x001d0003, 0x35401803    ; 015b4: v_dual_add_f32 v3, v6, v29 :: v_dual_bitop2_b32 v53, s3, v24 bitop3:0x40
    dd 0x366832ff, 0xffff0000    ; 015c0: v_and_b32_e32 v52, 0xffff0000, v25
    dd 0xd6100018, 0x0205210a    ; 015c8: v_bfe_u32 v24, v10, 16, 1
    dd 0xd6100019, 0x0205210b    ; 015d0: v_bfe_u32 v25, v11, 16, 1
    dd 0xcf112107, 0x00030135, 0x02540203    ; 015d8: v_dual_add_f32 v3, v7, v3 :: v_dual_bitop2_b32 v2, v53, v2 bitop3:0x54
    dd 0xbf870214    ; 015e4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x380c6f34    ; 015e8: v_or_b32_e32 v6, v52, v55
    dd 0xd6550007, 0x03fe310a, 0x00007fff    ; 015ec: v_add3_u32 v7, v10, v24, 0x7fff
    dd 0xbf870214    ; 015f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd655001d, 0x03fe330b, 0x00007fff    ; 015fc: v_add3_u32 v29, v11, v25, 0x7fff
    dd 0x0606071c    ; 01608: v_add_f32_e32 v3, v28, v3
    dd 0xcc28400a, 0x0a026d40    ; 0160c: v_pk_mul_f32 v[10:11], v[64:65], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026d3e    ; 01614: v_pk_mul_f32 v[24:25], v[62:63], v[54:55] op_sel_hi:[1,0]
    dd 0xbe8300ff, 0xffff0000    ; 0161c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 01624: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x3640074c    ; 01628: v_dual_lshrrev_b32 v76, 16, v7 :: v_dual_bitop2_b32 v54, s3, v7 bitop3:0x40
    dd 0x366e3aff, 0xffff0000    ; 01634: v_and_b32_e32 v55, 0xffff0000, v29
    dd 0xcc3d184d, 0x9a020f07    ; 0163c: v_fma_mix_f32_bf16 v77, v7, v7, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x329c3a90    ; 01644: v_lshrrev_b32_e32 v78, 16, v29
    dd 0xcc3d184f, 0x9a023b1d    ; 01648: v_fma_mix_f32_bf16 v79, v29, v29, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc294032, 0x1a026518    ; 01650: v_pk_add_f32 v[50:51], v[24:25], v[50:51]
    dd 0xcc29400a, 0x1a02610a    ; 01658: v_pk_add_f32 v[10:11], v[10:11], v[48:49]
    dd 0xcc284030, 0x0a029128    ; 01660: v_pk_mul_f32 v[48:49], v[40:41], v[72:73] op_sel_hi:[1,0]
    dd 0x7e943a52    ; 01668: v_mov_b64_e32 v[74:75], s[82:83]
    dd 0x7e303a4e    ; 0166c: v_mov_b64_e32 v[24:25], s[78:79]
    dd 0x7e383a4c    ; 01670: v_mov_b64_e32 v[28:29], s[76:77]
    dd 0x84028202    ; 01674: s_lshl_b32 s2, s2, 2
    dd 0xcc294030, 0x1a02610a    ; 01678: v_pk_add_f32 v[48:49], v[10:11], v[48:49]
    dd 0xd60b0064, 0x00094947    ; 01680: v_mad_u32_u24 v100, v71, 36, s2
    dd 0xcc28400a, 0x0a02894a    ; 01688: v_pk_mul_f32 v[10:11], v[74:75], v[68:69] op_sel_hi:[1,0]
    dd 0xbf870004    ; 01690: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284044, 0x1a021d1c    ; 01694: v_pk_mul_f32 v[68:69], v[28:29], v[14:15]
    dd 0xcc284036, 0x1a026d1c    ; 0169c: v_pk_mul_f32 v[54:55], v[28:29], v[54:55]
    dd 0xcc28400e, 0x0a02854a    ; 016a4: v_pk_mul_f32 v[14:15], v[74:75], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284034, 0x1a02691c    ; 016ac: v_pk_mul_f32 v[52:53], v[28:29], v[52:53]
    dd 0xcc29400a, 0x1a02153c    ; 016b4: v_pk_add_f32 v[10:11], v[60:61], v[10:11]
    dd 0xcc28403c, 0x0a028d4a    ; 016bc: v_pk_mul_f32 v[60:61], v[74:75], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284042, 0x0a02914a    ; 016c4: v_pk_mul_f32 v[66:67], v[74:75], v[72:73] op_sel_hi:[1,0]
    dd 0xcc29400e, 0x1a021d16    ; 016cc: v_pk_add_f32 v[14:15], v[22:23], v[14:15]
    dd 0xd6100007, 0x02052131    ; 016d4: v_bfe_u32 v7, v49, 16, 1
    dd 0xd6100046, 0x0205210b    ; 016dc: v_bfe_u32 v70, v11, 16, 1
    dd 0xd6100048, 0x0205210a    ; 016e4: v_bfe_u32 v72, v10, 16, 1
    dd 0xcc294016, 0x1a02792e    ; 016ec: v_pk_add_f32 v[22:23], v[46:47], v[60:61]
    dd 0xd610002e, 0x0205210f    ; 016f4: v_bfe_u32 v46, v15, 16, 1
    dd 0xd610002f, 0x0205210e    ; 016fc: v_bfe_u32 v47, v14, 16, 1
    dd 0xd655000b, 0x03fe8d0b, 0x00007fff    ; 01704: v_add3_u32 v11, v11, v70, 0x7fff
    dd 0xd655003c, 0x03fe910a, 0x00007fff    ; 01710: v_add3_u32 v60, v10, v72, 0x7fff
    dd 0xd6100046, 0x02052117    ; 0171c: v_bfe_u32 v70, v23, 16, 1
    dd 0xd655000f, 0x03fe5d0f, 0x00007fff    ; 01724: v_add3_u32 v15, v15, v46, 0x7fff
    dd 0xd655000e, 0x03fe5f0e, 0x00007fff    ; 01730: v_add3_u32 v14, v14, v47, 0x7fff
    dd 0xcc3d1848, 0x9a02170b    ; 0173c: v_fma_mix_f32_bf16 v72, v11, v11, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1850, 0x9a02793c    ; 01744: v_fma_mix_f32_bf16 v80, v60, v60, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x365e16ff, 0xffff0000    ; 0174c: v_and_b32_e32 v47, 0xffff0000, v11
    dd 0xcc3d1851, 0x9a021f0f    ; 01754: v_fma_mix_f32_bf16 v81, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182e, 0x9a021d0e    ; 0175c: v_fma_mix_f32_bf16 v46, v14, v14, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x36161eff, 0xffff0000    ; 01764: v_and_b32_e32 v11, 0xffff0000, v15
    dd 0x36141cff, 0xffff0000    ; 0176c: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xcf555090, 0x000e0090, 0x0f000f0e    ; 01774: v_dual_lshrrev_b32 v14, 16, v14 :: v_dual_lshrrev_b32 v15, 16, v15
    dd 0xbe8200ff, 0xffff0000    ; 01780: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 01788: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf11212e, 0x00030002, 0x2e403c03    ; 0178c: v_dual_add_f32 v3, v46, v3 :: v_dual_bitop2_b32 v46, s2, v60 bitop3:0x40
    dd 0xcc28403c, 0x1a021518    ; 01798: v_pk_mul_f32 v[60:61], v[24:25], v[10:11]
    dd 0xd610000b, 0x02052116    ; 017a0: v_bfe_u32 v11, v22, 16, 1
    dd 0x38141f2f    ; 017a8: v_or_b32_e32 v10, v47, v15
    dd 0xbf870224    ; 017ac: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf112150, 0x0003012e, 0x0e540e03    ; 017b0: v_dual_add_f32 v3, v80, v3 :: v_dual_bitop2_b32 v14, v46, v14 bitop3:0x54
    dd 0xcc28402e, 0x1a025d18    ; 017bc: v_pk_mul_f32 v[46:47], v[24:25], v[46:47]
    dd 0xd655000b, 0x03fe1716, 0x00007fff    ; 017c4: v_add3_u32 v11, v22, v11, 0x7fff
    dd 0xd655000f, 0x03fe8d17, 0x00007fff    ; 017d0: v_add3_u32 v15, v23, v70, 0x7fff
    dd 0xbf870004    ; 017dc: s_delay_alu instid0(VALU_DEP_4)
    dd 0x06060751    ; 017e0: v_add_f32_e32 v3, v81, v3
    dd 0xcc294016, 0x1a028532    ; 017e4: v_pk_add_f32 v[22:23], v[50:51], v[66:67]
    dd 0xd6100042, 0x02052130    ; 017ec: v_bfe_u32 v66, v48, 16, 1
    dd 0x366416ff, 0xffff0000    ; 017f4: v_and_b32_e32 v50, 0xffff0000, v11
    dd 0x36661eff, 0xffff0000    ; 017fc: v_and_b32_e32 v51, 0xffff0000, v15
    dd 0x068c0748    ; 01804: v_add_f32_e32 v70, v72, v3
    dd 0x32901690    ; 01808: v_lshrrev_b32_e32 v72, 16, v11
    dd 0xcc3d1850, 0x9a02170b    ; 0180c: v_fma_mix_f32_bf16 v80, v11, v11, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32161e90    ; 01814: v_lshrrev_b32_e32 v11, 16, v15
    dd 0xcc3d1851, 0x9a021f0f    ; 01818: v_fma_mix_f32_bf16 v81, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc284032, 0x1a026518    ; 01820: v_pk_mul_f32 v[50:51], v[24:25], v[50:51]
    dd 0xd6100003, 0x02052117    ; 01828: v_bfe_u32 v3, v23, 16, 1
    dd 0xd610000f, 0x02052116    ; 01830: v_bfe_u32 v15, v22, 16, 1
    dd 0xd6550042, 0x03fe8530, 0x00007fff    ; 01838: v_add3_u32 v66, v48, v66, 0x7fff
    dd 0xd6550031, 0x03fe0f31, 0x00007fff    ; 01844: v_add3_u32 v49, v49, v7, 0x7fff
    dd 0x7e600344    ; 01850: v_mov_b32_e32 v48, v68
    dd 0xd6550044, 0x03fe0717, 0x00007fff    ; 01854: v_add3_u32 v68, v23, v3, 0x7fff
    dd 0xd655000f, 0x03fe1f16, 0x00007fff    ; 01860: v_add3_u32 v15, v22, v15, 0x7fff
    dd 0x362c84ff, 0xffff0000    ; 0186c: v_and_b32_e32 v22, 0xffff0000, v66
    dd 0x362e62ff, 0xffff0000    ; 01874: v_and_b32_e32 v23, 0xffff0000, v49
    dd 0xcc3d1803, 0x9a028542    ; 0187c: v_fma_mix_f32_bf16 v3, v66, v66, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x368688ff, 0xffff0000    ; 01884: v_and_b32_e32 v67, 0xffff0000, v68
    dd 0x36841eff, 0xffff0000    ; 0188c: v_and_b32_e32 v66, 0xffff0000, v15
    dd 0x380e9916    ; 01894: v_or_b32_e32 v7, v22, v76
    dd 0xcc3d184c, 0x9a026331    ; 01898: v_fma_mix_f32_bf16 v76, v49, v49, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf11214d, 0x00030117, 0x03544e31    ; 018a0: v_dual_add_f32 v49, v77, v3 :: v_dual_bitop2_b32 v3, v23, v78 bitop3:0x54
    dd 0xcc3d184d, 0x9a021f0f    ; 018ac: v_fma_mix_f32_bf16 v77, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x381e9142    ; 018b4: v_or_b32_e32 v15, v66, v72
    dd 0xcc3d1848, 0x9a028944    ; 018b8: v_fma_mix_f32_bf16 v72, v68, v68, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf870244    ; 018c0: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0x0688634f    ; 018c4: v_add_f32_e32 v68, v79, v49
    dd 0x38161743    ; 018c8: v_or_b32_e32 v11, v67, v11
    dd 0xcc284042, 0x1a028518    ; 018cc: v_pk_mul_f32 v[66:67], v[24:25], v[66:67]
    dd 0xcc284016, 0x1a022d1c    ; 018d4: v_pk_mul_f32 v[22:23], v[28:29], v[22:23]
    dd 0xca080136, 0x314c894c    ; 018dc: v_dual_mov_b32 v49, v54 :: v_dual_add_f32 v76, v76, v68
    dd 0xcf208145, 0x0000013c, 0x44000036    ; 018e4: v_dual_mov_b32 v54, v69 :: v_dual_mov_b32 v68, v60
    dd 0xca100132, 0x4532013d    ; 018f0: v_dual_mov_b32 v69, v50 :: v_dual_mov_b32 v50, v61
    dd 0xbf870193    ; 018f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06789950    ; 018fc: v_add_f32_e32 v60, v80, v76
    dd 0xcc294030, 0x1a026d30    ; 01900: v_pk_add_f32 v[48:49], v[48:49], v[54:55]
    dd 0xca100134, 0x36360116    ; 01908: v_dual_mov_b32 v54, v52 :: v_dual_mov_b32 v55, v22
    dd 0x7e2c0335    ; 01910: v_mov_b32_e32 v22, v53
    dd 0xbf870214    ; 01914: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x066a794d    ; 01918: v_add_f32_e32 v53, v77, v60
    dd 0xcc294030, 0x1a026144    ; 0191c: v_pk_add_f32 v[48:49], v[68:69], v[48:49]
    dd 0x7e68032e    ; 01924: v_mov_b32_e32 v52, v46
    dd 0xbf88ef9f    ; 01928: s_wait_alu depctr_va_vdst(14)
    dd 0xd8340000, 0x00004664    ; 0192c: ds_store_b32 v100, v70
    dd 0xcc294016, 0x1a022d36    ; 01934: v_pk_add_f32 v[22:23], v[54:55], v[22:23]
    dd 0x065c6b51    ; 0193c: v_add_f32_e32 v46, v81, v53
    dd 0xcc294030, 0x1a026132    ; 01940: v_pk_add_f32 v[48:49], v[50:51], v[48:49]
    dd 0x7e6a0342    ; 01948: v_mov_b32_e32 v53, v66
    dd 0x8c008400    ; 0194c: s_or_b32 s0, s0, 4
    dd 0x7e84032f    ; 01950: v_mov_b32_e32 v66, v47
    dd 0xd60b004d, 0x00014947    ; 01954: v_mad_u32_u24 v77, v71, 36, s0
    dd 0x325e6290    ; 0195c: v_lshrrev_b32_e32 v47, 16, v49
    dd 0xcc294016, 0x1a022d34    ; 01960: v_pk_add_f32 v[22:23], v[52:53], v[22:23]
    dd 0xc92a5d48, 0x33326090    ; 01968: v_dual_add_f32 v51, v72, v46 :: v_dual_lshrrev_b32 v50, 16, v48
    dd 0xbf870193    ; 01970: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x365c5e81    ; 01974: v_and_b32_e32 v46, 1, v47
    dd 0xcc294016, 0x1a022d42    ; 01978: v_pk_add_f32 v[22:23], v[66:67], v[22:23]
    dd 0xbf870193    ; 01980: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x365e6481    ; 01984: v_and_b32_e32 v47, 1, v50
    dd 0xd6550031, 0x03fe5d31, 0x00007fff    ; 01988: v_add3_u32 v49, v49, v46, 0x7fff
    dd 0xbf870193    ; 01994: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf555090, 0x00170090, 0x3200162e    ; 01998: v_dual_lshrrev_b32 v46, 16, v23 :: v_dual_lshrrev_b32 v50, 16, v22
    dd 0xd6550030, 0x03fe5f30, 0x00007fff    ; 019a4: v_add3_u32 v48, v48, v47, 0x7fff
    dd 0xbf870193    ; 019b0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x365e62ff, 0xffff0000    ; 019b4: v_and_b32_e32 v47, 0xffff0000, v49
    dd 0x36685c81    ; 019bc: v_and_b32_e32 v52, 1, v46
    dd 0xbf870214    ; 019c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x36646481    ; 019c4: v_and_b32_e32 v50, 1, v50
    dd 0x365c60ff, 0xffff0000    ; 019c8: v_and_b32_e32 v46, 0xffff0000, v48
    dd 0xcf555090, 0x00310090, 0x36003035    ; 019d0: v_dual_lshrrev_b32 v53, 16, v49 :: v_dual_lshrrev_b32 v54, 16, v48
    dd 0xbf870214    ; 019dc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550017, 0x03fe6917, 0x00007fff    ; 019e0: v_add3_u32 v23, v23, v52, 0x7fff
    dd 0xd6550016, 0x03fe6516, 0x00007fff    ; 019ec: v_add3_u32 v22, v22, v50, 0x7fff
    dd 0xbf870194    ; 019f8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28402e, 0x1a025d2e    ; 019fc: v_pk_mul_f32 v[46:47], v[46:47], v[46:47]
    dd 0x36622eff, 0xffff0000    ; 01a04: v_and_b32_e32 v49, 0xffff0000, v23
    dd 0xbf870113    ; 01a0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36602cff, 0xffff0000    ; 01a10: v_and_b32_e32 v48, 0xffff0000, v22
    dd 0x382e6b31    ; 01a18: v_or_b32_e32 v23, v49, v53
    dd 0xbf8700a2    ; 01a1c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x382c6d30    ; 01a20: v_or_b32_e32 v22, v48, v54
    dd 0xcc284030, 0x1a026130    ; 01a24: v_pk_mul_f32 v[48:49], v[48:49], v[48:49]
    dd 0xcc29402e, 0x1a02612e    ; 01a2c: v_pk_add_f32 v[46:47], v[46:47], v[48:49]
    dd 0xbf880f9f    ; 01a34: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00002e4d    ; 01a38: ds_store_b32 v77, v46
    dd 0xd8340024, 0x00003364    ; 01a40: ds_store_b32 v100, v51 offset:36
    dd 0xd8340024, 0x00002f4d    ; 01a48: ds_store_b32 v77, v47 offset:36
    dd 0xbf88ff83    ; 01a50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610002f, 0x02052149    ; 01a54: v_bfe_u32 v47, v73, 16, 1
    dd 0xd6100031, 0x02052156    ; 01a5c: v_bfe_u32 v49, v86, 16, 1
    dd 0x305c3c90    ; 01a64: v_lshlrev_b32_e32 v46, 16, v30
    dd 0x30603490    ; 01a68: v_lshlrev_b32_e32 v48, 16, v26
    dd 0xcf451090, 0x00220090, 0x34001032    ; 01a6c: v_dual_lshlrev_b32 v50, 16, v34 :: v_dual_lshlrev_b32 v52, 16, v16
    dd 0x363c3cff, 0xffff0000    ; 01a78: v_and_b32_e32 v30, 0xffff0000, v30
    dd 0x363434ff, 0xffff0000    ; 01a80: v_and_b32_e32 v26, 0xffff0000, v26
    dd 0x364444ff, 0xffff0000    ; 01a88: v_and_b32_e32 v34, 0xffff0000, v34
    dd 0x362020ff, 0xffff0000    ; 01a90: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0xd6100037, 0x0205215c    ; 01a98: v_bfe_u32 v55, v92, 16, 1
    dd 0xd610003d, 0x0205215d    ; 01aa0: v_bfe_u32 v61, v93, 16, 1
    dd 0x306c3e90    ; 01aa8: v_lshlrev_b32_e32 v54, 16, v31
    dd 0x30783690    ; 01aac: v_lshlrev_b32_e32 v60, 16, v27
    dd 0xcf451090, 0x00230090, 0x44001142    ; 01ab0: v_dual_lshlrev_b32 v66, 16, v35 :: v_dual_lshlrev_b32 v68, 16, v17
    dd 0x368c3eff, 0xffff0000    ; 01abc: v_and_b32_e32 v70, 0xffff0000, v31
    dd 0x369036ff, 0xffff0000    ; 01ac4: v_and_b32_e32 v72, 0xffff0000, v27
    dd 0x369846ff, 0xffff0000    ; 01acc: v_and_b32_e32 v76, 0xffff0000, v35
    dd 0x369c22ff, 0xffff0000    ; 01ad4: v_and_b32_e32 v78, 0xffff0000, v17
    dd 0xd6550047, 0x03fe5f49, 0x00007fff    ; 01adc: v_add3_u32 v71, v73, v47, 0x7fff
    dd 0xd6550049, 0x03fe6356, 0x00007fff    ; 01ae8: v_add3_u32 v73, v86, v49, 0x7fff
    dd 0xcc284050, 0x0a026904    ; 01af4: v_pk_mul_f32 v[80:81], v[4:5], v[52:53] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a026924    ; 01afc: v_pk_mul_f32 v[52:53], v[36:37], v[52:53] op_sel_hi:[1,0]
    dd 0xcc284052, 0x0a026508    ; 01b04: v_pk_mul_f32 v[82:83], v[8:9], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a026526    ; 01b0c: v_pk_mul_f32 v[50:51], v[38:39], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284054, 0x0a02610c    ; 01b14: v_pk_mul_f32 v[84:85], v[12:13], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a026120    ; 01b1c: v_pk_mul_f32 v[48:49], v[32:33], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284056, 0x0a025d3e    ; 01b24: v_pk_mul_f32 v[86:87], v[62:63], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a025d40    ; 01b2c: v_pk_mul_f32 v[46:47], v[64:65], v[46:47] op_sel_hi:[1,0]
    dd 0xcc284058, 0x0a022124    ; 01b34: v_pk_mul_f32 v[88:89], v[36:37], v[16:17] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a022104    ; 01b3c: v_pk_mul_f32 v[16:17], v[4:5], v[16:17] op_sel_hi:[1,0]
    dd 0xcc28405a, 0x0a024526    ; 01b44: v_pk_mul_f32 v[90:91], v[38:39], v[34:35] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a024508    ; 01b4c: v_pk_mul_f32 v[34:35], v[8:9], v[34:35] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a02350c    ; 01b54: v_pk_mul_f32 v[42:43], v[12:13], v[26:27] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a023520    ; 01b5c: v_pk_mul_f32 v[26:27], v[32:33], v[26:27] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a023d40    ; 01b64: v_pk_mul_f32 v[44:45], v[64:65], v[30:31] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a023d3e    ; 01b6c: v_pk_mul_f32 v[30:31], v[62:63], v[30:31] op_sel_hi:[1,0]
    dd 0xd655004f, 0x03fe6f5c, 0x00007fff    ; 01b74: v_add3_u32 v79, v92, v55, 0x7fff
    dd 0xd6550065, 0x03fe7b5d, 0x00007fff    ; 01b80: v_add3_u32 v101, v93, v61, 0x7fff
    dd 0xcc28405c, 0x0a028904    ; 01b8c: v_pk_mul_f32 v[92:93], v[4:5], v[68:69] op_sel_hi:[1,0]
    dd 0xcc284044, 0x0a028924    ; 01b94: v_pk_mul_f32 v[68:69], v[36:37], v[68:69] op_sel_hi:[1,0]
    dd 0xcc28405e, 0x0a028508    ; 01b9c: v_pk_mul_f32 v[94:95], v[8:9], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284042, 0x0a028526    ; 01ba4: v_pk_mul_f32 v[66:67], v[38:39], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284060, 0x0a02790c    ; 01bac: v_pk_mul_f32 v[96:97], v[12:13], v[60:61] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a027920    ; 01bb4: v_pk_mul_f32 v[60:61], v[32:33], v[60:61] op_sel_hi:[1,0]
    dd 0xcc284062, 0x0a026d3e    ; 01bbc: v_pk_mul_f32 v[98:99], v[62:63], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a026d40    ; 01bc4: v_pk_mul_f32 v[54:55], v[64:65], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029d24    ; 01bcc: v_pk_mul_f32 v[36:37], v[36:37], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029d04    ; 01bd4: v_pk_mul_f32 v[4:5], v[4:5], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029926    ; 01bdc: v_pk_mul_f32 v[38:39], v[38:39], v[76:77] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029908    ; 01be4: v_pk_mul_f32 v[8:9], v[8:9], v[76:77] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02910c    ; 01bec: v_pk_mul_f32 v[12:13], v[12:13], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a029120    ; 01bf4: v_pk_mul_f32 v[32:33], v[32:33], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a028d40    ; 01bfc: v_pk_mul_f32 v[64:65], v[64:65], v[70:71] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a028d3e    ; 01c04: v_pk_mul_f32 v[62:63], v[62:63], v[70:71] op_sel_hi:[1,0]
    dd 0x368c8eff, 0xffff0000    ; 01c0c: v_and_b32_e32 v70, 0xffff0000, v71
    dd 0xcc294032, 0x1a026534    ; 01c14: v_pk_add_f32 v[50:51], v[52:53], v[50:51]
    dd 0xcc294034, 0x1a02a550    ; 01c1c: v_pk_add_f32 v[52:53], v[80:81], v[82:83]
    dd 0x369092ff, 0xffff0000    ; 01c24: v_and_b32_e32 v72, 0xffff0000, v73
    dd 0xcc294010, 0x1a024510    ; 01c2c: v_pk_add_f32 v[16:17], v[16:17], v[34:35]
    dd 0xcc294022, 0x1a02b558    ; 01c34: v_pk_add_f32 v[34:35], v[88:89], v[90:91]
    dd 0x36989eff, 0xffff0000    ; 01c3c: v_and_b32_e32 v76, 0xffff0000, v79
    dd 0xcc294042, 0x1a028544    ; 01c44: v_pk_add_f32 v[66:67], v[68:69], v[66:67]
    dd 0xcc294044, 0x1a02bd5c    ; 01c4c: v_pk_add_f32 v[68:69], v[92:93], v[94:95]
    dd 0x369ccaff, 0xffff0000    ; 01c54: v_and_b32_e32 v78, 0xffff0000, v101
    dd 0xcc294004, 0x1a021104    ; 01c5c: v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    dd 0xcc294008, 0x1a024d24    ; 01c64: v_pk_add_f32 v[8:9], v[36:37], v[38:39]
    dd 0xcc294024, 0x1a026954    ; 01c6c: v_pk_add_f32 v[36:37], v[84:85], v[52:53]
    dd 0xcc294026, 0x1a026530    ; 01c74: v_pk_add_f32 v[38:39], v[48:49], v[50:51]
    dd 0xcc284030, 0x0a028d28    ; 01c7c: v_pk_mul_f32 v[48:49], v[40:41], v[70:71] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a028d4a    ; 01c84: v_pk_mul_f32 v[50:51], v[74:75], v[70:71] op_sel_hi:[1,0]
    dd 0xcc29401a, 0x1a02451a    ; 01c8c: v_pk_add_f32 v[26:27], v[26:27], v[34:35]
    dd 0xcc294010, 0x1a02212a    ; 01c94: v_pk_add_f32 v[16:17], v[42:43], v[16:17]
    dd 0xcc284022, 0x0a02914a    ; 01c9c: v_pk_mul_f32 v[34:35], v[74:75], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a029128    ; 01ca4: v_pk_mul_f32 v[52:53], v[40:41], v[72:73] op_sel_hi:[1,0]
    dd 0xcc294044, 0x1a028960    ; 01cac: v_pk_add_f32 v[68:69], v[96:97], v[68:69]
    dd 0xcc29403c, 0x1a02853c    ; 01cb4: v_pk_add_f32 v[60:61], v[60:61], v[66:67]
    dd 0xcc284042, 0x0a029928    ; 01cbc: v_pk_mul_f32 v[66:67], v[40:41], v[76:77] op_sel_hi:[1,0]
    dd 0xcc284046, 0x0a02994a    ; 01cc4: v_pk_mul_f32 v[70:71], v[74:75], v[76:77] op_sel_hi:[1,0]
    dd 0xcc294008, 0x1a021120    ; 01ccc: v_pk_add_f32 v[8:9], v[32:33], v[8:9]
    dd 0xcc294004, 0x1a02090c    ; 01cd4: v_pk_add_f32 v[4:5], v[12:13], v[4:5]
    dd 0xcc28400c, 0x0a029d4a    ; 01cdc: v_pk_mul_f32 v[12:13], v[74:75], v[78:79] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a029d28    ; 01ce4: v_pk_mul_f32 v[32:33], v[40:41], v[78:79] op_sel_hi:[1,0]
    dd 0xcc294026, 0x1a024d2e    ; 01cec: v_pk_add_f32 v[38:39], v[46:47], v[38:39]
    dd 0xcc294024, 0x1a024956    ; 01cf4: v_pk_add_f32 v[36:37], v[86:87], v[36:37]
    dd 0xcc294010, 0x1a02211e    ; 01cfc: v_pk_add_f32 v[16:17], v[30:31], v[16:17]
    dd 0xcc29401a, 0x1a02352c    ; 01d04: v_pk_add_f32 v[26:27], v[44:45], v[26:27]
    dd 0xcc29401e, 0x1a027936    ; 01d0c: v_pk_add_f32 v[30:31], v[54:55], v[60:61]
    dd 0xcc294028, 0x1a028962    ; 01d14: v_pk_add_f32 v[40:41], v[98:99], v[68:69]
    dd 0xcc294004, 0x1a02093e    ; 01d1c: v_pk_add_f32 v[4:5], v[62:63], v[4:5]
    dd 0xcc294008, 0x1a021140    ; 01d24: v_pk_add_f32 v[8:9], v[64:65], v[8:9]
    dd 0xcc294024, 0x1a026524    ; 01d2c: v_pk_add_f32 v[36:37], v[36:37], v[50:51]
    dd 0xcc294026, 0x1a026126    ; 01d34: v_pk_add_f32 v[38:39], v[38:39], v[48:49]
    dd 0xcc29401a, 0x1a02691a    ; 01d3c: v_pk_add_f32 v[26:27], v[26:27], v[52:53]
    dd 0xcc294010, 0x1a024510    ; 01d44: v_pk_add_f32 v[16:17], v[16:17], v[34:35]
    dd 0xcc294022, 0x1a028d28    ; 01d4c: v_pk_add_f32 v[34:35], v[40:41], v[70:71]
    dd 0xcc29401e, 0x1a02851e    ; 01d54: v_pk_add_f32 v[30:31], v[30:31], v[66:67]
    dd 0xcc294008, 0x1a024108    ; 01d5c: v_pk_add_f32 v[8:9], v[8:9], v[32:33]
    dd 0xcc294004, 0x1a021904    ; 01d64: v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    dd 0xd610000c, 0x02052126    ; 01d6c: v_bfe_u32 v12, v38, 16, 1
    dd 0xd610000d, 0x02052127    ; 01d74: v_bfe_u32 v13, v39, 16, 1
    dd 0xd6100020, 0x02052125    ; 01d7c: v_bfe_u32 v32, v37, 16, 1
    dd 0xd6100021, 0x02052124    ; 01d84: v_bfe_u32 v33, v36, 16, 1
    dd 0xd6100028, 0x02052111    ; 01d8c: v_bfe_u32 v40, v17, 16, 1
    dd 0xd6100029, 0x02052110    ; 01d94: v_bfe_u32 v41, v16, 16, 1
    dd 0xd610002a, 0x0205211b    ; 01d9c: v_bfe_u32 v42, v27, 16, 1
    dd 0xd610002b, 0x0205211a    ; 01da4: v_bfe_u32 v43, v26, 16, 1
    dd 0xd610002c, 0x0205211e    ; 01dac: v_bfe_u32 v44, v30, 16, 1
    dd 0xd610002d, 0x0205211f    ; 01db4: v_bfe_u32 v45, v31, 16, 1
    dd 0xd610002e, 0x02052123    ; 01dbc: v_bfe_u32 v46, v35, 16, 1
    dd 0xd610002f, 0x02052122    ; 01dc4: v_bfe_u32 v47, v34, 16, 1
    dd 0xd6100030, 0x02052105    ; 01dcc: v_bfe_u32 v48, v5, 16, 1
    dd 0xd6100031, 0x02052104    ; 01dd4: v_bfe_u32 v49, v4, 16, 1
    dd 0xd6100032, 0x02052109    ; 01ddc: v_bfe_u32 v50, v9, 16, 1
    dd 0xd6100033, 0x02052108    ; 01de4: v_bfe_u32 v51, v8, 16, 1
    dd 0xd6550021, 0x03fe4324, 0x00007fff    ; 01dec: v_add3_u32 v33, v36, v33, 0x7fff
    dd 0xd6550020, 0x03fe4125, 0x00007fff    ; 01df8: v_add3_u32 v32, v37, v32, 0x7fff
    dd 0xd655000d, 0x03fe1b27, 0x00007fff    ; 01e04: v_add3_u32 v13, v39, v13, 0x7fff
    dd 0xd655000c, 0x03fe1926, 0x00007fff    ; 01e10: v_add3_u32 v12, v38, v12, 0x7fff
    dd 0xd6550024, 0x03fe571a, 0x00007fff    ; 01e1c: v_add3_u32 v36, v26, v43, 0x7fff
    dd 0xd6550025, 0x03fe551b, 0x00007fff    ; 01e28: v_add3_u32 v37, v27, v42, 0x7fff
    dd 0xd6550010, 0x03fe5310, 0x00007fff    ; 01e34: v_add3_u32 v16, v16, v41, 0x7fff
    dd 0xd6550011, 0x03fe5111, 0x00007fff    ; 01e40: v_add3_u32 v17, v17, v40, 0x7fff
    dd 0xd6550026, 0x03fe5f22, 0x00007fff    ; 01e4c: v_add3_u32 v38, v34, v47, 0x7fff
    dd 0xd6550027, 0x03fe5d23, 0x00007fff    ; 01e58: v_add3_u32 v39, v35, v46, 0x7fff
    dd 0xd6550028, 0x03fe5b1f, 0x00007fff    ; 01e64: v_add3_u32 v40, v31, v45, 0x7fff
    dd 0xd6550029, 0x03fe591e, 0x00007fff    ; 01e70: v_add3_u32 v41, v30, v44, 0x7fff
    dd 0xd655002a, 0x03fe6708, 0x00007fff    ; 01e7c: v_add3_u32 v42, v8, v51, 0x7fff
    dd 0xd655002b, 0x03fe6509, 0x00007fff    ; 01e88: v_add3_u32 v43, v9, v50, 0x7fff
    dd 0xd655002c, 0x03fe6304, 0x00007fff    ; 01e94: v_add3_u32 v44, v4, v49, 0x7fff
    dd 0xd655002d, 0x03fe6105, 0x00007fff    ; 01ea0: v_add3_u32 v45, v5, v48, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01eac: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01eb4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000c0000, 0x05400d30    ; 01eb8: v_dual_lshrrev_b32 v48, 16, v12 :: v_dual_bitop2_b32 v5, s0, v13 bitop3:0x40
    dd 0x360818ff, 0xffff0000    ; 01ec4: v_and_b32_e32 v4, 0xffff0000, v12
    dd 0x361240ff, 0xffff0000    ; 01ecc: v_and_b32_e32 v9, 0xffff0000, v32
    dd 0x361042ff, 0xffff0000    ; 01ed4: v_and_b32_e32 v8, 0xffff0000, v33
    dd 0xcc3d180c, 0x9a02190c    ; 01edc: v_fma_mix_f32_bf16 v12, v12, v12, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32621a90    ; 01ee4: v_lshrrev_b32_e32 v49, 16, v13
    dd 0xcc3d1832, 0x9a021b0d    ; 01ee8: v_fma_mix_f32_bf16 v50, v13, v13, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x321a4290    ; 01ef0: v_lshrrev_b32_e32 v13, 16, v33
    dd 0xcc3d1833, 0x9a024321    ; 01ef4: v_fma_mix_f32_bf16 v51, v33, v33, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32684090    ; 01efc: v_lshrrev_b32_e32 v52, 16, v32
    dd 0xcc3d1835, 0x9a024120    ; 01f00: v_fma_mix_f32_bf16 v53, v32, v32, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x363622ff, 0xffff0000    ; 01f08: v_and_b32_e32 v27, 0xffff0000, v17
    dd 0x363420ff, 0xffff0000    ; 01f10: v_and_b32_e32 v26, 0xffff0000, v16
    dd 0x363e4aff, 0xffff0000    ; 01f18: v_and_b32_e32 v31, 0xffff0000, v37
    dd 0x363c48ff, 0xffff0000    ; 01f20: v_and_b32_e32 v30, 0xffff0000, v36
    dd 0xcc3d1836, 0x9a024924    ; 01f28: v_fma_mix_f32_bf16 v54, v36, v36, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1837, 0x9a024b25    ; 01f30: v_fma_mix_f32_bf16 v55, v37, v37, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183b, 0x9a022110    ; 01f38: v_fma_mix_f32_bf16 v59, v16, v16, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d183c, 0x9a022311    ; 01f40: v_fma_mix_f32_bf16 v60, v17, v17, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8000ff, 0xffff0000    ; 01f48: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01f50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290000, 0x21402811    ; 01f54: v_dual_lshrrev_b32 v17, 16, v41 :: v_dual_bitop2_b32 v33, s0, v40 bitop3:0x40
    dd 0x364052ff, 0xffff0000    ; 01f60: v_and_b32_e32 v32, 0xffff0000, v41
    dd 0x36464eff, 0xffff0000    ; 01f68: v_and_b32_e32 v35, 0xffff0000, v39
    dd 0x36444cff, 0xffff0000    ; 01f70: v_and_b32_e32 v34, 0xffff0000, v38
    dd 0xcc3d183d, 0x9a025329    ; 01f78: v_fma_mix_f32_bf16 v61, v41, v41, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x327c5090    ; 01f80: v_lshrrev_b32_e32 v62, 16, v40
    dd 0xcc3d183f, 0x9a025128    ; 01f84: v_fma_mix_f32_bf16 v63, v40, v40, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32804c90    ; 01f8c: v_lshrrev_b32_e32 v64, 16, v38
    dd 0xcc3d1841, 0x9a024d26    ; 01f90: v_fma_mix_f32_bf16 v65, v38, v38, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32844e90    ; 01f98: v_lshrrev_b32_e32 v66, 16, v39
    dd 0xcc3d1843, 0x9a024f27    ; 01f9c: v_fma_mix_f32_bf16 v67, v39, v39, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x364a5aff, 0xffff0000    ; 01fa4: v_and_b32_e32 v37, 0xffff0000, v45
    dd 0x364858ff, 0xffff0000    ; 01fac: v_and_b32_e32 v36, 0xffff0000, v44
    dd 0x364e56ff, 0xffff0000    ; 01fb4: v_and_b32_e32 v39, 0xffff0000, v43
    dd 0x364c54ff, 0xffff0000    ; 01fbc: v_and_b32_e32 v38, 0xffff0000, v42
    dd 0xcc3d182a, 0x9a02552a    ; 01fc4: v_fma_mix_f32_bf16 v42, v42, v42, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182b, 0x9a02572b    ; 01fcc: v_fma_mix_f32_bf16 v43, v43, v43, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x9a02592c    ; 01fd4: v_fma_mix_f32_bf16 v44, v44, v44, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x9a025b2d    ; 01fdc: v_fma_mix_f32_bf16 v45, v45, v45, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc284028, 0x1a021118    ; 01fe4: v_pk_mul_f32 v[40:41], v[24:25], v[8:9]
    dd 0xcc28402e, 0x1a02091c    ; 01fec: v_pk_mul_f32 v[46:47], v[28:29], v[4:5]
    dd 0xcf11210c, 0x0036011e, 0x08543036    ; 01ff4: v_dual_add_f32 v54, v12, v54 :: v_dual_bitop2_b32 v8, v30, v48 bitop3:0x54
    dd 0x3808631f    ; 02000: v_or_b32_e32 v4, v31, v49
    dd 0x38201b1a    ; 02004: v_or_b32_e32 v16, v26, v13
    dd 0x3818691b    ; 02008: v_or_b32_e32 v12, v27, v52
    dd 0xcc28401a, 0x1a023518    ; 0200c: v_pk_mul_f32 v[26:27], v[24:25], v[26:27]
    dd 0xcc28401e, 0x1a023d1c    ; 02014: v_pk_mul_f32 v[30:31], v[28:29], v[30:31]
    dd 0xcc284022, 0x1a024518    ; 0201c: v_pk_mul_f32 v[34:35], v[24:25], v[34:35]
    dd 0xcc284020, 0x1a02411c    ; 02024: v_pk_mul_f32 v[32:33], v[28:29], v[32:33]
    dd 0xcf11213d, 0x002a0126, 0x0954112a    ; 0202c: v_dual_add_f32 v42, v61, v42 :: v_dual_bitop2_b32 v9, v38, v17 bitop3:0x54
    dd 0x380a7d27    ; 02038: v_or_b32_e32 v5, v39, v62
    dd 0x38228124    ; 0203c: v_or_b32_e32 v17, v36, v64
    dd 0x381a8525    ; 02040: v_or_b32_e32 v13, v37, v66
    dd 0xcc284018, 0x1a024918    ; 02044: v_pk_mul_f32 v[24:25], v[24:25], v[36:37]
    dd 0xcc28401c, 0x1a024d1c    ; 0204c: v_pk_mul_f32 v[28:29], v[28:29], v[38:39]
    dd 0x064c6d32    ; 02054: v_add_f32_e32 v38, v50, v54
    dd 0xc910553f, 0x2724012e    ; 02058: v_dual_add_f32 v39, v63, v42 :: v_dual_mov_b32 v36, v46
    dd 0xca100120, 0x2520012f    ; 02060: v_dual_mov_b32 v37, v32 :: v_dual_mov_b32 v32, v47
    dd 0xbf870193    ; 02068: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x06544d37    ; 0206c: v_add_f32_e32 v42, v55, v38
    dd 0xc9104f2b, 0x2b260128    ; 02070: v_dual_add_f32 v43, v43, v39 :: v_dual_mov_b32 v38, v40
    dd 0x7e4e0322    ; 02078: v_mov_b32_e32 v39, v34
    dd 0xbf870194    ; 0207c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294020, 0x1a024124    ; 02080: v_pk_add_f32 v[32:33], v[36:37], v[32:33]
    dd 0xc9085533, 0x25285741    ; 02088: v_dual_add_f32 v37, v51, v42 :: v_dual_add_f32 v40, v65, v43
    dd 0xcf208129, 0x0000011e, 0x24000022    ; 02090: v_dual_mov_b32 v34, v41 :: v_dual_mov_b32 v36, v30
    dd 0xbf870193    ; 0209c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294020, 0x1a024126    ; 020a0: v_pk_add_f32 v[32:33], v[38:39], v[32:33]
    dd 0xc9084b3b, 0x2626512c    ; 020a8: v_dual_add_f32 v38, v59, v37 :: v_dual_add_f32 v39, v44, v40
    dd 0xca10011c, 0x251c011f    ; 020b0: v_dual_mov_b32 v37, v28 :: v_dual_mov_b32 v28, v31
    dd 0xbf870193    ; 020b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc29401e, 0x1a024122    ; 020bc: v_pk_add_f32 v[30:31], v[34:35], v[32:33]
    dd 0xc9084d35, 0x21224f43    ; 020c4: v_dual_add_f32 v33, v53, v38 :: v_dual_add_f32 v34, v67, v39
    dd 0x7e40031a    ; 020cc: v_mov_b32_e32 v32, v26
    dd 0xbf870194    ; 020d0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc29401c, 0x1a023924    ; 020d4: v_pk_add_f32 v[28:29], v[36:37], v[28:29]
    dd 0xc92a433c, 0x231a3e90    ; 020dc: v_dual_add_f32 v35, v60, v33 :: v_dual_lshrrev_b32 v26, 16, v31
    dd 0xbf8701a4    ; 020e4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x0644452d    ; 020e8: v_add_f32_e32 v34, v45, v34
    dd 0xca2a0118, 0x21243c90    ; 020ec: v_dual_mov_b32 v33, v24 :: v_dual_lshrrev_b32 v36, 16, v30
    dd 0x364a3481    ; 020f4: v_and_b32_e32 v37, 1, v26
    dd 0xbf883f9f    ; 020f8: s_wait_alu depctr_va_vdst(3)
    dd 0xd8340048, 0x00002364    ; 020fc: ds_store_b32 v100, v35 offset:72
    dd 0xbf88ff83    ; 02104: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf21211b, 0x00000081, 0x23402418    ; 02108: v_dual_mov_b32 v24, v27 :: v_dual_bitop2_b32 v35, 1, v36 bitop3:0x40
    dd 0xcc29401a, 0x1a023920    ; 02114: v_pk_add_f32 v[26:27], v[32:33], v[28:29]
    dd 0xd655001c, 0x03fe4b1f, 0x00007fff    ; 0211c: v_add3_u32 v28, v31, v37, 0x7fff
    dd 0xbf870193    ; 02128: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655001d, 0x03fe471e, 0x00007fff    ; 0212c: v_add3_u32 v29, v30, v35, 0x7fff
    dd 0xcc294018, 0x1a023518    ; 02138: v_pk_add_f32 v[24:25], v[24:25], v[26:27]
    dd 0xbe8000ff, 0xffff0000    ; 02140: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 02148: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001c0000, 0x1b401c1e    ; 0214c: v_dual_lshrrev_b32 v30, 16, v28 :: v_dual_bitop2_b32 v27, s0, v28 bitop3:0x40
    dd 0xbf870193    ; 02158: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36343aff, 0xffff0000    ; 0215c: v_and_b32_e32 v26, 0xffff0000, v29
    dd 0xcf555090, 0x00190090, 0x1f00181c    ; 02164: v_dual_lshrrev_b32 v28, 16, v25 :: v_dual_lshrrev_b32 v31, 16, v24
    dd 0x32403a90    ; 02170: v_lshrrev_b32_e32 v32, 16, v29
    dd 0xbf870193    ; 02174: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28401a, 0x1a02351a    ; 02178: v_pk_mul_f32 v[26:27], v[26:27], v[26:27]
    dd 0x36383881    ; 02180: v_and_b32_e32 v28, 1, v28
    dd 0xbf870114    ; 02184: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x363a3e81    ; 02188: v_and_b32_e32 v29, 1, v31
    dd 0xd6550019, 0x03fe3919, 0x00007fff    ; 0218c: v_add3_u32 v25, v25, v28, 0x7fff
    dd 0xbf870112    ; 02198: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550018, 0x03fe3b18, 0x00007fff    ; 0219c: v_add3_u32 v24, v24, v29, 0x7fff
    dd 0x363a32ff, 0xffff0000    ; 021a8: v_and_b32_e32 v29, 0xffff0000, v25
    dd 0xbf870112    ; 021b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x363830ff, 0xffff0000    ; 021b4: v_and_b32_e32 v28, 0xffff0000, v24
    dd 0x38323d1d    ; 021bc: v_or_b32_e32 v25, v29, v30
    dd 0xbf8700a2    ; 021c0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3830411c    ; 021c4: v_or_b32_e32 v24, v28, v32
    dd 0xcc28401c, 0x1a02391c    ; 021c8: v_pk_mul_f32 v[28:29], v[28:29], v[28:29]
    dd 0xcc29401a, 0x1a02391a    ; 021d0: v_pk_add_f32 v[26:27], v[26:27], v[28:29]
    dd 0xbf880f9f    ; 021d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340048, 0x00001a4d    ; 021dc: ds_store_b32 v77, v26 offset:72
    dd 0xd7600004, 0x02010166    ; 021e4: v_readlane_b32 s4, v102, 0
    dd 0xd7600005, 0x02010366    ; 021ec: v_readlane_b32 s5, v102, 1
    dd 0xd7600006, 0x02010566    ; 021f4: v_readlane_b32 s6, v102, 2
    dd 0xd7600007, 0x02010766    ; 021fc: v_readlane_b32 s7, v102, 3
    dd 0xd7600008, 0x02010966    ; 02204: v_readlane_b32 s8, v102, 4
    dd 0xd7600009, 0x02010b66    ; 0220c: v_readlane_b32 s9, v102, 5
    dd 0xd760000a, 0x02010d66    ; 02214: v_readlane_b32 s10, v102, 6
    dd 0xd760000b, 0x02010f66    ; 0221c: v_readlane_b32 s11, v102, 7
    dd 0xd760000c, 0x02011166    ; 02224: v_readlane_b32 s12, v102, 8
    dd 0xd760000d, 0x02011366    ; 0222c: v_readlane_b32 s13, v102, 9
    dd 0xd760000e, 0x02011566    ; 02234: v_readlane_b32 s14, v102, 10
    dd 0xd760000f, 0x02011766    ; 0223c: v_readlane_b32 s15, v102, 11
    dd 0xd7600010, 0x02011966    ; 02244: v_readlane_b32 s16, v102, 12
    dd 0xd7600011, 0x02011b66    ; 0224c: v_readlane_b32 s17, v102, 13
    dd 0xd7600012, 0x02011d66    ; 02254: v_readlane_b32 s18, v102, 14
    dd 0xd7600013, 0x02011f66    ; 0225c: v_readlane_b32 s19, v102, 15
    dd 0xa9823806    ; 02264: s_add_nc_u64 s[2:3], s[6:7], s[56:57]
    dd 0xd834006c, 0x00002264    ; 02268: ds_store_b32 v100, v34 offset:108
    dd 0xd834006c, 0x00001b4d    ; 02270: ds_store_b32 v77, v27 offset:108
    dd 0x84008128    ; 02278: s_lshl_b32 s0, s40, 1
    dd 0xaa84ff1e, 0x00002800    ; 0227c: s_mul_u64 s[4:5], s[30:31], 0x2800
    dd 0xa9820002    ; 02284: s_add_nc_u64 s[2:3], s[2:3], s[0:1]
    dd 0x30020281    ; 02288: v_lshlrev_b32_e32 v1, 1, v1
    dd 0xbea30001    ; 0228c: s_mov_b32 s35, s1
    dd 0xbf870009    ; 02290: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9822202    ; 02294: s_add_nc_u64 s[2:3], s[2:3], s[34:35]
    dd 0xbece012e    ; 02298: s_mov_b64 s[78:79], s[46:47]
    dd 0xbecc012c    ; 0229c: s_mov_b64 s[76:77], s[44:45]
    dd 0xbed60136    ; 022a0: s_mov_b64 s[86:87], s[54:55]
    dd 0xbed40134    ; 022a4: s_mov_b64 s[84:85], s[52:53]
    dd 0xbed20132    ; 022a8: s_mov_b64 s[82:83], s[50:51]
    dd 0xbedb003b    ; 022ac: s_mov_b32 s91, s59
    dd 0xa984044c    ; 022b0: s_add_nc_u64 s[4:5], s[76:77], s[4:5]
    dd 0xd6350001, 0x0405fe1c, 0x00001020    ; 022b4: v_mad_u32 v1, s28, 0x1020, v1
    dd 0xbf850003    ; 022c0: s_clause 0x3
    dd 0xee074002, 0x03000000, 0x0000003a    ; 022c4: global_store_b128 v58, v[6:9], s[2:3]
    dd 0xee074002, 0x01000000, 0x0028003a    ; 022d0: global_store_b128 v58, v[2:5], s[2:3] offset:10240
    dd 0xee074002, 0x07000000, 0x0050003a    ; 022dc: global_store_b128 v58, v[14:17], s[2:3] offset:20480
    dd 0xee074002, 0x05000000, 0x0078003a    ; 022e8: global_store_b128 v58, v[10:13], s[2:3] offset:30720
    dd 0xa9800004    ; 022f4: s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    dd 0xbf870009    ; 022f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9802200    ; 022fc: s_add_nc_u64 s[0:1], s[0:1], s[34:35]
    dd 0xbf880f9f    ; 02300: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c2400, 0x00000601    ; 02304: ds_store_b128 v1, v[6:9] offset:9216
    dd 0xee074000, 0x0b000000, 0x0000003a    ; 0230c: global_store_b128 v58, v[22:25], s[0:1]
    dd 0xdb7c2800, 0x00000201    ; 02318: ds_store_b128 v1, v[2:5] offset:10240
    dd 0xdb7c2c00, 0x00000e01    ; 02320: ds_store_b128 v1, v[14:17] offset:11264
    dd 0xdb7c3000, 0x00000a01    ; 02328: ds_store_b128 v1, v[10:13] offset:12288
    dd 0xbfc60000    ; 02330: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02334: s_barrier_signal -1
    dd 0xbf88ff83    ; 02338: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3636009f    ; 0233c: v_and_b32_e32 v27, 31, v0
    dd 0x7c9800ff, 0x00000100    ; 02340: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0xbf870002    ; 02348: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0000, 0x02023688    ; 0234c: v_cmp_gt_u32_e64 s0, 8, v27
    dd 0x8b01006a    ; 02354: s_and_b32 s1, vcc_lo, s0
    dd 0xbf94ffff    ; 02358: s_barrier_wait 0xffff
    dd 0xbe802001    ; 0235c: s_and_saveexec_b32 s0, s1
    dd 0xbfa50074    ; 02360: s_cbranch_execz 116
    dd 0x360200ff, 0x000000e0    ; 02364: v_and_b32_e32 v1, 0xe0, v0
    dd 0xcf452082, 0x001b009f, 0x0254001a    ; 0236c: v_dual_lshlrev_b32 v26, 2, v27 :: v_dual_bitop2_b32 v2, 31, v0 bitop3:0x54
    dd 0xbf870112    ; 02378: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x160602a4    ; 0237c: v_mul_u32_u24_e32 v3, 36, v1
    dd 0xd60b0002, 0x04694902    ; 02380: v_mad_u32_u24 v2, v2, 36, v26
    dd 0xbfc00002    ; 02388: s_wait_loadcnt 0x2
    dd 0xbf870002    ; 0238c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3850071a    ; 02390: v_or_b32_e32 v40, v26, v3
    dd 0xbf881f9f    ; 02394: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x2a000002    ; 02398: ds_load_b32 v42, v2
    dd 0xbf880f83    ; 023a0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8dc0900, 0x02000028    ; 023a4: ds_load_2addr_b32 v[2:3], v40 offset1:9
    dd 0xd8dc1b12, 0x04000028    ; 023ac: ds_load_2addr_b32 v[4:5], v40 offset0:18 offset1:27
    dd 0xd8dc2d24, 0x06000028    ; 023b4: ds_load_2addr_b32 v[6:7], v40 offset0:36 offset1:45
    dd 0xd8dc3f36, 0x08000028    ; 023bc: ds_load_2addr_b32 v[8:9], v40 offset0:54 offset1:63
    dd 0xbfc00001    ; 023c4: s_wait_loadcnt 0x1
    dd 0xd8dc5148, 0x0a000028    ; 023c8: ds_load_2addr_b32 v[10:11], v40 offset0:72 offset1:81
    dd 0xd8dc635a, 0x0c000028    ; 023d0: ds_load_2addr_b32 v[12:13], v40 offset0:90 offset1:99
    dd 0xd8dc756c, 0x0e000028    ; 023d8: ds_load_2addr_b32 v[14:15], v40 offset0:108 offset1:117
    dd 0xd8dc877e, 0x10000028    ; 023e0: ds_load_2addr_b32 v[16:17], v40 offset0:126 offset1:135
    dd 0xd8dc9990, 0x1c000028    ; 023e8: ds_load_2addr_b32 v[28:29], v40 offset0:144 offset1:153
    dd 0xd8dcaba2, 0x1e000028    ; 023f0: ds_load_2addr_b32 v[30:31], v40 offset0:162 offset1:171
    dd 0xbfc00000    ; 023f8: s_wait_loadcnt 0x0
    dd 0xd8dcbdb4, 0x20000028    ; 023fc: ds_load_2addr_b32 v[32:33], v40 offset0:180 offset1:189
    dd 0xd8dccfc6, 0x22000028    ; 02404: ds_load_2addr_b32 v[34:35], v40 offset0:198 offset1:207
    dd 0xd8dce1d8, 0x24000028    ; 0240c: ds_load_2addr_b32 v[36:37], v40 offset0:216 offset1:225
    dd 0xd8dcf3ea, 0x26000028    ; 02414: ds_load_2addr_b32 v[38:39], v40 offset0:234 offset1:243
    dd 0xd8d80438, 0x2b000028    ; 0241c: ds_load_b32 v43, v40 offset:1080
    dd 0xbf88ff83    ; 02424: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a5050ff, 0x00000200    ; 02428: v_add_nc_u32_e32 v40, 0x200, v40
    dd 0xbf880f9f    ; 02430: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc857c, 0x28000028    ; 02434: ds_load_2addr_b32 v[40:41], v40 offset0:124 offset1:133
    dd 0xbfc6000f    ; 0243c: s_wait_dscnt 0xf
    dd 0xc9080480, 0x02020680    ; 02440: v_dual_add_f32 v2, 0, v2 :: v_dual_add_f32 v3, 0, v3
    dd 0xd6550001, 0x03fe3501, 0x00013c80    ; 02448: v_add3_u32 v1, v1, v26, 0x13c80
    dd 0xbfc6000e    ; 02454: s_wait_dscnt 0xe
    dd 0xbf8700a2    ; 02458: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9080902, 0x02020b03    ; 0245c: v_dual_add_f32 v2, v2, v4 :: v_dual_add_f32 v3, v3, v5
    dd 0xbfc6000d    ; 02464: s_wait_dscnt 0xd
    dd 0xc9080d02, 0x02020f03    ; 02468: v_dual_add_f32 v2, v2, v6 :: v_dual_add_f32 v3, v3, v7
    dd 0xbfc6000c    ; 02470: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 02474: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9081102, 0x02021303    ; 02478: v_dual_add_f32 v2, v2, v8 :: v_dual_add_f32 v3, v3, v9
    dd 0xbfc6000b    ; 02480: s_wait_dscnt 0xb
    dd 0xc9081502, 0x02021703    ; 02484: v_dual_add_f32 v2, v2, v10 :: v_dual_add_f32 v3, v3, v11
    dd 0xbfc6000a    ; 0248c: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 02490: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9081902, 0x02021b03    ; 02494: v_dual_add_f32 v2, v2, v12 :: v_dual_add_f32 v3, v3, v13
    dd 0xbfc60009    ; 0249c: s_wait_dscnt 0x9
    dd 0xc9081d02, 0x02021f03    ; 024a0: v_dual_add_f32 v2, v2, v14 :: v_dual_add_f32 v3, v3, v15
    dd 0xbfc60008    ; 024a8: s_wait_dscnt 0x8
    dd 0xbf8700a1    ; 024ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9082102, 0x02022303    ; 024b0: v_dual_add_f32 v2, v2, v16 :: v_dual_add_f32 v3, v3, v17
    dd 0xbfc60007    ; 024b8: s_wait_dscnt 0x7
    dd 0xc9083902, 0x02023b03    ; 024bc: v_dual_add_f32 v2, v2, v28 :: v_dual_add_f32 v3, v3, v29
    dd 0xbfc60006    ; 024c4: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 024c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083d02, 0x02023f03    ; 024cc: v_dual_add_f32 v2, v2, v30 :: v_dual_add_f32 v3, v3, v31
    dd 0xbfc60005    ; 024d4: s_wait_dscnt 0x5
    dd 0xc9084102, 0x02024303    ; 024d8: v_dual_add_f32 v2, v2, v32 :: v_dual_add_f32 v3, v3, v33
    dd 0xbfc60004    ; 024e0: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 024e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084502, 0x02024703    ; 024e8: v_dual_add_f32 v2, v2, v34 :: v_dual_add_f32 v3, v3, v35
    dd 0xbfc60003    ; 024f0: s_wait_dscnt 0x3
    dd 0xc9084902, 0x02024b03    ; 024f4: v_dual_add_f32 v2, v2, v36 :: v_dual_add_f32 v3, v3, v37
    dd 0xbfc60002    ; 024fc: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 02500: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084d02, 0x02024f03    ; 02504: v_dual_add_f32 v2, v2, v38 :: v_dual_add_f32 v3, v3, v39
    dd 0xbfc60000    ; 0250c: s_wait_dscnt 0x0
    dd 0xc9085102, 0x02025303    ; 02510: v_dual_add_f32 v2, v2, v40 :: v_dual_add_f32 v3, v3, v41
    dd 0xbf870091    ; 02518: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9085702, 0x02025503    ; 0251c: v_dual_add_f32 v2, v2, v43 :: v_dual_add_f32 v3, v3, v42
    dd 0x06040702    ; 02524: v_add_f32_e32 v2, v2, v3
    dd 0xbf880f9f    ; 02528: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000201    ; 0252c: ds_store_b32 v1, v2
    dd 0x8c7e007e    ; 02534: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7e020500    ; 02538: v_readfirstlane_b32 s1, v0
    dd 0xbf88ff83    ; 0253c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552084, 0x001b008f, 0x0140001c    ; 02540: v_dual_lshrrev_b32 v28, 4, v27 :: v_dual_bitop2_b32 v1, 15, v0 bitop3:0x40
    dd 0x36340083    ; 0254c: v_and_b32_e32 v26, 3, v0
    dd 0x85028501    ; 02550: s_lshr_b32 s2, s1, 5
    dd 0xbf8700a9    ; 02554: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x84038802    ; 02558: s_lshl_b32 s3, s2, 8
    dd 0x9622ff02, 0x00001200    ; 0255c: s_mul_i32 s34, s2, 0x1200
    dd 0x160634ff, 0x00001020    ; 02564: v_mul_u32_u24_e32 v3, 0x1020, v26
    dd 0x8b00ff03, 0x00000100    ; 0256c: s_and_b32 s0, s3, 0x100
    dd 0x30043884    ; 02574: v_lshlrev_b32_e32 v2, 4, v28
    dd 0xbf08ff01, 0x0000007f    ; 02578: s_cmp_gt_u32 s1, 0x7f
    dd 0xbfa206be    ; 02580: s_cbranch_scc1 1726
    dd 0xbfcb0003    ; 02584: s_wait_tensorcnt 0x3
    dd 0xd6460008, 0x040d1402    ; 02588: v_lshl_add_u32 v8, s2, 10, v3
    dd 0x30080087    ; 02590: v_lshlrev_b32_e32 v4, 7, v0
    dd 0xd60b001d, 0x0089ff01, 0x00000090    ; 02594: v_mad_u32_u24 v29, v1, 0x90, s34
    dd 0xbea40081    ; 025a0: s_mov_b32 s36, 1
    dd 0x84038103    ; 025a4: s_lshl_b32 s3, s3, 1
    dd 0x8125ff22, 0x00006480    ; 025a8: s_add_co_i32 s37, s34, 0x6480
    dd 0xd655001f, 0x04080703    ; 025b0: v_add3_u32 v31, v3, s3, v2
    dd 0x360608ff, 0x00000200    ; 025b8: v_and_b32_e32 v3, 0x200, v4
    dd 0xd646001e, 0x04750b1c    ; 025c0: v_lshl_add_u32 v30, v28, 5, v29
    dd 0x812dff22, 0x0000f480    ; 025c8: s_add_co_i32 s45, s34, 0xf480
    dd 0xbf881f9f    ; 025d0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2400, 0x0400001f    ; 025d4: ds_load_b128 v[4:7], v31 offset:9216
    dd 0xbfc00000    ; 025dc: s_wait_loadcnt 0x0
    dd 0xd6550020, 0x040a0708    ; 025e0: v_add3_u32 v32, v8, v3, v2
    dd 0xbf881f9f    ; 025e8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6480, 0x2200001e    ; 025ec: ds_load_b128 v[34:37], v30 offset:25728
    dd 0xdbfc6490, 0x2600001e    ; 025f4: ds_load_b128 v[38:41], v30 offset:25744
    dd 0xdbfcf480, 0x2a00001e    ; 025fc: ds_load_b128 v[42:45], v30 offset:62592
    dd 0xdbfcf490, 0x2e00001e    ; 02604: ds_load_b128 v[46:49], v30 offset:62608
    dd 0xbf880f9f    ; 0260c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x32000020    ; 02610: ds_load_b128 v[50:53], v32 offset:9216
    dd 0x85018601    ; 02618: s_lshr_b32 s1, s1, 6
    dd 0xbe870080    ; 0261c: s_mov_b32 s7, 0
    dd 0x9608ff02, 0x00005000    ; 02620: s_mul_i32 s8, s2, 0x5000
    dd 0xbe840090    ; 02628: s_mov_b32 s4, 16
    dd 0x9606ff01, 0x00005000    ; 0262c: s_mul_i32 s6, s1, 0x5000
    dd 0xbe890007    ; 02634: s_mov_b32 s9, s7
    dd 0xbe8100ff, 0xffff0000    ; 02638: s_mov_b32 s1, 0xffff0000
    dd 0xbfc60005    ; 02640: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00040001, 0x03400402    ; 02644: v_dual_lshlrev_b32 v2, 16, v4 :: v_dual_bitop2_b32 v3, s1, v4 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 02650: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704a9    ; 02658: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00050001, 0x37400536    ; 0265c: v_dual_lshlrev_b32 v54, 16, v5 :: v_dual_bitop2_b32 v55, s1, v5 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 02668: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x00060001, 0x3d40063c    ; 02670: v_dual_lshlrev_b32 v60, 16, v6 :: v_dual_bitop2_b32 v61, s1, v6 bitop3:0x40
    dd 0xbfc60004    ; 0267c: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1a024502    ; 02680: v_wmma_f32_16x16x4_f32 v[10:17], v[2:3], v[34:35], 0
    dd 0xbe8100ff, 0xffff0000    ; 02688: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704d9    ; 02690: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00070001, 0x23400722    ; 02694: v_dual_lshlrev_b32 v34, 16, v7 :: v_dual_bitop2_b32 v35, s1, v7 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 026a0: s_mov_b32 s1, 0xffff0000
    dd 0xbfc60000    ; 026a8: s_wait_dscnt 0x0
    dd 0xcf452090, 0x00320001, 0x3f40323e    ; 026ac: v_dual_lshlrev_b32 v62, 16, v50 :: v_dual_bitop2_b32 v63, s1, v50 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 026b8: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x00330001, 0x33403332    ; 026c0: v_dual_lshlrev_b32 v50, 16, v51 :: v_dual_bitop2_b32 v51, s1, v51 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 026cc: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704b9    ; 026d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00340001, 0x41403440    ; 026d8: v_dual_lshlrev_b32 v64, 16, v52 :: v_dual_bitop2_b32 v65, s1, v52 bitop3:0x40
    dd 0xcc5d0002, 0x1a02553e    ; 026e4: v_wmma_f32_16x16x4_f32 v[2:9], v[62:63], v[42:43], 0
    dd 0xbe8100ff, 0xffff0000    ; 026ec: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x00350001, 0x2b40352a    ; 026f4: v_dual_lshlrev_b32 v42, 16, v53 :: v_dual_bitop2_b32 v43, s1, v53 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a4936    ; 02700: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[36:37], v[10:17]
    dd 0xbf870113    ; 02708: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a5932    ; 0270c: v_wmma_f32_16x16x4_f32 v[2:9], v[50:51], v[44:45], v[2:9]
    dd 0xcc5d000a, 0x1c2a4d3c    ; 02714: v_wmma_f32_16x16x4_f32 v[10:17], v[60:61], v[38:39], v[10:17]
    dd 0xbf870112    ; 0271c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a5d40    ; 02720: v_wmma_f32_16x16x4_f32 v[2:9], v[64:65], v[46:47], v[2:9]
    dd 0xcc5d000a, 0x1c2a5122    ; 02728: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870002    ; 02730: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a612a    ; 02734: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[48:49], v[2:9]
    dd 0xbf881f9f    ; 0273c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2420, 0x2200001f    ; 02740: ds_load_b128 v[34:37], v31 offset:9248
    dd 0xdbfc64c0, 0x2600001e    ; 02748: ds_load_b128 v[38:41], v30 offset:25792
    dd 0xbf880f9f    ; 02750: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2420, 0x2a000020    ; 02754: ds_load_b128 v[42:45], v32 offset:9248
    dd 0xdbfc64d0, 0x2e00001e    ; 0275c: ds_load_b128 v[46:49], v30 offset:25808
    dd 0xdbfcf4c0, 0x3200001e    ; 02764: ds_load_b128 v[50:53], v30 offset:62656
    dd 0xdbfcf4d0, 0x3c00001e    ; 0276c: ds_load_b128 v[60:63], v30 offset:62672
    dd 0xbe8100ff, 0xffff0000    ; 02774: s_mov_b32 s1, 0xffff0000
    dd 0xbfc60005    ; 0277c: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220001, 0x37402236    ; 02780: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s1, v34 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 0278c: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704a9    ; 02794: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230001, 0x23402322    ; 02798: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s1, v35 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 027a4: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x00240001, 0x41402440    ; 027ac: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s1, v36 bitop3:0x40
    dd 0xbfc60004    ; 027b8: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 027bc: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe8100ff, 0xffff0000    ; 027c4: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704d9    ; 027cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250001, 0x25402524    ; 027d0: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s1, v37 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 027dc: s_mov_b32 s1, 0xffff0000
    dd 0xbfc60003    ; 027e4: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0001, 0x27402a26    ; 027e8: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s1, v42 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 027f4: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x002b0001, 0x2b402b2a    ; 027fc: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s1, v43 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 02808: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704c9    ; 02810: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0001, 0x37402c36    ; 02814: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s1, v44 bitop3:0x40
    dd 0xbfc60001    ; 02820: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 02824: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe8100ff, 0xffff0000    ; 0282c: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x002d0001, 0x27402d26    ; 02834: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s1, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 02840: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 02848: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 0284c: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 02854: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 0285c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02860: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 02864: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 0286c: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 02874: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 02878: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xd7600010, 0x02010166    ; 02880: v_readlane_b32 s16, v102, 0
    dd 0xd7600011, 0x02010366    ; 02888: v_readlane_b32 s17, v102, 1
    dd 0xd7600012, 0x02010566    ; 02890: v_readlane_b32 s18, v102, 2
    dd 0xd7600013, 0x02010766    ; 02898: v_readlane_b32 s19, v102, 3
    dd 0xd7600014, 0x02010966    ; 028a0: v_readlane_b32 s20, v102, 4
    dd 0xd7600015, 0x02010b66    ; 028a8: v_readlane_b32 s21, v102, 5
    dd 0xd7600016, 0x02010d66    ; 028b0: v_readlane_b32 s22, v102, 6
    dd 0xd7600017, 0x02010f66    ; 028b8: v_readlane_b32 s23, v102, 7
    dd 0xd7600018, 0x02011166    ; 028c0: v_readlane_b32 s24, v102, 8
    dd 0xd7600019, 0x02011366    ; 028c8: v_readlane_b32 s25, v102, 9
    dd 0xd760001a, 0x02011566    ; 028d0: v_readlane_b32 s26, v102, 10
    dd 0xd760001b, 0x02011766    ; 028d8: v_readlane_b32 s27, v102, 11
    dd 0xd760001c, 0x02011966    ; 028e0: v_readlane_b32 s28, v102, 12
    dd 0xd760001d, 0x02011b66    ; 028e8: v_readlane_b32 s29, v102, 13
    dd 0xd760001e, 0x02011d66    ; 028f0: v_readlane_b32 s30, v102, 14
    dd 0xd760001f, 0x02011f66    ; 028f8: v_readlane_b32 s31, v102, 15
    dd 0xa98e0618    ; 02900: s_add_nc_u64 s[14:15], s[24:25], s[6:7]
    dd 0x84928228    ; 02904: s_lshl_b64 s[18:19], s[40:41], 2
    dd 0x84068200    ; 02908: s_lshl_b32 s6, s0, 2
    dd 0xbe8500ff, 0x00014000    ; 0290c: s_mov_b32 s5, 0x14000
    dd 0xbe8200ff, 0x00100000    ; 02914: s_mov_b32 s2, 0x100000
    dd 0xbe8100ff, 0x00800000    ; 0291c: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 02924: s_mov_b32 s0, 0x7100000
    dd 0xbfc60000    ; 0292c: s_wait_dscnt 0x0
    dd 0xa9880818    ; 02930: s_add_nc_u64 s[8:9], s[24:25], s[8:9]
    dd 0xbe8c0088    ; 02934: s_mov_b32 s12, 8
    dd 0xbe8a00ff, 0x00080000    ; 02938: s_mov_b32 s10, 0x80000
    dd 0x8119ff22, 0x0000f900    ; 02940: s_add_co_i32 s25, s34, 0xf900
    dd 0xbeac0024    ; 02948: s_mov_b32 s44, s36
    dd 0xa996120e    ; 0294c: s_add_nc_u64 s[22:23], s[14:15], s[18:19]
    dd 0xbe8f0007    ; 02950: s_mov_b32 s15, s7
    dd 0xa99c1208    ; 02954: s_add_nc_u64 s[28:29], s[8:9], s[18:19]
    dd 0xbe980024    ; 02958: s_mov_b32 s24, s36
    dd 0xa99e0616    ; 0295c: s_add_nc_u64 s[30:31], s[22:23], s[6:7]
    dd 0xbe830001    ; 02960: s_mov_b32 s3, s1
    dd 0xbe8600ff, 0x00010000    ; 02964: s_mov_b32 s6, 0x10000
    dd 0xbe880000    ; 0296c: s_mov_b32 s8, s0
    dd 0xa9aeff1c, 0x00140100    ; 02970: s_add_nc_u64 s[46:47], s[28:29], 0x140100
    dd 0xbe890001    ; 02978: s_mov_b32 s9, s1
    dd 0xa99aff1c, 0x00140500    ; 0297c: s_add_nc_u64 s[26:27], s[28:29], 0x140500
    dd 0xbe8b0001    ; 02984: s_mov_b32 s11, s1
    dd 0xa9a6ff1e, 0x00000100    ; 02988: s_add_nc_u64 s[38:39], s[30:31], 0x100
    dd 0xbe8d0005    ; 02990: s_mov_b32 s13, s5
    dd 0x8b17ff2f, 0x01ffffff    ; 02994: s_and_b32 s23, s47, 0x1ffffff
    dd 0xbe8e0006    ; 0299c: s_mov_b32 s14, s6
    dd 0x8b1bff1b, 0x01ffffff    ; 029a0: s_and_b32 s27, s27, 0x1ffffff
    dd 0x8b13ff27, 0x01ffffff    ; 029a8: s_and_b32 s19, s39, 0x1ffffff
    dd 0x8c2fff17, 0x80000000    ; 029b0: s_or_b32 s47, s23, 0x80000000
    dd 0xbe9b129f    ; 029b8: s_bitset1_b32 s27, 31
    dd 0x8c27ff13, 0x80000000    ; 029bc: s_or_b32 s39, s19, 0x80000000
    dd 0xbf870009    ; 029c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0024    ; 029c8: tensor_load_to_lds s[36:39], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 029d4: v_nop
    dd 0xbfcb000a    ; 029d8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c082c    ; 029dc: tensor_load_to_lds s[44:47], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 029e8: v_nop
    dd 0xbfcb000a    ; 029ec: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0818    ; 029f0: tensor_load_to_lds s[24:27], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 029fc: v_nop
    dd 0xbfcb0003    ; 02a00: s_wait_tensorcnt 0x3
    dd 0xbf88ef9f    ; 02a04: s_wait_alu depctr_va_vdst(14)
    dd 0xdbfc2440, 0x2200001f    ; 02a08: ds_load_b128 v[34:37], v31 offset:9280
    dd 0xdbfc6d80, 0x2600001e    ; 02a10: ds_load_b128 v[38:41], v30 offset:28032
    dd 0xdbfc2440, 0x2a000020    ; 02a18: ds_load_b128 v[42:45], v32 offset:9280
    dd 0xdbfc6d90, 0x2e00001e    ; 02a20: ds_load_b128 v[46:49], v30 offset:28048
    dd 0xdbfcfd80, 0x3200001e    ; 02a28: ds_load_b128 v[50:53], v30 offset:64896
    dd 0xdbfcfd90, 0x3c00001e    ; 02a30: ds_load_b128 v[60:63], v30 offset:64912
    dd 0xbe9000ff, 0xffff0000    ; 02a38: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 02a40: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 02a44: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02a50: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 02a58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 02a5c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02a68: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 02a70: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 02a7c: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 02a80: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 02a88: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 02a90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 02a94: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02aa0: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 02aa8: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 02aac: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02ab8: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 02ac0: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02acc: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 02ad4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 02ad8: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 02ae4: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 02ae8: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 02af0: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 02af8: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 02b04: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 02b0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 02b10: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 02b18: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 02b20: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02b24: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 02b28: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 02b30: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 02b38: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 02b3c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 02b44: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2460, 0x2200001f    ; 02b48: ds_load_b128 v[34:37], v31 offset:9312
    dd 0xbf880f9f    ; 02b50: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2600001e    ; 02b54: ds_load_b128 v[38:41], v30 offset:28096
    dd 0xdbfc2460, 0x2a000020    ; 02b5c: ds_load_b128 v[42:45], v32 offset:9312
    dd 0xdbfc6dd0, 0x2e00001e    ; 02b64: ds_load_b128 v[46:49], v30 offset:28112
    dd 0xdbfcfdc0, 0x3200001e    ; 02b6c: ds_load_b128 v[50:53], v30 offset:64960
    dd 0xdbfcfdd0, 0x3c00001e    ; 02b74: ds_load_b128 v[60:63], v30 offset:64976
    dd 0xbe9000ff, 0xffff0000    ; 02b7c: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 02b84: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 02b88: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02b94: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 02b9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 02ba0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02bac: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 02bb4: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 02bc0: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 02bc4: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 02bcc: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 02bd4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 02bd8: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02be4: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 02bec: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 02bf0: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02bfc: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 02c04: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02c10: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 02c18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 02c1c: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 02c28: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 02c2c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 02c34: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 02c3c: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 02c48: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 02c50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 02c54: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 02c5c: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 02c64: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02c68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 02c6c: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 02c74: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 02c7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 02c80: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0x8149ff22, 0x00006d80    ; 02c88: s_add_co_i32 s73, s34, 0x6d80
    dd 0xbfc60000    ; 02c90: s_wait_dscnt 0x0
    dd 0xa9caff1e, 0x00000180    ; 02c94: s_add_nc_u64 s[74:75], s[30:31], 0x180
    dd 0x8145ff22, 0x0000fd80    ; 02c9c: s_add_co_i32 s69, s34, 0xfd80
    dd 0xa9c6ff1c, 0x00140180    ; 02ca4: s_add_nc_u64 s[70:71], s[28:29], 0x140180
    dd 0x8135ff22, 0x00010200    ; 02cac: s_add_co_i32 s53, s34, 0x10200
    dd 0xbec80024    ; 02cb4: s_mov_b32 s72, s36
    dd 0xa9b6ff1c, 0x00140580    ; 02cb8: s_add_nc_u64 s[54:55], s[28:29], 0x140580
    dd 0xbec40024    ; 02cc0: s_mov_b32 s68, s36
    dd 0x8b12ff4b, 0x01ffffff    ; 02cc4: s_and_b32 s18, s75, 0x1ffffff
    dd 0xbeb40024    ; 02ccc: s_mov_b32 s52, s36
    dd 0x8b13ff47, 0x01ffffff    ; 02cd0: s_and_b32 s19, s71, 0x1ffffff
    dd 0x8b14ff37, 0x01ffffff    ; 02cd8: s_and_b32 s20, s55, 0x1ffffff
    dd 0x8c4bff12, 0x80000000    ; 02ce0: s_or_b32 s75, s18, 0x80000000
    dd 0x8c47ff13, 0x80000000    ; 02ce8: s_or_b32 s71, s19, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0048    ; 02cf0: tensor_load_to_lds s[72:75], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02cfc: v_nop
    dd 0xbfcb000a    ; 02d00: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0844    ; 02d04: tensor_load_to_lds s[68:71], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 02d10: v_nop
    dd 0x8c37ff14, 0x80000000    ; 02d14: s_or_b32 s55, s20, 0x80000000
    dd 0xbfcb000a    ; 02d1c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0834    ; 02d20: tensor_load_to_lds s[52:55], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 02d2c: v_nop
    dd 0xbfcb0003    ; 02d30: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 02d34: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2480, 0x2200001f    ; 02d38: ds_load_b128 v[34:37], v31 offset:9344
    dd 0xbf880f9f    ; 02d40: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2600001e    ; 02d44: ds_load_b128 v[38:41], v30 offset:25728
    dd 0xdbfc2480, 0x2a000020    ; 02d4c: ds_load_b128 v[42:45], v32 offset:9344
    dd 0xdbfc6490, 0x2e00001e    ; 02d54: ds_load_b128 v[46:49], v30 offset:25744
    dd 0xdbfcf480, 0x3200001e    ; 02d5c: ds_load_b128 v[50:53], v30 offset:62592
    dd 0xdbfcf490, 0x3c00001e    ; 02d64: ds_load_b128 v[60:63], v30 offset:62608
    dd 0xbe9000ff, 0xffff0000    ; 02d6c: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 02d74: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 02d78: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02d84: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 02d8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 02d90: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02d9c: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 02da4: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 02db0: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 02db4: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 02dbc: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 02dc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 02dc8: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02dd4: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 02ddc: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 02de0: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02dec: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 02df4: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02e00: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 02e08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 02e0c: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 02e18: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 02e1c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 02e24: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 02e2c: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 02e38: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 02e40: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 02e44: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 02e4c: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 02e54: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02e58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 02e5c: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 02e64: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 02e6c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 02e70: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 02e78: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc24a0, 0x2200001f    ; 02e7c: ds_load_b128 v[34:37], v31 offset:9376
    dd 0xbf880f9f    ; 02e84: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2600001e    ; 02e88: ds_load_b128 v[38:41], v30 offset:25792
    dd 0xdbfc24a0, 0x2a000020    ; 02e90: ds_load_b128 v[42:45], v32 offset:9376
    dd 0xdbfc64d0, 0x2e00001e    ; 02e98: ds_load_b128 v[46:49], v30 offset:25808
    dd 0xdbfcf4c0, 0x3200001e    ; 02ea0: ds_load_b128 v[50:53], v30 offset:62656
    dd 0xdbfcf4d0, 0x3c00001e    ; 02ea8: ds_load_b128 v[60:63], v30 offset:62672
    dd 0xbe9000ff, 0xffff0000    ; 02eb0: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 02eb8: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 02ebc: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02ec8: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 02ed0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 02ed4: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02ee0: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 02ee8: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 02ef4: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 02ef8: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 02f00: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 02f08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 02f0c: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02f18: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 02f20: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 02f24: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02f30: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 02f38: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 02f44: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 02f4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 02f50: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 02f5c: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 02f60: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 02f68: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 02f70: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 02f7c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 02f84: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 02f88: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 02f90: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 02f98: s_wait_dscnt 0x0
    dd 0xbf870112    ; 02f9c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 02fa0: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 02fa8: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 02fb0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 02fb4: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbfc60000    ; 02fbc: s_wait_dscnt 0x0
    dd 0xa9a6ff1e, 0x00000200    ; 02fc0: s_add_nc_u64 s[38:39], s[30:31], 0x200
    dd 0xa9aeff1c, 0x00140200    ; 02fc8: s_add_nc_u64 s[46:47], s[28:29], 0x140200
    dd 0xa99aff1c, 0x00140600    ; 02fd0: s_add_nc_u64 s[26:27], s[28:29], 0x140600
    dd 0x8b13ff27, 0x01ffffff    ; 02fd8: s_and_b32 s19, s39, 0x1ffffff
    dd 0x8b17ff2f, 0x01ffffff    ; 02fe0: s_and_b32 s23, s47, 0x1ffffff
    dd 0x8b1bff1b, 0x01ffffff    ; 02fe8: s_and_b32 s27, s27, 0x1ffffff
    dd 0x8c27ff13, 0x80000000    ; 02ff0: s_or_b32 s39, s19, 0x80000000
    dd 0x8c2fff17, 0x80000000    ; 02ff8: s_or_b32 s47, s23, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0024    ; 03000: tensor_load_to_lds s[36:39], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 0300c: v_nop
    dd 0xbfcb000a    ; 03010: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c082c    ; 03014: tensor_load_to_lds s[44:47], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 03020: v_nop
    dd 0xbe9b129f    ; 03024: s_bitset1_b32 s27, 31
    dd 0xbfcb000a    ; 03028: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0818    ; 0302c: tensor_load_to_lds s[24:27], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 03038: v_nop
    dd 0xbfcb0003    ; 0303c: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 03040: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc24c0, 0x2200001f    ; 03044: ds_load_b128 v[34:37], v31 offset:9408
    dd 0xbf880f9f    ; 0304c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2600001e    ; 03050: ds_load_b128 v[38:41], v30 offset:28032
    dd 0xdbfc24c0, 0x2a000020    ; 03058: ds_load_b128 v[42:45], v32 offset:9408
    dd 0xdbfc6d90, 0x2e00001e    ; 03060: ds_load_b128 v[46:49], v30 offset:28048
    dd 0xdbfcfd80, 0x3200001e    ; 03068: ds_load_b128 v[50:53], v30 offset:64896
    dd 0xdbfcfd90, 0x3c00001e    ; 03070: ds_load_b128 v[60:63], v30 offset:64912
    dd 0xbe9000ff, 0xffff0000    ; 03078: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 03080: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 03084: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03090: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 03098: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 0309c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 030a8: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 030b0: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 030bc: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 030c0: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 030c8: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 030d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 030d4: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 030e0: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 030e8: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 030ec: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 030f8: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 03100: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 0310c: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 03114: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 03118: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 03124: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 03128: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 03130: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 03138: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03144: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 0314c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03150: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 03158: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03160: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03164: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 03168: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 03170: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 03178: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 0317c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 03184: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc24e0, 0x2200001f    ; 03188: ds_load_b128 v[34:37], v31 offset:9440
    dd 0xbf880f9f    ; 03190: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2600001e    ; 03194: ds_load_b128 v[38:41], v30 offset:28096
    dd 0xdbfc24e0, 0x2a000020    ; 0319c: ds_load_b128 v[42:45], v32 offset:9440
    dd 0xdbfc6dd0, 0x2e00001e    ; 031a4: ds_load_b128 v[46:49], v30 offset:28112
    dd 0xdbfcfdc0, 0x3200001e    ; 031ac: ds_load_b128 v[50:53], v30 offset:64960
    dd 0xdbfcfdd0, 0x3c00001e    ; 031b4: ds_load_b128 v[60:63], v30 offset:64976
    dd 0xbe9000ff, 0xffff0000    ; 031bc: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 031c4: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 031c8: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 031d4: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 031dc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 031e0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 031ec: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 031f4: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 03200: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03204: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 0320c: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 03214: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 03218: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03224: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 0322c: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 03230: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 0323c: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 03244: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03250: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 03258: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 0325c: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 03268: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 0326c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 03274: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 0327c: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03288: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 03290: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03294: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 0329c: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 032a4: s_wait_dscnt 0x0
    dd 0xbf870112    ; 032a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 032ac: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 032b4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 032bc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 032c0: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbfc60000    ; 032c8: s_wait_dscnt 0x0
    dd 0xa9caff1e, 0x00000280    ; 032cc: s_add_nc_u64 s[74:75], s[30:31], 0x280
    dd 0xa9c6ff1c, 0x00140280    ; 032d4: s_add_nc_u64 s[70:71], s[28:29], 0x140280
    dd 0xa9b6ff1c, 0x00140680    ; 032dc: s_add_nc_u64 s[54:55], s[28:29], 0x140680
    dd 0x8b12ff4b, 0x01ffffff    ; 032e4: s_and_b32 s18, s75, 0x1ffffff
    dd 0x8b13ff47, 0x01ffffff    ; 032ec: s_and_b32 s19, s71, 0x1ffffff
    dd 0x8b14ff37, 0x01ffffff    ; 032f4: s_and_b32 s20, s55, 0x1ffffff
    dd 0x8c4bff12, 0x80000000    ; 032fc: s_or_b32 s75, s18, 0x80000000
    dd 0x8c47ff13, 0x80000000    ; 03304: s_or_b32 s71, s19, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0048    ; 0330c: tensor_load_to_lds s[72:75], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 03318: v_nop
    dd 0xbfcb000a    ; 0331c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0844    ; 03320: tensor_load_to_lds s[68:71], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 0332c: v_nop
    dd 0x8c37ff14, 0x80000000    ; 03330: s_or_b32 s55, s20, 0x80000000
    dd 0xbfcb000a    ; 03338: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0834    ; 0333c: tensor_load_to_lds s[52:55], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 03348: v_nop
    dd 0xbfcb0003    ; 0334c: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 03350: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2500, 0x2200001f    ; 03354: ds_load_b128 v[34:37], v31 offset:9472
    dd 0xbf880f9f    ; 0335c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2600001e    ; 03360: ds_load_b128 v[38:41], v30 offset:25728
    dd 0xdbfc2500, 0x2a000020    ; 03368: ds_load_b128 v[42:45], v32 offset:9472
    dd 0xdbfc6490, 0x2e00001e    ; 03370: ds_load_b128 v[46:49], v30 offset:25744
    dd 0xdbfcf480, 0x3200001e    ; 03378: ds_load_b128 v[50:53], v30 offset:62592
    dd 0xdbfcf490, 0x3c00001e    ; 03380: ds_load_b128 v[60:63], v30 offset:62608
    dd 0xbe9000ff, 0xffff0000    ; 03388: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 03390: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 03394: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 033a0: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 033a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 033ac: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 033b8: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 033c0: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 033cc: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 033d0: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 033d8: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 033e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 033e4: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 033f0: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 033f8: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 033fc: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03408: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 03410: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 0341c: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 03424: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 03428: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 03434: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 03438: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 03440: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 03448: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03454: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 0345c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03460: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 03468: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03470: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03474: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 03478: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 03480: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 03488: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 0348c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 03494: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2520, 0x2200001f    ; 03498: ds_load_b128 v[34:37], v31 offset:9504
    dd 0xbf880f9f    ; 034a0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2600001e    ; 034a4: ds_load_b128 v[38:41], v30 offset:25792
    dd 0xdbfc2520, 0x2a000020    ; 034ac: ds_load_b128 v[42:45], v32 offset:9504
    dd 0xdbfc64d0, 0x2e00001e    ; 034b4: ds_load_b128 v[46:49], v30 offset:25808
    dd 0xdbfcf4c0, 0x3200001e    ; 034bc: ds_load_b128 v[50:53], v30 offset:62656
    dd 0xdbfcf4d0, 0x3c00001e    ; 034c4: ds_load_b128 v[60:63], v30 offset:62672
    dd 0xbe9000ff, 0xffff0000    ; 034cc: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 034d4: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 034d8: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 034e4: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 034ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 034f0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 034fc: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 03504: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 03510: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03514: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 0351c: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 03524: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 03528: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03534: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 0353c: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 03540: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 0354c: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 03554: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03560: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 03568: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 0356c: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 03578: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 0357c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 03584: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 0358c: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03598: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 035a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 035a4: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 035ac: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 035b4: s_wait_dscnt 0x0
    dd 0xbf870112    ; 035b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 035bc: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 035c4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf8704b2    ; 035cc: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a7d26    ; 035d0: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbfc60000    ; 035d8: s_wait_dscnt 0x0
    dd 0xa9a6ff1e, 0x00000300    ; 035dc: s_add_nc_u64 s[38:39], s[30:31], 0x300
    dd 0x8b13ff27, 0x01ffffff    ; 035e4: s_and_b32 s19, s39, 0x1ffffff
    dd 0xbf870499    ; 035ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c27ff13, 0x80000000    ; 035f0: s_or_b32 s39, s19, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0024    ; 035f8: tensor_load_to_lds s[36:39], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 03604: v_nop
    dd 0xbea5002d    ; 03608: s_mov_b32 s37, s45
    dd 0xa9a6ff1c, 0x00140300    ; 0360c: s_add_nc_u64 s[38:39], s[28:29], 0x140300
    dd 0xbf870499    ; 03614: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff27, 0x01ffffff    ; 03618: s_and_b32 s19, s39, 0x1ffffff
    dd 0x8c27ff13, 0x80000000    ; 03620: s_or_b32 s39, s19, 0x80000000
    dd 0xbfcb000a    ; 03628: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0824    ; 0362c: tensor_load_to_lds s[36:39], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 03638: v_nop
    dd 0xbea50019    ; 0363c: s_mov_b32 s37, s25
    dd 0xa9a6ff1c, 0x00140700    ; 03640: s_add_nc_u64 s[38:39], s[28:29], 0x140700
    dd 0xbf870499    ; 03648: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff27, 0x01ffffff    ; 0364c: s_and_b32 s19, s39, 0x1ffffff
    dd 0x8c27ff13, 0x80000000    ; 03654: s_or_b32 s39, s19, 0x80000000
    dd 0xbfcb000a    ; 0365c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0824    ; 03660: tensor_load_to_lds s[36:39], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 0366c: v_nop
    dd 0xbfcb0003    ; 03670: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 03674: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2540, 0x2200001f    ; 03678: ds_load_b128 v[34:37], v31 offset:9536
    dd 0xbf880f9f    ; 03680: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2600001e    ; 03684: ds_load_b128 v[38:41], v30 offset:28032
    dd 0xdbfc2540, 0x2a000020    ; 0368c: ds_load_b128 v[42:45], v32 offset:9536
    dd 0xdbfc6d90, 0x2e00001e    ; 03694: ds_load_b128 v[46:49], v30 offset:28048
    dd 0xdbfcfd80, 0x3200001e    ; 0369c: ds_load_b128 v[50:53], v30 offset:64896
    dd 0xdbfcfd90, 0x3c00001e    ; 036a4: ds_load_b128 v[60:63], v30 offset:64912
    dd 0xbe9000ff, 0xffff0000    ; 036ac: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 036b4: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 036b8: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 036c4: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 036cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 036d0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 036dc: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 036e4: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 036f0: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 036f4: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 036fc: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 03704: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 03708: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03714: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 0371c: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 03720: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 0372c: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 03734: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03740: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 03748: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 0374c: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 03758: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 0375c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 03764: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 0376c: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03778: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 03780: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03784: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 0378c: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03794: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03798: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 0379c: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 037a4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 037ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 037b0: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 037b8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2560, 0x2200001f    ; 037bc: ds_load_b128 v[34:37], v31 offset:9568
    dd 0xbf880f9f    ; 037c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2600001e    ; 037c8: ds_load_b128 v[38:41], v30 offset:28096
    dd 0xdbfc2560, 0x2a000020    ; 037d0: ds_load_b128 v[42:45], v32 offset:9568
    dd 0xdbfc6dd0, 0x2e00001e    ; 037d8: ds_load_b128 v[46:49], v30 offset:28112
    dd 0xdbfcfdc0, 0x3200001e    ; 037e0: ds_load_b128 v[50:53], v30 offset:64960
    dd 0xdbfcfdd0, 0x3c00001e    ; 037e8: ds_load_b128 v[60:63], v30 offset:64976
    dd 0xbe9000ff, 0xffff0000    ; 037f0: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60005    ; 037f8: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220010, 0x37402236    ; 037fc: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s16, v34 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03808: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704a9    ; 03810: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230010, 0x23402322    ; 03814: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s16, v35 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03820: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x00240010, 0x41402440    ; 03828: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s16, v36 bitop3:0x40
    dd 0xbfc60004    ; 03834: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03838: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe9000ff, 0xffff0000    ; 03840: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704d9    ; 03848: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250010, 0x25402524    ; 0384c: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s16, v37 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03858: s_mov_b32 s16, 0xffff0000
    dd 0xbfc60003    ; 03860: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0010, 0x27402a26    ; 03864: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s16, v42 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03870: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002b0010, 0x2b402b2a    ; 03878: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s16, v43 bitop3:0x40
    dd 0xbe9000ff, 0xffff0000    ; 03884: s_mov_b32 s16, 0xffff0000
    dd 0xbf8704c9    ; 0388c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0010, 0x37402c36    ; 03890: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s16, v44 bitop3:0x40
    dd 0xbfc60001    ; 0389c: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 038a0: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe9000ff, 0xffff0000    ; 038a8: s_mov_b32 s16, 0xffff0000
    dd 0xcf452090, 0x002d0010, 0x27402d26    ; 038b0: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s16, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 038bc: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 038c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 038c8: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 038d0: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 038d8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 038dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 038e0: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 038e8: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf8704d2    ; 038f0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc5d0002, 0x1c0a7d26    ; 038f4: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbfc60000    ; 038fc: s_wait_dscnt 0x0
    dd 0xa9a6ff1e, 0x00000380    ; 03900: s_add_nc_u64 s[38:39], s[30:31], 0x380
    dd 0xbea50049    ; 03908: s_mov_b32 s37, s73
    dd 0x8b13ff27, 0x01ffffff    ; 0390c: s_and_b32 s19, s39, 0x1ffffff
    dd 0x8c27ff13, 0x80000000    ; 03914: s_or_b32 s39, s19, 0x80000000
    dd 0xbf8704b9    ; 0391c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0024    ; 03920: tensor_load_to_lds s[36:39], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 0392c: v_nop
    dd 0xbea50045    ; 03930: s_mov_b32 s37, s69
    dd 0xa9a6ff1c, 0x00140380    ; 03934: s_add_nc_u64 s[38:39], s[28:29], 0x140380
    dd 0x8b00ff27, 0x01ffffff    ; 0393c: s_and_b32 s0, s39, 0x1ffffff
    dd 0xbf8704d9    ; 03944: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8c27ff00, 0x80000000    ; 03948: s_or_b32 s39, s0, 0x80000000
    dd 0xbfcb000a    ; 03950: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0824    ; 03954: tensor_load_to_lds s[36:39], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 03960: v_nop
    dd 0xbea50035    ; 03964: s_mov_b32 s37, s53
    dd 0xa9a6ff1c, 0x00140780    ; 03968: s_add_nc_u64 s[38:39], s[28:29], 0x140780
    dd 0x8b00ff27, 0x01ffffff    ; 03970: s_and_b32 s0, s39, 0x1ffffff
    dd 0xbf870009    ; 03978: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c27ff00, 0x80000000    ; 0397c: s_or_b32 s39, s0, 0x80000000
    dd 0xbfcb000a    ; 03984: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0824    ; 03988: tensor_load_to_lds s[36:39], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 03994: v_nop
    dd 0xbfcb0003    ; 03998: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0399c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2580, 0x2200001f    ; 039a0: ds_load_b128 v[34:37], v31 offset:9600
    dd 0xbf880f9f    ; 039a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2600001e    ; 039ac: ds_load_b128 v[38:41], v30 offset:25728
    dd 0xdbfc2580, 0x2a000020    ; 039b4: ds_load_b128 v[42:45], v32 offset:9600
    dd 0xdbfc6490, 0x2e00001e    ; 039bc: ds_load_b128 v[46:49], v30 offset:25744
    dd 0xdbfcf480, 0x3200001e    ; 039c4: ds_load_b128 v[50:53], v30 offset:62592
    dd 0xdbfcf490, 0x3c00001e    ; 039cc: ds_load_b128 v[60:63], v30 offset:62608
    dd 0xbe8000ff, 0xffff0000    ; 039d4: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60005    ; 039dc: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220000, 0x37402236    ; 039e0: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s0, v34 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 039ec: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 039f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230000, 0x23402322    ; 039f8: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s0, v35 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03a04: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00240000, 0x41402440    ; 03a0c: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s0, v36 bitop3:0x40
    dd 0xbfc60004    ; 03a18: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03a1c: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 03a24: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 03a2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250000, 0x25402524    ; 03a30: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s0, v37 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03a3c: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60003    ; 03a44: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0000, 0x27402a26    ; 03a48: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s0, v42 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03a54: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002b0000, 0x2b402b2a    ; 03a5c: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s0, v43 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03a68: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 03a70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0000, 0x37402c36    ; 03a74: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s0, v44 bitop3:0x40
    dd 0xbfc60001    ; 03a80: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 03a84: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 03a8c: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002d0000, 0x27402d26    ; 03a94: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s0, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03aa0: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 03aa8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03aac: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 03ab4: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03abc: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03ac0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 03ac4: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 03acc: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 03ad4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 03ad8: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 03ae0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25a0, 0x2200001f    ; 03ae4: ds_load_b128 v[34:37], v31 offset:9632
    dd 0xbf880f9f    ; 03aec: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2600001e    ; 03af0: ds_load_b128 v[38:41], v30 offset:25792
    dd 0xdbfc25a0, 0x2a000020    ; 03af8: ds_load_b128 v[42:45], v32 offset:9632
    dd 0xdbfc64d0, 0x2e00001e    ; 03b00: ds_load_b128 v[46:49], v30 offset:25808
    dd 0xdbfcf4c0, 0x3200001e    ; 03b08: ds_load_b128 v[50:53], v30 offset:62656
    dd 0xdbfcf4d0, 0x3c00001e    ; 03b10: ds_load_b128 v[60:63], v30 offset:62672
    dd 0xbe8000ff, 0xffff0000    ; 03b18: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60005    ; 03b20: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220000, 0x37402236    ; 03b24: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s0, v34 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03b30: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 03b38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230000, 0x23402322    ; 03b3c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s0, v35 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03b48: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00240000, 0x41402440    ; 03b50: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s0, v36 bitop3:0x40
    dd 0xbfc60004    ; 03b5c: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03b60: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 03b68: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 03b70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250000, 0x25402524    ; 03b74: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s0, v37 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03b80: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60003    ; 03b88: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0000, 0x27402a26    ; 03b8c: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s0, v42 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03b98: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002b0000, 0x2b402b2a    ; 03ba0: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s0, v43 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03bac: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 03bb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0000, 0x37402c36    ; 03bb8: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s0, v44 bitop3:0x40
    dd 0xbfc60001    ; 03bc4: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 03bc8: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 03bd0: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002d0000, 0x27402d26    ; 03bd8: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s0, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03be4: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 03bec: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03bf0: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 03bf8: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03c00: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03c04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 03c08: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 03c10: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 03c18: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 03c1c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbfcb0000    ; 03c24: s_wait_tensorcnt 0x0
    dd 0xbf881f9f    ; 03c28: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25c0, 0x2200001f    ; 03c2c: ds_load_b128 v[34:37], v31 offset:9664
    dd 0xbf880f9f    ; 03c34: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2600001e    ; 03c38: ds_load_b128 v[38:41], v30 offset:28032
    dd 0xdbfc25c0, 0x2a000020    ; 03c40: ds_load_b128 v[42:45], v32 offset:9664
    dd 0xdbfc6d90, 0x2e00001e    ; 03c48: ds_load_b128 v[46:49], v30 offset:28048
    dd 0xdbfcfd80, 0x3200001e    ; 03c50: ds_load_b128 v[50:53], v30 offset:64896
    dd 0xdbfcfd90, 0x3c00001e    ; 03c58: ds_load_b128 v[60:63], v30 offset:64912
    dd 0xbe8000ff, 0xffff0000    ; 03c60: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60005    ; 03c68: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220000, 0x37402236    ; 03c6c: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s0, v34 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03c78: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 03c80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230000, 0x23402322    ; 03c84: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s0, v35 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03c90: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00240000, 0x41402440    ; 03c98: v_dual_lshlrev_b32 v64, 16, v36 :: v_dual_bitop2_b32 v65, s0, v36 bitop3:0x40
    dd 0xbfc60004    ; 03ca4: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03ca8: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 03cb0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 03cb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250000, 0x25402524    ; 03cbc: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s0, v37 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03cc8: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60003    ; 03cd0: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0000, 0x27402a26    ; 03cd4: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s0, v42 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03ce0: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002b0000, 0x2b402b2a    ; 03ce8: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s0, v43 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03cf4: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 03cfc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0000, 0x37402c36    ; 03d00: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s0, v44 bitop3:0x40
    dd 0xbfc60001    ; 03d0c: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 03d10: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 03d18: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002d0000, 0x27402d26    ; 03d20: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s0, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03d2c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 03d34: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03d38: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d40    ; 03d40: v_wmma_f32_16x16x4_f32 v[10:17], v[64:65], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03d48: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03d4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7936    ; 03d50: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[60:61], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 03d58: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 03d60: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a7d26    ; 03d64: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[62:63], v[2:9]
    dd 0xbf881f9f    ; 03d6c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25e0, 0x2200001f    ; 03d70: ds_load_b128 v[34:37], v31 offset:9696
    dd 0xbf880f9f    ; 03d78: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2600001e    ; 03d7c: ds_load_b128 v[38:41], v30 offset:28096
    dd 0xdbfc25e0, 0x2a000020    ; 03d84: ds_load_b128 v[42:45], v32 offset:9696
    dd 0xdbfc6dd0, 0x2e00001e    ; 03d8c: ds_load_b128 v[46:49], v30 offset:28112
    dd 0xdbfcfdc0, 0x3200001e    ; 03d94: ds_load_b128 v[50:53], v30 offset:64960
    dd 0xbf88ff83    ; 03d9c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfcfdd0, 0x1e00001e    ; 03da0: ds_load_b128 v[30:33], v30 offset:64976
    dd 0xbe8000ff, 0xffff0000    ; 03da8: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60005    ; 03db0: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00220000, 0x37402236    ; 03db4: v_dual_lshlrev_b32 v54, 16, v34 :: v_dual_bitop2_b32 v55, s0, v34 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03dc0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 03dc8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230000, 0x23402322    ; 03dcc: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s0, v35 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03dd8: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x00240000, 0x3d40243c    ; 03de0: v_dual_lshlrev_b32 v60, 16, v36 :: v_dual_bitop2_b32 v61, s0, v36 bitop3:0x40
    dd 0xbfc60004    ; 03dec: s_wait_dscnt 0x4
    dd 0xcc5d000a, 0x1c2a4d36    ; 03df0: v_wmma_f32_16x16x4_f32 v[10:17], v[54:55], v[38:39], v[10:17]
    dd 0xbe8000ff, 0xffff0000    ; 03df8: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704d9    ; 03e00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00250000, 0x25402524    ; 03e04: v_dual_lshlrev_b32 v36, 16, v37 :: v_dual_bitop2_b32 v37, s0, v37 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03e10: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60003    ; 03e18: s_wait_dscnt 0x3
    dd 0xcf452090, 0x002a0000, 0x27402a26    ; 03e1c: v_dual_lshlrev_b32 v38, 16, v42 :: v_dual_bitop2_b32 v39, s0, v42 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03e28: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002b0000, 0x2b402b2a    ; 03e30: v_dual_lshlrev_b32 v42, 16, v43 :: v_dual_bitop2_b32 v43, s0, v43 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 03e3c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704c9    ; 03e44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002c0000, 0x37402c36    ; 03e48: v_dual_lshlrev_b32 v54, 16, v44 :: v_dual_bitop2_b32 v55, s0, v44 bitop3:0x40
    dd 0xbfc60001    ; 03e54: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a6526    ; 03e58: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[50:51], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 03e60: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x002d0000, 0x27402d26    ; 03e68: v_dual_lshlrev_b32 v38, 16, v45 :: v_dual_bitop2_b32 v39, s0, v45 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a5122    ; 03e74: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[40:41], v[10:17]
    dd 0xbf870113    ; 03e7c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a692a    ; 03e80: v_wmma_f32_16x16x4_f32 v[2:9], v[42:43], v[52:53], v[2:9]
    dd 0xcc5d000a, 0x1c2a5d3c    ; 03e88: v_wmma_f32_16x16x4_f32 v[10:17], v[60:61], v[46:47], v[10:17]
    dd 0xbfc60000    ; 03e90: s_wait_dscnt 0x0
    dd 0xbf870112    ; 03e94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a3d36    ; 03e98: v_wmma_f32_16x16x4_f32 v[2:9], v[54:55], v[30:31], v[2:9]
    dd 0xcc5d000a, 0x1c2a6124    ; 03ea0: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbf870002    ; 03ea8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d0002, 0x1c0a4126    ; 03eac: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[32:33], v[2:9]
    dd 0xbfc60000    ; 03eb4: s_wait_dscnt 0x0
    dd 0xbe95007e    ; 03eb8: s_mov_b32 s21, exec_lo
    dd 0x7d943880    ; 03ebc: v_cmpx_eq_u32_e32 0, v28
    dd 0xbfa5006c    ; 03ec0: s_cbranch_execz 108
    dd 0x301c0287    ; 03ec4: v_lshlrev_b32_e32 v14, 7, v1
    dd 0x7c980288    ; 03ec8: v_cmp_gt_u32_e32 vcc_lo, 8, v1
    dd 0xbf870002    ; 03ecc: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4c021d1d    ; 03ed0: v_sub_nc_u32_e32 v1, v29, v14
    dd 0xd501000e, 0x01a90084    ; 03ed4: v_cndmask_b32_e64 v14, 4, 0, vcc_lo
    dd 0x021e0702    ; 03edc: v_cndmask_b32_e32 v15, v2, v3, vcc_lo
    dd 0xd5010010, 0x01a90285    ; 03ee0: v_cndmask_b32_e64 v16, 5, 1, vcc_lo
    dd 0xd5010011, 0x01a90486    ; 03ee8: v_cndmask_b32_e64 v17, 6, 2, vcc_lo
    dd 0xd501001c, 0x01a90687    ; 03ef0: v_cndmask_b32_e64 v28, 7, 3, vcc_lo
    dd 0xd44a0000, 0x02021c81    ; 03ef8: v_cmp_eq_u32_e64 s0, 1, v14
    dd 0xd44a0001, 0x02021c82    ; 03f00: v_cmp_eq_u32_e64 s1, 2, v14
    dd 0xd44a0002, 0x02021c83    ; 03f08: v_cmp_eq_u32_e64 s2, 3, v14
    dd 0xd44a0003, 0x02021c85    ; 03f10: v_cmp_eq_u32_e64 s3, 5, v14
    dd 0xd44a0004, 0x02021c86    ; 03f18: v_cmp_eq_u32_e64 s4, 6, v14
    dd 0xd44a0005, 0x02021c87    ; 03f20: v_cmp_eq_u32_e64 s5, 7, v14
    dd 0xd44a0006, 0x02022082    ; 03f28: v_cmp_eq_u32_e64 s6, 2, v16
    dd 0xd44a0007, 0x02022083    ; 03f30: v_cmp_eq_u32_e64 s7, 3, v16
    dd 0xd44a0008, 0x02022084    ; 03f38: v_cmp_eq_u32_e64 s8, 4, v16
    dd 0xd44a0009, 0x02022086    ; 03f40: v_cmp_eq_u32_e64 s9, 6, v16
    dd 0xd44a000a, 0x02022087    ; 03f48: v_cmp_eq_u32_e64 s10, 7, v16
    dd 0xd44a000b, 0x02022281    ; 03f50: v_cmp_eq_u32_e64 s11, 1, v17
    dd 0xd44a000c, 0x02022283    ; 03f58: v_cmp_eq_u32_e64 s12, 3, v17
    dd 0xd44a000d, 0x02022284    ; 03f60: v_cmp_eq_u32_e64 s13, 4, v17
    dd 0xd44a000e, 0x02022285    ; 03f68: v_cmp_eq_u32_e64 s14, 5, v17
    dd 0xd44a000f, 0x02022287    ; 03f70: v_cmp_eq_u32_e64 s15, 7, v17
    dd 0xd44a0010, 0x02023881    ; 03f78: v_cmp_eq_u32_e64 s16, 1, v28
    dd 0xd44a0011, 0x02023882    ; 03f80: v_cmp_eq_u32_e64 s17, 2, v28
    dd 0xd44a0012, 0x02023884    ; 03f88: v_cmp_eq_u32_e64 s18, 4, v28
    dd 0xd44a0013, 0x02023885    ; 03f90: v_cmp_eq_u32_e64 s19, 5, v28
    dd 0xd44a0014, 0x02023886    ; 03f98: v_cmp_eq_u32_e64 s20, 6, v28
    dd 0xcf249102, 0x0003010f, 0x0f06040e    ; 03fa0: v_dual_cndmask_b32 v14, v2, v3, s0 :: v_dual_cndmask_b32 v15, v15, v4, s6
    dd 0xcf249102, 0x0b030102, 0x02100310    ; 03fac: v_dual_cndmask_b32 v16, v2, v3, s11 :: v_dual_cndmask_b32 v2, v2, v3, s16
    dd 0xbf88ef9f    ; 03fb8: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c6480, 0x00000a01    ; 03fbc: ds_store_b128 v1, v[10:13] offset:25728
    dd 0xbf88ff83    ; 03fc4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf24910e, 0x0104010f, 0x0a070503    ; 03fc8: v_dual_cndmask_b32 v3, v14, v4, s1 :: v_dual_cndmask_b32 v10, v15, v5, s7
    dd 0xcf249110, 0x6a040102, 0x0211040b    ; 03fd4: v_dual_cndmask_b32 v11, v16, v4, vcc_lo :: v_dual_cndmask_b32 v2, v2, v4, s17
    dd 0xbf870112    ; 03fe0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249103, 0x0205010a, 0x04080603    ; 03fe4: v_dual_cndmask_b32 v3, v3, v5, s2 :: v_dual_cndmask_b32 v4, v10, v6, s8
    dd 0xcf24910b, 0x0c050102, 0x026a050a    ; 03ff0: v_dual_cndmask_b32 v10, v11, v5, s12 :: v_dual_cndmask_b32 v2, v2, v5, vcc_lo
    dd 0xbf870112    ; 03ffc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca520706, 0x03040907    ; 04000: v_dual_cndmask_b32 v3, v6, v3 :: v_dual_cndmask_b32 v4, v7, v4
    dd 0xd5010005, 0x00360d0a    ; 04008: v_cndmask_b32_e64 v5, v10, v6, s13
    dd 0xbf870112    ; 04010: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x12060103, 0x03030702    ; 04014: v_dual_cndmask_b32 v2, v2, v6, s18 :: v_dual_cndmask_b32 v3, v3, v7, s3
    dd 0xcf249104, 0x09080105, 0x050e0704    ; 04020: v_dual_cndmask_b32 v4, v4, v8, s9 :: v_dual_cndmask_b32 v5, v5, v7, s14
    dd 0xbf870112    ; 0402c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x13070103, 0x06040802    ; 04030: v_dual_cndmask_b32 v2, v2, v7, s19 :: v_dual_cndmask_b32 v6, v3, v8, s4
    dd 0xd5010003, 0x002a1304    ; 0403c: v_cndmask_b32_e64 v3, v4, v9, s10
    dd 0xbf870092    ; 04044: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249108, 0x6a050102, 0x05140804    ; 04048: v_dual_cndmask_b32 v4, v8, v5, vcc_lo :: v_dual_cndmask_b32 v5, v2, v8, s20
    dd 0xcf249106, 0x05090104, 0x040f0902    ; 04054: v_dual_cndmask_b32 v2, v6, v9, s5 :: v_dual_cndmask_b32 v4, v4, v9, s15
    dd 0xbf870002    ; 04060: s_delay_alu instid0(VALU_DEP_2)
    dd 0x020a0b09    ; 04064: v_cndmask_b32_e32 v5, v9, v5, vcc_lo
    dd 0xbf880f9f    ; 04068: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cf480, 0x00000201    ; 0406c: ds_store_b128 v1, v[2:5] offset:62592
    dd 0x8c7e157e    ; 04074: s_or_b32 exec_lo, exec_lo, s21
    dd 0xbfa00333    ; 04078: s_branch 819
    dd 0xbfcb0001    ; 0407c: s_wait_tensorcnt 0x1
    dd 0xbfc00001    ; 04080: s_wait_loadcnt 0x1
    dd 0xd60b000a, 0x0089ff01, 0x00000090    ; 04084: v_mad_u32_u24 v10, v1, 0x90, s34
    dd 0x8b02ff03, 0x00000700    ; 04090: s_and_b32 s2, s3, 0x700
    dd 0xbe880081    ; 04098: s_mov_b32 s8, 1
    dd 0x8109ff22, 0x00006480    ; 0409c: s_add_co_i32 s9, s34, 0x6480
    dd 0x85068601    ; 040a4: s_lshr_b32 s6, s1, 6
    dd 0xd646000b, 0x04290b1c    ; 040a8: v_lshl_add_u32 v11, v28, 5, v10
    dd 0xbe870080    ; 040b0: s_mov_b32 s7, 0
    dd 0xbe840090    ; 040b4: s_mov_b32 s4, 16
    dd 0x84018102    ; 040b8: s_lshl_b32 s1, s2, 1
    dd 0xbf880f9f    ; 040bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x0c00000b    ; 040c0: ds_load_b128 v[12:15], v11 offset:25728
    dd 0xd655001d, 0x04080303    ; 040c8: v_add3_u32 v29, v3, s1, v2
    dd 0xbfc00000    ; 040d0: s_wait_loadcnt 0x0
    dd 0xdbfc6490, 0x1e00000b    ; 040d4: ds_load_b128 v[30:33], v11 offset:25744
    dd 0xaa82ff06, 0x00005000    ; 040dc: s_mul_u64 s[2:3], s[6:7], 0x5000
    dd 0xbf880f9f    ; 040e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x2200001d    ; 040e8: ds_load_b128 v[34:37], v29 offset:9216
    dd 0xbe8100ff, 0xffff0000    ; 040f0: s_mov_b32 s1, 0xffff0000
    dd 0xbfc60000    ; 040f8: s_wait_dscnt 0x0
    dd 0xcf452090, 0x00220001, 0x11402210    ; 040fc: v_dual_lshlrev_b32 v16, 16, v34 :: v_dual_bitop2_b32 v17, s1, v34 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 04108: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704a9    ; 04110: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230001, 0x23402322    ; 04114: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s1, v35 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 04120: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x00240001, 0x27402426    ; 04128: v_dual_lshlrev_b32 v38, 16, v36 :: v_dual_bitop2_b32 v39, s1, v36 bitop3:0x40
    dd 0xcc5d0002, 0x1a021910    ; 04134: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[12:13], 0
    dd 0xbe8100ff, 0xffff0000    ; 0413c: s_mov_b32 s1, 0xffff0000
    dd 0xbf870119    ; 04144: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00250001, 0x0d40250c    ; 04148: v_dual_lshlrev_b32 v12, 16, v37 :: v_dual_bitop2_b32 v13, s1, v37 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a1d22    ; 04154: v_wmma_f32_16x16x4_f32 v[2:9], v[34:35], v[14:15], v[2:9]
    dd 0xcc5d0002, 0x1c0a3d26    ; 0415c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[30:31], v[2:9]
    dd 0xbf870003    ; 04164: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a410c    ; 04168: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbf880f9f    ; 04170: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2420, 0x0c00001d    ; 04174: ds_load_b128 v[12:15], v29 offset:9248
    dd 0xdbfc64c0, 0x1e00000b    ; 0417c: ds_load_b128 v[30:33], v11 offset:25792
    dd 0xdbfc64d0, 0x2200000b    ; 04184: ds_load_b128 v[34:37], v11 offset:25808
    dd 0xbe8100ff, 0xffff0000    ; 0418c: s_mov_b32 s1, 0xffff0000
    dd 0xbfc60002    ; 04194: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0001, 0x11400c10    ; 04198: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s1, v12 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 041a4: s_mov_b32 s1, 0xffff0000
    dd 0xbf8704a9    ; 041ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0001, 0x0d400d0c    ; 041b0: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s1, v13 bitop3:0x40
    dd 0xbe8100ff, 0xffff0000    ; 041bc: s_mov_b32 s1, 0xffff0000
    dd 0xcf452090, 0x000e0001, 0x27400e26    ; 041c4: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s1, v14 bitop3:0x40
    dd 0xbfc60001    ; 041d0: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 041d4: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8100ff, 0xffff0000    ; 041dc: s_mov_b32 s1, 0xffff0000
    dd 0xbf870119    ; 041e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0001, 0x0f400f0e    ; 041e8: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s1, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 041f4: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 041fc: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04204: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 0420c: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xd760000c, 0x02010166    ; 04214: v_readlane_b32 s12, v102, 0
    dd 0xd760000d, 0x02010366    ; 0421c: v_readlane_b32 s13, v102, 1
    dd 0xd760000e, 0x02010566    ; 04224: v_readlane_b32 s14, v102, 2
    dd 0xd760000f, 0x02010766    ; 0422c: v_readlane_b32 s15, v102, 3
    dd 0xd7600010, 0x02010966    ; 04234: v_readlane_b32 s16, v102, 4
    dd 0xd7600011, 0x02010b66    ; 0423c: v_readlane_b32 s17, v102, 5
    dd 0xd7600012, 0x02010d66    ; 04244: v_readlane_b32 s18, v102, 6
    dd 0xd7600013, 0x02010f66    ; 0424c: v_readlane_b32 s19, v102, 7
    dd 0xd7600014, 0x02011166    ; 04254: v_readlane_b32 s20, v102, 8
    dd 0xd7600015, 0x02011366    ; 0425c: v_readlane_b32 s21, v102, 9
    dd 0xd7600016, 0x02011566    ; 04264: v_readlane_b32 s22, v102, 10
    dd 0xd7600017, 0x02011766    ; 0426c: v_readlane_b32 s23, v102, 11
    dd 0xd7600018, 0x02011966    ; 04274: v_readlane_b32 s24, v102, 12
    dd 0xd7600019, 0x02011b66    ; 0427c: v_readlane_b32 s25, v102, 13
    dd 0xd760001a, 0x02011d66    ; 04284: v_readlane_b32 s26, v102, 14
    dd 0xd760001b, 0x02011f66    ; 0428c: v_readlane_b32 s27, v102, 15
    dd 0xa98a0214    ; 04294: s_add_nc_u64 s[10:11], s[20:21], s[2:3]
    dd 0x848c8228    ; 04298: s_lshl_b64 s[12:13], s[40:41], 2
    dd 0x84068200    ; 0429c: s_lshl_b32 s6, s0, 2
    dd 0xbe8500ff, 0x00014000    ; 042a0: s_mov_b32 s5, 0x14000
    dd 0xbfc60000    ; 042a8: s_wait_dscnt 0x0
    dd 0xbe8200ff, 0x00100000    ; 042ac: s_mov_b32 s2, 0x100000
    dd 0xbe8100ff, 0x00800000    ; 042b4: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 042bc: s_mov_b32 s0, 0x7100000
    dd 0xa98a0c0a    ; 042c4: s_add_nc_u64 s[10:11], s[10:11], s[12:13]
    dd 0xbe830001    ; 042c8: s_mov_b32 s3, s1
    dd 0xa990060a    ; 042cc: s_add_nc_u64 s[16:17], s[10:11], s[6:7]
    dd 0xbe8600ff, 0x00010000    ; 042d0: s_mov_b32 s6, 0x10000
    dd 0xa98aff10, 0x00000100    ; 042d8: s_add_nc_u64 s[10:11], s[16:17], 0x100
    dd 0xbf870499    ; 042e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 042e4: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 042ec: s_bitset1_b32 s11, 31
    dd 0xbf870009    ; 042f0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 042f4: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 04300: v_nop
    dd 0xbfcb0001    ; 04304: s_wait_tensorcnt 0x1
    dd 0xbf88ef9f    ; 04308: s_wait_alu depctr_va_vdst(14)
    dd 0xdbfc2440, 0x0c00001d    ; 0430c: ds_load_b128 v[12:15], v29 offset:9280
    dd 0xdbfc6d80, 0x1e00000b    ; 04314: ds_load_b128 v[30:33], v11 offset:28032
    dd 0xdbfc6d90, 0x2200000b    ; 0431c: ds_load_b128 v[34:37], v11 offset:28048
    dd 0xbe8a00ff, 0xffff0000    ; 04324: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 0432c: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 04330: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 0433c: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 04344: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 04348: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 04354: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 0435c: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 04368: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 0436c: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 04374: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 0437c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 04380: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 0438c: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04394: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04398: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 0439c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 043a4: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 043ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2460, 0x0c00001d    ; 043b0: ds_load_b128 v[12:15], v29 offset:9312
    dd 0xdbfc6dc0, 0x1e00000b    ; 043b8: ds_load_b128 v[30:33], v11 offset:28096
    dd 0xdbfc6dd0, 0x2200000b    ; 043c0: ds_load_b128 v[34:37], v11 offset:28112
    dd 0xbe8a00ff, 0xffff0000    ; 043c8: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 043d0: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 043d4: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 043e0: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 043e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 043ec: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 043f8: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 04400: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 0440c: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04410: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 04418: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 04420: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 04424: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04430: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04438: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0443c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04440: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04448: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfc60000    ; 04450: s_wait_dscnt 0x0
    dd 0xbe8c0008    ; 04454: s_mov_b32 s12, s8
    dd 0x810dff22, 0x00006d80    ; 04458: s_add_co_i32 s13, s34, 0x6d80
    dd 0xa98eff10, 0x00000180    ; 04460: s_add_nc_u64 s[14:15], s[16:17], 0x180
    dd 0xbf870499    ; 04468: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0aff0f, 0x01ffffff    ; 0446c: s_and_b32 s10, s15, 0x1ffffff
    dd 0x8c0fff0a, 0x80000000    ; 04474: s_or_b32 s15, s10, 0x80000000
    dd 0xbf870009    ; 0447c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c000c    ; 04480: tensor_load_to_lds s[12:15], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 0448c: v_nop
    dd 0xbfcb0001    ; 04490: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 04494: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2480, 0x0c00001d    ; 04498: ds_load_b128 v[12:15], v29 offset:9344
    dd 0xdbfc6480, 0x1e00000b    ; 044a0: ds_load_b128 v[30:33], v11 offset:25728
    dd 0xdbfc6490, 0x2200000b    ; 044a8: ds_load_b128 v[34:37], v11 offset:25744
    dd 0xbe8a00ff, 0xffff0000    ; 044b0: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 044b8: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 044bc: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 044c8: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 044d0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 044d4: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 044e0: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 044e8: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 044f4: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 044f8: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 04500: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 04508: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 0450c: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04518: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04520: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04528: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04530: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 04538: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24a0, 0x0c00001d    ; 0453c: ds_load_b128 v[12:15], v29 offset:9376
    dd 0xdbfc64c0, 0x1e00000b    ; 04544: ds_load_b128 v[30:33], v11 offset:25792
    dd 0xdbfc64d0, 0x2200000b    ; 0454c: ds_load_b128 v[34:37], v11 offset:25808
    dd 0xbe8a00ff, 0xffff0000    ; 04554: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 0455c: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 04560: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 0456c: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 04574: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 04578: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 04584: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 0458c: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 04598: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 0459c: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 045a4: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 045ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 045b0: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 045bc: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 045c4: s_wait_dscnt 0x0
    dd 0xbf870191    ; 045c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 045cc: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 045d4: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfc60000    ; 045dc: s_wait_dscnt 0x0
    dd 0xa98aff10, 0x00000200    ; 045e0: s_add_nc_u64 s[10:11], s[16:17], 0x200
    dd 0xbf870499    ; 045e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 045ec: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 045f4: s_bitset1_b32 s11, 31
    dd 0xbf870009    ; 045f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 045fc: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 04608: v_nop
    dd 0xbfcb0001    ; 0460c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 04610: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24c0, 0x0c00001d    ; 04614: ds_load_b128 v[12:15], v29 offset:9408
    dd 0xdbfc6d80, 0x1e00000b    ; 0461c: ds_load_b128 v[30:33], v11 offset:28032
    dd 0xdbfc6d90, 0x2200000b    ; 04624: ds_load_b128 v[34:37], v11 offset:28048
    dd 0xbe8a00ff, 0xffff0000    ; 0462c: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 04634: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 04638: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 04644: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 0464c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 04650: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 0465c: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 04664: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 04670: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04674: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 0467c: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 04684: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 04688: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04694: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 0469c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 046a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 046a4: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 046ac: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 046b4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24e0, 0x0c00001d    ; 046b8: ds_load_b128 v[12:15], v29 offset:9440
    dd 0xdbfc6dc0, 0x1e00000b    ; 046c0: ds_load_b128 v[30:33], v11 offset:28096
    dd 0xdbfc6dd0, 0x2200000b    ; 046c8: ds_load_b128 v[34:37], v11 offset:28112
    dd 0xbe8a00ff, 0xffff0000    ; 046d0: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 046d8: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 046dc: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 046e8: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 046f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 046f4: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 04700: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 04708: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 04714: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04718: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 04720: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 04728: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 0472c: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04738: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04740: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04744: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04748: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04750: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfc60000    ; 04758: s_wait_dscnt 0x0
    dd 0xa98eff10, 0x00000280    ; 0475c: s_add_nc_u64 s[14:15], s[16:17], 0x280
    dd 0xbf870499    ; 04764: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0aff0f, 0x01ffffff    ; 04768: s_and_b32 s10, s15, 0x1ffffff
    dd 0x8c0fff0a, 0x80000000    ; 04770: s_or_b32 s15, s10, 0x80000000
    dd 0xbf870009    ; 04778: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c000c    ; 0477c: tensor_load_to_lds s[12:15], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 04788: v_nop
    dd 0xbfcb0001    ; 0478c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 04790: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2500, 0x0c00001d    ; 04794: ds_load_b128 v[12:15], v29 offset:9472
    dd 0xdbfc6480, 0x1e00000b    ; 0479c: ds_load_b128 v[30:33], v11 offset:25728
    dd 0xdbfc6490, 0x2200000b    ; 047a4: ds_load_b128 v[34:37], v11 offset:25744
    dd 0xbe8a00ff, 0xffff0000    ; 047ac: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 047b4: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 047b8: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 047c4: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 047cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 047d0: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 047dc: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 047e4: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 047f0: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 047f4: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 047fc: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 04804: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 04808: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04814: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 0481c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04820: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04824: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 0482c: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 04834: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2520, 0x0c00001d    ; 04838: ds_load_b128 v[12:15], v29 offset:9504
    dd 0xdbfc64c0, 0x1e00000b    ; 04840: ds_load_b128 v[30:33], v11 offset:25792
    dd 0xdbfc64d0, 0x2200000b    ; 04848: ds_load_b128 v[34:37], v11 offset:25808
    dd 0xbe8a00ff, 0xffff0000    ; 04850: s_mov_b32 s10, 0xffff0000
    dd 0xbfc60002    ; 04858: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c000a, 0x11400c10    ; 0485c: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s10, v12 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 04868: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704a9    ; 04870: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d000a, 0x0d400d0c    ; 04874: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s10, v13 bitop3:0x40
    dd 0xbe8a00ff, 0xffff0000    ; 04880: s_mov_b32 s10, 0xffff0000
    dd 0xcf452090, 0x000e000a, 0x27400e26    ; 04888: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s10, v14 bitop3:0x40
    dd 0xbfc60001    ; 04894: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04898: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8a00ff, 0xffff0000    ; 048a0: s_mov_b32 s10, 0xffff0000
    dd 0xbf870119    ; 048a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f000a, 0x0f400f0e    ; 048ac: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s10, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 048b8: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 048c0: s_wait_dscnt 0x0
    dd 0xbf870191    ; 048c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 048c8: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 048d0: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfc60000    ; 048d8: s_wait_dscnt 0x0
    dd 0xa98aff10, 0x00000300    ; 048dc: s_add_nc_u64 s[10:11], s[16:17], 0x300
    dd 0xbf870499    ; 048e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 048e8: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 048f0: s_bitset1_b32 s11, 31
    dd 0xbf870009    ; 048f4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 048f8: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 04904: v_nop
    dd 0xbfcb0001    ; 04908: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0490c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2540, 0x0c00001d    ; 04910: ds_load_b128 v[12:15], v29 offset:9536
    dd 0xdbfc6d80, 0x1e00000b    ; 04918: ds_load_b128 v[30:33], v11 offset:28032
    dd 0xdbfc6d90, 0x2200000b    ; 04920: ds_load_b128 v[34:37], v11 offset:28048
    dd 0xbe8900ff, 0xffff0000    ; 04928: s_mov_b32 s9, 0xffff0000
    dd 0xbfc60002    ; 04930: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0009, 0x11400c10    ; 04934: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s9, v12 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 04940: s_mov_b32 s9, 0xffff0000
    dd 0xbf8704a9    ; 04948: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0009, 0x0d400d0c    ; 0494c: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s9, v13 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 04958: s_mov_b32 s9, 0xffff0000
    dd 0xcf452090, 0x000e0009, 0x27400e26    ; 04960: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s9, v14 bitop3:0x40
    dd 0xbfc60001    ; 0496c: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04970: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8900ff, 0xffff0000    ; 04978: s_mov_b32 s9, 0xffff0000
    dd 0xbf870119    ; 04980: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0009, 0x0f400f0e    ; 04984: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s9, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04990: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04998: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0499c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 049a0: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 049a8: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 049b0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2560, 0x0c00001d    ; 049b4: ds_load_b128 v[12:15], v29 offset:9568
    dd 0xdbfc6dc0, 0x1e00000b    ; 049bc: ds_load_b128 v[30:33], v11 offset:28096
    dd 0xdbfc6dd0, 0x2200000b    ; 049c4: ds_load_b128 v[34:37], v11 offset:28112
    dd 0xbe8900ff, 0xffff0000    ; 049cc: s_mov_b32 s9, 0xffff0000
    dd 0xbfc60002    ; 049d4: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0009, 0x11400c10    ; 049d8: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s9, v12 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 049e4: s_mov_b32 s9, 0xffff0000
    dd 0xbf8704a9    ; 049ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0009, 0x0d400d0c    ; 049f0: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s9, v13 bitop3:0x40
    dd 0xbe8900ff, 0xffff0000    ; 049fc: s_mov_b32 s9, 0xffff0000
    dd 0xcf452090, 0x000e0009, 0x27400e26    ; 04a04: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s9, v14 bitop3:0x40
    dd 0xbfc60001    ; 04a10: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04a14: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8900ff, 0xffff0000    ; 04a1c: s_mov_b32 s9, 0xffff0000
    dd 0xbf870119    ; 04a24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0009, 0x0f400f0e    ; 04a28: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s9, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04a34: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04a3c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04a40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04a44: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04a4c: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfc60000    ; 04a54: s_wait_dscnt 0x0
    dd 0xbe89000d    ; 04a58: s_mov_b32 s9, s13
    dd 0xa98aff10, 0x00000380    ; 04a5c: s_add_nc_u64 s[10:11], s[16:17], 0x380
    dd 0xbf870499    ; 04a64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 04a68: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 04a70: s_bitset1_b32 s11, 31
    dd 0xbf870009    ; 04a74: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 04a78: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 04a84: v_nop
    dd 0xbfcb0001    ; 04a88: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 04a8c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2580, 0x0c00001d    ; 04a90: ds_load_b128 v[12:15], v29 offset:9600
    dd 0xdbfc6480, 0x1e00000b    ; 04a98: ds_load_b128 v[30:33], v11 offset:25728
    dd 0xdbfc6490, 0x2200000b    ; 04aa0: ds_load_b128 v[34:37], v11 offset:25744
    dd 0xbe8000ff, 0xffff0000    ; 04aa8: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60002    ; 04ab0: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0000, 0x11400c10    ; 04ab4: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s0, v12 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04ac0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04ac8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0000, 0x0d400d0c    ; 04acc: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s0, v13 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04ad8: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x000e0000, 0x27400e26    ; 04ae0: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s0, v14 bitop3:0x40
    dd 0xbfc60001    ; 04aec: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04af0: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 04af8: s_mov_b32 s0, 0xffff0000
    dd 0xbf870119    ; 04b00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0000, 0x0f400f0e    ; 04b04: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s0, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04b10: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04b18: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04b1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04b20: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04b28: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 04b30: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25a0, 0x0c00001d    ; 04b34: ds_load_b128 v[12:15], v29 offset:9632
    dd 0xdbfc64c0, 0x1e00000b    ; 04b3c: ds_load_b128 v[30:33], v11 offset:25792
    dd 0xdbfc64d0, 0x2200000b    ; 04b44: ds_load_b128 v[34:37], v11 offset:25808
    dd 0xbe8000ff, 0xffff0000    ; 04b4c: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60002    ; 04b54: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0000, 0x11400c10    ; 04b58: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s0, v12 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04b64: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04b6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0000, 0x0d400d0c    ; 04b70: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s0, v13 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04b7c: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x000e0000, 0x27400e26    ; 04b84: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s0, v14 bitop3:0x40
    dd 0xbfc60001    ; 04b90: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04b94: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 04b9c: s_mov_b32 s0, 0xffff0000
    dd 0xbf870119    ; 04ba4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0000, 0x0f400f0e    ; 04ba8: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s0, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04bb4: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04bbc: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04bc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04bc4: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04bcc: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfcb0000    ; 04bd4: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 04bd8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25c0, 0x0c00001d    ; 04bdc: ds_load_b128 v[12:15], v29 offset:9664
    dd 0xdbfc6d80, 0x1e00000b    ; 04be4: ds_load_b128 v[30:33], v11 offset:28032
    dd 0xdbfc6d90, 0x2200000b    ; 04bec: ds_load_b128 v[34:37], v11 offset:28048
    dd 0xbe8000ff, 0xffff0000    ; 04bf4: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60002    ; 04bfc: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0000, 0x11400c10    ; 04c00: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s0, v12 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04c0c: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04c14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0000, 0x0d400d0c    ; 04c18: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s0, v13 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04c24: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x000e0000, 0x27400e26    ; 04c2c: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s0, v14 bitop3:0x40
    dd 0xbfc60001    ; 04c38: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04c3c: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 04c44: s_mov_b32 s0, 0xffff0000
    dd 0xbf870119    ; 04c4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0000, 0x0f400f0e    ; 04c50: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s0, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04c5c: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04c64: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04c68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04c6c: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04c74: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbf880f9f    ; 04c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25e0, 0x0c00001d    ; 04c80: ds_load_b128 v[12:15], v29 offset:9696
    dd 0xdbfc6dc0, 0x1e00000b    ; 04c88: ds_load_b128 v[30:33], v11 offset:28096
    dd 0xdbfc6dd0, 0x2200000b    ; 04c90: ds_load_b128 v[34:37], v11 offset:28112
    dd 0xbe8000ff, 0xffff0000    ; 04c98: s_mov_b32 s0, 0xffff0000
    dd 0xbfc60002    ; 04ca0: s_wait_dscnt 0x2
    dd 0xcf452090, 0x000c0000, 0x11400c10    ; 04ca4: v_dual_lshlrev_b32 v16, 16, v12 :: v_dual_bitop2_b32 v17, s0, v12 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04cb0: s_mov_b32 s0, 0xffff0000
    dd 0xbf8704a9    ; 04cb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0000, 0x0d400d0c    ; 04cbc: v_dual_lshlrev_b32 v12, 16, v13 :: v_dual_bitop2_b32 v13, s0, v13 bitop3:0x40
    dd 0xbe8000ff, 0xffff0000    ; 04cc8: s_mov_b32 s0, 0xffff0000
    dd 0xcf452090, 0x000e0000, 0x27400e26    ; 04cd0: v_dual_lshlrev_b32 v38, 16, v14 :: v_dual_bitop2_b32 v39, s0, v14 bitop3:0x40
    dd 0xbfc60001    ; 04cdc: s_wait_dscnt 0x1
    dd 0xcc5d0002, 0x1c0a3d10    ; 04ce0: v_wmma_f32_16x16x4_f32 v[2:9], v[16:17], v[30:31], v[2:9]
    dd 0xbe8000ff, 0xffff0000    ; 04ce8: s_mov_b32 s0, 0xffff0000
    dd 0xbf870119    ; 04cf0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x000f0000, 0x0f400f0e    ; 04cf4: v_dual_lshlrev_b32 v14, 16, v15 :: v_dual_bitop2_b32 v15, s0, v15 bitop3:0x40
    dd 0xcc5d0002, 0x1c0a410c    ; 04d00: v_wmma_f32_16x16x4_f32 v[2:9], v[12:13], v[32:33], v[2:9]
    dd 0xbfc60000    ; 04d08: s_wait_dscnt 0x0
    dd 0xbf870191    ; 04d0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d0002, 0x1c0a4526    ; 04d10: v_wmma_f32_16x16x4_f32 v[2:9], v[38:39], v[34:35], v[2:9]
    dd 0xcc5d0002, 0x1c0a490e    ; 04d18: v_wmma_f32_16x16x4_f32 v[2:9], v[14:15], v[36:37], v[2:9]
    dd 0xbfc60000    ; 04d20: s_wait_dscnt 0x0
    dd 0xbe80007e    ; 04d24: s_mov_b32 s0, exec_lo
    dd 0x7d943880    ; 04d28: v_cmpx_eq_u32_e32 0, v28
    dd 0x30020287    ; 04d2c: v_lshlrev_b32_e32 v1, 7, v1
    dd 0xbf870001    ; 04d30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4c02030a    ; 04d34: v_sub_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 04d38: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6480, 0x00000201    ; 04d3c: ds_store_b128 v1, v[2:5] offset:25728
    dd 0x8c7e007e    ; 04d44: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 04d48: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 04d4c: s_barrier_signal -1
    dd 0xbf88ff83    ; 04d50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 04d54: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf94ffff    ; 04d60: s_barrier_wait 0xffff
    dd 0xbe80007e    ; 04d64: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 04d68: v_cmpx_gt_u32_e32 0x68, v0
    dd 0xbfa500f0    ; 04d70: s_cbranch_execz 240
    dd 0xd7394001, 0x0202028b    ; 04d74: v_lshrrev_b16 v1.h, 11, v1.l op_sel:[0,0,1]
    dd 0xbf8700a1    ; 04d7c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e06d781    ; 04d80: v_cvt_u32_u16_e32 v3, v1.h
    dd 0xd7054801, 0x02013501    ; 04d84: v_mul_lo_u16 v1.h, v1.h, 26 op_sel:[1,0,1]
    dd 0xd7041002, 0x02020300    ; 04d8c: v_sub_nc_u16 v2.l, v0.l, v1.h op_sel:[0,1,0]
    dd 0xbf870131    ; 04d94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd7624001, 0x0201ff02, 0x000000ff    ; 04d98: v_and_b16 v1.h, v2.l, 0xff op_sel:[0,0,1]
    dd 0x360804ff, 0x000000ff    ; 04da4: v_and_b32_e32 v4, 0xff, v2
    dd 0xbe81007e    ; 04dac: s_mov_b32 s1, exec_lo
    dd 0x7d730297    ; 04db0: v_cmpx_lt_u16_e32 23, v1.h
    dd 0x8d01017e    ; 04db4: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5002f    ; 04db8: s_cbranch_execz 47
    dd 0x300a0683    ; 04dbc: v_lshlrev_b32_e32 v5, 3, v3
    dd 0xbf870091    ; 04dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460005, 0x04150504    ; 04dc4: v_lshl_add_u32 v5, v4, 2, v5
    dd 0x4a140aff, 0x00013c80    ; 04dcc: v_add_nc_u32_e32 v10, 0x13c80, v5
    dd 0x4a100aff, 0x00013c20    ; 04dd4: v_add_nc_u32_e32 v8, 0x13c20, v5
    dd 0x4a120aff, 0x00013c40    ; 04ddc: v_add_nc_u32_e32 v9, 0x13c40, v5
    dd 0x4a0a0aff, 0x00013c60    ; 04de4: v_add_nc_u32_e32 v5, 0x13c60, v5
    dd 0xbf883f9f    ; 04dec: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0800, 0x0600000a    ; 04df0: ds_load_2addr_b32 v[6:7], v10 offset1:8
    dd 0xbf882f9f    ; 04df8: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d80000, 0x0b000008    ; 04dfc: ds_load_b32 v11, v8
    dd 0xbf881f9f    ; 04e04: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x0c000009    ; 04e08: ds_load_b32 v12, v9
    dd 0xbf880f9f    ; 04e10: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x05000005    ; 04e14: ds_load_b32 v5, v5
    dd 0xbf88ff87    ; 04e1c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8dc1810, 0x0800000a    ; 04e20: ds_load_2addr_b32 v[8:9], v10 offset0:16 offset1:24
    dd 0xbf88ff83    ; 04e28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d80080, 0x0a00000a    ; 04e2c: ds_load_b32 v10, v10 offset:128
    dd 0xbfc60004    ; 04e34: s_wait_dscnt 0x4
    dd 0x06161680    ; 04e38: v_add_f32_e32 v11, 0, v11
    dd 0xbfc60003    ; 04e3c: s_wait_dscnt 0x3
    dd 0xbf8700a1    ; 04e40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0616190b    ; 04e44: v_add_f32_e32 v11, v11, v12
    dd 0xbfc60002    ; 04e48: s_wait_dscnt 0x2
    dd 0x060a0b0b    ; 04e4c: v_add_f32_e32 v5, v11, v5
    dd 0xbf870091    ; 04e50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0d05    ; 04e54: v_add_f32_e32 v5, v5, v6
    dd 0x060a0f05    ; 04e58: v_add_f32_e32 v5, v5, v7
    dd 0xbfc60001    ; 04e5c: s_wait_dscnt 0x1
    dd 0xbf870091    ; 04e60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a1105    ; 04e64: v_add_f32_e32 v5, v5, v8
    dd 0x060a1305    ; 04e68: v_add_f32_e32 v5, v5, v9
    dd 0xbfc60000    ; 04e6c: s_wait_dscnt 0x0
    dd 0xbf870001    ; 04e70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060a1505    ; 04e74: v_add_f32_e32 v5, v5, v10
    dd 0xbe813001    ; 04e78: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa5008a    ; 04e7c: s_cbranch_execz 138
    dd 0xd7600004, 0x02010166    ; 04e80: v_readlane_b32 s4, v102, 0
    dd 0xd7600005, 0x02010366    ; 04e88: v_readlane_b32 s5, v102, 1
    dd 0xd7600006, 0x02010566    ; 04e90: v_readlane_b32 s6, v102, 2
    dd 0xd7600007, 0x02010766    ; 04e98: v_readlane_b32 s7, v102, 3
    dd 0xd7600008, 0x02010966    ; 04ea0: v_readlane_b32 s8, v102, 4
    dd 0xd7600009, 0x02010b66    ; 04ea8: v_readlane_b32 s9, v102, 5
    dd 0xd760000a, 0x02010d66    ; 04eb0: v_readlane_b32 s10, v102, 6
    dd 0xd760000b, 0x02010f66    ; 04eb8: v_readlane_b32 s11, v102, 7
    dd 0xd760000c, 0x02011166    ; 04ec0: v_readlane_b32 s12, v102, 8
    dd 0xd760000d, 0x02011366    ; 04ec8: v_readlane_b32 s13, v102, 9
    dd 0xd760000e, 0x02011566    ; 04ed0: v_readlane_b32 s14, v102, 10
    dd 0xd760000f, 0x02011766    ; 04ed8: v_readlane_b32 s15, v102, 11
    dd 0xd7600010, 0x02011966    ; 04ee0: v_readlane_b32 s16, v102, 12
    dd 0xd7600011, 0x02011b66    ; 04ee8: v_readlane_b32 s17, v102, 13
    dd 0xd7600012, 0x02011d66    ; 04ef0: v_readlane_b32 s18, v102, 14
    dd 0xd7600013, 0x02011f66    ; 04ef8: v_readlane_b32 s19, v102, 15
    dd 0xbf10800c    ; 04f00: s_cmp_eq_u64 s[12:13], 0
    dd 0xbfa20067    ; 04f04: s_cbranch_scc1 103
    dd 0x7c790290    ; 04f08: v_cmp_gt_u16_e32 vcc_lo, 16, v1.h
    dd 0xcf4110d0, 0x00040082, 0x06000305    ; 04f0c: v_dual_add_nc_u32 v5, -16, v4 :: v_dual_lshlrev_b32 v6, 2, v3
    dd 0xca2000ff, 0x070808c8, 0x00001200    ; 04f18: v_dual_mov_b32 v7, 0x1200 :: v_dual_add_nc_u32 v8, -8, v4
    dd 0x7e1202ff, 0x00002400    ; 04f24: v_mov_b32_e32 v9, 0x2400
    dd 0xbf88ff83    ; 04f2c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e1402ff, 0x00003600    ; 04f30: v_mov_b32_e32 v10, 0x3600
    dd 0x7e1602ff, 0x00004800    ; 04f38: v_mov_b32_e32 v11, 0x4800
    dd 0x7e1802ff, 0x00005a00    ; 04f40: v_mov_b32_e32 v12, 0x5a00
    dd 0x7e1a02ff, 0x00006c00    ; 04f48: v_mov_b32_e32 v13, 0x6c00
    dd 0x7e1c02ff, 0x00007e00    ; 04f50: v_mov_b32_e32 v14, 0x7e00
    dd 0xd501000f, 0x01a900ff, 0x00009000    ; 04f58: v_cndmask_b32_e64 v15, 0x9000, 0, vcc_lo
    dd 0x020a0905    ; 04f64: v_cndmask_b32_e32 v5, v5, v4, vcc_lo
    dd 0xca520eff, 0x07040908, 0x00009000    ; 04f68: v_dual_cndmask_b32 v7, 0x9000, v7 :: v_dual_cndmask_b32 v4, v8, v4
    dd 0xca5212ff, 0x080814ff, 0x0000a200    ; 04f74: v_dual_cndmask_b32 v8, 0xa200, v9 :: v_dual_cndmask_b32 v9, 0xa200, v10
    dd 0xca5216ff, 0x0a0a18ff, 0x0000b400    ; 04f80: v_dual_cndmask_b32 v10, 0xb400, v11 :: v_dual_cndmask_b32 v11, 0xb400, v12
    dd 0xca521aff, 0x0c0c1cff, 0x0000c600    ; 04f8c: v_dual_cndmask_b32 v12, 0xc600, v13 :: v_dual_cndmask_b32 v13, 0xc600, v14
    dd 0xbf870094    ; 04f98: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf451084, 0x00050084, 0x04000405    ; 04f9c: v_dual_lshlrev_b32 v5, 4, v5 :: v_dual_lshlrev_b32 v4, 4, v4
    dd 0xd655000e, 0x041a0b0f    ; 04fa8: v_add3_u32 v14, v15, v5, v6
    dd 0xbf870002    ; 04fb0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550007, 0x041a0907    ; 04fb4: v_add3_u32 v7, v7, v4, v6
    dd 0xd6550008, 0x041a0b08    ; 04fbc: v_add3_u32 v8, v8, v5, v6
    dd 0xd6550009, 0x041a0909    ; 04fc4: v_add3_u32 v9, v9, v4, v6
    dd 0xd655000a, 0x041a0b0a    ; 04fcc: v_add3_u32 v10, v10, v5, v6
    dd 0xd655000b, 0x041a090b    ; 04fd4: v_add3_u32 v11, v11, v4, v6
    dd 0xbf885f9f    ; 04fdc: s_wait_alu depctr_va_vdst(5)
    dd 0xd8d86480, 0x0e00000e    ; 04fe0: ds_load_b32 v14, v14 offset:25728
    dd 0xbf884f9f    ; 04fe8: s_wait_alu depctr_va_vdst(4)
    dd 0xd8d86480, 0x07000007    ; 04fec: ds_load_b32 v7, v7 offset:25728
    dd 0xbf883f9f    ; 04ff4: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d86480, 0x08000008    ; 04ff8: ds_load_b32 v8, v8 offset:25728
    dd 0xbf882f9f    ; 05000: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d86480, 0x09000009    ; 05004: ds_load_b32 v9, v9 offset:25728
    dd 0xbf881f9f    ; 0500c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86480, 0x0a00000a    ; 05010: ds_load_b32 v10, v10 offset:25728
    dd 0xbf880f9f    ; 05018: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x0b00000b    ; 0501c: ds_load_b32 v11, v11 offset:25728
    dd 0xd6550005, 0x041a0b0c    ; 05024: v_add3_u32 v5, v12, v5, v6
    dd 0xd6550004, 0x041a090d    ; 0502c: v_add3_u32 v4, v13, v4, v6
    dd 0xbf881f9f    ; 05034: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86480, 0x05000005    ; 05038: ds_load_b32 v5, v5 offset:25728
    dd 0xbf880f9f    ; 05040: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x04000004    ; 05044: ds_load_b32 v4, v4 offset:25728
    dd 0xbfc60007    ; 0504c: s_wait_dscnt 0x7
    dd 0x060c1c80    ; 05050: v_add_f32_e32 v6, 0, v14
    dd 0xbfc60006    ; 05054: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 05058: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 0505c: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 05060: s_wait_dscnt 0x5
    dd 0x060c1106    ; 05064: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 05068: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0506c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 05070: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 05074: s_wait_dscnt 0x3
    dd 0x060c1506    ; 05078: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 0507c: s_wait_dscnt 0x2
    dd 0xbf8700b1    ; 05080: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 05084: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 05088: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 0508c: s_wait_alu depctr_vm_vsrc(1)
    dd 0x060a0b06    ; 05090: v_add_f32_e32 v5, v6, v5
    dd 0xbfc60000    ; 05094: s_wait_dscnt 0x0
    dd 0xbf870001    ; 05098: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060a0905    ; 0509c: v_add_f32_e32 v5, v5, v4
    dd 0xbfa00001    ; 050a0: s_branch 1
    dd 0x7e0a0280    ; 050a4: v_mov_b32_e32 v5, 0
    dd 0x8c7e017e    ; 050a8: s_or_b32 exec_lo, exec_lo, s1
    dd 0x4a060621    ; 050ac: v_add_nc_u32_e32 v3, s33, v3
    dd 0xbf870001    ; 050b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88065b    ; 050b4: v_cmp_gt_i32_e32 vcc_lo, s91, v3
    dd 0x8b7e6a7e    ; 050b8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5001d    ; 050bc: s_cbranch_execz 29
    dd 0xbe8100ff, 0x000000ff    ; 050c0: s_mov_b32 s1, 0xff
    dd 0xbf88ff83    ; 050c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf212080, 0x00000001, 0x04400207    ; 050cc: v_dual_mov_b32 v7, 0 :: v_dual_bitop2_b32 v4, s1, v2 bitop3:0x40
    dd 0x7c9a0ac1    ; 050d8: v_cmp_ne_u32_e32 vcc_lo, -1, v5
    dd 0xbeb10080    ; 050dc: s_mov_b32 s49, 0
    dd 0xbf8704a9    ; 050e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6fa0002, 0x00c11503    ; 050e4: v_mad_nc_u64_u32 v[2:3], v3, 10, s[48:49]
    dd 0xbe8100ff, 0x7fc00000    ; 050ec: s_mov_b32 s1, 0x7fc00000
    dd 0xcf449082, 0x00040001, 0x086a0506    ; 050f4: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_cndmask_b32 v8, s1, v5, vcc_lo
    dd 0xbf870092    ; 05100: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x0139ff02, 0x00000068    ; 05104: v_mad_nc_u64_u32 v[4:5], v2, 0x68, s[78:79]
    dd 0xd60b0005, 0x0415ff03, 0x00000068    ; 05110: v_mad_u32_u24 v5, v3, 0x68, v5
    dd 0xbf870001    ; 0511c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d04    ; 05120: v_add_nc_u64_e32 v[2:3], v[4:5], v[6:7]
    dd 0xbf880f9f    ; 05124: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000002    ; 05128: global_store_b32 v[2:3], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 05134: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 05138: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7e000500    ; 0513c: v_readfirstlane_b32 s0, v0
    dd 0x300c3684    ; 05140: v_lshlrev_b32_e32 v6, 4, v27
    dd 0x85018600    ; 05144: s_lshr_b32 s1, s0, 6
    dd 0xd7600004, 0x02010166    ; 05148: v_readlane_b32 s4, v102, 0
    dd 0xd7600005, 0x02010366    ; 05150: v_readlane_b32 s5, v102, 1
    dd 0xd7600006, 0x02010566    ; 05158: v_readlane_b32 s6, v102, 2
    dd 0xd7600007, 0x02010766    ; 05160: v_readlane_b32 s7, v102, 3
    dd 0xd7600008, 0x02010966    ; 05168: v_readlane_b32 s8, v102, 4
    dd 0xd7600009, 0x02010b66    ; 05170: v_readlane_b32 s9, v102, 5
    dd 0xd760000a, 0x02010d66    ; 05178: v_readlane_b32 s10, v102, 6
    dd 0xd760000b, 0x02010f66    ; 05180: v_readlane_b32 s11, v102, 7
    dd 0xd760000c, 0x02011166    ; 05188: v_readlane_b32 s12, v102, 8
    dd 0xd760000d, 0x02011366    ; 05190: v_readlane_b32 s13, v102, 9
    dd 0xd760000e, 0x02011566    ; 05198: v_readlane_b32 s14, v102, 10
    dd 0xd760000f, 0x02011766    ; 051a0: v_readlane_b32 s15, v102, 11
    dd 0xd7600010, 0x02011966    ; 051a8: v_readlane_b32 s16, v102, 12
    dd 0xd7600011, 0x02011b66    ; 051b0: v_readlane_b32 s17, v102, 13
    dd 0xd7600012, 0x02011d66    ; 051b8: v_readlane_b32 s18, v102, 14
    dd 0xd7600013, 0x02011f66    ; 051c0: v_readlane_b32 s19, v102, 15
    dd 0xbf11800c    ; 051c8: s_cmp_lg_u64 s[12:13], 0
    dd 0x980a80c1    ; 051cc: s_cselect_b32 s10, -1, 0
    dd 0xbf068930    ; 051d0: s_cmp_eq_u32 s48, 9
    dd 0x980b80c1    ; 051d4: s_cselect_b32 s11, -1, 0
    dd 0xbf870009    ; 051d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b070a0b    ; 051dc: s_and_b32 s7, s11, s10
    dd 0xbf0c8500    ; 051e0: s_bitcmp0_b32 s0, 5
    dd 0x980880c1    ; 051e4: s_cselect_b32 s8, -1, 0
    dd 0x81022101    ; 051e8: s_add_co_i32 s2, s1, s33
    dd 0x8b010807    ; 051ec: s_and_b32 s1, s7, s8
    dd 0xbf045b02    ; 051f0: s_cmp_lt_i32 s2, s91
    dd 0x980980c1    ; 051f4: s_cselect_b32 s9, -1, 0
    dd 0x84008400    ; 051f8: s_lshl_b32 s0, s0, 4
    dd 0x8b030901    ; 051fc: s_and_b32 s3, s1, s9
    dd 0x8b06ff00, 0x00000c00    ; 05200: s_and_b32 s6, s0, 0xc00
    dd 0x8b007e03    ; 05208: s_and_b32 s0, s3, exec_lo
    dd 0xbfa10007    ; 0520c: s_cbranch_scc0 7
    dd 0xbf88ff83    ; 05210: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040c06    ; 05214: v_add_nc_u32_e32 v2, s6, v6
    dd 0xbf880f9f    ; 05218: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001202    ; 0521c: ds_store_b128 v2, v[18:21]
    dd 0xdb7c0200, 0x00001602    ; 05224: ds_store_b128 v2, v[22:25] offset:512
    dd 0xbfc90000    ; 0522c: s_wait_storecnt_dscnt 0x0
    dd 0xbf068080    ; 05230: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 05234: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 05238: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 0523c: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 05240: s_barrier_signal -3
    dd 0xbf94fffd    ; 05244: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 05248: global_inv scope:SCOPE_SE
    dd 0x7e000500    ; 05254: v_readfirstlane_b32 s0, v0
    dd 0x85008600    ; 05258: s_lshr_b32 s0, s0, 6
    dd 0xbf870499    ; 0525c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81002100    ; 05260: s_add_co_i32 s0, s0, s33
    dd 0xbf035b00    ; 05264: s_cmp_ge_i32 s0, s91
    dd 0xbfa200c7    ; 05268: s_cbranch_scc1 199
    dd 0xbe810080    ; 0526c: s_mov_b32 s1, 0
    dd 0x7e080500    ; 05270: v_readfirstlane_b32 s4, v0
    dd 0xaa80ff00, 0x00000410    ; 05274: s_mul_u64 s[0:1], s[0:1], 0x410
    dd 0x850c8604    ; 0527c: s_lshr_b32 s12, s4, 6
    dd 0xbf0c8504    ; 05280: s_bitcmp0_b32 s4, 5
    dd 0xa984004e    ; 05284: s_add_nc_u64 s[4:5], s[78:79], s[0:1]
    dd 0x980080c1    ; 05288: s_cselect_b32 s0, -1, 0
    dd 0x810c210c    ; 0528c: s_add_co_i32 s12, s12, s33
    dd 0x8b00000a    ; 05290: s_and_b32 s0, s10, s0
    dd 0xbf8704b9    ; 05294: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b00000b    ; 05298: s_and_b32 s0, s11, s0
    dd 0xbf0a5b0c    ; 0529c: s_cmp_lt_u32 s12, s91
    dd 0x980180c1    ; 052a0: s_cselect_b32 s1, -1, 0
    dd 0x8b000100    ; 052a4: s_and_b32 s0, s0, s1
    dd 0xbf870009    ; 052a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 052ac: s_and_b32 s0, s0, exec_lo
    dd 0xbfa100be    ; 052b0: s_cbranch_scc0 190
    dd 0xbf88ff83    ; 052b4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7010102, 0x0201211b    ; 052b8: v_sub_co_u32 v2, s1, v27, 16
    dd 0x4a063688    ; 052c0: v_add_nc_u32_e32 v3, 8, v27
    dd 0xd44c0000, 0x02023698    ; 052c4: v_cmp_gt_u32_e64 s0, 24, v27
    dd 0x7c98369a    ; 052cc: v_cmp_gt_u32_e32 vcc_lo, 26, v27
    dd 0xca100080, 0x08080080    ; 052d0: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xca100080, 0x0a0a0080    ; 052d8: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 052e0: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0e0e0080    ; 052e8: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10040080    ; 052f0: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v5, 0
    dd 0xcf209080, 0x0000011b, 0x02000211    ; 052f8: v_dual_mov_b32 v17, 0 :: v_dual_cndmask_b32 v2, v27, v2, s0
    dd 0xbf870001    ; 05304: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010002, 0x00060702    ; 05308: v_cndmask_b32_e64 v2, v2, v3, s1
    dd 0xbe81206a    ; 05310: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa50024    ; 05314: s_cbranch_execz 36
    dd 0x7e060280    ; 05318: v_mov_b32_e32 v3, 0
    dd 0xbf870001    ; 0531c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652001c, 0x00110502    ; 05320: v_lshl_add_u64 v[28:29], v[2:3], 2, s[4:5]
    dd 0xbf880f9f    ; 05328: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 0532c: s_clause 0x9
    dd 0xee05007c, 0x00080008, 0x0000001c    ; 05330: global_load_b32 v8, v[28:29], off scope:SCOPE_DEV
    dd 0xee05007c, 0x00080009, 0x0000681c    ; 0533c: global_load_b32 v9, v[28:29], off offset:104 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000a, 0x0000d01c    ; 05348: global_load_b32 v10, v[28:29], off offset:208 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000b, 0x0001381c    ; 05354: global_load_b32 v11, v[28:29], off offset:312 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000c, 0x0001a01c    ; 05360: global_load_b32 v12, v[28:29], off offset:416 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000d, 0x0002081c    ; 0536c: global_load_b32 v13, v[28:29], off offset:520 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000e, 0x0002701c    ; 05378: global_load_b32 v14, v[28:29], off offset:624 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000f, 0x0002d81c    ; 05384: global_load_b32 v15, v[28:29], off offset:728 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080010, 0x0003401c    ; 05390: global_load_b32 v16, v[28:29], off offset:832 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080011, 0x0003a81c    ; 0539c: global_load_b32 v17, v[28:29], off offset:936 scope:SCOPE_DEV
    dd 0xbfc50000    ; 053a8: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 053ac: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe812000    ; 053b0: s_and_saveexec_b32 s1, s0
    dd 0xbfa50027    ; 053b4: s_cbranch_execz 39
    dd 0x7e060280    ; 053b8: v_mov_b32_e32 v3, 0
    dd 0xd760000c, 0x02010166    ; 053bc: v_readlane_b32 s12, v102, 0
    dd 0xd760000d, 0x02010366    ; 053c4: v_readlane_b32 s13, v102, 1
    dd 0xd760000e, 0x02010566    ; 053cc: v_readlane_b32 s14, v102, 2
    dd 0xd760000f, 0x02010766    ; 053d4: v_readlane_b32 s15, v102, 3
    dd 0xd7600010, 0x02010966    ; 053dc: v_readlane_b32 s16, v102, 4
    dd 0xd7600011, 0x02010b66    ; 053e4: v_readlane_b32 s17, v102, 5
    dd 0xd7600012, 0x02010d66    ; 053ec: v_readlane_b32 s18, v102, 6
    dd 0xd7600013, 0x02010f66    ; 053f4: v_readlane_b32 s19, v102, 7
    dd 0xd7600014, 0x02011166    ; 053fc: v_readlane_b32 s20, v102, 8
    dd 0xd7600015, 0x02011366    ; 05404: v_readlane_b32 s21, v102, 9
    dd 0xd7600016, 0x02011566    ; 0540c: v_readlane_b32 s22, v102, 10
    dd 0xd7600017, 0x02011766    ; 05414: v_readlane_b32 s23, v102, 11
    dd 0xd7600018, 0x02011966    ; 0541c: v_readlane_b32 s24, v102, 12
    dd 0xd7600019, 0x02011b66    ; 05424: v_readlane_b32 s25, v102, 13
    dd 0xd760001a, 0x02011d66    ; 0542c: v_readlane_b32 s26, v102, 14
    dd 0xd760001b, 0x02011f66    ; 05434: v_readlane_b32 s27, v102, 15
    dd 0xd6520002, 0x00590502    ; 0543c: v_lshl_add_u64 v[2:3], v[2:3], 2, s[22:23]
    dd 0xbf880f9f    ; 05444: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000005, 0x00000002    ; 05448: global_load_b32 v5, v[2:3], off
    dd 0xbfc50000    ; 05454: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 05458: s_or_b32 exec_lo, exec_lo, s1
    dd 0x7e0e0280    ; 0545c: v_mov_b32_e32 v7, 0
    dd 0xd760000c, 0x02010166    ; 05460: v_readlane_b32 s12, v102, 0
    dd 0xd760000d, 0x02010366    ; 05468: v_readlane_b32 s13, v102, 1
    dd 0xd760000e, 0x02010566    ; 05470: v_readlane_b32 s14, v102, 2
    dd 0xd760000f, 0x02010766    ; 05478: v_readlane_b32 s15, v102, 3
    dd 0xd7600010, 0x02010966    ; 05480: v_readlane_b32 s16, v102, 4
    dd 0xd7600011, 0x02010b66    ; 05488: v_readlane_b32 s17, v102, 5
    dd 0xd7600012, 0x02010d66    ; 05490: v_readlane_b32 s18, v102, 6
    dd 0xd7600013, 0x02010f66    ; 05498: v_readlane_b32 s19, v102, 7
    dd 0xd7600014, 0x02011166    ; 054a0: v_readlane_b32 s20, v102, 8
    dd 0xd7600015, 0x02011366    ; 054a8: v_readlane_b32 s21, v102, 9
    dd 0xd7600016, 0x02011566    ; 054b0: v_readlane_b32 s22, v102, 10
    dd 0xd7600017, 0x02011766    ; 054b8: v_readlane_b32 s23, v102, 11
    dd 0xd7600018, 0x02011966    ; 054c0: v_readlane_b32 s24, v102, 12
    dd 0xd7600019, 0x02011b66    ; 054c8: v_readlane_b32 s25, v102, 13
    dd 0xd760001a, 0x02011d66    ; 054d0: v_readlane_b32 s26, v102, 14
    dd 0xd760001b, 0x02011f66    ; 054d8: v_readlane_b32 s27, v102, 15
    dd 0xbf88ef83    ; 054e0: s_wait_alu depctr_va_vdst(14) depctr_vm_vsrc(0)
    dd 0xee058018, 0x00000002, 0x00000007    ; 054e4: global_load_b96 v[2:4], v7, s[24:25]
    dd 0xbfc50000    ; 054f0: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 054f4: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5001a    ; 054f8: s_cbranch_execz 26
    dd 0xbfc0000a    ; 054fc: s_wait_loadcnt 0xa
    dd 0xbf88ff83    ; 05500: s_wait_alu depctr_vm_vsrc(0)
    dd 0x060e1080    ; 05504: v_add_f32_e32 v7, 0, v8
    dd 0xbfc00009    ; 05508: s_wait_loadcnt 0x9
    dd 0xbf8700a1    ; 0550c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f09    ; 05510: v_add_f32_e32 v7, v9, v7
    dd 0xbfc00008    ; 05514: s_wait_loadcnt 0x8
    dd 0x060e0f0a    ; 05518: v_add_f32_e32 v7, v10, v7
    dd 0xbfc00007    ; 0551c: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 05520: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f0b    ; 05524: v_add_f32_e32 v7, v11, v7
    dd 0xbfc00006    ; 05528: s_wait_loadcnt 0x6
    dd 0x060e0f0c    ; 0552c: v_add_f32_e32 v7, v12, v7
    dd 0xbfc00005    ; 05530: s_wait_loadcnt 0x5
    dd 0xbf8700a1    ; 05534: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f0d    ; 05538: v_add_f32_e32 v7, v13, v7
    dd 0xbfc00004    ; 0553c: s_wait_loadcnt 0x4
    dd 0x060e0f0e    ; 05540: v_add_f32_e32 v7, v14, v7
    dd 0xbfc00003    ; 05544: s_wait_loadcnt 0x3
    dd 0xbf8700a1    ; 05548: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f0f    ; 0554c: v_add_f32_e32 v7, v15, v7
    dd 0xbfc00002    ; 05550: s_wait_loadcnt 0x2
    dd 0x060e0f10    ; 05554: v_add_f32_e32 v7, v16, v7
    dd 0xbfc00001    ; 05558: s_wait_loadcnt 0x1
    dd 0xbf870001    ; 0555c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e0f11    ; 05560: v_add_f32_e32 v7, v17, v7
    dd 0x8c7e007e    ; 05564: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870001    ; 05568: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600000, 0x02013107    ; 0556c: v_readlane_b32 s0, v7, 24
    dd 0xd7600001, 0x02013307    ; 05574: v_readlane_b32 s1, v7, 25
    dd 0xa200ff00, 0x384ccccd    ; 0557c: s_mul_f32 s0, s0, 0x384ccccd
    dd 0xbfa0003f    ; 05584: s_branch 63
    dd 0xbf88ff83    ; 05588: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02020080    ; 0558c: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xca100080, 0x04060080    ; 05594: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v7, 0
    dd 0xbe800080    ; 0559c: s_mov_b32 s0, 0
    dd 0x7e0a0280    ; 055a0: v_mov_b32_e32 v5, 0
    dd 0xbe810080    ; 055a4: s_mov_b32 s1, 0
    dd 0xbfa00036    ; 055a8: s_branch 54
    dd 0xbf88ff83    ; 055ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x07020080    ; 055b0: v_dual_mov_b32 v7, 0 :: v_dual_mov_b32 v2, 0
    dd 0xbe80007e    ; 055b8: s_mov_b32 s0, exec_lo
    dd 0x7d98368a    ; 055bc: v_cmpx_gt_u32_e32 10, v27
    dd 0xbfa50005    ; 055c0: s_cbranch_execz 5
    dd 0x1604369a    ; 055c4: v_mul_u32_u24_e32 v2, 26, v27
    dd 0xbf880f9f    ; 055c8: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x00090002, 0x00006402    ; 055cc: global_load_b32 v2, v2, s[4:5] offset:100 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 055d8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 055dc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 055e0: s_wait_loadcnt 0x0
    dd 0xd7600001, 0x02010102    ; 055e4: v_readlane_b32 s1, v2, 0
    dd 0xd7600004, 0x02010302    ; 055ec: v_readlane_b32 s4, v2, 1
    dd 0xd7600005, 0x02010502    ; 055f4: v_readlane_b32 s5, v2, 2
    dd 0xd760000a, 0x02010702    ; 055fc: v_readlane_b32 s10, v2, 3
    dd 0xbe800080    ; 05604: s_mov_b32 s0, 0
    dd 0xd760000b, 0x02010902    ; 05608: v_readlane_b32 s11, v2, 4
    dd 0xa0018001    ; 05610: s_add_f32 s1, s1, 0
    dd 0xd760000c, 0x02010b02    ; 05614: v_readlane_b32 s12, v2, 5
    dd 0xd760000d, 0x02010d02    ; 0561c: v_readlane_b32 s13, v2, 6
    dd 0xd760000e, 0x02010f02    ; 05624: v_readlane_b32 s14, v2, 7
    dd 0xa0010401    ; 0562c: s_add_f32 s1, s1, s4
    dd 0xd7600004, 0x02011102    ; 05630: v_readlane_b32 s4, v2, 8
    dd 0xd760000f, 0x02011302    ; 05638: v_readlane_b32 s15, v2, 9
    dd 0x7e0a0280    ; 05640: v_mov_b32_e32 v5, 0
    dd 0xa0010501    ; 05644: s_add_f32 s1, s1, s5
    dd 0xbf88ff83    ; 05648: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208080, 0x00000080, 0x02000004    ; 0564c: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v2, 0
    dd 0x7e060280    ; 05658: v_mov_b32_e32 v3, 0
    dd 0xa0010a01    ; 0565c: s_add_f32 s1, s1, s10
    dd 0xbf87059b    ; 05660: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0010b01    ; 05664: s_add_f32 s1, s1, s11
    dd 0xa0010c01    ; 05668: s_add_f32 s1, s1, s12
    dd 0xbf87059b    ; 0566c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0010d01    ; 05670: s_add_f32 s1, s1, s13
    dd 0xa0010e01    ; 05674: s_add_f32 s1, s1, s14
    dd 0xbf87059b    ; 05678: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0010401    ; 0567c: s_add_f32 s1, s1, s4
    dd 0xa0010f01    ; 05680: s_add_f32 s1, s1, s15
    dd 0xbf068080    ; 05684: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 05688: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0568c: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 05690: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 05694: s_barrier_signal -3
    dd 0x8b037e03    ; 05698: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10166    ; 0569c: s_cbranch_scc0 358
    dd 0xa0010040    ; 056a0: s_add_f32 s1, s64, s0
    dd 0xbe830080    ; 056a4: s_mov_b32 s3, 0
    dd 0x360c0098    ; 056a8: v_and_b32_e32 v6, 24, v0
    dd 0xaa82ff02, 0x00000060    ; 056ac: s_mul_u64 s[2:3], s[2:3], 0x60
    dd 0xa204ff01, 0x4f800000    ; 056b4: s_mul_f32 s4, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 056bc: s_cmp_lt_f32 s1, 0xf800000
    dd 0xbf870001    ; 056c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd44a0000, 0x02020c90    ; 056c8: v_cmp_eq_u32_e64 s0, 16, v6
    dd 0xd7600008, 0x02010166    ; 056d0: v_readlane_b32 s8, v102, 0
    dd 0xd7600009, 0x02010366    ; 056d8: v_readlane_b32 s9, v102, 1
    dd 0xd760000a, 0x02010566    ; 056e0: v_readlane_b32 s10, v102, 2
    dd 0xd760000b, 0x02010766    ; 056e8: v_readlane_b32 s11, v102, 3
    dd 0xd760000c, 0x02010966    ; 056f0: v_readlane_b32 s12, v102, 4
    dd 0xd760000d, 0x02010b66    ; 056f8: v_readlane_b32 s13, v102, 5
    dd 0xd760000e, 0x02010d66    ; 05700: v_readlane_b32 s14, v102, 6
    dd 0xd760000f, 0x02010f66    ; 05708: v_readlane_b32 s15, v102, 7
    dd 0xd7600010, 0x02011166    ; 05710: v_readlane_b32 s16, v102, 8
    dd 0xd7600011, 0x02011366    ; 05718: v_readlane_b32 s17, v102, 9
    dd 0xd7600012, 0x02011566    ; 05720: v_readlane_b32 s18, v102, 10
    dd 0xd7600013, 0x02011766    ; 05728: v_readlane_b32 s19, v102, 11
    dd 0xd7600014, 0x02011966    ; 05730: v_readlane_b32 s20, v102, 12
    dd 0xd7600015, 0x02011b66    ; 05738: v_readlane_b32 s21, v102, 13
    dd 0xd7600016, 0x02011d66    ; 05740: v_readlane_b32 s22, v102, 14
    dd 0xd7600017, 0x02011f66    ; 05748: v_readlane_b32 s23, v102, 15
    dd 0xa982020e    ; 05750: s_add_nc_u64 s[2:3], s[14:15], s[2:3]
    dd 0x98040104    ; 05754: s_cselect_b32 s4, s4, s1
    dd 0xbf8702c9    ; 05758: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0xd6880005, 0x02010004    ; 0575c: v_s_sqrt_f32 s5, s4
    dd 0xd47e0006, 0x0201fe04, 0x00000260    ; 05764: v_cmp_class_f32_e64 s6, s4, 0x260
    dd 0xbe870004    ; 05770: s_mov_b32 s7, s4
    dd 0xbe880004    ; 05774: s_mov_b32 s8, s4
    dd 0x8109c105    ; 05778: s_add_co_i32 s9, s5, -1
    dd 0xbf870499    ; 0577c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d0aff09, 0x80000000    ; 05780: s_xor_b32 s10, s9, 0x80000000
    dd 0xa387050a    ; 05788: s_fmac_f32 s7, s10, s5
    dd 0xbf8704bb    ; 0578c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbf438007    ; 05790: s_cmp_le_f32 s7, 0
    dd 0x98070509    ; 05794: s_cselect_b32 s7, s9, s5
    dd 0x81098105    ; 05798: s_add_co_i32 s9, s5, 1
    dd 0x8d0aff09, 0x80000000    ; 0579c: s_xor_b32 s10, s9, 0x80000000
    dd 0xbf870599    ; 057a4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa388050a    ; 057a8: s_fmac_f32 s8, s10, s5
    dd 0xbf448008    ; 057ac: s_cmp_gt_f32 s8, 0
    dd 0x98050709    ; 057b0: s_cselect_b32 s5, s9, s7
    dd 0xbf41ff01, 0x0f800000    ; 057b4: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff05, 0x37800000    ; 057bc: s_mul_f32 s1, s5, 0x37800000
    dd 0xbf8704bb    ; 057c4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x98010501    ; 057c8: s_cselect_b32 s1, s1, s5
    dd 0xbf078006    ; 057cc: s_cmp_lg_u32 s6, 0
    dd 0x98010104    ; 057d0: s_cselect_b32 s1, s4, s1
    dd 0xd6fc7c06, 0x03c80201    ; 057d4: v_div_scale_f32 v6, null, s1, s1, 1.0
    dd 0xbfc0000a    ; 057dc: s_wait_loadcnt 0xa
    dd 0xd6fc6a08, 0x03c802f2    ; 057e0: v_div_scale_f32 v8, vcc_lo, 1.0, s1, 1.0
    dd 0xbfc00009    ; 057e8: s_wait_loadcnt 0x9
    dd 0xbf870002    ; 057ec: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7e125506    ; 057f0: v_rcp_f32_e32 v9, v6
    dd 0x7e000000    ; 057f4: v_nop
    dd 0x3a0c0cff, 0x80000000    ; 057f8: v_xor_b32_e32 v6, 0x80000000, v6
    dd 0xbfc00008    ; 05800: s_wait_loadcnt 0x8
    dd 0xbf870085    ; 05804: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x03ca1306    ; 05808: v_fma_f32 v10, v6, v9, 1.0
    dd 0xbf870091    ; 05810: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 05814: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 05818: v_mul_f32_e32 v10, v8, v9
    dd 0xbfc00007    ; 0581c: s_wait_loadcnt 0x7
    dd 0xbf870091    ; 05820: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x04221506    ; 05824: v_fma_f32 v11, v6, v10, v8
    dd 0x5614130b    ; 0582c: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 05830: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101506    ; 05834: v_fmac_f32_e32 v8, v6, v10
    dd 0xd6370006, 0x042a1308    ; 05838: v_div_fmas_f32 v6, v8, v9, v10
    dd 0xbf870091    ; 05840: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x03c80306    ; 05844: v_div_fixup_f32 v6, v6, s1, 1.0
    dd 0x100c0d07    ; 0584c: v_mul_f32_e32 v6, v7, v6
    dd 0xbe812000    ; 05850: s_and_saveexec_b32 s1, s0
    dd 0xbfa50058    ; 05854: s_cbranch_execz 88
    dd 0xbe80007e    ; 05858: s_mov_b32 s0, exec_lo
    dd 0x7d923693    ; 0585c: v_cmpx_lt_u32_e32 19, v27
    dd 0x8d04007e    ; 05860: s_xor_b32 s4, exec_lo, s0
    dd 0xbfa50027    ; 05864: s_cbranch_execz 39
    dd 0xbfc00000    ; 05868: s_wait_loadcnt 0x0
    dd 0x10060706    ; 0586c: v_mul_f32_e32 v3, v6, v3
    dd 0xbf8700a1    ; 05870: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06060705    ; 05874: v_add_f32_e32 v3, v5, v3
    dd 0xbf88ff83    ; 05878: s_wait_alu depctr_vm_vsrc(0)
    dd 0x100e06ff, 0xbfb8aa3b    ; 0587c: v_mul_f32_e32 v7, 0xbfb8aa3b, v3
    dd 0x7c3c06ff, 0x42ce8ed0    ; 05884: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0xd41b0000, 0x020206ff, 0xc2b17218    ; 0588c: v_cmp_ngt_f32_e64 s0, 0xc2b17218, v3
    dd 0xbf870123    ; 05898: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130008, 0x841dff03, 0xbfb8aa3b    ; 0589c: v_fma_f32 v8, v3, 0xbfb8aa3b, -v7
    dd 0x7e124707    ; 058a8: v_rndne_f32_e32 v9, v7
    dd 0x58061103, 0xb2a5705f    ; 058ac: v_fmamk_f32 v3, v3, 0xb2a5705f, v8
    dd 0xbf870122    ; 058b4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x080e1307    ; 058b8: v_sub_f32_e32 v7, v7, v9
    dd 0x7e101109    ; 058bc: v_cvt_i32_f32_e32 v8, v9
    dd 0x06060707    ; 058c0: v_add_f32_e32 v3, v7, v3
    dd 0xbf8702a1    ; 058c4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 058c8: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 058cc: v_nop
    dd 0xd71c0003, 0x02021103    ; 058d0: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 058d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 058dc: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 058e0: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbf870091    ; 058ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060606f2    ; 058f0: v_add_f32_e32 v3, 1.0, v3
    dd 0x7e065503    ; 058f4: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 058f8: v_nop
    dd 0xbf870005    ; 058fc: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x060e0703    ; 05900: v_add_f32_e32 v7, v3, v3
    dd 0xbe843004    ; 05904: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50026    ; 05908: s_cbranch_execz 38
    dd 0xbfc00000    ; 0590c: s_wait_loadcnt 0x0
    dd 0x10040d02    ; 05910: v_mul_f32_e32 v2, v2, v6
    dd 0xbf870091    ; 05914: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040505    ; 05918: v_add_f32_e32 v2, v5, v2
    dd 0x100604ff, 0xbfb8aa3b    ; 0591c: v_mul_f32_e32 v3, 0xbfb8aa3b, v2
    dd 0x7c3c04ff, 0x42ce8ed0    ; 05924: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v2
    dd 0xd41b0000, 0x020204ff, 0xc2b17218    ; 0592c: v_cmp_ngt_f32_e64 s0, 0xc2b17218, v2
    dd 0xbf88ff83    ; 05938: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a3    ; 0593c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x840dff02, 0xbfb8aa3b    ; 05940: v_fma_f32 v7, v2, 0xbfb8aa3b, -v3
    dd 0x7e104703    ; 0594c: v_rndne_f32_e32 v8, v3
    dd 0xc88a0f02, 0x02021103, 0xb2a5705f    ; 05950: v_dual_fmamk_f32 v2, v2, 0xb2a5705f, v7 :: v_dual_sub_f32 v3, v3, v8
    dd 0x7e0e1108    ; 0595c: v_cvt_i32_f32_e32 v7, v8
    dd 0xbf870092    ; 05960: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040503    ; 05964: v_add_f32_e32 v2, v3, v2
    dd 0x7e044b02    ; 05968: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 0596c: v_nop
    dd 0xbf870095    ; 05970: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0002, 0x02020f02    ; 05974: v_ldexp_f32 v2, v2, v7
    dd 0x02040480    ; 0597c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0xbf870091    ; 05980: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 05984: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0x060404f2    ; 05990: v_add_f32_e32 v2, 1.0, v2
    dd 0xbf8702a1    ; 05994: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e045502    ; 05998: v_rcp_f32_e32 v2, v2
    dd 0x7e000000    ; 0599c: v_nop
    dd 0x060e0441    ; 059a0: v_add_f32_e32 v7, s65, v2
    dd 0x8c7e047e    ; 059a4: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf880f9f    ; 059a8: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x03810000, 0xffffc01b    ; 059ac: global_store_b32 v27, v7, s[2:3] offset:-64 scale_offset
    dd 0xbfc50000    ; 059b8: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 059bc: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 059c0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 059c4: s_mov_b32 s1, exec_lo
    dd 0x7d983690    ; 059c8: v_cmpx_gt_u32_e32 16, v27
    dd 0xbfa50097    ; 059cc: s_cbranch_execz 151
    dd 0xbfc00000    ; 059d0: s_wait_loadcnt 0x0
    dd 0x10040906    ; 059d4: v_mul_f32_e32 v2, v6, v4
    dd 0xbf048142    ; 059d8: s_cmp_lt_i32 s66, 1
    dd 0xbf870091    ; 059dc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040505    ; 059e0: v_add_f32_e32 v2, v5, v2
    dd 0x7e0602fa, 0xff000002    ; 059e4: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 059ec: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 059f4: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 059fc: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 05a04: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0003, 0x04160903    ; 05a08: v_max3_num_f32 v3, v3, v4, v5
    dd 0x2c060d03    ; 05a10: v_max_num_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 05a14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08040702    ; 05a18: v_sub_f32_e32 v2, v2, v3
    dd 0x100604ff, 0x3fb8aa3b    ; 05a1c: v_mul_f32_e32 v3, 0x3fb8aa3b, v2
    dd 0x7c3604ff, 0xc2ce8ed0    ; 05a24: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0xd41e0000, 0x020204ff, 0x42b17218    ; 05a2c: v_cmp_nlt_f32_e64 s0, 0x42b17218, v2
    dd 0xbf8700a3    ; 05a38: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x840dff02, 0x3fb8aa3b    ; 05a3c: v_fma_f32 v4, v2, 0x3fb8aa3b, -v3
    dd 0x7e0a4703    ; 05a48: v_rndne_f32_e32 v5, v3
    dd 0xc88a0902, 0x02020b03, 0x32a5705f    ; 05a4c: v_dual_fmamk_f32 v2, v2, 0x32a5705f, v4 :: v_dual_sub_f32 v3, v3, v5
    dd 0x7e081105    ; 05a58: v_cvt_i32_f32_e32 v4, v5
    dd 0xbf870092    ; 05a5c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040503    ; 05a60: v_add_f32_e32 v2, v3, v2
    dd 0x7e044b02    ; 05a64: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 05a68: v_nop
    dd 0xbf870095    ; 05a6c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0002, 0x02020902    ; 05a70: v_ldexp_f32 v2, v2, v4
    dd 0x02040480    ; 05a78: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0xbf870091    ; 05a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 05a80: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0x7e0602fa, 0xff000002    ; 05a8c: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 05a94: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 05a9c: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 05aa4: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 05aac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060903    ; 05ab0: v_add_f32_e32 v3, v3, v4
    dd 0x06060b03    ; 05ab4: v_add_f32_e32 v3, v3, v5
    dd 0xbf870091    ; 05ab8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060d03    ; 05abc: v_add_f32_e32 v3, v3, v6
    dd 0x7e065503    ; 05ac0: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 05ac4: v_nop
    dd 0xbf870095    ; 05ac8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040702    ; 05acc: v_mul_f32_e32 v2, v2, v3
    dd 0x06040441    ; 05ad0: v_add_f32_e32 v2, s65, v2
    dd 0xbfa20051    ; 05ad4: s_cbranch_scc1 81
    dd 0xbf8701c1    ; 05ad8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xca100102, 0x03040102    ; 05adc: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 05ae4: v_mov_b32_e32 v5, v2
    dd 0xbf068142    ; 05ae8: s_cmp_eq_u32 s66, 1
    dd 0x7e0c0302    ; 05aec: v_mov_b32_e32 v6, v2
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 05af0: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 05afc: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 05b08: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xbf870194    ; 05b14: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 05b18: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0x06060903    ; 05b24: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 05b28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 05b2c: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 05b30: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 05b34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060641    ; 05b38: v_add_f32_e32 v3, s65, v3
    dd 0x7e065503    ; 05b3c: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 05b40: v_nop
    dd 0xbf870005    ; 05b44: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 05b48: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa20033    ; 05b4c: s_cbranch_scc1 51
    dd 0x8100c142    ; 05b50: s_add_co_i32 s0, s66, -1
    dd 0xbf8701d1    ; 05b54: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 05b58: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 05b60: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 05b68: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 05b70: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x8100c100    ; 05b78: s_add_co_i32 s0, s0, -1
    dd 0x06060903    ; 05b7c: v_add_f32_e32 v3, v3, v4
    dd 0xbf068000    ; 05b80: s_cmp_eq_u32 s0, 0
    dd 0xbf870091    ; 05b84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 05b88: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 05b8c: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 05b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060641    ; 05b94: v_add_f32_e32 v3, s65, v3
    dd 0x7e065503    ; 05b98: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 05b9c: v_nop
    dd 0xbf870095    ; 05ba0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040702    ; 05ba4: v_mul_f32_e32 v2, v2, v3
    dd 0xca100102, 0x03040102    ; 05ba8: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0xca100102, 0x05060102    ; 05bb0: v_dual_mov_b32 v5, v2 :: v_dual_mov_b32 v6, v2
    dd 0xbf870192    ; 05bb8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 05bbc: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 05bc8: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0xbf870213    ; 05bd4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 05bd8: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 05be4: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870093    ; 05bf0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060903    ; 05bf4: v_add_f32_e32 v3, v3, v4
    dd 0x06060b03    ; 05bf8: v_add_f32_e32 v3, v3, v5
    dd 0xbf870091    ; 05bfc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060d03    ; 05c00: v_add_f32_e32 v3, v3, v6
    dd 0x06060641    ; 05c04: v_add_f32_e32 v3, s65, v3
    dd 0xbf8702a1    ; 05c08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 05c0c: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 05c10: v_nop
    dd 0x10040702    ; 05c14: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa1ffce    ; 05c18: s_cbranch_scc0 65486
    dd 0xbf880f9f    ; 05c1c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01010000, 0x0000201b    ; 05c20: global_store_b32 v27, v2, s[2:3] offset:32 scale_offset
    dd 0xbfc50000    ; 05c2c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 05c30: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa0030b    ; 05c34: s_branch 779
    dd 0x7e000500    ; 05c38: v_readfirstlane_b32 s0, v0
    dd 0x85028600    ; 05c3c: s_lshr_b32 s2, s0, 6
    dd 0xbf870009    ; 05c40: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81022102    ; 05c44: s_add_co_i32 s2, s2, s33
    dd 0xd760000c, 0x02010166    ; 05c48: v_readlane_b32 s12, v102, 0
    dd 0xd760000d, 0x02010366    ; 05c50: v_readlane_b32 s13, v102, 1
    dd 0xd760000e, 0x02010566    ; 05c58: v_readlane_b32 s14, v102, 2
    dd 0xd760000f, 0x02010766    ; 05c60: v_readlane_b32 s15, v102, 3
    dd 0xd7600010, 0x02010966    ; 05c68: v_readlane_b32 s16, v102, 4
    dd 0xd7600011, 0x02010b66    ; 05c70: v_readlane_b32 s17, v102, 5
    dd 0xd7600012, 0x02010d66    ; 05c78: v_readlane_b32 s18, v102, 6
    dd 0xd7600013, 0x02010f66    ; 05c80: v_readlane_b32 s19, v102, 7
    dd 0xd7600014, 0x02011166    ; 05c88: v_readlane_b32 s20, v102, 8
    dd 0xd7600015, 0x02011366    ; 05c90: v_readlane_b32 s21, v102, 9
    dd 0xd7600016, 0x02011566    ; 05c98: v_readlane_b32 s22, v102, 10
    dd 0xd7600017, 0x02011766    ; 05ca0: v_readlane_b32 s23, v102, 11
    dd 0xd7600018, 0x02011966    ; 05ca8: v_readlane_b32 s24, v102, 12
    dd 0xd7600019, 0x02011b66    ; 05cb0: v_readlane_b32 s25, v102, 13
    dd 0xd760001a, 0x02011d66    ; 05cb8: v_readlane_b32 s26, v102, 14
    dd 0xd760001b, 0x02011f66    ; 05cc0: v_readlane_b32 s27, v102, 15
    dd 0xbf11801a    ; 05cc8: s_cmp_lg_u64 s[26:27], 0
    dd 0x980a80c1    ; 05ccc: s_cselect_b32 s10, -1, 0
    dd 0xbf045b02    ; 05cd0: s_cmp_lt_i32 s2, s91
    dd 0x980380c1    ; 05cd4: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 05cd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03030a    ; 05cdc: s_and_b32 s3, s10, s3
    dd 0x8b037e03    ; 05ce0: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10162    ; 05ce4: s_cbranch_scc0 354
    dd 0xbfc00000    ; 05ce8: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00170090, 0x02001603    ; 05cec: v_dual_lshlrev_b32 v3, 16, v23 :: v_dual_lshlrev_b32 v2, 16, v22
    dd 0xcf451090, 0x00130090, 0x04001205    ; 05cf8: v_dual_lshlrev_b32 v5, 16, v19 :: v_dual_lshlrev_b32 v4, 16, v18
    dd 0x36122eff, 0xffff0000    ; 05d04: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x36102cff, 0xffff0000    ; 05d0c: v_and_b32_e32 v8, 0xffff0000, v22
    dd 0x361626ff, 0xffff0000    ; 05d14: v_and_b32_e32 v11, 0xffff0000, v19
    dd 0xbe8300ff, 0xffff0000    ; 05d1c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 05d24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00190003, 0x0a40120d    ; 05d28: v_dual_lshlrev_b32 v13, 16, v25 :: v_dual_bitop2_b32 v10, s3, v18 bitop3:0x40
    dd 0xcf451090, 0x00180090, 0x0f00150c    ; 05d34: v_dual_lshlrev_b32 v12, 16, v24 :: v_dual_lshlrev_b32 v15, 16, v21
    dd 0xbe8300ff, 0xffff0000    ; 05d40: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00140003, 0x1140190e    ; 05d48: v_dual_lshlrev_b32 v14, 16, v20 :: v_dual_bitop2_b32 v17, s3, v25 bitop3:0x40
    dd 0x362030ff, 0xffff0000    ; 05d54: v_and_b32_e32 v16, 0xffff0000, v24
    dd 0x36262aff, 0xffff0000    ; 05d5c: v_and_b32_e32 v19, 0xffff0000, v21
    dd 0x362428ff, 0xffff0000    ; 05d64: v_and_b32_e32 v18, 0xffff0000, v20
    dd 0xa204ff01, 0x394ccccd    ; 05d6c: s_mul_f32 s4, s1, 0x394ccccd
    dd 0xbe830080    ; 05d74: s_mov_b32 s3, 0
    dd 0xbf87059a    ; 05d78: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0040440    ; 05d7c: s_add_f32 s4, s64, s4
    dd 0xa205ff04, 0x4f800000    ; 05d80: s_mul_f32 s5, s4, 0x4f800000
    dd 0xbf41ff04, 0x0f800000    ; 05d88: s_cmp_lt_f32 s4, 0xf800000
    dd 0xbf87049a    ; 05d90: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98050405    ; 05d94: s_cselect_b32 s5, s5, s4
    dd 0xd688000b, 0x02010005    ; 05d98: v_s_sqrt_f32 s11, s5
    dd 0xd47e000c, 0x0201fe05, 0x00000260    ; 05da0: v_cmp_class_f32_e64 s12, s5, 0x260
    dd 0xbe8d0005    ; 05dac: s_mov_b32 s13, s5
    dd 0xbe8e0005    ; 05db0: s_mov_b32 s14, s5
    dd 0xbf870495    ; 05db4: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x810fc10b    ; 05db8: s_add_co_i32 s15, s11, -1
    dd 0x8d10ff0f, 0x80000000    ; 05dbc: s_xor_b32 s16, s15, 0x80000000
    dd 0xbf870599    ; 05dc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa38d0b10    ; 05dc8: s_fmac_f32 s13, s16, s11
    dd 0xbf43800d    ; 05dcc: s_cmp_le_f32 s13, 0
    dd 0x980d0b0f    ; 05dd0: s_cselect_b32 s13, s15, s11
    dd 0x810f810b    ; 05dd4: s_add_co_i32 s15, s11, 1
    dd 0xbf870499    ; 05dd8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d10ff0f, 0x80000000    ; 05ddc: s_xor_b32 s16, s15, 0x80000000
    dd 0xa38e0b10    ; 05de4: s_fmac_f32 s14, s16, s11
    dd 0xbf8705cb    ; 05de8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf44800e    ; 05dec: s_cmp_gt_f32 s14, 0
    dd 0x980b0d0f    ; 05df0: s_cselect_b32 s11, s15, s13
    dd 0xbf41ff04, 0x0f800000    ; 05df4: s_cmp_lt_f32 s4, 0xf800000
    dd 0xa204ff0b, 0x37800000    ; 05dfc: s_mul_f32 s4, s11, 0x37800000
    dd 0x98040b04    ; 05e04: s_cselect_b32 s4, s4, s11
    dd 0x84008300    ; 05e08: s_lshl_b32 s0, s0, 3
    dd 0xbf870009    ; 05e0c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b00ff00, 0x00000100    ; 05e10: s_and_b32 s0, s0, 0x100
    dd 0xbf07800c    ; 05e18: s_cmp_lg_u32 s12, 0
    dd 0x98050405    ; 05e1c: s_cselect_b32 s5, s5, s4
    dd 0x8c042800    ; 05e20: s_or_b32 s4, s0, s40
    dd 0xbf88ff83    ; 05e24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fc7c07, 0x03c80a05    ; 05e28: v_div_scale_f32 v7, null, s5, s5, 1.0
    dd 0xd6fc6a14, 0x03c80af2    ; 05e30: v_div_scale_f32 v20, vcc_lo, 1.0, s5, 1.0
    dd 0xbf118056    ; 05e38: s_cmp_lg_u64 s[86:87], 0
    dd 0x7e2a5507    ; 05e3c: v_rcp_f32_e32 v21, v7
    dd 0x7e000000    ; 05e40: v_nop
    dd 0x3a0e0eff, 0x80000000    ; 05e44: v_xor_b32_e32 v7, 0x80000000, v7
    dd 0xbf870085    ; 05e4c: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd6130016, 0x03ca2b07    ; 05e50: v_fma_f32 v22, v7, v21, 1.0
    dd 0xbf870091    ; 05e58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 05e5c: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 05e60: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 05e64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x04522d07    ; 05e68: v_fma_f32 v23, v7, v22, v20
    dd 0x562c2b17    ; 05e70: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 05e74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282d07    ; 05e78: v_fmac_f32_e32 v20, v7, v22
    dd 0xd6370007, 0x045a2b14    ; 05e7c: v_div_fmas_f32 v7, v20, v21, v22
    dd 0xbf870091    ; 05e84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270014, 0x03c80b07    ; 05e88: v_div_fixup_f32 v20, v7, s5, 1.0
    dd 0xcc284002, 0x12020514    ; 05e90: v_pk_mul_f32 v[2:3], v[20:21], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284008, 0x12021114    ; 05e98: v_pk_mul_f32 v[8:9], v[20:21], v[8:9] op_sel_hi:[0,1]
    dd 0xcc28400c, 0x12021914    ; 05ea0: v_pk_mul_f32 v[12:13], v[20:21], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284010, 0x12022114    ; 05ea8: v_pk_mul_f32 v[16:17], v[20:21], v[16:17] op_sel_hi:[0,1]
    dd 0xbf870214    ; 05eb0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284002, 0x1a020902    ; 05eb4: v_pk_mul_f32 v[2:3], v[2:3], v[4:5]
    dd 0xcc284004, 0x1a021508    ; 05ebc: v_pk_mul_f32 v[4:5], v[8:9], v[10:11]
    dd 0xbf870214    ; 05ec4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400a, 0x1a021d0c    ; 05ec8: v_pk_mul_f32 v[10:11], v[12:13], v[14:15]
    dd 0xcc28400c, 0x1a022510    ; 05ed0: v_pk_mul_f32 v[12:13], v[16:17], v[18:19]
    dd 0xbf870214    ; 05ed8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00030090, 0x08000207    ; 05edc: v_dual_lshrrev_b32 v7, 16, v3 :: v_dual_lshrrev_b32 v8, 16, v2
    dd 0xcf555090, 0x00050090, 0x0e000409    ; 05ee8: v_dual_lshrrev_b32 v9, 16, v5 :: v_dual_lshrrev_b32 v14, 16, v4
    dd 0xbf870214    ; 05ef4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000b0090, 0x10000a0f    ; 05ef8: v_dual_lshrrev_b32 v15, 16, v11 :: v_dual_lshrrev_b32 v16, 16, v10
    dd 0xcf555090, 0x000d0090, 0x12000c11    ; 05f04: v_dual_lshrrev_b32 v17, 16, v13 :: v_dual_lshrrev_b32 v18, 16, v12
    dd 0xbf870004    ; 05f10: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360e0e81    ; 05f14: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 05f18: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 05f1c: v_and_b32_e32 v9, 1, v9
    dd 0x361c1c81    ; 05f20: v_and_b32_e32 v14, 1, v14
    dd 0x361e1e81    ; 05f24: v_and_b32_e32 v15, 1, v15
    dd 0x36202081    ; 05f28: v_and_b32_e32 v16, 1, v16
    dd 0x36222281    ; 05f2c: v_and_b32_e32 v17, 1, v17
    dd 0x36242481    ; 05f30: v_and_b32_e32 v18, 1, v18
    dd 0xd6550007, 0x03fe0f03, 0x00007fff    ; 05f34: v_add3_u32 v7, v3, v7, 0x7fff
    dd 0xd6550008, 0x03fe1102, 0x00007fff    ; 05f40: v_add3_u32 v8, v2, v8, 0x7fff
    dd 0xd6550002, 0x03fe1305, 0x00007fff    ; 05f4c: v_add3_u32 v2, v5, v9, 0x7fff
    dd 0xd6550004, 0x03fe1d04, 0x00007fff    ; 05f58: v_add3_u32 v4, v4, v14, 0x7fff
    dd 0xd6550009, 0x03fe1f0b, 0x00007fff    ; 05f64: v_add3_u32 v9, v11, v15, 0x7fff
    dd 0xd655000a, 0x03fe210a, 0x00007fff    ; 05f70: v_add3_u32 v10, v10, v16, 0x7fff
    dd 0xd6550005, 0x03fe230d, 0x00007fff    ; 05f7c: v_add3_u32 v5, v13, v17, 0x7fff
    dd 0xd655000b, 0x03fe250c, 0x00007fff    ; 05f88: v_add3_u32 v11, v12, v18, 0x7fff
    dd 0x360604ff, 0xffff0000    ; 05f94: v_and_b32_e32 v3, 0xffff0000, v2
    dd 0x360408ff, 0xffff0000    ; 05f9c: v_and_b32_e32 v2, 0xffff0000, v4
    dd 0xbf870214    ; 05fa4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 05fa8: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360816ff, 0xffff0000    ; 05fb0: v_and_b32_e32 v4, 0xffff0000, v11
    dd 0xbfa10018    ; 05fb8: s_cbranch_scc0 24
    dd 0xcf555090, 0x00080090, 0x0d00070b    ; 05fbc: v_dual_lshrrev_b32 v11, 16, v8 :: v_dual_lshrrev_b32 v13, 16, v7
    dd 0xcf555090, 0x000a0090, 0x0f00090e    ; 05fc8: v_dual_lshrrev_b32 v14, 16, v10 :: v_dual_lshrrev_b32 v15, 16, v9
    dd 0xaa8cff02, 0x00002800    ; 05fd4: s_mul_u64 s[12:13], s[2:3], 0x2800
    dd 0xbf870192    ; 05fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38181702    ; 05fe0: v_or_b32_e32 v12, v2, v11
    dd 0x381a1b03    ; 05fe4: v_or_b32_e32 v13, v3, v13
    dd 0x840e8104    ; 05fe8: s_lshl_b32 s14, s4, 1
    dd 0x381c1d04    ; 05fec: v_or_b32_e32 v14, v4, v14
    dd 0xa98c0c56    ; 05ff0: s_add_nc_u64 s[12:13], s[86:87], s[12:13]
    dd 0xbe850003    ; 05ff4: s_mov_b32 s5, s3
    dd 0x381e1f05    ; 05ff8: v_or_b32_e32 v15, v5, v15
    dd 0xbe8f0003    ; 05ffc: s_mov_b32 s15, s3
    dd 0xbf870009    ; 06000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa98c0e0c    ; 06004: s_add_nc_u64 s[12:13], s[12:13], s[14:15]
    dd 0xbf880f9f    ; 06008: s_wait_alu depctr_va_vdst(0)
    dd 0xee07400c, 0x06000000, 0x0000003a    ; 0600c: global_store_b128 v58, v[12:15], s[12:13]
    dd 0xbfa00001    ; 06018: s_branch 1
    dd 0xbe850003    ; 0601c: s_mov_b32 s5, s3
    dd 0xbf88ff83    ; 06020: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361a0eff, 0xffff0000    ; 06024: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0x361810ff, 0xffff0000    ; 0602c: v_and_b32_e32 v12, 0xffff0000, v8
    dd 0x361212ff, 0xffff0000    ; 06034: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361014ff, 0xffff0000    ; 0603c: v_and_b32_e32 v8, 0xffff0000, v10
    dd 0xbe8000ff, 0xffffff81    ; 06044: s_mov_b32 s0, 0xffffff81
    dd 0xbf8701c9    ; 0604c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf208000, 0x00000080, 0x0f000007    ; 06050: v_dual_mov_b32 v7, s0 :: v_dual_mov_b32 v15, 0
    dd 0x7c943480    ; 0605c: v_cmp_eq_u32_e32 vcc_lo, 0, v26
    dd 0xd62a050a, 0x0409010c    ; 06060: v_max3_num_f32 v10, |v12|, 0, |v2|
    dd 0xbe8b00ff, 0xc3e00000    ; 06068: s_mov_b32 s11, 0xc3e00000
    dd 0x36201eff, 0xffff0000    ; 06070: v_and_b32_e32 v16, 0xffff0000, v15
    dd 0xaa8cff02, 0x00001400    ; 06078: s_mul_u64 s[12:13], s[2:3], 0x1400
    dd 0xbf8700b1    ; 06080: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7e1e3910    ; 06084: v_mov_b16_e32 v15.l, v16.l
    dd 0xd62a060a, 0x040e1b0a    ; 06088: v_max3_num_f32 v10, v10, |v13|, |v3|
    dd 0xa98c0c52    ; 06090: s_add_nc_u64 s[12:13], s[82:83], s[12:13]
    dd 0xd62a060e, 0x0412110a    ; 06094: v_max3_num_f32 v14, v10, |v8|, |v4|
    dd 0xa98c040c    ; 0609c: s_add_nc_u64 s[12:13], s[12:13], s[4:5]
    dd 0xbf870119    ; 060a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x5014700c    ; 060a4: v_add_nc_u64_e32 v[10:11], s[12:13], v[56:57]
    dd 0xd62a060e, 0x0416130e    ; 060a8: v_max3_num_f32 v14, v14, |v9|, |v5|
    dd 0xbf8701c1    ; 060b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2202fa, 0xff00000e    ; 060b4: v_mov_b32_dpp v17, v14 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff00550e    ; 060bc: v_mov_b32_dpp v18, v14 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff00aa0e    ; 060c4: v_mov_b32_dpp v19, v14 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff00ff0e    ; 060cc: v_mov_b32_dpp v14, v14 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x2c222511    ; 060d4: v_max_num_f32_e32 v17, v17, v18
    dd 0xbf870092    ; 060d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c1c1d13    ; 060dc: v_max_num_f32_e32 v14, v19, v14
    dd 0xd62a000e, 0x03fe1d11, 0x38d1b717    ; 060e0: v_max3_num_f32 v14, v17, v14, 0x38d1b717
    dd 0xbf870001    ; 060ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101c1cff, 0x3b124925    ; 060f0: v_mul_f32_e32 v14, 0x3b124925, v14
    dd 0xbe8000ff, 0x007fffff    ; 060f8: s_mov_b32 s0, 0x7fffff
    dd 0xbf870481    ; 06100: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x000e0000, 0x0e400e11    ; 06104: v_dual_lshrrev_b32 v17, 23, v14 :: v_dual_bitop2_b32 v14, s0, v14 bitop3:0x40
    dd 0xbf870091    ; 06110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0000, 0x02021c80    ; 06114: v_cmp_eq_u32_e64 s0, 0, v14
    dd 0xd5010007, 0x00020eff, 0xffffff82    ; 0611c: v_cndmask_b32_e64 v7, 0xffffff82, v7, s0
    dd 0xbf870091    ; 06128: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e2307    ; 0612c: v_add_nc_u32_e32 v7, v7, v17
    dd 0x301c0e97    ; 06130: v_lshlrev_b32_e32 v14, 23, v7
    dd 0xbf870091    ; 06134: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c1c1cf2    ; 06138: v_sub_nc_u32_e32 v14, 1.0, v14
    dd 0xcc28400c, 0x1202190e    ; 0613c: v_pk_mul_f32 v[12:13], v[14:15], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284002, 0x1202050e    ; 06144: v_pk_mul_f32 v[2:3], v[14:15], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284008, 0x1202110e    ; 0614c: v_pk_mul_f32 v[8:9], v[14:15], v[8:9] op_sel_hi:[0,1]
    dd 0xcc284004, 0x1202090e    ; 06154: v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 0615c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd631000d, 0x03fc170d, 0x43e00000    ; 06160: v_med3_num_f32 v13, v13, s11, 0x43e00000
    dd 0xd631000c, 0x03fc170c, 0x43e00000    ; 0616c: v_med3_num_f32 v12, v12, s11, 0x43e00000
    dd 0xd6310003, 0x03fc1703, 0x43e00000    ; 06178: v_med3_num_f32 v3, v3, s11, 0x43e00000
    dd 0xd6310002, 0x03fc1702, 0x43e00000    ; 06184: v_med3_num_f32 v2, v2, s11, 0x43e00000
    dd 0xd6310009, 0x03fc1709, 0x43e00000    ; 06190: v_med3_num_f32 v9, v9, s11, 0x43e00000
    dd 0xd6310008, 0x03fc1708, 0x43e00000    ; 0619c: v_med3_num_f32 v8, v8, s11, 0x43e00000
    dd 0xd6310005, 0x03fc1705, 0x43e00000    ; 061a8: v_med3_num_f32 v5, v5, s11, 0x43e00000
    dd 0xd6310004, 0x03fc1704, 0x43e00000    ; 061b4: v_med3_num_f32 v4, v4, s11, 0x43e00000
    dd 0xd769000f, 0x0202050c    ; 061c0: v_cvt_pk_fp8_f32 v15.l, v12, v2
    dd 0xbf8700a1    ; 061c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36041eff, 0x0000ffff    ; 061cc: v_and_b32_e32 v2, 0xffff, v15
    dd 0x7e1e3910    ; 061d4: v_mov_b16_e32 v15.l, v16.l
    dd 0xd769000f, 0x0202070d    ; 061d8: v_cvt_pk_fp8_f32 v15.l, v13, v3
    dd 0xbf870131    ; 061e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x0409210f    ; 061e4: v_lshl_or_b32 v2, v15, 16, v2
    dd 0x7e1e3910    ; 061ec: v_mov_b16_e32 v15.l, v16.l
    dd 0xd7690010, 0x02020b09    ; 061f0: v_cvt_pk_fp8_f32 v16.l, v9, v5
    dd 0xd769000f, 0x02020908    ; 061f8: v_cvt_pk_fp8_f32 v15.l, v8, v4
    dd 0xbf870091    ; 06200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36061eff, 0x0000ffff    ; 06204: v_and_b32_e32 v3, 0xffff, v15
    dd 0xd6560003, 0x040d2110    ; 0620c: v_lshl_or_b32 v3, v16, 16, v3
    dd 0xbf880f9f    ; 06214: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x0000000a    ; 06218: global_store_b64 v[10:11], v[2:3], off
    dd 0xbfc50000    ; 06224: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 06228: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5000e    ; 0622c: s_cbranch_execz 14
    dd 0xbf88ff83    ; 06230: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38047004    ; 06234: v_or_b32_e32 v2, s4, v56
    dd 0xd7034001, 0x0201ff07, 0x0000007f    ; 06238: v_add_nc_u16 v1.h, v7.l, 0x7f op_sel:[0,0,1]
    dd 0xaa82ff02, 0x000000a0    ; 06244: s_mul_u64 s[2:3], s[2:3], 0xa0
    dd 0xbf870002    ; 0624c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 06250: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xa9820254    ; 06254: s_add_nc_u64 s[2:3], s[84:85], s[2:3]
    dd 0xbf880f9f    ; 06258: s_wait_alu depctr_va_vdst(0)
    dd 0xee090002, 0x00800000, 0x00000002    ; 0625c: global_store_d16_hi_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 06268: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 0626c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x8d00c108    ; 06270: s_xor_b32 s0, s8, -1
    dd 0xbf870499    ; 06274: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000007    ; 06278: s_and_b32 s0, s7, s0
    dd 0x8b000900    ; 0627c: s_and_b32 s0, s0, s9
    dd 0xbf870009    ; 06280: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 06284: s_and_b32 s0, s0, exec_lo
    dd 0xbfa10176    ; 06288: s_cbranch_scc0 374
    dd 0x7e000500    ; 0628c: v_readfirstlane_b32 s0, v0
    dd 0x85008500    ; 06290: s_lshr_b32 s0, s0, 5
    dd 0xbf870499    ; 06294: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8100c100    ; 06298: s_add_co_i32 s0, s0, -1
    dd 0x86028100    ; 0629c: s_ashr_i32 s2, s0, 1
    dd 0xbf870499    ; 062a0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81022102    ; 062a4: s_add_co_i32 s2, s2, s33
    dd 0xbf045b02    ; 062a8: s_cmp_lt_i32 s2, s91
    dd 0x980380c1    ; 062ac: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 062b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03030a    ; 062b4: s_and_b32 s3, s10, s3
    dd 0x8b037e03    ; 062b8: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10169    ; 062bc: s_cbranch_scc0 361
    dd 0x4a0c0c06    ; 062c0: v_add_nc_u32_e32 v6, s6, v6
    dd 0xa201ff01, 0x394ccccd    ; 062c4: s_mul_f32 s1, s1, 0x394ccccd
    dd 0xbe850080    ; 062cc: s_mov_b32 s5, 0
    dd 0xbf87000a    ; 062d0: s_delay_alu instid0(SALU_CYCLE_2)
    dd 0xa0010140    ; 062d4: s_add_f32 s1, s64, s1
    dd 0xbfc00000    ; 062d8: s_wait_loadcnt 0x0
    dd 0xbf880f83    ; 062dc: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0200, 0x02000006    ; 062e0: ds_load_b128 v[2:5], v6 offset:512
    dd 0xbf88ff83    ; 062e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x06000006    ; 062ec: ds_load_b128 v[6:9], v6
    dd 0xa203ff01, 0x4f800000    ; 062f4: s_mul_f32 s3, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 062fc: s_cmp_lt_f32 s1, 0xf800000
    dd 0xbf87049a    ; 06304: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98030103    ; 06308: s_cselect_b32 s3, s3, s1
    dd 0xd6880004, 0x02010003    ; 0630c: v_s_sqrt_f32 s4, s3
    dd 0xd47e0006, 0x0201fe03, 0x00000260    ; 06314: v_cmp_class_f32_e64 s6, s3, 0x260
    dd 0xbe870003    ; 06320: s_mov_b32 s7, s3
    dd 0xbe880003    ; 06324: s_mov_b32 s8, s3
    dd 0xbf870005    ; 06328: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x8109c104    ; 0632c: s_add_co_i32 s9, s4, -1
    dd 0xbfc60001    ; 06330: s_wait_dscnt 0x1
    dd 0xcf451090, 0x00030090, 0x0a00020b    ; 06334: v_dual_lshlrev_b32 v11, 16, v3 :: v_dual_lshlrev_b32 v10, 16, v2
    dd 0xbfc60000    ; 06340: s_wait_dscnt 0x0
    dd 0xcf451090, 0x00070090, 0x0c00060d    ; 06344: v_dual_lshlrev_b32 v13, 16, v7 :: v_dual_lshlrev_b32 v12, 16, v6
    dd 0x360606ff, 0xffff0000    ; 06350: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 06358: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0x360e0eff, 0xffff0000    ; 06360: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0xbe8a00ff, 0xffff0000    ; 06368: s_mov_b32 s10, 0xffff0000
    dd 0xbf88ff83    ; 06370: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452090, 0x0005000a, 0x0640060f    ; 06374: v_dual_lshlrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v6, s10, v6 bitop3:0x40
    dd 0xcf451090, 0x00040090, 0x1100090e    ; 06380: v_dual_lshlrev_b32 v14, 16, v4 :: v_dual_lshlrev_b32 v17, 16, v9
    dd 0xbe8a00ff, 0xffff0000    ; 0638c: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704d9    ; 06394: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0008000a, 0x05400510    ; 06398: v_dual_lshlrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v5, s10, v5 bitop3:0x40
    dd 0x360808ff, 0xffff0000    ; 063a4: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x361212ff, 0xffff0000    ; 063ac: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 063b4: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x8d0aff09, 0x80000000    ; 063bc: s_xor_b32 s10, s9, 0x80000000
    dd 0xa387040a    ; 063c4: s_fmac_f32 s7, s10, s4
    dd 0xbf8704bb    ; 063c8: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbf438007    ; 063cc: s_cmp_le_f32 s7, 0
    dd 0x98070409    ; 063d0: s_cselect_b32 s7, s9, s4
    dd 0x81098104    ; 063d4: s_add_co_i32 s9, s4, 1
    dd 0x8d0aff09, 0x80000000    ; 063d8: s_xor_b32 s10, s9, 0x80000000
    dd 0xbf870599    ; 063e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa388040a    ; 063e4: s_fmac_f32 s8, s10, s4
    dd 0xbf448008    ; 063e8: s_cmp_gt_f32 s8, 0
    dd 0x98040709    ; 063ec: s_cselect_b32 s4, s9, s7
    dd 0xbf41ff01, 0x0f800000    ; 063f0: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff04, 0x37800000    ; 063f8: s_mul_f32 s1, s4, 0x37800000
    dd 0xbf8704ab    ; 06400: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x98010401    ; 06404: s_cselect_b32 s1, s1, s4
    dd 0x84008800    ; 06408: s_lshl_b32 s0, s0, 8
    dd 0x8b00ff00, 0x00000100    ; 0640c: s_and_b32 s0, s0, 0x100
    dd 0xbf078006    ; 06414: s_cmp_lg_u32 s6, 0
    dd 0x98010103    ; 06418: s_cselect_b32 s1, s3, s1
    dd 0x8c04ff00, 0x00001200    ; 0641c: s_or_b32 s4, s0, 0x1200
    dd 0xd6fc7c12, 0x03c80201    ; 06424: v_div_scale_f32 v18, null, s1, s1, 1.0
    dd 0xd6fc6a13, 0x03c802f2    ; 0642c: v_div_scale_f32 v19, vcc_lo, 1.0, s1, 1.0
    dd 0xbf118056    ; 06434: s_cmp_lg_u64 s[86:87], 0
    dd 0x7e285512    ; 06438: v_rcp_f32_e32 v20, v18
    dd 0x7e000000    ; 0643c: v_nop
    dd 0x3a2424ff, 0x80000000    ; 06440: v_xor_b32_e32 v18, 0x80000000, v18
    dd 0xbf870085    ; 06448: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd6130015, 0x03ca2912    ; 0644c: v_fma_f32 v21, v18, v20, 1.0
    dd 0xbf870091    ; 06454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282915    ; 06458: v_fmac_f32_e32 v20, v21, v20
    dd 0x102a2913    ; 0645c: v_mul_f32_e32 v21, v19, v20
    dd 0xbf870091    ; 06460: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130016, 0x044e2b12    ; 06464: v_fma_f32 v22, v18, v21, v19
    dd 0x562a2916    ; 0646c: v_fmac_f32_e32 v21, v22, v20
    dd 0xbf870091    ; 06470: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56262b12    ; 06474: v_fmac_f32_e32 v19, v18, v21
    dd 0xd6370012, 0x04562913    ; 06478: v_div_fmas_f32 v18, v19, v20, v21
    dd 0xbf870091    ; 06480: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270012, 0x03c80312    ; 06484: v_div_fixup_f32 v18, v18, s1, 1.0
    dd 0xcc28400a, 0x12021512    ; 0648c: v_pk_mul_f32 v[10:11], v[18:19], v[10:11] op_sel_hi:[0,1]
    dd 0xcc284002, 0x12020512    ; 06494: v_pk_mul_f32 v[2:3], v[18:19], v[2:3] op_sel_hi:[0,1]
    dd 0xcc28400e, 0x12021d12    ; 0649c: v_pk_mul_f32 v[14:15], v[18:19], v[14:15] op_sel_hi:[0,1]
    dd 0xcc284004, 0x12020912    ; 064a4: v_pk_mul_f32 v[4:5], v[18:19], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870214    ; 064ac: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400a, 0x1a02190a    ; 064b0: v_pk_mul_f32 v[10:11], v[10:11], v[12:13]
    dd 0xcc284002, 0x1a020d02    ; 064b8: v_pk_mul_f32 v[2:3], v[2:3], v[6:7]
    dd 0xbf870214    ; 064c0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400c, 0x1a02210e    ; 064c4: v_pk_mul_f32 v[12:13], v[14:15], v[16:17]
    dd 0xcc284004, 0x1a021104    ; 064cc: v_pk_mul_f32 v[4:5], v[4:5], v[8:9]
    dd 0xbf870214    ; 064d4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000b0090, 0x07000a06    ; 064d8: v_dual_lshrrev_b32 v6, 16, v11 :: v_dual_lshrrev_b32 v7, 16, v10
    dd 0xcf555090, 0x00030090, 0x09000208    ; 064e4: v_dual_lshrrev_b32 v8, 16, v3 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbf870214    ; 064f0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000d0090, 0x0f000c0e    ; 064f4: v_dual_lshrrev_b32 v14, 16, v13 :: v_dual_lshrrev_b32 v15, 16, v12
    dd 0xcf555090, 0x00050090, 0x11000410    ; 06500: v_dual_lshrrev_b32 v16, 16, v5 :: v_dual_lshrrev_b32 v17, 16, v4
    dd 0xbf870004    ; 0650c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360c0c81    ; 06510: v_and_b32_e32 v6, 1, v6
    dd 0x360e0e81    ; 06514: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 06518: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 0651c: v_and_b32_e32 v9, 1, v9
    dd 0x361c1c81    ; 06520: v_and_b32_e32 v14, 1, v14
    dd 0x361e1e81    ; 06524: v_and_b32_e32 v15, 1, v15
    dd 0x36202081    ; 06528: v_and_b32_e32 v16, 1, v16
    dd 0x36222281    ; 0652c: v_and_b32_e32 v17, 1, v17
    dd 0xd6550006, 0x03fe0d0b, 0x00007fff    ; 06530: v_add3_u32 v6, v11, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f0a, 0x00007fff    ; 0653c: v_add3_u32 v7, v10, v7, 0x7fff
    dd 0xd6550003, 0x03fe1103, 0x00007fff    ; 06548: v_add3_u32 v3, v3, v8, 0x7fff
    dd 0xd6550002, 0x03fe1302, 0x00007fff    ; 06554: v_add3_u32 v2, v2, v9, 0x7fff
    dd 0xd6550008, 0x03fe1d0d, 0x00007fff    ; 06560: v_add3_u32 v8, v13, v14, 0x7fff
    dd 0xd6550009, 0x03fe1f0c, 0x00007fff    ; 0656c: v_add3_u32 v9, v12, v15, 0x7fff
    dd 0xd6550005, 0x03fe2105, 0x00007fff    ; 06578: v_add3_u32 v5, v5, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 06584: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0x360606ff, 0xffff0000    ; 06590: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 06598: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0xbf870214    ; 065a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 065a4: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 065ac: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbfa10018    ; 065b4: s_cbranch_scc0 24
    dd 0xcf555090, 0x00070090, 0x0b00060a    ; 065b8: v_dual_lshrrev_b32 v10, 16, v7 :: v_dual_lshrrev_b32 v11, 16, v6
    dd 0xcf555090, 0x00090090, 0x0d00080c    ; 065c4: v_dual_lshrrev_b32 v12, 16, v9 :: v_dual_lshrrev_b32 v13, 16, v8
    dd 0x86039f02    ; 065d0: s_ashr_i32 s3, s2, 31
    dd 0xbf870002    ; 065d4: s_delay_alu instid0(VALU_DEP_2)
    dd 0x38141502    ; 065d8: v_or_b32_e32 v10, v2, v10
    dd 0x84008100    ; 065dc: s_lshl_b32 s0, s0, 1
    dd 0x38161703    ; 065e0: v_or_b32_e32 v11, v3, v11
    dd 0xaa86ff02, 0x00002800    ; 065e4: s_mul_u64 s[6:7], s[2:3], 0x2800
    dd 0x38181904    ; 065ec: v_or_b32_e32 v12, v4, v12
    dd 0x381a1b05    ; 065f0: v_or_b32_e32 v13, v5, v13
    dd 0xbe810005    ; 065f4: s_mov_b32 s1, s5
    dd 0xa9860656    ; 065f8: s_add_nc_u64 s[6:7], s[86:87], s[6:7]
    dd 0xbf870009    ; 065fc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9800006    ; 06600: s_add_nc_u64 s[0:1], s[6:7], s[0:1]
    dd 0xbf880f9f    ; 06604: s_wait_alu depctr_va_vdst(0)
    dd 0xee074000, 0x05000000, 0x0024003a    ; 06608: global_store_b128 v58, v[10:13], s[0:1] offset:9216
    dd 0xbfa00001    ; 06614: s_branch 1
    dd 0x86039f02    ; 06618: s_ashr_i32 s3, s2, 31
    dd 0xbf88ff83    ; 0661c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36160cff, 0xffff0000    ; 06620: v_and_b32_e32 v11, 0xffff0000, v6
    dd 0x36140eff, 0xffff0000    ; 06628: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 06630: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x361812ff, 0xffff0000    ; 06638: v_and_b32_e32 v12, 0xffff0000, v9
    dd 0xca1000ff, 0x06060080, 0xffffff81    ; 06640: v_dual_mov_b32 v6, 0xffffff81 :: v_dual_mov_b32 v7, 0
    dd 0x7c943480    ; 0664c: v_cmp_eq_u32_e32 vcc_lo, 0, v26
    dd 0xd62a0508, 0x0409010a    ; 06650: v_max3_num_f32 v8, |v10|, 0, |v2|
    dd 0xbe8600ff, 0xc3e00000    ; 06658: s_mov_b32 s6, 0xc3e00000
    dd 0xbf8700a3    ; 06660: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x361e0eff, 0xffff0000    ; 06664: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0xaa80ff02, 0x00001400    ; 0666c: s_mul_u64 s[0:1], s[2:3], 0x1400
    dd 0x7e0e390f    ; 06674: v_mov_b16_e32 v7.l, v15.l
    dd 0xd62a0608, 0x040e1708    ; 06678: v_max3_num_f32 v8, v8, |v11|, |v3|
    dd 0xa9800052    ; 06680: s_add_nc_u64 s[0:1], s[82:83], s[0:1]
    dd 0xbf8704a1    ; 06684: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd62a060e, 0x04121908    ; 06688: v_max3_num_f32 v14, v8, |v12|, |v4|
    dd 0xa9800400    ; 06690: s_add_nc_u64 s[0:1], s[0:1], s[4:5]
    dd 0x50107000    ; 06694: v_add_nc_u64_e32 v[8:9], s[0:1], v[56:57]
    dd 0xbf870092    ; 06698: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060e, 0x04161b0e    ; 0669c: v_max3_num_f32 v14, v14, |v13|, |v5|
    dd 0x7e2002fa, 0xff00000e    ; 066a4: v_mov_b32_dpp v16, v14 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff00550e    ; 066ac: v_mov_b32_dpp v17, v14 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff00aa0e    ; 066b4: v_mov_b32_dpp v18, v14 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff00ff0e    ; 066bc: v_mov_b32_dpp v14, v14 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 066c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a110, 0x00110112, 0x0e000e10    ; 066c8: v_dual_max_num_f32 v16, v16, v17 :: v_dual_max_num_f32 v14, v18, v14
    dd 0xd62a000e, 0x03fe1d10, 0x38d1b717    ; 066d4: v_max3_num_f32 v14, v16, v14, 0x38d1b717
    dd 0xbf870001    ; 066e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101c1cff, 0x3b124925    ; 066e4: v_mul_f32_e32 v14, 0x3b124925, v14
    dd 0xbe8000ff, 0x007fffff    ; 066ec: s_mov_b32 s0, 0x7fffff
    dd 0xbf870481    ; 066f4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x000e0000, 0x0e400e10    ; 066f8: v_dual_lshrrev_b32 v16, 23, v14 :: v_dual_bitop2_b32 v14, s0, v14 bitop3:0x40
    dd 0xbf870091    ; 06704: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0000, 0x02021c80    ; 06708: v_cmp_eq_u32_e64 s0, 0, v14
    dd 0xd5010006, 0x00020cff, 0xffffff82    ; 06710: v_cndmask_b32_e64 v6, 0xffffff82, v6, s0
    dd 0xbf870091    ; 0671c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c2106    ; 06720: v_add_nc_u32_e32 v6, v6, v16
    dd 0x301c0c97    ; 06724: v_lshlrev_b32_e32 v14, 23, v6
    dd 0xbf870091    ; 06728: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c1c1cf2    ; 0672c: v_sub_nc_u32_e32 v14, 1.0, v14
    dd 0xcc28400a, 0x1202150e    ; 06730: v_pk_mul_f32 v[10:11], v[14:15], v[10:11] op_sel_hi:[0,1]
    dd 0xcc284002, 0x1202050e    ; 06738: v_pk_mul_f32 v[2:3], v[14:15], v[2:3] op_sel_hi:[0,1]
    dd 0xcc28400c, 0x1202190e    ; 06740: v_pk_mul_f32 v[12:13], v[14:15], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284004, 0x1202090e    ; 06748: v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 06750: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 06754: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 06760: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 0676c: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 06778: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 06784: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 06790: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd6310005, 0x03fc0d05, 0x43e00000    ; 0679c: v_med3_num_f32 v5, v5, s6, 0x43e00000
    dd 0xd6310004, 0x03fc0d04, 0x43e00000    ; 067a8: v_med3_num_f32 v4, v4, s6, 0x43e00000
    dd 0xd7690007, 0x0202050a    ; 067b4: v_cvt_pk_fp8_f32 v7.l, v10, v2
    dd 0xbf8700a1    ; 067bc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36040eff, 0x0000ffff    ; 067c0: v_and_b32_e32 v2, 0xffff, v7
    dd 0x7e0e390f    ; 067c8: v_mov_b16_e32 v7.l, v15.l
    dd 0xd7690007, 0x0202070b    ; 067cc: v_cvt_pk_fp8_f32 v7.l, v11, v3
    dd 0xbf870131    ; 067d4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04092107    ; 067d8: v_lshl_or_b32 v2, v7, 16, v2
    dd 0x7e0e390f    ; 067e0: v_mov_b16_e32 v7.l, v15.l
    dd 0xd769000f, 0x02020b0d    ; 067e4: v_cvt_pk_fp8_f32 v15.l, v13, v5
    dd 0xd7690007, 0x0202090c    ; 067ec: v_cvt_pk_fp8_f32 v7.l, v12, v4
    dd 0xbf870091    ; 067f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060eff, 0x0000ffff    ; 067f8: v_and_b32_e32 v3, 0xffff, v7
    dd 0xd6560003, 0x040d210f    ; 06800: v_lshl_or_b32 v3, v15, 16, v3
    dd 0xbf880f9f    ; 06808: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x00000008    ; 0680c: global_store_b64 v[8:9], v[2:3], off
    dd 0xbfc50000    ; 06818: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 0681c: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5000e    ; 06820: s_cbranch_execz 14
    dd 0xbf88ff83    ; 06824: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38047004    ; 06828: v_or_b32_e32 v2, s4, v56
    dd 0xd7034001, 0x0201ff06, 0x0000007f    ; 0682c: v_add_nc_u16 v1.h, v6.l, 0x7f op_sel:[0,0,1]
    dd 0xaa82ff02, 0x000000a0    ; 06838: s_mul_u64 s[2:3], s[2:3], 0xa0
    dd 0xbf870002    ; 06840: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 06844: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xa9820254    ; 06848: s_add_nc_u64 s[2:3], s[84:85], s[2:3]
    dd 0xbf880f9f    ; 0684c: s_wait_alu depctr_va_vdst(0)
    dd 0xee090002, 0x00800000, 0x00000002    ; 06850: global_store_d16_hi_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 0685c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 06860: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf94fffd    ; 06864: s_barrier_wait 0xfffd
    dd 0xbe80007e    ; 06868: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 0686c: v_cmpx_gt_u32_e32 0x68, v0
    dd 0xbfa51c4c    ; 06874: s_cbranch_execz 7244
    dd 0xd7394000, 0x0202028b    ; 06878: v_lshrrev_b16 v0.h, 11, v1.l op_sel:[0,0,1]
    dd 0xbf88ff83    ; 06880: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 06884: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e02d780    ; 06888: v_cvt_u32_u16_e32 v1, v0.h
    dd 0x4a020221    ; 0688c: v_add_nc_u32_e32 v1, s33, v1
    dd 0xbf870001    ; 06890: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c88025b    ; 06894: v_cmp_gt_i32_e32 vcc_lo, s91, v1
    dd 0x8b7e6a7e    ; 06898: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa51c42    ; 0689c: s_cbranch_execz 7234
    dd 0xd7054800, 0x02013500    ; 068a0: v_mul_lo_u16 v0.h, v0.h, 26 op_sel:[1,0,1]
    dd 0xbfc00000    ; 068a8: s_wait_loadcnt 0x0
    dd 0xca100080, 0x030600c1    ; 068ac: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v6, -1
    dd 0xbeb10080    ; 068b4: s_mov_b32 s49, 0
    dd 0xbf8700a9    ; 068b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x00c11501    ; 068bc: v_mad_nc_u64_u32 v[4:5], v1, 10, s[48:49]
    dd 0xd7041000, 0x02020100    ; 068c4: v_sub_nc_u16 v0.l, v0.l, v0.h op_sel:[0,1,0]
    dd 0x360400ff, 0x000000ff    ; 068cc: v_and_b32_e32 v2, 0xff, v0
    dd 0xbf870113    ; 068d4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa0000, 0x0139ff04, 0x00000068    ; 068d8: v_mad_nc_u64_u32 v[0:1], v4, 0x68, s[78:79]
    dd 0x30040482    ; 068e4: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf870092    ; 068e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0001, 0x0405ff05, 0x00000068    ; 068ec: v_mad_u32_u24 v1, v5, 0x68, v1
    dd 0x50000500    ; 068f8: v_add_nc_u64_e32 v[0:1], v[0:1], v[2:3]
    dd 0xbf880f9f    ; 068fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03080000, 0x00000000    ; 06900: global_store_b32 v[0:1], v6, off scope:SCOPE_DEV
    dd 0xbfb60003    ; 0690c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 06910: s_endpgm
    dd 0xbf068005    ; 06914: s_cmp_eq_u32 s5, 0
    dd 0x7c940080    ; 06918: v_cmp_eq_u32_e32 vcc_lo, 0, v0
    dd 0x980380c1    ; 0691c: s_cselect_b32 s3, -1, 0
    dd 0xbf078902    ; 06920: s_cmp_lg_u32 s2, 9
    dd 0x980280c1    ; 06924: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 06928: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c050302    ; 0692c: s_or_b32 s5, s2, s3
    dd 0x8b02056a    ; 06930: s_and_b32 s2, vcc_lo, s5
    dd 0xbf870009    ; 06934: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe862002    ; 06938: s_and_saveexec_b32 s6, s2
    dd 0xbfa5000b    ; 0693c: s_cbranch_execz 11
    dd 0xf4102080, 0xf80000d0    ; 06940: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xbfc70000    ; 06948: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 0694c: s_cmp_eq_u64 s[2:3], 0
    dd 0xbfa20006    ; 06950: s_cbranch_scc1 6
    dd 0xca100080, 0x01020081    ; 06954: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 1
    dd 0xbf880f9f    ; 0695c: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x010c0000, 0x00000001    ; 06960: global_store_b32 v1, v2, s[2:3] scope:SCOPE_SYS
    dd 0xbfc50000    ; 0696c: s_wait_xcnt 0x0
    dd 0x8c7e067e    ; 06970: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf870009    ; 06974: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a057e    ; 06978: s_and_b32 vcc_lo, exec_lo, s5
    dd 0xbfa41c0a    ; 0697c: s_cbranch_vccnz 7178
    dd 0xbf850003    ; 06980: s_clause 0x3
    dd 0xf4104300, 0xf80000b0    ; 06984: s_load_b128 s[12:15], s[0:1], 0xb0 nv
    dd 0xf4100500, 0xf80000cc    ; 0698c: s_load_b32 s20, s[0:1], 0xcc nv
    dd 0xf4102200, 0xf8000040    ; 06994: s_load_b64 s[8:9], s[0:1], 0x40 nv
    dd 0xf4102080, 0xf8000078    ; 0699c: s_load_b64 s[2:3], s[0:1], 0x78 nv
    dd 0x84218204    ; 069a4: s_lshl_b32 s33, s4, 2
    dd 0x84448930    ; 069a8: s_lshl_b32 s68, s48, 9
    dd 0xbec50080    ; 069ac: s_mov_b32 s69, 0
    dd 0x840a8a30    ; 069b0: s_lshl_b32 s10, s48, 10
    dd 0xbe8b0045    ; 069b4: s_mov_b32 s11, s69
    dd 0xbec90045    ; 069b8: s_mov_b32 s73, s69
    dd 0xbe980045    ; 069bc: s_mov_b32 s24, s69
    dd 0xbe990045    ; 069c0: s_mov_b32 s25, s69
    dd 0xbe9a0045    ; 069c4: s_mov_b32 s26, s69
    dd 0xbe9b0045    ; 069c8: s_mov_b32 s27, s69
    dd 0x7e080500    ; 069cc: v_readfirstlane_b32 s4, v0
    dd 0xbe9c0045    ; 069d0: s_mov_b32 s28, s69
    dd 0xbf88ff83    ; 069d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020083    ; 069d8: v_lshlrev_b32_e32 v1, 3, v0
    dd 0xbe9d0045    ; 069dc: s_mov_b32 s29, s69
    dd 0x7e860280    ; 069e0: v_mov_b32_e32 v67, 0
    dd 0x854e8604    ; 069e4: s_lshr_b32 s78, s4, 6
    dd 0x84058304    ; 069e8: s_lshl_b32 s5, s4, 3
    dd 0x8c15214e    ; 069ec: s_or_b32 s21, s78, s33
    dd 0x8b07ff05, 0x00000100    ; 069f0: s_and_b32 s7, s5, 0x100
    dd 0xbfc70000    ; 069f8: s_wait_kmcnt 0x0
    dd 0x8105c10f    ; 069fc: s_add_co_i32 s5, s15, -1
    dd 0x84488107    ; 06a00: s_lshl_b32 s72, s7, 1
    dd 0x894a0515    ; 06a04: s_min_i32 s74, s21, s5
    dd 0xbe9e0045    ; 06a08: s_mov_b32 s30, s69
    dd 0x864b9f4a    ; 06a0c: s_ashr_i32 s75, s74, 31
    dd 0xbf118002    ; 06a10: s_cmp_lg_u64 s[2:3], 0
    dd 0xaaccff4a, 0x0000a000    ; 06a14: s_mul_u64 s[76:77], s[74:75], 0xa000
    dd 0x985180c1    ; 06a1c: s_cselect_b32 s81, -1, 0
    dd 0xbf108002    ; 06a20: s_cmp_eq_u64 s[2:3], 0
    dd 0x368402ff, 0x000000f8    ; 06a24: v_and_b32_e32 v66, 0xf8, v1
    dd 0xbe9f0045    ; 06a2c: s_mov_b32 s31, s69
    dd 0xa9884c08    ; 06a30: s_add_nc_u64 s[8:9], s[8:9], s[76:77]
    dd 0x7e043a18    ; 06a34: v_mov_b64_e32 v[2:3], s[24:25]
    dd 0x7e083a1a    ; 06a38: v_mov_b64_e32 v[4:5], s[26:27]
    dd 0x7e0c3a1c    ; 06a3c: v_mov_b64_e32 v[6:7], s[28:29]
    dd 0x7e103a1e    ; 06a40: v_mov_b64_e32 v[8:9], s[30:31]
    dd 0xa9880a08    ; 06a44: s_add_nc_u64 s[8:9], s[8:9], s[10:11]
    dd 0x30888481    ; 06a48: v_lshlrev_b32_e32 v68, 1, v66
    dd 0xa9884808    ; 06a4c: s_add_nc_u64 s[8:9], s[8:9], s[72:73]
    dd 0xbf880f9f    ; 06a50: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 06a54: s_clause 0x3
    dd 0xee05c008, 0x0000000a, 0x00000044    ; 06a58: global_load_b128 v[10:13], v68, s[8:9]
    dd 0xee05c008, 0x0000000e, 0x00280044    ; 06a64: global_load_b128 v[14:17], v68, s[8:9] offset:10240
    dd 0xee05c008, 0x00000012, 0x00500044    ; 06a70: global_load_b128 v[18:21], v68, s[8:9] offset:20480
    dd 0xee05c008, 0x00000016, 0x00780044    ; 06a7c: global_load_b128 v[22:25], v68, s[8:9] offset:30720
    dd 0xbfa2000b    ; 06a88: s_cbranch_scc1 11
    dd 0xbe890045    ; 06a8c: s_mov_b32 s9, s69
    dd 0x7e0c0343    ; 06a90: v_mov_b32_e32 v6, v67
    dd 0x84088144    ; 06a94: s_lshl_b32 s8, s68, 1
    dd 0x7e0e0343    ; 06a98: v_mov_b32_e32 v7, v67
    dd 0xa9820802    ; 06a9c: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x7e100343    ; 06aa0: v_mov_b32_e32 v8, v67
    dd 0xa9824802    ; 06aa4: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0x7e120343    ; 06aa8: v_mov_b32_e32 v9, v67
    dd 0xee05c002, 0x00000002, 0x00000044    ; 06aac: global_load_b128 v[2:5], v68, s[2:3]
    dd 0xf4103180, 0xf8000060    ; 06ab8: s_load_b64 s[70:71], s[0:1], 0x60 nv
    dd 0x8b028314    ; 06ac0: s_and_b32 s2, s20, 3
    dd 0x96030c4a    ; 06ac4: s_mul_i32 s3, s74, s12
    dd 0xbf06840e    ; 06ac8: s_cmp_eq_u32 s14, 4
    dd 0x38028407    ; 06acc: v_or_b32_e32 v1, s7, v66
    dd 0x980580c1    ; 06ad0: s_cselect_b32 s5, -1, 0
    dd 0xbf068102    ; 06ad4: s_cmp_eq_u32 s2, 1
    dd 0x981680c1    ; 06ad8: s_cselect_b32 s22, -1, 0
    dd 0xbf8704a1    ; 06adc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x38540244    ; 06ae0: v_or_b32_e32 v42, s68, v1
    dd 0x8b170516    ; 06ae4: s_and_b32 s23, s22, s5
    dd 0x8b027e17    ; 06ae8: s_and_b32 s2, s23, exec_lo
    dd 0xbf870001    ; 06aec: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470045, 0x02065403    ; 06af0: v_add_lshl_u32 v69, s3, v42, 1
    dd 0xbfa10023    ; 06af8: s_cbranch_scc0 35
    dd 0xf4106600, 0xf8000000    ; 06afc: s_load_b256 s[24:31], s[0:1], 0x0 nv
    dd 0xbe8b0080    ; 06b04: s_mov_b32 s11, 0
    dd 0xbe8a00ff, 0x00ffffff    ; 06b08: s_mov_b32 s10, 0xffffff
    dd 0xbfc70000    ; 06b10: s_wait_kmcnt 0x0
    dd 0x8c09ff19, 0xfe000000    ; 06b14: s_or_b32 s9, s25, 0xfe000000
    dd 0xbe880018    ; 06b1c: s_mov_b32 s8, s24
    dd 0xbf880f9f    ; 06b20: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c1026, 0x00000045    ; 06b24: buffer_load_b128 v[38:41], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 06b30: s_wait_xcnt 0x0
    dd 0x8c09ff1b, 0xfe000000    ; 06b34: s_or_b32 s9, s27, 0xfe000000
    dd 0xbe88001a    ; 06b3c: s_mov_b32 s8, s26
    dd 0xc405c07c, 0x408c1022, 0x00000045    ; 06b40: buffer_load_b128 v[34:37], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 06b4c: s_wait_xcnt 0x0
    dd 0x8c09ff1d, 0xfe000000    ; 06b50: s_or_b32 s9, s29, 0xfe000000
    dd 0xbe88001c    ; 06b58: s_mov_b32 s8, s28
    dd 0xc405c07c, 0x408c101e, 0x00000045    ; 06b5c: buffer_load_b128 v[30:33], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 06b68: s_wait_xcnt 0x0
    dd 0x8c88fe1e, 0x00000000, 0xfe000000    ; 06b6c: s_or_b64 s[8:9], s[30:31], 0xfe00000000000000
    dd 0xc405c07c, 0x408c101a, 0x00000045    ; 06b78: buffer_load_b128 v[26:29], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfa00000    ; 06b84: s_branch 0
    dd 0xf4102080, 0xf8000050    ; 06b88: s_load_b64 s[2:3], s[0:1], 0x50 nv
    dd 0x85528504    ; 06b90: s_lshr_b32 s82, s4, 5
    dd 0xbfc70000    ; 06b94: s_wait_kmcnt 0x0
    dd 0xbf118046    ; 06b98: s_cmp_lg_u64 s[70:71], 0
    dd 0x985080c1    ; 06b9c: s_cselect_b32 s80, -1, 0
    dd 0xbf108046    ; 06ba0: s_cmp_eq_u64 s[70:71], 0
    dd 0xbfa200a6    ; 06ba4: s_cbranch_scc1 166
    dd 0x9618ff52, 0x00001200    ; 06ba8: s_mul_i32 s24, s82, 0x1200
    dd 0xbf870009    ; 06bb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8111ff18, 0x00006480    ; 06bb4: s_add_co_i32 s17, s24, 0x6480
    dd 0xbf0aff04, 0x00000080    ; 06bbc: s_cmp_lt_u32 s4, 0x80
    dd 0xbfa10071    ; 06bc4: s_cbranch_scc0 113
    dd 0x960aff4e, 0x00005000    ; 06bc8: s_mul_i32 s10, s78, 0x5000
    dd 0xbe8b0080    ; 06bd0: s_mov_b32 s11, 0
    dd 0x811dff18, 0x0000f480    ; 06bd4: s_add_co_i32 s29, s24, 0xf480
    dd 0x9612ff52, 0x00005000    ; 06bdc: s_mul_i32 s18, s82, 0x5000
    dd 0x849a8244    ; 06be4: s_lshl_b64 s[26:27], s[68:69], 2
    dd 0xbe900081    ; 06be8: s_mov_b32 s16, 1
    dd 0xbe8900ff, 0x00014000    ; 06bec: s_mov_b32 s9, 0x14000
    dd 0xbe880090    ; 06bf4: s_mov_b32 s8, 16
    dd 0xbe8600ff, 0x00100000    ; 06bf8: s_mov_b32 s6, 0x100000
    dd 0xbe8500ff, 0x00800000    ; 06c00: s_mov_b32 s5, 0x800000
    dd 0xbe8400ff, 0x07100000    ; 06c08: s_mov_b32 s4, 0x7100000
    dd 0xbea80088    ; 06c10: s_mov_b32 s40, 8
    dd 0xbea600ff, 0x00080000    ; 06c14: s_mov_b32 s38, 0x80000
    dd 0x812dff18, 0x0000f900    ; 06c1c: s_add_co_i32 s45, s24, 0xf900
    dd 0xa99e0a46    ; 06c24: s_add_nc_u64 s[30:31], s[70:71], s[10:11]
    dd 0x840a8207    ; 06c28: s_lshl_b32 s10, s7, 2
    dd 0xa99e1a1e    ; 06c2c: s_add_nc_u64 s[30:31], s[30:31], s[26:27]
    dd 0xbe93000b    ; 06c30: s_mov_b32 s19, s11
    dd 0xa9a20a1e    ; 06c34: s_add_nc_u64 s[34:35], s[30:31], s[10:11]
    dd 0xa9921246    ; 06c38: s_add_nc_u64 s[18:19], s[70:71], s[18:19]
    dd 0xbe8a00ff, 0x00010000    ; 06c3c: s_mov_b32 s10, 0x10000
    dd 0xa99a1a12    ; 06c44: s_add_nc_u64 s[26:27], s[18:19], s[26:27]
    dd 0x8b07ff23, 0x01ffffff    ; 06c48: s_and_b32 s7, s35, 0x1ffffff
    dd 0xa99eff1a, 0x00140000    ; 06c50: s_add_nc_u64 s[30:31], s[26:27], 0x140000
    dd 0xa9aeff1a, 0x00140400    ; 06c58: s_add_nc_u64 s[46:47], s[26:27], 0x140400
    dd 0x8c13ff07, 0x80000000    ; 06c60: s_or_b32 s19, s7, 0x80000000
    dd 0x8b07ff1f, 0x01ffffff    ; 06c68: s_and_b32 s7, s31, 0x1ffffff
    dd 0x8b12ff2f, 0x01ffffff    ; 06c70: s_and_b32 s18, s47, 0x1ffffff
    dd 0x8c1fff07, 0x80000000    ; 06c78: s_or_b32 s31, s7, 0x80000000
    dd 0x8c2fff12, 0x80000000    ; 06c80: s_or_b32 s47, s18, 0x80000000
    dd 0xbe870005    ; 06c88: s_mov_b32 s7, s5
    dd 0xbe9c0010    ; 06c8c: s_mov_b32 s28, s16
    dd 0xbea40004    ; 06c90: s_mov_b32 s36, s4
    dd 0xbea50005    ; 06c94: s_mov_b32 s37, s5
    dd 0xbea70005    ; 06c98: s_mov_b32 s39, s5
    dd 0xbea90009    ; 06c9c: s_mov_b32 s41, s9
    dd 0xbeab000b    ; 06ca0: s_mov_b32 s43, s11
    dd 0xbeac0010    ; 06ca4: s_mov_b32 s44, s16
    dd 0xbe920022    ; 06ca8: s_mov_b32 s18, s34
    dd 0xbeaa000a    ; 06cac: s_mov_b32 s42, s10
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 06cb0: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 06cbc: v_nop
    dd 0xbfcb000a    ; 06cc0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c241c    ; 06cc4: tensor_load_to_lds s[28:31], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 06cd0: v_nop
    dd 0xbfcb000a    ; 06cd4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c242c    ; 06cd8: tensor_load_to_lds s[44:47], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 06ce4: v_nop
    dd 0xb7910900    ; 06ce8: s_addk_co_i32 s17, 0x900
    dd 0xa992ff22, 0x00000080    ; 06cec: s_add_nc_u64 s[18:19], s[34:35], 0x80
    dd 0xbf870499    ; 06cf4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff13, 0x01ffffff    ; 06cf8: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe93129f    ; 06d00: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 06d04: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 06d08: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 06d14: v_nop
    dd 0x8111ff18, 0x0000fd80    ; 06d18: s_add_co_i32 s17, s24, 0xfd80
    dd 0xa992ff1a, 0x00140080    ; 06d20: s_add_nc_u64 s[18:19], s[26:27], 0x140080
    dd 0xbf870499    ; 06d28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b04ff13, 0x01ffffff    ; 06d2c: s_and_b32 s4, s19, 0x1ffffff
    dd 0x8c13ff04, 0x80000000    ; 06d34: s_or_b32 s19, s4, 0x80000000
    dd 0xbfcb000a    ; 06d3c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2410    ; 06d40: tensor_load_to_lds s[16:19], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 06d4c: v_nop
    dd 0x8111ff18, 0x00010200    ; 06d50: s_add_co_i32 s17, s24, 0x10200
    dd 0xa992ff1a, 0x00140480    ; 06d58: s_add_nc_u64 s[18:19], s[26:27], 0x140480
    dd 0xbf870499    ; 06d60: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b04ff13, 0x01ffffff    ; 06d64: s_and_b32 s4, s19, 0x1ffffff
    dd 0x8c13ff04, 0x80000000    ; 06d6c: s_or_b32 s19, s4, 0x80000000
    dd 0xbfcb000a    ; 06d74: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2410    ; 06d78: tensor_load_to_lds s[16:19], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 06d84: v_nop
    dd 0xbfa0002d    ; 06d88: s_branch 45
    dd 0xbecf0080    ; 06d8c: s_mov_b32 s79, 0
    dd 0x84928244    ; 06d90: s_lshl_b64 s[18:19], s[68:69], 2
    dd 0x84188207    ; 06d94: s_lshl_b32 s24, s7, 2
    dd 0xbe900081    ; 06d98: s_mov_b32 s16, 1
    dd 0xbe8a00ff, 0x00010000    ; 06d9c: s_mov_b32 s10, 0x10000
    dd 0xbe8900ff, 0x00014000    ; 06da4: s_mov_b32 s9, 0x14000
    dd 0xbe880090    ; 06dac: s_mov_b32 s8, 16
    dd 0xbe8600ff, 0x00100000    ; 06db0: s_mov_b32 s6, 0x100000
    dd 0xbe8500ff, 0x00800000    ; 06db8: s_mov_b32 s5, 0x800000
    dd 0xbe8400ff, 0x07100000    ; 06dc0: s_mov_b32 s4, 0x7100000
    dd 0xaa9aff4e, 0x00005000    ; 06dc8: s_mul_u64 s[26:27], s[78:79], 0x5000
    dd 0xbe99004f    ; 06dd0: s_mov_b32 s25, s79
    dd 0xbe870005    ; 06dd4: s_mov_b32 s7, s5
    dd 0xbe8b004f    ; 06dd8: s_mov_b32 s11, s79
    dd 0xa99a1a46    ; 06ddc: s_add_nc_u64 s[26:27], s[70:71], s[26:27]
    dd 0xbf870499    ; 06de0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa992121a    ; 06de4: s_add_nc_u64 s[18:19], s[26:27], s[18:19]
    dd 0xa9981812    ; 06de8: s_add_nc_u64 s[24:25], s[18:19], s[24:25]
    dd 0xbf8704b9    ; 06dec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff19, 0x01ffffff    ; 06df0: s_and_b32 s19, s25, 0x1ffffff
    dd 0xbe920018    ; 06df8: s_mov_b32 s18, s24
    dd 0xbe93129f    ; 06dfc: s_bitset1_b32 s19, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 06e00: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 06e0c: v_nop
    dd 0xb7910900    ; 06e10: s_addk_co_i32 s17, 0x900
    dd 0xa992ff18, 0x00000080    ; 06e14: s_add_nc_u64 s[18:19], s[24:25], 0x80
    dd 0xbf870499    ; 06e1c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff13, 0x01ffffff    ; 06e20: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe93129f    ; 06e28: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 06e2c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 06e30: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 06e3c: v_nop
    dd 0xbed40030    ; 06e40: s_mov_b32 s84, s48
    dd 0xaa84ff4a, 0x00000060    ; 06e44: s_mul_u64 s[4:5], s[74:75], 0x60
    dd 0xbf040f15    ; 06e4c: s_cmp_lt_i32 s21, s15
    dd 0xa9820402    ; 06e50: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xf4008901, 0xf8000000    ; 06e54: s_load_b512 s[36:51], s[2:3], 0x0
    dd 0xf4006601, 0xf8000040    ; 06e5c: s_load_b256 s[24:31], s[2:3], 0x40
    dd 0xbfa10263    ; 06e64: s_cbranch_scc0 611
    dd 0xbf0c8114    ; 06e68: s_bitcmp0_b32 s20, 1
    dd 0xbfc70000    ; 06e6c: s_wait_kmcnt 0x0
    dd 0x984980c1    ; 06e70: s_cselect_b32 s73, -1, 0
    dd 0x8b027e17    ; 06e74: s_and_b32 s2, s23, exec_lo
    dd 0xbfa1028b    ; 06e78: s_cbranch_scc0 651
    dd 0xbfc00003    ; 06e7c: s_wait_loadcnt 0x3
    dd 0x36544cff, 0x0000ffff    ; 06e80: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 06e88: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 06e90: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 06e98: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 06ea4: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 06eac: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 06eb8: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 06ec0: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0xbfc00002    ; 06ecc: s_wait_loadcnt 0x2
    dd 0x365c44ff, 0x0000ffff    ; 06ed0: v_and_b32_e32 v46, 0xffff, v34
    dd 0xd4440005, 0x020244ff, 0x80010000    ; 06ed8: v_cmp_gt_i32_e64 s5, 0x80010000, v34
    dd 0x365e46ff, 0x0000ffff    ; 06ee4: v_and_b32_e32 v47, 0xffff, v35
    dd 0xd4440006, 0x020246ff, 0x80010000    ; 06eec: v_cmp_gt_i32_e64 s6, 0x80010000, v35
    dd 0x366048ff, 0x0000ffff    ; 06ef8: v_and_b32_e32 v48, 0xffff, v36
    dd 0xd4440007, 0x020248ff, 0x80010000    ; 06f00: v_cmp_gt_i32_e64 s7, 0x80010000, v36
    dd 0x36624aff, 0x0000ffff    ; 06f0c: v_and_b32_e32 v49, 0xffff, v37
    dd 0xd4440008, 0x02024aff, 0x80010000    ; 06f14: v_cmp_gt_i32_e64 s8, 0x80010000, v37
    dd 0xbfc00001    ; 06f20: s_wait_loadcnt 0x1
    dd 0x36643cff, 0x0000ffff    ; 06f24: v_and_b32_e32 v50, 0xffff, v30
    dd 0xd4440009, 0x02023cff, 0x80010000    ; 06f2c: v_cmp_gt_i32_e64 s9, 0x80010000, v30
    dd 0x36663eff, 0x0000ffff    ; 06f38: v_and_b32_e32 v51, 0xffff, v31
    dd 0xd444000a, 0x02023eff, 0x80010000    ; 06f40: v_cmp_gt_i32_e64 s10, 0x80010000, v31
    dd 0x366840ff, 0x0000ffff    ; 06f4c: v_and_b32_e32 v52, 0xffff, v32
    dd 0xd444000b, 0x020240ff, 0x80010000    ; 06f54: v_cmp_gt_i32_e64 s11, 0x80010000, v32
    dd 0x366a42ff, 0x0000ffff    ; 06f60: v_and_b32_e32 v53, 0xffff, v33
    dd 0xd444000c, 0x020242ff, 0x80010000    ; 06f68: v_cmp_gt_i32_e64 s12, 0x80010000, v33
    dd 0xbfc00000    ; 06f74: s_wait_loadcnt 0x0
    dd 0x366c34ff, 0x0000ffff    ; 06f78: v_and_b32_e32 v54, 0xffff, v26
    dd 0xd444000d, 0x020234ff, 0x80010000    ; 06f80: v_cmp_gt_i32_e64 s13, 0x80010000, v26
    dd 0x366e36ff, 0x0000ffff    ; 06f8c: v_and_b32_e32 v55, 0xffff, v27
    dd 0xd444000e, 0x020236ff, 0x80010000    ; 06f94: v_cmp_gt_i32_e64 s14, 0x80010000, v27
    dd 0xf4102580, 0xf8000000    ; 06fa0: s_load_b64 s[22:23], s[0:1], 0x0 nv
    dd 0x367038ff, 0x0000ffff    ; 06fa8: v_and_b32_e32 v56, 0xffff, v28
    dd 0xd444000f, 0x020238ff, 0x80010000    ; 06fb0: v_cmp_gt_i32_e64 s15, 0x80010000, v28
    dd 0x36723aff, 0x0000ffff    ; 06fbc: v_and_b32_e32 v57, 0xffff, v29
    dd 0xd4440010, 0x02023aff, 0x80010000    ; 06fc4: v_cmp_gt_i32_e64 s16, 0x80010000, v29
    dd 0xd44a0011, 0x020254ff, 0x00008000    ; 06fd0: v_cmp_eq_u32_e64 s17, 0x8000, v42
    dd 0xd44a0012, 0x020256ff, 0x00008000    ; 06fdc: v_cmp_eq_u32_e64 s18, 0x8000, v43
    dd 0xd44a0013, 0x020258ff, 0x00008000    ; 06fe8: v_cmp_eq_u32_e64 s19, 0x8000, v44
    dd 0xd44a0014, 0x02025aff, 0x00008000    ; 06ff4: v_cmp_eq_u32_e64 s20, 0x8000, v45
    dd 0xd44a0015, 0x02025cff, 0x00008000    ; 07000: v_cmp_eq_u32_e64 s21, 0x8000, v46
    dd 0x8c11116a    ; 0700c: s_or_b32 s17, vcc_lo, s17
    dd 0x8c021202    ; 07010: s_or_b32 s2, s2, s18
    dd 0x8c031303    ; 07014: s_or_b32 s3, s3, s19
    dd 0x8c041404    ; 07018: s_or_b32 s4, s4, s20
    dd 0x8c051505    ; 0701c: s_or_b32 s5, s5, s21
    dd 0x8c021102    ; 07020: s_or_b32 s2, s2, s17
    dd 0x7c945eff, 0x00008000    ; 07024: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c030203    ; 0702c: s_or_b32 s3, s3, s2
    dd 0xd44a0002, 0x020260ff, 0x00008000    ; 07030: v_cmp_eq_u32_e64 s2, 0x8000, v48
    dd 0x8c040304    ; 0703c: s_or_b32 s4, s4, s3
    dd 0xd44a0003, 0x020262ff, 0x00008000    ; 07040: v_cmp_eq_u32_e64 s3, 0x8000, v49
    dd 0x8c066a06    ; 0704c: s_or_b32 s6, s6, vcc_lo
    dd 0x7c9464ff, 0x00008000    ; 07050: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v50
    dd 0x8c020207    ; 07058: s_or_b32 s2, s7, s2
    dd 0x8c050506    ; 0705c: s_or_b32 s5, s6, s5
    dd 0x8c030308    ; 07060: s_or_b32 s3, s8, s3
    dd 0x8c020502    ; 07064: s_or_b32 s2, s2, s5
    dd 0x8c056a09    ; 07068: s_or_b32 s5, s9, vcc_lo
    dd 0x8c020203    ; 0706c: s_or_b32 s2, s3, s2
    dd 0x7c9466ff, 0x00008000    ; 07070: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c060402    ; 07078: s_or_b32 s6, s2, s4
    dd 0xd44a0002, 0x020268ff, 0x00008000    ; 0707c: v_cmp_eq_u32_e64 s2, 0x8000, v52
    dd 0xd44a0003, 0x02026aff, 0x00008000    ; 07088: v_cmp_eq_u32_e64 s3, 0x8000, v53
    dd 0xd44a0004, 0x02026cff, 0x00008000    ; 07094: v_cmp_eq_u32_e64 s4, 0x8000, v54
    dd 0x8c076a0a    ; 070a0: s_or_b32 s7, s10, vcc_lo
    dd 0x7c946eff, 0x00008000    ; 070a4: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v55
    dd 0x8c02020b    ; 070ac: s_or_b32 s2, s11, s2
    dd 0x8c03030c    ; 070b0: s_or_b32 s3, s12, s3
    dd 0x8c04040d    ; 070b4: s_or_b32 s4, s13, s4
    dd 0x8c050507    ; 070b8: s_or_b32 s5, s7, s5
    dd 0x8c076a0e    ; 070bc: s_or_b32 s7, s14, vcc_lo
    dd 0x8c020502    ; 070c0: s_or_b32 s2, s2, s5
    dd 0x8c070407    ; 070c4: s_or_b32 s7, s7, s4
    dd 0x8c020203    ; 070c8: s_or_b32 s2, s3, s2
    dd 0x7c9470ff, 0x00008000    ; 070cc: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v56
    dd 0x8c030602    ; 070d4: s_or_b32 s3, s2, s6
    dd 0xd44a0002, 0x020272ff, 0x00008000    ; 070d8: v_cmp_eq_u32_e64 s2, 0x8000, v57
    dd 0x8c066a0f    ; 070e4: s_or_b32 s6, s15, vcc_lo
    dd 0x8c020210    ; 070e8: s_or_b32 s2, s16, s2
    dd 0x8c060706    ; 070ec: s_or_b32 s6, s6, s7
    dd 0xbf870499    ; 070f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020602    ; 070f4: s_or_b32 s2, s2, s6
    dd 0x8f020302    ; 070f8: s_nor_b32 s2, s2, s3
    dd 0xbf870499    ; 070fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 07100: s_and_saveexec_b32 s3, s2
    dd 0x8d02037e    ; 07104: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5001b    ; 07108: s_cbranch_execz 27
    dd 0xbf850001    ; 0710c: s_clause 0x1
    dd 0xf4104100, 0xf8000008    ; 07110: s_load_b128 s[4:7], s[0:1], 0x8 nv
    dd 0xf4102200, 0xf8000018    ; 07118: s_load_b64 s[8:9], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 07120: s_wait_kmcnt 0x0
    dd 0x8c8afe16, 0x00000000, 0xfe000000    ; 07124: s_or_b64 s[10:11], s[22:23], 0xfe00000000000000
    dd 0xbe8c01ff, 0x00ffffff    ; 07130: s_mov_b64 s[12:13], 0xffffff
    dd 0xbe9201ff, 0x00ffffff    ; 07138: s_mov_b64 s[18:19], 0xffffff
    dd 0xbe9401ff, 0x00ffffff    ; 07140: s_mov_b64 s[20:21], 0xffffff
    dd 0xbea201ff, 0x00ffffff    ; 07148: s_mov_b64 s[34:35], 0xffffff
    dd 0xca100129, 0x2a2a0125    ; 07150: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 07158: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0x8c05ff05, 0xfe000000    ; 07160: s_or_b32 s5, s5, 0xfe000000
    dd 0x8c07ff07, 0xfe000000    ; 07168: s_or_b32 s7, s7, 0xfe000000
    dd 0x8c09ff09, 0xfe000000    ; 07170: s_or_b32 s9, s9, 0xfe000000
    dd 0xbecf2202    ; 07178: s_or_saveexec_b32 s79, s2
    dd 0x7e743a0a    ; 0717c: v_mov_b64_e32 v[58:59], s[10:11]
    dd 0x7e783a0c    ; 07180: v_mov_b64_e32 v[60:61], s[12:13]
    dd 0x7e6c3a04    ; 07184: v_mov_b64_e32 v[54:55], s[4:5]
    dd 0x7e703a12    ; 07188: v_mov_b64_e32 v[56:57], s[18:19]
    dd 0x7e643a06    ; 0718c: v_mov_b64_e32 v[50:51], s[6:7]
    dd 0x7e683a14    ; 07190: v_mov_b64_e32 v[52:53], s[20:21]
    dd 0x7e5c3a08    ; 07194: v_mov_b64_e32 v[46:47], s[8:9]
    dd 0x7e603a22    ; 07198: v_mov_b64_e32 v[48:49], s[34:35]
    dd 0x8d7e4f7e    ; 0719c: s_xor_b32 exec_lo, exec_lo, s79
    dd 0xbfa50367    ; 071a0: s_cbranch_execz 871
    dd 0xbf850001    ; 071a4: s_clause 0x1
    dd 0xf4104d00, 0xf8000008    ; 071a8: s_load_b128 s[52:55], s[0:1], 0x8 nv
    dd 0xf4102500, 0xf8000018    ; 071b0: s_load_b64 s[20:21], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 071b8: s_wait_kmcnt 0x0
    dd 0x8cb8fe16, 0x00000000, 0xfe000000    ; 071bc: s_or_b64 s[56:57], s[22:23], 0xfe00000000000000
    dd 0xbeba01ff, 0x00ffffff    ; 071c8: s_mov_b64 s[58:59], 0xffffff
    dd 0xbebe01ff, 0x00ffffff    ; 071d0: s_mov_b64 s[62:63], 0xffffff
    dd 0xbe9300ff, 0x00100000    ; 071d8: s_mov_b32 s19, 0x100000
    dd 0xbe920080    ; 071e0: s_mov_b32 s18, 0
    dd 0x8c3dff35, 0xfe000000    ; 071e4: s_or_b32 s61, s53, 0xfe000000
    dd 0x8c41ff37, 0xfe000000    ; 071ec: s_or_b32 s65, s55, 0xfe000000
    dd 0xbeb5003d    ; 071f4: s_mov_b32 s53, s61
    dd 0x8c15ff15, 0xfe000000    ; 071f8: s_or_b32 s21, s21, 0xfe000000
    dd 0xbeb70041    ; 07200: s_mov_b32 s55, s65
    dd 0xbfa00009    ; 07204: s_branch 9
    dd 0x8c7e027e    ; 07208: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 0720c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02177e    ; 07210: s_and_b32 s2, exec_lo, s23
    dd 0x91037e22    ; 07214: s_and_not1_b32 s3, s34, exec_lo
    dd 0x8b047e23    ; 07218: s_and_b32 s4, s35, exec_lo
    dd 0x8c121202    ; 0721c: s_or_b32 s18, s2, s18
    dd 0x8c220403    ; 07220: s_or_b32 s34, s3, s4
    dd 0x917e127e    ; 07224: s_and_not1_b32 exec_lo, exec_lo, s18
    dd 0xbfa5031c    ; 07228: s_cbranch_execz 796
    dd 0x36544cff, 0x0000ffff    ; 0722c: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 07234: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 0723c: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 07244: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 07250: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 07258: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 07264: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 0726c: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 07278: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 07284: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 07290: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 0729c: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 072a8: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 072ac: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 072b0: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 072b4: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 072b8: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 072bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 072c0: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 072c4: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 072c8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 072cc: s_and_saveexec_b32 s2, s3
    dd 0xbfa50004    ; 072d0: s_cbranch_execz 4
    dd 0xbf884f9f    ; 072d4: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c7026, 0x00000045    ; 072d8: buffer_load_b128 v[38:41], v69, s[56:59], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 072e4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 072e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365444ff, 0x0000ffff    ; 072ec: v_and_b32_e32 v42, 0xffff, v34
    dd 0x7c8844ff, 0x80010000    ; 072f4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v34
    dd 0x365646ff, 0x0000ffff    ; 072fc: v_and_b32_e32 v43, 0xffff, v35
    dd 0xd4440002, 0x020246ff, 0x80010000    ; 07304: v_cmp_gt_i32_e64 s2, 0x80010000, v35
    dd 0x365848ff, 0x0000ffff    ; 07310: v_and_b32_e32 v44, 0xffff, v36
    dd 0xd4440003, 0x020248ff, 0x80010000    ; 07318: v_cmp_gt_i32_e64 s3, 0x80010000, v36
    dd 0x365a4aff, 0x0000ffff    ; 07324: v_and_b32_e32 v45, 0xffff, v37
    dd 0xd4440004, 0x02024aff, 0x80010000    ; 0732c: v_cmp_gt_i32_e64 s4, 0x80010000, v37
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 07338: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 07344: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 07350: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 0735c: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 07368: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 0736c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07370: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07374: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 07378: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 0737c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07380: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 07384: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 07388: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 0738c: s_and_saveexec_b32 s2, s3
    dd 0xbfa50005    ; 07390: s_cbranch_execz 5
    dd 0xbebc0034    ; 07394: s_mov_b32 s60, s52
    dd 0xbf884f9f    ; 07398: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c7822, 0x00000045    ; 0739c: buffer_load_b128 v[34:37], v69, s[60:63], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 073a8: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 073ac: s_or_b32 exec_lo, exec_lo, s2
    dd 0x36543cff, 0x0000ffff    ; 073b0: v_and_b32_e32 v42, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 073b8: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x36563eff, 0x0000ffff    ; 073c0: v_and_b32_e32 v43, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 073c8: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365840ff, 0x0000ffff    ; 073d4: v_and_b32_e32 v44, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 073dc: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365a42ff, 0x0000ffff    ; 073e8: v_and_b32_e32 v45, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 073f0: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 073fc: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 07408: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 07414: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 07420: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 0742c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07430: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07434: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07438: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 0743c: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 07440: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07444: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 07448: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 0744c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 07450: s_and_saveexec_b32 s2, s3
    dd 0xbfa50007    ; 07454: s_cbranch_execz 7
    dd 0xbec00036    ; 07458: s_mov_b32 s64, s54
    dd 0xbec2003e    ; 0745c: s_mov_b32 s66, s62
    dd 0xbec3003f    ; 07460: s_mov_b32 s67, s63
    dd 0xbf884f9f    ; 07464: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c801e, 0x00000045    ; 07468: buffer_load_b128 v[30:33], v69, s[64:67], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 07474: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07478: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365434ff, 0x0000ffff    ; 0747c: v_and_b32_e32 v42, 0xffff, v26
    dd 0x7c8834ff, 0x80010000    ; 07484: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v26
    dd 0x365636ff, 0x0000ffff    ; 0748c: v_and_b32_e32 v43, 0xffff, v27
    dd 0xd4440002, 0x020236ff, 0x80010000    ; 07494: v_cmp_gt_i32_e64 s2, 0x80010000, v27
    dd 0x365838ff, 0x0000ffff    ; 074a0: v_and_b32_e32 v44, 0xffff, v28
    dd 0xbe960080    ; 074a8: s_mov_b32 s22, 0
    dd 0xd4440003, 0x020238ff, 0x80010000    ; 074ac: v_cmp_gt_i32_e64 s3, 0x80010000, v28
    dd 0x365a3aff, 0x0000ffff    ; 074b8: v_and_b32_e32 v45, 0xffff, v29
    dd 0xd4440004, 0x02023aff, 0x80010000    ; 074c0: v_cmp_gt_i32_e64 s4, 0x80010000, v29
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 074cc: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 074d8: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 074e4: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 074f0: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 074fc: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07500: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07504: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07508: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 0750c: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 07510: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07514: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 07518: s_or_b32 s2, s4, s2
    dd 0xbf870009    ; 0751c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe892002    ; 07520: s_and_saveexec_b32 s9, s2
    dd 0xbfa5002f    ; 07524: s_cbranch_execz 47
    dd 0xbe96003e    ; 07528: s_mov_b32 s22, s62
    dd 0xbe97003f    ; 0752c: s_mov_b32 s23, s63
    dd 0xbf884f9f    ; 07530: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c281a, 0x00000045    ; 07534: buffer_load_b128 v[26:29], v69, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 07540: s_wait_loadcnt 0x0
    dd 0x365434ff, 0x0000ffff    ; 07544: v_and_b32_e32 v42, 0xffff, v26
    dd 0x365636ff, 0x0000ffff    ; 0754c: v_and_b32_e32 v43, 0xffff, v27
    dd 0x365838ff, 0x0000ffff    ; 07554: v_and_b32_e32 v44, 0xffff, v28
    dd 0x365a3aff, 0x0000ffff    ; 0755c: v_and_b32_e32 v45, 0xffff, v29
    dd 0x7c8834ff, 0x80010000    ; 07564: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v26
    dd 0xd4440002, 0x020236ff, 0x80010000    ; 0756c: v_cmp_gt_i32_e64 s2, 0x80010000, v27
    dd 0xd4440003, 0x020238ff, 0x80010000    ; 07578: v_cmp_gt_i32_e64 s3, 0x80010000, v28
    dd 0xd4440004, 0x02023aff, 0x80010000    ; 07584: v_cmp_gt_i32_e64 s4, 0x80010000, v29
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 07590: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 0759c: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 075a8: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 075b4: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 075c0: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 075c4: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 075c8: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 075cc: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 075d0: s_or_b32 s2, s5, s2
    dd 0xbf870009    ; 075d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c020203    ; 075d8: s_or_b32 s2, s3, s2
    dd 0xbfc50000    ; 075dc: s_wait_xcnt 0x0
    dd 0x8c160204    ; 075e0: s_or_b32 s22, s4, s2
    dd 0x8c7e097e    ; 075e4: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbfc00000    ; 075e8: s_wait_loadcnt 0x0
    dd 0x36544cff, 0x0000ffff    ; 075ec: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 075f4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 075fc: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 07604: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 07610: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 07618: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 07624: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 0762c: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0x365c44ff, 0x0000ffff    ; 07638: v_and_b32_e32 v46, 0xffff, v34
    dd 0xd4440005, 0x020244ff, 0x80010000    ; 07640: v_cmp_gt_i32_e64 s5, 0x80010000, v34
    dd 0x365e46ff, 0x0000ffff    ; 0764c: v_and_b32_e32 v47, 0xffff, v35
    dd 0xbe9700c1    ; 07654: s_mov_b32 s23, -1
    dd 0xd4440006, 0x020246ff, 0x80010000    ; 07658: v_cmp_gt_i32_e64 s6, 0x80010000, v35
    dd 0x8c237e23    ; 07664: s_or_b32 s35, s35, exec_lo
    dd 0x366048ff, 0x0000ffff    ; 07668: v_and_b32_e32 v48, 0xffff, v36
    dd 0xd4440007, 0x020248ff, 0x80010000    ; 07670: v_cmp_gt_i32_e64 s7, 0x80010000, v36
    dd 0x36624aff, 0x0000ffff    ; 0767c: v_and_b32_e32 v49, 0xffff, v37
    dd 0xd4440008, 0x02024aff, 0x80010000    ; 07684: v_cmp_gt_i32_e64 s8, 0x80010000, v37
    dd 0x36643cff, 0x0000ffff    ; 07690: v_and_b32_e32 v50, 0xffff, v30
    dd 0xd4440009, 0x02023cff, 0x80010000    ; 07698: v_cmp_gt_i32_e64 s9, 0x80010000, v30
    dd 0x36663eff, 0x0000ffff    ; 076a4: v_and_b32_e32 v51, 0xffff, v31
    dd 0xd444000a, 0x02023eff, 0x80010000    ; 076ac: v_cmp_gt_i32_e64 s10, 0x80010000, v31
    dd 0x366840ff, 0x0000ffff    ; 076b8: v_and_b32_e32 v52, 0xffff, v32
    dd 0xd444000b, 0x020240ff, 0x80010000    ; 076c0: v_cmp_gt_i32_e64 s11, 0x80010000, v32
    dd 0x366a42ff, 0x0000ffff    ; 076cc: v_and_b32_e32 v53, 0xffff, v33
    dd 0xd444000c, 0x020242ff, 0x80010000    ; 076d4: v_cmp_gt_i32_e64 s12, 0x80010000, v33
    dd 0xd44a000d, 0x020254ff, 0x00008000    ; 076e0: v_cmp_eq_u32_e64 s13, 0x8000, v42
    dd 0xd44a000e, 0x020256ff, 0x00008000    ; 076ec: v_cmp_eq_u32_e64 s14, 0x8000, v43
    dd 0xd44a000f, 0x020258ff, 0x00008000    ; 076f8: v_cmp_eq_u32_e64 s15, 0x8000, v44
    dd 0xd44a0010, 0x02025aff, 0x00008000    ; 07704: v_cmp_eq_u32_e64 s16, 0x8000, v45
    dd 0xd44a0011, 0x02025cff, 0x00008000    ; 07710: v_cmp_eq_u32_e64 s17, 0x8000, v46
    dd 0x8c0d0d6a    ; 0771c: s_or_b32 s13, vcc_lo, s13
    dd 0x8c020e02    ; 07720: s_or_b32 s2, s2, s14
    dd 0x8c030f03    ; 07724: s_or_b32 s3, s3, s15
    dd 0x8c041004    ; 07728: s_or_b32 s4, s4, s16
    dd 0x8c051105    ; 0772c: s_or_b32 s5, s5, s17
    dd 0x8c020d02    ; 07730: s_or_b32 s2, s2, s13
    dd 0x7c945eff, 0x00008000    ; 07734: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c030203    ; 0773c: s_or_b32 s3, s3, s2
    dd 0xd44a0002, 0x020260ff, 0x00008000    ; 07740: v_cmp_eq_u32_e64 s2, 0x8000, v48
    dd 0x8c040304    ; 0774c: s_or_b32 s4, s4, s3
    dd 0xd44a0003, 0x020262ff, 0x00008000    ; 07750: v_cmp_eq_u32_e64 s3, 0x8000, v49
    dd 0x8c066a06    ; 0775c: s_or_b32 s6, s6, vcc_lo
    dd 0x7c9464ff, 0x00008000    ; 07760: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v50
    dd 0x8c020207    ; 07768: s_or_b32 s2, s7, s2
    dd 0x8c050506    ; 0776c: s_or_b32 s5, s6, s5
    dd 0x8c030308    ; 07770: s_or_b32 s3, s8, s3
    dd 0x8c020502    ; 07774: s_or_b32 s2, s2, s5
    dd 0x8c056a09    ; 07778: s_or_b32 s5, s9, vcc_lo
    dd 0x8c020203    ; 0777c: s_or_b32 s2, s3, s2
    dd 0x7c9466ff, 0x00008000    ; 07780: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c040204    ; 07788: s_or_b32 s4, s4, s2
    dd 0xd44a0002, 0x020268ff, 0x00008000    ; 0778c: v_cmp_eq_u32_e64 s2, 0x8000, v52
    dd 0xd44a0003, 0x02026aff, 0x00008000    ; 07798: v_cmp_eq_u32_e64 s3, 0x8000, v53
    dd 0x8c066a0a    ; 077a4: s_or_b32 s6, s10, vcc_lo
    dd 0x8c02020b    ; 077a8: s_or_b32 s2, s11, s2
    dd 0x8c03030c    ; 077ac: s_or_b32 s3, s12, s3
    dd 0x8c050506    ; 077b0: s_or_b32 s5, s6, s5
    dd 0xbf870499    ; 077b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020502    ; 077b8: s_or_b32 s2, s2, s5
    dd 0x8c020203    ; 077bc: s_or_b32 s2, s3, s2
    dd 0xbf870499    ; 077c0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020204    ; 077c4: s_or_b32 s2, s4, s2
    dd 0x8c031602    ; 077c8: s_or_b32 s3, s2, s22
    dd 0xbf870009    ; 077cc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 077d0: s_and_saveexec_b32 s2, s3
    dd 0xbfa5fe8c    ; 077d4: s_cbranch_execz 65164
    dd 0x8113c113    ; 077d8: s_add_co_i32 s19, s19, -1
    dd 0xbf870009    ; 077dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068013    ; 077e0: s_cmp_eq_u32 s19, 0
    dd 0x980380c1    ; 077e4: s_cselect_b32 s3, -1, 0
    dd 0x91237e23    ; 077e8: s_and_not1_b32 s35, s35, exec_lo
    dd 0x92177e03    ; 077ec: s_or_not1_b32 s23, s3, exec_lo
    dd 0xbfa0fe85    ; 077f0: s_branch 65157
    dd 0xbfc00003    ; 077f4: s_wait_loadcnt 0x3
    dd 0x30140281    ; 077f8: v_lshlrev_b32_e32 v10, 1, v1
    dd 0xbe840080    ; 077fc: s_mov_b32 s4, 0
    dd 0x32020281    ; 07800: v_lshrrev_b32_e32 v1, 1, v1
    dd 0x8b028652    ; 07804: s_and_b32 s2, s82, 6
    dd 0xbfc70000    ; 07808: s_wait_kmcnt 0x0
    dd 0xbfc00002    ; 0780c: s_wait_loadcnt 0x2
    dd 0xd635000e, 0x0429fe4e, 0x00001020    ; 07810: v_mad_u32 v14, s78, 0x1020, v10
    dd 0xbe850004    ; 0781c: s_mov_b32 s5, s4
    dd 0x7e1e0280    ; 07820: v_mov_b32_e32 v15, 0
    dd 0x84038252    ; 07824: s_lshl_b32 s3, s82, 2
    dd 0xbe860004    ; 07828: s_mov_b32 s6, s4
    dd 0x84028202    ; 0782c: s_lshl_b32 s2, s2, 2
    dd 0xbe870004    ; 07830: s_mov_b32 s7, s4
    dd 0xd60b0010, 0x00094901    ; 07834: v_mad_u32_u24 v16, v1, 36, s2
    dd 0x8c028403    ; 0783c: s_or_b32 s2, s3, 4
    dd 0x7e183a06    ; 07840: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 07844: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xd60b0001, 0x00094901    ; 07848: v_mad_u32_u24 v1, v1, 36, s2
    dd 0xbf881f9f    ; 07850: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c2400, 0x00000a0e    ; 07854: ds_store_b128 v14, v[10:13] offset:9216
    dd 0xdb7c2800, 0x00000a0e    ; 0785c: ds_store_b128 v14, v[10:13] offset:10240
    dd 0xdb7c2c00, 0x00000a0e    ; 07864: ds_store_b128 v14, v[10:13] offset:11264
    dd 0xdb7c3000, 0x00000a0e    ; 0786c: ds_store_b128 v14, v[10:13] offset:12288
    dd 0xbf880f9f    ; 07874: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000f01    ; 07878: ds_store_b32 v1, v15
    dd 0xd8380900, 0x000f0f10    ; 07880: ds_store_2addr_b32 v16, v15, v15 offset1:9
    dd 0xd8381209, 0x000f0f01    ; 07888: ds_store_2addr_b32 v1, v15, v15 offset0:9 offset1:18
    dd 0xd8381b12, 0x000f0f10    ; 07890: ds_store_2addr_b32 v16, v15, v15 offset0:18 offset1:27
    dd 0xd834006c, 0x00000f01    ; 07898: ds_store_b32 v1, v15 offset:108
    dd 0xbe8c0054    ; 078a0: s_mov_b32 s12, s84
    dd 0xbfa008f2    ; 078a4: s_branch 2290
    dd 0xbf02800e    ; 078a8: s_cmp_gt_i32 s14, 0
    dd 0x980280c1    ; 078ac: s_cselect_b32 s2, -1, 0
    dd 0x8b037e16    ; 078b0: s_and_b32 s3, s22, exec_lo
    dd 0xbfa10263    ; 078b4: s_cbranch_scc0 611
    dd 0x8b027e02    ; 078b8: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10294    ; 078bc: s_cbranch_scc0 660
    dd 0xf4102300, 0xf80000d0    ; 078c0: s_load_b64 s[12:13], s[0:1], 0xd0 nv
    dd 0xbfc00003    ; 078c8: s_wait_loadcnt 0x3
    dd 0xca100080, 0x2a280080    ; 078cc: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x26260080    ; 078d4: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xbfc00002    ; 078dc: s_wait_loadcnt 0x2
    dd 0x7e480280    ; 078e0: v_mov_b32_e32 v36, 0
    dd 0xbe950080    ; 078e4: s_mov_b32 s21, 0
    dd 0x7e4a0280    ; 078e8: v_mov_b32_e32 v37, 0
    dd 0xbe8a00ff, 0x00ffffff    ; 078ec: s_mov_b32 s10, 0xffffff
    dd 0x7e440280    ; 078f4: v_mov_b32_e32 v34, 0
    dd 0xbe9201ff, 0x00ffffff    ; 078f8: s_mov_b64 s[18:19], 0xffffff
    dd 0x7e460280    ; 07900: v_mov_b32_e32 v35, 0
    dd 0xbe940015    ; 07904: s_mov_b32 s20, s21
    dd 0xbfc00000    ; 07908: s_wait_loadcnt 0x0
    dd 0xca100081, 0x2b1a00ff, 0x80008000    ; 0790c: v_dual_mov_b32 v43, 1 :: v_dual_mov_b32 v26, 0x80008000
    dd 0xbf870001    ; 07918: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca100080, 0x281a011a    ; 0791c: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v27, v26
    dd 0xbfc70000    ; 07924: s_wait_kmcnt 0x0
    dd 0xbf10800c    ; 07928: s_cmp_eq_u64 s[12:13], 0
    dd 0x7e38031a    ; 0792c: v_mov_b32_e32 v28, v26
    dd 0x980f80c1    ; 07930: s_cselect_b32 s15, -1, 0
    dd 0x7e3a031a    ; 07934: v_mov_b32_e32 v29, v26
    dd 0x84828314    ; 07938: s_lshl_b64 s[2:3], s[20:21], 3
    dd 0xbe8b0015    ; 0793c: s_mov_b32 s11, s21
    dd 0xa9820200    ; 07940: s_add_nc_u64 s[2:3], s[0:1], s[2:3]
    dd 0xf4102081, 0xf8000000    ; 07944: s_load_b64 s[2:3], s[2:3], 0x0 nv
    dd 0xbfc70000    ; 0794c: s_wait_kmcnt 0x0
    dd 0x8c90fe02, 0x00000000, 0xfe000000    ; 07950: s_or_b64 s[16:17], s[2:3], 0xfe00000000000000
    dd 0xbf870009    ; 0795c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe880010    ; 07960: s_mov_b32 s8, s16
    dd 0xbe890011    ; 07964: s_mov_b32 s9, s17
    dd 0xbf880f9f    ; 07968: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c101e, 0x00000045    ; 0796c: buffer_load_b128 v[30:33], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 07978: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 0797c: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 07984: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 0798c: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 07994: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 079a0: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 079a8: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 079b4: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 079bc: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 079c8: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 079d4: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 079e0: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xbfc50000    ; 079ec: s_wait_xcnt 0x0
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 079f0: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 079fc: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07a00: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07a04: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07a08: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 07a0c: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 07a10: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07a14: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 07a18: s_or_b32 s2, s4, s2
    dd 0xbf870009    ; 07a1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe892002    ; 07a20: s_and_saveexec_b32 s9, s2
    dd 0xbfa60027    ; 07a24: s_cbranch_execnz 39
    dd 0x8c7e097e    ; 07a28: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88cf9f    ; 07a2c: s_wait_alu depctr_va_vdst(12)
    dd 0xc407407c, 0x408c201a, 0x00000045    ; 07a30: buffer_store_b128 v[26:29], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbe8200ff, 0xffff0000    ; 07a3c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 07a44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001e0002, 0x2d401e2c    ; 07a48: v_dual_lshlrev_b32 v44, 16, v30 :: v_dual_bitop2_b32 v45, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07a54: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001f0002, 0x1f401f1e    ; 07a5c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07a68: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 07a70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00200002, 0x2f40202e    ; 07a74: v_dual_lshlrev_b32 v46, 16, v32 :: v_dual_bitop2_b32 v47, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 07a80: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00210002, 0x21402120    ; 07a88: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xcc294026, 0x1a023d26    ; 07a94: v_pk_add_f32 v[38:39], v[38:39], v[30:31]
    dd 0xcc294028, 0x1a025928    ; 07a9c: v_pk_add_f32 v[40:41], v[40:41], v[44:45]
    dd 0xcc294024, 0x1a025d24    ; 07aa4: v_pk_add_f32 v[36:37], v[36:37], v[46:47]
    dd 0x81148114    ; 07aac: s_add_co_i32 s20, s20, 1
    dd 0xcc294022, 0x1a024122    ; 07ab0: v_pk_add_f32 v[34:35], v[34:35], v[32:33]
    dd 0xbf060e14    ; 07ab8: s_cmp_eq_u32 s20, s14
    dd 0xbfa1ff9e    ; 07abc: s_cbranch_scc0 65438
    dd 0xbfa0021d    ; 07ac0: s_branch 541
    dd 0xbe9600ff, 0x00100000    ; 07ac4: s_mov_b32 s22, 0x100000
    dd 0xbe8b0080    ; 07acc: s_mov_b32 s11, 0
    dd 0xbfa00019    ; 07ad0: s_branch 25
    dd 0x8c7e027e    ; 07ad4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07ad8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x92397e38    ; 07adc: s_or_not1_b32 s57, s56, exec_lo
    dd 0x92387e37    ; 07ae0: s_or_not1_b32 s56, s55, exec_lo
    dd 0x8c7e367e    ; 07ae4: s_or_b32 exec_lo, exec_lo, s54
    dd 0xbf870009    ; 07ae8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x92377e39    ; 07aec: s_or_not1_b32 s55, s57, exec_lo
    dd 0x92367e38    ; 07af0: s_or_not1_b32 s54, s56, exec_lo
    dd 0x8c7e357e    ; 07af4: s_or_b32 exec_lo, exec_lo, s53
    dd 0xbf870009    ; 07af8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x91027e23    ; 07afc: s_and_not1_b32 s2, s35, exec_lo
    dd 0x8b037e37    ; 07b00: s_and_b32 s3, s55, exec_lo
    dd 0x91047e22    ; 07b04: s_and_not1_b32 s4, s34, exec_lo
    dd 0x8b057e36    ; 07b08: s_and_b32 s5, s54, exec_lo
    dd 0x8c230302    ; 07b0c: s_or_b32 s35, s2, s3
    dd 0x8c220504    ; 07b10: s_or_b32 s34, s4, s5
    dd 0x8c7e347e    ; 07b14: s_or_b32 exec_lo, exec_lo, s52
    dd 0xbf870009    ; 07b18: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02227e    ; 07b1c: s_and_b32 s2, exec_lo, s34
    dd 0x91037e17    ; 07b20: s_and_not1_b32 s3, s23, exec_lo
    dd 0x8b047e23    ; 07b24: s_and_b32 s4, s35, exec_lo
    dd 0x8c0b0b02    ; 07b28: s_or_b32 s11, s2, s11
    dd 0x8c170403    ; 07b2c: s_or_b32 s23, s3, s4
    dd 0x917e0b7e    ; 07b30: s_and_not1_b32 exec_lo, exec_lo, s11
    dd 0xbfa500cb    ; 07b34: s_cbranch_execz 203
    dd 0x8c237e23    ; 07b38: s_or_b32 s35, s35, exec_lo
    dd 0x8c227e22    ; 07b3c: s_or_b32 s34, s34, exec_lo
    dd 0xbf884f9f    ; 07b40: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 07b44: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 07b50: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 07b54: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 07b5c: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 07b64: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 07b6c: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 07b78: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 07b80: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 07b8c: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 07b94: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 07ba0: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 07bac: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 07bb8: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 07bc4: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 07bd0: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07bd4: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07bd8: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07bdc: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 07be0: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 07be4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07be8: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 07bec: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 07bf0: s_wait_xcnt 0x0
    dd 0xbe832002    ; 07bf4: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 07bf8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d34037e    ; 07bfc: s_xor_b32 s52, exec_lo, s3
    dd 0xbfa5ffc4    ; 07c00: s_cbranch_execz 65476
    dd 0xbeb600c1    ; 07c04: s_mov_b32 s54, -1
    dd 0xbeb700c1    ; 07c08: s_mov_b32 s55, -1
    dd 0xbf884f9f    ; 07c0c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 07c10: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 07c1c: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 07c20: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 07c28: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 07c30: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 07c38: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 07c44: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 07c4c: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 07c58: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 07c60: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 07c6c: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 07c78: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 07c84: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 07c90: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 07c9c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07ca0: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07ca4: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07ca8: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 07cac: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 07cb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07cb4: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 07cb8: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 07cbc: s_wait_xcnt 0x0
    dd 0xbeb52002    ; 07cc0: s_and_saveexec_b32 s53, s2
    dd 0xbfa5ff8b    ; 07cc4: s_cbranch_execz 65419
    dd 0xbeb800c1    ; 07cc8: s_mov_b32 s56, -1
    dd 0xbeb900c1    ; 07ccc: s_mov_b32 s57, -1
    dd 0xbf884f9f    ; 07cd0: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 07cd4: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 07ce0: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 07ce4: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 07cec: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 07cf4: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 07cfc: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 07d08: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 07d10: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 07d1c: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 07d24: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 07d30: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 07d3c: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 07d48: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 07d54: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 07d60: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07d64: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07d68: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07d6c: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 07d70: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 07d74: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07d78: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 07d7c: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 07d80: s_wait_xcnt 0x0
    dd 0xbeb62002    ; 07d84: s_and_saveexec_b32 s54, s2
    dd 0xbfa5ff56    ; 07d88: s_cbranch_execz 65366
    dd 0xbf884f9f    ; 07d8c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 07d90: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 07d9c: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 07da0: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 07da8: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 07db0: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 07db8: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 07dc4: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 07dcc: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 07dd8: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 07de0: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 07dec: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 07df8: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 07e04: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 07e10: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 07e1c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 07e20: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 07e24: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 07e28: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 07e2c: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 07e30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 07e34: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 07e38: s_or_b32 s3, s4, s2
    dd 0xbfc50000    ; 07e3c: s_wait_xcnt 0x0
    dd 0xbe822003    ; 07e40: s_and_saveexec_b32 s2, s3
    dd 0xbfa5ff23    ; 07e44: s_cbranch_execz 65315
    dd 0x8116c416    ; 07e48: s_add_co_i32 s22, s22, -4
    dd 0xbf870009    ; 07e4c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068016    ; 07e50: s_cmp_eq_u32 s22, 0
    dd 0x980380c1    ; 07e54: s_cselect_b32 s3, -1, 0
    dd 0x8d38c17e    ; 07e58: s_xor_b32 s56, exec_lo, -1
    dd 0x92377e03    ; 07e5c: s_or_not1_b32 s55, s3, exec_lo
    dd 0xbfa0ff1c    ; 07e60: s_branch 65308
    dd 0x8c7e0b7e    ; 07e64: s_or_b32 exec_lo, exec_lo, s11
    dd 0x8d02c117    ; 07e68: s_xor_b32 s2, s23, -1
    dd 0xbf870499    ; 07e6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 07e70: s_and_saveexec_b32 s3, s2
    dd 0x8d02037e    ; 07e74: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa50005    ; 07e78: s_cbranch_execz 5
    dd 0x8b6a0f7e    ; 07e7c: s_and_b32 vcc_lo, exec_lo, s15
    dd 0xbfa40003    ; 07e80: s_cbranch_vccnz 3
    dd 0xee06800c, 0x158c0000, 0x0000002a    ; 07e84: global_store_b32 v42, v43, s[12:13] scope:SCOPE_SYS
    dd 0xbfc50000    ; 07e90: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 07e94: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfa0fee3    ; 07e98: s_branch 65251
    dd 0x8c7e127e    ; 07e9c: s_or_b32 exec_lo, exec_lo, s18
    dd 0x8d02c122    ; 07ea0: s_xor_b32 s2, s34, -1
    dd 0xbf870499    ; 07ea4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 07ea8: s_and_saveexec_b32 s3, s2
    dd 0x8d04037e    ; 07eac: s_xor_b32 s4, exec_lo, s3
    dd 0xbfa5000f    ; 07eb0: s_cbranch_execz 15
    dd 0xf4102080, 0xf80000d0    ; 07eb4: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xca100129, 0x2a2a0125    ; 07ebc: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 07ec4: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0xbfc70000    ; 07ecc: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 07ed0: s_cmp_eq_u64 s[2:3], 0
    dd 0xbfa20006    ; 07ed4: s_cbranch_scc1 6
    dd 0xca100080, 0x2e2e0081    ; 07ed8: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 1
    dd 0xbf880f9f    ; 07ee0: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x178c0000, 0x0000002e    ; 07ee4: global_store_b32 v46, v47, s[2:3] scope:SCOPE_SYS
    dd 0xbfc50000    ; 07ef0: s_wait_xcnt 0x0
    dd 0xbe823004    ; 07ef4: s_and_not1_saveexec_b32 s2, s4
    dd 0xca100129, 0x2a2a0125    ; 07ef8: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 07f00: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0x8c7e027e    ; 07f08: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e783aff, 0x00ffffff    ; 07f0c: v_mov_b64_e32 v[60:61], 0xffffff
    dd 0x7e743a38    ; 07f14: v_mov_b64_e32 v[58:59], s[56:57]
    dd 0x7e703aff, 0x00ffffff    ; 07f18: v_mov_b64_e32 v[56:57], 0xffffff
    dd 0x7e6c3a34    ; 07f20: v_mov_b64_e32 v[54:55], s[52:53]
    dd 0x7e683aff, 0x00ffffff    ; 07f24: v_mov_b64_e32 v[52:53], 0xffffff
    dd 0x7e643a36    ; 07f2c: v_mov_b64_e32 v[50:51], s[54:55]
    dd 0x7e603aff, 0x00ffffff    ; 07f30: v_mov_b64_e32 v[48:49], 0xffffff
    dd 0xbf88ff83    ; 07f38: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e5c3a14    ; 07f3c: v_mov_b64_e32 v[46:47], s[20:21]
    dd 0x8c7e4f7e    ; 07f40: s_or_b32 exec_lo, exec_lo, s79
    dd 0xbe8400ff, 0x80008000    ; 07f44: s_mov_b32 s4, 0x80008000
    dd 0xbe82007e    ; 07f4c: s_mov_b32 s2, exec_lo
    dd 0xbe850004    ; 07f50: s_mov_b32 s5, s4
    dd 0xbe860004    ; 07f54: s_mov_b32 s6, s4
    dd 0xbe870004    ; 07f58: s_mov_b32 s7, s4
    dd 0xbe830002    ; 07f5c: s_mov_b32 s3, s2
    dd 0x7e803a06    ; 07f60: v_mov_b64_e32 v[64:65], s[6:7]
    dd 0x7e7c3a04    ; 07f64: v_mov_b64_e32 v[62:63], s[4:5]
    dd 0x7e10053a    ; 07f68: v_readfirstlane_b32 s8, v58
    dd 0x7e12053b    ; 07f6c: v_readfirstlane_b32 s9, v59
    dd 0x7e14053c    ; 07f70: v_readfirstlane_b32 s10, v60
    dd 0x7e16053d    ; 07f74: v_readfirstlane_b32 s11, v61
    dd 0xbf870113    ; 07f78: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db47408    ; 07f7c: v_cmpx_eq_u64_e32 s[8:9], v[58:59]
    dd 0x7db4780a    ; 07f80: v_cmpx_eq_u64_e32 s[10:11], v[60:61]
    dd 0xbf880f9f    ; 07f84: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c103e, 0x00000045    ; 07f88: buffer_store_b128 v[62:65], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 07f94: s_wait_xcnt 0x0
    dd 0xbe833603    ; 07f98: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 07f9c: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 07fa0: s_mov_b32 exec_lo, s2
    dd 0x7e783a06    ; 07fa4: v_mov_b64_e32 v[60:61], s[6:7]
    dd 0x7e743a04    ; 07fa8: v_mov_b64_e32 v[58:59], s[4:5]
    dd 0xbe82007e    ; 07fac: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 07fb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 07fb4: s_mov_b32 s3, s2
    dd 0x7e100536    ; 07fb8: v_readfirstlane_b32 s8, v54
    dd 0x7e120537    ; 07fbc: v_readfirstlane_b32 s9, v55
    dd 0x7e140538    ; 07fc0: v_readfirstlane_b32 s10, v56
    dd 0x7e160539    ; 07fc4: v_readfirstlane_b32 s11, v57
    dd 0xbf870113    ; 07fc8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db46c08    ; 07fcc: v_cmpx_eq_u64_e32 s[8:9], v[54:55]
    dd 0x7db4700a    ; 07fd0: v_cmpx_eq_u64_e32 s[10:11], v[56:57]
    dd 0xbf880f9f    ; 07fd4: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c103a, 0x00000045    ; 07fd8: buffer_store_b128 v[58:61], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 07fe4: s_wait_xcnt 0x0
    dd 0xbe833603    ; 07fe8: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 07fec: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 07ff0: s_mov_b32 exec_lo, s2
    dd 0x7e703a06    ; 07ff4: v_mov_b64_e32 v[56:57], s[6:7]
    dd 0x7e6c3a04    ; 07ff8: v_mov_b64_e32 v[54:55], s[4:5]
    dd 0xbe82007e    ; 07ffc: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 08000: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 08004: s_mov_b32 s3, s2
    dd 0x7e100532    ; 08008: v_readfirstlane_b32 s8, v50
    dd 0x7e120533    ; 0800c: v_readfirstlane_b32 s9, v51
    dd 0x7e140534    ; 08010: v_readfirstlane_b32 s10, v52
    dd 0x7e160535    ; 08014: v_readfirstlane_b32 s11, v53
    dd 0xbf870113    ; 08018: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db46408    ; 0801c: v_cmpx_eq_u64_e32 s[8:9], v[50:51]
    dd 0x7db4680a    ; 08020: v_cmpx_eq_u64_e32 s[10:11], v[52:53]
    dd 0xbf880f9f    ; 08024: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c1036, 0x00000045    ; 08028: buffer_store_b128 v[54:57], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 08034: s_wait_xcnt 0x0
    dd 0xbe833603    ; 08038: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 0803c: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 08040: s_mov_b32 exec_lo, s2
    dd 0x7e683a06    ; 08044: v_mov_b64_e32 v[52:53], s[6:7]
    dd 0x7e643a04    ; 08048: v_mov_b64_e32 v[50:51], s[4:5]
    dd 0xbe82007e    ; 0804c: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 08050: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 08054: s_mov_b32 s3, s2
    dd 0x7e08052e    ; 08058: v_readfirstlane_b32 s4, v46
    dd 0x7e0a052f    ; 0805c: v_readfirstlane_b32 s5, v47
    dd 0x7e0c0530    ; 08060: v_readfirstlane_b32 s6, v48
    dd 0x7e0e0531    ; 08064: v_readfirstlane_b32 s7, v49
    dd 0xbf870113    ; 08068: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db45c04    ; 0806c: v_cmpx_eq_u64_e32 s[4:5], v[46:47]
    dd 0x7db46006    ; 08070: v_cmpx_eq_u64_e32 s[6:7], v[48:49]
    dd 0xbf880f9f    ; 08074: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c0832, 0x00000045    ; 08078: buffer_store_b128 v[50:53], v69, s[4:7], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 08084: s_wait_xcnt 0x0
    dd 0xbe833603    ; 08088: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 0808c: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 08090: s_mov_b32 exec_lo, s2
    dd 0xbe8200ff, 0xffff0000    ; 08094: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0809c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00260002, 0x2f40262e    ; 080a0: v_dual_lshlrev_b32 v46, 16, v38 :: v_dual_bitop2_b32 v47, s2, v38 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 080ac: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00270002, 0x27402726    ; 080b4: v_dual_lshlrev_b32 v38, 16, v39 :: v_dual_bitop2_b32 v39, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 080c0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 080c8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00280002, 0x31402830    ; 080cc: v_dual_lshlrev_b32 v48, 16, v40 :: v_dual_bitop2_b32 v49, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 080d8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x29402228    ; 080e0: v_dual_lshlrev_b32 v40, 16, v34 :: v_dual_bitop2_b32 v41, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 080ec: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 080f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 080f8: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 08104: s_mov_b32 s2, 0xffff0000
    dd 0xbf88ff83    ; 0810c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452090, 0x00240002, 0x33402432    ; 08110: v_dual_lshlrev_b32 v50, 16, v36 :: v_dual_bitop2_b32 v51, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0811c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001e0002, 0x25401e24    ; 08124: v_dual_lshlrev_b32 v36, 16, v30 :: v_dual_bitop2_b32 v37, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 08130: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 08138: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0002, 0x1f401f1e    ; 0813c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 08148: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00200002, 0x35402034    ; 08150: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0815c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 08164: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001a0002, 0x21401a20    ; 08168: v_dual_lshlrev_b32 v32, 16, v26 :: v_dual_bitop2_b32 v33, s2, v26 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 08174: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001b0002, 0x1b401b1a    ; 0817c: v_dual_lshlrev_b32 v26, 16, v27 :: v_dual_bitop2_b32 v27, s2, v27 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 08188: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 08190: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x001c0002, 0x37401c36    ; 08194: v_dual_lshlrev_b32 v54, 16, v28 :: v_dual_bitop2_b32 v55, s2, v28 bitop3:0x40
    dd 0xcc3d1038, 0x1a01e52a    ; 081a0: v_fma_mix_f32_bf16 v56, v42, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1a01e52a    ; 081a8: v_fma_mix_f32_bf16 v42, v42, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x0a01012e    ; 081b0: v_pk_add_f32 v[28:29], v[46:47], 0 op_sel_hi:[1,0]
    dd 0xcc294026, 0x0a010126    ; 081b8: v_pk_add_f32 v[38:39], v[38:39], 0 op_sel_hi:[1,0]
    dd 0xcc29402e, 0x0a010130    ; 081c0: v_pk_add_f32 v[46:47], v[48:49], 0 op_sel_hi:[1,0]
    dd 0xcc3d1030, 0x1ce1e52b    ; 081c8: v_fma_mix_f32_bf16 v48, v43, 1.0, v56 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e52b    ; 081d0: v_fma_mix_f32_bf16 v42, v43, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x1a02511c    ; 081d8: v_pk_add_f32 v[28:29], v[28:29], v[40:41]
    dd 0xcc294022, 0x1a024526    ; 081e0: v_pk_add_f32 v[34:35], v[38:39], v[34:35]
    dd 0xcc294026, 0x1a02652e    ; 081e8: v_pk_add_f32 v[38:39], v[46:47], v[50:51]
    dd 0xcc3d1028, 0x1cc1e52c    ; 081f0: v_fma_mix_f32_bf16 v40, v44, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1829, 0x1ca9e52c    ; 081f8: v_fma_mix_f32_bf16 v41, v44, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x1a02491c    ; 08200: v_pk_add_f32 v[28:29], v[28:29], v[36:37]
    dd 0xcc29401e, 0x1a023d22    ; 08208: v_pk_add_f32 v[30:31], v[34:35], v[30:31]
    dd 0xcc294024, 0x1a026926    ; 08210: v_pk_add_f32 v[36:37], v[38:39], v[52:53]
    dd 0xcc3d1022, 0x1ca1e52d    ; 08218: v_fma_mix_f32_bf16 v34, v45, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1823, 0x1ca5e52d    ; 08220: v_fma_mix_f32_bf16 v35, v45, 1.0, v41 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc294028, 0x1a02411c    ; 08228: v_pk_add_f32 v[40:41], v[28:29], v[32:33]
    dd 0xcc294026, 0x1a02351e    ; 08230: v_pk_add_f32 v[38:39], v[30:31], v[26:27]
    dd 0xcc294024, 0x1a026d24    ; 08238: v_pk_add_f32 v[36:37], v[36:37], v[54:55]
    dd 0xbfa0003d    ; 08240: s_branch 61
    dd 0x8b020249    ; 08244: s_and_b32 s2, s73, s2
    dd 0xbf870009    ; 08248: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 0824c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa1002f    ; 08250: s_cbranch_scc0 47
    dd 0xbe820100    ; 08254: s_mov_b64 s[2:3], s[0:1]
    dd 0xaa844a0c    ; 08258: s_mul_u64 s[4:5], s[12:13], s[74:75]
    dd 0x7e560280    ; 0825c: v_mov_b32_e32 v43, 0
    dd 0x84848204    ; 08260: s_lshl_b64 s[4:5], s[4:5], 2
    dd 0xbfc00003    ; 08264: s_wait_loadcnt 0x3
    dd 0xbf870001    ; 08268: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca10012b, 0x2828012b    ; 0826c: v_dual_mov_b32 v40, v43 :: v_dual_mov_b32 v41, v43
    dd 0xca10012b, 0x2626012b    ; 08274: v_dual_mov_b32 v38, v43 :: v_dual_mov_b32 v39, v43
    dd 0xbfc00002    ; 0827c: s_wait_loadcnt 0x2
    dd 0xca10012b, 0x2424012b    ; 08280: v_dual_mov_b32 v36, v43 :: v_dual_mov_b32 v37, v43
    dd 0xca10012b, 0x2222012b    ; 08288: v_dual_mov_b32 v34, v43 :: v_dual_mov_b32 v35, v43
    dd 0xf4102181, 0xf8000000    ; 08290: s_load_b64 s[6:7], s[2:3], 0x0 nv
    dd 0x810ec10e    ; 08298: s_add_co_i32 s14, s14, -1
    dd 0xbfc50000    ; 0829c: s_wait_xcnt 0x0
    dd 0xa9828802    ; 082a0: s_add_nc_u64 s[2:3], s[2:3], 8
    dd 0xbf07800e    ; 082a4: s_cmp_lg_u32 s14, 0
    dd 0xbfc70000    ; 082a8: s_wait_kmcnt 0x0
    dd 0xa9860406    ; 082ac: s_add_nc_u64 s[6:7], s[6:7], s[4:5]
    dd 0xbf88ff83    ; 082b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd652002c, 0x0019052a    ; 082b4: v_lshl_add_u64 v[44:45], v[42:43], 2, s[6:7]
    dd 0xbfc00000    ; 082bc: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 082c0: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 082c4: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000002c    ; 082c8: global_load_b128 v[26:29], v[44:45], off
    dd 0xee05c07c, 0x0000001e, 0x0000102c    ; 082d4: global_load_b128 v[30:33], v[44:45], off offset:16
    dd 0xbfc00001    ; 082e0: s_wait_loadcnt 0x1
    dd 0xcc294026, 0x1a023926    ; 082e4: v_pk_add_f32 v[38:39], v[38:39], v[28:29]
    dd 0xbfc00000    ; 082ec: s_wait_loadcnt 0x0
    dd 0xcc294022, 0x1a024122    ; 082f0: v_pk_add_f32 v[34:35], v[34:35], v[32:33]
    dd 0xcc294024, 0x1a023d24    ; 082f8: v_pk_add_f32 v[36:37], v[36:37], v[30:31]
    dd 0xcc294028, 0x1a023528    ; 08300: v_pk_add_f32 v[40:41], v[40:41], v[26:27]
    dd 0xbfa2ffe1    ; 08308: s_cbranch_scc1 65505
    dd 0xbfa0000a    ; 0830c: s_branch 10
    dd 0xbfc00003    ; 08310: s_wait_loadcnt 0x3
    dd 0xca100080, 0x28280080    ; 08314: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x26260080    ; 0831c: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xbfc00002    ; 08324: s_wait_loadcnt 0x2
    dd 0xca100080, 0x24240080    ; 08328: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xca100080, 0x22220080    ; 08330: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xbfc00000    ; 08338: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 0833c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610001c, 0x02052128    ; 08340: v_bfe_u32 v28, v40, 16, 1
    dd 0x30362c90    ; 08348: v_lshlrev_b32_e32 v27, 16, v22
    dd 0x30342490    ; 0834c: v_lshlrev_b32_e32 v26, 16, v18
    dd 0x303e1c90    ; 08350: v_lshlrev_b32_e32 v31, 16, v14
    dd 0x303c1490    ; 08354: v_lshlrev_b32_e32 v30, 16, v10
    dd 0xd655001c, 0x03fe3928, 0x00007fff    ; 08358: v_add3_u32 v28, v40, v28, 0x7fff
    dd 0x8b027e49    ; 08364: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 08368: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 08370: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf21211e, 0x00000002, 0x2e401c28    ; 08374: v_dual_mov_b32 v40, v30 :: v_dual_bitop2_b32 v46, s2, v28 bitop3:0x40
    dd 0xbfa10015    ; 08380: s_cbranch_scc0 21
    dd 0xc8c63c2c, 0x1c1c3e30    ; 08384: v_dual_mul_f32 v28, s44, v30 :: v_dual_mul_f32 v29, s48, v31
    dd 0xc8c63418, 0x2020361c    ; 0838c: v_dual_mul_f32 v32, s24, v26 :: v_dual_mul_f32 v33, s28, v27
    dd 0xbf870092    ; 08394: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x002e011c, 0x1c001d28    ; 08398: v_dual_mul_f32 v40, s40, v46 :: v_dual_add_f32 v28, v28, v29
    dd 0x06383920    ; 083a4: v_add_f32_e32 v28, v32, v28
    dd 0xbf870091    ; 083a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06383921    ; 083ac: v_add_f32_e32 v28, v33, v28
    dd 0x0638511c    ; 083b0: v_add_f32_e32 v28, v28, v40
    dd 0xbf870091    ; 083b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610001d, 0x0205211c    ; 083b8: v_bfe_u32 v29, v28, 16, 1
    dd 0xd655001c, 0x03fe3b1c, 0x00007fff    ; 083c0: v_add3_u32 v28, v28, v29, 0x7fff
    dd 0xbf870001    ; 083cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365038ff, 0xffff0000    ; 083d0: v_and_b32_e32 v40, 0xffff0000, v28
    dd 0xd610002a, 0x02052129    ; 083d8: v_bfe_u32 v42, v41, 16, 1
    dd 0x363a2cff, 0xffff0000    ; 083e0: v_and_b32_e32 v29, 0xffff0000, v22
    dd 0x363824ff, 0xffff0000    ; 083e8: v_and_b32_e32 v28, 0xffff0000, v18
    dd 0x36421cff, 0xffff0000    ; 083f0: v_and_b32_e32 v33, 0xffff0000, v14
    dd 0x364014ff, 0xffff0000    ; 083f8: v_and_b32_e32 v32, 0xffff0000, v10
    dd 0xd655000a, 0x03fe5529, 0x00007fff    ; 08400: v_add3_u32 v10, v41, v42, 0x7fff
    dd 0x8b027e49    ; 0840c: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 08410: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 08418: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x0a400a29    ; 0841c: v_dual_mov_b32 v41, v32 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbfa20044    ; 08428: s_cbranch_scc1 68
    dd 0x8b027e49    ; 0842c: s_and_b32 s2, s73, exec_lo
    dd 0x7e54031f    ; 08430: v_mov_b32_e32 v42, v31
    dd 0xbfa20059    ; 08434: s_cbranch_scc1 89
    dd 0x8b027e49    ; 08438: s_and_b32 s2, s73, exec_lo
    dd 0x7e560321    ; 0843c: v_mov_b32_e32 v43, v33
    dd 0xbfa2006f    ; 08440: s_cbranch_scc1 111
    dd 0x8b027e49    ; 08444: s_and_b32 s2, s73, exec_lo
    dd 0x7e58031a    ; 08448: v_mov_b32_e32 v44, v26
    dd 0xbfa20084    ; 0844c: s_cbranch_scc1 132
    dd 0x8b027e49    ; 08450: s_and_b32 s2, s73, exec_lo
    dd 0x7e5a031c    ; 08454: v_mov_b32_e32 v45, v28
    dd 0xbfa2009a    ; 08458: s_cbranch_scc1 154
    dd 0x8b027e49    ; 0845c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200af    ; 08460: s_cbranch_scc1 175
    dd 0x8b027e49    ; 08464: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c9    ; 08468: s_cbranch_scc1 201
    dd 0x8b027e51    ; 0846c: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100e3    ; 08470: s_cbranch_scc0 227
    dd 0xcf0c3024, 0x00280025, 0x0a002a06    ; 08474: v_dual_mul_f32 v6, s36, v40 :: v_dual_mul_f32 v10, s37, v42
    dd 0xcf0c3026, 0x002c0027, 0x12001b0e    ; 08480: v_dual_mul_f32 v14, s38, v44 :: v_dual_mul_f32 v18, s39, v27
    dd 0xcf0c3024, 0x00290025, 0x1a002b16    ; 0848c: v_dual_mul_f32 v22, s36, v41 :: v_dual_mul_f32 v26, s37, v43
    dd 0x10385a26    ; 08498: v_mul_f32_e32 v28, s38, v45
    dd 0xbf870194    ; 0849c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf0c4027, 0x001d0106, 0x06000a1e    ; 084a0: v_dual_mul_f32 v30, s39, v29 :: v_dual_add_f32 v6, v6, v10
    dd 0x06143516    ; 084ac: v_add_f32_e32 v10, v22, v26
    dd 0xbf870112    ; 084b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060c1d06    ; 084b4: v_add_f32_e32 v6, v6, v14
    dd 0x0614390a    ; 084b8: v_add_f32_e32 v10, v10, v28
    dd 0xbf870112    ; 084bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060c2506    ; 084c0: v_add_f32_e32 v6, v6, v18
    dd 0x06143d0a    ; 084c4: v_add_f32_e32 v10, v10, v30
    dd 0xbf870112    ; 084c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x321c0c90    ; 084cc: v_lshrrev_b32_e32 v14, 16, v6
    dd 0x32241490    ; 084d0: v_lshrrev_b32_e32 v18, 16, v10
    dd 0xbf870112    ; 084d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361c1c81    ; 084d8: v_and_b32_e32 v14, 1, v14
    dd 0x36242481    ; 084dc: v_and_b32_e32 v18, 1, v18
    dd 0xbf870112    ; 084e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550006, 0x03fe1d06, 0x00007fff    ; 084e4: v_add3_u32 v6, v6, v14, 0x7fff
    dd 0xd655000a, 0x03fe250a, 0x00007fff    ; 084f0: v_add3_u32 v10, v10, v18, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 084fc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 08504: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060002, 0x1e40060e    ; 08508: v_dual_lshrrev_b32 v14, 16, v6 :: v_dual_bitop2_b32 v30, s2, v6 bitop3:0x40
    dd 0xbf870092    ; 08514: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e14ff, 0xffff0000    ; 08518: v_and_b32_e32 v31, 0xffff0000, v10
    dd 0xcc284020, 0x1a023d1e    ; 08520: v_pk_mul_f32 v[32:33], v[30:31], v[30:31]
    dd 0xbf870001    ; 08528: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x0021011f, 0x06540e0a    ; 0852c: v_dual_add_f32 v10, v32, v33 :: v_dual_bitop2_b32 v6, v31, v14 bitop3:0x54
    dd 0xbfa000b2    ; 08538: s_branch 178
    dd 0xcf0c302c, 0x00200030, 0x1200210e    ; 0853c: v_dual_mul_f32 v14, s44, v32 :: v_dual_mul_f32 v18, s48, v33
    dd 0xc8c63818, 0x16283a1c    ; 08548: v_dual_mul_f32 v22, s24, v28 :: v_dual_mul_f32 v41, s28, v29
    dd 0xbf870193    ; 08550: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10541428    ; 08554: v_mul_f32_e32 v42, s40, v10
    dd 0x061c250e    ; 08558: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 0855c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d16    ; 08560: v_add_f32_e32 v14, v22, v14
    dd 0x061c1d29    ; 08564: v_add_f32_e32 v14, v41, v14
    dd 0xbf870091    ; 08568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c550e    ; 0856c: v_add_f32_e32 v14, v14, v42
    dd 0xd6100012, 0x0205210e    ; 08570: v_bfe_u32 v18, v14, 16, 1
    dd 0xbf870091    ; 08578: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 0857c: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0x36521cff, 0xffff0000    ; 08588: v_and_b32_e32 v41, 0xffff0000, v14
    dd 0x8b027e49    ; 08590: s_and_b32 s2, s73, exec_lo
    dd 0x7e54031f    ; 08594: v_mov_b32_e32 v42, v31
    dd 0xbfa1ffa7    ; 08598: s_cbranch_scc0 65447
    dd 0xcf0c302d, 0x001e0031, 0x12001f0e    ; 0859c: v_dual_mul_f32 v14, s45, v30 :: v_dual_mul_f32 v18, s49, v31
    dd 0xcf0c3019, 0x001a001d, 0x2a001b16    ; 085a8: v_dual_mul_f32 v22, s25, v26 :: v_dual_mul_f32 v42, s29, v27
    dd 0x10565c29    ; 085b4: v_mul_f32_e32 v43, s41, v46
    dd 0xbf870093    ; 085b8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 085bc: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 085c0: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 085c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2a    ; 085c8: v_add_f32_e32 v14, v42, v14
    dd 0x061c570e    ; 085cc: v_add_f32_e32 v14, v14, v43
    dd 0xbf870091    ; 085d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 085d4: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 085dc: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 085e8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36541cff, 0xffff0000    ; 085ec: v_and_b32_e32 v42, 0xffff0000, v14
    dd 0x8b027e49    ; 085f4: s_and_b32 s2, s73, exec_lo
    dd 0x7e560321    ; 085f8: v_mov_b32_e32 v43, v33
    dd 0xbfa1ff91    ; 085fc: s_cbranch_scc0 65425
    dd 0xcf0c302d, 0x00200031, 0x1200210e    ; 08600: v_dual_mul_f32 v14, s45, v32 :: v_dual_mul_f32 v18, s49, v33
    dd 0xc8c63819, 0x162a3a1d    ; 0860c: v_dual_mul_f32 v22, s25, v28 :: v_dual_mul_f32 v43, s29, v29
    dd 0x10581429    ; 08614: v_mul_f32_e32 v44, s41, v10
    dd 0xbf870093    ; 08618: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 0861c: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 08620: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 08624: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2b    ; 08628: v_add_f32_e32 v14, v43, v14
    dd 0x061c590e    ; 0862c: v_add_f32_e32 v14, v14, v44
    dd 0xbf870091    ; 08630: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 08634: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 0863c: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 08648: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36561cff, 0xffff0000    ; 0864c: v_and_b32_e32 v43, 0xffff0000, v14
    dd 0x8b027e49    ; 08654: s_and_b32 s2, s73, exec_lo
    dd 0x7e58031a    ; 08658: v_mov_b32_e32 v44, v26
    dd 0xbfa1ff7c    ; 0865c: s_cbranch_scc0 65404
    dd 0xcf0c302e, 0x001e0032, 0x12001f0e    ; 08660: v_dual_mul_f32 v14, s46, v30 :: v_dual_mul_f32 v18, s50, v31
    dd 0xcf0c301a, 0x001a001e, 0x2c001b16    ; 0866c: v_dual_mul_f32 v22, s26, v26 :: v_dual_mul_f32 v44, s30, v27
    dd 0x105a5c2a    ; 08678: v_mul_f32_e32 v45, s42, v46
    dd 0xbf870093    ; 0867c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 08680: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 08684: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 08688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2c    ; 0868c: v_add_f32_e32 v14, v44, v14
    dd 0x061c5b0e    ; 08690: v_add_f32_e32 v14, v14, v45
    dd 0xbf870091    ; 08694: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 08698: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 086a0: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 086ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36581cff, 0xffff0000    ; 086b0: v_and_b32_e32 v44, 0xffff0000, v14
    dd 0x8b027e49    ; 086b8: s_and_b32 s2, s73, exec_lo
    dd 0x7e5a031c    ; 086bc: v_mov_b32_e32 v45, v28
    dd 0xbfa1ff66    ; 086c0: s_cbranch_scc0 65382
    dd 0xcf0c302e, 0x00200032, 0x1200210e    ; 086c4: v_dual_mul_f32 v14, s46, v32 :: v_dual_mul_f32 v18, s50, v33
    dd 0xc8c6381a, 0x162c3a1e    ; 086d0: v_dual_mul_f32 v22, s26, v28 :: v_dual_mul_f32 v45, s30, v29
    dd 0x105e142a    ; 086d8: v_mul_f32_e32 v47, s42, v10
    dd 0xbf870093    ; 086dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 086e0: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 086e4: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 086e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2d    ; 086ec: v_add_f32_e32 v14, v45, v14
    dd 0x061c5f0e    ; 086f0: v_add_f32_e32 v14, v14, v47
    dd 0xbf870091    ; 086f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 086f8: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 08700: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 0870c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365a1cff, 0xffff0000    ; 08710: v_and_b32_e32 v45, 0xffff0000, v14
    dd 0x8b027e49    ; 08718: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff51    ; 0871c: s_cbranch_scc0 65361
    dd 0xcf0c802b, 0x002e001b, 0x2e00000e    ; 08720: v_dual_mul_f32 v14, s43, v46 :: v_dual_mov_b32 v46, s27
    dd 0xca10001f, 0x2f30002f    ; 0872c: v_dual_mov_b32 v47, s31 :: v_dual_mov_b32 v48, s47
    dd 0x7e620233    ; 08734: v_mov_b32_e32 v49, s51
    dd 0xbf870112    ; 08738: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28401a, 0x1a02352e    ; 0873c: v_pk_mul_f32 v[26:27], v[46:47], v[26:27]
    dd 0xcc28401e, 0x1a023d30    ; 08744: v_pk_mul_f32 v[30:31], v[48:49], v[30:31]
    dd 0xbf870091    ; 0874c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06243f1e    ; 08750: v_add_f32_e32 v18, v30, v31
    dd 0x0624251a    ; 08754: v_add_f32_e32 v18, v26, v18
    dd 0xbf870091    ; 08758: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0624251b    ; 0875c: v_add_f32_e32 v18, v27, v18
    dd 0x061c1d12    ; 08760: v_add_f32_e32 v14, v18, v14
    dd 0xbf870091    ; 08764: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 08768: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 08770: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 0877c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36361cff, 0xffff0000    ; 08780: v_and_b32_e32 v27, 0xffff0000, v14
    dd 0x8b027e49    ; 08788: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff37    ; 0878c: s_cbranch_scc0 65335
    dd 0xcf0c802b, 0x000a001b, 0x1e00000a    ; 08790: v_dual_mul_f32 v10, s43, v10 :: v_dual_mov_b32 v30, s27
    dd 0xca10001f, 0x1f2e002f    ; 0879c: v_dual_mov_b32 v31, s31 :: v_dual_mov_b32 v46, s47
    dd 0x7e5e0233    ; 087a4: v_mov_b32_e32 v47, s51
    dd 0xbf870112    ; 087a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28401c, 0x1a02391e    ; 087ac: v_pk_mul_f32 v[28:29], v[30:31], v[28:29]
    dd 0xcc28401e, 0x1a02412e    ; 087b4: v_pk_mul_f32 v[30:31], v[46:47], v[32:33]
    dd 0xbf870091    ; 087bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c3f1e    ; 087c0: v_add_f32_e32 v14, v30, v31
    dd 0x061c1d1c    ; 087c4: v_add_f32_e32 v14, v28, v14
    dd 0xbf870091    ; 087c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d1d    ; 087cc: v_add_f32_e32 v14, v29, v14
    dd 0x0614150e    ; 087d0: v_add_f32_e32 v10, v14, v10
    dd 0xbf870091    ; 087d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210a    ; 087d8: v_bfe_u32 v14, v10, 16, 1
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 087e0: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0xbf870001    ; 087ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363a14ff, 0xffff0000    ; 087f0: v_and_b32_e32 v29, 0xffff0000, v10
    dd 0x8b027e51    ; 087f8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff1d    ; 087fc: s_cbranch_scc1 65309
    dd 0x7e140280    ; 08800: v_mov_b32_e32 v10, 0
    dd 0xcf0c3128, 0x00280129, 0x1200290e    ; 08804: v_dual_mul_f32 v14, v40, v40 :: v_dual_mul_f32 v18, v41, v41
    dd 0xcf0c312a, 0x002a012b, 0x1e002b16    ; 08810: v_dual_mul_f32 v22, v42, v42 :: v_dual_mul_f32 v30, v43, v43
    dd 0xc8c6592c, 0x1f205b2d    ; 0881c: v_dual_mul_f32 v31, v44, v44 :: v_dual_mul_f32 v32, v45, v45
    dd 0xc8c6371b, 0x212e3b1d    ; 08824: v_dual_mul_f32 v33, v27, v27 :: v_dual_mul_f32 v46, v29, v29
    dd 0xbf870004    ; 0882c: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf544081, 0x0001010e, 0x0e00121c    ; 08830: v_dual_lshrrev_b32 v28, 1, v1 :: v_dual_add_f32 v14, v14, v18
    dd 0x8b028652    ; 0883c: s_and_b32 s2, s82, 6
    dd 0x84038252    ; 08840: s_lshl_b32 s3, s82, 2
    dd 0x84028202    ; 08844: s_lshl_b32 s2, s2, 2
    dd 0x8c038403    ; 08848: s_or_b32 s3, s3, 4
    dd 0xd60b001a, 0x0009491c    ; 0884c: v_mad_u32_u24 v26, v28, 36, s2
    dd 0xd60b001c, 0x000d491c    ; 08854: v_mad_u32_u24 v28, v28, 36, s3
    dd 0x061c2d0e    ; 0885c: v_add_f32_e32 v14, v14, v22
    dd 0xbf881f9f    ; 08860: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a1c    ; 08864: ds_store_b32 v28, v10
    dd 0xbf88ff83    ; 0886c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06143d0e    ; 08870: v_add_f32_e32 v10, v14, v30
    dd 0xbf870091    ; 08874: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06143f0a    ; 08878: v_add_f32_e32 v10, v10, v31
    dd 0x0614410a    ; 0887c: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 08880: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614430a    ; 08884: v_add_f32_e32 v10, v10, v33
    dd 0x06145d0a    ; 08888: v_add_f32_e32 v10, v10, v46
    dd 0xbf880f9f    ; 0888c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000a1a    ; 08890: ds_store_b32 v26, v10
    dd 0xbf88ff83    ; 08898: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610000a, 0x02052126    ; 0889c: v_bfe_u32 v10, v38, 16, 1
    dd 0x303e2e90    ; 088a4: v_lshlrev_b32_e32 v31, 16, v23
    dd 0x303c2690    ; 088a8: v_lshlrev_b32_e32 v30, 16, v19
    dd 0x30421e90    ; 088ac: v_lshlrev_b32_e32 v33, 16, v15
    dd 0x30401690    ; 088b0: v_lshlrev_b32_e32 v32, 16, v11
    dd 0xd655000a, 0x03fe1526, 0x00007fff    ; 088b4: v_add3_u32 v10, v38, v10, 0x7fff
    dd 0x8b027e49    ; 088c0: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 088c4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 088cc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x0a400a26    ; 088d0: v_dual_mov_b32 v38, v32 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbfa10016    ; 088dc: s_cbranch_scc0 22
    dd 0xcf0c302c, 0x00200030, 0x1200210e    ; 088e0: v_dual_mul_f32 v14, s44, v32 :: v_dual_mul_f32 v18, s48, v33
    dd 0xcf0c3018, 0x001e001c, 0x26001f16    ; 088ec: v_dual_mul_f32 v22, s24, v30 :: v_dual_mul_f32 v38, s28, v31
    dd 0xbf870193    ; 088f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x105c1428    ; 088fc: v_mul_f32_e32 v46, s40, v10
    dd 0x061c250e    ; 08900: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 08904: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d16    ; 08908: v_add_f32_e32 v14, v22, v14
    dd 0x061c1d26    ; 0890c: v_add_f32_e32 v14, v38, v14
    dd 0xbf870091    ; 08910: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c5d0e    ; 08914: v_add_f32_e32 v14, v14, v46
    dd 0xd6100012, 0x0205210e    ; 08918: v_bfe_u32 v18, v14, 16, 1
    dd 0xbf870091    ; 08920: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 08924: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0x364c1cff, 0xffff0000    ; 08930: v_and_b32_e32 v38, 0xffff0000, v14
    dd 0xd6100012, 0x02052127    ; 08938: v_bfe_u32 v18, v39, 16, 1
    dd 0x362e2eff, 0xffff0000    ; 08940: v_and_b32_e32 v23, 0xffff0000, v23
    dd 0x362c26ff, 0xffff0000    ; 08948: v_and_b32_e32 v22, 0xffff0000, v19
    dd 0x361e1eff, 0xffff0000    ; 08950: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x361c16ff, 0xffff0000    ; 08958: v_and_b32_e32 v14, 0xffff0000, v11
    dd 0xd655000b, 0x03fe2527, 0x00007fff    ; 08960: v_add3_u32 v11, v39, v18, 0x7fff
    dd 0x8b027e49    ; 0896c: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 08970: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 08978: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf21210e, 0x00000002, 0x0b400b27    ; 0897c: v_dual_mov_b32 v39, v14 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0xbfa20040    ; 08988: s_cbranch_scc1 64
    dd 0x8b027e49    ; 0898c: s_and_b32 s2, s73, exec_lo
    dd 0x7e5c0321    ; 08990: v_mov_b32_e32 v46, v33
    dd 0xbfa20054    ; 08994: s_cbranch_scc1 84
    dd 0x8b027e49    ; 08998: s_and_b32 s2, s73, exec_lo
    dd 0x7e5e030f    ; 0899c: v_mov_b32_e32 v47, v15
    dd 0xbfa20069    ; 089a0: s_cbranch_scc1 105
    dd 0x8b027e49    ; 089a4: s_and_b32 s2, s73, exec_lo
    dd 0x7e60031e    ; 089a8: v_mov_b32_e32 v48, v30
    dd 0xbfa2007d    ; 089ac: s_cbranch_scc1 125
    dd 0x8b027e49    ; 089b0: s_and_b32 s2, s73, exec_lo
    dd 0x7e620316    ; 089b4: v_mov_b32_e32 v49, v22
    dd 0xbfa20092    ; 089b8: s_cbranch_scc1 146
    dd 0x8b027e49    ; 089bc: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200a6    ; 089c0: s_cbranch_scc1 166
    dd 0x8b027e49    ; 089c4: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c0    ; 089c8: s_cbranch_scc1 192
    dd 0x8b027e51    ; 089cc: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100da    ; 089d0: s_cbranch_scc0 218
    dd 0x100e4c24    ; 089d4: v_mul_f32_e32 v7, s36, v38
    dd 0xc8c65c25, 0x0a0a6026    ; 089d8: v_dual_mul_f32 v10, s37, v46 :: v_dual_mul_f32 v11, s38, v48
    dd 0x101c3e27    ; 089e0: v_mul_f32_e32 v14, s39, v31
    dd 0x101e4e24    ; 089e4: v_mul_f32_e32 v15, s36, v39
    dd 0xc8c65e25, 0x12126226    ; 089e8: v_dual_mul_f32 v18, s37, v47 :: v_dual_mul_f32 v19, s38, v49
    dd 0xbf870114    ; 089f0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c82e27, 0x16061507    ; 089f4: v_dual_mul_f32 v22, s39, v23 :: v_dual_add_f32 v7, v7, v10
    dd 0x0614250f    ; 089fc: v_add_f32_e32 v10, v15, v18
    dd 0xbf870092    ; 08a00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e1707    ; 08a04: v_add_f32_e32 v7, v7, v11
    dd 0xc908270a, 0x0a061d07    ; 08a08: v_dual_add_f32 v10, v10, v19 :: v_dual_add_f32 v7, v7, v14
    dd 0xbf870091    ; 08a10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc92a2d0a, 0x0a0a0e90    ; 08a14: v_dual_add_f32 v10, v10, v22 :: v_dual_lshrrev_b32 v11, 16, v7
    dd 0xcf552090, 0x000a0081, 0x0b400b0e    ; 08a1c: v_dual_lshrrev_b32 v14, 16, v10 :: v_dual_bitop2_b32 v11, 1, v11 bitop3:0x40
    dd 0xbf870111    ; 08a28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361c1c81    ; 08a2c: v_and_b32_e32 v14, 1, v14
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 08a30: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbf870002    ; 08a3c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000b, 0x03fe1d0a, 0x00007fff    ; 08a40: v_add3_u32 v11, v10, v14, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 08a4c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 08a54: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070002, 0x0a400712    ; 08a58: v_dual_lshrrev_b32 v18, 16, v7 :: v_dual_bitop2_b32 v10, s2, v7 bitop3:0x40
    dd 0xbf870092    ; 08a64: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361616ff, 0xffff0000    ; 08a68: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xcc28400e, 0x1a02150a    ; 08a70: v_pk_mul_f32 v[14:15], v[10:11], v[10:11]
    dd 0xbf870001    ; 08a78: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf11210e, 0x000f010b, 0x0754120a    ; 08a7c: v_dual_add_f32 v10, v14, v15 :: v_dual_bitop2_b32 v7, v11, v18 bitop3:0x54
    dd 0xbfa000ad    ; 08a88: s_branch 173
    dd 0xc8c61c2c, 0x12121e30    ; 08a8c: v_dual_mul_f32 v18, s44, v14 :: v_dual_mul_f32 v19, s48, v15
    dd 0xc8c62c18, 0x272e2e1c    ; 08a94: v_dual_mul_f32 v39, s24, v22 :: v_dual_mul_f32 v46, s28, v23
    dd 0xbf870193    ; 08a9c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x105e1628    ; 08aa0: v_mul_f32_e32 v47, s40, v11
    dd 0x06242712    ; 08aa4: v_add_f32_e32 v18, v18, v19
    dd 0xbf870091    ; 08aa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242527    ; 08aac: v_add_f32_e32 v18, v39, v18
    dd 0x0624252e    ; 08ab0: v_add_f32_e32 v18, v46, v18
    dd 0xbf870091    ; 08ab4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06245f12    ; 08ab8: v_add_f32_e32 v18, v18, v47
    dd 0xd6100013, 0x02052112    ; 08abc: v_bfe_u32 v19, v18, 16, 1
    dd 0xbf870091    ; 08ac4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 08ac8: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0x364e24ff, 0xffff0000    ; 08ad4: v_and_b32_e32 v39, 0xffff0000, v18
    dd 0x8b027e49    ; 08adc: s_and_b32 s2, s73, exec_lo
    dd 0x7e5c0321    ; 08ae0: v_mov_b32_e32 v46, v33
    dd 0xbfa1ffac    ; 08ae4: s_cbranch_scc0 65452
    dd 0xc8c6402d, 0x12124231    ; 08ae8: v_dual_mul_f32 v18, s45, v32 :: v_dual_mul_f32 v19, s49, v33
    dd 0xc8c63c19, 0x2e2e3e1d    ; 08af0: v_dual_mul_f32 v46, s25, v30 :: v_dual_mul_f32 v47, s29, v31
    dd 0xbf870092    ; 08af8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x000a0112, 0x12001330    ; 08afc: v_dual_mul_f32 v48, s41, v10 :: v_dual_add_f32 v18, v18, v19
    dd 0x0624252e    ; 08b08: v_add_f32_e32 v18, v46, v18
    dd 0xbf870091    ; 08b0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0624252f    ; 08b10: v_add_f32_e32 v18, v47, v18
    dd 0x06246112    ; 08b14: v_add_f32_e32 v18, v18, v48
    dd 0xbf870091    ; 08b18: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 08b1c: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 08b24: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 08b30: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365c24ff, 0xffff0000    ; 08b34: v_and_b32_e32 v46, 0xffff0000, v18
    dd 0x8b027e49    ; 08b3c: s_and_b32 s2, s73, exec_lo
    dd 0x7e5e030f    ; 08b40: v_mov_b32_e32 v47, v15
    dd 0xbfa1ff97    ; 08b44: s_cbranch_scc0 65431
    dd 0xc8c61c2d, 0x12121e31    ; 08b48: v_dual_mul_f32 v18, s45, v14 :: v_dual_mul_f32 v19, s49, v15
    dd 0xc8c62c19, 0x2f302e1d    ; 08b50: v_dual_mul_f32 v47, s25, v22 :: v_dual_mul_f32 v48, s29, v23
    dd 0x10621629    ; 08b58: v_mul_f32_e32 v49, s41, v11
    dd 0xbf870093    ; 08b5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 08b60: v_add_f32_e32 v18, v18, v19
    dd 0x0624252f    ; 08b64: v_add_f32_e32 v18, v47, v18
    dd 0xbf870091    ; 08b68: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242530    ; 08b6c: v_add_f32_e32 v18, v48, v18
    dd 0x06246312    ; 08b70: v_add_f32_e32 v18, v18, v49
    dd 0xbf870091    ; 08b74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 08b78: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 08b80: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 08b8c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365e24ff, 0xffff0000    ; 08b90: v_and_b32_e32 v47, 0xffff0000, v18
    dd 0x8b027e49    ; 08b98: s_and_b32 s2, s73, exec_lo
    dd 0x7e60031e    ; 08b9c: v_mov_b32_e32 v48, v30
    dd 0xbfa1ff83    ; 08ba0: s_cbranch_scc0 65411
    dd 0xc8c6402e, 0x12124232    ; 08ba4: v_dual_mul_f32 v18, s46, v32 :: v_dual_mul_f32 v19, s50, v33
    dd 0xc8c63c1a, 0x30303e1e    ; 08bac: v_dual_mul_f32 v48, s26, v30 :: v_dual_mul_f32 v49, s30, v31
    dd 0xbf870092    ; 08bb4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x000a0112, 0x12001332    ; 08bb8: v_dual_mul_f32 v50, s42, v10 :: v_dual_add_f32 v18, v18, v19
    dd 0x06242530    ; 08bc4: v_add_f32_e32 v18, v48, v18
    dd 0xbf870091    ; 08bc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242531    ; 08bcc: v_add_f32_e32 v18, v49, v18
    dd 0x06246512    ; 08bd0: v_add_f32_e32 v18, v18, v50
    dd 0xbf870091    ; 08bd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 08bd8: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 08be0: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 08bec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x366024ff, 0xffff0000    ; 08bf0: v_and_b32_e32 v48, 0xffff0000, v18
    dd 0x8b027e49    ; 08bf8: s_and_b32 s2, s73, exec_lo
    dd 0x7e620316    ; 08bfc: v_mov_b32_e32 v49, v22
    dd 0xbfa1ff6e    ; 08c00: s_cbranch_scc0 65390
    dd 0xc8c61c2e, 0x12121e32    ; 08c04: v_dual_mul_f32 v18, s46, v14 :: v_dual_mul_f32 v19, s50, v15
    dd 0xc8c62c1a, 0x31322e1e    ; 08c0c: v_dual_mul_f32 v49, s26, v22 :: v_dual_mul_f32 v50, s30, v23
    dd 0x1066162a    ; 08c14: v_mul_f32_e32 v51, s42, v11
    dd 0xbf870093    ; 08c18: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 08c1c: v_add_f32_e32 v18, v18, v19
    dd 0x06242531    ; 08c20: v_add_f32_e32 v18, v49, v18
    dd 0xbf870091    ; 08c24: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242532    ; 08c28: v_add_f32_e32 v18, v50, v18
    dd 0x06246712    ; 08c2c: v_add_f32_e32 v18, v18, v51
    dd 0xbf870091    ; 08c30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 08c34: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 08c3c: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 08c48: s_delay_alu instid0(VALU_DEP_1)
    dd 0x366224ff, 0xffff0000    ; 08c4c: v_and_b32_e32 v49, 0xffff0000, v18
    dd 0x8b027e49    ; 08c54: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff5a    ; 08c58: s_cbranch_scc0 65370
    dd 0xcf0c802b, 0x000a001b, 0x1200000a    ; 08c5c: v_dual_mul_f32 v10, s43, v10 :: v_dual_mov_b32 v18, s27
    dd 0xca10001f, 0x1332002f    ; 08c68: v_dual_mov_b32 v19, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 08c70: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 08c74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284012, 0x1a023d12    ; 08c78: v_pk_mul_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc28401e, 0x1a024132    ; 08c80: v_pk_mul_f32 v[30:31], v[50:51], v[32:33]
    dd 0xbf870091    ; 08c88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x063c3f1e    ; 08c8c: v_add_f32_e32 v30, v30, v31
    dd 0x06243d12    ; 08c90: v_add_f32_e32 v18, v18, v30
    dd 0xbf870091    ; 08c94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242513    ; 08c98: v_add_f32_e32 v18, v19, v18
    dd 0x06141512    ; 08c9c: v_add_f32_e32 v10, v18, v10
    dd 0xbf870091    ; 08ca0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210a    ; 08ca4: v_bfe_u32 v18, v10, 16, 1
    dd 0xd655000a, 0x03fe250a, 0x00007fff    ; 08cac: v_add3_u32 v10, v10, v18, 0x7fff
    dd 0xbf870001    ; 08cb8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363e14ff, 0xffff0000    ; 08cbc: v_and_b32_e32 v31, 0xffff0000, v10
    dd 0x8b027e49    ; 08cc4: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff40    ; 08cc8: s_cbranch_scc0 65344
    dd 0xcf0c802b, 0x000b001b, 0x0a00001e    ; 08ccc: v_dual_mul_f32 v30, s43, v11 :: v_dual_mov_b32 v10, s27
    dd 0xca10001f, 0x0b12002f    ; 08cd8: v_dual_mov_b32 v11, s31 :: v_dual_mov_b32 v18, s47
    dd 0x7e260233    ; 08ce0: v_mov_b32_e32 v19, s51
    dd 0xbf870112    ; 08ce4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400a, 0x1a022d0a    ; 08ce8: v_pk_mul_f32 v[10:11], v[10:11], v[22:23]
    dd 0xcc28400e, 0x1a021d12    ; 08cf0: v_pk_mul_f32 v[14:15], v[18:19], v[14:15]
    dd 0xbf870091    ; 08cf8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1f0e    ; 08cfc: v_add_f32_e32 v14, v14, v15
    dd 0x06141d0a    ; 08d00: v_add_f32_e32 v10, v10, v14
    dd 0xbf870091    ; 08d04: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614150b    ; 08d08: v_add_f32_e32 v10, v11, v10
    dd 0x06143d0a    ; 08d0c: v_add_f32_e32 v10, v10, v30
    dd 0xbf870091    ; 08d10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 08d14: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 08d1c: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870001    ; 08d28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362e14ff, 0xffff0000    ; 08d2c: v_and_b32_e32 v23, 0xffff0000, v10
    dd 0x8b027e51    ; 08d34: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff26    ; 08d38: s_cbranch_scc1 65318
    dd 0x7e140280    ; 08d3c: v_mov_b32_e32 v10, 0
    dd 0xc8c64d26, 0x0b0e4f27    ; 08d40: v_dual_mul_f32 v11, v38, v38 :: v_dual_mul_f32 v14, v39, v39
    dd 0xc8c65d2e, 0x0f125f2f    ; 08d48: v_dual_mul_f32 v15, v46, v46 :: v_dual_mul_f32 v18, v47, v47
    dd 0xc8c66130, 0x13166331    ; 08d50: v_dual_mul_f32 v19, v48, v48 :: v_dual_mul_f32 v22, v49, v49
    dd 0x103c3f1f    ; 08d58: v_mul_f32_e32 v30, v31, v31
    dd 0x10402f17    ; 08d5c: v_mul_f32_e32 v32, v23, v23
    dd 0x06161d0b    ; 08d60: v_add_f32_e32 v11, v11, v14
    dd 0xbf886f9f    ; 08d64: s_wait_alu depctr_va_vdst(6)
    dd 0xd8340024, 0x00000a1c    ; 08d68: ds_store_b32 v28, v10 offset:36
    dd 0xbf88ff83    ; 08d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06141f0b    ; 08d74: v_add_f32_e32 v10, v11, v15
    dd 0xbf870091    ; 08d78: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614250a    ; 08d7c: v_add_f32_e32 v10, v10, v18
    dd 0x0614270a    ; 08d80: v_add_f32_e32 v10, v10, v19
    dd 0xbf870091    ; 08d84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06142d0a    ; 08d88: v_add_f32_e32 v10, v10, v22
    dd 0x06143d0a    ; 08d8c: v_add_f32_e32 v10, v10, v30
    dd 0xbf870001    ; 08d90: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0614410a    ; 08d94: v_add_f32_e32 v10, v10, v32
    dd 0xbf880f9f    ; 08d98: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340024, 0x00000a1a    ; 08d9c: ds_store_b32 v26, v10 offset:36
    dd 0xd610000e, 0x02052124    ; 08da4: v_bfe_u32 v14, v36, 16, 1
    dd 0x30163090    ; 08dac: v_lshlrev_b32_e32 v11, 16, v24
    dd 0xbf88ff83    ; 08db0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30142890    ; 08db4: v_lshlrev_b32_e32 v10, 16, v20
    dd 0x30262090    ; 08db8: v_lshlrev_b32_e32 v19, 16, v16
    dd 0x30241890    ; 08dbc: v_lshlrev_b32_e32 v18, 16, v12
    dd 0xd655000e, 0x03fe1d24, 0x00007fff    ; 08dc0: v_add3_u32 v14, v36, v14, 0x7fff
    dd 0x8b027e49    ; 08dcc: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 08dd0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 08dd8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212112, 0x00000002, 0x32400e16    ; 08ddc: v_dual_mov_b32 v22, v18 :: v_dual_bitop2_b32 v50, s2, v14 bitop3:0x40
    dd 0xbfa10016    ; 08de8: s_cbranch_scc0 22
    dd 0xc8c6242c, 0x0e0e2630    ; 08dec: v_dual_mul_f32 v14, s44, v18 :: v_dual_mul_f32 v15, s48, v19
    dd 0xcf0c3018, 0x000a001c, 0x1e000b16    ; 08df4: v_dual_mul_f32 v22, s24, v10 :: v_dual_mul_f32 v30, s28, v11
    dd 0xbf870092    ; 08e00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x0032010e, 0x0e000f20    ; 08e04: v_dual_mul_f32 v32, s40, v50 :: v_dual_add_f32 v14, v14, v15
    dd 0x061c1d16    ; 08e10: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 08e14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d1e    ; 08e18: v_add_f32_e32 v14, v30, v14
    dd 0x061c410e    ; 08e1c: v_add_f32_e32 v14, v14, v32
    dd 0xbf870091    ; 08e20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000f, 0x0205210e    ; 08e24: v_bfe_u32 v15, v14, 16, 1
    dd 0xd655000e, 0x03fe1f0e, 0x00007fff    ; 08e2c: v_add3_u32 v14, v14, v15, 0x7fff
    dd 0xbf870001    ; 08e38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362c1cff, 0xffff0000    ; 08e3c: v_and_b32_e32 v22, 0xffff0000, v14
    dd 0xd610001e, 0x02052125    ; 08e44: v_bfe_u32 v30, v37, 16, 1
    dd 0x361e30ff, 0xffff0000    ; 08e4c: v_and_b32_e32 v15, 0xffff0000, v24
    dd 0x361c28ff, 0xffff0000    ; 08e54: v_and_b32_e32 v14, 0xffff0000, v20
    dd 0x364220ff, 0xffff0000    ; 08e5c: v_and_b32_e32 v33, 0xffff0000, v16
    dd 0x364018ff, 0xffff0000    ; 08e64: v_and_b32_e32 v32, 0xffff0000, v12
    dd 0xd6550010, 0x03fe3d25, 0x00007fff    ; 08e6c: v_add3_u32 v16, v37, v30, 0x7fff
    dd 0x8b027e49    ; 08e78: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 08e7c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 08e84: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x1040100c    ; 08e88: v_dual_mov_b32 v12, v32 :: v_dual_bitop2_b32 v16, s2, v16 bitop3:0x40
    dd 0xbfa20045    ; 08e94: s_cbranch_scc1 69
    dd 0x8b027e49    ; 08e98: s_and_b32 s2, s73, exec_lo
    dd 0x7e280313    ; 08e9c: v_mov_b32_e32 v20, v19
    dd 0xbfa2005b    ; 08ea0: s_cbranch_scc1 91
    dd 0x8b027e49    ; 08ea4: s_and_b32 s2, s73, exec_lo
    dd 0x7e3c0321    ; 08ea8: v_mov_b32_e32 v30, v33
    dd 0xbfa20071    ; 08eac: s_cbranch_scc1 113
    dd 0x8b027e49    ; 08eb0: s_and_b32 s2, s73, exec_lo
    dd 0x7e48030a    ; 08eb4: v_mov_b32_e32 v36, v10
    dd 0xbfa20086    ; 08eb8: s_cbranch_scc1 134
    dd 0x8b027e49    ; 08ebc: s_and_b32 s2, s73, exec_lo
    dd 0x7e4a030e    ; 08ec0: v_mov_b32_e32 v37, v14
    dd 0xbfa2009d    ; 08ec4: s_cbranch_scc1 157
    dd 0x8b027e49    ; 08ec8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200b1    ; 08ecc: s_cbranch_scc1 177
    dd 0x8b027e49    ; 08ed0: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200cb    ; 08ed4: s_cbranch_scc1 203
    dd 0x8b027e51    ; 08ed8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100e5    ; 08edc: s_cbranch_scc0 229
    dd 0xcf0c3024, 0x00160025, 0x0a001408    ; 08ee0: v_dual_mul_f32 v8, s36, v22 :: v_dual_mul_f32 v10, s37, v20
    dd 0xcf0c3026, 0x00240027, 0x10000b0e    ; 08eec: v_dual_mul_f32 v14, s38, v36 :: v_dual_mul_f32 v16, s39, v11
    dd 0xc8c61824, 0x12123c25    ; 08ef8: v_dual_mul_f32 v18, s36, v12 :: v_dual_mul_f32 v19, s37, v30
    dd 0xcf0c3026, 0x00250027, 0x20000f18    ; 08f00: v_dual_mul_f32 v24, s38, v37 :: v_dual_mul_f32 v32, s39, v15
    dd 0xbf870092    ; 08f0c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104108, 0x000a0112, 0x0a001308    ; 08f10: v_dual_add_f32 v8, v8, v10 :: v_dual_add_f32 v10, v18, v19
    dd 0xcf104108, 0x000e010a, 0x0a001808    ; 08f1c: v_dual_add_f32 v8, v8, v14 :: v_dual_add_f32 v10, v10, v24
    dd 0xbf870111    ; 08f28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06102108    ; 08f2c: v_add_f32_e32 v8, v8, v16
    dd 0x0614410a    ; 08f30: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 08f34: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555090, 0x00080090, 0x10000a0e    ; 08f38: v_dual_lshrrev_b32 v14, 16, v8 :: v_dual_lshrrev_b32 v16, 16, v10
    dd 0x361c1c81    ; 08f44: v_and_b32_e32 v14, 1, v14
    dd 0xbf870112    ; 08f48: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36202081    ; 08f4c: v_and_b32_e32 v16, 1, v16
    dd 0xd6550008, 0x03fe1d08, 0x00007fff    ; 08f50: v_add3_u32 v8, v8, v14, 0x7fff
    dd 0xbf870002    ; 08f5c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000a, 0x03fe210a, 0x00007fff    ; 08f60: v_add3_u32 v10, v10, v16, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 08f6c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 08f74: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x1240080e    ; 08f78: v_dual_lshrrev_b32 v14, 16, v8 :: v_dual_bitop2_b32 v18, s2, v8 bitop3:0x40
    dd 0xbf870092    ; 08f84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362614ff, 0xffff0000    ; 08f88: v_and_b32_e32 v19, 0xffff0000, v10
    dd 0xcc284020, 0x1a022512    ; 08f90: v_pk_mul_f32 v[32:33], v[18:19], v[18:19]
    dd 0xbf870001    ; 08f98: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x00210113, 0x08540e0a    ; 08f9c: v_dual_add_f32 v10, v32, v33 :: v_dual_bitop2_b32 v8, v19, v14 bitop3:0x54
    dd 0xbfa000b3    ; 08fa8: s_branch 179
    dd 0xcf0c302c, 0x00200030, 0x1400210c    ; 08fac: v_dual_mul_f32 v12, s44, v32 :: v_dual_mul_f32 v20, s48, v33
    dd 0xcf0c3018, 0x000e001c, 0x1e000f18    ; 08fb8: v_dual_mul_f32 v24, s24, v14 :: v_dual_mul_f32 v30, s28, v15
    dd 0xbf870193    ; 08fc4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10482028    ; 08fc8: v_mul_f32_e32 v36, s40, v16
    dd 0x0618290c    ; 08fcc: v_add_f32_e32 v12, v12, v20
    dd 0xbf870091    ; 08fd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06181918    ; 08fd4: v_add_f32_e32 v12, v24, v12
    dd 0x0618191e    ; 08fd8: v_add_f32_e32 v12, v30, v12
    dd 0xbf870091    ; 08fdc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0618490c    ; 08fe0: v_add_f32_e32 v12, v12, v36
    dd 0xd6100014, 0x0205210c    ; 08fe4: v_bfe_u32 v20, v12, 16, 1
    dd 0xbf870091    ; 08fec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000c, 0x03fe290c, 0x00007fff    ; 08ff0: v_add3_u32 v12, v12, v20, 0x7fff
    dd 0x361818ff, 0xffff0000    ; 08ffc: v_and_b32_e32 v12, 0xffff0000, v12
    dd 0x8b027e49    ; 09004: s_and_b32 s2, s73, exec_lo
    dd 0x7e280313    ; 09008: v_mov_b32_e32 v20, v19
    dd 0xbfa1ffa5    ; 0900c: s_cbranch_scc0 65445
    dd 0xcf0c302d, 0x00120031, 0x18001314    ; 09010: v_dual_mul_f32 v20, s45, v18 :: v_dual_mul_f32 v24, s49, v19
    dd 0xcf0c3019, 0x000a001d, 0x24000b1e    ; 0901c: v_dual_mul_f32 v30, s25, v10 :: v_dual_mul_f32 v36, s29, v11
    dd 0xbf870092    ; 09028: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c86429, 0x25143114    ; 0902c: v_dual_mul_f32 v37, s41, v50 :: v_dual_add_f32 v20, v20, v24
    dd 0x0628291e    ; 09034: v_add_f32_e32 v20, v30, v20
    dd 0xbf870091    ; 09038: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06282924    ; 0903c: v_add_f32_e32 v20, v36, v20
    dd 0x06284b14    ; 09040: v_add_f32_e32 v20, v20, v37
    dd 0xbf870091    ; 09044: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100018, 0x02052114    ; 09048: v_bfe_u32 v24, v20, 16, 1
    dd 0xd6550014, 0x03fe3114, 0x00007fff    ; 09050: v_add3_u32 v20, v20, v24, 0x7fff
    dd 0xbf870001    ; 0905c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362828ff, 0xffff0000    ; 09060: v_and_b32_e32 v20, 0xffff0000, v20
    dd 0x8b027e49    ; 09068: s_and_b32 s2, s73, exec_lo
    dd 0x7e3c0321    ; 0906c: v_mov_b32_e32 v30, v33
    dd 0xbfa1ff8f    ; 09070: s_cbranch_scc0 65423
    dd 0xcf0c302d, 0x00200031, 0x1e002118    ; 09074: v_dual_mul_f32 v24, s45, v32 :: v_dual_mul_f32 v30, s49, v33
    dd 0xc8c61c19, 0x24241e1d    ; 09080: v_dual_mul_f32 v36, s25, v14 :: v_dual_mul_f32 v37, s29, v15
    dd 0xbf870092    ; 09088: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c82029, 0x33183d18    ; 0908c: v_dual_mul_f32 v51, s41, v16 :: v_dual_add_f32 v24, v24, v30
    dd 0x06303124    ; 09094: v_add_f32_e32 v24, v36, v24
    dd 0xbf870091    ; 09098: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303125    ; 0909c: v_add_f32_e32 v24, v37, v24
    dd 0x06306718    ; 090a0: v_add_f32_e32 v24, v24, v51
    dd 0xbf870091    ; 090a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610001e, 0x02052118    ; 090a8: v_bfe_u32 v30, v24, 16, 1
    dd 0xd6550018, 0x03fe3d18, 0x00007fff    ; 090b0: v_add3_u32 v24, v24, v30, 0x7fff
    dd 0xbf870001    ; 090bc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363c30ff, 0xffff0000    ; 090c0: v_and_b32_e32 v30, 0xffff0000, v24
    dd 0x8b027e49    ; 090c8: s_and_b32 s2, s73, exec_lo
    dd 0x7e48030a    ; 090cc: v_mov_b32_e32 v36, v10
    dd 0xbfa1ff7a    ; 090d0: s_cbranch_scc0 65402
    dd 0xcf0c302e, 0x00120032, 0x24001318    ; 090d4: v_dual_mul_f32 v24, s46, v18 :: v_dual_mul_f32 v36, s50, v19
    dd 0xcf0c301a, 0x000a001e, 0x33000b25    ; 090e0: v_dual_mul_f32 v37, s26, v10 :: v_dual_mul_f32 v51, s30, v11
    dd 0xbf870092    ; 090ec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00320118, 0x18002434    ; 090f0: v_dual_mul_f32 v52, s42, v50 :: v_dual_add_f32 v24, v24, v36
    dd 0x06303125    ; 090fc: v_add_f32_e32 v24, v37, v24
    dd 0xbf870091    ; 09100: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303133    ; 09104: v_add_f32_e32 v24, v51, v24
    dd 0x06306918    ; 09108: v_add_f32_e32 v24, v24, v52
    dd 0xbf870091    ; 0910c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100024, 0x02052118    ; 09110: v_bfe_u32 v36, v24, 16, 1
    dd 0xd6550018, 0x03fe4918, 0x00007fff    ; 09118: v_add3_u32 v24, v24, v36, 0x7fff
    dd 0xbf870001    ; 09124: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364830ff, 0xffff0000    ; 09128: v_and_b32_e32 v36, 0xffff0000, v24
    dd 0x8b027e49    ; 09130: s_and_b32 s2, s73, exec_lo
    dd 0x7e4a030e    ; 09134: v_mov_b32_e32 v37, v14
    dd 0xbfa1ff63    ; 09138: s_cbranch_scc0 65379
    dd 0xc8c6402e, 0x18244232    ; 0913c: v_dual_mul_f32 v24, s46, v32 :: v_dual_mul_f32 v37, s50, v33
    dd 0xc8c61c1a, 0x33341e1e    ; 09144: v_dual_mul_f32 v51, s26, v14 :: v_dual_mul_f32 v52, s30, v15
    dd 0xbf870092    ; 0914c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c8202a, 0x35184b18    ; 09150: v_dual_mul_f32 v53, s42, v16 :: v_dual_add_f32 v24, v24, v37
    dd 0x06303133    ; 09158: v_add_f32_e32 v24, v51, v24
    dd 0xbf870091    ; 0915c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303134    ; 09160: v_add_f32_e32 v24, v52, v24
    dd 0x06306b18    ; 09164: v_add_f32_e32 v24, v24, v53
    dd 0xbf870091    ; 09168: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100025, 0x02052118    ; 0916c: v_bfe_u32 v37, v24, 16, 1
    dd 0xd6550018, 0x03fe4b18, 0x00007fff    ; 09174: v_add3_u32 v24, v24, v37, 0x7fff
    dd 0xbf870001    ; 09180: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364a30ff, 0xffff0000    ; 09184: v_and_b32_e32 v37, 0xffff0000, v24
    dd 0x8b027e49    ; 0918c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff4f    ; 09190: s_cbranch_scc0 65359
    dd 0xcf0c802b, 0x0032001b, 0x32000018    ; 09194: v_dual_mul_f32 v24, s43, v50 :: v_dual_mov_b32 v50, s27
    dd 0xca10001f, 0x3334002f    ; 091a0: v_dual_mov_b32 v51, s31 :: v_dual_mov_b32 v52, s47
    dd 0x7e6a0233    ; 091a8: v_mov_b32_e32 v53, s51
    dd 0xbf870112    ; 091ac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400a, 0x1a021532    ; 091b0: v_pk_mul_f32 v[10:11], v[50:51], v[10:11]
    dd 0xcc284012, 0x1a022534    ; 091b8: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xbf870091    ; 091c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 091c4: v_add_f32_e32 v18, v18, v19
    dd 0x0614250a    ; 091c8: v_add_f32_e32 v10, v10, v18
    dd 0xbf870091    ; 091cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614150b    ; 091d0: v_add_f32_e32 v10, v11, v10
    dd 0x0614310a    ; 091d4: v_add_f32_e32 v10, v10, v24
    dd 0xbf870091    ; 091d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 091dc: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 091e4: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870001    ; 091f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361614ff, 0xffff0000    ; 091f4: v_and_b32_e32 v11, 0xffff0000, v10
    dd 0x8b027e49    ; 091fc: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff35    ; 09200: s_cbranch_scc0 65333
    dd 0xcf0c802b, 0x0010001b, 0x1200000a    ; 09204: v_dual_mul_f32 v10, s43, v16 :: v_dual_mov_b32 v18, s27
    dd 0xca10001f, 0x1332002f    ; 09210: v_dual_mov_b32 v19, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 09218: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 0921c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400e, 0x1a021d12    ; 09220: v_pk_mul_f32 v[14:15], v[18:19], v[14:15]
    dd 0xcc284012, 0x1a024132    ; 09228: v_pk_mul_f32 v[18:19], v[50:51], v[32:33]
    dd 0xbf870091    ; 09230: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202712    ; 09234: v_add_f32_e32 v16, v18, v19
    dd 0x061c210e    ; 09238: v_add_f32_e32 v14, v14, v16
    dd 0xbf870091    ; 0923c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d0f    ; 09240: v_add_f32_e32 v14, v15, v14
    dd 0x0614150e    ; 09244: v_add_f32_e32 v10, v14, v10
    dd 0xbf870091    ; 09248: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210a    ; 0924c: v_bfe_u32 v14, v10, 16, 1
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 09254: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0xbf870001    ; 09260: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361e14ff, 0xffff0000    ; 09264: v_and_b32_e32 v15, 0xffff0000, v10
    dd 0x8b027e51    ; 0926c: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff1b    ; 09270: s_cbranch_scc1 65307
    dd 0x7e140280    ; 09274: v_mov_b32_e32 v10, 0
    dd 0xcf0c3116, 0x0016010c, 0x10000c0e    ; 09278: v_dual_mul_f32 v14, v22, v22 :: v_dual_mul_f32 v16, v12, v12
    dd 0xc8c62914, 0x12123d1e    ; 09284: v_dual_mul_f32 v18, v20, v20 :: v_dual_mul_f32 v19, v30, v30
    dd 0xcf0c3124, 0x00240125, 0x20002518    ; 0928c: v_dual_mul_f32 v24, v36, v36 :: v_dual_mul_f32 v32, v37, v37
    dd 0x1042170b    ; 09298: v_mul_f32_e32 v33, v11, v11
    dd 0xbf8700d4    ; 0929c: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf0c410f, 0x000f010e, 0x0e001032    ; 092a0: v_dual_mul_f32 v50, v15, v15 :: v_dual_add_f32 v14, v14, v16
    dd 0xbf885f9f    ; 092ac: s_wait_alu depctr_va_vdst(5)
    dd 0xd8340048, 0x00000a1c    ; 092b0: ds_store_b32 v28, v10 offset:72
    dd 0xbf88ff83    ; 092b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x0614250e    ; 092bc: v_add_f32_e32 v10, v14, v18
    dd 0x0614270a    ; 092c0: v_add_f32_e32 v10, v10, v19
    dd 0xbf870091    ; 092c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614310a    ; 092c8: v_add_f32_e32 v10, v10, v24
    dd 0x0614410a    ; 092cc: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 092d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614430a    ; 092d4: v_add_f32_e32 v10, v10, v33
    dd 0x0614650a    ; 092d8: v_add_f32_e32 v10, v10, v50
    dd 0xbf880f9f    ; 092dc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340048, 0x00000a1a    ; 092e0: ds_store_b32 v26, v10 offset:72
    dd 0xbf88ff83    ; 092e8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610000a, 0x02052122    ; 092ec: v_bfe_u32 v10, v34, 16, 1
    dd 0x30263290    ; 092f4: v_lshlrev_b32_e32 v19, 16, v25
    dd 0x30242a90    ; 092f8: v_lshlrev_b32_e32 v18, 16, v21
    dd 0x30422290    ; 092fc: v_lshlrev_b32_e32 v33, 16, v17
    dd 0x30401a90    ; 09300: v_lshlrev_b32_e32 v32, 16, v13
    dd 0xd655000e, 0x03fe1522, 0x00007fff    ; 09304: v_add3_u32 v14, v34, v10, 0x7fff
    dd 0x8b027e49    ; 09310: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 09314: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 0931c: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x32400e0a    ; 09320: v_dual_mov_b32 v10, v32 :: v_dual_bitop2_b32 v50, s2, v14 bitop3:0x40
    dd 0xbfa10016    ; 0932c: s_cbranch_scc0 22
    dd 0xcf0c302c, 0x00200030, 0x0e00210a    ; 09330: v_dual_mul_f32 v10, s44, v32 :: v_dual_mul_f32 v14, s48, v33
    dd 0xcf0c3018, 0x0012001c, 0x18001310    ; 0933c: v_dual_mul_f32 v16, s24, v18 :: v_dual_mul_f32 v24, s28, v19
    dd 0xbf870193    ; 09348: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10446428    ; 0934c: v_mul_f32_e32 v34, s40, v50
    dd 0x06141d0a    ; 09350: v_add_f32_e32 v10, v10, v14
    dd 0xbf870091    ; 09354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06141510    ; 09358: v_add_f32_e32 v10, v16, v10
    dd 0x06141518    ; 0935c: v_add_f32_e32 v10, v24, v10
    dd 0xbf870091    ; 09360: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614450a    ; 09364: v_add_f32_e32 v10, v10, v34
    dd 0xd610000e, 0x0205210a    ; 09368: v_bfe_u32 v14, v10, 16, 1
    dd 0xbf870091    ; 09370: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 09374: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 09380: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0xd610000e, 0x02052123    ; 09388: v_bfe_u32 v14, v35, 16, 1
    dd 0x363232ff, 0xffff0000    ; 09390: v_and_b32_e32 v25, 0xffff0000, v25
    dd 0x36302aff, 0xffff0000    ; 09398: v_and_b32_e32 v24, 0xffff0000, v21
    dd 0x362222ff, 0xffff0000    ; 093a0: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x36201aff, 0xffff0000    ; 093a8: v_and_b32_e32 v16, 0xffff0000, v13
    dd 0xd655000e, 0x03fe1d23, 0x00007fff    ; 093b0: v_add3_u32 v14, v35, v14, 0x7fff
    dd 0x8b027e49    ; 093bc: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 093c0: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 093c8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212110, 0x00000002, 0x33400e0d    ; 093cc: v_dual_mov_b32 v13, v16 :: v_dual_bitop2_b32 v51, s2, v14 bitop3:0x40
    dd 0xbfa2003f    ; 093d8: s_cbranch_scc1 63
    dd 0x8b027e49    ; 093dc: s_and_b32 s2, s73, exec_lo
    dd 0x7e1c0321    ; 093e0: v_mov_b32_e32 v14, v33
    dd 0xbfa20054    ; 093e4: s_cbranch_scc1 84
    dd 0x8b027e49    ; 093e8: s_and_b32 s2, s73, exec_lo
    dd 0x7e2a0311    ; 093ec: v_mov_b32_e32 v21, v17
    dd 0xbfa20069    ; 093f0: s_cbranch_scc1 105
    dd 0x8b027e49    ; 093f4: s_and_b32 s2, s73, exec_lo
    dd 0x7e440312    ; 093f8: v_mov_b32_e32 v34, v18
    dd 0xbfa2007e    ; 093fc: s_cbranch_scc1 126
    dd 0x8b027e49    ; 09400: s_and_b32 s2, s73, exec_lo
    dd 0x7e460318    ; 09404: v_mov_b32_e32 v35, v24
    dd 0xbfa20093    ; 09408: s_cbranch_scc1 147
    dd 0x8b027e49    ; 0940c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200a8    ; 09410: s_cbranch_scc1 168
    dd 0x8b027e49    ; 09414: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c2    ; 09418: s_cbranch_scc1 194
    dd 0x8b027e51    ; 0941c: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100dc    ; 09420: s_cbranch_scc0 220
    dd 0x10121424    ; 09424: v_mul_f32_e32 v9, s36, v10
    dd 0x10201c25    ; 09428: v_mul_f32_e32 v16, s37, v14
    dd 0xc8c64426, 0x11122627    ; 0942c: v_dual_mul_f32 v17, s38, v34 :: v_dual_mul_f32 v18, s39, v19
    dd 0x10301a24    ; 09434: v_mul_f32_e32 v24, s36, v13
    dd 0xc8c62a25, 0x20204626    ; 09438: v_dual_mul_f32 v32, s37, v21 :: v_dual_mul_f32 v33, s38, v35
    dd 0xbf870094    ; 09440: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c83227, 0x32082109    ; 09444: v_dual_mul_f32 v50, s39, v25 :: v_dual_add_f32 v9, v9, v16
    dd 0xc9084118, 0x10082309    ; 0944c: v_dual_add_f32 v16, v24, v32 :: v_dual_add_f32 v9, v9, v17
    dd 0xbf870091    ; 09454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9084310, 0x10082509    ; 09458: v_dual_add_f32 v16, v16, v33 :: v_dual_add_f32 v9, v9, v18
    dd 0xc92a6510, 0x10101290    ; 09460: v_dual_add_f32 v16, v16, v50 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbf870091    ; 09468: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00100081, 0x11401112    ; 0946c: v_dual_lshrrev_b32 v18, 16, v16 :: v_dual_bitop2_b32 v17, 1, v17 bitop3:0x40
    dd 0x36242481    ; 09478: v_and_b32_e32 v18, 1, v18
    dd 0xbf870112    ; 0947c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 09480: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550011, 0x03fe2510, 0x00007fff    ; 0948c: v_add3_u32 v17, v16, v18, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 09498: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 094a0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090002, 0x10400912    ; 094a4: v_dual_lshrrev_b32 v18, 16, v9 :: v_dual_bitop2_b32 v16, s2, v9 bitop3:0x40
    dd 0xbf870092    ; 094b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0xffff0000    ; 094b4: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0xcc284020, 0x1a022110    ; 094bc: v_pk_mul_f32 v[32:33], v[16:17], v[16:17]
    dd 0xbf870001    ; 094c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x00210111, 0x09541218    ; 094c8: v_dual_add_f32 v24, v32, v33 :: v_dual_bitop2_b32 v9, v17, v18 bitop3:0x54
    dd 0xbfa000b0    ; 094d4: s_branch 176
    dd 0xc8c6202c, 0x0d0e2230    ; 094d8: v_dual_mul_f32 v13, s44, v16 :: v_dual_mul_f32 v14, s48, v17
    dd 0xc8c63018, 0x1522321c    ; 094e0: v_dual_mul_f32 v21, s24, v24 :: v_dual_mul_f32 v34, s28, v25
    dd 0xbf870092    ; 094e8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x0033010d, 0x0d000e23    ; 094ec: v_dual_mul_f32 v35, s40, v51 :: v_dual_add_f32 v13, v13, v14
    dd 0x061a1b15    ; 094f8: v_add_f32_e32 v13, v21, v13
    dd 0xbf870091    ; 094fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a1b22    ; 09500: v_add_f32_e32 v13, v34, v13
    dd 0x061a470d    ; 09504: v_add_f32_e32 v13, v13, v35
    dd 0xbf870091    ; 09508: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210d    ; 0950c: v_bfe_u32 v14, v13, 16, 1
    dd 0xd655000d, 0x03fe1d0d, 0x00007fff    ; 09514: v_add3_u32 v13, v13, v14, 0x7fff
    dd 0xbf870001    ; 09520: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361a1aff, 0xffff0000    ; 09524: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x8b027e49    ; 0952c: s_and_b32 s2, s73, exec_lo
    dd 0x7e1c0321    ; 09530: v_mov_b32_e32 v14, v33
    dd 0xbfa1ffac    ; 09534: s_cbranch_scc0 65452
    dd 0xc8c6402d, 0x0e144231    ; 09538: v_dual_mul_f32 v14, s45, v32 :: v_dual_mul_f32 v21, s49, v33
    dd 0xc8c62419, 0x2222261d    ; 09540: v_dual_mul_f32 v34, s25, v18 :: v_dual_mul_f32 v35, s29, v19
    dd 0xbf870092    ; 09548: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x0032010e, 0x0e001534    ; 0954c: v_dual_mul_f32 v52, s41, v50 :: v_dual_add_f32 v14, v14, v21
    dd 0x061c1d22    ; 09558: v_add_f32_e32 v14, v34, v14
    dd 0xbf870091    ; 0955c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d23    ; 09560: v_add_f32_e32 v14, v35, v14
    dd 0x061c690e    ; 09564: v_add_f32_e32 v14, v14, v52
    dd 0xbf870091    ; 09568: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100015, 0x0205210e    ; 0956c: v_bfe_u32 v21, v14, 16, 1
    dd 0xd655000e, 0x03fe2b0e, 0x00007fff    ; 09574: v_add3_u32 v14, v14, v21, 0x7fff
    dd 0xbf870001    ; 09580: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361c1cff, 0xffff0000    ; 09584: v_and_b32_e32 v14, 0xffff0000, v14
    dd 0x8b027e49    ; 0958c: s_and_b32 s2, s73, exec_lo
    dd 0x7e2a0311    ; 09590: v_mov_b32_e32 v21, v17
    dd 0xbfa1ff97    ; 09594: s_cbranch_scc0 65431
    dd 0xc8c6202d, 0x15222231    ; 09598: v_dual_mul_f32 v21, s45, v16 :: v_dual_mul_f32 v34, s49, v17
    dd 0xc8c63019, 0x2334321d    ; 095a0: v_dual_mul_f32 v35, s25, v24 :: v_dual_mul_f32 v52, s29, v25
    dd 0xbf870092    ; 095a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x00330115, 0x15002235    ; 095ac: v_dual_mul_f32 v53, s41, v51 :: v_dual_add_f32 v21, v21, v34
    dd 0x062a2b23    ; 095b8: v_add_f32_e32 v21, v35, v21
    dd 0xbf870091    ; 095bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062a2b34    ; 095c0: v_add_f32_e32 v21, v52, v21
    dd 0x062a6b15    ; 095c4: v_add_f32_e32 v21, v21, v53
    dd 0xbf870091    ; 095c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100022, 0x02052115    ; 095cc: v_bfe_u32 v34, v21, 16, 1
    dd 0xd6550015, 0x03fe4515, 0x00007fff    ; 095d4: v_add3_u32 v21, v21, v34, 0x7fff
    dd 0xbf870001    ; 095e0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362a2aff, 0xffff0000    ; 095e4: v_and_b32_e32 v21, 0xffff0000, v21
    dd 0x8b027e49    ; 095ec: s_and_b32 s2, s73, exec_lo
    dd 0x7e440312    ; 095f0: v_mov_b32_e32 v34, v18
    dd 0xbfa1ff82    ; 095f4: s_cbranch_scc0 65410
    dd 0xc8c6402e, 0x22224232    ; 095f8: v_dual_mul_f32 v34, s46, v32 :: v_dual_mul_f32 v35, s50, v33
    dd 0xc8c6241a, 0x3434261e    ; 09600: v_dual_mul_f32 v52, s26, v18 :: v_dual_mul_f32 v53, s30, v19
    dd 0xbf870092    ; 09608: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00320122, 0x22002336    ; 0960c: v_dual_mul_f32 v54, s42, v50 :: v_dual_add_f32 v34, v34, v35
    dd 0x06444534    ; 09618: v_add_f32_e32 v34, v52, v34
    dd 0xbf870091    ; 0961c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06444535    ; 09620: v_add_f32_e32 v34, v53, v34
    dd 0x06446d22    ; 09624: v_add_f32_e32 v34, v34, v54
    dd 0xbf870091    ; 09628: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100023, 0x02052122    ; 0962c: v_bfe_u32 v35, v34, 16, 1
    dd 0xd6550022, 0x03fe4722, 0x00007fff    ; 09634: v_add3_u32 v34, v34, v35, 0x7fff
    dd 0xbf870001    ; 09640: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364444ff, 0xffff0000    ; 09644: v_and_b32_e32 v34, 0xffff0000, v34
    dd 0x8b027e49    ; 0964c: s_and_b32 s2, s73, exec_lo
    dd 0x7e460318    ; 09650: v_mov_b32_e32 v35, v24
    dd 0xbfa1ff6d    ; 09654: s_cbranch_scc0 65389
    dd 0xc8c6202e, 0x23342232    ; 09658: v_dual_mul_f32 v35, s46, v16 :: v_dual_mul_f32 v52, s50, v17
    dd 0xc8c6301a, 0x3536321e    ; 09660: v_dual_mul_f32 v53, s26, v24 :: v_dual_mul_f32 v54, s30, v25
    dd 0xbf870092    ; 09668: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00330123, 0x23003437    ; 0966c: v_dual_mul_f32 v55, s42, v51 :: v_dual_add_f32 v35, v35, v52
    dd 0x06464735    ; 09678: v_add_f32_e32 v35, v53, v35
    dd 0xbf870091    ; 0967c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06464736    ; 09680: v_add_f32_e32 v35, v54, v35
    dd 0x06466f23    ; 09684: v_add_f32_e32 v35, v35, v55
    dd 0xbf870091    ; 09688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100034, 0x02052123    ; 0968c: v_bfe_u32 v52, v35, 16, 1
    dd 0xd6550023, 0x03fe6923, 0x00007fff    ; 09694: v_add3_u32 v35, v35, v52, 0x7fff
    dd 0xbf870001    ; 096a0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364646ff, 0xffff0000    ; 096a4: v_and_b32_e32 v35, 0xffff0000, v35
    dd 0x8b027e49    ; 096ac: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff58    ; 096b0: s_cbranch_scc0 65368
    dd 0xcf0c802b, 0x0032001b, 0x34000032    ; 096b4: v_dual_mul_f32 v50, s43, v50 :: v_dual_mov_b32 v52, s27
    dd 0xca10001f, 0x3536002f    ; 096c0: v_dual_mov_b32 v53, s31 :: v_dual_mov_b32 v54, s47
    dd 0x7e6e0233    ; 096c8: v_mov_b32_e32 v55, s51
    dd 0xbf870112    ; 096cc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284012, 0x1a022534    ; 096d0: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xcc284020, 0x1a024136    ; 096d8: v_pk_mul_f32 v[32:33], v[54:55], v[32:33]
    dd 0xbf870091    ; 096e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06404320    ; 096e4: v_add_f32_e32 v32, v32, v33
    dd 0x06244112    ; 096e8: v_add_f32_e32 v18, v18, v32
    dd 0xbf870091    ; 096ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242513    ; 096f0: v_add_f32_e32 v18, v19, v18
    dd 0x06246512    ; 096f4: v_add_f32_e32 v18, v18, v50
    dd 0xbf870091    ; 096f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 096fc: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 09704: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 09710: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362624ff, 0xffff0000    ; 09714: v_and_b32_e32 v19, 0xffff0000, v18
    dd 0x8b027e49    ; 0971c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff3e    ; 09720: s_cbranch_scc0 65342
    dd 0xcf0c802b, 0x0033001b, 0x20000012    ; 09724: v_dual_mul_f32 v18, s43, v51 :: v_dual_mov_b32 v32, s27
    dd 0xca10001f, 0x2132002f    ; 09730: v_dual_mov_b32 v33, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 09738: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 0973c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284018, 0x1a023120    ; 09740: v_pk_mul_f32 v[24:25], v[32:33], v[24:25]
    dd 0xcc284010, 0x1a022132    ; 09748: v_pk_mul_f32 v[16:17], v[50:51], v[16:17]
    dd 0xbf870091    ; 09750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202310    ; 09754: v_add_f32_e32 v16, v16, v17
    dd 0x06202118    ; 09758: v_add_f32_e32 v16, v24, v16
    dd 0xbf870091    ; 0975c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202119    ; 09760: v_add_f32_e32 v16, v25, v16
    dd 0x06202510    ; 09764: v_add_f32_e32 v16, v16, v18
    dd 0xbf870091    ; 09768: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100011, 0x02052110    ; 0976c: v_bfe_u32 v17, v16, 16, 1
    dd 0xd6550010, 0x03fe2310, 0x00007fff    ; 09774: v_add3_u32 v16, v16, v17, 0x7fff
    dd 0xbf870001    ; 09780: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363220ff, 0xffff0000    ; 09784: v_and_b32_e32 v25, 0xffff0000, v16
    dd 0x8b027e51    ; 0978c: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff24    ; 09790: s_cbranch_scc1 65316
    dd 0x7e300280    ; 09794: v_mov_b32_e32 v24, 0
    dd 0xbe8c0054    ; 09798: s_mov_b32 s12, s84
    dd 0xc8c6150a, 0x10101b0d    ; 0979c: v_dual_mul_f32 v16, v10, v10 :: v_dual_mul_f32 v17, v13, v13
    dd 0xcf0c310e, 0x000e0115, 0x20001512    ; 097a4: v_dual_mul_f32 v18, v14, v14 :: v_dual_mul_f32 v32, v21, v21
    dd 0xc8c64522, 0x21324723    ; 097b0: v_dual_mul_f32 v33, v34, v34 :: v_dual_mul_f32 v50, v35, v35
    dd 0xd6100033, 0x02052113    ; 097b8: v_bfe_u32 v51, v19, 16, 1
    dd 0x10682713    ; 097c0: v_mul_f32_e32 v52, v19, v19
    dd 0xd6100035, 0x0205210b    ; 097c4: v_bfe_u32 v53, v11, 16, 1
    dd 0xd6100036, 0x0205211f    ; 097cc: v_bfe_u32 v54, v31, 16, 1
    dd 0xd6100037, 0x0205211b    ; 097d4: v_bfe_u32 v55, v27, 16, 1
    dd 0xd6100038, 0x0205211d    ; 097dc: v_bfe_u32 v56, v29, 16, 1
    dd 0xd6100039, 0x02052117    ; 097e4: v_bfe_u32 v57, v23, 16, 1
    dd 0xd610003a, 0x0205210f    ; 097ec: v_bfe_u32 v58, v15, 16, 1
    dd 0xd610003b, 0x02052119    ; 097f4: v_bfe_u32 v59, v25, 16, 1
    dd 0x10783319    ; 097fc: v_mul_f32_e32 v60, v25, v25
    dd 0xd610003d, 0x02052122    ; 09800: v_bfe_u32 v61, v34, 16, 1
    dd 0xd610003e, 0x02052124    ; 09808: v_bfe_u32 v62, v36, 16, 1
    dd 0xd610003f, 0x02052130    ; 09810: v_bfe_u32 v63, v48, 16, 1
    dd 0xd6100040, 0x0205212c    ; 09818: v_bfe_u32 v64, v44, 16, 1
    dd 0xd6100041, 0x0205212d    ; 09820: v_bfe_u32 v65, v45, 16, 1
    dd 0xd6100045, 0x02052131    ; 09828: v_bfe_u32 v69, v49, 16, 1
    dd 0xd6100046, 0x02052125    ; 09830: v_bfe_u32 v70, v37, 16, 1
    dd 0xd6100047, 0x02052123    ; 09838: v_bfe_u32 v71, v35, 16, 1
    dd 0xd6100048, 0x0205210e    ; 09840: v_bfe_u32 v72, v14, 16, 1
    dd 0xd6100049, 0x02052114    ; 09848: v_bfe_u32 v73, v20, 16, 1
    dd 0xd610004a, 0x0205212e    ; 09850: v_bfe_u32 v74, v46, 16, 1
    dd 0xd610004b, 0x0205212a    ; 09858: v_bfe_u32 v75, v42, 16, 1
    dd 0xd610004c, 0x0205212b    ; 09860: v_bfe_u32 v76, v43, 16, 1
    dd 0xd610004d, 0x0205212f    ; 09868: v_bfe_u32 v77, v47, 16, 1
    dd 0xd610004e, 0x0205211e    ; 09870: v_bfe_u32 v78, v30, 16, 1
    dd 0xd610004f, 0x02052115    ; 09878: v_bfe_u32 v79, v21, 16, 1
    dd 0xd6100050, 0x0205210a    ; 09880: v_bfe_u32 v80, v10, 16, 1
    dd 0xd6100051, 0x02052116    ; 09888: v_bfe_u32 v81, v22, 16, 1
    dd 0xd6100052, 0x02052126    ; 09890: v_bfe_u32 v82, v38, 16, 1
    dd 0xd6100053, 0x02052128    ; 09898: v_bfe_u32 v83, v40, 16, 1
    dd 0xd6100054, 0x02052129    ; 098a0: v_bfe_u32 v84, v41, 16, 1
    dd 0xd6100055, 0x02052127    ; 098a8: v_bfe_u32 v85, v39, 16, 1
    dd 0xd6100056, 0x0205210c    ; 098b0: v_bfe_u32 v86, v12, 16, 1
    dd 0xd6100057, 0x0205210d    ; 098b8: v_bfe_u32 v87, v13, 16, 1
    dd 0x30020281    ; 098c0: v_lshlrev_b32_e32 v1, 1, v1
    dd 0x06202310    ; 098c4: v_add_f32_e32 v16, v16, v17
    dd 0xd6550011, 0x03fe6713, 0x00007fff    ; 098c8: v_add3_u32 v17, v19, v51, 0x7fff
    dd 0xd655000b, 0x03fe6b0b, 0x00007fff    ; 098d4: v_add3_u32 v11, v11, v53, 0x7fff
    dd 0xd6550013, 0x03fe6d1f, 0x00007fff    ; 098e0: v_add3_u32 v19, v31, v54, 0x7fff
    dd 0xd6350001, 0x0405fe4e, 0x00001020    ; 098ec: v_mad_u32 v1, s78, 0x1020, v1
    dd 0xd655001b, 0x03fe6f1b, 0x00007fff    ; 098f8: v_add3_u32 v27, v27, v55, 0x7fff
    dd 0xd655001d, 0x03fe711d, 0x00007fff    ; 09904: v_add3_u32 v29, v29, v56, 0x7fff
    dd 0xd6550017, 0x03fe7317, 0x00007fff    ; 09910: v_add3_u32 v23, v23, v57, 0x7fff
    dd 0xd655000f, 0x03fe750f, 0x00007fff    ; 0991c: v_add3_u32 v15, v15, v58, 0x7fff
    dd 0xd6550019, 0x03fe7719, 0x00007fff    ; 09928: v_add3_u32 v25, v25, v59, 0x7fff
    dd 0xd655001f, 0x03fe7b22, 0x00007fff    ; 09934: v_add3_u32 v31, v34, v61, 0x7fff
    dd 0xd6550022, 0x03fe7d24, 0x00007fff    ; 09940: v_add3_u32 v34, v36, v62, 0x7fff
    dd 0xd6550024, 0x03fe7f30, 0x00007fff    ; 0994c: v_add3_u32 v36, v48, v63, 0x7fff
    dd 0xd655002c, 0x03fe812c, 0x00007fff    ; 09958: v_add3_u32 v44, v44, v64, 0x7fff
    dd 0xd655002d, 0x03fe832d, 0x00007fff    ; 09964: v_add3_u32 v45, v45, v65, 0x7fff
    dd 0xd6550030, 0x03fe8b31, 0x00007fff    ; 09970: v_add3_u32 v48, v49, v69, 0x7fff
    dd 0xd6550025, 0x03fe8d25, 0x00007fff    ; 0997c: v_add3_u32 v37, v37, v70, 0x7fff
    dd 0xd6550023, 0x03fe8f23, 0x00007fff    ; 09988: v_add3_u32 v35, v35, v71, 0x7fff
    dd 0xd655000e, 0x03fe910e, 0x00007fff    ; 09994: v_add3_u32 v14, v14, v72, 0x7fff
    dd 0xd6550014, 0x03fe9314, 0x00007fff    ; 099a0: v_add3_u32 v20, v20, v73, 0x7fff
    dd 0xd655002e, 0x03fe952e, 0x00007fff    ; 099ac: v_add3_u32 v46, v46, v74, 0x7fff
    dd 0xd655002a, 0x03fe972a, 0x00007fff    ; 099b8: v_add3_u32 v42, v42, v75, 0x7fff
    dd 0xd655002b, 0x03fe992b, 0x00007fff    ; 099c4: v_add3_u32 v43, v43, v76, 0x7fff
    dd 0xd655002f, 0x03fe9b2f, 0x00007fff    ; 099d0: v_add3_u32 v47, v47, v77, 0x7fff
    dd 0xd655001e, 0x03fe9d1e, 0x00007fff    ; 099dc: v_add3_u32 v30, v30, v78, 0x7fff
    dd 0xd6550015, 0x03fe9f15, 0x00007fff    ; 099e8: v_add3_u32 v21, v21, v79, 0x7fff
    dd 0xd655000a, 0x03fea10a, 0x00007fff    ; 099f4: v_add3_u32 v10, v10, v80, 0x7fff
    dd 0xd6550016, 0x03fea316, 0x00007fff    ; 09a00: v_add3_u32 v22, v22, v81, 0x7fff
    dd 0xd6550026, 0x03fea526, 0x00007fff    ; 09a0c: v_add3_u32 v38, v38, v82, 0x7fff
    dd 0xd6550028, 0x03fea728, 0x00007fff    ; 09a18: v_add3_u32 v40, v40, v83, 0x7fff
    dd 0xd6550029, 0x03fea929, 0x00007fff    ; 09a24: v_add3_u32 v41, v41, v84, 0x7fff
    dd 0xd6550027, 0x03feab27, 0x00007fff    ; 09a30: v_add3_u32 v39, v39, v85, 0x7fff
    dd 0xd6550031, 0x03fead0c, 0x00007fff    ; 09a3c: v_add3_u32 v49, v12, v86, 0x7fff
    dd 0xd6550033, 0x03feaf0d, 0x00007fff    ; 09a48: v_add3_u32 v51, v13, v87, 0x7fff
    dd 0xc92a2510, 0x0c0c2290    ; 09a54: v_dual_add_f32 v12, v16, v18 :: v_dual_lshrrev_b32 v13, 16, v17
    dd 0x32201690    ; 09a5c: v_lshrrev_b32_e32 v16, 16, v11
    dd 0x32162690    ; 09a60: v_lshrrev_b32_e32 v11, 16, v19
    dd 0x32223690    ; 09a64: v_lshrrev_b32_e32 v17, 16, v27
    dd 0xcf555090, 0x001f0090, 0x13002212    ; 09a68: v_dual_lshrrev_b32 v18, 16, v31 :: v_dual_lshrrev_b32 v19, 16, v34
    dd 0x32364890    ; 09a74: v_lshrrev_b32_e32 v27, 16, v36
    dd 0xcf555090, 0x002c0090, 0x22000e1f    ; 09a78: v_dual_lshrrev_b32 v31, 16, v44 :: v_dual_lshrrev_b32 v34, 16, v14
    dd 0xcf555090, 0x00140090, 0x24002e14    ; 09a84: v_dual_lshrrev_b32 v20, 16, v20 :: v_dual_lshrrev_b32 v36, 16, v46
    dd 0x32545490    ; 09a90: v_lshrrev_b32_e32 v42, 16, v42
    dd 0x32581490    ; 09a94: v_lshrrev_b32_e32 v44, 16, v10
    dd 0x325c2c90    ; 09a98: v_lshrrev_b32_e32 v46, 16, v22
    dd 0xcf555090, 0x00260090, 0x16002826    ; 09a9c: v_dual_lshrrev_b32 v38, 16, v38 :: v_dual_lshrrev_b32 v22, 16, v40
    dd 0x0640410c    ; 09aa8: v_add_f32_e32 v32, v12, v32
    dd 0xf4102080, 0xf8000048    ; 09aac: s_load_b64 s[2:3], s[0:1], 0x48 nv
    dd 0xd657000a, 0x0445ff1d, 0xffff0000    ; 09ab4: v_and_or_b32 v10, v29, 0xffff0000, v17
    dd 0xd657000b, 0x042dff17, 0xffff0000    ; 09ac0: v_and_or_b32 v11, v23, 0xffff0000, v11
    dd 0xd657000c, 0x0441ff0f, 0xffff0000    ; 09acc: v_and_or_b32 v12, v15, 0xffff0000, v16
    dd 0xd657000d, 0x0435ff19, 0xffff0000    ; 09ad8: v_and_or_b32 v13, v25, 0xffff0000, v13
    dd 0xd657000e, 0x047dff2d, 0xffff0000    ; 09ae4: v_and_or_b32 v14, v45, 0xffff0000, v31
    dd 0xd657000f, 0x046dff30, 0xffff0000    ; 09af0: v_and_or_b32 v15, v48, 0xffff0000, v27
    dd 0xd6570010, 0x044dff25, 0xffff0000    ; 09afc: v_and_or_b32 v16, v37, 0xffff0000, v19
    dd 0xd6570011, 0x0449ff23, 0xffff0000    ; 09b08: v_and_or_b32 v17, v35, 0xffff0000, v18
    dd 0xd6570012, 0x04a9ff2b, 0xffff0000    ; 09b14: v_and_or_b32 v18, v43, 0xffff0000, v42
    dd 0xd6570013, 0x0491ff2f, 0xffff0000    ; 09b20: v_and_or_b32 v19, v47, 0xffff0000, v36
    dd 0xd6570014, 0x0451ff1e, 0xffff0000    ; 09b2c: v_and_or_b32 v20, v30, 0xffff0000, v20
    dd 0xd6570015, 0x0489ff15, 0xffff0000    ; 09b38: v_and_or_b32 v21, v21, 0xffff0000, v34
    dd 0xd6570016, 0x0459ff29, 0xffff0000    ; 09b44: v_and_or_b32 v22, v41, 0xffff0000, v22
    dd 0xbf88ef9f    ; 09b50: s_wait_alu depctr_va_vdst(14)
    dd 0xd834006c, 0x0000181c    ; 09b54: ds_store_b32 v28, v24 offset:108
    dd 0xd6570017, 0x0499ff27, 0xffff0000    ; 09b5c: v_and_or_b32 v23, v39, 0xffff0000, v38
    dd 0xbf88ff83    ; 09b68: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6570018, 0x04b9ff31, 0xffff0000    ; 09b6c: v_and_or_b32 v24, v49, 0xffff0000, v46
    dd 0xd6570019, 0x04b1ff33, 0xffff0000    ; 09b78: v_and_or_b32 v25, v51, 0xffff0000, v44
    dd 0x06364320    ; 09b84: v_add_f32_e32 v27, v32, v33
    dd 0xbfc70000    ; 09b88: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 09b8c: s_cmp_eq_u64 s[2:3], 0
    dd 0xbf870091    ; 09b90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0636651b    ; 09b94: v_add_f32_e32 v27, v27, v50
    dd 0x0636691b    ; 09b98: v_add_f32_e32 v27, v27, v52
    dd 0xbf870001    ; 09b9c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0636791b    ; 09ba0: v_add_f32_e32 v27, v27, v60
    dd 0xbf880f9f    ; 09ba4: s_wait_alu depctr_va_vdst(0)
    dd 0xd834006c, 0x00001b1a    ; 09ba8: ds_store_b32 v26, v27 offset:108
    dd 0xdb7c2400, 0x00001601    ; 09bb0: ds_store_b128 v1, v[22:25] offset:9216
    dd 0xdb7c2800, 0x00001201    ; 09bb8: ds_store_b128 v1, v[18:21] offset:10240
    dd 0xdb7c2c00, 0x00000e01    ; 09bc0: ds_store_b128 v1, v[14:17] offset:11264
    dd 0xdb7c3000, 0x00000a01    ; 09bc8: ds_store_b128 v1, v[10:13] offset:12288
    dd 0xbfa20014    ; 09bd0: s_cbranch_scc1 20
    dd 0xa9824c02    ; 09bd4: s_add_nc_u64 s[2:3], s[2:3], s[76:77]
    dd 0x84048144    ; 09bd8: s_lshl_b32 s4, s68, 1
    dd 0xbe850080    ; 09bdc: s_mov_b32 s5, 0
    dd 0xbf8704a9    ; 09be0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xa9820402    ; 09be4: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xbec90005    ; 09be8: s_mov_b32 s73, s5
    dd 0xa9824802    ; 09bec: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0xbf850003    ; 09bf0: s_clause 0x3
    dd 0xee074002, 0x0b000000, 0x00000044    ; 09bf4: global_store_b128 v68, v[22:25], s[2:3]
    dd 0xee074002, 0x09000000, 0x00280044    ; 09c00: global_store_b128 v68, v[18:21], s[2:3] offset:10240
    dd 0xee074002, 0x07000000, 0x00500044    ; 09c0c: global_store_b128 v68, v[14:17], s[2:3] offset:20480
    dd 0xee074002, 0x05000000, 0x00780044    ; 09c18: global_store_b128 v68, v[10:13], s[2:3] offset:30720
    dd 0xbfc50000    ; 09c24: s_wait_xcnt 0x0
    dd 0x8b027e51    ; 09c28: s_and_b32 s2, s81, exec_lo
    dd 0xbfa10010    ; 09c2c: s_cbranch_scc0 16
    dd 0xf4102080, 0xf8000080    ; 09c30: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0xaa84ff4a, 0x00002800    ; 09c38: s_mul_u64 s[4:5], s[74:75], 0x2800
    dd 0x84068144    ; 09c40: s_lshl_b32 s6, s68, 1
    dd 0xbe870080    ; 09c44: s_mov_b32 s7, 0
    dd 0xbf8704b9    ; 09c48: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbec90007    ; 09c4c: s_mov_b32 s73, s7
    dd 0xbfc70000    ; 09c50: s_wait_kmcnt 0x0
    dd 0xa9820402    ; 09c54: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xa9820602    ; 09c58: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf870009    ; 09c5c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9824802    ; 09c60: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0xee074002, 0x03000000, 0x00000044    ; 09c64: global_store_b128 v68, v[6:9], s[2:3]
    dd 0xbfc50000    ; 09c70: s_wait_xcnt 0x0
    dd 0x8c025150    ; 09c74: s_or_b32 s2, s80, s81
    dd 0xbf870009    ; 09c78: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 09c7c: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10f49    ; 09c80: s_cbranch_scc0 3913
    dd 0xbfc60000    ; 09c84: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 09c88: s_barrier_signal -1
    dd 0xbfc00000    ; 09c8c: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 09c90: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3634009f    ; 09c94: v_and_b32_e32 v26, 31, v0
    dd 0x7c9800ff, 0x00000100    ; 09c98: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0xbf870002    ; 09ca0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0002, 0x02023488    ; 09ca4: v_cmp_gt_u32_e64 s2, 8, v26
    dd 0x8b03026a    ; 09cac: s_and_b32 s3, vcc_lo, s2
    dd 0xbf94ffff    ; 09cb0: s_barrier_wait 0xffff
    dd 0xbe822003    ; 09cb4: s_and_saveexec_b32 s2, s3
    dd 0xbfa50071    ; 09cb8: s_cbranch_execz 113
    dd 0x360200ff, 0x000000e0    ; 09cbc: v_and_b32_e32 v1, 0xe0, v0
    dd 0xcf452082, 0x001a009f, 0x0a54001b    ; 09cc4: v_dual_lshlrev_b32 v27, 2, v26 :: v_dual_bitop2_b32 v10, 31, v0 bitop3:0x54
    dd 0xbf870112    ; 09cd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x161602a4    ; 09cd4: v_mul_u32_u24_e32 v11, 36, v1
    dd 0xd60b000a, 0x046d490a    ; 09cd8: v_mad_u32_u24 v10, v10, 36, v27
    dd 0xbf870002    ; 09ce0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3850171b    ; 09ce4: v_or_b32_e32 v40, v27, v11
    dd 0xbf881f9f    ; 09ce8: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x2a00000a    ; 09cec: ds_load_b32 v42, v10
    dd 0xbf880f83    ; 09cf4: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8dc0900, 0x0a000028    ; 09cf8: ds_load_2addr_b32 v[10:11], v40 offset1:9
    dd 0xd8dc1b12, 0x0c000028    ; 09d00: ds_load_2addr_b32 v[12:13], v40 offset0:18 offset1:27
    dd 0xd8dc2d24, 0x0e000028    ; 09d08: ds_load_2addr_b32 v[14:15], v40 offset0:36 offset1:45
    dd 0xd8dc3f36, 0x10000028    ; 09d10: ds_load_2addr_b32 v[16:17], v40 offset0:54 offset1:63
    dd 0xd8dc5148, 0x12000028    ; 09d18: ds_load_2addr_b32 v[18:19], v40 offset0:72 offset1:81
    dd 0xd8dc635a, 0x14000028    ; 09d20: ds_load_2addr_b32 v[20:21], v40 offset0:90 offset1:99
    dd 0xd8dc756c, 0x16000028    ; 09d28: ds_load_2addr_b32 v[22:23], v40 offset0:108 offset1:117
    dd 0xd8dc877e, 0x18000028    ; 09d30: ds_load_2addr_b32 v[24:25], v40 offset0:126 offset1:135
    dd 0xd8dc9990, 0x1c000028    ; 09d38: ds_load_2addr_b32 v[28:29], v40 offset0:144 offset1:153
    dd 0xd8dcaba2, 0x1e000028    ; 09d40: ds_load_2addr_b32 v[30:31], v40 offset0:162 offset1:171
    dd 0xd8dcbdb4, 0x20000028    ; 09d48: ds_load_2addr_b32 v[32:33], v40 offset0:180 offset1:189
    dd 0xd8dccfc6, 0x22000028    ; 09d50: ds_load_2addr_b32 v[34:35], v40 offset0:198 offset1:207
    dd 0xd8dce1d8, 0x24000028    ; 09d58: ds_load_2addr_b32 v[36:37], v40 offset0:216 offset1:225
    dd 0xd8dcf3ea, 0x26000028    ; 09d60: ds_load_2addr_b32 v[38:39], v40 offset0:234 offset1:243
    dd 0xd8d80438, 0x2b000028    ; 09d68: ds_load_b32 v43, v40 offset:1080
    dd 0xbf88ff83    ; 09d70: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a5050ff, 0x00000200    ; 09d74: v_add_nc_u32_e32 v40, 0x200, v40
    dd 0xbf880f9f    ; 09d7c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc857c, 0x28000028    ; 09d80: ds_load_2addr_b32 v[40:41], v40 offset0:124 offset1:133
    dd 0xbfc6000f    ; 09d88: s_wait_dscnt 0xf
    dd 0xc9081480, 0x0a0a1680    ; 09d8c: v_dual_add_f32 v10, 0, v10 :: v_dual_add_f32 v11, 0, v11
    dd 0xd6550001, 0x03fe3701, 0x00013c80    ; 09d94: v_add3_u32 v1, v1, v27, 0x13c80
    dd 0xbfc6000e    ; 09da0: s_wait_dscnt 0xe
    dd 0xbf8700a2    ; 09da4: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908190a, 0x0a0a1b0b    ; 09da8: v_dual_add_f32 v10, v10, v12 :: v_dual_add_f32 v11, v11, v13
    dd 0xbfc6000d    ; 09db0: s_wait_dscnt 0xd
    dd 0xc9081d0a, 0x0a0a1f0b    ; 09db4: v_dual_add_f32 v10, v10, v14 :: v_dual_add_f32 v11, v11, v15
    dd 0xbfc6000c    ; 09dbc: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 09dc0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908210a, 0x0a0a230b    ; 09dc4: v_dual_add_f32 v10, v10, v16 :: v_dual_add_f32 v11, v11, v17
    dd 0xbfc6000b    ; 09dcc: s_wait_dscnt 0xb
    dd 0xc908250a, 0x0a0a270b    ; 09dd0: v_dual_add_f32 v10, v10, v18 :: v_dual_add_f32 v11, v11, v19
    dd 0xbfc6000a    ; 09dd8: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 09ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908290a, 0x0a0a2b0b    ; 09de0: v_dual_add_f32 v10, v10, v20 :: v_dual_add_f32 v11, v11, v21
    dd 0xbfc60009    ; 09de8: s_wait_dscnt 0x9
    dd 0xc9082d0a, 0x0a0a2f0b    ; 09dec: v_dual_add_f32 v10, v10, v22 :: v_dual_add_f32 v11, v11, v23
    dd 0xbfc60008    ; 09df4: s_wait_dscnt 0x8
    dd 0xbf8700a1    ; 09df8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908310a, 0x0a0a330b    ; 09dfc: v_dual_add_f32 v10, v10, v24 :: v_dual_add_f32 v11, v11, v25
    dd 0xbfc60007    ; 09e04: s_wait_dscnt 0x7
    dd 0xc908390a, 0x0a0a3b0b    ; 09e08: v_dual_add_f32 v10, v10, v28 :: v_dual_add_f32 v11, v11, v29
    dd 0xbfc60006    ; 09e10: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 09e14: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083d0a, 0x0a0a3f0b    ; 09e18: v_dual_add_f32 v10, v10, v30 :: v_dual_add_f32 v11, v11, v31
    dd 0xbfc60005    ; 09e20: s_wait_dscnt 0x5
    dd 0xc908410a, 0x0a0a430b    ; 09e24: v_dual_add_f32 v10, v10, v32 :: v_dual_add_f32 v11, v11, v33
    dd 0xbfc60004    ; 09e2c: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 09e30: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908450a, 0x0a0a470b    ; 09e34: v_dual_add_f32 v10, v10, v34 :: v_dual_add_f32 v11, v11, v35
    dd 0xbfc60003    ; 09e3c: s_wait_dscnt 0x3
    dd 0xc908490a, 0x0a0a4b0b    ; 09e40: v_dual_add_f32 v10, v10, v36 :: v_dual_add_f32 v11, v11, v37
    dd 0xbfc60002    ; 09e48: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 09e4c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084d0a, 0x0a0a4f0b    ; 09e50: v_dual_add_f32 v10, v10, v38 :: v_dual_add_f32 v11, v11, v39
    dd 0xbfc60000    ; 09e58: s_wait_dscnt 0x0
    dd 0xc908510a, 0x0a0a530b    ; 09e5c: v_dual_add_f32 v10, v10, v40 :: v_dual_add_f32 v11, v11, v41
    dd 0xbf870091    ; 09e64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc908570a, 0x0a0a550b    ; 09e68: v_dual_add_f32 v10, v10, v43 :: v_dual_add_f32 v11, v11, v42
    dd 0x0614170a    ; 09e70: v_add_f32_e32 v10, v10, v11
    dd 0xbf880f9f    ; 09e74: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000a01    ; 09e78: ds_store_b32 v1, v10
    dd 0x8c7e027e    ; 09e80: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 09e84: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e50    ; 09e88: s_and_b32 s2, s80, exec_lo
    dd 0xbfa109d4    ; 09e8c: s_cbranch_scc0 2516
    dd 0x7e040500    ; 09e90: v_readfirstlane_b32 s2, v0
    dd 0xbe880088    ; 09e94: s_mov_b32 s8, 8
    dd 0xbf88ff83    ; 09e98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552084, 0x001a008f, 0x0140001b    ; 09e9c: v_dual_lshrrev_b32 v27, 4, v26 :: v_dual_bitop2_b32 v1, 15, v0 bitop3:0x40
    dd 0x36140083    ; 09ea8: v_and_b32_e32 v10, 3, v0
    dd 0x85038502    ; 09eac: s_lshr_b32 s3, s2, 5
    dd 0xbf8700a9    ; 09eb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x84058803    ; 09eb4: s_lshl_b32 s5, s3, 8
    dd 0x9624ff03, 0x00001200    ; 09eb8: s_mul_i32 s36, s3, 0x1200
    dd 0x161614ff, 0x00001020    ; 09ec0: v_mul_u32_u24_e32 v11, 0x1020, v10
    dd 0x8b04ff05, 0x00000100    ; 09ec8: s_and_b32 s4, s5, 0x100
    dd 0x30143684    ; 09ed0: v_lshlrev_b32_e32 v10, 4, v27
    dd 0xbf08ff02, 0x0000007f    ; 09ed4: s_cmp_gt_u32 s2, 0x7f
    dd 0xbfa206a4    ; 09edc: s_cbranch_scc1 1700
    dd 0xbfcb0003    ; 09ee0: s_wait_tensorcnt 0x3
    dd 0xd6460010, 0x042d1403    ; 09ee4: v_lshl_add_u32 v16, s3, 10, v11
    dd 0x30180087    ; 09eec: v_lshlrev_b32_e32 v12, 7, v0
    dd 0xd60b001c, 0x0091ff01, 0x00000090    ; 09ef0: v_mad_u32_u24 v28, v1, 0x90, s36
    dd 0xbe940081    ; 09efc: s_mov_b32 s20, 1
    dd 0x84058105    ; 09f00: s_lshl_b32 s5, s5, 1
    dd 0x8115ff24, 0x00006480    ; 09f04: s_add_co_i32 s21, s36, 0x6480
    dd 0xd655001e, 0x04280b0b    ; 09f0c: v_add3_u32 v30, v11, s5, v10
    dd 0x361618ff, 0x00000200    ; 09f14: v_and_b32_e32 v11, 0x200, v12
    dd 0xd646001d, 0x04710b1b    ; 09f1c: v_lshl_add_u32 v29, v27, 5, v28
    dd 0x8119ff24, 0x0000f480    ; 09f24: s_add_co_i32 s25, s36, 0xf480
    dd 0xbf881f9f    ; 09f2c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2400, 0x0c00001e    ; 09f30: ds_load_b128 v[12:15], v30 offset:9216
    dd 0xd655001f, 0x042a1710    ; 09f38: v_add3_u32 v31, v16, v11, v10
    dd 0xbf881f9f    ; 09f40: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6480, 0x2000001d    ; 09f44: ds_load_b128 v[32:35], v29 offset:25728
    dd 0xdbfc6490, 0x2400001d    ; 09f4c: ds_load_b128 v[36:39], v29 offset:25744
    dd 0xdbfcf480, 0x2800001d    ; 09f54: ds_load_b128 v[40:43], v29 offset:62592
    dd 0xdbfcf490, 0x2c00001d    ; 09f5c: ds_load_b128 v[44:47], v29 offset:62608
    dd 0xbf880f9f    ; 09f64: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x3000001f    ; 09f68: ds_load_b128 v[48:51], v31 offset:9216
    dd 0x85058602    ; 09f70: s_lshr_b32 s5, s2, 6
    dd 0xbea30080    ; 09f74: s_mov_b32 s35, 0
    dd 0x9602ff03, 0x00005000    ; 09f78: s_mul_i32 s2, s3, 0x5000
    dd 0xbe900090    ; 09f80: s_mov_b32 s16, 16
    dd 0x9622ff05, 0x00005000    ; 09f84: s_mul_i32 s34, s5, 0x5000
    dd 0xbe830023    ; 09f8c: s_mov_b32 s3, s35
    dd 0xbe8500ff, 0xffff0000    ; 09f90: s_mov_b32 s5, 0xffff0000
    dd 0xbfc60005    ; 09f98: s_wait_dscnt 0x5
    dd 0xcf452090, 0x000c0005, 0x0b400c0a    ; 09f9c: v_dual_lshlrev_b32 v10, 16, v12 :: v_dual_bitop2_b32 v11, s5, v12 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 09fa8: s_mov_b32 s5, 0xffff0000
    dd 0xbf8704a9    ; 09fb0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000d0005, 0x35400d34    ; 09fb4: v_dual_lshlrev_b32 v52, 16, v13 :: v_dual_bitop2_b32 v53, s5, v13 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 09fc0: s_mov_b32 s5, 0xffff0000
    dd 0xcf452090, 0x000e0005, 0x37400e36    ; 09fc8: v_dual_lshlrev_b32 v54, 16, v14 :: v_dual_bitop2_b32 v55, s5, v14 bitop3:0x40
    dd 0xbfc60004    ; 09fd4: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1a02410a    ; 09fd8: v_wmma_f32_16x16x4_f32 v[18:25], v[10:11], v[32:33], 0
    dd 0xbe8500ff, 0xffff0000    ; 09fe0: s_mov_b32 s5, 0xffff0000
    dd 0xbf8704d9    ; 09fe8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x000f0005, 0x21400f20    ; 09fec: v_dual_lshlrev_b32 v32, 16, v15 :: v_dual_bitop2_b32 v33, s5, v15 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 09ff8: s_mov_b32 s5, 0xffff0000
    dd 0xbfc60000    ; 0a000: s_wait_dscnt 0x0
    dd 0xcf452090, 0x00300005, 0x39403038    ; 0a004: v_dual_lshlrev_b32 v56, 16, v48 :: v_dual_bitop2_b32 v57, s5, v48 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a010: s_mov_b32 s5, 0xffff0000
    dd 0xcf452090, 0x00310005, 0x31403130    ; 0a018: v_dual_lshlrev_b32 v48, 16, v49 :: v_dual_bitop2_b32 v49, s5, v49 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a024: s_mov_b32 s5, 0xffff0000
    dd 0xbf8704b9    ; 0a02c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00320005, 0x3b40323a    ; 0a030: v_dual_lshlrev_b32 v58, 16, v50 :: v_dual_bitop2_b32 v59, s5, v50 bitop3:0x40
    dd 0xcc5d000a, 0x1a025138    ; 0a03c: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[40:41], 0
    dd 0xbe8500ff, 0xffff0000    ; 0a044: s_mov_b32 s5, 0xffff0000
    dd 0xcf452090, 0x00330005, 0x29403328    ; 0a04c: v_dual_lshlrev_b32 v40, 16, v51 :: v_dual_bitop2_b32 v41, s5, v51 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4534    ; 0a058: v_wmma_f32_16x16x4_f32 v[18:25], v[52:53], v[34:35], v[18:25]
    dd 0xbf870113    ; 0a060: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5530    ; 0a064: v_wmma_f32_16x16x4_f32 v[10:17], v[48:49], v[42:43], v[10:17]
    dd 0xcc5d0012, 0x1c4a4936    ; 0a06c: v_wmma_f32_16x16x4_f32 v[18:25], v[54:55], v[36:37], v[18:25]
    dd 0xbf870112    ; 0a074: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a593a    ; 0a078: v_wmma_f32_16x16x4_f32 v[10:17], v[58:59], v[44:45], v[10:17]
    dd 0xcc5d0012, 0x1c4a4d20    ; 0a080: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870002    ; 0a088: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a5d28    ; 0a08c: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[46:47], v[10:17]
    dd 0xbf881f9f    ; 0a094: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2420, 0x2000001e    ; 0a098: ds_load_b128 v[32:35], v30 offset:9248
    dd 0xdbfc64c0, 0x2400001d    ; 0a0a0: ds_load_b128 v[36:39], v29 offset:25792
    dd 0xbf880f9f    ; 0a0a8: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2420, 0x2800001f    ; 0a0ac: ds_load_b128 v[40:43], v31 offset:9248
    dd 0xdbfc64d0, 0x2c00001d    ; 0a0b4: ds_load_b128 v[44:47], v29 offset:25808
    dd 0xdbfcf4c0, 0x3000001d    ; 0a0bc: ds_load_b128 v[48:51], v29 offset:62656
    dd 0xdbfcf4d0, 0x3400001d    ; 0a0c4: ds_load_b128 v[52:55], v29 offset:62672
    dd 0xbe8500ff, 0xffff0000    ; 0a0cc: s_mov_b32 s5, 0xffff0000
    dd 0xbfc60005    ; 0a0d4: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200005, 0x39402038    ; 0a0d8: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s5, v32 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a0e4: s_mov_b32 s5, 0xffff0000
    dd 0xbf8704a9    ; 0a0ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210005, 0x21402120    ; 0a0f0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s5, v33 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a0fc: s_mov_b32 s5, 0xffff0000
    dd 0xcf452090, 0x00220005, 0x3b40223a    ; 0a104: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s5, v34 bitop3:0x40
    dd 0xbfc60004    ; 0a110: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0a114: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe8500ff, 0xffff0000    ; 0a11c: s_mov_b32 s5, 0xffff0000
    dd 0xbf8704d9    ; 0a124: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230005, 0x23402322    ; 0a128: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s5, v35 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a134: s_mov_b32 s5, 0xffff0000
    dd 0xbfc60003    ; 0a13c: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280005, 0x25402824    ; 0a140: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s5, v40 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a14c: s_mov_b32 s5, 0xffff0000
    dd 0xcf452090, 0x00290005, 0x29402928    ; 0a154: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s5, v41 bitop3:0x40
    dd 0xbe8500ff, 0xffff0000    ; 0a160: s_mov_b32 s5, 0xffff0000
    dd 0xbf8704c9    ; 0a168: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0005, 0x39402a38    ; 0a16c: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s5, v42 bitop3:0x40
    dd 0xbfc60001    ; 0a178: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0a17c: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe8500ff, 0xffff0000    ; 0a184: s_mov_b32 s5, 0xffff0000
    dd 0xcf452090, 0x002b0005, 0x25402b24    ; 0a18c: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s5, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0a198: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0a1a0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0a1a4: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0a1ac: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0a1b4: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0a1b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0a1bc: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0a1c4: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0a1cc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0a1d0: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xa9962246    ; 0a1d8: s_add_nc_u64 s[22:23], s[70:71], s[34:35]
    dd 0x84b28244    ; 0a1dc: s_lshl_b64 s[50:51], s[68:69], 2
    dd 0x84308204    ; 0a1e0: s_lshl_b32 s48, s4, 2
    dd 0xbe9200ff, 0x00010000    ; 0a1e4: s_mov_b32 s18, 0x10000
    dd 0xbfc60000    ; 0a1ec: s_wait_dscnt 0x0
    dd 0xbe9100ff, 0x00014000    ; 0a1f0: s_mov_b32 s17, 0x14000
    dd 0xbe8e00ff, 0x00100000    ; 0a1f8: s_mov_b32 s14, 0x100000
    dd 0xbe8d00ff, 0x00800000    ; 0a200: s_mov_b32 s13, 0x800000
    dd 0xbe8c00ff, 0x07100000    ; 0a208: s_mov_b32 s12, 0x7100000
    dd 0xbeb10023    ; 0a210: s_mov_b32 s49, s35
    dd 0xa9840246    ; 0a214: s_add_nc_u64 s[4:5], s[70:71], s[2:3]
    dd 0xbe930023    ; 0a218: s_mov_b32 s19, s35
    dd 0xbe8600ff, 0x00080000    ; 0a21c: s_mov_b32 s6, 0x80000
    dd 0xbe980014    ; 0a224: s_mov_b32 s24, s20
    dd 0x811dff24, 0x0000f900    ; 0a228: s_add_co_i32 s29, s36, 0xf900
    dd 0xbe8b0023    ; 0a230: s_mov_b32 s11, s35
    dd 0xa9963216    ; 0a234: s_add_nc_u64 s[22:23], s[22:23], s[50:51]
    dd 0xbe9c0014    ; 0a238: s_mov_b32 s28, s20
    dd 0xa9a63204    ; 0a23c: s_add_nc_u64 s[38:39], s[4:5], s[50:51]
    dd 0xbe8f000d    ; 0a240: s_mov_b32 s15, s13
    dd 0xa9a83016    ; 0a244: s_add_nc_u64 s[40:41], s[22:23], s[48:49]
    dd 0xbe84000c    ; 0a248: s_mov_b32 s4, s12
    dd 0xa99aff26, 0x00140100    ; 0a24c: s_add_nc_u64 s[26:27], s[38:39], 0x140100
    dd 0xbe85000d    ; 0a254: s_mov_b32 s5, s13
    dd 0xa99eff26, 0x00140500    ; 0a258: s_add_nc_u64 s[30:31], s[38:39], 0x140500
    dd 0xbe87000d    ; 0a260: s_mov_b32 s7, s13
    dd 0xa996ff28, 0x00000100    ; 0a264: s_add_nc_u64 s[22:23], s[40:41], 0x100
    dd 0xbe890011    ; 0a26c: s_mov_b32 s9, s17
    dd 0x8b1bff1b, 0x01ffffff    ; 0a270: s_and_b32 s27, s27, 0x1ffffff
    dd 0xbe8a0012    ; 0a278: s_mov_b32 s10, s18
    dd 0x8b1fff1f, 0x01ffffff    ; 0a27c: s_and_b32 s31, s31, 0x1ffffff
    dd 0x8b17ff17, 0x01ffffff    ; 0a284: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe9b129f    ; 0a28c: s_bitset1_b32 s27, 31
    dd 0xbe9f129f    ; 0a290: s_bitset1_b32 s31, 31
    dd 0xbe97129f    ; 0a294: s_bitset1_b32 s23, 31
    dd 0xbf870009    ; 0a298: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0a29c: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a2a8: v_nop
    dd 0xbfcb000a    ; 0a2ac: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0418    ; 0a2b0: tensor_load_to_lds s[24:27], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a2bc: v_nop
    dd 0xbfcb000a    ; 0a2c0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c041c    ; 0a2c4: tensor_load_to_lds s[28:31], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a2d0: v_nop
    dd 0xbfcb0003    ; 0a2d4: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0a2d8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2440, 0x2000001e    ; 0a2dc: ds_load_b128 v[32:35], v30 offset:9280
    dd 0xbf880f9f    ; 0a2e4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2400001d    ; 0a2e8: ds_load_b128 v[36:39], v29 offset:28032
    dd 0xdbfc2440, 0x2800001f    ; 0a2f0: ds_load_b128 v[40:43], v31 offset:9280
    dd 0xdbfc6d90, 0x2c00001d    ; 0a2f8: ds_load_b128 v[44:47], v29 offset:28048
    dd 0xdbfcfd80, 0x3000001d    ; 0a300: ds_load_b128 v[48:51], v29 offset:64896
    dd 0xdbfcfd90, 0x3400001d    ; 0a308: ds_load_b128 v[52:55], v29 offset:64912
    dd 0xbe9600ff, 0xffff0000    ; 0a310: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60005    ; 0a318: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200016, 0x39402038    ; 0a31c: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s22, v32 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a328: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704a9    ; 0a330: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210016, 0x21402120    ; 0a334: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s22, v33 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a340: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00220016, 0x3b40223a    ; 0a348: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s22, v34 bitop3:0x40
    dd 0xbfc60004    ; 0a354: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0a358: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9600ff, 0xffff0000    ; 0a360: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704d9    ; 0a368: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230016, 0x23402322    ; 0a36c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s22, v35 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a378: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60003    ; 0a380: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280016, 0x25402824    ; 0a384: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s22, v40 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a390: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00290016, 0x29402928    ; 0a398: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s22, v41 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a3a4: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704c9    ; 0a3ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0016, 0x39402a38    ; 0a3b0: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s22, v42 bitop3:0x40
    dd 0xbfc60001    ; 0a3bc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0a3c0: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9600ff, 0xffff0000    ; 0a3c8: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x002b0016, 0x25402b24    ; 0a3d0: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s22, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0a3dc: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0a3e4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0a3e8: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0a3f0: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0a3f8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0a3fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0a400: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0a408: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0a410: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0a414: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0a41c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2460, 0x2000001e    ; 0a420: ds_load_b128 v[32:35], v30 offset:9312
    dd 0xbf880f9f    ; 0a428: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2400001d    ; 0a42c: ds_load_b128 v[36:39], v29 offset:28096
    dd 0xdbfc2460, 0x2800001f    ; 0a434: ds_load_b128 v[40:43], v31 offset:9312
    dd 0xdbfc6dd0, 0x2c00001d    ; 0a43c: ds_load_b128 v[44:47], v29 offset:28112
    dd 0xdbfcfdc0, 0x3000001d    ; 0a444: ds_load_b128 v[48:51], v29 offset:64960
    dd 0xdbfcfdd0, 0x3400001d    ; 0a44c: ds_load_b128 v[52:55], v29 offset:64976
    dd 0xbe9600ff, 0xffff0000    ; 0a454: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60005    ; 0a45c: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200016, 0x39402038    ; 0a460: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s22, v32 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a46c: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704a9    ; 0a474: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210016, 0x21402120    ; 0a478: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s22, v33 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a484: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00220016, 0x3b40223a    ; 0a48c: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s22, v34 bitop3:0x40
    dd 0xbfc60004    ; 0a498: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0a49c: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9600ff, 0xffff0000    ; 0a4a4: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704d9    ; 0a4ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230016, 0x23402322    ; 0a4b0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s22, v35 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a4bc: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60003    ; 0a4c4: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280016, 0x25402824    ; 0a4c8: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s22, v40 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a4d4: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00290016, 0x29402928    ; 0a4dc: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s22, v41 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a4e8: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704c9    ; 0a4f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0016, 0x39402a38    ; 0a4f4: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s22, v42 bitop3:0x40
    dd 0xbfc60001    ; 0a500: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0a504: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9600ff, 0xffff0000    ; 0a50c: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x002b0016, 0x25402b24    ; 0a514: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s22, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0a520: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0a528: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0a52c: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0a534: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0a53c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0a540: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0a544: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0a54c: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0a554: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0a558: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0x812dff24, 0x00006d80    ; 0a560: s_add_co_i32 s45, s36, 0x6d80
    dd 0xa9aeff28, 0x00000180    ; 0a568: s_add_nc_u64 s[46:47], s[40:41], 0x180
    dd 0x8129ff24, 0x0000fd80    ; 0a570: s_add_co_i32 s41, s36, 0xfd80
    dd 0xbfc60000    ; 0a578: s_wait_dscnt 0x0
    dd 0xa9aaff26, 0x00140180    ; 0a57c: s_add_nc_u64 s[42:43], s[38:39], 0x140180
    dd 0x8125ff24, 0x00010200    ; 0a584: s_add_co_i32 s37, s36, 0x10200
    dd 0x8b16ff2f, 0x01ffffff    ; 0a58c: s_and_b32 s22, s47, 0x1ffffff
    dd 0x8b17ff2b, 0x01ffffff    ; 0a594: s_and_b32 s23, s43, 0x1ffffff
    dd 0xbeac0014    ; 0a59c: s_mov_b32 s44, s20
    dd 0x8c2fff16, 0x80000000    ; 0a5a0: s_or_b32 s47, s22, 0x80000000
    dd 0xbea80014    ; 0a5a8: s_mov_b32 s40, s20
    dd 0xd0710001, 0x7c100000, 0x7c7c0c2c    ; 0a5ac: tensor_load_to_lds s[44:47], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a5b8: v_nop
    dd 0x8c2bff17, 0x80000000    ; 0a5bc: s_or_b32 s43, s23, 0x80000000
    dd 0xbea40014    ; 0a5c4: s_mov_b32 s36, s20
    dd 0xbfcb000a    ; 0a5c8: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0428    ; 0a5cc: tensor_load_to_lds s[40:43], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a5d8: v_nop
    dd 0xf4102580, 0xf8000060    ; 0a5dc: s_load_b64 s[22:23], s[0:1], 0x60 nv
    dd 0xbfc70000    ; 0a5e4: s_wait_kmcnt 0x0
    dd 0xa9820216    ; 0a5e8: s_add_nc_u64 s[2:3], s[22:23], s[2:3]
    dd 0xbf870499    ; 0a5ec: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9823202    ; 0a5f0: s_add_nc_u64 s[2:3], s[2:3], s[50:51]
    dd 0xa9a6ff02, 0x00140580    ; 0a5f4: s_add_nc_u64 s[38:39], s[2:3], 0x140580
    dd 0xbf870499    ; 0a5fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b18ff27, 0x01ffffff    ; 0a600: s_and_b32 s24, s39, 0x1ffffff
    dd 0x8c27ff18, 0x80000000    ; 0a608: s_or_b32 s39, s24, 0x80000000
    dd 0xbfcb000a    ; 0a610: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0424    ; 0a614: tensor_load_to_lds s[36:39], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a620: v_nop
    dd 0xbfcb0003    ; 0a624: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0a628: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2480, 0x2000001e    ; 0a62c: ds_load_b128 v[32:35], v30 offset:9344
    dd 0xbf880f9f    ; 0a634: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2400001d    ; 0a638: ds_load_b128 v[36:39], v29 offset:25728
    dd 0xdbfc2480, 0x2800001f    ; 0a640: ds_load_b128 v[40:43], v31 offset:9344
    dd 0xdbfc6490, 0x2c00001d    ; 0a648: ds_load_b128 v[44:47], v29 offset:25744
    dd 0xdbfcf480, 0x3000001d    ; 0a650: ds_load_b128 v[48:51], v29 offset:62592
    dd 0xdbfcf490, 0x3400001d    ; 0a658: ds_load_b128 v[52:55], v29 offset:62608
    dd 0xbe9800ff, 0xffff0000    ; 0a660: s_mov_b32 s24, 0xffff0000
    dd 0xbfc60005    ; 0a668: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200018, 0x39402038    ; 0a66c: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s24, v32 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a678: s_mov_b32 s24, 0xffff0000
    dd 0xbf8704a9    ; 0a680: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210018, 0x21402120    ; 0a684: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s24, v33 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a690: s_mov_b32 s24, 0xffff0000
    dd 0xcf452090, 0x00220018, 0x3b40223a    ; 0a698: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s24, v34 bitop3:0x40
    dd 0xbfc60004    ; 0a6a4: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0a6a8: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9800ff, 0xffff0000    ; 0a6b0: s_mov_b32 s24, 0xffff0000
    dd 0xbf8704d9    ; 0a6b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230018, 0x23402322    ; 0a6bc: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s24, v35 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a6c8: s_mov_b32 s24, 0xffff0000
    dd 0xbfc60003    ; 0a6d0: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280018, 0x25402824    ; 0a6d4: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s24, v40 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a6e0: s_mov_b32 s24, 0xffff0000
    dd 0xcf452090, 0x00290018, 0x29402928    ; 0a6e8: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s24, v41 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a6f4: s_mov_b32 s24, 0xffff0000
    dd 0xbf8704c9    ; 0a6fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0018, 0x39402a38    ; 0a700: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s24, v42 bitop3:0x40
    dd 0xbfc60001    ; 0a70c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0a710: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9800ff, 0xffff0000    ; 0a718: s_mov_b32 s24, 0xffff0000
    dd 0xcf452090, 0x002b0018, 0x25402b24    ; 0a720: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s24, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0a72c: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0a734: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0a738: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0a740: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0a748: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0a74c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0a750: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0a758: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0a760: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0a764: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0a76c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc24a0, 0x2000001e    ; 0a770: ds_load_b128 v[32:35], v30 offset:9376
    dd 0xbf880f9f    ; 0a778: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2400001d    ; 0a77c: ds_load_b128 v[36:39], v29 offset:25792
    dd 0xdbfc24a0, 0x2800001f    ; 0a784: ds_load_b128 v[40:43], v31 offset:9376
    dd 0xdbfc64d0, 0x2c00001d    ; 0a78c: ds_load_b128 v[44:47], v29 offset:25808
    dd 0xdbfcf4c0, 0x3000001d    ; 0a794: ds_load_b128 v[48:51], v29 offset:62656
    dd 0xdbfcf4d0, 0x3400001d    ; 0a79c: ds_load_b128 v[52:55], v29 offset:62672
    dd 0xbe9800ff, 0xffff0000    ; 0a7a4: s_mov_b32 s24, 0xffff0000
    dd 0xbfc60005    ; 0a7ac: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200018, 0x39402038    ; 0a7b0: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s24, v32 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a7bc: s_mov_b32 s24, 0xffff0000
    dd 0xbf8704a9    ; 0a7c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210018, 0x21402120    ; 0a7c8: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s24, v33 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a7d4: s_mov_b32 s24, 0xffff0000
    dd 0xcf452090, 0x00220018, 0x3b40223a    ; 0a7dc: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s24, v34 bitop3:0x40
    dd 0xbfc60004    ; 0a7e8: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0a7ec: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9800ff, 0xffff0000    ; 0a7f4: s_mov_b32 s24, 0xffff0000
    dd 0xbf8704d9    ; 0a7fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230018, 0x23402322    ; 0a800: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s24, v35 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a80c: s_mov_b32 s24, 0xffff0000
    dd 0xbfc60003    ; 0a814: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280018, 0x25402824    ; 0a818: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s24, v40 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a824: s_mov_b32 s24, 0xffff0000
    dd 0xcf452090, 0x00290018, 0x29402928    ; 0a82c: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s24, v41 bitop3:0x40
    dd 0xbe9800ff, 0xffff0000    ; 0a838: s_mov_b32 s24, 0xffff0000
    dd 0xbf8704c9    ; 0a840: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0018, 0x39402a38    ; 0a844: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s24, v42 bitop3:0x40
    dd 0xbfc60001    ; 0a850: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0a854: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9800ff, 0xffff0000    ; 0a85c: s_mov_b32 s24, 0xffff0000
    dd 0xcf452090, 0x002b0018, 0x25402b24    ; 0a864: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s24, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0a870: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0a878: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0a87c: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0a884: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0a88c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0a890: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0a894: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0a89c: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0a8a4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0a8a8: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xa9962216    ; 0a8b0: s_add_nc_u64 s[22:23], s[22:23], s[34:35]
    dd 0xa99aff02, 0x00140200    ; 0a8b4: s_add_nc_u64 s[26:27], s[2:3], 0x140200
    dd 0xbfc60000    ; 0a8bc: s_wait_dscnt 0x0
    dd 0xa99eff02, 0x00140600    ; 0a8c0: s_add_nc_u64 s[30:31], s[2:3], 0x140600
    dd 0xa9963216    ; 0a8c8: s_add_nc_u64 s[22:23], s[22:23], s[50:51]
    dd 0x8b1bff1b, 0x01ffffff    ; 0a8cc: s_and_b32 s27, s27, 0x1ffffff
    dd 0x8b1fff1f, 0x01ffffff    ; 0a8d4: s_and_b32 s31, s31, 0x1ffffff
    dd 0xbe980014    ; 0a8dc: s_mov_b32 s24, s20
    dd 0xa9a23016    ; 0a8e0: s_add_nc_u64 s[34:35], s[22:23], s[48:49]
    dd 0xbe9b129f    ; 0a8e4: s_bitset1_b32 s27, 31
    dd 0xbe9f129f    ; 0a8e8: s_bitset1_b32 s31, 31
    dd 0xa996ff22, 0x00000200    ; 0a8ec: s_add_nc_u64 s[22:23], s[34:35], 0x200
    dd 0xbf870499    ; 0a8f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b17ff17, 0x01ffffff    ; 0a8f8: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe97129f    ; 0a900: s_bitset1_b32 s23, 31
    dd 0xbf870009    ; 0a904: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0a908: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a914: v_nop
    dd 0xbfcb000a    ; 0a918: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0418    ; 0a91c: tensor_load_to_lds s[24:27], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a928: v_nop
    dd 0xbfcb000a    ; 0a92c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c041c    ; 0a930: tensor_load_to_lds s[28:31], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0a93c: v_nop
    dd 0xbfcb0003    ; 0a940: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0a944: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc24c0, 0x2000001e    ; 0a948: ds_load_b128 v[32:35], v30 offset:9408
    dd 0xbf880f9f    ; 0a950: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2400001d    ; 0a954: ds_load_b128 v[36:39], v29 offset:28032
    dd 0xdbfc24c0, 0x2800001f    ; 0a95c: ds_load_b128 v[40:43], v31 offset:9408
    dd 0xdbfc6d90, 0x2c00001d    ; 0a964: ds_load_b128 v[44:47], v29 offset:28048
    dd 0xdbfcfd80, 0x3000001d    ; 0a96c: ds_load_b128 v[48:51], v29 offset:64896
    dd 0xdbfcfd90, 0x3400001d    ; 0a974: ds_load_b128 v[52:55], v29 offset:64912
    dd 0xbe9600ff, 0xffff0000    ; 0a97c: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60005    ; 0a984: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200016, 0x39402038    ; 0a988: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s22, v32 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a994: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704a9    ; 0a99c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210016, 0x21402120    ; 0a9a0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s22, v33 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a9ac: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00220016, 0x3b40223a    ; 0a9b4: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s22, v34 bitop3:0x40
    dd 0xbfc60004    ; 0a9c0: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0a9c4: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9600ff, 0xffff0000    ; 0a9cc: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704d9    ; 0a9d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230016, 0x23402322    ; 0a9d8: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s22, v35 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a9e4: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60003    ; 0a9ec: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280016, 0x25402824    ; 0a9f0: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s22, v40 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0a9fc: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00290016, 0x29402928    ; 0aa04: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s22, v41 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0aa10: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704c9    ; 0aa18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0016, 0x39402a38    ; 0aa1c: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s22, v42 bitop3:0x40
    dd 0xbfc60001    ; 0aa28: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0aa2c: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9600ff, 0xffff0000    ; 0aa34: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x002b0016, 0x25402b24    ; 0aa3c: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s22, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0aa48: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0aa50: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0aa54: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0aa5c: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0aa64: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0aa68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0aa6c: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0aa74: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0aa7c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0aa80: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0aa88: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc24e0, 0x2000001e    ; 0aa8c: ds_load_b128 v[32:35], v30 offset:9440
    dd 0xbf880f9f    ; 0aa94: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2400001d    ; 0aa98: ds_load_b128 v[36:39], v29 offset:28096
    dd 0xdbfc24e0, 0x2800001f    ; 0aaa0: ds_load_b128 v[40:43], v31 offset:9440
    dd 0xdbfc6dd0, 0x2c00001d    ; 0aaa8: ds_load_b128 v[44:47], v29 offset:28112
    dd 0xdbfcfdc0, 0x3000001d    ; 0aab0: ds_load_b128 v[48:51], v29 offset:64960
    dd 0xdbfcfdd0, 0x3400001d    ; 0aab8: ds_load_b128 v[52:55], v29 offset:64976
    dd 0xbe9600ff, 0xffff0000    ; 0aac0: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60005    ; 0aac8: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200016, 0x39402038    ; 0aacc: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s22, v32 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0aad8: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704a9    ; 0aae0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210016, 0x21402120    ; 0aae4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s22, v33 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0aaf0: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00220016, 0x3b40223a    ; 0aaf8: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s22, v34 bitop3:0x40
    dd 0xbfc60004    ; 0ab04: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0ab08: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9600ff, 0xffff0000    ; 0ab10: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704d9    ; 0ab18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230016, 0x23402322    ; 0ab1c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s22, v35 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ab28: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60003    ; 0ab30: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280016, 0x25402824    ; 0ab34: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s22, v40 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ab40: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00290016, 0x29402928    ; 0ab48: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s22, v41 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ab54: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704c9    ; 0ab5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0016, 0x39402a38    ; 0ab60: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s22, v42 bitop3:0x40
    dd 0xbfc60001    ; 0ab6c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0ab70: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9600ff, 0xffff0000    ; 0ab78: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x002b0016, 0x25402b24    ; 0ab80: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s22, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0ab8c: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0ab94: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0ab98: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0aba0: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0aba8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0abac: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0abb0: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0abb8: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0abc0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0abc4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbfc60000    ; 0abcc: s_wait_dscnt 0x0
    dd 0xa9aeff22, 0x00000280    ; 0abd0: s_add_nc_u64 s[46:47], s[34:35], 0x280
    dd 0xa9aaff02, 0x00140280    ; 0abd8: s_add_nc_u64 s[42:43], s[2:3], 0x140280
    dd 0xa9a6ff02, 0x00140680    ; 0abe0: s_add_nc_u64 s[38:39], s[2:3], 0x140680
    dd 0x8b16ff2f, 0x01ffffff    ; 0abe8: s_and_b32 s22, s47, 0x1ffffff
    dd 0x8b17ff2b, 0x01ffffff    ; 0abf0: s_and_b32 s23, s43, 0x1ffffff
    dd 0x8b18ff27, 0x01ffffff    ; 0abf8: s_and_b32 s24, s39, 0x1ffffff
    dd 0x8c2fff16, 0x80000000    ; 0ac00: s_or_b32 s47, s22, 0x80000000
    dd 0x8c2bff17, 0x80000000    ; 0ac08: s_or_b32 s43, s23, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c0c2c    ; 0ac10: tensor_load_to_lds s[44:47], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0ac1c: v_nop
    dd 0xbfcb000a    ; 0ac20: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0428    ; 0ac24: tensor_load_to_lds s[40:43], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0ac30: v_nop
    dd 0x8c27ff18, 0x80000000    ; 0ac34: s_or_b32 s39, s24, 0x80000000
    dd 0xbfcb000a    ; 0ac3c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0424    ; 0ac40: tensor_load_to_lds s[36:39], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0ac4c: v_nop
    dd 0xbfcb0003    ; 0ac50: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0ac54: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2500, 0x2000001e    ; 0ac58: ds_load_b128 v[32:35], v30 offset:9472
    dd 0xbf880f9f    ; 0ac60: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2400001d    ; 0ac64: ds_load_b128 v[36:39], v29 offset:25728
    dd 0xdbfc2500, 0x2800001f    ; 0ac6c: ds_load_b128 v[40:43], v31 offset:9472
    dd 0xdbfc6490, 0x2c00001d    ; 0ac74: ds_load_b128 v[44:47], v29 offset:25744
    dd 0xdbfcf480, 0x3000001d    ; 0ac7c: ds_load_b128 v[48:51], v29 offset:62592
    dd 0xdbfcf490, 0x3400001d    ; 0ac84: ds_load_b128 v[52:55], v29 offset:62608
    dd 0xbe9600ff, 0xffff0000    ; 0ac8c: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60005    ; 0ac94: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200016, 0x39402038    ; 0ac98: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s22, v32 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0aca4: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704a9    ; 0acac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210016, 0x21402120    ; 0acb0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s22, v33 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0acbc: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00220016, 0x3b40223a    ; 0acc4: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s22, v34 bitop3:0x40
    dd 0xbfc60004    ; 0acd0: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0acd4: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9600ff, 0xffff0000    ; 0acdc: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704d9    ; 0ace4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230016, 0x23402322    ; 0ace8: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s22, v35 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0acf4: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60003    ; 0acfc: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280016, 0x25402824    ; 0ad00: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s22, v40 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ad0c: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00290016, 0x29402928    ; 0ad14: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s22, v41 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ad20: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704c9    ; 0ad28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0016, 0x39402a38    ; 0ad2c: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s22, v42 bitop3:0x40
    dd 0xbfc60001    ; 0ad38: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0ad3c: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9600ff, 0xffff0000    ; 0ad44: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x002b0016, 0x25402b24    ; 0ad4c: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s22, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0ad58: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0ad60: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0ad64: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0ad6c: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0ad74: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0ad78: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0ad7c: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0ad84: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0ad8c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0ad90: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0ad98: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2520, 0x2000001e    ; 0ad9c: ds_load_b128 v[32:35], v30 offset:9504
    dd 0xbf880f9f    ; 0ada4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2400001d    ; 0ada8: ds_load_b128 v[36:39], v29 offset:25792
    dd 0xdbfc2520, 0x2800001f    ; 0adb0: ds_load_b128 v[40:43], v31 offset:9504
    dd 0xdbfc64d0, 0x2c00001d    ; 0adb8: ds_load_b128 v[44:47], v29 offset:25808
    dd 0xdbfcf4c0, 0x3000001d    ; 0adc0: ds_load_b128 v[48:51], v29 offset:62656
    dd 0xdbfcf4d0, 0x3400001d    ; 0adc8: ds_load_b128 v[52:55], v29 offset:62672
    dd 0xbe9600ff, 0xffff0000    ; 0add0: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60005    ; 0add8: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200016, 0x39402038    ; 0addc: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s22, v32 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ade8: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704a9    ; 0adf0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210016, 0x21402120    ; 0adf4: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s22, v33 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ae00: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00220016, 0x3b40223a    ; 0ae08: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s22, v34 bitop3:0x40
    dd 0xbfc60004    ; 0ae14: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0ae18: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9600ff, 0xffff0000    ; 0ae20: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704d9    ; 0ae28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230016, 0x23402322    ; 0ae2c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s22, v35 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ae38: s_mov_b32 s22, 0xffff0000
    dd 0xbfc60003    ; 0ae40: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280016, 0x25402824    ; 0ae44: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s22, v40 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ae50: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x00290016, 0x29402928    ; 0ae58: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s22, v41 bitop3:0x40
    dd 0xbe9600ff, 0xffff0000    ; 0ae64: s_mov_b32 s22, 0xffff0000
    dd 0xbf8704c9    ; 0ae6c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0016, 0x39402a38    ; 0ae70: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s22, v42 bitop3:0x40
    dd 0xbfc60001    ; 0ae7c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0ae80: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9600ff, 0xffff0000    ; 0ae88: s_mov_b32 s22, 0xffff0000
    dd 0xcf452090, 0x002b0016, 0x25402b24    ; 0ae90: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s22, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0ae9c: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0aea4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0aea8: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0aeb0: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0aeb8: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0aebc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0aec0: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0aec8: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf8704b2    ; 0aed0: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0aed4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbfc60000    ; 0aedc: s_wait_dscnt 0x0
    dd 0xa996ff22, 0x00000300    ; 0aee0: s_add_nc_u64 s[22:23], s[34:35], 0x300
    dd 0x8b17ff17, 0x01ffffff    ; 0aee8: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbf870499    ; 0aef0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe97129f    ; 0aef4: s_bitset1_b32 s23, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0aef8: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0af04: v_nop
    dd 0xbe950019    ; 0af08: s_mov_b32 s21, s25
    dd 0xa996ff02, 0x00140300    ; 0af0c: s_add_nc_u64 s[22:23], s[2:3], 0x140300
    dd 0xbf870499    ; 0af14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b17ff17, 0x01ffffff    ; 0af18: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe97129f    ; 0af20: s_bitset1_b32 s23, 31
    dd 0xbfcb000a    ; 0af24: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 0af28: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0af34: v_nop
    dd 0xbe95001d    ; 0af38: s_mov_b32 s21, s29
    dd 0xa996ff02, 0x00140700    ; 0af3c: s_add_nc_u64 s[22:23], s[2:3], 0x140700
    dd 0xbf870499    ; 0af44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b17ff17, 0x01ffffff    ; 0af48: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe97129f    ; 0af50: s_bitset1_b32 s23, 31
    dd 0xbfcb000a    ; 0af54: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 0af58: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0af64: v_nop
    dd 0xbfcb0003    ; 0af68: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0af6c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2540, 0x2000001e    ; 0af70: ds_load_b128 v[32:35], v30 offset:9536
    dd 0xbf880f9f    ; 0af78: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2400001d    ; 0af7c: ds_load_b128 v[36:39], v29 offset:28032
    dd 0xdbfc2540, 0x2800001f    ; 0af84: ds_load_b128 v[40:43], v31 offset:9536
    dd 0xdbfc6d90, 0x2c00001d    ; 0af8c: ds_load_b128 v[44:47], v29 offset:28048
    dd 0xdbfcfd80, 0x3000001d    ; 0af94: ds_load_b128 v[48:51], v29 offset:64896
    dd 0xdbfcfd90, 0x3400001d    ; 0af9c: ds_load_b128 v[52:55], v29 offset:64912
    dd 0xbe9500ff, 0xffff0000    ; 0afa4: s_mov_b32 s21, 0xffff0000
    dd 0xbfc60005    ; 0afac: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200015, 0x39402038    ; 0afb0: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s21, v32 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0afbc: s_mov_b32 s21, 0xffff0000
    dd 0xbf8704a9    ; 0afc4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210015, 0x21402120    ; 0afc8: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s21, v33 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0afd4: s_mov_b32 s21, 0xffff0000
    dd 0xcf452090, 0x00220015, 0x3b40223a    ; 0afdc: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s21, v34 bitop3:0x40
    dd 0xbfc60004    ; 0afe8: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0afec: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9500ff, 0xffff0000    ; 0aff4: s_mov_b32 s21, 0xffff0000
    dd 0xbf8704d9    ; 0affc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230015, 0x23402322    ; 0b000: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s21, v35 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b00c: s_mov_b32 s21, 0xffff0000
    dd 0xbfc60003    ; 0b014: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280015, 0x25402824    ; 0b018: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s21, v40 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b024: s_mov_b32 s21, 0xffff0000
    dd 0xcf452090, 0x00290015, 0x29402928    ; 0b02c: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s21, v41 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b038: s_mov_b32 s21, 0xffff0000
    dd 0xbf8704c9    ; 0b040: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0015, 0x39402a38    ; 0b044: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s21, v42 bitop3:0x40
    dd 0xbfc60001    ; 0b050: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0b054: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9500ff, 0xffff0000    ; 0b05c: s_mov_b32 s21, 0xffff0000
    dd 0xcf452090, 0x002b0015, 0x25402b24    ; 0b064: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s21, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0b070: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0b078: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0b07c: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0b084: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0b08c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0b090: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0b094: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0b09c: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0b0a4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0b0a8: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0b0b0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2560, 0x2000001e    ; 0b0b4: ds_load_b128 v[32:35], v30 offset:9568
    dd 0xbf880f9f    ; 0b0bc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2400001d    ; 0b0c0: ds_load_b128 v[36:39], v29 offset:28096
    dd 0xdbfc2560, 0x2800001f    ; 0b0c8: ds_load_b128 v[40:43], v31 offset:9568
    dd 0xdbfc6dd0, 0x2c00001d    ; 0b0d0: ds_load_b128 v[44:47], v29 offset:28112
    dd 0xdbfcfdc0, 0x3000001d    ; 0b0d8: ds_load_b128 v[48:51], v29 offset:64960
    dd 0xdbfcfdd0, 0x3400001d    ; 0b0e0: ds_load_b128 v[52:55], v29 offset:64976
    dd 0xbe9500ff, 0xffff0000    ; 0b0e8: s_mov_b32 s21, 0xffff0000
    dd 0xbfc60005    ; 0b0f0: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200015, 0x39402038    ; 0b0f4: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s21, v32 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b100: s_mov_b32 s21, 0xffff0000
    dd 0xbf8704a9    ; 0b108: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210015, 0x21402120    ; 0b10c: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s21, v33 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b118: s_mov_b32 s21, 0xffff0000
    dd 0xcf452090, 0x00220015, 0x3b40223a    ; 0b120: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s21, v34 bitop3:0x40
    dd 0xbfc60004    ; 0b12c: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0b130: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe9500ff, 0xffff0000    ; 0b138: s_mov_b32 s21, 0xffff0000
    dd 0xbf8704d9    ; 0b140: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230015, 0x23402322    ; 0b144: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s21, v35 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b150: s_mov_b32 s21, 0xffff0000
    dd 0xbfc60003    ; 0b158: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280015, 0x25402824    ; 0b15c: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s21, v40 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b168: s_mov_b32 s21, 0xffff0000
    dd 0xcf452090, 0x00290015, 0x29402928    ; 0b170: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s21, v41 bitop3:0x40
    dd 0xbe9500ff, 0xffff0000    ; 0b17c: s_mov_b32 s21, 0xffff0000
    dd 0xbf8704c9    ; 0b184: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0015, 0x39402a38    ; 0b188: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s21, v42 bitop3:0x40
    dd 0xbfc60001    ; 0b194: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0b198: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe9500ff, 0xffff0000    ; 0b1a0: s_mov_b32 s21, 0xffff0000
    dd 0xcf452090, 0x002b0015, 0x25402b24    ; 0b1a8: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s21, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0b1b4: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0b1bc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0b1c0: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0b1c8: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0b1d0: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0b1d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0b1d8: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0b1e0: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf8704d2    ; 0b1e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0b1ec: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbfc60000    ; 0b1f4: s_wait_dscnt 0x0
    dd 0xa996ff22, 0x00000380    ; 0b1f8: s_add_nc_u64 s[22:23], s[34:35], 0x380
    dd 0xbe95002d    ; 0b200: s_mov_b32 s21, s45
    dd 0x8b17ff17, 0x01ffffff    ; 0b204: s_and_b32 s23, s23, 0x1ffffff
    dd 0xbe97129f    ; 0b20c: s_bitset1_b32 s23, 31
    dd 0xbf8704b9    ; 0b210: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0b214: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 0b220: v_nop
    dd 0xbe950029    ; 0b224: s_mov_b32 s21, s41
    dd 0xa996ff02, 0x00140380    ; 0b228: s_add_nc_u64 s[22:23], s[2:3], 0x140380
    dd 0x8b0cff17, 0x01ffffff    ; 0b230: s_and_b32 s12, s23, 0x1ffffff
    dd 0xbf8704d9    ; 0b238: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff0c, 0x80000000    ; 0b23c: s_or_b32 s23, s12, 0x80000000
    dd 0xbfcb000a    ; 0b244: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 0b248: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0b254: v_nop
    dd 0xbe950025    ; 0b258: s_mov_b32 s21, s37
    dd 0xa996ff02, 0x00140780    ; 0b25c: s_add_nc_u64 s[22:23], s[2:3], 0x140780
    dd 0x8b02ff17, 0x01ffffff    ; 0b264: s_and_b32 s2, s23, 0x1ffffff
    dd 0xbf870009    ; 0b26c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c17ff02, 0x80000000    ; 0b270: s_or_b32 s23, s2, 0x80000000
    dd 0xbfcb000a    ; 0b278: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 0b27c: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0b288: v_nop
    dd 0xbfcb0003    ; 0b28c: s_wait_tensorcnt 0x3
    dd 0xbf881f9f    ; 0b290: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2580, 0x2000001e    ; 0b294: ds_load_b128 v[32:35], v30 offset:9600
    dd 0xbf880f9f    ; 0b29c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2400001d    ; 0b2a0: ds_load_b128 v[36:39], v29 offset:25728
    dd 0xdbfc2580, 0x2800001f    ; 0b2a8: ds_load_b128 v[40:43], v31 offset:9600
    dd 0xdbfc6490, 0x2c00001d    ; 0b2b0: ds_load_b128 v[44:47], v29 offset:25744
    dd 0xdbfcf480, 0x3000001d    ; 0b2b8: ds_load_b128 v[48:51], v29 offset:62592
    dd 0xdbfcf490, 0x3400001d    ; 0b2c0: ds_load_b128 v[52:55], v29 offset:62608
    dd 0xbe8200ff, 0xffff0000    ; 0b2c8: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 0b2d0: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200002, 0x39402038    ; 0b2d4: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b2e0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0b2e8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210002, 0x21402120    ; 0b2ec: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b2f8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x3b40223a    ; 0b300: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s2, v34 bitop3:0x40
    dd 0xbfc60004    ; 0b30c: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0b310: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe8200ff, 0xffff0000    ; 0b318: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 0b320: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 0b324: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b330: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60003    ; 0b338: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280002, 0x25402824    ; 0b33c: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b348: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00290002, 0x29402928    ; 0b350: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s2, v41 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b35c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704c9    ; 0b364: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0002, 0x39402a38    ; 0b368: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s2, v42 bitop3:0x40
    dd 0xbfc60001    ; 0b374: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0b378: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0b380: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002b0002, 0x25402b24    ; 0b388: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s2, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0b394: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0b39c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0b3a0: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0b3a8: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0b3b0: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0b3b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0b3b8: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0b3c0: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0b3c8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0b3cc: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0b3d4: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25a0, 0x2000001e    ; 0b3d8: ds_load_b128 v[32:35], v30 offset:9632
    dd 0xbf880f9f    ; 0b3e0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2400001d    ; 0b3e4: ds_load_b128 v[36:39], v29 offset:25792
    dd 0xdbfc25a0, 0x2800001f    ; 0b3ec: ds_load_b128 v[40:43], v31 offset:9632
    dd 0xdbfc64d0, 0x2c00001d    ; 0b3f4: ds_load_b128 v[44:47], v29 offset:25808
    dd 0xdbfcf4c0, 0x3000001d    ; 0b3fc: ds_load_b128 v[48:51], v29 offset:62656
    dd 0xdbfcf4d0, 0x3400001d    ; 0b404: ds_load_b128 v[52:55], v29 offset:62672
    dd 0xbe8200ff, 0xffff0000    ; 0b40c: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 0b414: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200002, 0x39402038    ; 0b418: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b424: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0b42c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210002, 0x21402120    ; 0b430: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b43c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x3b40223a    ; 0b444: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s2, v34 bitop3:0x40
    dd 0xbfc60004    ; 0b450: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0b454: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe8200ff, 0xffff0000    ; 0b45c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 0b464: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 0b468: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b474: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60003    ; 0b47c: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280002, 0x25402824    ; 0b480: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b48c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00290002, 0x29402928    ; 0b494: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s2, v41 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b4a0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704c9    ; 0b4a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0002, 0x39402a38    ; 0b4ac: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s2, v42 bitop3:0x40
    dd 0xbfc60001    ; 0b4b8: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0b4bc: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0b4c4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002b0002, 0x25402b24    ; 0b4cc: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s2, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0b4d8: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0b4e0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0b4e4: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0b4ec: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0b4f4: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0b4f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0b4fc: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0b504: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0b50c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0b510: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbfcb0000    ; 0b518: s_wait_tensorcnt 0x0
    dd 0xbf881f9f    ; 0b51c: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25c0, 0x2000001e    ; 0b520: ds_load_b128 v[32:35], v30 offset:9664
    dd 0xbf880f9f    ; 0b528: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6d80, 0x2400001d    ; 0b52c: ds_load_b128 v[36:39], v29 offset:28032
    dd 0xdbfc25c0, 0x2800001f    ; 0b534: ds_load_b128 v[40:43], v31 offset:9664
    dd 0xdbfc6d90, 0x2c00001d    ; 0b53c: ds_load_b128 v[44:47], v29 offset:28048
    dd 0xdbfcfd80, 0x3000001d    ; 0b544: ds_load_b128 v[48:51], v29 offset:64896
    dd 0xdbfcfd90, 0x3400001d    ; 0b54c: ds_load_b128 v[52:55], v29 offset:64912
    dd 0xbe8200ff, 0xffff0000    ; 0b554: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 0b55c: s_wait_dscnt 0x5
    dd 0xcf452090, 0x00200002, 0x39402038    ; 0b560: v_dual_lshlrev_b32 v56, 16, v32 :: v_dual_bitop2_b32 v57, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b56c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0b574: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210002, 0x21402120    ; 0b578: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b584: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x3b40223a    ; 0b58c: v_dual_lshlrev_b32 v58, 16, v34 :: v_dual_bitop2_b32 v59, s2, v34 bitop3:0x40
    dd 0xbfc60004    ; 0b598: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a4938    ; 0b59c: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[36:37], v[18:25]
    dd 0xbe8200ff, 0xffff0000    ; 0b5a4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 0b5ac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 0b5b0: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b5bc: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60003    ; 0b5c4: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280002, 0x25402824    ; 0b5c8: v_dual_lshlrev_b32 v36, 16, v40 :: v_dual_bitop2_b32 v37, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b5d4: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00290002, 0x29402928    ; 0b5dc: v_dual_lshlrev_b32 v40, 16, v41 :: v_dual_bitop2_b32 v41, s2, v41 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b5e8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704c9    ; 0b5f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0002, 0x39402a38    ; 0b5f4: v_dual_lshlrev_b32 v56, 16, v42 :: v_dual_bitop2_b32 v57, s2, v42 bitop3:0x40
    dd 0xbfc60001    ; 0b600: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6124    ; 0b604: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[48:49], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0b60c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002b0002, 0x25402b24    ; 0b614: v_dual_lshlrev_b32 v36, 16, v43 :: v_dual_bitop2_b32 v37, s2, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0b620: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0b628: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6528    ; 0b62c: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a593a    ; 0b634: v_wmma_f32_16x16x4_f32 v[18:25], v[58:59], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0b63c: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0b640: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6938    ; 0b644: v_wmma_f32_16x16x4_f32 v[10:17], v[56:57], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d22    ; 0b64c: v_wmma_f32_16x16x4_f32 v[18:25], v[34:35], v[46:47], v[18:25]
    dd 0xbf870002    ; 0b654: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d24    ; 0b658: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[54:55], v[10:17]
    dd 0xbf881f9f    ; 0b660: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25e0, 0x2000001e    ; 0b664: ds_load_b128 v[32:35], v30 offset:9696
    dd 0xbf880f9f    ; 0b66c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2400001d    ; 0b670: ds_load_b128 v[36:39], v29 offset:28096
    dd 0xdbfc25e0, 0x2800001f    ; 0b678: ds_load_b128 v[40:43], v31 offset:9696
    dd 0xdbfc6dd0, 0x2c00001d    ; 0b680: ds_load_b128 v[44:47], v29 offset:28112
    dd 0xdbfcfdc0, 0x3000001d    ; 0b688: ds_load_b128 v[48:51], v29 offset:64960
    dd 0xdbfcfdd0, 0x3400001d    ; 0b690: ds_load_b128 v[52:55], v29 offset:64976
    dd 0xbe8200ff, 0xffff0000    ; 0b698: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60005    ; 0b6a0: s_wait_dscnt 0x5
    dd 0xbf88ff8f    ; 0b6a4: s_wait_alu depctr_vm_vsrc(3)
    dd 0xcf452090, 0x00200002, 0x1f40201e    ; 0b6a8: v_dual_lshlrev_b32 v30, 16, v32 :: v_dual_bitop2_b32 v31, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b6b4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0b6bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210002, 0x21402120    ; 0b6c0: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b6cc: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x39402238    ; 0b6d4: v_dual_lshlrev_b32 v56, 16, v34 :: v_dual_bitop2_b32 v57, s2, v34 bitop3:0x40
    dd 0xbfc60004    ; 0b6e0: s_wait_dscnt 0x4
    dd 0xcc5d0012, 0x1c4a491e    ; 0b6e4: v_wmma_f32_16x16x4_f32 v[18:25], v[30:31], v[36:37], v[18:25]
    dd 0xbe8200ff, 0xffff0000    ; 0b6ec: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 0b6f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x1f40231e    ; 0b6f8: v_dual_lshlrev_b32 v30, 16, v35 :: v_dual_bitop2_b32 v31, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b704: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60003    ; 0b70c: s_wait_dscnt 0x3
    dd 0xcf452090, 0x00280002, 0x23402822    ; 0b710: v_dual_lshlrev_b32 v34, 16, v40 :: v_dual_bitop2_b32 v35, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b71c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00290002, 0x25402924    ; 0b724: v_dual_lshlrev_b32 v36, 16, v41 :: v_dual_bitop2_b32 v37, s2, v41 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b730: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704c9    ; 0b738: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x002a0002, 0x29402a28    ; 0b73c: v_dual_lshlrev_b32 v40, 16, v42 :: v_dual_bitop2_b32 v41, s2, v42 bitop3:0x40
    dd 0xbfc60001    ; 0b748: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a6122    ; 0b74c: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[48:49], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0b754: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x002b0002, 0x23402b22    ; 0b75c: v_dual_lshlrev_b32 v34, 16, v43 :: v_dual_bitop2_b32 v35, s2, v43 bitop3:0x40
    dd 0xcc5d0012, 0x1c4a4d20    ; 0b768: v_wmma_f32_16x16x4_f32 v[18:25], v[32:33], v[38:39], v[18:25]
    dd 0xbf870113    ; 0b770: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6524    ; 0b774: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[50:51], v[10:17]
    dd 0xcc5d0012, 0x1c4a5938    ; 0b77c: v_wmma_f32_16x16x4_f32 v[18:25], v[56:57], v[44:45], v[18:25]
    dd 0xbfc60000    ; 0b784: s_wait_dscnt 0x0
    dd 0xbf870112    ; 0b788: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6928    ; 0b78c: v_wmma_f32_16x16x4_f32 v[10:17], v[40:41], v[52:53], v[10:17]
    dd 0xcc5d0012, 0x1c4a5d1e    ; 0b794: v_wmma_f32_16x16x4_f32 v[18:25], v[30:31], v[46:47], v[18:25]
    dd 0xbf870002    ; 0b79c: s_delay_alu instid0(VALU_DEP_2)
    dd 0xcc5d000a, 0x1c2a6d22    ; 0b7a0: v_wmma_f32_16x16x4_f32 v[10:17], v[34:35], v[54:55], v[10:17]
    dd 0xbfc60000    ; 0b7a8: s_wait_dscnt 0x0
    dd 0xbe97007e    ; 0b7ac: s_mov_b32 s23, exec_lo
    dd 0x7d943680    ; 0b7b0: v_cmpx_eq_u32_e32 0, v27
    dd 0xbfa5006c    ; 0b7b4: s_cbranch_execz 108
    dd 0x302c0287    ; 0b7b8: v_lshlrev_b32_e32 v22, 7, v1
    dd 0x7c980288    ; 0b7bc: v_cmp_gt_u32_e32 vcc_lo, 8, v1
    dd 0xbf870002    ; 0b7c0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4c022d1c    ; 0b7c4: v_sub_nc_u32_e32 v1, v28, v22
    dd 0xd5010016, 0x01a90084    ; 0b7c8: v_cndmask_b32_e64 v22, 4, 0, vcc_lo
    dd 0x022e170a    ; 0b7d0: v_cndmask_b32_e32 v23, v10, v11, vcc_lo
    dd 0xd5010018, 0x01a90285    ; 0b7d4: v_cndmask_b32_e64 v24, 5, 1, vcc_lo
    dd 0xd5010019, 0x01a90486    ; 0b7dc: v_cndmask_b32_e64 v25, 6, 2, vcc_lo
    dd 0xd501001b, 0x01a90687    ; 0b7e4: v_cndmask_b32_e64 v27, 7, 3, vcc_lo
    dd 0xd44a0002, 0x02022c81    ; 0b7ec: v_cmp_eq_u32_e64 s2, 1, v22
    dd 0xd44a0003, 0x02022c82    ; 0b7f4: v_cmp_eq_u32_e64 s3, 2, v22
    dd 0xd44a0004, 0x02022c83    ; 0b7fc: v_cmp_eq_u32_e64 s4, 3, v22
    dd 0xd44a0005, 0x02022c85    ; 0b804: v_cmp_eq_u32_e64 s5, 5, v22
    dd 0xd44a0006, 0x02022c86    ; 0b80c: v_cmp_eq_u32_e64 s6, 6, v22
    dd 0xd44a0007, 0x02022c87    ; 0b814: v_cmp_eq_u32_e64 s7, 7, v22
    dd 0xd44a0008, 0x02023082    ; 0b81c: v_cmp_eq_u32_e64 s8, 2, v24
    dd 0xd44a0009, 0x02023083    ; 0b824: v_cmp_eq_u32_e64 s9, 3, v24
    dd 0xd44a000a, 0x02023084    ; 0b82c: v_cmp_eq_u32_e64 s10, 4, v24
    dd 0xd44a000b, 0x02023086    ; 0b834: v_cmp_eq_u32_e64 s11, 6, v24
    dd 0xd44a000c, 0x02023087    ; 0b83c: v_cmp_eq_u32_e64 s12, 7, v24
    dd 0xd44a000d, 0x02023281    ; 0b844: v_cmp_eq_u32_e64 s13, 1, v25
    dd 0xd44a000e, 0x02023283    ; 0b84c: v_cmp_eq_u32_e64 s14, 3, v25
    dd 0xd44a000f, 0x02023284    ; 0b854: v_cmp_eq_u32_e64 s15, 4, v25
    dd 0xd44a0010, 0x02023285    ; 0b85c: v_cmp_eq_u32_e64 s16, 5, v25
    dd 0xd44a0011, 0x02023287    ; 0b864: v_cmp_eq_u32_e64 s17, 7, v25
    dd 0xd44a0012, 0x02023681    ; 0b86c: v_cmp_eq_u32_e64 s18, 1, v27
    dd 0xd44a0013, 0x02023682    ; 0b874: v_cmp_eq_u32_e64 s19, 2, v27
    dd 0xd44a0014, 0x02023684    ; 0b87c: v_cmp_eq_u32_e64 s20, 4, v27
    dd 0xd44a0015, 0x02023685    ; 0b884: v_cmp_eq_u32_e64 s21, 5, v27
    dd 0xd44a0016, 0x02023686    ; 0b88c: v_cmp_eq_u32_e64 s22, 6, v27
    dd 0xcf24910a, 0x020b0117, 0x17080c16    ; 0b894: v_dual_cndmask_b32 v22, v10, v11, s2 :: v_dual_cndmask_b32 v23, v23, v12, s8
    dd 0xcf24910a, 0x0d0b010a, 0x0a120b18    ; 0b8a0: v_dual_cndmask_b32 v24, v10, v11, s13 :: v_dual_cndmask_b32 v10, v10, v11, s18
    dd 0xbf88ef9f    ; 0b8ac: s_wait_alu depctr_va_vdst(14)
    dd 0xdb7c6480, 0x00001201    ; 0b8b0: ds_store_b128 v1, v[18:21] offset:25728
    dd 0xbf88ff83    ; 0b8b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249116, 0x030c0117, 0x12090d0b    ; 0b8bc: v_dual_cndmask_b32 v11, v22, v12, s3 :: v_dual_cndmask_b32 v18, v23, v13, s9
    dd 0xcf249118, 0x6a0c010a, 0x0a130c13    ; 0b8c8: v_dual_cndmask_b32 v19, v24, v12, vcc_lo :: v_dual_cndmask_b32 v10, v10, v12, s19
    dd 0xbf870112    ; 0b8d4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910b, 0x040d0112, 0x0c0a0e0b    ; 0b8d8: v_dual_cndmask_b32 v11, v11, v13, s4 :: v_dual_cndmask_b32 v12, v18, v14, s10
    dd 0xcf249113, 0x0e0d010a, 0x0a6a0d12    ; 0b8e4: v_dual_cndmask_b32 v18, v19, v13, s14 :: v_dual_cndmask_b32 v10, v10, v13, vcc_lo
    dd 0xbf870112    ; 0b8f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca52170e, 0x0b0c190f    ; 0b8f4: v_dual_cndmask_b32 v11, v14, v11 :: v_dual_cndmask_b32 v12, v15, v12
    dd 0xd501000d, 0x003e1d12    ; 0b8fc: v_cndmask_b32_e64 v13, v18, v14, s15
    dd 0xbf870112    ; 0b904: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910a, 0x140e010b, 0x0b050f0a    ; 0b908: v_dual_cndmask_b32 v10, v10, v14, s20 :: v_dual_cndmask_b32 v11, v11, v15, s5
    dd 0xcf24910c, 0x0b10010d, 0x0d100f0c    ; 0b914: v_dual_cndmask_b32 v12, v12, v16, s11 :: v_dual_cndmask_b32 v13, v13, v15, s16
    dd 0xbf870112    ; 0b920: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910a, 0x150f010b, 0x0e06100a    ; 0b924: v_dual_cndmask_b32 v10, v10, v15, s21 :: v_dual_cndmask_b32 v14, v11, v16, s6
    dd 0xd501000b, 0x0032230c    ; 0b930: v_cndmask_b32_e64 v11, v12, v17, s12
    dd 0xbf870092    ; 0b938: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249110, 0x6a0d010a, 0x0d16100c    ; 0b93c: v_dual_cndmask_b32 v12, v16, v13, vcc_lo :: v_dual_cndmask_b32 v13, v10, v16, s22
    dd 0xcf24910e, 0x0711010c, 0x0c11110a    ; 0b948: v_dual_cndmask_b32 v10, v14, v17, s7 :: v_dual_cndmask_b32 v12, v12, v17, s17
    dd 0xbf870002    ; 0b954: s_delay_alu instid0(VALU_DEP_2)
    dd 0x021a1b11    ; 0b958: v_cndmask_b32_e32 v13, v17, v13, vcc_lo
    dd 0xbf880f9f    ; 0b95c: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cf480, 0x00000a01    ; 0b960: ds_store_b128 v1, v[10:13] offset:62592
    dd 0x8c7e177e    ; 0b968: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa0031b    ; 0b96c: s_branch 795
    dd 0xbfcb0001    ; 0b970: s_wait_tensorcnt 0x1
    dd 0xd60b0012, 0x0091ff01, 0x00000090    ; 0b974: v_mad_u32_u24 v18, v1, 0x90, s36
    dd 0x8b05ff05, 0x00000700    ; 0b980: s_and_b32 s5, s5, 0x700
    dd 0xbe8c0081    ; 0b988: s_mov_b32 s12, 1
    dd 0x810dff24, 0x00006480    ; 0b98c: s_add_co_i32 s13, s36, 0x6480
    dd 0x85028602    ; 0b994: s_lshr_b32 s2, s2, 6
    dd 0xd6460013, 0x04490b1b    ; 0b998: v_lshl_add_u32 v19, v27, 5, v18
    dd 0xbe830080    ; 0b9a0: s_mov_b32 s3, 0
    dd 0xbe880090    ; 0b9a4: s_mov_b32 s8, 16
    dd 0x84058105    ; 0b9a8: s_lshl_b32 s5, s5, 1
    dd 0xbf880f9f    ; 0b9ac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x14000013    ; 0b9b0: ds_load_b128 v[20:23], v19 offset:25728
    dd 0xd6550026, 0x04280b0b    ; 0b9b8: v_add3_u32 v38, v11, s5, v10
    dd 0xdbfc6490, 0x1c000013    ; 0b9c0: ds_load_b128 v[28:31], v19 offset:25744
    dd 0xaa94ff02, 0x00005000    ; 0b9c8: s_mul_u64 s[20:21], s[2:3], 0x5000
    dd 0xbf880f9f    ; 0b9d0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x20000026    ; 0b9d4: ds_load_b128 v[32:35], v38 offset:9216
    dd 0xbe8200ff, 0xffff0000    ; 0b9dc: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60000    ; 0b9e4: s_wait_dscnt 0x0
    dd 0xcf452090, 0x00200002, 0x19402018    ; 0b9e8: v_dual_lshlrev_b32 v24, 16, v32 :: v_dual_bitop2_b32 v25, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0b9f4: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0b9fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00210002, 0x21402120    ; 0ba00: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0ba0c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x25402224    ; 0ba14: v_dual_lshlrev_b32 v36, 16, v34 :: v_dual_bitop2_b32 v37, s2, v34 bitop3:0x40
    dd 0xcc5d000a, 0x1a022918    ; 0ba20: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[20:21], 0
    dd 0xbe8200ff, 0xffff0000    ; 0ba28: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 0ba30: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00230002, 0x15402314    ; 0ba34: v_dual_lshlrev_b32 v20, 16, v35 :: v_dual_bitop2_b32 v21, s2, v35 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a2d20    ; 0ba40: v_wmma_f32_16x16x4_f32 v[10:17], v[32:33], v[22:23], v[10:17]
    dd 0xcc5d000a, 0x1c2a3924    ; 0ba48: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[28:29], v[10:17]
    dd 0xbf870003    ; 0ba50: s_delay_alu instid0(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a3d14    ; 0ba54: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbf880f9f    ; 0ba5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2420, 0x14000026    ; 0ba60: ds_load_b128 v[20:23], v38 offset:9248
    dd 0xdbfc64c0, 0x1c000013    ; 0ba68: ds_load_b128 v[28:31], v19 offset:25792
    dd 0xdbfc64d0, 0x20000013    ; 0ba70: ds_load_b128 v[32:35], v19 offset:25808
    dd 0xbe8200ff, 0xffff0000    ; 0ba78: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60002    ; 0ba80: s_wait_dscnt 0x2
    dd 0xcf452090, 0x00140002, 0x19401418    ; 0ba84: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s2, v20 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0ba90: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0ba98: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00150002, 0x15401514    ; 0ba9c: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0baa8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00160002, 0x25401624    ; 0bab0: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s2, v22 bitop3:0x40
    dd 0xbfc60001    ; 0babc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0bac0: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0bac8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 0bad0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00170002, 0x17401716    ; 0bad4: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s2, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0bae0: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0bae8: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0baec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0baf0: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0baf8: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xa98e1446    ; 0bb00: s_add_nc_u64 s[14:15], s[70:71], s[20:21]
    dd 0x84968244    ; 0bb04: s_lshl_b64 s[22:23], s[68:69], 2
    dd 0x84028204    ; 0bb08: s_lshl_b32 s2, s4, 2
    dd 0xbfc60000    ; 0bb0c: s_wait_dscnt 0x0
    dd 0xbe8a00ff, 0x00010000    ; 0bb10: s_mov_b32 s10, 0x10000
    dd 0xbe8900ff, 0x00014000    ; 0bb18: s_mov_b32 s9, 0x14000
    dd 0xbe8600ff, 0x00100000    ; 0bb20: s_mov_b32 s6, 0x100000
    dd 0xbe8500ff, 0x00800000    ; 0bb28: s_mov_b32 s5, 0x800000
    dd 0xbe8b0003    ; 0bb30: s_mov_b32 s11, s3
    dd 0xbe8400ff, 0x07100000    ; 0bb34: s_mov_b32 s4, 0x7100000
    dd 0xbe870005    ; 0bb3c: s_mov_b32 s7, s5
    dd 0xa98e160e    ; 0bb40: s_add_nc_u64 s[14:15], s[14:15], s[22:23]
    dd 0xbf870499    ; 0bb44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa992020e    ; 0bb48: s_add_nc_u64 s[18:19], s[14:15], s[2:3]
    dd 0xa98eff12, 0x00000100    ; 0bb4c: s_add_nc_u64 s[14:15], s[18:19], 0x100
    dd 0xbf870499    ; 0bb54: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0fff0f, 0x01ffffff    ; 0bb58: s_and_b32 s15, s15, 0x1ffffff
    dd 0xbe8f129f    ; 0bb60: s_bitset1_b32 s15, 31
    dd 0xbf870009    ; 0bb64: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 0bb68: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0bb74: v_nop
    dd 0xbfcb0001    ; 0bb78: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0bb7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2440, 0x14000026    ; 0bb80: ds_load_b128 v[20:23], v38 offset:9280
    dd 0xdbfc6d80, 0x1c000013    ; 0bb88: ds_load_b128 v[28:31], v19 offset:28032
    dd 0xdbfc6d90, 0x20000013    ; 0bb90: ds_load_b128 v[32:35], v19 offset:28048
    dd 0xbe8e00ff, 0xffff0000    ; 0bb98: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0bba0: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0bba4: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bbb0: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0bbb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0bbbc: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bbc8: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0bbd0: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0bbdc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0bbe0: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0bbe8: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0bbf0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0bbf4: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0bc00: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0bc08: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0bc0c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0bc10: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0bc18: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0bc20: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2460, 0x14000026    ; 0bc24: ds_load_b128 v[20:23], v38 offset:9312
    dd 0xdbfc6dc0, 0x1c000013    ; 0bc2c: ds_load_b128 v[28:31], v19 offset:28096
    dd 0xdbfc6dd0, 0x20000013    ; 0bc34: ds_load_b128 v[32:35], v19 offset:28112
    dd 0xbe8e00ff, 0xffff0000    ; 0bc3c: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0bc44: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0bc48: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bc54: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0bc5c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0bc60: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bc6c: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0bc74: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0bc80: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0bc84: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0bc8c: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0bc94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0bc98: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0bca4: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0bcac: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0bcb0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0bcb4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0bcbc: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfc60000    ; 0bcc4: s_wait_dscnt 0x0
    dd 0xbe90000c    ; 0bcc8: s_mov_b32 s16, s12
    dd 0x8111ff24, 0x00006d80    ; 0bccc: s_add_co_i32 s17, s36, 0x6d80
    dd 0xa992ff12, 0x00000180    ; 0bcd4: s_add_nc_u64 s[18:19], s[18:19], 0x180
    dd 0xbf870499    ; 0bcdc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0eff13, 0x01ffffff    ; 0bce0: s_and_b32 s14, s19, 0x1ffffff
    dd 0x8c13ff0e, 0x80000000    ; 0bce8: s_or_b32 s19, s14, 0x80000000
    dd 0xbf870009    ; 0bcf0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 0bcf4: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0bd00: v_nop
    dd 0xbfcb0001    ; 0bd04: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0bd08: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2480, 0x14000026    ; 0bd0c: ds_load_b128 v[20:23], v38 offset:9344
    dd 0xdbfc6480, 0x1c000013    ; 0bd14: ds_load_b128 v[28:31], v19 offset:25728
    dd 0xdbfc6490, 0x20000013    ; 0bd1c: ds_load_b128 v[32:35], v19 offset:25744
    dd 0xbe8e00ff, 0xffff0000    ; 0bd24: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0bd2c: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0bd30: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bd3c: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0bd44: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0bd48: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bd54: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0bd5c: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0bd68: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0bd6c: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0bd74: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0bd7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0bd80: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0bd8c: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0bd94: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0bd98: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0bd9c: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0bda4: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0bdac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24a0, 0x14000026    ; 0bdb0: ds_load_b128 v[20:23], v38 offset:9376
    dd 0xdbfc64c0, 0x1c000013    ; 0bdb8: ds_load_b128 v[28:31], v19 offset:25792
    dd 0xdbfc64d0, 0x20000013    ; 0bdc0: ds_load_b128 v[32:35], v19 offset:25808
    dd 0xbe8e00ff, 0xffff0000    ; 0bdc8: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0bdd0: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0bdd4: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bde0: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0bde8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0bdec: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bdf8: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0be00: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0be0c: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0be10: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0be18: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0be20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0be24: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0be30: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0be38: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0be3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0be40: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0be48: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfc60000    ; 0be50: s_wait_dscnt 0x0
    dd 0xf4102380, 0xf8000060    ; 0be54: s_load_b64 s[14:15], s[0:1], 0x60 nv
    dd 0xbfc70000    ; 0be5c: s_wait_kmcnt 0x0
    dd 0xa98e140e    ; 0be60: s_add_nc_u64 s[14:15], s[14:15], s[20:21]
    dd 0xbf870499    ; 0be64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa98e160e    ; 0be68: s_add_nc_u64 s[14:15], s[14:15], s[22:23]
    dd 0xa982020e    ; 0be6c: s_add_nc_u64 s[2:3], s[14:15], s[2:3]
    dd 0xbf870499    ; 0be70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa98eff02, 0x00000200    ; 0be74: s_add_nc_u64 s[14:15], s[2:3], 0x200
    dd 0x8b0fff0f, 0x01ffffff    ; 0be7c: s_and_b32 s15, s15, 0x1ffffff
    dd 0xbf870499    ; 0be84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8f129f    ; 0be88: s_bitset1_b32 s15, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 0be8c: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0be98: v_nop
    dd 0xbfcb0001    ; 0be9c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0bea0: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24c0, 0x14000026    ; 0bea4: ds_load_b128 v[20:23], v38 offset:9408
    dd 0xdbfc6d80, 0x1c000013    ; 0beac: ds_load_b128 v[28:31], v19 offset:28032
    dd 0xdbfc6d90, 0x20000013    ; 0beb4: ds_load_b128 v[32:35], v19 offset:28048
    dd 0xbe8e00ff, 0xffff0000    ; 0bebc: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0bec4: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0bec8: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bed4: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0bedc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0bee0: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0beec: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0bef4: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0bf00: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0bf04: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0bf0c: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0bf14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0bf18: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0bf24: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0bf2c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0bf30: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0bf34: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0bf3c: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0bf44: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24e0, 0x14000026    ; 0bf48: ds_load_b128 v[20:23], v38 offset:9440
    dd 0xdbfc6dc0, 0x1c000013    ; 0bf50: ds_load_b128 v[28:31], v19 offset:28096
    dd 0xdbfc6dd0, 0x20000013    ; 0bf58: ds_load_b128 v[32:35], v19 offset:28112
    dd 0xbe8e00ff, 0xffff0000    ; 0bf60: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0bf68: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0bf6c: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bf78: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0bf80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0bf84: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0bf90: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0bf98: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0bfa4: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0bfa8: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0bfb0: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0bfb8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0bfbc: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0bfc8: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0bfd0: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0bfd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0bfd8: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0bfe0: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfc60000    ; 0bfe8: s_wait_dscnt 0x0
    dd 0xa992ff02, 0x00000280    ; 0bfec: s_add_nc_u64 s[18:19], s[2:3], 0x280
    dd 0xbf870499    ; 0bff4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0eff13, 0x01ffffff    ; 0bff8: s_and_b32 s14, s19, 0x1ffffff
    dd 0x8c13ff0e, 0x80000000    ; 0c000: s_or_b32 s19, s14, 0x80000000
    dd 0xbf870009    ; 0c008: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 0c00c: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0c018: v_nop
    dd 0xbfcb0001    ; 0c01c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0c020: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2500, 0x14000026    ; 0c024: ds_load_b128 v[20:23], v38 offset:9472
    dd 0xdbfc6480, 0x1c000013    ; 0c02c: ds_load_b128 v[28:31], v19 offset:25728
    dd 0xdbfc6490, 0x20000013    ; 0c034: ds_load_b128 v[32:35], v19 offset:25744
    dd 0xbe8e00ff, 0xffff0000    ; 0c03c: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0c044: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0c048: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0c054: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0c05c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0c060: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0c06c: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0c074: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c080: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c084: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0c08c: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0c094: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0c098: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c0a4: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c0ac: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c0b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c0b4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c0bc: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0c0c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2520, 0x14000026    ; 0c0c8: ds_load_b128 v[20:23], v38 offset:9504
    dd 0xdbfc64c0, 0x1c000013    ; 0c0d0: ds_load_b128 v[28:31], v19 offset:25792
    dd 0xdbfc64d0, 0x20000013    ; 0c0d8: ds_load_b128 v[32:35], v19 offset:25808
    dd 0xbe8e00ff, 0xffff0000    ; 0c0e0: s_mov_b32 s14, 0xffff0000
    dd 0xbfc60002    ; 0c0e8: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000e, 0x19401418    ; 0c0ec: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s14, v20 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0c0f8: s_mov_b32 s14, 0xffff0000
    dd 0xbf8704a9    ; 0c100: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000e, 0x15401514    ; 0c104: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s14, v21 bitop3:0x40
    dd 0xbe8e00ff, 0xffff0000    ; 0c110: s_mov_b32 s14, 0xffff0000
    dd 0xcf452090, 0x0016000e, 0x25401624    ; 0c118: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s14, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c124: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c128: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8e00ff, 0xffff0000    ; 0c130: s_mov_b32 s14, 0xffff0000
    dd 0xbf870119    ; 0c138: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000e, 0x17401716    ; 0c13c: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s14, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c148: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c150: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c154: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c158: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c160: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfc60000    ; 0c168: s_wait_dscnt 0x0
    dd 0xa98eff02, 0x00000300    ; 0c16c: s_add_nc_u64 s[14:15], s[2:3], 0x300
    dd 0xbf870499    ; 0c174: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0fff0f, 0x01ffffff    ; 0c178: s_and_b32 s15, s15, 0x1ffffff
    dd 0xbe8f129f    ; 0c180: s_bitset1_b32 s15, 31
    dd 0xbf870009    ; 0c184: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 0c188: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0c194: v_nop
    dd 0xbfcb0001    ; 0c198: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0c19c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2540, 0x14000026    ; 0c1a0: ds_load_b128 v[20:23], v38 offset:9536
    dd 0xdbfc6d80, 0x1c000013    ; 0c1a8: ds_load_b128 v[28:31], v19 offset:28032
    dd 0xdbfc6d90, 0x20000013    ; 0c1b0: ds_load_b128 v[32:35], v19 offset:28048
    dd 0xbe8d00ff, 0xffff0000    ; 0c1b8: s_mov_b32 s13, 0xffff0000
    dd 0xbfc60002    ; 0c1c0: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000d, 0x19401418    ; 0c1c4: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s13, v20 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 0c1d0: s_mov_b32 s13, 0xffff0000
    dd 0xbf8704a9    ; 0c1d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000d, 0x15401514    ; 0c1dc: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s13, v21 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 0c1e8: s_mov_b32 s13, 0xffff0000
    dd 0xcf452090, 0x0016000d, 0x25401624    ; 0c1f0: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s13, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c1fc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c200: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8d00ff, 0xffff0000    ; 0c208: s_mov_b32 s13, 0xffff0000
    dd 0xbf870119    ; 0c210: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000d, 0x17401716    ; 0c214: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s13, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c220: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c228: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c22c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c230: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c238: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0c240: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2560, 0x14000026    ; 0c244: ds_load_b128 v[20:23], v38 offset:9568
    dd 0xdbfc6dc0, 0x1c000013    ; 0c24c: ds_load_b128 v[28:31], v19 offset:28096
    dd 0xdbfc6dd0, 0x20000013    ; 0c254: ds_load_b128 v[32:35], v19 offset:28112
    dd 0xbe8d00ff, 0xffff0000    ; 0c25c: s_mov_b32 s13, 0xffff0000
    dd 0xbfc60002    ; 0c264: s_wait_dscnt 0x2
    dd 0xcf452090, 0x0014000d, 0x19401418    ; 0c268: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s13, v20 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 0c274: s_mov_b32 s13, 0xffff0000
    dd 0xbf8704a9    ; 0c27c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0015000d, 0x15401514    ; 0c280: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s13, v21 bitop3:0x40
    dd 0xbe8d00ff, 0xffff0000    ; 0c28c: s_mov_b32 s13, 0xffff0000
    dd 0xcf452090, 0x0016000d, 0x25401624    ; 0c294: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s13, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c2a0: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c2a4: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8d00ff, 0xffff0000    ; 0c2ac: s_mov_b32 s13, 0xffff0000
    dd 0xbf870119    ; 0c2b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x0017000d, 0x17401716    ; 0c2b8: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s13, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c2c4: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c2cc: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c2d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c2d4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c2dc: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfc60000    ; 0c2e4: s_wait_dscnt 0x0
    dd 0xbe8d0011    ; 0c2e8: s_mov_b32 s13, s17
    dd 0xa98eff02, 0x00000380    ; 0c2ec: s_add_nc_u64 s[14:15], s[2:3], 0x380
    dd 0xbf870499    ; 0c2f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b02ff0f, 0x01ffffff    ; 0c2f8: s_and_b32 s2, s15, 0x1ffffff
    dd 0x8c0fff02, 0x80000000    ; 0c300: s_or_b32 s15, s2, 0x80000000
    dd 0xbf870009    ; 0c308: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 0c30c: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0c318: v_nop
    dd 0xbfcb0001    ; 0c31c: s_wait_tensorcnt 0x1
    dd 0xbf880f9f    ; 0c320: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2580, 0x14000026    ; 0c324: ds_load_b128 v[20:23], v38 offset:9600
    dd 0xdbfc6480, 0x1c000013    ; 0c32c: ds_load_b128 v[28:31], v19 offset:25728
    dd 0xdbfc6490, 0x20000013    ; 0c334: ds_load_b128 v[32:35], v19 offset:25744
    dd 0xbe8200ff, 0xffff0000    ; 0c33c: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60002    ; 0c344: s_wait_dscnt 0x2
    dd 0xcf452090, 0x00140002, 0x19401418    ; 0c348: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s2, v20 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c354: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0c35c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00150002, 0x15401514    ; 0c360: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c36c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00160002, 0x25401624    ; 0c374: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s2, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c380: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c384: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0c38c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 0c394: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00170002, 0x17401716    ; 0c398: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s2, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c3a4: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c3ac: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c3b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c3b4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c3bc: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0c3c4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25a0, 0x14000026    ; 0c3c8: ds_load_b128 v[20:23], v38 offset:9632
    dd 0xdbfc64c0, 0x1c000013    ; 0c3d0: ds_load_b128 v[28:31], v19 offset:25792
    dd 0xdbfc64d0, 0x20000013    ; 0c3d8: ds_load_b128 v[32:35], v19 offset:25808
    dd 0xbe8200ff, 0xffff0000    ; 0c3e0: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60002    ; 0c3e8: s_wait_dscnt 0x2
    dd 0xcf452090, 0x00140002, 0x19401418    ; 0c3ec: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s2, v20 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c3f8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0c400: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00150002, 0x15401514    ; 0c404: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c410: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00160002, 0x25401624    ; 0c418: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s2, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c424: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c428: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0c430: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 0c438: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00170002, 0x17401716    ; 0c43c: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s2, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c448: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c450: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c454: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c458: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c460: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfcb0000    ; 0c468: s_wait_tensorcnt 0x0
    dd 0xbf880f9f    ; 0c46c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25c0, 0x14000026    ; 0c470: ds_load_b128 v[20:23], v38 offset:9664
    dd 0xdbfc6d80, 0x1c000013    ; 0c478: ds_load_b128 v[28:31], v19 offset:28032
    dd 0xdbfc6d90, 0x20000013    ; 0c480: ds_load_b128 v[32:35], v19 offset:28048
    dd 0xbe8200ff, 0xffff0000    ; 0c488: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60002    ; 0c490: s_wait_dscnt 0x2
    dd 0xcf452090, 0x00140002, 0x19401418    ; 0c494: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s2, v20 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c4a0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0c4a8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00150002, 0x15401514    ; 0c4ac: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c4b8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00160002, 0x25401624    ; 0c4c0: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s2, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c4cc: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c4d0: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0c4d8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 0c4e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00170002, 0x17401716    ; 0c4e4: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s2, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c4f0: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c4f8: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c4fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c500: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c508: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbf880f9f    ; 0c510: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25e0, 0x14000026    ; 0c514: ds_load_b128 v[20:23], v38 offset:9696
    dd 0xdbfc6dc0, 0x1c000013    ; 0c51c: ds_load_b128 v[28:31], v19 offset:28096
    dd 0xdbfc6dd0, 0x20000013    ; 0c524: ds_load_b128 v[32:35], v19 offset:28112
    dd 0xbe8200ff, 0xffff0000    ; 0c52c: s_mov_b32 s2, 0xffff0000
    dd 0xbfc60002    ; 0c534: s_wait_dscnt 0x2
    dd 0xcf452090, 0x00140002, 0x19401418    ; 0c538: v_dual_lshlrev_b32 v24, 16, v20 :: v_dual_bitop2_b32 v25, s2, v20 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c544: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 0c54c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00150002, 0x15401514    ; 0c550: v_dual_lshlrev_b32 v20, 16, v21 :: v_dual_bitop2_b32 v21, s2, v21 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 0c55c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00160002, 0x25401624    ; 0c564: v_dual_lshlrev_b32 v36, 16, v22 :: v_dual_bitop2_b32 v37, s2, v22 bitop3:0x40
    dd 0xbfc60001    ; 0c570: s_wait_dscnt 0x1
    dd 0xcc5d000a, 0x1c2a3918    ; 0c574: v_wmma_f32_16x16x4_f32 v[10:17], v[24:25], v[28:29], v[10:17]
    dd 0xbe8200ff, 0xffff0000    ; 0c57c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870119    ; 0c584: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf452090, 0x00170002, 0x17401716    ; 0c588: v_dual_lshlrev_b32 v22, 16, v23 :: v_dual_bitop2_b32 v23, s2, v23 bitop3:0x40
    dd 0xcc5d000a, 0x1c2a3d14    ; 0c594: v_wmma_f32_16x16x4_f32 v[10:17], v[20:21], v[30:31], v[10:17]
    dd 0xbfc60000    ; 0c59c: s_wait_dscnt 0x0
    dd 0xbf870191    ; 0c5a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc5d000a, 0x1c2a4124    ; 0c5a4: v_wmma_f32_16x16x4_f32 v[10:17], v[36:37], v[32:33], v[10:17]
    dd 0xcc5d000a, 0x1c2a4516    ; 0c5ac: v_wmma_f32_16x16x4_f32 v[10:17], v[22:23], v[34:35], v[10:17]
    dd 0xbfc60000    ; 0c5b4: s_wait_dscnt 0x0
    dd 0xbe82007e    ; 0c5b8: s_mov_b32 s2, exec_lo
    dd 0x7d943680    ; 0c5bc: v_cmpx_eq_u32_e32 0, v27
    dd 0x30020287    ; 0c5c0: v_lshlrev_b32_e32 v1, 7, v1
    dd 0xbf870001    ; 0c5c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4c020312    ; 0c5c8: v_sub_nc_u32_e32 v1, v18, v1
    dd 0xbf880f9f    ; 0c5cc: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6480, 0x00000a01    ; 0c5d0: ds_store_b128 v1, v[10:13] offset:25728
    dd 0x8c7e027e    ; 0c5d8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbe8c0054    ; 0c5dc: s_mov_b32 s12, s84
    dd 0xbfc60000    ; 0c5e0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0c5e4: s_barrier_signal -1
    dd 0xbf94ffff    ; 0c5e8: s_barrier_wait 0xffff
    dd 0xbe82007e    ; 0c5ec: s_mov_b32 s2, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 0c5f0: v_cmpx_gt_u32_e32 0x68, v0
    dd 0x8d02027e    ; 0c5f8: s_xor_b32 s2, exec_lo, s2
    dd 0xbfa500df    ; 0c5fc: s_cbranch_execz 223
    dd 0xbf88ff83    ; 0c600: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 0c604: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf870091    ; 0c610: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7390001, 0x0202028b    ; 0c614: v_lshrrev_b16 v1.l, 11, v1.l
    dd 0x7e16d701    ; 0c61c: v_cvt_u32_u16_e32 v11, v1.l
    dd 0xd7050001, 0x02013501    ; 0c620: v_mul_lo_u16 v1.l, v1.l, 26
    dd 0xbf870091    ; 0c628: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd704000a, 0x02020300    ; 0c62c: v_sub_nc_u16 v10.l, v0.l, v1.l
    dd 0xd7620001, 0x0201ff0a, 0x000000ff    ; 0c634: v_and_b16 v1.l, v10.l, 0xff
    dd 0x361814ff, 0x000000ff    ; 0c640: v_and_b32_e32 v12, 0xff, v10
    dd 0xbe83007e    ; 0c648: s_mov_b32 s3, exec_lo
    dd 0xbf870002    ; 0c64c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7d720297    ; 0c650: v_cmpx_lt_u16_e32 23, v1.l
    dd 0x8d03037e    ; 0c654: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa5002f    ; 0c658: s_cbranch_execz 47
    dd 0x301a1683    ; 0c65c: v_lshlrev_b32_e32 v13, 3, v11
    dd 0xbf870091    ; 0c660: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd646000d, 0x0435050c    ; 0c664: v_lshl_add_u32 v13, v12, 2, v13
    dd 0x4a241aff, 0x00013c80    ; 0c66c: v_add_nc_u32_e32 v18, 0x13c80, v13
    dd 0x4a201aff, 0x00013c20    ; 0c674: v_add_nc_u32_e32 v16, 0x13c20, v13
    dd 0x4a221aff, 0x00013c40    ; 0c67c: v_add_nc_u32_e32 v17, 0x13c40, v13
    dd 0x4a1a1aff, 0x00013c60    ; 0c684: v_add_nc_u32_e32 v13, 0x13c60, v13
    dd 0xbf883f9f    ; 0c68c: s_wait_alu depctr_va_vdst(3)
    dd 0xd8dc0800, 0x0e000012    ; 0c690: ds_load_2addr_b32 v[14:15], v18 offset1:8
    dd 0xbf882f9f    ; 0c698: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d80000, 0x13000010    ; 0c69c: ds_load_b32 v19, v16
    dd 0xbf881f9f    ; 0c6a4: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x14000011    ; 0c6a8: ds_load_b32 v20, v17
    dd 0xbf880f9f    ; 0c6b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d80000, 0x0d00000d    ; 0c6b4: ds_load_b32 v13, v13
    dd 0xbf88ff87    ; 0c6bc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8dc1810, 0x10000012    ; 0c6c0: ds_load_2addr_b32 v[16:17], v18 offset0:16 offset1:24
    dd 0xbf88ff83    ; 0c6c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d80080, 0x12000012    ; 0c6cc: ds_load_b32 v18, v18 offset:128
    dd 0xbfc60004    ; 0c6d4: s_wait_dscnt 0x4
    dd 0x06262680    ; 0c6d8: v_add_f32_e32 v19, 0, v19
    dd 0xbfc60003    ; 0c6dc: s_wait_dscnt 0x3
    dd 0xbf8700a1    ; 0c6e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06262913    ; 0c6e4: v_add_f32_e32 v19, v19, v20
    dd 0xbfc60002    ; 0c6e8: s_wait_dscnt 0x2
    dd 0x061a1b13    ; 0c6ec: v_add_f32_e32 v13, v19, v13
    dd 0xbf870091    ; 0c6f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a1d0d    ; 0c6f4: v_add_f32_e32 v13, v13, v14
    dd 0x061a1f0d    ; 0c6f8: v_add_f32_e32 v13, v13, v15
    dd 0xbfc60001    ; 0c6fc: s_wait_dscnt 0x1
    dd 0xbf870091    ; 0c700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a210d    ; 0c704: v_add_f32_e32 v13, v13, v16
    dd 0x061a230d    ; 0c708: v_add_f32_e32 v13, v13, v17
    dd 0xbfc60000    ; 0c70c: s_wait_dscnt 0x0
    dd 0xbf870001    ; 0c710: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061a250d    ; 0c714: v_add_f32_e32 v13, v13, v18
    dd 0xbe833003    ; 0c718: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa5006d    ; 0c71c: s_cbranch_execz 109
    dd 0xf4102100, 0xf8000060    ; 0c720: s_load_b64 s[4:5], s[0:1], 0x60 nv
    dd 0xbfc70000    ; 0c728: s_wait_kmcnt 0x0
    dd 0xbf108004    ; 0c72c: s_cmp_eq_u64 s[4:5], 0
    dd 0xbfa20067    ; 0c730: s_cbranch_scc1 103
    dd 0x7c780290    ; 0c734: v_cmp_gt_u16_e32 vcc_lo, 16, v1.l
    dd 0xcf4110d0, 0x000c0082, 0x0d000b01    ; 0c738: v_dual_add_nc_u32 v1, -16, v12 :: v_dual_lshlrev_b32 v13, 2, v11
    dd 0xca2000ff, 0x0e0e18c8, 0x00001200    ; 0c744: v_dual_mov_b32 v14, 0x1200 :: v_dual_add_nc_u32 v15, -8, v12
    dd 0x7e2002ff, 0x00002400    ; 0c750: v_mov_b32_e32 v16, 0x2400
    dd 0x7e2202ff, 0x00003600    ; 0c758: v_mov_b32_e32 v17, 0x3600
    dd 0xbf88ff83    ; 0c760: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e2402ff, 0x00004800    ; 0c764: v_mov_b32_e32 v18, 0x4800
    dd 0x7e2602ff, 0x00005a00    ; 0c76c: v_mov_b32_e32 v19, 0x5a00
    dd 0x7e2802ff, 0x00006c00    ; 0c774: v_mov_b32_e32 v20, 0x6c00
    dd 0x7e2a02ff, 0x00007e00    ; 0c77c: v_mov_b32_e32 v21, 0x7e00
    dd 0xd5010016, 0x01a900ff, 0x00009000    ; 0c784: v_cndmask_b32_e64 v22, 0x9000, 0, vcc_lo
    dd 0xca521901, 0x010e1cff, 0x00009000    ; 0c790: v_dual_cndmask_b32 v1, v1, v12 :: v_dual_cndmask_b32 v14, 0x9000, v14
    dd 0x0218190f    ; 0c79c: v_cndmask_b32_e32 v12, v15, v12, vcc_lo
    dd 0xca5220ff, 0x0f1022ff, 0x0000a200    ; 0c7a0: v_dual_cndmask_b32 v15, 0xa200, v16 :: v_dual_cndmask_b32 v16, 0xa200, v17
    dd 0xca5224ff, 0x111226ff, 0x0000b400    ; 0c7ac: v_dual_cndmask_b32 v17, 0xb400, v18 :: v_dual_cndmask_b32 v18, 0xb400, v19
    dd 0xca5228ff, 0x13142aff, 0x0000c600    ; 0c7b8: v_dual_cndmask_b32 v19, 0xc600, v20 :: v_dual_cndmask_b32 v20, 0xc600, v21
    dd 0xbf870094    ; 0c7c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf451084, 0x00010084, 0x0c000c01    ; 0c7c8: v_dual_lshlrev_b32 v1, 4, v1 :: v_dual_lshlrev_b32 v12, 4, v12
    dd 0xd6550015, 0x04360316    ; 0c7d4: v_add3_u32 v21, v22, v1, v13
    dd 0xbf870002    ; 0c7dc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000e, 0x0436190e    ; 0c7e0: v_add3_u32 v14, v14, v12, v13
    dd 0xd655000f, 0x0436030f    ; 0c7e8: v_add3_u32 v15, v15, v1, v13
    dd 0xd6550010, 0x04361910    ; 0c7f0: v_add3_u32 v16, v16, v12, v13
    dd 0xd6550011, 0x04360311    ; 0c7f8: v_add3_u32 v17, v17, v1, v13
    dd 0xd6550012, 0x04361912    ; 0c800: v_add3_u32 v18, v18, v12, v13
    dd 0xbf885f9f    ; 0c808: s_wait_alu depctr_va_vdst(5)
    dd 0xd8d86480, 0x15000015    ; 0c80c: ds_load_b32 v21, v21 offset:25728
    dd 0xbf884f9f    ; 0c814: s_wait_alu depctr_va_vdst(4)
    dd 0xd8d86480, 0x0e00000e    ; 0c818: ds_load_b32 v14, v14 offset:25728
    dd 0xbf883f9f    ; 0c820: s_wait_alu depctr_va_vdst(3)
    dd 0xd8d86480, 0x0f00000f    ; 0c824: ds_load_b32 v15, v15 offset:25728
    dd 0xbf882f9f    ; 0c82c: s_wait_alu depctr_va_vdst(2)
    dd 0xd8d86480, 0x10000010    ; 0c830: ds_load_b32 v16, v16 offset:25728
    dd 0xbf881f9f    ; 0c838: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86480, 0x11000011    ; 0c83c: ds_load_b32 v17, v17 offset:25728
    dd 0xbf880f9f    ; 0c844: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x12000012    ; 0c848: ds_load_b32 v18, v18 offset:25728
    dd 0xd6550001, 0x04360313    ; 0c850: v_add3_u32 v1, v19, v1, v13
    dd 0xd655000c, 0x04361914    ; 0c858: v_add3_u32 v12, v20, v12, v13
    dd 0xbf881f9f    ; 0c860: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86480, 0x01000001    ; 0c864: ds_load_b32 v1, v1 offset:25728
    dd 0xbf880f9f    ; 0c86c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x0c00000c    ; 0c870: ds_load_b32 v12, v12 offset:25728
    dd 0xbfc60007    ; 0c878: s_wait_dscnt 0x7
    dd 0x061a2a80    ; 0c87c: v_add_f32_e32 v13, 0, v21
    dd 0xbfc60006    ; 0c880: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 0c884: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061a1d0d    ; 0c888: v_add_f32_e32 v13, v13, v14
    dd 0xbfc60005    ; 0c88c: s_wait_dscnt 0x5
    dd 0x061a1f0d    ; 0c890: v_add_f32_e32 v13, v13, v15
    dd 0xbfc60004    ; 0c894: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 0c898: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061a210d    ; 0c89c: v_add_f32_e32 v13, v13, v16
    dd 0xbfc60003    ; 0c8a0: s_wait_dscnt 0x3
    dd 0x061a230d    ; 0c8a4: v_add_f32_e32 v13, v13, v17
    dd 0xbfc60002    ; 0c8a8: s_wait_dscnt 0x2
    dd 0xbf8700b1    ; 0c8ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x061a250d    ; 0c8b0: v_add_f32_e32 v13, v13, v18
    dd 0xbfc60001    ; 0c8b4: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 0c8b8: s_wait_alu depctr_vm_vsrc(1)
    dd 0x0602030d    ; 0c8bc: v_add_f32_e32 v1, v13, v1
    dd 0xbfc60000    ; 0c8c0: s_wait_dscnt 0x0
    dd 0xbf870001    ; 0c8c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061a1901    ; 0c8c8: v_add_f32_e32 v13, v1, v12
    dd 0xbfa00001    ; 0c8cc: s_branch 1
    dd 0x7e1a0280    ; 0c8d0: v_mov_b32_e32 v13, 0
    dd 0x8c7e037e    ; 0c8d4: s_or_b32 exec_lo, exec_lo, s3
    dd 0xf41000c0, 0xf80000bc    ; 0c8d8: s_load_b32 s3, s[0:1], 0xbc nv
    dd 0x4a021621    ; 0c8e0: v_add_nc_u32_e32 v1, s33, v11
    dd 0xbe84007e    ; 0c8e4: s_mov_b32 s4, exec_lo
    dd 0xbfc70000    ; 0c8e8: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 0c8ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880203    ; 0c8f0: v_cmpx_gt_i32_e32 s3, v1
    dd 0xbe8c0054    ; 0c8f4: s_mov_b32 s12, s84
    dd 0xbfa5001e    ; 0c8f8: s_cbranch_execz 30
    dd 0xf4102180, 0xf8000088    ; 0c8fc: s_load_b64 s[6:7], s[0:1], 0x88 nv
    dd 0xbe8500ff, 0x000000ff    ; 0c904: s_mov_b32 s5, 0xff
    dd 0xbf8704b9    ; 0c90c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x0a400a0b    ; 0c910: v_dual_mov_b32 v11, 0 :: v_dual_bitop2_b32 v10, s5, v10 bitop3:0x40
    dd 0x7c9a1ac1    ; 0c91c: v_cmp_ne_u32_e32 vcc_lo, -1, v13
    dd 0xbe8d0080    ; 0c920: s_mov_b32 s13, 0
    dd 0xd6fa000e, 0x00311501    ; 0c924: v_mad_nc_u64_u32 v[14:15], v1, 10, s[12:13]
    dd 0xbf870133    ; 0c92c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xca621aff, 0x010a1482, 0x7fc00000    ; 0c930: v_dual_cndmask_b32 v1, 0x7fc00000, v13 :: v_dual_lshlrev_b32 v10, 2, v10
    dd 0xbfc70000    ; 0c93c: s_wait_kmcnt 0x0
    dd 0xbf88ff83    ; 0c940: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa000c, 0x0019ff0e, 0x00000068    ; 0c944: v_mad_nc_u64_u32 v[12:13], v14, 0x68, s[6:7]
    dd 0xbf870091    ; 0c950: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b000d, 0x0435ff0f, 0x00000068    ; 0c954: v_mad_u32_u24 v13, v15, 0x68, v13
    dd 0x5014150c    ; 0c960: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbf880f9f    ; 0c964: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x00880000, 0x0000000a    ; 0c968: global_store_b32 v[10:11], v1, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0c974: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 0c978: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe822202    ; 0c97c: s_or_saveexec_b32 s2, s2
    dd 0x7e1c0203    ; 0c980: v_mov_b32_e32 v14, s3
    dd 0x8d7e027e    ; 0c984: s_xor_b32 exec_lo, exec_lo, s2
    dd 0xbfa50004    ; 0c988: s_cbranch_execz 4
    dd 0xf41000c0, 0xf80000bc    ; 0c98c: s_load_b32 s3, s[0:1], 0xbc nv
    dd 0xbfc70000    ; 0c994: s_wait_kmcnt 0x0
    dd 0x7e1c0203    ; 0c998: v_mov_b32_e32 v14, s3
    dd 0x8c7e027e    ; 0c99c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 0c9a0: s_wait_storecnt 0x0
    dd 0xbf068080    ; 0c9a4: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 0c9a8: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0c9ac: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 0c9b0: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 0c9b4: s_barrier_signal -3
    dd 0xbf94fffd    ; 0c9b8: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 0c9bc: global_inv scope:SCOPE_SE
    dd 0x7e040500    ; 0c9c8: v_readfirstlane_b32 s2, v0
    dd 0xbf88ff83    ; 0c9cc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x10000080    ; 0c9d0: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v1, 0
    dd 0xcf208080, 0x00000080, 0x0d00000f    ; 0c9d8: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v13, 0
    dd 0xcf208080, 0x00000080, 0x0a00000c    ; 0c9e4: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v10, 0
    dd 0x7e160280    ; 0c9f0: v_mov_b32_e32 v11, 0
    dd 0x85028602    ; 0c9f4: s_lshr_b32 s2, s2, 6
    dd 0xbf870009    ; 0c9f8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81022102    ; 0c9fc: s_add_co_i32 s2, s2, s33
    dd 0xbe86007e    ; 0ca00: s_mov_b32 s6, exec_lo
    dd 0x7d821c02    ; 0ca04: v_cmpx_lt_i32_e32 s2, v14
    dd 0xbfa500d6    ; 0ca08: s_cbranch_execz 214
    dd 0xbf850001    ; 0ca0c: s_clause 0x1
    dd 0xf4102100, 0xf8000060    ; 0ca10: s_load_b64 s[4:5], s[0:1], 0x60 nv
    dd 0xf4102200, 0xf8000088    ; 0ca18: s_load_b64 s[8:9], s[0:1], 0x88 nv
    dd 0xbe830080    ; 0ca20: s_mov_b32 s3, 0
    dd 0x7e0e0500    ; 0ca24: v_readfirstlane_b32 s7, v0
    dd 0xaa8aff02, 0x00000410    ; 0ca28: s_mul_u64 s[10:11], s[2:3], 0x410
    dd 0x85028607    ; 0ca30: s_lshr_b32 s2, s7, 6
    dd 0xbfc70000    ; 0ca34: s_wait_kmcnt 0x0
    dd 0xbf108004    ; 0ca38: s_cmp_eq_u64 s[4:5], 0
    dd 0xa9840a08    ; 0ca3c: s_add_nc_u64 s[4:5], s[8:9], s[10:11]
    dd 0x980880c1    ; 0ca40: s_cselect_b32 s8, -1, 0
    dd 0xbe90000c    ; 0ca44: s_mov_b32 s16, s12
    dd 0xbf07890c    ; 0ca48: s_cmp_lg_u32 s12, 9
    dd 0x980980c1    ; 0ca4c: s_cselect_b32 s9, -1, 0
    dd 0xbf870009    ; 0ca50: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c080809    ; 0ca54: s_or_b32 s8, s9, s8
    dd 0xbf0d8507    ; 0ca58: s_bitcmp1_b32 s7, 5
    dd 0x980780c1    ; 0ca5c: s_cselect_b32 s7, -1, 0
    dd 0x81022102    ; 0ca60: s_add_co_i32 s2, s2, s33
    dd 0x8c070708    ; 0ca64: s_or_b32 s7, s8, s7
    dd 0x7c9c1c02    ; 0ca68: v_cmp_ge_u32_e32 vcc_lo, s2, v14
    dd 0x8c026a07    ; 0ca6c: s_or_b32 s2, s7, vcc_lo
    dd 0xbf870499    ; 0ca70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe872002    ; 0ca74: s_and_saveexec_b32 s7, s2
    dd 0x8d02077e    ; 0ca78: s_xor_b32 s2, exec_lo, s7
    dd 0xbfa5002e    ; 0ca7c: s_cbranch_execz 46
    dd 0x7e020280    ; 0ca80: v_mov_b32_e32 v1, 0
    dd 0xbe83007e    ; 0ca84: s_mov_b32 s3, exec_lo
    dd 0x7d98348a    ; 0ca88: v_cmpx_gt_u32_e32 10, v26
    dd 0xbfa50005    ; 0ca8c: s_cbranch_execz 5
    dd 0x1602349a    ; 0ca90: v_mul_u32_u24_e32 v1, 26, v26
    dd 0xbf880f9f    ; 0ca94: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x00090001, 0x00006401    ; 0ca98: global_load_b32 v1, v1, s[4:5] offset:100 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 0caa4: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0caa8: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 0caac: s_wait_loadcnt 0x0
    dd 0xd7600003, 0x02010101    ; 0cab0: v_readlane_b32 s3, v1, 0
    dd 0xd7600007, 0x02010301    ; 0cab8: v_readlane_b32 s7, v1, 1
    dd 0xd7600008, 0x02010501    ; 0cac0: v_readlane_b32 s8, v1, 2
    dd 0xd7600009, 0x02010701    ; 0cac8: v_readlane_b32 s9, v1, 3
    dd 0xd760000a, 0x02010901    ; 0cad0: v_readlane_b32 s10, v1, 4
    dd 0xa0038003    ; 0cad8: s_add_f32 s3, s3, 0
    dd 0xd760000b, 0x02010b01    ; 0cadc: v_readlane_b32 s11, v1, 5
    dd 0xd760000c, 0x02010d01    ; 0cae4: v_readlane_b32 s12, v1, 6
    dd 0xd760000d, 0x02010f01    ; 0caec: v_readlane_b32 s13, v1, 7
    dd 0xa0030703    ; 0caf4: s_add_f32 s3, s3, s7
    dd 0xd7600007, 0x02011101    ; 0caf8: v_readlane_b32 s7, v1, 8
    dd 0xd760000e, 0x02011301    ; 0cb00: v_readlane_b32 s14, v1, 9
    dd 0xbf870599    ; 0cb08: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030803    ; 0cb0c: s_add_f32 s3, s3, s8
    dd 0xa0030903    ; 0cb10: s_add_f32 s3, s3, s9
    dd 0xbf87059b    ; 0cb14: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030a03    ; 0cb18: s_add_f32 s3, s3, s10
    dd 0xa0030b03    ; 0cb1c: s_add_f32 s3, s3, s11
    dd 0xbf87059b    ; 0cb20: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030c03    ; 0cb24: s_add_f32 s3, s3, s12
    dd 0xa0030d03    ; 0cb28: s_add_f32 s3, s3, s13
    dd 0xbf87059b    ; 0cb2c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030703    ; 0cb30: s_add_f32 s3, s3, s7
    dd 0xa0030e03    ; 0cb34: s_add_f32 s3, s3, s14
    dd 0xbe872202    ; 0cb38: s_or_saveexec_b32 s7, s2
    dd 0xca100080, 0x0b0a0080    ; 0cb3c: v_dual_mov_b32 v11, 0 :: v_dual_mov_b32 v10, 0
    dd 0xca100080, 0x0c0c0080    ; 0cb44: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0f100080    ; 0cb4c: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v16, 0
    dd 0xbf88ff83    ; 0cb54: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020203    ; 0cb58: v_mov_b32_e32 v1, s3
    dd 0x8d7e077e    ; 0cb5c: s_xor_b32 exec_lo, exec_lo, s7
    dd 0xbfa5007e    ; 0cb60: s_cbranch_execz 126
    dd 0xd701030a, 0x0201211a    ; 0cb64: v_sub_co_u32 v10, s3, v26, 16
    dd 0x4a163488    ; 0cb6c: v_add_nc_u32_e32 v11, 8, v26
    dd 0xd44c0002, 0x02023498    ; 0cb70: v_cmp_gt_u32_e64 s2, 24, v26
    dd 0x7c98349a    ; 0cb78: v_cmp_gt_u32_e32 vcc_lo, 26, v26
    dd 0xca100080, 0x01100080    ; 0cb7c: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v16, 0
    dd 0xca100080, 0x11120080    ; 0cb84: v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v18, 0
    dd 0xca100080, 0x13140080    ; 0cb8c: v_dual_mov_b32 v19, 0 :: v_dual_mov_b32 v20, 0
    dd 0xca100080, 0x15160080    ; 0cb94: v_dual_mov_b32 v21, 0 :: v_dual_mov_b32 v22, 0
    dd 0xcf208080, 0x00000080, 0x0d000017    ; 0cb9c: v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v13, 0
    dd 0xcf209080, 0x0000011a, 0x0a020a18    ; 0cba8: v_dual_mov_b32 v24, 0 :: v_dual_cndmask_b32 v10, v26, v10, s2
    dd 0xbf870001    ; 0cbb4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd501000a, 0x000e170a    ; 0cbb8: v_cndmask_b32_e64 v10, v10, v11, s3
    dd 0xbe83206a    ; 0cbc0: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbfa50024    ; 0cbc4: s_cbranch_execz 36
    dd 0x7e160280    ; 0cbc8: v_mov_b32_e32 v11, 0
    dd 0xbf870001    ; 0cbcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652001c, 0x0011050a    ; 0cbd0: v_lshl_add_u64 v[28:29], v[10:11], 2, s[4:5]
    dd 0xbf880f9f    ; 0cbd8: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 0cbdc: s_clause 0x9
    dd 0xee05007c, 0x00080001, 0x0000001c    ; 0cbe0: global_load_b32 v1, v[28:29], off scope:SCOPE_DEV
    dd 0xee05007c, 0x00080010, 0x0000681c    ; 0cbec: global_load_b32 v16, v[28:29], off offset:104 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080011, 0x0000d01c    ; 0cbf8: global_load_b32 v17, v[28:29], off offset:208 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080012, 0x0001381c    ; 0cc04: global_load_b32 v18, v[28:29], off offset:312 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080013, 0x0001a01c    ; 0cc10: global_load_b32 v19, v[28:29], off offset:416 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080014, 0x0002081c    ; 0cc1c: global_load_b32 v20, v[28:29], off offset:520 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080015, 0x0002701c    ; 0cc28: global_load_b32 v21, v[28:29], off offset:624 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080016, 0x0002d81c    ; 0cc34: global_load_b32 v22, v[28:29], off offset:728 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080017, 0x0003401c    ; 0cc40: global_load_b32 v23, v[28:29], off offset:832 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080018, 0x0003a81c    ; 0cc4c: global_load_b32 v24, v[28:29], off offset:936 scope:SCOPE_DEV
    dd 0xbfc50000    ; 0cc58: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0cc5c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe832002    ; 0cc60: s_and_saveexec_b32 s3, s2
    dd 0xbfa5000b    ; 0cc64: s_cbranch_execz 11
    dd 0xf4102100, 0xf8000068    ; 0cc68: s_load_b64 s[4:5], s[0:1], 0x68 nv
    dd 0x7e160280    ; 0cc70: v_mov_b32_e32 v11, 0
    dd 0xbfc70000    ; 0cc74: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 0cc78: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0011050a    ; 0cc7c: v_lshl_add_u64 v[10:11], v[10:11], 2, s[4:5]
    dd 0xbf880f9f    ; 0cc84: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000000d, 0x0000000a    ; 0cc88: global_load_b32 v13, v[10:11], off
    dd 0xbfc50000    ; 0cc94: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0cc98: s_or_b32 exec_lo, exec_lo, s3
    dd 0xf4102080, 0xf8000070    ; 0cc9c: s_load_b64 s[2:3], s[0:1], 0x70 nv
    dd 0x7e1e0280    ; 0cca4: v_mov_b32_e32 v15, 0
    dd 0xbfc70000    ; 0cca8: s_wait_kmcnt 0x0
    dd 0xbf880f83    ; 0ccac: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee058002, 0x0000000a, 0x0000000f    ; 0ccb0: global_load_b96 v[10:12], v15, s[2:3]
    dd 0xbfc50000    ; 0ccbc: s_wait_xcnt 0x0
    dd 0xbe82206a    ; 0ccc0: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5001a    ; 0ccc4: s_cbranch_execz 26
    dd 0xbfc0000a    ; 0ccc8: s_wait_loadcnt 0xa
    dd 0x06020280    ; 0cccc: v_add_f32_e32 v1, 0, v1
    dd 0xbfc00009    ; 0ccd0: s_wait_loadcnt 0x9
    dd 0xbf8700a1    ; 0ccd4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020310    ; 0ccd8: v_add_f32_e32 v1, v16, v1
    dd 0xbfc00008    ; 0ccdc: s_wait_loadcnt 0x8
    dd 0x06020311    ; 0cce0: v_add_f32_e32 v1, v17, v1
    dd 0xbfc00007    ; 0cce4: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 0cce8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020312    ; 0ccec: v_add_f32_e32 v1, v18, v1
    dd 0xbfc00006    ; 0ccf0: s_wait_loadcnt 0x6
    dd 0x06020313    ; 0ccf4: v_add_f32_e32 v1, v19, v1
    dd 0xbfc00005    ; 0ccf8: s_wait_loadcnt 0x5
    dd 0xbf8700a1    ; 0ccfc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020314    ; 0cd00: v_add_f32_e32 v1, v20, v1
    dd 0xbfc00004    ; 0cd04: s_wait_loadcnt 0x4
    dd 0x06020315    ; 0cd08: v_add_f32_e32 v1, v21, v1
    dd 0xbfc00003    ; 0cd0c: s_wait_loadcnt 0x3
    dd 0xbf8700a1    ; 0cd10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020316    ; 0cd14: v_add_f32_e32 v1, v22, v1
    dd 0xbfc00002    ; 0cd18: s_wait_loadcnt 0x2
    dd 0x06020317    ; 0cd1c: v_add_f32_e32 v1, v23, v1
    dd 0xbfc00001    ; 0cd20: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 0cd24: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 0cd28: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061e0318    ; 0cd2c: v_add_f32_e32 v15, v24, v1
    dd 0x8c7e027e    ; 0cd30: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870541    ; 0cd34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_2)
    dd 0xd7600002, 0x0201310f    ; 0cd38: v_readlane_b32 s2, v15, 24
    dd 0xd7600003, 0x0201330f    ; 0cd40: v_readlane_b32 s3, v15, 25
    dd 0xa202ff02, 0x384ccccd    ; 0cd48: s_mul_f32 s2, s2, 0x384ccccd
    dd 0xbfc00009    ; 0cd50: s_wait_loadcnt 0x9
    dd 0xca100003, 0x01100002    ; 0cd54: v_dual_mov_b32 v1, s3 :: v_dual_mov_b32 v16, s2
    dd 0x8c7e077e    ; 0cd5c: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbe8c0010    ; 0cd60: s_mov_b32 s12, s16
    dd 0x8c7e067e    ; 0cd64: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf068080    ; 0cd68: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 0cd6c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 0cd70: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 0cd74: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 0cd78: s_barrier_signal -3
    dd 0xf4102100, 0xf8000078    ; 0cd7c: s_load_b64 s[4:5], s[0:1], 0x78 nv
    dd 0x7e040500    ; 0cd84: v_readfirstlane_b32 s2, v0
    dd 0x85038602    ; 0cd88: s_lshr_b32 s3, s2, 6
    dd 0xbf870499    ; 0cd8c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81062103    ; 0cd90: s_add_co_i32 s6, s3, s33
    dd 0x7c821c06    ; 0cd94: v_cmp_lt_i32_e32 vcc_lo, s6, v14
    dd 0xbfc70000    ; 0cd98: s_wait_kmcnt 0x0
    dd 0xbf118004    ; 0cd9c: s_cmp_lg_u64 s[4:5], 0
    dd 0x980380c1    ; 0cda0: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 0cda4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b036a03    ; 0cda8: s_and_b32 s3, s3, vcc_lo
    dd 0xbe852003    ; 0cdac: s_and_saveexec_b32 s5, s3
    dd 0xbfa50170    ; 0cdb0: s_cbranch_execz 368
    dd 0xbe8e000c    ; 0cdb4: s_mov_b32 s14, s12
    dd 0xbe8300ff, 0x394ccccd    ; 0cdb8: s_mov_b32 s3, 0x394ccccd
    dd 0xbfc00006    ; 0cdc0: s_wait_loadcnt 0x6
    dd 0xcf0d1003, 0x00010090, 0x13000701    ; 0cdc4: v_dual_mul_f32 v1, s3, v1 :: v_dual_lshlrev_b32 v19, 16, v7
    dd 0xbfc00004    ; 0cdd0: s_wait_loadcnt 0x4
    dd 0xcf451090, 0x00060090, 0x15000312    ; 0cdd4: v_dual_lshlrev_b32 v18, 16, v6 :: v_dual_lshlrev_b32 v21, 16, v3
    dd 0xbe8300ff, 0xffff0000    ; 0cde0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 0cde8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x07400714    ; 0cdec: v_dual_lshlrev_b32 v20, 16, v2 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0x360c0cff, 0xffff0000    ; 0cdf8: v_and_b32_e32 v6, 0xffff0000, v6
    dd 0x360606ff, 0xffff0000    ; 0ce00: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xbe8300ff, 0xffff0000    ; 0ce08: s_mov_b32 s3, 0xffff0000
    dd 0xbfc00002    ; 0ce10: s_wait_loadcnt 0x2
    dd 0xcf452090, 0x00090003, 0x02400217    ; 0ce14: v_dual_lshlrev_b32 v23, 16, v9 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf451090, 0x00080090, 0x19000516    ; 0ce20: v_dual_lshlrev_b32 v22, 16, v8 :: v_dual_lshlrev_b32 v25, 16, v5
    dd 0xbe8300ff, 0xffff0000    ; 0ce2c: s_mov_b32 s3, 0xffff0000
    dd 0xbfc00001    ; 0ce34: s_wait_loadcnt 0x1
    dd 0xcf452090, 0x00040003, 0x09400918    ; 0ce38: v_dual_lshlrev_b32 v24, 16, v4 :: v_dual_bitop2_b32 v9, s3, v9 bitop3:0x40
    dd 0x361010ff, 0xffff0000    ; 0ce44: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x360a0aff, 0xffff0000    ; 0ce4c: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 0ce54: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbf850001    ; 0ce5c: s_clause 0x1
    dd 0xf4102280, 0xf80000a8    ; 0ce60: s_load_b64 s[10:11], s[0:1], 0xa8 nv
    dd 0xf41000c0, 0xf80000c0    ; 0ce68: s_load_b32 s3, s[0:1], 0xc0 nv
    dd 0x84028302    ; 0ce70: s_lshl_b32 s2, s2, 3
    dd 0xbe870080    ; 0ce74: s_mov_b32 s7, 0
    dd 0x8b02ff02, 0x00000100    ; 0ce78: s_and_b32 s2, s2, 0x100
    dd 0xbf8700c9    ; 0ce80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c084402    ; 0ce84: s_or_b32 s8, s2, s68
    dd 0xbfc70000    ; 0ce88: s_wait_kmcnt 0x0
    dd 0xbf11800a    ; 0ce8c: s_cmp_lg_u64 s[10:11], 0
    dd 0x06020203    ; 0ce90: v_add_f32_e32 v1, s3, v1
    dd 0x7c2802ff, 0x0f800000    ; 0ce94: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v1
    dd 0x102202ff, 0x4f800000    ; 0ce9c: v_mul_f32_e32 v17, 0x4f800000, v1
    dd 0xbf870091    ; 0cea4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02022301    ; 0cea8: v_cndmask_b32_e32 v1, v1, v17, vcc_lo
    dd 0x7e226701    ; 0ceac: v_sqrt_f32_e32 v17, v1
    dd 0xd47e0002, 0x0201ff01, 0x00000260    ; 0ceb0: v_cmp_class_f32_e64 s2, v1, 0x260
    dd 0xbf870095    ; 0cebc: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00110081, 0x1c00111b    ; 0cec0: v_dual_add_nc_u32 v27, -1, v17 :: v_dual_add_nc_u32 v28, 1, v17
    dd 0xcf4d311b, 0x0111131c, 0x1e01111d    ; 0cecc: v_dual_fma_f32 v29, -v27, v17, v1 :: v_dual_fma_f32 v30, -v28, v17, v1
    dd 0xbf870111    ; 0ced8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160003, 0x02023a80    ; 0cedc: v_cmp_ge_f32_e64 s3, 0, v29
    dd 0xd4110004, 0x02023c80    ; 0cee4: v_cmp_lt_f32_e64 s4, 0, v30
    dd 0xbf870092    ; 0ceec: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x000e3711    ; 0cef0: v_cndmask_b32_e64 v17, v17, v27, s3
    dd 0xd5010011, 0x00123911    ; 0cef8: v_cndmask_b32_e64 v17, v17, v28, s4
    dd 0xbf870091    ; 0cf00: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x103622ff, 0x37800000    ; 0cf04: v_mul_f32_e32 v27, 0x37800000, v17
    dd 0x02223711    ; 0cf0c: v_cndmask_b32_e32 v17, v17, v27, vcc_lo
    dd 0xbf870091    ; 0cf10: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0311    ; 0cf14: v_cndmask_b32_e64 v1, v17, v1, s2
    dd 0xd6fc7c11, 0x03ca0301    ; 0cf1c: v_div_scale_f32 v17, null, v1, v1, 1.0
    dd 0xd6fc6a1b, 0x03ca02f2    ; 0cf24: v_div_scale_f32 v27, vcc_lo, 1.0, v1, 1.0
    dd 0xbf8702a2    ; 0cf2c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e385511    ; 0cf30: v_rcp_f32_e32 v28, v17
    dd 0x7e000000    ; 0cf34: v_nop
    dd 0xd613001d, 0x23ca3911    ; 0cf38: v_fma_f32 v29, -v17, v28, 1.0
    dd 0xbf870091    ; 0cf40: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5638391d    ; 0cf44: v_fmac_f32_e32 v28, v29, v28
    dd 0x103a391b    ; 0cf48: v_mul_f32_e32 v29, v27, v28
    dd 0xbf870091    ; 0cf4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001e, 0x246e3b11    ; 0cf50: v_fma_f32 v30, -v17, v29, v27
    dd 0x563a391e    ; 0cf58: v_fmac_f32_e32 v29, v30, v28
    dd 0xbf870091    ; 0cf5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x246e3b11    ; 0cf60: v_fma_f32 v17, -v17, v29, v27
    dd 0xd6370011, 0x04763911    ; 0cf68: v_div_fmas_f32 v17, v17, v28, v29
    dd 0xbf870091    ; 0cf70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd627001c, 0x03ca0311    ; 0cf74: v_div_fixup_f32 v28, v17, v1, 1.0
    dd 0xcc284012, 0x1202251c    ; 0cf7c: v_pk_mul_f32 v[18:19], v[28:29], v[18:19] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d1c    ; 0cf84: v_pk_mul_f32 v[6:7], v[28:29], v[6:7] op_sel_hi:[0,1]
    dd 0xcc284016, 0x12022d1c    ; 0cf8c: v_pk_mul_f32 v[22:23], v[28:29], v[22:23] op_sel_hi:[0,1]
    dd 0xcc284008, 0x1202111c    ; 0cf94: v_pk_mul_f32 v[8:9], v[28:29], v[8:9] op_sel_hi:[0,1]
    dd 0xbf870214    ; 0cf9c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a022912    ; 0cfa0: v_pk_mul_f32 v[18:19], v[18:19], v[20:21]
    dd 0xcc284002, 0x1a020506    ; 0cfa8: v_pk_mul_f32 v[2:3], v[6:7], v[2:3]
    dd 0xbf870214    ; 0cfb0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284014, 0x1a023116    ; 0cfb4: v_pk_mul_f32 v[20:21], v[22:23], v[24:25]
    dd 0xcc284004, 0x1a020908    ; 0cfbc: v_pk_mul_f32 v[4:5], v[8:9], v[4:5]
    dd 0xbf870214    ; 0cfc4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00130090, 0x06001201    ; 0cfc8: v_dual_lshrrev_b32 v1, 16, v19 :: v_dual_lshrrev_b32 v6, 16, v18
    dd 0xcf555090, 0x00030090, 0x08000207    ; 0cfd4: v_dual_lshrrev_b32 v7, 16, v3 :: v_dual_lshrrev_b32 v8, 16, v2
    dd 0xbf870214    ; 0cfe0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00150090, 0x11001409    ; 0cfe4: v_dual_lshrrev_b32 v9, 16, v21 :: v_dual_lshrrev_b32 v17, 16, v20
    dd 0xcf555090, 0x00050090, 0x17000416    ; 0cff0: v_dual_lshrrev_b32 v22, 16, v5 :: v_dual_lshrrev_b32 v23, 16, v4
    dd 0xbf870004    ; 0cffc: s_delay_alu instid0(VALU_DEP_4)
    dd 0x36020281    ; 0d000: v_and_b32_e32 v1, 1, v1
    dd 0x360c0c81    ; 0d004: v_and_b32_e32 v6, 1, v6
    dd 0x360e0e81    ; 0d008: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 0d00c: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 0d010: v_and_b32_e32 v9, 1, v9
    dd 0x36222281    ; 0d014: v_and_b32_e32 v17, 1, v17
    dd 0x362c2c81    ; 0d018: v_and_b32_e32 v22, 1, v22
    dd 0x362e2e81    ; 0d01c: v_and_b32_e32 v23, 1, v23
    dd 0xd6550001, 0x03fe0313, 0x00007fff    ; 0d020: v_add3_u32 v1, v19, v1, 0x7fff
    dd 0xd6550006, 0x03fe0d12, 0x00007fff    ; 0d02c: v_add3_u32 v6, v18, v6, 0x7fff
    dd 0xd6550003, 0x03fe0f03, 0x00007fff    ; 0d038: v_add3_u32 v3, v3, v7, 0x7fff
    dd 0xd6550002, 0x03fe1102, 0x00007fff    ; 0d044: v_add3_u32 v2, v2, v8, 0x7fff
    dd 0xd6550007, 0x03fe1315, 0x00007fff    ; 0d050: v_add3_u32 v7, v21, v9, 0x7fff
    dd 0xd6550008, 0x03fe2314, 0x00007fff    ; 0d05c: v_add3_u32 v8, v20, v17, 0x7fff
    dd 0xd6550005, 0x03fe2d05, 0x00007fff    ; 0d068: v_add3_u32 v5, v5, v22, 0x7fff
    dd 0xd6550004, 0x03fe2f04, 0x00007fff    ; 0d074: v_add3_u32 v4, v4, v23, 0x7fff
    dd 0x360606ff, 0xffff0000    ; 0d080: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 0d088: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0xbf870214    ; 0d090: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 0d094: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 0d09c: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbfa10018    ; 0d0a4: s_cbranch_scc0 24
    dd 0xcf555090, 0x00060090, 0x11000109    ; 0d0a8: v_dual_lshrrev_b32 v9, 16, v6 :: v_dual_lshrrev_b32 v17, 16, v1
    dd 0xcf555090, 0x00080090, 0x15000714    ; 0d0b4: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_lshrrev_b32 v21, 16, v7
    dd 0xaa82ff06, 0x00002800    ; 0d0c0: s_mul_u64 s[2:3], s[6:7], 0x2800
    dd 0xbf870192    ; 0d0c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38241302    ; 0d0cc: v_or_b32_e32 v18, v2, v9
    dd 0x38262303    ; 0d0d0: v_or_b32_e32 v19, v3, v17
    dd 0x840c8108    ; 0d0d4: s_lshl_b32 s12, s8, 1
    dd 0x38282904    ; 0d0d8: v_or_b32_e32 v20, v4, v20
    dd 0xa982020a    ; 0d0dc: s_add_nc_u64 s[2:3], s[10:11], s[2:3]
    dd 0xbe890007    ; 0d0e0: s_mov_b32 s9, s7
    dd 0x382a2b05    ; 0d0e4: v_or_b32_e32 v21, v5, v21
    dd 0xbe8d0007    ; 0d0e8: s_mov_b32 s13, s7
    dd 0xbf870009    ; 0d0ec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820c02    ; 0d0f0: s_add_nc_u64 s[2:3], s[2:3], s[12:13]
    dd 0xbf880f9f    ; 0d0f4: s_wait_alu depctr_va_vdst(0)
    dd 0xee074002, 0x09000000, 0x00000044    ; 0d0f8: global_store_b128 v68, v[18:21], s[2:3]
    dd 0xbfa00001    ; 0d104: s_branch 1
    dd 0xbe890007    ; 0d108: s_mov_b32 s9, s7
    dd 0xbf88ff83    ; 0d10c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362602ff, 0xffff0000    ; 0d110: v_and_b32_e32 v19, 0xffff0000, v1
    dd 0x36240cff, 0xffff0000    ; 0d118: v_and_b32_e32 v18, 0xffff0000, v6
    dd 0x360e0eff, 0xffff0000    ; 0d120: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 0d128: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0xbe8200ff, 0xffffff81    ; 0d130: s_mov_b32 s2, 0xffffff81
    dd 0xbf870009    ; 0d138: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208002, 0x00000080, 0x11000001    ; 0d13c: v_dual_mov_b32 v1, s2 :: v_dual_mov_b32 v17, 0
    dd 0x36100083    ; 0d148: v_and_b32_e32 v8, 3, v0
    dd 0xd62a0509, 0x04090112    ; 0d14c: v_max3_num_f32 v9, |v18|, 0, |v2|
    dd 0xf4102080, 0xf8000098    ; 0d154: s_load_b64 s[2:3], s[0:1], 0x98 nv
    dd 0xbe8400ff, 0xc3e00000    ; 0d15c: s_mov_b32 s4, 0xc3e00000
    dd 0x362a22ff, 0xffff0000    ; 0d164: v_and_b32_e32 v21, 0xffff0000, v17
    dd 0xbf8700c1    ; 0d16c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e223915    ; 0d170: v_mov_b16_e32 v17.l, v21.l
    dd 0x7c941080    ; 0d174: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0xd62a0608, 0x040e2709    ; 0d178: v_max3_num_f32 v8, v9, |v19|, |v3|
    dd 0xaa8aff06, 0x00001400    ; 0d180: s_mul_u64 s[10:11], s[6:7], 0x1400
    dd 0xd62a0608, 0x04120d08    ; 0d188: v_max3_num_f32 v8, v8, |v6|, |v4|
    dd 0xbf870091    ; 0d190: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0608, 0x04160f08    ; 0d194: v_max3_num_f32 v8, v8, |v7|, |v5|
    dd 0x7e2802fa, 0xff00ff08    ; 0d19c: v_mov_b32_dpp v20, v8 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff000008    ; 0d1a4: v_mov_b32_dpp v9, v8 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff005508    ; 0d1ac: v_mov_b32_dpp v22, v8 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff00aa08    ; 0d1b4: v_mov_b32_dpp v23, v8 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0xbfc70000    ; 0d1bc: s_wait_kmcnt 0x0
    dd 0xa9820a02    ; 0d1c0: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0xbf8700c9    ; 0d1c4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xa9820802    ; 0d1c8: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x2c2c2d09    ; 0d1cc: v_max_num_f32_e32 v22, v9, v22
    dd 0x50108402    ; 0d1d0: v_add_nc_u64_e32 v[8:9], s[2:3], v[66:67]
    dd 0x2c282917    ; 0d1d4: v_max_num_f32_e32 v20, v23, v20
    dd 0xd62a0014, 0x03fe2916, 0x38d1b717    ; 0d1d8: v_max3_num_f32 v20, v22, v20, 0x38d1b717
    dd 0xbf870001    ; 0d1e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x102828ff, 0x3b124925    ; 0d1e8: v_mul_f32_e32 v20, 0x3b124925, v20
    dd 0xbe8200ff, 0x007fffff    ; 0d1f0: s_mov_b32 s2, 0x7fffff
    dd 0xbf870481    ; 0d1f8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x00140002, 0x14401416    ; 0d1fc: v_dual_lshrrev_b32 v22, 23, v20 :: v_dual_bitop2_b32 v20, s2, v20 bitop3:0x40
    dd 0xbf870091    ; 0d208: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0002, 0x02022880    ; 0d20c: v_cmp_eq_u32_e64 s2, 0, v20
    dd 0xd5010001, 0x000a02ff, 0xffffff82    ; 0d214: v_cndmask_b32_e64 v1, 0xffffff82, v1, s2
    dd 0xbf870091    ; 0d220: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a022d01    ; 0d224: v_add_nc_u32_e32 v1, v1, v22
    dd 0x30280297    ; 0d228: v_lshlrev_b32_e32 v20, 23, v1
    dd 0xbf870091    ; 0d22c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2828f2    ; 0d230: v_sub_nc_u32_e32 v20, 1.0, v20
    dd 0xcc284012, 0x12022514    ; 0d234: v_pk_mul_f32 v[18:19], v[20:21], v[18:19] op_sel_hi:[0,1]
    dd 0xcc284002, 0x12020514    ; 0d23c: v_pk_mul_f32 v[2:3], v[20:21], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d14    ; 0d244: v_pk_mul_f32 v[6:7], v[20:21], v[6:7] op_sel_hi:[0,1]
    dd 0xcc284004, 0x12020914    ; 0d24c: v_pk_mul_f32 v[4:5], v[20:21], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 0d254: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6310013, 0x03fc0913, 0x43e00000    ; 0d258: v_med3_num_f32 v19, v19, s4, 0x43e00000
    dd 0xd6310012, 0x03fc0912, 0x43e00000    ; 0d264: v_med3_num_f32 v18, v18, s4, 0x43e00000
    dd 0xd6310003, 0x03fc0903, 0x43e00000    ; 0d270: v_med3_num_f32 v3, v3, s4, 0x43e00000
    dd 0xd6310002, 0x03fc0902, 0x43e00000    ; 0d27c: v_med3_num_f32 v2, v2, s4, 0x43e00000
    dd 0xd6310007, 0x03fc0907, 0x43e00000    ; 0d288: v_med3_num_f32 v7, v7, s4, 0x43e00000
    dd 0xd6310006, 0x03fc0906, 0x43e00000    ; 0d294: v_med3_num_f32 v6, v6, s4, 0x43e00000
    dd 0xd6310005, 0x03fc0905, 0x43e00000    ; 0d2a0: v_med3_num_f32 v5, v5, s4, 0x43e00000
    dd 0xd6310004, 0x03fc0904, 0x43e00000    ; 0d2ac: v_med3_num_f32 v4, v4, s4, 0x43e00000
    dd 0xd7690011, 0x02020512    ; 0d2b8: v_cvt_pk_fp8_f32 v17.l, v18, v2
    dd 0xbf8700a1    ; 0d2c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360422ff, 0x0000ffff    ; 0d2c4: v_and_b32_e32 v2, 0xffff, v17
    dd 0x7e223915    ; 0d2cc: v_mov_b16_e32 v17.l, v21.l
    dd 0xd7690011, 0x02020713    ; 0d2d0: v_cvt_pk_fp8_f32 v17.l, v19, v3
    dd 0xbf870131    ; 0d2d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04092111    ; 0d2dc: v_lshl_or_b32 v2, v17, 16, v2
    dd 0x7e223915    ; 0d2e4: v_mov_b16_e32 v17.l, v21.l
    dd 0xd7690015, 0x02020b07    ; 0d2e8: v_cvt_pk_fp8_f32 v21.l, v7, v5
    dd 0xd7690011, 0x02020906    ; 0d2f0: v_cvt_pk_fp8_f32 v17.l, v6, v4
    dd 0xbf870091    ; 0d2f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360622ff, 0x0000ffff    ; 0d2fc: v_and_b32_e32 v3, 0xffff, v17
    dd 0xd6560003, 0x040d2115    ; 0d304: v_lshl_or_b32 v3, v21, 16, v3
    dd 0xbf880f9f    ; 0d30c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x00000008    ; 0d310: global_store_b64 v[8:9], v[2:3], off
    dd 0x8b026a7e    ; 0d31c: s_and_b32 s2, exec_lo, vcc_lo
    dd 0xbe8c000e    ; 0d320: s_mov_b32 s12, s14
    dd 0xbfc50000    ; 0d324: s_wait_xcnt 0x0
    dd 0xbefe0002    ; 0d328: s_mov_b32 exec_lo, s2
    dd 0xbfa50011    ; 0d32c: s_cbranch_execz 17
    dd 0xf4102080, 0xf80000a0    ; 0d330: s_load_b64 s[2:3], s[0:1], 0xa0 nv
    dd 0xbf88ff83    ; 0d338: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38048408    ; 0d33c: v_or_b32_e32 v2, s8, v66
    dd 0xd7030001, 0x0201ff01, 0x0000007f    ; 0d340: v_add_nc_u16 v1.l, v1.l, 0x7f
    dd 0xaa86ff06, 0x000000a0    ; 0d34c: s_mul_u64 s[6:7], s[6:7], 0xa0
    dd 0xbf870002    ; 0d354: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 0d358: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xbfc70000    ; 0d35c: s_wait_kmcnt 0x0
    dd 0xa9820602    ; 0d360: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf880f9f    ; 0d364: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x00800000, 0x00000002    ; 0d368: global_store_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 0d374: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 0d378: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf94fffd    ; 0d37c: s_barrier_wait 0xfffd
    dd 0x7c9800ff, 0x00000068    ; 0d380: v_cmp_gt_u32_e32 vcc_lo, 0x68, v0
    dd 0xbf88ff83    ; 0d388: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 0d38c: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf870091    ; 0d398: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7390001, 0x0202028b    ; 0d39c: v_lshrrev_b16 v1.l, 11, v1.l
    dd 0x7e04d701    ; 0d3a4: v_cvt_u32_u16_e32 v2, v1.l
    dd 0xbf870091    ; 0d3a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040421    ; 0d3ac: v_add_nc_u32_e32 v2, s33, v2
    dd 0xd4410002, 0x02021d02    ; 0d3b0: v_cmp_lt_i32_e64 s2, v2, v14
    dd 0x8b03026a    ; 0d3b8: s_and_b32 s3, vcc_lo, s2
    dd 0xbf870009    ; 0d3bc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 0d3c0: s_and_saveexec_b32 s2, s3
    dd 0xbfa5001e    ; 0d3c4: s_cbranch_execz 30
    dd 0xf4102100, 0xf8000088    ; 0d3c8: s_load_b64 s[4:5], s[0:1], 0x88 nv
    dd 0xd7050001, 0x02013501    ; 0d3d0: v_mul_lo_u16 v1.l, v1.l, 26
    dd 0xca100080, 0x030800c1    ; 0d3d8: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v8, -1
    dd 0xbe8d0080    ; 0d3e0: s_mov_b32 s13, 0
    dd 0xbf870199    ; 0d3e4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fa0004, 0x00311502    ; 0d3e8: v_mad_nc_u64_u32 v[4:5], v2, 10, s[12:13]
    dd 0xd7040001, 0x02020300    ; 0d3f0: v_sub_nc_u16 v1.l, v0.l, v1.l
    dd 0xbf870091    ; 0d3f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360202ff, 0x000000ff    ; 0d3fc: v_and_b32_e32 v1, 0xff, v1
    dd 0x30040282    ; 0d404: v_lshlrev_b32_e32 v2, 2, v1
    dd 0xbfc70000    ; 0d408: s_wait_kmcnt 0x0
    dd 0xbf870094    ; 0d40c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0006, 0x0011ff04, 0x00000068    ; 0d410: v_mad_nc_u64_u32 v[6:7], v4, 0x68, s[4:5]
    dd 0xd60b0007, 0x041dff05, 0x00000068    ; 0d41c: v_mad_u32_u24 v7, v5, 0x68, v7
    dd 0xbf870001    ; 0d428: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040506    ; 0d42c: v_add_nc_u64_e32 v[2:3], v[6:7], v[2:3]
    dd 0xbf880f9f    ; 0d430: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000002    ; 0d434: global_store_b32 v[2:3], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 0d440: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0d444: s_or_b32 exec_lo, exec_lo, s2
    dd 0xf4102080, 0xf8000060    ; 0d448: s_load_b64 s[2:3], s[0:1], 0x60 nv
    dd 0xbe850080    ; 0d450: s_mov_b32 s5, 0
    dd 0x7e080500    ; 0d454: v_readfirstlane_b32 s4, v0
    dd 0x85068604    ; 0d458: s_lshr_b32 s6, s4, 6
    dd 0xbfc70000    ; 0d45c: s_wait_kmcnt 0x0
    dd 0xbf118002    ; 0d460: s_cmp_lg_u64 s[2:3], 0
    dd 0x980280c1    ; 0d464: s_cselect_b32 s2, -1, 0
    dd 0xbf06890c    ; 0d468: s_cmp_eq_u32 s12, 9
    dd 0x980380c1    ; 0d46c: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8504    ; 0d470: s_bitcmp0_b32 s4, 5
    dd 0x980480c1    ; 0d474: s_cselect_b32 s4, -1, 0
    dd 0x81062106    ; 0d478: s_add_co_i32 s6, s6, s33
    dd 0x8b030403    ; 0d47c: s_and_b32 s3, s3, s4
    dd 0x7c821c06    ; 0d480: v_cmp_lt_i32_e32 vcc_lo, s6, v14
    dd 0x8b020203    ; 0d484: s_and_b32 s2, s3, s2
    dd 0xbf870499    ; 0d488: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b026a02    ; 0d48c: s_and_b32 s2, s2, vcc_lo
    dd 0xbe832002    ; 0d490: s_and_saveexec_b32 s3, s2
    dd 0xbfa50144    ; 0d494: s_cbranch_execz 324
    dd 0xf4102180, 0xf80000c0    ; 0d498: s_load_b64 s[6:7], s[0:1], 0xc0 nv
    dd 0x7e040500    ; 0d4a0: v_readfirstlane_b32 s2, v0
    dd 0x36000098    ; 0d4a4: v_and_b32_e32 v0, 24, v0
    dd 0xf4102200, 0xf8000058    ; 0d4a8: s_load_b64 s[8:9], s[0:1], 0x58 nv
    dd 0x85038602    ; 0d4b0: s_lshr_b32 s3, s2, 6
    dd 0xbf8704a1    ; 0d4b4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0002, 0x02020090    ; 0d4b8: v_cmp_eq_u32_e64 s2, 16, v0
    dd 0x81042103    ; 0d4c0: s_add_co_i32 s4, s3, s33
    dd 0xaa84ff04, 0x00000060    ; 0d4c4: s_mul_u64 s[4:5], s[4:5], 0x60
    dd 0xbfc70000    ; 0d4cc: s_wait_kmcnt 0x0
    dd 0x06002006    ; 0d4d0: v_add_f32_e32 v0, s6, v16
    dd 0xa9880408    ; 0d4d4: s_add_nc_u64 s[8:9], s[8:9], s[4:5]
    dd 0xbf8700a1    ; 0d4d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2800ff, 0x0f800000    ; 0d4dc: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x100200ff, 0x4f800000    ; 0d4e4: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x02000300    ; 0d4ec: v_cndmask_b32_e32 v0, v0, v1, vcc_lo
    dd 0xbf8702b1    ; 0d4f0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x7e026700    ; 0d4f4: v_sqrt_f32_e32 v1, v0
    dd 0xd47e0003, 0x0201ff00, 0x00000260    ; 0d4f8: v_cmp_class_f32_e64 s3, v0, 0x260
    dd 0xbf88ff83    ; 0d504: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf4100c1, 0x00010081, 0x03000102    ; 0d508: v_dual_add_nc_u32 v2, -1, v1 :: v_dual_add_nc_u32 v3, 1, v1
    dd 0xbf870091    ; 0d514: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3102, 0x00011303, 0x05000104    ; 0d518: v_dual_fma_f32 v4, -v2, v1, v0 :: v_dual_fma_f32 v5, -v3, v1, v0
    dd 0xd4160004, 0x02020880    ; 0d524: v_cmp_ge_f32_e64 s4, 0, v4
    dd 0xbf870112    ; 0d52c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110005, 0x02020a80    ; 0d530: v_cmp_lt_f32_e64 s5, 0, v5
    dd 0xd5010001, 0x00120501    ; 0d538: v_cndmask_b32_e64 v1, v1, v2, s4
    dd 0xbf870091    ; 0d540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x00160701    ; 0d544: v_cndmask_b32_e64 v1, v1, v3, s5
    dd 0x100402ff, 0x37800000    ; 0d54c: v_mul_f32_e32 v2, 0x37800000, v1
    dd 0xbf870091    ; 0d554: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02020501    ; 0d558: v_cndmask_b32_e32 v1, v1, v2, vcc_lo
    dd 0xd5010000, 0x000e0101    ; 0d55c: v_cndmask_b32_e64 v0, v1, v0, s3
    dd 0xbf870121    ; 0d564: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c01, 0x03ca0100    ; 0d568: v_div_scale_f32 v1, null, v0, v0, 1.0
    dd 0xd6fc6a02, 0x03ca00f2    ; 0d570: v_div_scale_f32 v2, vcc_lo, 1.0, v0, 1.0
    dd 0x7e065501    ; 0d578: v_rcp_f32_e32 v3, v1
    dd 0x7e000000    ; 0d57c: v_nop
    dd 0xbf870095    ; 0d580: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0701    ; 0d584: v_fma_f32 v4, -v1, v3, 1.0
    dd 0x56060704    ; 0d58c: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 0d590: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080702    ; 0d594: v_mul_f32_e32 v4, v2, v3
    dd 0xd6130005, 0x240a0901    ; 0d598: v_fma_f32 v5, -v1, v4, v2
    dd 0xbf870091    ; 0d5a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080705    ; 0d5a4: v_fmac_f32_e32 v4, v5, v3
    dd 0xd6130001, 0x240a0901    ; 0d5a8: v_fma_f32 v1, -v1, v4, v2
    dd 0xbf870091    ; 0d5b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370001, 0x04120701    ; 0d5b4: v_div_fmas_f32 v1, v1, v3, v4
    dd 0xd6270000, 0x03ca0101    ; 0d5bc: v_div_fixup_f32 v0, v1, v0, 1.0
    dd 0xbf870001    ; 0d5c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1000010f    ; 0d5c8: v_mul_f32_e32 v0, v15, v0
    dd 0xbe832002    ; 0d5cc: s_and_saveexec_b32 s3, s2
    dd 0xbfa50055    ; 0d5d0: s_cbranch_execz 85
    dd 0xbe82007e    ; 0d5d4: s_mov_b32 s2, exec_lo
    dd 0x7d923493    ; 0d5d8: v_cmpx_lt_u32_e32 19, v26
    dd 0x8d04027e    ; 0d5dc: s_xor_b32 s4, exec_lo, s2
    dd 0xbfa50025    ; 0d5e0: s_cbranch_execz 37
    dd 0xbfc00000    ; 0d5e4: s_wait_loadcnt 0x0
    dd 0x1002010b    ; 0d5e8: v_mul_f32_e32 v1, v11, v0
    dd 0xbf870091    ; 0d5ec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0602030d    ; 0d5f0: v_add_f32_e32 v1, v13, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 0d5f4: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 0d5fc: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0002, 0x020202ff, 0xc2b17218    ; 0d604: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v1
    dd 0xbf8700a3    ; 0d610: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 0d614: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e084702    ; 0d620: v_rndne_f32_e32 v4, v2
    dd 0xc88a0701, 0x01020902, 0xb2a5705f    ; 0d624: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v4
    dd 0x7e061104    ; 0d630: v_cvt_i32_f32_e32 v3, v4
    dd 0xbf870092    ; 0d634: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 0d638: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 0d63c: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d640: v_nop
    dd 0xbf870095    ; 0d644: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 0d648: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 0d650: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 0d654: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a02ff, 0x7f800000    ; 0d658: v_cndmask_b32_e64 v1, 0x7f800000, v1, s2
    dd 0x060202f2    ; 0d664: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 0d668: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 0d66c: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d670: v_nop
    dd 0x06020301    ; 0d674: v_add_f32_e32 v1, v1, v1
    dd 0xbe843004    ; 0d678: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50025    ; 0d67c: s_cbranch_execz 37
    dd 0xbfc00000    ; 0d680: s_wait_loadcnt 0x0
    dd 0x1002010a    ; 0d684: v_mul_f32_e32 v1, v10, v0
    dd 0xbf870091    ; 0d688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0602030d    ; 0d68c: v_add_f32_e32 v1, v13, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 0d690: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 0d698: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0002, 0x020202ff, 0xc2b17218    ; 0d6a0: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v1
    dd 0xbf8700a3    ; 0d6ac: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 0d6b0: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e084702    ; 0d6bc: v_rndne_f32_e32 v4, v2
    dd 0xc88a0701, 0x01020902, 0xb2a5705f    ; 0d6c0: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v4
    dd 0x7e061104    ; 0d6cc: v_cvt_i32_f32_e32 v3, v4
    dd 0xbf870092    ; 0d6d0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 0d6d4: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 0d6d8: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d6dc: v_nop
    dd 0xbf870095    ; 0d6e0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 0d6e4: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 0d6ec: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 0d6f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a02ff, 0x7f800000    ; 0d6f4: v_cndmask_b32_e64 v1, 0x7f800000, v1, s2
    dd 0x060202f2    ; 0d700: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 0d704: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 0d708: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d70c: v_nop
    dd 0x06020207    ; 0d710: v_add_f32_e32 v1, s7, v1
    dd 0x8c7e047e    ; 0d714: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf880f9f    ; 0d718: s_wait_alu depctr_va_vdst(0)
    dd 0xee068008, 0x00810000, 0xffffc01a    ; 0d71c: global_store_b32 v26, v1, s[8:9] offset:-64 scale_offset
    dd 0xbfc50000    ; 0d728: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 0d72c: s_or_b32 exec_lo, exec_lo, s3
    dd 0x7c983490    ; 0d730: v_cmp_gt_u32_e32 vcc_lo, 16, v26
    dd 0x8b7e6a7e    ; 0d734: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5009b    ; 0d738: s_cbranch_execz 155
    dd 0xbfc00000    ; 0d73c: s_wait_loadcnt 0x0
    dd 0x1000010c    ; 0d740: v_mul_f32_e32 v0, v12, v0
    dd 0xf4100040, 0xf80000c8    ; 0d744: s_load_b32 s1, s[0:1], 0xc8 nv
    dd 0xbf8700a1    ; 0d74c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0600010d    ; 0d750: v_add_f32_e32 v0, v13, v0
    dd 0xbf88ff83    ; 0d754: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202fa, 0xff000000    ; 0d758: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 0d760: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 0d768: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 0d770: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf8700b2    ; 0d778: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x040e0501    ; 0d77c: v_max3_num_f32 v1, v1, v2, v3
    dd 0xbfc70000    ; 0d784: s_wait_kmcnt 0x0
    dd 0xbf048101    ; 0d788: s_cmp_lt_i32 s1, 1
    dd 0x2c020901    ; 0d78c: v_max_num_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 0d790: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08000300    ; 0d794: v_sub_f32_e32 v0, v0, v1
    dd 0x100200ff, 0x3fb8aa3b    ; 0d798: v_mul_f32_e32 v1, 0x3fb8aa3b, v0
    dd 0x7c3600ff, 0xc2ce8ed0    ; 0d7a0: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v0
    dd 0xd41e0000, 0x020200ff, 0x42b17218    ; 0d7a8: v_cmp_nlt_f32_e64 s0, 0x42b17218, v0
    dd 0xbf8700a3    ; 0d7b4: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130002, 0x8405ff00, 0x3fb8aa3b    ; 0d7b8: v_fma_f32 v2, v0, 0x3fb8aa3b, -v1
    dd 0x7e064701    ; 0d7c4: v_rndne_f32_e32 v3, v1
    dd 0xc88a0500, 0x00000701, 0x32a5705f    ; 0d7c8: v_dual_fmamk_f32 v0, v0, 0x32a5705f, v2 :: v_dual_sub_f32 v1, v1, v3
    dd 0x7e041103    ; 0d7d4: v_cvt_i32_f32_e32 v2, v3
    dd 0xbf870092    ; 0d7d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06000101    ; 0d7dc: v_add_f32_e32 v0, v1, v0
    dd 0x7e004b00    ; 0d7e0: v_exp_f32_e32 v0, v0
    dd 0x7e000000    ; 0d7e4: v_nop
    dd 0xbf870095    ; 0d7e8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0000, 0x02020500    ; 0d7ec: v_ldexp_f32 v0, v0, v2
    dd 0x02000080    ; 0d7f4: v_cndmask_b32_e32 v0, 0, v0, vcc_lo
    dd 0xbf870091    ; 0d7f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x000200ff, 0x7f800000    ; 0d7fc: v_cndmask_b32_e64 v0, 0x7f800000, v0, s0
    dd 0x7e0202fa, 0xff000000    ; 0d808: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 0d810: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 0d818: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 0d820: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 0d828: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 0d82c: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 0d830: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 0d834: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 0d838: v_add_f32_e32 v1, v1, v4
    dd 0x7e025501    ; 0d83c: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d840: v_nop
    dd 0xbf870095    ; 0d844: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 0d848: v_mul_f32_e32 v0, v0, v1
    dd 0x06000007    ; 0d84c: v_add_f32_e32 v0, s7, v0
    dd 0xbfa20051    ; 0d850: s_cbranch_scc1 81
    dd 0xbf8701c1    ; 0d854: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xca100100, 0x01020100    ; 0d858: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0x7e060300    ; 0d860: v_mov_b32_e32 v3, v0
    dd 0xbf068101    ; 0d864: s_cmp_eq_u32 s1, 1
    dd 0x7e080300    ; 0d868: v_mov_b32_e32 v4, v0
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 0d86c: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 0d878: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 0d884: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xbf870194    ; 0d890: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 0d894: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0x06020501    ; 0d8a0: v_add_f32_e32 v1, v1, v2
    dd 0xbf870091    ; 0d8a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 0d8a8: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 0d8ac: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 0d8b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020207    ; 0d8b4: v_add_f32_e32 v1, s7, v1
    dd 0x7e025501    ; 0d8b8: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d8bc: v_nop
    dd 0xbf870005    ; 0d8c0: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10000300    ; 0d8c4: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa20033    ; 0d8c8: s_cbranch_scc1 51
    dd 0x8100c101    ; 0d8cc: s_add_co_i32 s0, s1, -1
    dd 0xbf8701d1    ; 0d8d0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e0202fa, 0xff000000    ; 0d8d4: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 0d8dc: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 0d8e4: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 0d8ec: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x8100c100    ; 0d8f4: s_add_co_i32 s0, s0, -1
    dd 0x06020501    ; 0d8f8: v_add_f32_e32 v1, v1, v2
    dd 0xbf068000    ; 0d8fc: s_cmp_eq_u32 s0, 0
    dd 0xbf870091    ; 0d900: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 0d904: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 0d908: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 0d90c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020207    ; 0d910: v_add_f32_e32 v1, s7, v1
    dd 0x7e025501    ; 0d914: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d918: v_nop
    dd 0xbf870095    ; 0d91c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 0d920: v_mul_f32_e32 v0, v0, v1
    dd 0xca100100, 0x01020100    ; 0d924: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0xca100100, 0x03040100    ; 0d92c: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v4, v0
    dd 0xbf870192    ; 0d934: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 0d938: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 0d944: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xbf870213    ; 0d950: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 0d954: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 0d960: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870093    ; 0d96c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 0d970: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 0d974: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 0d978: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 0d97c: v_add_f32_e32 v1, v1, v4
    dd 0x06020207    ; 0d980: v_add_f32_e32 v1, s7, v1
    dd 0xbf8702a1    ; 0d984: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 0d988: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 0d98c: v_nop
    dd 0x10000300    ; 0d990: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa1ffce    ; 0d994: s_cbranch_scc0 65486
    dd 0xbf880f9f    ; 0d998: s_wait_alu depctr_va_vdst(0)
    dd 0xee068008, 0x00010000, 0x0000201a    ; 0d99c: global_store_b32 v26, v0, s[8:9] offset:32 scale_offset
    dd 0xbfb60003    ; 0d9a8: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 0d9ac: s_endpgm
