; Copyright (C) 2026 Advanced Micro Devices, Inc.
; SPDX-License-Identifier: MIT
; Hyper-connection seam, four-workgroup cluster, BF16 mix weights.
; LDS 81312 B, kernarg 216 B, code 39576 B.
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
    dd 0xf4008d00, 0xf8000040    ; 00030: s_load_b512 s[52:67], s[0:1], 0x40
    dd 0xf4008900, 0xf8000080    ; 00038: s_load_b512 s[36:51], s[0:1], 0x80
    dd 0xf4004400, 0xf80000c0    ; 00040: s_load_b128 s[16:19], s[0:1], 0xc0
    dd 0xf4002700, 0xf80000d0    ; 00048: s_load_b64 s[28:29], s[0:1], 0xd0
    dd 0xbfc70000    ; 00050: s_wait_kmcnt 0x0
    dd 0xbf078432    ; 00054: s_cmp_lg_u32 s50, 4
    dd 0xbfa20011    ; 00058: s_cbranch_scc1 17
    dd 0x8b028313    ; 0005c: s_and_b32 s2, s19, 3
    dd 0xbf870009    ; 00060: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068102    ; 00064: s_cmp_eq_u32 s2, 1
    dd 0x980280c1    ; 00068: s_cselect_b32 s2, -1, 0
    dd 0xbf118036    ; 0006c: s_cmp_lg_u64 s[54:55], 0
    dd 0x980380c1    ; 00070: s_cselect_b32 s3, -1, 0
    dd 0xbf11803c    ; 00074: s_cmp_lg_u64 s[60:61], 0
    dd 0x980480c1    ; 00078: s_cselect_b32 s4, -1, 0
    dd 0xbf870499    ; 0007c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b030403    ; 00080: s_and_b32 s3, s3, s4
    dd 0x8b020203    ; 00084: s_and_b32 s2, s3, s2
    dd 0xbf118042    ; 00088: s_cmp_lg_u64 s[66:67], 0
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
    dd 0x98050575    ; 000c8: s_cselect_b32 s5, ttmp9, s5
    dd 0x9686ff05, 0xcccccccd    ; 000cc: s_mul_hi_u32 s6, s5, 0xcccccccd
    dd 0xbf870499    ; 000d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x85068306    ; 000d8: s_lshr_b32 s6, s6, 3
    dd 0x96078a06    ; 000dc: s_mul_i32 s7, s6, 10
    dd 0xbf870009    ; 000e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81d40705    ; 000e4: s_sub_co_i32 s84, s5, s7
    dd 0xbf068003    ; 000e8: s_cmp_eq_u32 s3, 0
    dd 0xbfa211a1    ; 000ec: s_cbranch_scc1 4513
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
    dd 0xbfa1264f    ; 00150: s_cbranch_scc0 9807
    dd 0x84218206    ; 00154: s_lshl_b32 s33, s6, 2
    dd 0x8108c133    ; 00158: s_add_co_i32 s8, s51, -1
    dd 0x84288954    ; 0015c: s_lshl_b32 s40, s84, 9
    dd 0xbea90080    ; 00160: s_mov_b32 s41, 0
    dd 0x84028a54    ; 00164: s_lshl_b32 s2, s84, 10
    dd 0x8c5dff45, 0xfe000000    ; 00168: s_or_b32 s93, s69, 0xfe000000
    dd 0xbede00ff, 0x00ffffff    ; 00170: s_mov_b32 s94, 0xffffff
    dd 0x8c61ff47, 0xfe000000    ; 00178: s_or_b32 s97, s71, 0xfe000000
    dd 0x8c49ff49, 0xfe000000    ; 00180: s_or_b32 s73, s73, 0xfe000000
    dd 0x8ce4fe4a, 0x00000000, 0xfe000000    ; 00188: s_or_b64 s[100:101], s[74:75], 0xfe00000000000000
    dd 0xbedc0044    ; 00194: s_mov_b32 s92, s68
    dd 0xbee00046    ; 00198: s_mov_b32 s96, s70
    dd 0xbe840048    ; 0019c: s_mov_b32 s4, s72
    dd 0xbe830029    ; 001a0: s_mov_b32 s3, s41
    dd 0xbf870009    ; 001a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa98a0242    ; 001a8: s_add_nc_u64 s[10:11], s[66:67], s[2:3]
    dd 0xbea30029    ; 001ac: s_mov_b32 s35, s41
    dd 0xbedf0029    ; 001b0: s_mov_b32 s95, s41
    dd 0xbee2005e    ; 001b4: s_mov_b32 s98, s94
    dd 0xbee30029    ; 001b8: s_mov_b32 s99, s41
    dd 0xbe850049    ; 001bc: s_mov_b32 s5, s73
    dd 0xbe86005e    ; 001c0: s_mov_b32 s6, s94
    dd 0xbe870029    ; 001c4: s_mov_b32 s7, s41
    dd 0x7e1c0500    ; 001c8: v_readfirstlane_b32 s14, v0
    dd 0xbee6005e    ; 001cc: s_mov_b32 s102, s94
    dd 0xbf88ff83    ; 001d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020083    ; 001d4: v_lshlrev_b32_e32 v1, 3, v0
    dd 0xbee70029    ; 001d8: s_mov_b32 s103, s41
    dd 0x7e720280    ; 001dc: v_mov_b32_e32 v57, 0
    dd 0x8532850e    ; 001e0: s_lshr_b32 s50, s14, 5
    dd 0x8518860e    ; 001e4: s_lshr_b32 s24, s14, 6
    dd 0x8400830e    ; 001e8: s_lshl_b32 s0, s14, 3
    dd 0x8c0c2118    ; 001ec: s_or_b32 s12, s24, s33
    dd 0x8b00ff00, 0x00000100    ; 001f0: s_and_b32 s0, s0, 0x100
    dd 0x960dff32, 0x00001200    ; 001f8: s_mul_i32 s13, s50, 0x1200
    dd 0x891e080c    ; 00200: s_min_i32 s30, s12, s8
    dd 0x84228100    ; 00204: s_lshl_b32 s34, s0, 1
    dd 0x8109ff0d, 0x00006480    ; 00208: s_add_co_i32 s9, s13, 0x6480
    dd 0x861f9f1e    ; 00210: s_ashr_i32 s31, s30, 31
    dd 0x9608301e    ; 00214: s_mul_i32 s8, s30, s48
    dd 0xa98a220a    ; 00218: s_add_nc_u64 s[10:11], s[10:11], s[34:35]
    dd 0x81082808    ; 0021c: s_add_co_i32 s8, s8, s40
    dd 0xaab0ff1e, 0x0000a000    ; 00220: s_mul_u64 s[48:49], s[30:31], 0xa000
    dd 0x367002ff, 0x000000f8    ; 00228: v_and_b32_e32 v56, 0xf8, v1
    dd 0xbf0aff0e, 0x00000080    ; 00230: s_cmp_lt_u32 s14, 0x80
    dd 0xa98e3034    ; 00238: s_add_nc_u64 s[14:15], s[52:53], s[48:49]
    dd 0xbf8704a1    ; 0023c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452081, 0x00380000, 0x0154383a    ; 00240: v_dual_lshlrev_b32 v58, 1, v56 :: v_dual_bitop2_b32 v1, s0, v56 bitop3:0x54
    dd 0xa982020e    ; 0024c: s_add_nc_u64 s[2:3], s[14:15], s[2:3]
    dd 0xa9822202    ; 00250: s_add_nc_u64 s[2:3], s[2:3], s[34:35]
    dd 0xbf870001    ; 00254: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd647003b, 0x02060208    ; 00258: v_add_lshl_u32 v59, s8, v1, 1
    dd 0xbf881f9f    ; 00260: s_wait_alu depctr_va_vdst(1)
    dd 0xbf850003    ; 00264: s_clause 0x3
    dd 0xee05c00a, 0x00000012, 0x0000003a    ; 00268: global_load_b128 v[18:21], v58, s[10:11]
    dd 0xee05c002, 0x0000000e, 0x0000003a    ; 00274: global_load_b128 v[14:17], v58, s[2:3]
    dd 0xee05c002, 0x0000001c, 0x0078003a    ; 00280: global_load_b128 v[28:31], v58, s[2:3] offset:30720
    dd 0xee05c002, 0x00000018, 0x0050003a    ; 0028c: global_load_b128 v[24:27], v58, s[2:3] offset:20480
    dd 0xbf880f9f    ; 00298: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408cb824, 0x0000003b    ; 0029c: buffer_load_b128 v[36:39], v59, s[92:95], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408cc002, 0x0000003b    ; 002a8: buffer_load_b128 v[2:5], v59, s[96:99], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408c0828, 0x0000003b    ; 002b4: buffer_load_b128 v[40:43], v59, s[4:7], null offen scope:SCOPE_SYS
    dd 0xc405c07c, 0x408cc80a, 0x0000003b    ; 002c0: buffer_load_b128 v[10:13], v59, s[100:103], null offen scope:SCOPE_SYS
    dd 0xee05c002, 0x00000020, 0x0028003a    ; 002cc: global_load_b128 v[32:35], v58, s[2:3] offset:10240
    dd 0xd761006c, 0x02010010    ; 002d8: v_writelane_b32 v108, s16, 0
    dd 0xd761006c, 0x02010211    ; 002e0: v_writelane_b32 v108, s17, 1
    dd 0xd761006c, 0x02010412    ; 002e8: v_writelane_b32 v108, s18, 2
    dd 0xd761006c, 0x02010613    ; 002f0: v_writelane_b32 v108, s19, 3
    dd 0xd761006c, 0x02010854    ; 002f8: v_writelane_b32 v108, s84, 4
    dd 0xd761006c, 0x02010a55    ; 00300: v_writelane_b32 v108, s85, 5
    dd 0xbfa10076    ; 00308: s_cbranch_scc0 118
    dd 0xbe820018    ; 0030c: s_mov_b32 s2, s24
    dd 0xbf870009    ; 00310: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd761006c, 0x02010c02    ; 00314: v_writelane_b32 v108, s2, 6
    dd 0xd761006c, 0x02010e03    ; 0031c: v_writelane_b32 v108, s3, 7
    dd 0x9601ff18, 0x00001400    ; 00324: s_mul_i32 s1, s24, 0x1400
    dd 0xbe880081    ; 0032c: s_mov_b32 s8, 1
    dd 0x8119ff0d, 0x0000f480    ; 00330: s_add_co_i32 s25, s13, 0xf480
    dd 0x9603ff32, 0x00001400    ; 00338: s_mul_i32 s3, s50, 0x1400
    dd 0xbe9600ff, 0x00010000    ; 00340: s_mov_b32 s22, 0x10000
    dd 0xbe9500ff, 0x0000a000    ; 00348: s_mov_b32 s21, 0xa000
    dd 0xbe940090    ; 00350: s_mov_b32 s20, 16
    dd 0xbe9200ff, 0x00100000    ; 00354: s_mov_b32 s18, 0x100000
    dd 0xbe9100ff, 0x00800000    ; 0035c: s_mov_b32 s17, 0x800000
    dd 0xbe9000ff, 0x07100000    ; 00364: s_mov_b32 s16, 0x7100000
    dd 0xbe840088    ; 0036c: s_mov_b32 s4, 8
    dd 0xbe8200ff, 0x00080000    ; 00370: s_mov_b32 s2, 0x80000
    dd 0x814dff0d, 0x0000f900    ; 00378: s_add_co_i32 s77, s13, 0xf900
    dd 0x81012801    ; 00380: s_add_co_i32 s1, s1, s40
    dd 0x81032803    ; 00384: s_add_co_i32 s3, s3, s40
    dd 0x8c010001    ; 00388: s_or_b32 s1, s1, s0
    dd 0x8700ff03, 0x000a0000    ; 0038c: s_lshl1_add_u32 s0, s3, 0xa0000
    dd 0x84068101    ; 00394: s_lshl_b32 s6, s1, 1
    dd 0xbe810029    ; 00398: s_mov_b32 s1, s41
    dd 0x8c0eff06, 0x00000080    ; 0039c: s_or_b32 s14, s6, 0x80
    dd 0xa9b4003c    ; 003a4: s_add_nc_u64 s[52:53], s[60:61], s[0:1]
    dd 0xbe870029    ; 003a8: s_mov_b32 s7, s41
    dd 0x8b00ff35, 0x01ffffff    ; 003ac: s_and_b32 s0, s53, 0x1ffffff
    dd 0xa98a063c    ; 003b4: s_add_nc_u64 s[10:11], s[60:61], s[6:7]
    dd 0xa9ceff34, 0x00000200    ; 003b8: s_add_nc_u64 s[78:79], s[52:53], 0x200
    dd 0x8b01ff0b, 0x01ffffff    ; 003c0: s_and_b32 s1, s11, 0x1ffffff
    dd 0x8c1bff00, 0x80000000    ; 003c8: s_or_b32 s27, s0, 0x80000000
    dd 0x8b00ff4f, 0x01ffffff    ; 003d0: s_and_b32 s0, s79, 0x1ffffff
    dd 0x8c0bff01, 0x80000000    ; 003d8: s_or_b32 s11, s1, 0x80000000
    dd 0x8c4fff00, 0x80000000    ; 003e0: s_or_b32 s79, s0, 0x80000000
    dd 0xbe970029    ; 003e8: s_mov_b32 s23, s41
    dd 0xbe8f0029    ; 003ec: s_mov_b32 s15, s41
    dd 0xbe930011    ; 003f0: s_mov_b32 s19, s17
    dd 0xbe980008    ; 003f4: s_mov_b32 s24, s8
    dd 0xd0710001, 0x7c100000, 0x7c7c1008    ; 003f8: tensor_load_to_lds s[8:11], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00404: v_nop
    dd 0xb7890900    ; 00408: s_addk_co_i32 s9, 0x900
    dd 0xa98a0e3c    ; 0040c: s_add_nc_u64 s[10:11], s[60:61], s[14:15]
    dd 0xbe800010    ; 00410: s_mov_b32 s0, s16
    dd 0x8b03ff0b, 0x01ffffff    ; 00414: s_and_b32 s3, s11, 0x1ffffff
    dd 0xbe810011    ; 0041c: s_mov_b32 s1, s17
    dd 0x8c0bff03, 0x80000000    ; 00420: s_or_b32 s11, s3, 0x80000000
    dd 0xbe830011    ; 00428: s_mov_b32 s3, s17
    dd 0xbe850015    ; 0042c: s_mov_b32 s5, s21
    dd 0xbe860016    ; 00430: s_mov_b32 s6, s22
    dd 0xbecc0008    ; 00434: s_mov_b32 s76, s8
    dd 0xbe9a0034    ; 00438: s_mov_b32 s26, s52
    dd 0xbfcb000a    ; 0043c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0018    ; 00440: tensor_load_to_lds s[24:27], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 0044c: v_nop
    dd 0xbfcb000a    ; 00450: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c004c    ; 00454: tensor_load_to_lds s[76:79], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 00460: v_nop
    dd 0xbfcb000a    ; 00464: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1008    ; 00468: tensor_load_to_lds s[8:11], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 00474: v_nop
    dd 0x8109ff0d, 0x0000fd80    ; 00478: s_add_co_i32 s9, s13, 0xfd80
    dd 0xa98aff34, 0x00000080    ; 00480: s_add_nc_u64 s[10:11], s[52:53], 0x80
    dd 0xbf870499    ; 00488: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 0048c: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 00494: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 00498: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 0049c: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 004a8: v_nop
    dd 0x8109ff0d, 0x00010200    ; 004ac: s_add_co_i32 s9, s13, 0x10200
    dd 0xa98aff34, 0x00000280    ; 004b4: s_add_nc_u64 s[10:11], s[52:53], 0x280
    dd 0xbf870499    ; 004bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 004c0: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 004c8: s_bitset1_b32 s11, 31
    dd 0xbfcb000a    ; 004cc: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 004d0: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 004dc: v_nop
    dd 0xbfa00034    ; 004e0: s_branch 52
    dd 0xbe810029    ; 004e4: s_mov_b32 s1, s41
    dd 0xbe880081    ; 004e8: s_mov_b32 s8, 1
    dd 0xbe9600ff, 0x00010000    ; 004ec: s_mov_b32 s22, 0x10000
    dd 0xbe9500ff, 0x0000a000    ; 004f4: s_mov_b32 s21, 0xa000
    dd 0xbe940090    ; 004fc: s_mov_b32 s20, 16
    dd 0xbe9200ff, 0x00100000    ; 00500: s_mov_b32 s18, 0x100000
    dd 0xbe9100ff, 0x00800000    ; 00508: s_mov_b32 s17, 0x800000
    dd 0xbe9000ff, 0x07100000    ; 00510: s_mov_b32 s16, 0x7100000
    dd 0xbe990029    ; 00518: s_mov_b32 s25, s41
    dd 0xbe970029    ; 0051c: s_mov_b32 s23, s41
    dd 0xbe820018    ; 00520: s_mov_b32 s2, s24
    dd 0xbf8704d9    ; 00524: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xd761006c, 0x02010c02    ; 00528: v_writelane_b32 v108, s2, 6
    dd 0xd761006c, 0x02010e03    ; 00530: v_writelane_b32 v108, s3, 7
    dd 0xaa82ff18, 0x00001400    ; 00538: s_mul_u64 s[2:3], s[24:25], 0x1400
    dd 0xbe930011    ; 00540: s_mov_b32 s19, s17
    dd 0xa9822802    ; 00544: s_add_nc_u64 s[2:3], s[2:3], s[40:41]
    dd 0x8c800002    ; 00548: s_or_b64 s[0:1], s[2:3], s[0:1]
    dd 0xbf870499    ; 0054c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x84808100    ; 00550: s_lshl_b64 s[0:1], s[0:1], 1
    dd 0xa9803c00    ; 00554: s_add_nc_u64 s[0:1], s[0:1], s[60:61]
    dd 0xbf8704b9    ; 00558: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b02ff01, 0x01ffffff    ; 0055c: s_and_b32 s2, s1, 0x1ffffff
    dd 0xbe8a0000    ; 00564: s_mov_b32 s10, s0
    dd 0x8c0bff02, 0x80000000    ; 00568: s_or_b32 s11, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c1008    ; 00570: tensor_load_to_lds s[8:11], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 0057c: v_nop
    dd 0xb7890900    ; 00580: s_addk_co_i32 s9, 0x900
    dd 0xa98aff00, 0x00000080    ; 00584: s_add_nc_u64 s[10:11], s[0:1], 0x80
    dd 0xbf870499    ; 0058c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b00ff0b, 0x01ffffff    ; 00590: s_and_b32 s0, s11, 0x1ffffff
    dd 0x8c0bff00, 0x80000000    ; 00598: s_or_b32 s11, s0, 0x80000000
    dd 0xbfcb000a    ; 005a0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c1008    ; 005a4: tensor_load_to_lds s[8:11], s[16:23] th:TH_LOAD_NT
    dd 0x7e000000    ; 005b0: v_nop
    dd 0xaa80ff1e, 0x00000060    ; 005b4: s_mul_u64 s[0:1], s[30:31], 0x60
    dd 0xbf04330c    ; 005bc: s_cmp_lt_i32 s12, s51
    dd 0x7e2c0280    ; 005c0: v_mov_b32_e32 v22, 0
    dd 0xa9800038    ; 005c4: s_add_nc_u64 s[0:1], s[56:57], s[0:1]
    dd 0xf4009300, 0xf8000000    ; 005c8: s_load_b512 s[76:91], s[0:1], 0x0
    dd 0xf4006500, 0xf8000040    ; 005d0: s_load_b256 s[20:27], s[0:1], 0x40
    dd 0xbfa1023b    ; 005d8: s_cbranch_scc0 571
    dd 0xbfc00004    ; 005dc: s_wait_loadcnt 0x4
    dd 0x360c48ff, 0x0000ffff    ; 005e0: v_and_b32_e32 v6, 0xffff, v36
    dd 0x7c8848ff, 0x80010000    ; 005e8: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v36
    dd 0x360e4aff, 0x0000ffff    ; 005f0: v_and_b32_e32 v7, 0xffff, v37
    dd 0xd4440000, 0x02024aff, 0x80010000    ; 005f8: v_cmp_gt_i32_e64 s0, 0x80010000, v37
    dd 0x36104cff, 0x0000ffff    ; 00604: v_and_b32_e32 v8, 0xffff, v38
    dd 0xd4440001, 0x02024cff, 0x80010000    ; 0060c: v_cmp_gt_i32_e64 s1, 0x80010000, v38
    dd 0x36124eff, 0x0000ffff    ; 00618: v_and_b32_e32 v9, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 00620: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0xbfc00003    ; 0062c: s_wait_loadcnt 0x3
    dd 0x362c04ff, 0x0000ffff    ; 00630: v_and_b32_e32 v22, 0xffff, v2
    dd 0xd4440003, 0x020204ff, 0x80010000    ; 00638: v_cmp_gt_i32_e64 s3, 0x80010000, v2
    dd 0x362e06ff, 0x0000ffff    ; 00644: v_and_b32_e32 v23, 0xffff, v3
    dd 0xd4440004, 0x020206ff, 0x80010000    ; 0064c: v_cmp_gt_i32_e64 s4, 0x80010000, v3
    dd 0x365808ff, 0x0000ffff    ; 00658: v_and_b32_e32 v44, 0xffff, v4
    dd 0xd4440005, 0x020208ff, 0x80010000    ; 00660: v_cmp_gt_i32_e64 s5, 0x80010000, v4
    dd 0x365a0aff, 0x0000ffff    ; 0066c: v_and_b32_e32 v45, 0xffff, v5
    dd 0xbede01ff, 0x00ffffff    ; 00674: s_mov_b64 s[94:95], 0xffffff
    dd 0xd4440006, 0x02020aff, 0x80010000    ; 0067c: v_cmp_gt_i32_e64 s6, 0x80010000, v5
    dd 0xbfc00002    ; 00688: s_wait_loadcnt 0x2
    dd 0x365c50ff, 0x0000ffff    ; 0068c: v_and_b32_e32 v46, 0xffff, v40
    dd 0xd4440007, 0x020250ff, 0x80010000    ; 00694: v_cmp_gt_i32_e64 s7, 0x80010000, v40
    dd 0x365e52ff, 0x0000ffff    ; 006a0: v_and_b32_e32 v47, 0xffff, v41
    dd 0xd4440008, 0x020252ff, 0x80010000    ; 006a8: v_cmp_gt_i32_e64 s8, 0x80010000, v41
    dd 0x366054ff, 0x0000ffff    ; 006b4: v_and_b32_e32 v48, 0xffff, v42
    dd 0xd4440009, 0x020254ff, 0x80010000    ; 006bc: v_cmp_gt_i32_e64 s9, 0x80010000, v42
    dd 0x366256ff, 0x0000ffff    ; 006c8: v_and_b32_e32 v49, 0xffff, v43
    dd 0xd444000a, 0x020256ff, 0x80010000    ; 006d0: v_cmp_gt_i32_e64 s10, 0x80010000, v43
    dd 0xbfc00001    ; 006dc: s_wait_loadcnt 0x1
    dd 0x366414ff, 0x0000ffff    ; 006e0: v_and_b32_e32 v50, 0xffff, v10
    dd 0xd444000b, 0x020214ff, 0x80010000    ; 006e8: v_cmp_gt_i32_e64 s11, 0x80010000, v10
    dd 0x366616ff, 0x0000ffff    ; 006f4: v_and_b32_e32 v51, 0xffff, v11
    dd 0xd444000c, 0x020216ff, 0x80010000    ; 006fc: v_cmp_gt_i32_e64 s12, 0x80010000, v11
    dd 0x366818ff, 0x0000ffff    ; 00708: v_and_b32_e32 v52, 0xffff, v12
    dd 0xd444000d, 0x020218ff, 0x80010000    ; 00710: v_cmp_gt_i32_e64 s13, 0x80010000, v12
    dd 0x366a1aff, 0x0000ffff    ; 0071c: v_and_b32_e32 v53, 0xffff, v13
    dd 0xd444000e, 0x02021aff, 0x80010000    ; 00724: v_cmp_gt_i32_e64 s14, 0x80010000, v13
    dd 0xd44a000f, 0x02020cff, 0x00008000    ; 00730: v_cmp_eq_u32_e64 s15, 0x8000, v6
    dd 0xd44a0010, 0x02020eff, 0x00008000    ; 0073c: v_cmp_eq_u32_e64 s16, 0x8000, v7
    dd 0xd44a0011, 0x020210ff, 0x00008000    ; 00748: v_cmp_eq_u32_e64 s17, 0x8000, v8
    dd 0xd44a0012, 0x020212ff, 0x00008000    ; 00754: v_cmp_eq_u32_e64 s18, 0x8000, v9
    dd 0xd44a0013, 0x02022cff, 0x00008000    ; 00760: v_cmp_eq_u32_e64 s19, 0x8000, v22
    dd 0x8c0f0f6a    ; 0076c: s_or_b32 s15, vcc_lo, s15
    dd 0x8c001000    ; 00770: s_or_b32 s0, s0, s16
    dd 0x8c011101    ; 00774: s_or_b32 s1, s1, s17
    dd 0x8c021202    ; 00778: s_or_b32 s2, s2, s18
    dd 0x8c031303    ; 0077c: s_or_b32 s3, s3, s19
    dd 0x8c00000f    ; 00780: s_or_b32 s0, s15, s0
    dd 0x7c942eff, 0x00008000    ; 00784: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v23
    dd 0x8c010001    ; 0078c: s_or_b32 s1, s1, s0
    dd 0xd44a0000, 0x020258ff, 0x00008000    ; 00790: v_cmp_eq_u32_e64 s0, 0x8000, v44
    dd 0x8c020102    ; 0079c: s_or_b32 s2, s2, s1
    dd 0xd44a0001, 0x02025aff, 0x00008000    ; 007a0: v_cmp_eq_u32_e64 s1, 0x8000, v45
    dd 0x8c046a04    ; 007ac: s_or_b32 s4, s4, vcc_lo
    dd 0x7c945cff, 0x00008000    ; 007b0: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v46
    dd 0x8c000005    ; 007b8: s_or_b32 s0, s5, s0
    dd 0x8c030403    ; 007bc: s_or_b32 s3, s3, s4
    dd 0x8c010106    ; 007c0: s_or_b32 s1, s6, s1
    dd 0x8c000300    ; 007c4: s_or_b32 s0, s0, s3
    dd 0x8c036a07    ; 007c8: s_or_b32 s3, s7, vcc_lo
    dd 0x8c000001    ; 007cc: s_or_b32 s0, s1, s0
    dd 0x7c945eff, 0x00008000    ; 007d0: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c040002    ; 007d8: s_or_b32 s4, s2, s0
    dd 0xd44a0000, 0x020260ff, 0x00008000    ; 007dc: v_cmp_eq_u32_e64 s0, 0x8000, v48
    dd 0xd44a0001, 0x020262ff, 0x00008000    ; 007e8: v_cmp_eq_u32_e64 s1, 0x8000, v49
    dd 0xd44a0002, 0x020264ff, 0x00008000    ; 007f4: v_cmp_eq_u32_e64 s2, 0x8000, v50
    dd 0x8c056a08    ; 00800: s_or_b32 s5, s8, vcc_lo
    dd 0x7c9466ff, 0x00008000    ; 00804: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c000009    ; 0080c: s_or_b32 s0, s9, s0
    dd 0x8c01010a    ; 00810: s_or_b32 s1, s10, s1
    dd 0x8c02020b    ; 00814: s_or_b32 s2, s11, s2
    dd 0x8c030503    ; 00818: s_or_b32 s3, s3, s5
    dd 0x8c056a0c    ; 0081c: s_or_b32 s5, s12, vcc_lo
    dd 0x8c000300    ; 00820: s_or_b32 s0, s0, s3
    dd 0x8c020502    ; 00824: s_or_b32 s2, s2, s5
    dd 0x8c000001    ; 00828: s_or_b32 s0, s1, s0
    dd 0x7c9468ff, 0x00008000    ; 0082c: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v52
    dd 0x8c010004    ; 00834: s_or_b32 s1, s4, s0
    dd 0xd44a0000, 0x02026aff, 0x00008000    ; 00838: v_cmp_eq_u32_e64 s0, 0x8000, v53
    dd 0xbfc70000    ; 00844: s_wait_kmcnt 0x0
    dd 0x8c036a0d    ; 00848: s_or_b32 s3, s13, vcc_lo
    dd 0x8c00000e    ; 0084c: s_or_b32 s0, s14, s0
    dd 0x8c020203    ; 00850: s_or_b32 s2, s3, s2
    dd 0xbf870499    ; 00854: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000200    ; 00858: s_or_b32 s0, s0, s2
    dd 0x8f000001    ; 0085c: s_nor_b32 s0, s1, s0
    dd 0xbf870499    ; 00860: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe812000    ; 00864: s_and_saveexec_b32 s1, s0
    dd 0x8d00017e    ; 00868: s_xor_b32 s0, exec_lo, s1
    dd 0xca100124, 0x2c2c0102    ; 0086c: v_dual_mov_b32 v44, v36 :: v_dual_mov_b32 v45, v2
    dd 0xca100128, 0x2e2e010a    ; 00874: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v47, v10
    dd 0xca100125, 0x08080103    ; 0087c: v_dual_mov_b32 v8, v37 :: v_dual_mov_b32 v9, v3
    dd 0xcf208129, 0x00000126, 0x3000000a    ; 00884: v_dual_mov_b32 v10, v41 :: v_dual_mov_b32 v48, v38
    dd 0xca100104, 0x3132012a    ; 00890: v_dual_mov_b32 v49, v4 :: v_dual_mov_b32 v50, v42
    dd 0xca10010c, 0x33040127    ; 00898: v_dual_mov_b32 v51, v12 :: v_dual_mov_b32 v4, v39
    dd 0xca10012b, 0x0606010d    ; 008a0: v_dual_mov_b32 v6, v43 :: v_dual_mov_b32 v7, v13
    dd 0xbf8701a4    ; 008a8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6c3b0a    ; 008ac: v_mov_b64_e32 v[54:55], v[10:11]
    dd 0x7e683b08    ; 008b0: v_mov_b64_e32 v[52:53], v[8:9]
    dd 0x7e103b06    ; 008b4: v_mov_b64_e32 v[8:9], v[6:7]
    dd 0x7e0c3b04    ; 008b8: v_mov_b64_e32 v[6:7], v[4:5]
    dd 0xbe903000    ; 008bc: s_and_not1_saveexec_b32 s16, s0
    dd 0xbfa501ea    ; 008c0: s_cbranch_execz 490
    dd 0xbe9200ff, 0x00100000    ; 008c4: s_mov_b32 s18, 0x100000
    dd 0xbe910080    ; 008cc: s_mov_b32 s17, 0
    dd 0xbfa00009    ; 008d0: s_branch 9
    dd 0x8c7e007e    ; 008d4: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 008d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b00357e    ; 008dc: s_and_b32 s0, exec_lo, s53
    dd 0x91017e13    ; 008e0: s_and_not1_b32 s1, s19, exec_lo
    dd 0x8b027e23    ; 008e4: s_and_b32 s2, s35, exec_lo
    dd 0x8c111100    ; 008e8: s_or_b32 s17, s0, s17
    dd 0x8c130201    ; 008ec: s_or_b32 s19, s1, s2
    dd 0x917e117e    ; 008f0: s_and_not1_b32 exec_lo, exec_lo, s17
    dd 0xbfa501a7    ; 008f4: s_cbranch_execz 423
    dd 0x360c48ff, 0x0000ffff    ; 008f8: v_and_b32_e32 v6, 0xffff, v36
    dd 0x7c8848ff, 0x80010000    ; 00900: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v36
    dd 0x360e4aff, 0x0000ffff    ; 00908: v_and_b32_e32 v7, 0xffff, v37
    dd 0xd4440000, 0x02024aff, 0x80010000    ; 00910: v_cmp_gt_i32_e64 s0, 0x80010000, v37
    dd 0x36104cff, 0x0000ffff    ; 0091c: v_and_b32_e32 v8, 0xffff, v38
    dd 0xd4440001, 0x02024cff, 0x80010000    ; 00924: v_cmp_gt_i32_e64 s1, 0x80010000, v38
    dd 0x36124eff, 0x0000ffff    ; 00930: v_and_b32_e32 v9, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 00938: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00944: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00950: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 0095c: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00968: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00974: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00978: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 0097c: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00980: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00984: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00988: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 0098c: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 00990: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00994: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00998: s_and_saveexec_b32 s0, s1
    dd 0xbfa50005    ; 0099c: s_cbranch_execz 5
    dd 0xbedc0044    ; 009a0: s_mov_b32 s92, s68
    dd 0xbf884f9f    ; 009a4: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cb824, 0x0000003b    ; 009a8: buffer_load_b128 v[36:39], v59, s[92:95], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 009b4: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 009b8: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c04ff, 0x0000ffff    ; 009bc: v_and_b32_e32 v6, 0xffff, v2
    dd 0x7c8804ff, 0x80010000    ; 009c4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v2
    dd 0x360e06ff, 0x0000ffff    ; 009cc: v_and_b32_e32 v7, 0xffff, v3
    dd 0xd4440000, 0x020206ff, 0x80010000    ; 009d4: v_cmp_gt_i32_e64 s0, 0x80010000, v3
    dd 0x361008ff, 0x0000ffff    ; 009e0: v_and_b32_e32 v8, 0xffff, v4
    dd 0xd4440001, 0x020208ff, 0x80010000    ; 009e8: v_cmp_gt_i32_e64 s1, 0x80010000, v4
    dd 0x36120aff, 0x0000ffff    ; 009f4: v_and_b32_e32 v9, 0xffff, v5
    dd 0xd4440002, 0x02020aff, 0x80010000    ; 009fc: v_cmp_gt_i32_e64 s2, 0x80010000, v5
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00a08: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00a14: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00a20: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00a2c: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00a38: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00a3c: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00a40: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00a44: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00a48: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00a4c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00a50: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 00a54: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00a58: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00a5c: s_and_saveexec_b32 s0, s1
    dd 0xbfa50007    ; 00a60: s_cbranch_execz 7
    dd 0xbee00046    ; 00a64: s_mov_b32 s96, s70
    dd 0xbee2005e    ; 00a68: s_mov_b32 s98, s94
    dd 0xbee3005f    ; 00a6c: s_mov_b32 s99, s95
    dd 0xbf884f9f    ; 00a70: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cc002, 0x0000003b    ; 00a74: buffer_load_b128 v[2:5], v59, s[96:99], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 00a80: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00a84: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c50ff, 0x0000ffff    ; 00a88: v_and_b32_e32 v6, 0xffff, v40
    dd 0x7c8850ff, 0x80010000    ; 00a90: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v40
    dd 0x360e52ff, 0x0000ffff    ; 00a98: v_and_b32_e32 v7, 0xffff, v41
    dd 0xd4440000, 0x020252ff, 0x80010000    ; 00aa0: v_cmp_gt_i32_e64 s0, 0x80010000, v41
    dd 0x361054ff, 0x0000ffff    ; 00aac: v_and_b32_e32 v8, 0xffff, v42
    dd 0xd4440001, 0x020254ff, 0x80010000    ; 00ab4: v_cmp_gt_i32_e64 s1, 0x80010000, v42
    dd 0x361256ff, 0x0000ffff    ; 00ac0: v_and_b32_e32 v9, 0xffff, v43
    dd 0xd4440002, 0x020256ff, 0x80010000    ; 00ac8: v_cmp_gt_i32_e64 s2, 0x80010000, v43
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00ad4: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00ae0: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00aec: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00af8: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00b04: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00b08: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00b0c: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00b10: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00b14: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00b18: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00b1c: s_or_b32 s0, s1, s0
    dd 0x8c010002    ; 00b20: s_or_b32 s1, s2, s0
    dd 0xbf870009    ; 00b24: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00b28: s_and_saveexec_b32 s0, s1
    dd 0xbfa50006    ; 00b2c: s_cbranch_execz 6
    dd 0xbeca005e    ; 00b30: s_mov_b32 s74, s94
    dd 0xbecb005f    ; 00b34: s_mov_b32 s75, s95
    dd 0xbf884f9f    ; 00b38: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c9028, 0x0000003b    ; 00b3c: buffer_load_b128 v[40:43], v59, s[72:75], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 00b48: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 00b4c: s_or_b32 exec_lo, exec_lo, s0
    dd 0x360c14ff, 0x0000ffff    ; 00b50: v_and_b32_e32 v6, 0xffff, v10
    dd 0x7c8814ff, 0x80010000    ; 00b58: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v10
    dd 0x360e16ff, 0x0000ffff    ; 00b60: v_and_b32_e32 v7, 0xffff, v11
    dd 0xd4440000, 0x020216ff, 0x80010000    ; 00b68: v_cmp_gt_i32_e64 s0, 0x80010000, v11
    dd 0x361018ff, 0x0000ffff    ; 00b74: v_and_b32_e32 v8, 0xffff, v12
    dd 0xbeb40080    ; 00b7c: s_mov_b32 s52, 0
    dd 0xd4440001, 0x020218ff, 0x80010000    ; 00b80: v_cmp_gt_i32_e64 s1, 0x80010000, v12
    dd 0x36121aff, 0x0000ffff    ; 00b8c: v_and_b32_e32 v9, 0xffff, v13
    dd 0xd4440002, 0x02021aff, 0x80010000    ; 00b94: v_cmp_gt_i32_e64 s2, 0x80010000, v13
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00ba0: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00bac: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00bb8: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00bc4: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00bd0: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00bd4: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00bd8: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00bdc: s_or_b32 s2, s2, s6
    dd 0x8c000300    ; 00be0: s_or_b32 s0, s0, s3
    dd 0xbf870499    ; 00be4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00be8: s_or_b32 s0, s1, s0
    dd 0x8c000002    ; 00bec: s_or_b32 s0, s2, s0
    dd 0xbf870009    ; 00bf0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe872000    ; 00bf4: s_and_saveexec_b32 s7, s0
    dd 0xbfa5002e    ; 00bf8: s_cbranch_execz 46
    dd 0xbee6005e    ; 00bfc: s_mov_b32 s102, s94
    dd 0xbee7005f    ; 00c00: s_mov_b32 s103, s95
    dd 0xbf884f9f    ; 00c04: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408cc80a, 0x0000003b    ; 00c08: buffer_load_b128 v[10:13], v59, s[100:103], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 00c14: s_wait_loadcnt 0x0
    dd 0x360c14ff, 0x0000ffff    ; 00c18: v_and_b32_e32 v6, 0xffff, v10
    dd 0x360e16ff, 0x0000ffff    ; 00c20: v_and_b32_e32 v7, 0xffff, v11
    dd 0x361018ff, 0x0000ffff    ; 00c28: v_and_b32_e32 v8, 0xffff, v12
    dd 0x36121aff, 0x0000ffff    ; 00c30: v_and_b32_e32 v9, 0xffff, v13
    dd 0x7c8814ff, 0x80010000    ; 00c38: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v10
    dd 0xd4440000, 0x020216ff, 0x80010000    ; 00c40: v_cmp_gt_i32_e64 s0, 0x80010000, v11
    dd 0xd4440001, 0x020218ff, 0x80010000    ; 00c4c: v_cmp_gt_i32_e64 s1, 0x80010000, v12
    dd 0xd4440002, 0x02021aff, 0x80010000    ; 00c58: v_cmp_gt_i32_e64 s2, 0x80010000, v13
    dd 0xd44a0003, 0x02020cff, 0x00008000    ; 00c64: v_cmp_eq_u32_e64 s3, 0x8000, v6
    dd 0xd44a0004, 0x02020eff, 0x00008000    ; 00c70: v_cmp_eq_u32_e64 s4, 0x8000, v7
    dd 0xd44a0005, 0x020210ff, 0x00008000    ; 00c7c: v_cmp_eq_u32_e64 s5, 0x8000, v8
    dd 0xd44a0006, 0x020212ff, 0x00008000    ; 00c88: v_cmp_eq_u32_e64 s6, 0x8000, v9
    dd 0x8c03036a    ; 00c94: s_or_b32 s3, vcc_lo, s3
    dd 0x8c000400    ; 00c98: s_or_b32 s0, s0, s4
    dd 0x8c010501    ; 00c9c: s_or_b32 s1, s1, s5
    dd 0x8c020602    ; 00ca0: s_or_b32 s2, s2, s6
    dd 0x8c000003    ; 00ca4: s_or_b32 s0, s3, s0
    dd 0xbf870499    ; 00ca8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000001    ; 00cac: s_or_b32 s0, s1, s0
    dd 0x8c340002    ; 00cb0: s_or_b32 s52, s2, s0
    dd 0xbfc50000    ; 00cb4: s_wait_xcnt 0x0
    dd 0x8c7e077e    ; 00cb8: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbfc00000    ; 00cbc: s_wait_loadcnt 0x0
    dd 0x360c48ff, 0x0000ffff    ; 00cc0: v_and_b32_e32 v6, 0xffff, v36
    dd 0x7c8848ff, 0x80010000    ; 00cc8: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v36
    dd 0x360e4aff, 0x0000ffff    ; 00cd0: v_and_b32_e32 v7, 0xffff, v37
    dd 0xd4440000, 0x02024aff, 0x80010000    ; 00cd8: v_cmp_gt_i32_e64 s0, 0x80010000, v37
    dd 0x36104cff, 0x0000ffff    ; 00ce4: v_and_b32_e32 v8, 0xffff, v38
    dd 0xd4440001, 0x02024cff, 0x80010000    ; 00cec: v_cmp_gt_i32_e64 s1, 0x80010000, v38
    dd 0x36124eff, 0x0000ffff    ; 00cf8: v_and_b32_e32 v9, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 00d00: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x362c04ff, 0x0000ffff    ; 00d0c: v_and_b32_e32 v22, 0xffff, v2
    dd 0xd4440003, 0x020204ff, 0x80010000    ; 00d14: v_cmp_gt_i32_e64 s3, 0x80010000, v2
    dd 0x362e06ff, 0x0000ffff    ; 00d20: v_and_b32_e32 v23, 0xffff, v3
    dd 0xbeb500c1    ; 00d28: s_mov_b32 s53, -1
    dd 0xd4440004, 0x020206ff, 0x80010000    ; 00d2c: v_cmp_gt_i32_e64 s4, 0x80010000, v3
    dd 0x8c237e23    ; 00d38: s_or_b32 s35, s35, exec_lo
    dd 0x365808ff, 0x0000ffff    ; 00d3c: v_and_b32_e32 v44, 0xffff, v4
    dd 0xd4440005, 0x020208ff, 0x80010000    ; 00d44: v_cmp_gt_i32_e64 s5, 0x80010000, v4
    dd 0x365a0aff, 0x0000ffff    ; 00d50: v_and_b32_e32 v45, 0xffff, v5
    dd 0xd4440006, 0x02020aff, 0x80010000    ; 00d58: v_cmp_gt_i32_e64 s6, 0x80010000, v5
    dd 0x365c50ff, 0x0000ffff    ; 00d64: v_and_b32_e32 v46, 0xffff, v40
    dd 0xd4440007, 0x020250ff, 0x80010000    ; 00d6c: v_cmp_gt_i32_e64 s7, 0x80010000, v40
    dd 0x365e52ff, 0x0000ffff    ; 00d78: v_and_b32_e32 v47, 0xffff, v41
    dd 0xd4440008, 0x020252ff, 0x80010000    ; 00d80: v_cmp_gt_i32_e64 s8, 0x80010000, v41
    dd 0x366054ff, 0x0000ffff    ; 00d8c: v_and_b32_e32 v48, 0xffff, v42
    dd 0xd4440009, 0x020254ff, 0x80010000    ; 00d94: v_cmp_gt_i32_e64 s9, 0x80010000, v42
    dd 0x366256ff, 0x0000ffff    ; 00da0: v_and_b32_e32 v49, 0xffff, v43
    dd 0xd444000a, 0x020256ff, 0x80010000    ; 00da8: v_cmp_gt_i32_e64 s10, 0x80010000, v43
    dd 0xd44a000b, 0x02020cff, 0x00008000    ; 00db4: v_cmp_eq_u32_e64 s11, 0x8000, v6
    dd 0xd44a000c, 0x02020eff, 0x00008000    ; 00dc0: v_cmp_eq_u32_e64 s12, 0x8000, v7
    dd 0xd44a000d, 0x020210ff, 0x00008000    ; 00dcc: v_cmp_eq_u32_e64 s13, 0x8000, v8
    dd 0xd44a000e, 0x020212ff, 0x00008000    ; 00dd8: v_cmp_eq_u32_e64 s14, 0x8000, v9
    dd 0xd44a000f, 0x02022cff, 0x00008000    ; 00de4: v_cmp_eq_u32_e64 s15, 0x8000, v22
    dd 0x8c0b0b6a    ; 00df0: s_or_b32 s11, vcc_lo, s11
    dd 0x8c000c00    ; 00df4: s_or_b32 s0, s0, s12
    dd 0x8c010d01    ; 00df8: s_or_b32 s1, s1, s13
    dd 0x8c020e02    ; 00dfc: s_or_b32 s2, s2, s14
    dd 0x8c030f03    ; 00e00: s_or_b32 s3, s3, s15
    dd 0x8c000b00    ; 00e04: s_or_b32 s0, s0, s11
    dd 0x7c942eff, 0x00008000    ; 00e08: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v23
    dd 0x8c010001    ; 00e10: s_or_b32 s1, s1, s0
    dd 0xd44a0000, 0x020258ff, 0x00008000    ; 00e14: v_cmp_eq_u32_e64 s0, 0x8000, v44
    dd 0x8c020102    ; 00e20: s_or_b32 s2, s2, s1
    dd 0xd44a0001, 0x02025aff, 0x00008000    ; 00e24: v_cmp_eq_u32_e64 s1, 0x8000, v45
    dd 0x8c046a04    ; 00e30: s_or_b32 s4, s4, vcc_lo
    dd 0x7c945cff, 0x00008000    ; 00e34: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v46
    dd 0x8c000005    ; 00e3c: s_or_b32 s0, s5, s0
    dd 0x8c030304    ; 00e40: s_or_b32 s3, s4, s3
    dd 0x8c010106    ; 00e44: s_or_b32 s1, s6, s1
    dd 0x8c000300    ; 00e48: s_or_b32 s0, s0, s3
    dd 0x8c036a07    ; 00e4c: s_or_b32 s3, s7, vcc_lo
    dd 0x8c000001    ; 00e50: s_or_b32 s0, s1, s0
    dd 0x7c945eff, 0x00008000    ; 00e54: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c020002    ; 00e5c: s_or_b32 s2, s2, s0
    dd 0xd44a0000, 0x020260ff, 0x00008000    ; 00e60: v_cmp_eq_u32_e64 s0, 0x8000, v48
    dd 0xd44a0001, 0x020262ff, 0x00008000    ; 00e6c: v_cmp_eq_u32_e64 s1, 0x8000, v49
    dd 0x8c046a08    ; 00e78: s_or_b32 s4, s8, vcc_lo
    dd 0x8c000009    ; 00e7c: s_or_b32 s0, s9, s0
    dd 0x8c01010a    ; 00e80: s_or_b32 s1, s10, s1
    dd 0x8c030304    ; 00e84: s_or_b32 s3, s4, s3
    dd 0xbf870499    ; 00e88: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000300    ; 00e8c: s_or_b32 s0, s0, s3
    dd 0x8c000001    ; 00e90: s_or_b32 s0, s1, s0
    dd 0xbf870499    ; 00e94: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c000002    ; 00e98: s_or_b32 s0, s2, s0
    dd 0x8c013400    ; 00e9c: s_or_b32 s1, s0, s52
    dd 0xbf870009    ; 00ea0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe802001    ; 00ea4: s_and_saveexec_b32 s0, s1
    dd 0xbfa5fe8a    ; 00ea8: s_cbranch_execz 65162
    dd 0x8112c112    ; 00eac: s_add_co_i32 s18, s18, -1
    dd 0xbf870009    ; 00eb0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068012    ; 00eb4: s_cmp_eq_u32 s18, 0
    dd 0x980180c1    ; 00eb8: s_cselect_b32 s1, -1, 0
    dd 0x91237e23    ; 00ebc: s_and_not1_b32 s35, s35, exec_lo
    dd 0x92357e01    ; 00ec0: s_or_not1_b32 s53, s1, exec_lo
    dd 0xbfa0fe83    ; 00ec4: s_branch 65155
    dd 0xbfc00003    ; 00ec8: s_wait_loadcnt 0x3
    dd 0xcf455081, 0x00010081, 0x01000102    ; 00ecc: v_dual_lshlrev_b32 v2, 1, v1 :: v_dual_lshrrev_b32 v1, 1, v1
    dd 0x7e2e0280    ; 00ed8: v_mov_b32_e32 v23, 0
    dd 0xbe800080    ; 00edc: s_mov_b32 s0, 0
    dd 0x7e300280    ; 00ee0: v_mov_b32_e32 v24, 0
    dd 0xd7600002, 0x02010d6c    ; 00ee4: v_readlane_b32 s2, v108, 6
    dd 0xd7600003, 0x02010f6c    ; 00eec: v_readlane_b32 s3, v108, 7
    dd 0xbf870002    ; 00ef4: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6350006, 0x0409fe02, 0x00001020    ; 00ef8: v_mad_u32 v6, s2, 0x1020, v2
    dd 0x8b038632    ; 00f04: s_and_b32 s3, s50, 6
    dd 0xbfc70000    ; 00f08: s_wait_kmcnt 0x0
    dd 0xbe810000    ; 00f0c: s_mov_b32 s1, s0
    dd 0x7e320280    ; 00f10: v_mov_b32_e32 v25, 0
    dd 0x84048232    ; 00f14: s_lshl_b32 s4, s50, 2
    dd 0xbe820000    ; 00f18: s_mov_b32 s2, s0
    dd 0x84058203    ; 00f1c: s_lshl_b32 s5, s3, 2
    dd 0xbe830000    ; 00f20: s_mov_b32 s3, s0
    dd 0xd60b0007, 0x00154901    ; 00f24: v_mad_u32_u24 v7, v1, 36, s5
    dd 0x8c048404    ; 00f2c: s_or_b32 s4, s4, 4
    dd 0x7e083a02    ; 00f30: v_mov_b64_e32 v[4:5], s[2:3]
    dd 0x7e043a00    ; 00f34: v_mov_b64_e32 v[2:3], s[0:1]
    dd 0xd60b0001, 0x00114901    ; 00f38: v_mad_u32_u24 v1, v1, 36, s4
    dd 0xbf881f9f    ; 00f40: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c2400, 0x00000206    ; 00f44: ds_store_b128 v6, v[2:5] offset:9216
    dd 0xdb7c2800, 0x00000206    ; 00f4c: ds_store_b128 v6, v[2:5] offset:10240
    dd 0xdb7c2c00, 0x00000206    ; 00f54: ds_store_b128 v6, v[2:5] offset:11264
    dd 0xdb7c3000, 0x00000206    ; 00f5c: ds_store_b128 v6, v[2:5] offset:12288
    dd 0xbf880f9f    ; 00f64: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00001701    ; 00f68: ds_store_b32 v1, v23
    dd 0xd8380900, 0x00171707    ; 00f70: ds_store_2addr_b32 v7, v23, v23 offset1:9
    dd 0xd8381209, 0x00171701    ; 00f78: ds_store_2addr_b32 v1, v23, v23 offset0:9 offset1:18
    dd 0xd8381b12, 0x00171707    ; 00f80: ds_store_2addr_b32 v7, v23, v23 offset0:18 offset1:27
    dd 0xd834006c, 0x00001701    ; 00f88: ds_store_b32 v1, v23 offset:108
    dd 0xbfa004b9    ; 00f90: s_branch 1209
    dd 0x8c7e117e    ; 00f94: s_or_b32 exec_lo, exec_lo, s17
    dd 0x8d00c113    ; 00f98: s_xor_b32 s0, s19, -1
    dd 0xbf870499    ; 00f9c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe812000    ; 00fa0: s_and_saveexec_b32 s1, s0
    dd 0x8d00017e    ; 00fa4: s_xor_b32 s0, exec_lo, s1
    dd 0xbfa50018    ; 00fa8: s_cbranch_execz 24
    dd 0xca100124, 0x2c2c0102    ; 00fac: v_dual_mov_b32 v44, v36 :: v_dual_mov_b32 v45, v2
    dd 0xca100128, 0x2e2e010a    ; 00fb4: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v47, v10
    dd 0xca100125, 0x34340103    ; 00fbc: v_dual_mov_b32 v52, v37 :: v_dual_mov_b32 v53, v3
    dd 0xca100129, 0x3636010b    ; 00fc4: v_dual_mov_b32 v54, v41 :: v_dual_mov_b32 v55, v11
    dd 0xca100126, 0x30300104    ; 00fcc: v_dual_mov_b32 v48, v38 :: v_dual_mov_b32 v49, v4
    dd 0xca10012a, 0x3232010c    ; 00fd4: v_dual_mov_b32 v50, v42 :: v_dual_mov_b32 v51, v12
    dd 0xca100127, 0x06060105    ; 00fdc: v_dual_mov_b32 v6, v39 :: v_dual_mov_b32 v7, v5
    dd 0xca10012b, 0x0808010d    ; 00fe4: v_dual_mov_b32 v8, v43 :: v_dual_mov_b32 v9, v13
    dd 0x8b6a687e    ; 00fec: s_and_b32 vcc_lo, exec_lo, s104
    dd 0xbfa40006    ; 00ff0: s_cbranch_vccnz 6
    dd 0xca100080, 0x16160081    ; 00ff4: v_dual_mov_b32 v22, 0 :: v_dual_mov_b32 v23, 1
    dd 0xbf880f9f    ; 00ffc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06801c, 0x0b8c0000, 0x00000016    ; 01000: global_store_b32 v22, v23, s[28:29] scope:SCOPE_SYS
    dd 0xbfc50000    ; 0100c: s_wait_xcnt 0x0
    dd 0xbe803000    ; 01010: s_and_not1_saveexec_b32 s0, s0
    dd 0xbfa50014    ; 01014: s_cbranch_execz 20
    dd 0xca100124, 0x2c2c0102    ; 01018: v_dual_mov_b32 v44, v36 :: v_dual_mov_b32 v45, v2
    dd 0xca100128, 0x2e2e010a    ; 01020: v_dual_mov_b32 v46, v40 :: v_dual_mov_b32 v47, v10
    dd 0xca100125, 0x08080103    ; 01028: v_dual_mov_b32 v8, v37 :: v_dual_mov_b32 v9, v3
    dd 0xcf208129, 0x00000126, 0x3000000a    ; 01030: v_dual_mov_b32 v10, v41 :: v_dual_mov_b32 v48, v38
    dd 0xca100104, 0x3132012a    ; 0103c: v_dual_mov_b32 v49, v4 :: v_dual_mov_b32 v50, v42
    dd 0xca10010c, 0x33040127    ; 01044: v_dual_mov_b32 v51, v12 :: v_dual_mov_b32 v4, v39
    dd 0xca10012b, 0x0606010d    ; 0104c: v_dual_mov_b32 v6, v43 :: v_dual_mov_b32 v7, v13
    dd 0xbf8701a4    ; 01054: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x7e6c3b0a    ; 01058: v_mov_b64_e32 v[54:55], v[10:11]
    dd 0x7e683b08    ; 0105c: v_mov_b64_e32 v[52:53], v[8:9]
    dd 0x7e103b06    ; 01060: v_mov_b64_e32 v[8:9], v[6:7]
    dd 0x7e0c3b04    ; 01064: v_mov_b64_e32 v[6:7], v[4:5]
    dd 0x8c7e007e    ; 01068: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870009    ; 0106c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c7e107e    ; 01070: s_or_b32 exec_lo, exec_lo, s16
    dd 0x32860281    ; 01074: v_lshrrev_b32_e32 v67, 1, v1
    dd 0xcc3d1002, 0x1a01e52c    ; 01078: v_fma_mix_f32_bf16 v2, v44, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1a01e52c    ; 01080: v_fma_mix_f32_bf16 v3, v44, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1a01e534    ; 01088: v_fma_mix_f32_bf16 v4, v52, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1a01e534    ; 01090: v_fma_mix_f32_bf16 v5, v52, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1a01e530    ; 01098: v_fma_mix_f32_bf16 v10, v48, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1a01e530    ; 010a0: v_fma_mix_f32_bf16 v11, v48, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1a01e506    ; 010a8: v_fma_mix_f32_bf16 v12, v6, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1a01e506    ; 010b0: v_fma_mix_f32_bf16 v6, v6, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e52d    ; 010b8: v_fma_mix_f32_bf16 v2, v45, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c0de52d    ; 010c0: v_fma_mix_f32_bf16 v3, v45, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e535    ; 010c8: v_fma_mix_f32_bf16 v4, v53, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c15e535    ; 010d0: v_fma_mix_f32_bf16 v5, v53, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100a, 0x1c29e531    ; 010d8: v_fma_mix_f32_bf16 v10, v49, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d180b, 0x1c2de531    ; 010e0: v_fma_mix_f32_bf16 v11, v49, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d100c, 0x1c31e507    ; 010e8: v_fma_mix_f32_bf16 v12, v7, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1806, 0x1c19e507    ; 010f0: v_fma_mix_f32_bf16 v6, v7, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1002, 0x1c09e52e    ; 010f8: v_fma_mix_f32_bf16 v2, v46, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1803, 0x1c0de52e    ; 01100: v_fma_mix_f32_bf16 v3, v46, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1004, 0x1c11e536    ; 01108: v_fma_mix_f32_bf16 v4, v54, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1805, 0x1c15e536    ; 01110: v_fma_mix_f32_bf16 v5, v54, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1007, 0x1c29e532    ; 01118: v_fma_mix_f32_bf16 v7, v50, 1.0, v10 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbedc0044    ; 01120: s_mov_b32 s92, s68
    dd 0xcc3d180a, 0x1c2de532    ; 01124: v_fma_mix_f32_bf16 v10, v50, 1.0, v11 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee00046    ; 0112c: s_mov_b32 s96, s70
    dd 0xcc3d100b, 0x1c31e508    ; 01130: v_fma_mix_f32_bf16 v11, v8, 1.0, v12 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbee2005e    ; 01138: s_mov_b32 s98, s94
    dd 0xcc3d1806, 0x1c19e508    ; 0113c: v_fma_mix_f32_bf16 v6, v8, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee3005f    ; 01144: s_mov_b32 s99, s95
    dd 0xcc3d1008, 0x1c09e52f    ; 01148: v_fma_mix_f32_bf16 v8, v47, 1.0, v2 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbeca005e    ; 01150: s_mov_b32 s74, s94
    dd 0xcc3d180c, 0x1c0de52f    ; 01154: v_fma_mix_f32_bf16 v12, v47, 1.0, v3 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbecb005f    ; 0115c: s_mov_b32 s75, s95
    dd 0xcc3d100d, 0x1c11e537    ; 01160: v_fma_mix_f32_bf16 v13, v55, 1.0, v4 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbee6005e    ; 01168: s_mov_b32 s102, s94
    dd 0xbf88ff83    ; 0116c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcc3d1817, 0x1c15e537    ; 01170: v_fma_mix_f32_bf16 v23, v55, 1.0, v5 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbee7005f    ; 01178: s_mov_b32 s103, s95
    dd 0xcc3d1045, 0x1c1de533    ; 0117c: v_fma_mix_f32_bf16 v69, v51, 1.0, v7 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8400ff, 0x80008000    ; 01184: s_mov_b32 s4, 0x80008000
    dd 0xcc3d1856, 0x1c29e533    ; 0118c: v_fma_mix_f32_bf16 v86, v51, 1.0, v10 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe850004    ; 01194: s_mov_b32 s5, s4
    dd 0xbe810080    ; 01198: s_mov_b32 s1, 0
    dd 0xbe860004    ; 0119c: s_mov_b32 s6, s4
    dd 0xcc3d105c, 0x1c2de509    ; 011a0: v_fma_mix_f32_bf16 v92, v9, 1.0, v11 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0x8b028632    ; 011a8: s_and_b32 s2, s50, 6
    dd 0xbe870004    ; 011ac: s_mov_b32 s7, s4
    dd 0xcc3d185d, 0x1c19e509    ; 011b0: v_fma_mix_f32_bf16 v93, v9, 1.0, v6 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x84008232    ; 011b8: s_lshl_b32 s0, s50, 2
    dd 0x7e043a04    ; 011bc: v_mov_b64_e32 v[2:3], s[4:5]
    dd 0x7e083a06    ; 011c0: v_mov_b64_e32 v[4:5], s[6:7]
    dd 0xbf880f9f    ; 011c4: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408cb802, 0x0000003b    ; 011c8: buffer_store_b128 v[2:5], v59, s[92:95], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408cc002, 0x0000003b    ; 011d4: buffer_store_b128 v[2:5], v59, s[96:99], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408c9002, 0x0000003b    ; 011e0: buffer_store_b128 v[2:5], v59, s[72:75], null offen scope:SCOPE_SYS
    dd 0xc407407c, 0x408cc802, 0x0000003b    ; 011ec: buffer_store_b128 v[2:5], v59, s[100:103], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 011f8: s_wait_xcnt 0x0
    dd 0xbf88ff83    ; 011fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6100003, 0x02052108    ; 01200: v_bfe_u32 v3, v8, 16, 1
    dd 0xd6100004, 0x0205210c    ; 01208: v_bfe_u32 v4, v12, 16, 1
    dd 0x30043890    ; 01210: v_lshlrev_b32_e32 v2, 16, v28
    dd 0x300c3090    ; 01214: v_lshlrev_b32_e32 v6, 16, v24
    dd 0xbfc00000    ; 01218: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00200090, 0x16000e0a    ; 0121c: v_dual_lshlrev_b32 v10, 16, v32 :: v_dual_lshlrev_b32 v22, 16, v14
    dd 0x363838ff, 0xffff0000    ; 01228: v_and_b32_e32 v28, 0xffff0000, v28
    dd 0x363030ff, 0xffff0000    ; 01230: v_and_b32_e32 v24, 0xffff0000, v24
    dd 0x365040ff, 0xffff0000    ; 01238: v_and_b32_e32 v40, 0xffff0000, v32
    dd 0x361c1cff, 0xffff0000    ; 01240: v_and_b32_e32 v14, 0xffff0000, v14
    dd 0xd6100005, 0x0205210d    ; 01248: v_bfe_u32 v5, v13, 16, 1
    dd 0xd6100007, 0x02052117    ; 01250: v_bfe_u32 v7, v23, 16, 1
    dd 0x30543a90    ; 01258: v_lshlrev_b32_e32 v42, 16, v29
    dd 0x30583290    ; 0125c: v_lshlrev_b32_e32 v44, 16, v25
    dd 0xcf451090, 0x00210090, 0x30000f2e    ; 01260: v_dual_lshlrev_b32 v46, 16, v33 :: v_dual_lshlrev_b32 v48, 16, v15
    dd 0x36643aff, 0xffff0000    ; 0126c: v_and_b32_e32 v50, 0xffff0000, v29
    dd 0x366832ff, 0xffff0000    ; 01274: v_and_b32_e32 v52, 0xffff0000, v25
    dd 0x366c42ff, 0xffff0000    ; 0127c: v_and_b32_e32 v54, 0xffff0000, v33
    dd 0x36781eff, 0xffff0000    ; 01284: v_and_b32_e32 v60, 0xffff0000, v15
    dd 0xd6550003, 0x03fe0708, 0x00007fff    ; 0128c: v_add3_u32 v3, v8, v3, 0x7fff
    dd 0xd6550008, 0x03fe090c, 0x00007fff    ; 01298: v_add3_u32 v8, v12, v4, 0x7fff
    dd 0xd6550009, 0x03fe0b0d, 0x00007fff    ; 012a4: v_add3_u32 v9, v13, v5, 0x7fff
    dd 0xd6550007, 0x03fe0f17, 0x00007fff    ; 012b0: v_add3_u32 v7, v23, v7, 0x7fff
    dd 0x7e083a56    ; 012bc: v_mov_b64_e32 v[4:5], s[86:87]
    dd 0x367c06ff, 0xffff0000    ; 012c0: v_and_b32_e32 v62, 0xffff0000, v3
    dd 0x368010ff, 0xffff0000    ; 012c8: v_and_b32_e32 v64, 0xffff0000, v8
    dd 0x368412ff, 0xffff0000    ; 012d0: v_and_b32_e32 v66, 0xffff0000, v9
    dd 0x36880eff, 0xffff0000    ; 012d8: v_and_b32_e32 v68, 0xffff0000, v7
    dd 0xcc284046, 0x0a022d04    ; 012e0: v_pk_mul_f32 v[70:71], v[4:5], v[22:23] op_sel_hi:[1,0]
    dd 0xcc284048, 0x0a021d04    ; 012e8: v_pk_mul_f32 v[72:73], v[4:5], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28404a, 0x0a026104    ; 012f0: v_pk_mul_f32 v[74:75], v[4:5], v[48:49] op_sel_hi:[1,0]
    dd 0xcc28404c, 0x0a027904    ; 012f8: v_pk_mul_f32 v[76:77], v[4:5], v[60:61] op_sel_hi:[1,0]
    dd 0x7e483a54    ; 01300: v_mov_b64_e32 v[36:37], s[84:85]
    dd 0x7e103a5a    ; 01304: v_mov_b64_e32 v[8:9], s[90:91]
    dd 0x7e4c3a58    ; 01308: v_mov_b64_e32 v[38:39], s[88:89]
    dd 0x7e183a16    ; 0130c: v_mov_b64_e32 v[12:13], s[22:23]
    dd 0x7e403a14    ; 01310: v_mov_b64_e32 v[32:33], s[20:21]
    dd 0xcc284016, 0x0a022d24    ; 01314: v_pk_mul_f32 v[22:23], v[36:37], v[22:23] op_sel_hi:[1,0]
    dd 0xcc28400e, 0x0a021d24    ; 0131c: v_pk_mul_f32 v[14:15], v[36:37], v[14:15] op_sel_hi:[1,0]
    dd 0xcc28404e, 0x0a021526    ; 01324: v_pk_mul_f32 v[78:79], v[38:39], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284050, 0x0a025126    ; 0132c: v_pk_mul_f32 v[80:81], v[38:39], v[40:41] op_sel_hi:[1,0]
    dd 0xcc28400a, 0x0a021508    ; 01334: v_pk_mul_f32 v[10:11], v[8:9], v[10:11] op_sel_hi:[1,0]
    dd 0xcc284052, 0x0a020d20    ; 0133c: v_pk_mul_f32 v[82:83], v[32:33], v[6:7] op_sel_hi:[1,0]
    dd 0xcc284054, 0x0a023120    ; 01344: v_pk_mul_f32 v[84:85], v[32:33], v[24:25] op_sel_hi:[1,0]
    dd 0xcc284028, 0x0a025108    ; 0134c: v_pk_mul_f32 v[40:41], v[8:9], v[40:41] op_sel_hi:[1,0]
    dd 0xcc29400e, 0x1a02a10e    ; 01354: v_pk_add_f32 v[14:15], v[14:15], v[80:81]
    dd 0xcc294016, 0x1a029d16    ; 0135c: v_pk_add_f32 v[22:23], v[22:23], v[78:79]
    dd 0xcc284006, 0x0a020d0c    ; 01364: v_pk_mul_f32 v[6:7], v[12:13], v[6:7] op_sel_hi:[1,0]
    dd 0xcc29400a, 0x1a021546    ; 0136c: v_pk_add_f32 v[10:11], v[70:71], v[10:11]
    dd 0xcc294028, 0x1a025148    ; 01374: v_pk_add_f32 v[40:41], v[72:73], v[40:41]
    dd 0xcc284018, 0x0a02310c    ; 0137c: v_pk_mul_f32 v[24:25], v[12:13], v[24:25] op_sel_hi:[1,0]
    dd 0xcc294016, 0x1a022d52    ; 01384: v_pk_add_f32 v[22:23], v[82:83], v[22:23]
    dd 0xcc29400e, 0x1a021d54    ; 0138c: v_pk_add_f32 v[14:15], v[84:85], v[14:15]
    dd 0xcc294006, 0x1a021506    ; 01394: v_pk_add_f32 v[6:7], v[6:7], v[10:11]
    dd 0xcc28400a, 0x0a026124    ; 0139c: v_pk_mul_f32 v[10:11], v[36:37], v[48:49] op_sel_hi:[1,0]
    dd 0xcc294018, 0x1a025118    ; 013a4: v_pk_add_f32 v[24:25], v[24:25], v[40:41]
    dd 0xcc284028, 0x0a025d08    ; 013ac: v_pk_mul_f32 v[40:41], v[8:9], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a025d26    ; 013b4: v_pk_mul_f32 v[46:47], v[38:39], v[46:47] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a02590c    ; 013bc: v_pk_mul_f32 v[48:49], v[12:13], v[44:45] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a025920    ; 013c4: v_pk_mul_f32 v[44:45], v[32:33], v[44:45] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a027924    ; 013cc: v_pk_mul_f32 v[60:61], v[36:37], v[60:61] op_sel_hi:[1,0]
    dd 0xcc294028, 0x1a02514a    ; 013d4: v_pk_add_f32 v[40:41], v[74:75], v[40:41]
    dd 0xcc29400a, 0x1a025d0a    ; 013dc: v_pk_add_f32 v[10:11], v[10:11], v[46:47]
    dd 0xcc28402e, 0x0a026d26    ; 013e4: v_pk_mul_f32 v[46:47], v[38:39], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a026d08    ; 013ec: v_pk_mul_f32 v[54:55], v[8:9], v[54:55] op_sel_hi:[1,0]
    dd 0xcc284046, 0x0a02690c    ; 013f4: v_pk_mul_f32 v[70:71], v[12:13], v[52:53] op_sel_hi:[1,0]
    dd 0xcc294030, 0x1a025130    ; 013fc: v_pk_add_f32 v[48:49], v[48:49], v[40:41]
    dd 0xcc29400a, 0x1a02152c    ; 01404: v_pk_add_f32 v[10:11], v[44:45], v[10:11]
    dd 0xcc29402c, 0x1a025d3c    ; 0140c: v_pk_add_f32 v[44:45], v[60:61], v[46:47]
    dd 0xcc29402e, 0x1a026d4c    ; 01414: v_pk_add_f32 v[46:47], v[76:77], v[54:55]
    dd 0xcc284034, 0x0a026920    ; 0141c: v_pk_mul_f32 v[52:53], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0x7e6c3a1a    ; 01424: v_mov_b64_e32 v[54:55], s[26:27]
    dd 0x7e783a18    ; 01428: v_mov_b64_e32 v[60:61], s[24:25]
    dd 0x7e503a50    ; 0142c: v_mov_b64_e32 v[40:41], s[80:81]
    dd 0xcc29402e, 0x1a025d46    ; 01430: v_pk_add_f32 v[46:47], v[70:71], v[46:47]
    dd 0xcc29402c, 0x1a025934    ; 01438: v_pk_add_f32 v[44:45], v[52:53], v[44:45]
    dd 0xcc284034, 0x0a020536    ; 01440: v_pk_mul_f32 v[52:53], v[54:55], v[2:3] op_sel_hi:[1,0]
    dd 0xcc284002, 0x0a02053c    ; 01448: v_pk_mul_f32 v[2:3], v[60:61], v[2:3] op_sel_hi:[1,0]
    dd 0xcc284046, 0x0a02393c    ; 01450: v_pk_mul_f32 v[70:71], v[60:61], v[28:29] op_sel_hi:[1,0]
    dd 0xcc284048, 0x0a027d28    ; 01458: v_pk_mul_f32 v[72:73], v[40:41], v[62:63] op_sel_hi:[1,0]
    dd 0xcc28404a, 0x0a028128    ; 01460: v_pk_mul_f32 v[74:75], v[40:41], v[64:65] op_sel_hi:[1,0]
    dd 0xcc28401c, 0x0a023936    ; 01468: v_pk_mul_f32 v[28:29], v[54:55], v[28:29] op_sel_hi:[1,0]
    dd 0xcc294002, 0x1a022d02    ; 01470: v_pk_add_f32 v[2:3], v[2:3], v[22:23]
    dd 0xcc29400e, 0x1a021d46    ; 01478: v_pk_add_f32 v[14:15], v[70:71], v[14:15]
    dd 0xcc294016, 0x1a020d34    ; 01480: v_pk_add_f32 v[22:23], v[52:53], v[6:7]
    dd 0xcc284006, 0x0a025536    ; 01488: v_pk_mul_f32 v[6:7], v[54:55], v[42:43] op_sel_hi:[1,0]
    dd 0xcc294034, 0x1a02311c    ; 01490: v_pk_add_f32 v[52:53], v[28:29], v[24:25]
    dd 0xcc294002, 0x1a029102    ; 01498: v_pk_add_f32 v[2:3], v[2:3], v[72:73]
    dd 0xcc29400e, 0x1a02950e    ; 014a0: v_pk_add_f32 v[14:15], v[14:15], v[74:75]
    dd 0xcc284018, 0x0a02553c    ; 014a8: v_pk_mul_f32 v[24:25], v[60:61], v[42:43] op_sel_hi:[1,0]
    dd 0xcc29402a, 0x1a026106    ; 014b0: v_pk_add_f32 v[42:43], v[6:7], v[48:49]
    dd 0xcc284006, 0x0a028528    ; 014b8: v_pk_mul_f32 v[6:7], v[40:41], v[66:67] op_sel_hi:[1,0]
    dd 0xd610001c, 0x02052102    ; 014c0: v_bfe_u32 v28, v2, 16, 1
    dd 0xd610001d, 0x02052103    ; 014c8: v_bfe_u32 v29, v3, 16, 1
    dd 0xd6100030, 0x0205210f    ; 014d0: v_bfe_u32 v48, v15, 16, 1
    dd 0xd6100031, 0x0205210e    ; 014d8: v_bfe_u32 v49, v14, 16, 1
    dd 0xcc29400a, 0x1a021518    ; 014e0: v_pk_add_f32 v[10:11], v[24:25], v[10:11]
    dd 0xd6550002, 0x03fe3902, 0x00007fff    ; 014e8: v_add3_u32 v2, v2, v28, 0x7fff
    dd 0xd6550003, 0x03fe3b03, 0x00007fff    ; 014f4: v_add3_u32 v3, v3, v29, 0x7fff
    dd 0xd6550018, 0x03fe610f, 0x00007fff    ; 01500: v_add3_u32 v24, v15, v48, 0x7fff
    dd 0xd6550019, 0x03fe630e, 0x00007fff    ; 0150c: v_add3_u32 v25, v14, v49, 0x7fff
    dd 0xcc29400a, 0x1a020d0a    ; 01518: v_pk_add_f32 v[10:11], v[10:11], v[6:7]
    dd 0xcc3d1806, 0x9a020502    ; 01520: v_fma_mix_f32_bf16 v6, v2, v2, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1807, 0x9a020703    ; 01528: v_fma_mix_f32_bf16 v7, v3, v3, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d181c, 0x9a023118    ; 01530: v_fma_mix_f32_bf16 v28, v24, v24, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d181d, 0x9a023319    ; 01538: v_fma_mix_f32_bf16 v29, v25, v25, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8300ff, 0xffff0000    ; 01540: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704a9    ; 01548: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00020003, 0x0f400333    ; 0154c: v_dual_lshrrev_b32 v51, 16, v2 :: v_dual_bitop2_b32 v15, s3, v3 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 01558: s_mov_b32 s3, 0xffff0000
    dd 0xcf552090, 0x00030003, 0x0e400202    ; 01560: v_dual_lshrrev_b32 v2, 16, v3 :: v_dual_bitop2_b32 v14, s3, v2 bitop3:0x40
    dd 0xbe8300ff, 0xffff0000    ; 0156c: s_mov_b32 s3, 0xffff0000
    dd 0xbf870249    ; 01574: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_4)
    dd 0xcf112106, 0x001d0003, 0x31401803    ; 01578: v_dual_add_f32 v3, v6, v29 :: v_dual_bitop2_b32 v49, s3, v24 bitop3:0x40
    dd 0x366032ff, 0xffff0000    ; 01584: v_and_b32_e32 v48, 0xffff0000, v25
    dd 0xd6100018, 0x0205210a    ; 0158c: v_bfe_u32 v24, v10, 16, 1
    dd 0xd6100019, 0x0205210b    ; 01594: v_bfe_u32 v25, v11, 16, 1
    dd 0xcf112107, 0x00030131, 0x02540203    ; 0159c: v_dual_add_f32 v3, v7, v3 :: v_dual_bitop2_b32 v2, v49, v2 bitop3:0x54
    dd 0xbf870214    ; 015a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x380c6730    ; 015ac: v_or_b32_e32 v6, v48, v51
    dd 0xd6550007, 0x03fe310a, 0x00007fff    ; 015b0: v_add3_u32 v7, v10, v24, 0x7fff
    dd 0xbf870214    ; 015bc: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd655001d, 0x03fe330b, 0x00007fff    ; 015c0: v_add3_u32 v29, v11, v25, 0x7fff
    dd 0x0606071c    ; 015cc: v_add_f32_e32 v3, v28, v3
    dd 0xcc28400a, 0x0a02653c    ; 015d0: v_pk_mul_f32 v[10:11], v[60:61], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284018, 0x0a026536    ; 015d8: v_pk_mul_f32 v[24:25], v[54:55], v[50:51] op_sel_hi:[1,0]
    dd 0xbe8300ff, 0xffff0000    ; 015e0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 015e8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070003, 0x3240073b    ; 015ec: v_dual_lshrrev_b32 v59, 16, v7 :: v_dual_bitop2_b32 v50, s3, v7 bitop3:0x40
    dd 0x36663aff, 0xffff0000    ; 015f8: v_and_b32_e32 v51, 0xffff0000, v29
    dd 0xcc3d1848, 0x9a020f07    ; 01600: v_fma_mix_f32_bf16 v72, v7, v7, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32923a90    ; 01608: v_lshrrev_b32_e32 v73, 16, v29
    dd 0xcc3d184a, 0x9a023b1d    ; 0160c: v_fma_mix_f32_bf16 v74, v29, v29, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29402e, 0x1a025d18    ; 01614: v_pk_add_f32 v[46:47], v[24:25], v[46:47]
    dd 0xcc29400a, 0x1a02590a    ; 0161c: v_pk_add_f32 v[10:11], v[10:11], v[44:45]
    dd 0xcc28402c, 0x0a028928    ; 01624: v_pk_mul_f32 v[44:45], v[40:41], v[68:69] op_sel_hi:[1,0]
    dd 0x7e8c3a52    ; 0162c: v_mov_b64_e32 v[70:71], s[82:83]
    dd 0x7e303a4e    ; 01630: v_mov_b64_e32 v[24:25], s[78:79]
    dd 0x7e383a4c    ; 01634: v_mov_b64_e32 v[28:29], s[76:77]
    dd 0x84028202    ; 01638: s_lshl_b32 s2, s2, 2
    dd 0xcc29402c, 0x1a02590a    ; 0163c: v_pk_add_f32 v[44:45], v[10:11], v[44:45]
    dd 0xd60b004b, 0x00094943    ; 01644: v_mad_u32_u24 v75, v67, 36, s2
    dd 0xcc28400a, 0x0a028146    ; 0164c: v_pk_mul_f32 v[10:11], v[70:71], v[64:65] op_sel_hi:[1,0]
    dd 0xbf870004    ; 01654: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcc284040, 0x1a021d1c    ; 01658: v_pk_mul_f32 v[64:65], v[28:29], v[14:15]
    dd 0xcc284032, 0x1a02651c    ; 01660: v_pk_mul_f32 v[50:51], v[28:29], v[50:51]
    dd 0xcc28400e, 0x0a027d46    ; 01668: v_pk_mul_f32 v[14:15], v[70:71], v[62:63] op_sel_hi:[1,0]
    dd 0xcc284030, 0x1a02611c    ; 01670: v_pk_mul_f32 v[48:49], v[28:29], v[48:49]
    dd 0xcc29400a, 0x1a021534    ; 01678: v_pk_add_f32 v[10:11], v[52:53], v[10:11]
    dd 0xcc284034, 0x0a028546    ; 01680: v_pk_mul_f32 v[52:53], v[70:71], v[66:67] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a028946    ; 01688: v_pk_mul_f32 v[62:63], v[70:71], v[68:69] op_sel_hi:[1,0]
    dd 0xcc29400e, 0x1a021d16    ; 01690: v_pk_add_f32 v[14:15], v[22:23], v[14:15]
    dd 0xd6100007, 0x0205212d    ; 01698: v_bfe_u32 v7, v45, 16, 1
    dd 0xd6100042, 0x0205210b    ; 016a0: v_bfe_u32 v66, v11, 16, 1
    dd 0xd6100044, 0x0205210a    ; 016a8: v_bfe_u32 v68, v10, 16, 1
    dd 0xcc294016, 0x1a02692a    ; 016b0: v_pk_add_f32 v[22:23], v[42:43], v[52:53]
    dd 0xd610002a, 0x0205210f    ; 016b8: v_bfe_u32 v42, v15, 16, 1
    dd 0xd610002b, 0x0205210e    ; 016c0: v_bfe_u32 v43, v14, 16, 1
    dd 0xd655000b, 0x03fe850b, 0x00007fff    ; 016c8: v_add3_u32 v11, v11, v66, 0x7fff
    dd 0xd6550034, 0x03fe890a, 0x00007fff    ; 016d4: v_add3_u32 v52, v10, v68, 0x7fff
    dd 0xd6100042, 0x02052117    ; 016e0: v_bfe_u32 v66, v23, 16, 1
    dd 0xd655000f, 0x03fe550f, 0x00007fff    ; 016e8: v_add3_u32 v15, v15, v42, 0x7fff
    dd 0xd655000e, 0x03fe570e, 0x00007fff    ; 016f4: v_add3_u32 v14, v14, v43, 0x7fff
    dd 0xcc3d1844, 0x9a02170b    ; 01700: v_fma_mix_f32_bf16 v68, v11, v11, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d184c, 0x9a026934    ; 01708: v_fma_mix_f32_bf16 v76, v52, v52, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x365616ff, 0xffff0000    ; 01710: v_and_b32_e32 v43, 0xffff0000, v11
    dd 0xcc3d184d, 0x9a021f0f    ; 01718: v_fma_mix_f32_bf16 v77, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x9a021d0e    ; 01720: v_fma_mix_f32_bf16 v42, v14, v14, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x36161eff, 0xffff0000    ; 01728: v_and_b32_e32 v11, 0xffff0000, v15
    dd 0x36141cff, 0xffff0000    ; 01730: v_and_b32_e32 v10, 0xffff0000, v14
    dd 0xcf555090, 0x000e0090, 0x0f000f0e    ; 01738: v_dual_lshrrev_b32 v14, 16, v14 :: v_dual_lshrrev_b32 v15, 16, v15
    dd 0xbe8200ff, 0xffff0000    ; 01744: s_mov_b32 s2, 0xffff0000
    dd 0xbf870199    ; 0174c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf11212a, 0x00030002, 0x2a403403    ; 01750: v_dual_add_f32 v3, v42, v3 :: v_dual_bitop2_b32 v42, s2, v52 bitop3:0x40
    dd 0xcc284034, 0x1a021518    ; 0175c: v_pk_mul_f32 v[52:53], v[24:25], v[10:11]
    dd 0xd610000b, 0x02052116    ; 01764: v_bfe_u32 v11, v22, 16, 1
    dd 0x38141f2b    ; 0176c: v_or_b32_e32 v10, v43, v15
    dd 0xbf870224    ; 01770: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_4)
    dd 0xcf11214c, 0x0003012a, 0x0e540e03    ; 01774: v_dual_add_f32 v3, v76, v3 :: v_dual_bitop2_b32 v14, v42, v14 bitop3:0x54
    dd 0xcc28402a, 0x1a025518    ; 01780: v_pk_mul_f32 v[42:43], v[24:25], v[42:43]
    dd 0xd655000b, 0x03fe1716, 0x00007fff    ; 01788: v_add3_u32 v11, v22, v11, 0x7fff
    dd 0xd655000f, 0x03fe8517, 0x00007fff    ; 01794: v_add3_u32 v15, v23, v66, 0x7fff
    dd 0xbf870004    ; 017a0: s_delay_alu instid0(VALU_DEP_4)
    dd 0x0606074d    ; 017a4: v_add_f32_e32 v3, v77, v3
    dd 0xcc294016, 0x1a027d2e    ; 017a8: v_pk_add_f32 v[22:23], v[46:47], v[62:63]
    dd 0xd610003e, 0x0205212c    ; 017b0: v_bfe_u32 v62, v44, 16, 1
    dd 0x365c16ff, 0xffff0000    ; 017b8: v_and_b32_e32 v46, 0xffff0000, v11
    dd 0x365e1eff, 0xffff0000    ; 017c0: v_and_b32_e32 v47, 0xffff0000, v15
    dd 0x06840744    ; 017c8: v_add_f32_e32 v66, v68, v3
    dd 0x32881690    ; 017cc: v_lshrrev_b32_e32 v68, 16, v11
    dd 0xcc3d184c, 0x9a02170b    ; 017d0: v_fma_mix_f32_bf16 v76, v11, v11, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32161e90    ; 017d8: v_lshrrev_b32_e32 v11, 16, v15
    dd 0xcc3d184d, 0x9a021f0f    ; 017dc: v_fma_mix_f32_bf16 v77, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc28402e, 0x1a025d18    ; 017e4: v_pk_mul_f32 v[46:47], v[24:25], v[46:47]
    dd 0xd6100003, 0x02052117    ; 017ec: v_bfe_u32 v3, v23, 16, 1
    dd 0xd610000f, 0x02052116    ; 017f4: v_bfe_u32 v15, v22, 16, 1
    dd 0xd655003e, 0x03fe7d2c, 0x00007fff    ; 017fc: v_add3_u32 v62, v44, v62, 0x7fff
    dd 0xd655002d, 0x03fe0f2d, 0x00007fff    ; 01808: v_add3_u32 v45, v45, v7, 0x7fff
    dd 0x7e580340    ; 01814: v_mov_b32_e32 v44, v64
    dd 0xd6550040, 0x03fe0717, 0x00007fff    ; 01818: v_add3_u32 v64, v23, v3, 0x7fff
    dd 0xd655000f, 0x03fe1f16, 0x00007fff    ; 01824: v_add3_u32 v15, v22, v15, 0x7fff
    dd 0x362c7cff, 0xffff0000    ; 01830: v_and_b32_e32 v22, 0xffff0000, v62
    dd 0x362e5aff, 0xffff0000    ; 01838: v_and_b32_e32 v23, 0xffff0000, v45
    dd 0xcc3d1803, 0x9a027d3e    ; 01840: v_fma_mix_f32_bf16 v3, v62, v62, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x367e80ff, 0xffff0000    ; 01848: v_and_b32_e32 v63, 0xffff0000, v64
    dd 0x367c1eff, 0xffff0000    ; 01850: v_and_b32_e32 v62, 0xffff0000, v15
    dd 0x380e7716    ; 01858: v_or_b32_e32 v7, v22, v59
    dd 0xcc3d183b, 0x9a025b2d    ; 0185c: v_fma_mix_f32_bf16 v59, v45, v45, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcf112148, 0x00030117, 0x0354492d    ; 01864: v_dual_add_f32 v45, v72, v3 :: v_dual_bitop2_b32 v3, v23, v73 bitop3:0x54
    dd 0xcc3d1848, 0x9a021f0f    ; 01870: v_fma_mix_f32_bf16 v72, v15, v15, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x381e893e    ; 01878: v_or_b32_e32 v15, v62, v68
    dd 0xcc3d1844, 0x9a028140    ; 0187c: v_fma_mix_f32_bf16 v68, v64, v64, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbf8701b4    ; 01884: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_2) | instid1(VALU_DEP_3)
    dd 0xcf11214a, 0x002d013f, 0x0b540b40    ; 01888: v_dual_add_f32 v64, v74, v45 :: v_dual_bitop2_b32 v11, v63, v11 bitop3:0x54
    dd 0xcc28403e, 0x1a027d18    ; 01894: v_pk_mul_f32 v[62:63], v[24:25], v[62:63]
    dd 0xcc284016, 0x1a022d1c    ; 0189c: v_pk_mul_f32 v[22:23], v[28:29], v[22:23]
    dd 0xcf204132, 0x0000013b, 0x3b00402d    ; 018a4: v_dual_mov_b32 v45, v50 :: v_dual_add_f32 v59, v59, v64
    dd 0xcf208141, 0x00000134, 0x40000032    ; 018b0: v_dual_mov_b32 v50, v65 :: v_dual_mov_b32 v64, v52
    dd 0xca10012e, 0x412e0135    ; 018bc: v_dual_mov_b32 v65, v46 :: v_dual_mov_b32 v46, v53
    dd 0xbf870193    ; 018c4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x0668774c    ; 018c8: v_add_f32_e32 v52, v76, v59
    dd 0xcc29402c, 0x1a02652c    ; 018cc: v_pk_add_f32 v[44:45], v[44:45], v[50:51]
    dd 0xca100130, 0x32320116    ; 018d4: v_dual_mov_b32 v50, v48 :: v_dual_mov_b32 v51, v22
    dd 0xbf870193    ; 018dc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xca080131, 0x16306948    ; 018e0: v_dual_mov_b32 v22, v49 :: v_dual_add_f32 v49, v72, v52
    dd 0xcc29402c, 0x1a025940    ; 018e8: v_pk_add_f32 v[44:45], v[64:65], v[44:45]
    dd 0x7e60032a    ; 018f0: v_mov_b32_e32 v48, v42
    dd 0xbf88ef9f    ; 018f4: s_wait_alu depctr_va_vdst(14)
    dd 0xd8340000, 0x0000424b    ; 018f8: ds_store_b32 v75, v66
    dd 0xcc294016, 0x1a022d32    ; 01900: v_pk_add_f32 v[22:23], v[50:51], v[22:23]
    dd 0x0654634d    ; 01908: v_add_f32_e32 v42, v77, v49
    dd 0xcc29402c, 0x1a02592e    ; 0190c: v_pk_add_f32 v[44:45], v[46:47], v[44:45]
    dd 0x7e62033e    ; 01914: v_mov_b32_e32 v49, v62
    dd 0x8c008400    ; 01918: s_or_b32 s0, s0, 4
    dd 0x7e7c032b    ; 0191c: v_mov_b32_e32 v62, v43
    dd 0xd60b003b, 0x00014943    ; 01920: v_mad_u32_u24 v59, v67, 36, s0
    dd 0x32565a90    ; 01928: v_lshrrev_b32_e32 v43, 16, v45
    dd 0xcc294016, 0x1a022d30    ; 0192c: v_pk_add_f32 v[22:23], v[48:49], v[22:23]
    dd 0xc92a5544, 0x2f2e5890    ; 01934: v_dual_add_f32 v47, v68, v42 :: v_dual_lshrrev_b32 v46, 16, v44
    dd 0xbf870193    ; 0193c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36545681    ; 01940: v_and_b32_e32 v42, 1, v43
    dd 0xcc294016, 0x1a022d3e    ; 01944: v_pk_add_f32 v[22:23], v[62:63], v[22:23]
    dd 0xbf870193    ; 0194c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36565c81    ; 01950: v_and_b32_e32 v43, 1, v46
    dd 0xd655002d, 0x03fe552d, 0x00007fff    ; 01954: v_add3_u32 v45, v45, v42, 0x7fff
    dd 0xbf870193    ; 01960: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf555090, 0x00170090, 0x2e00162a    ; 01964: v_dual_lshrrev_b32 v42, 16, v23 :: v_dual_lshrrev_b32 v46, 16, v22
    dd 0xd655002c, 0x03fe572c, 0x00007fff    ; 01970: v_add3_u32 v44, v44, v43, 0x7fff
    dd 0xbf870193    ; 0197c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36565aff, 0xffff0000    ; 01980: v_and_b32_e32 v43, 0xffff0000, v45
    dd 0x36605481    ; 01988: v_and_b32_e32 v48, 1, v42
    dd 0xbf870214    ; 0198c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x365c5c81    ; 01990: v_and_b32_e32 v46, 1, v46
    dd 0x365458ff, 0xffff0000    ; 01994: v_and_b32_e32 v42, 0xffff0000, v44
    dd 0xcf555090, 0x002d0090, 0x32002c31    ; 0199c: v_dual_lshrrev_b32 v49, 16, v45 :: v_dual_lshrrev_b32 v50, 16, v44
    dd 0xbf870214    ; 019a8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd6550017, 0x03fe6117, 0x00007fff    ; 019ac: v_add3_u32 v23, v23, v48, 0x7fff
    dd 0xd6550016, 0x03fe5d16, 0x00007fff    ; 019b8: v_add3_u32 v22, v22, v46, 0x7fff
    dd 0xbf870194    ; 019c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28402a, 0x1a02552a    ; 019c8: v_pk_mul_f32 v[42:43], v[42:43], v[42:43]
    dd 0x365a2eff, 0xffff0000    ; 019d0: v_and_b32_e32 v45, 0xffff0000, v23
    dd 0xbf870113    ; 019d8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36582cff, 0xffff0000    ; 019dc: v_and_b32_e32 v44, 0xffff0000, v22
    dd 0x382e632d    ; 019e4: v_or_b32_e32 v23, v45, v49
    dd 0xbf8700a2    ; 019e8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x382c652c    ; 019ec: v_or_b32_e32 v22, v44, v50
    dd 0xcc28402c, 0x1a02592c    ; 019f0: v_pk_mul_f32 v[44:45], v[44:45], v[44:45]
    dd 0xcc29402a, 0x1a02592a    ; 019f8: v_pk_add_f32 v[42:43], v[42:43], v[44:45]
    dd 0xbf880f9f    ; 01a00: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00002a3b    ; 01a04: ds_store_b32 v59, v42
    dd 0xd8340024, 0x00002f4b    ; 01a0c: ds_store_b32 v75, v47 offset:36
    dd 0xd8340024, 0x00002b3b    ; 01a14: ds_store_b32 v59, v43 offset:36
    dd 0xbf88ff83    ; 01a1c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610002b, 0x02052145    ; 01a20: v_bfe_u32 v43, v69, 16, 1
    dd 0xd610002d, 0x02052156    ; 01a28: v_bfe_u32 v45, v86, 16, 1
    dd 0x30543c90    ; 01a30: v_lshlrev_b32_e32 v42, 16, v30
    dd 0x30583490    ; 01a34: v_lshlrev_b32_e32 v44, 16, v26
    dd 0xcf451090, 0x00220090, 0x3000102e    ; 01a38: v_dual_lshlrev_b32 v46, 16, v34 :: v_dual_lshlrev_b32 v48, 16, v16
    dd 0x363c3cff, 0xffff0000    ; 01a44: v_and_b32_e32 v30, 0xffff0000, v30
    dd 0x363434ff, 0xffff0000    ; 01a4c: v_and_b32_e32 v26, 0xffff0000, v26
    dd 0x364444ff, 0xffff0000    ; 01a54: v_and_b32_e32 v34, 0xffff0000, v34
    dd 0x362020ff, 0xffff0000    ; 01a5c: v_and_b32_e32 v16, 0xffff0000, v16
    dd 0xd6100033, 0x0205215c    ; 01a64: v_bfe_u32 v51, v92, 16, 1
    dd 0xd6100035, 0x0205215d    ; 01a6c: v_bfe_u32 v53, v93, 16, 1
    dd 0x30643e90    ; 01a74: v_lshlrev_b32_e32 v50, 16, v31
    dd 0x30683690    ; 01a78: v_lshlrev_b32_e32 v52, 16, v27
    dd 0xcf451090, 0x00230090, 0x4000113e    ; 01a7c: v_dual_lshlrev_b32 v62, 16, v35 :: v_dual_lshlrev_b32 v64, 16, v17
    dd 0x36843eff, 0xffff0000    ; 01a88: v_and_b32_e32 v66, 0xffff0000, v31
    dd 0x368836ff, 0xffff0000    ; 01a90: v_and_b32_e32 v68, 0xffff0000, v27
    dd 0x369046ff, 0xffff0000    ; 01a98: v_and_b32_e32 v72, 0xffff0000, v35
    dd 0x369422ff, 0xffff0000    ; 01aa0: v_and_b32_e32 v74, 0xffff0000, v17
    dd 0xd6550043, 0x03fe5745, 0x00007fff    ; 01aa8: v_add3_u32 v67, v69, v43, 0x7fff
    dd 0xd6550045, 0x03fe5b56, 0x00007fff    ; 01ab4: v_add3_u32 v69, v86, v45, 0x7fff
    dd 0xcc28404c, 0x0a026104    ; 01ac0: v_pk_mul_f32 v[76:77], v[4:5], v[48:49] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a026124    ; 01ac8: v_pk_mul_f32 v[48:49], v[36:37], v[48:49] op_sel_hi:[1,0]
    dd 0xcc28404e, 0x0a025d08    ; 01ad0: v_pk_mul_f32 v[78:79], v[8:9], v[46:47] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a025d26    ; 01ad8: v_pk_mul_f32 v[46:47], v[38:39], v[46:47] op_sel_hi:[1,0]
    dd 0xcc284050, 0x0a02590c    ; 01ae0: v_pk_mul_f32 v[80:81], v[12:13], v[44:45] op_sel_hi:[1,0]
    dd 0xcc28402c, 0x0a025920    ; 01ae8: v_pk_mul_f32 v[44:45], v[32:33], v[44:45] op_sel_hi:[1,0]
    dd 0xcc284052, 0x0a025536    ; 01af0: v_pk_mul_f32 v[82:83], v[54:55], v[42:43] op_sel_hi:[1,0]
    dd 0xcc28402a, 0x0a02553c    ; 01af8: v_pk_mul_f32 v[42:43], v[60:61], v[42:43] op_sel_hi:[1,0]
    dd 0xcc284054, 0x0a022124    ; 01b00: v_pk_mul_f32 v[84:85], v[36:37], v[16:17] op_sel_hi:[1,0]
    dd 0xcc284010, 0x0a022104    ; 01b08: v_pk_mul_f32 v[16:17], v[4:5], v[16:17] op_sel_hi:[1,0]
    dd 0xcc284056, 0x0a024526    ; 01b10: v_pk_mul_f32 v[86:87], v[38:39], v[34:35] op_sel_hi:[1,0]
    dd 0xcc284022, 0x0a024508    ; 01b18: v_pk_mul_f32 v[34:35], v[8:9], v[34:35] op_sel_hi:[1,0]
    dd 0xcc284058, 0x0a02350c    ; 01b20: v_pk_mul_f32 v[88:89], v[12:13], v[26:27] op_sel_hi:[1,0]
    dd 0xcc28401a, 0x0a023520    ; 01b28: v_pk_mul_f32 v[26:27], v[32:33], v[26:27] op_sel_hi:[1,0]
    dd 0xcc28405a, 0x0a023d3c    ; 01b30: v_pk_mul_f32 v[90:91], v[60:61], v[30:31] op_sel_hi:[1,0]
    dd 0xcc28401e, 0x0a023d36    ; 01b38: v_pk_mul_f32 v[30:31], v[54:55], v[30:31] op_sel_hi:[1,0]
    dd 0xd6550049, 0x03fe675c, 0x00007fff    ; 01b40: v_add3_u32 v73, v92, v51, 0x7fff
    dd 0xd6550064, 0x03fe6b5d, 0x00007fff    ; 01b4c: v_add3_u32 v100, v93, v53, 0x7fff
    dd 0xcc28405c, 0x0a028104    ; 01b58: v_pk_mul_f32 v[92:93], v[4:5], v[64:65] op_sel_hi:[1,0]
    dd 0xcc284040, 0x0a028124    ; 01b60: v_pk_mul_f32 v[64:65], v[36:37], v[64:65] op_sel_hi:[1,0]
    dd 0xcc28405e, 0x0a027d08    ; 01b68: v_pk_mul_f32 v[94:95], v[8:9], v[62:63] op_sel_hi:[1,0]
    dd 0xcc28403e, 0x0a027d26    ; 01b70: v_pk_mul_f32 v[62:63], v[38:39], v[62:63] op_sel_hi:[1,0]
    dd 0xcc284060, 0x0a02690c    ; 01b78: v_pk_mul_f32 v[96:97], v[12:13], v[52:53] op_sel_hi:[1,0]
    dd 0xcc284034, 0x0a026920    ; 01b80: v_pk_mul_f32 v[52:53], v[32:33], v[52:53] op_sel_hi:[1,0]
    dd 0xcc284062, 0x0a026536    ; 01b88: v_pk_mul_f32 v[98:99], v[54:55], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284032, 0x0a02653c    ; 01b90: v_pk_mul_f32 v[50:51], v[60:61], v[50:51] op_sel_hi:[1,0]
    dd 0xcc284024, 0x0a029524    ; 01b98: v_pk_mul_f32 v[36:37], v[36:37], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284004, 0x0a029504    ; 01ba0: v_pk_mul_f32 v[4:5], v[4:5], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284026, 0x0a029126    ; 01ba8: v_pk_mul_f32 v[38:39], v[38:39], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284008, 0x0a029108    ; 01bb0: v_pk_mul_f32 v[8:9], v[8:9], v[72:73] op_sel_hi:[1,0]
    dd 0xcc28400c, 0x0a02890c    ; 01bb8: v_pk_mul_f32 v[12:13], v[12:13], v[68:69] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a028920    ; 01bc0: v_pk_mul_f32 v[32:33], v[32:33], v[68:69] op_sel_hi:[1,0]
    dd 0xcc28403c, 0x0a02853c    ; 01bc8: v_pk_mul_f32 v[60:61], v[60:61], v[66:67] op_sel_hi:[1,0]
    dd 0xcc284036, 0x0a028536    ; 01bd0: v_pk_mul_f32 v[54:55], v[54:55], v[66:67] op_sel_hi:[1,0]
    dd 0x368486ff, 0xffff0000    ; 01bd8: v_and_b32_e32 v66, 0xffff0000, v67
    dd 0xcc29402e, 0x1a025d30    ; 01be0: v_pk_add_f32 v[46:47], v[48:49], v[46:47]
    dd 0xcc294030, 0x1a029d4c    ; 01be8: v_pk_add_f32 v[48:49], v[76:77], v[78:79]
    dd 0x36888aff, 0xffff0000    ; 01bf0: v_and_b32_e32 v68, 0xffff0000, v69
    dd 0xcc294010, 0x1a024510    ; 01bf8: v_pk_add_f32 v[16:17], v[16:17], v[34:35]
    dd 0xcc294022, 0x1a02ad54    ; 01c00: v_pk_add_f32 v[34:35], v[84:85], v[86:87]
    dd 0x369092ff, 0xffff0000    ; 01c08: v_and_b32_e32 v72, 0xffff0000, v73
    dd 0xcc29403e, 0x1a027d40    ; 01c10: v_pk_add_f32 v[62:63], v[64:65], v[62:63]
    dd 0xcc294040, 0x1a02bd5c    ; 01c18: v_pk_add_f32 v[64:65], v[92:93], v[94:95]
    dd 0x3694c8ff, 0xffff0000    ; 01c20: v_and_b32_e32 v74, 0xffff0000, v100
    dd 0xcc294004, 0x1a021104    ; 01c28: v_pk_add_f32 v[4:5], v[4:5], v[8:9]
    dd 0xcc294008, 0x1a024d24    ; 01c30: v_pk_add_f32 v[8:9], v[36:37], v[38:39]
    dd 0xcc294024, 0x1a026150    ; 01c38: v_pk_add_f32 v[36:37], v[80:81], v[48:49]
    dd 0xcc294026, 0x1a025d2c    ; 01c40: v_pk_add_f32 v[38:39], v[44:45], v[46:47]
    dd 0xcc28402c, 0x0a028528    ; 01c48: v_pk_mul_f32 v[44:45], v[40:41], v[66:67] op_sel_hi:[1,0]
    dd 0xcc28402e, 0x0a028546    ; 01c50: v_pk_mul_f32 v[46:47], v[70:71], v[66:67] op_sel_hi:[1,0]
    dd 0xcc29401a, 0x1a02451a    ; 01c58: v_pk_add_f32 v[26:27], v[26:27], v[34:35]
    dd 0xcc294010, 0x1a022158    ; 01c60: v_pk_add_f32 v[16:17], v[88:89], v[16:17]
    dd 0xcc284022, 0x0a028946    ; 01c68: v_pk_mul_f32 v[34:35], v[70:71], v[68:69] op_sel_hi:[1,0]
    dd 0xcc284030, 0x0a028928    ; 01c70: v_pk_mul_f32 v[48:49], v[40:41], v[68:69] op_sel_hi:[1,0]
    dd 0xcc294040, 0x1a028160    ; 01c78: v_pk_add_f32 v[64:65], v[96:97], v[64:65]
    dd 0xcc294034, 0x1a027d34    ; 01c80: v_pk_add_f32 v[52:53], v[52:53], v[62:63]
    dd 0xcc28403e, 0x0a029128    ; 01c88: v_pk_mul_f32 v[62:63], v[40:41], v[72:73] op_sel_hi:[1,0]
    dd 0xcc284042, 0x0a029146    ; 01c90: v_pk_mul_f32 v[66:67], v[70:71], v[72:73] op_sel_hi:[1,0]
    dd 0xcc294008, 0x1a021120    ; 01c98: v_pk_add_f32 v[8:9], v[32:33], v[8:9]
    dd 0xcc294004, 0x1a02090c    ; 01ca0: v_pk_add_f32 v[4:5], v[12:13], v[4:5]
    dd 0xcc28400c, 0x0a029546    ; 01ca8: v_pk_mul_f32 v[12:13], v[70:71], v[74:75] op_sel_hi:[1,0]
    dd 0xcc284020, 0x0a029528    ; 01cb0: v_pk_mul_f32 v[32:33], v[40:41], v[74:75] op_sel_hi:[1,0]
    dd 0xcc294026, 0x1a024d2a    ; 01cb8: v_pk_add_f32 v[38:39], v[42:43], v[38:39]
    dd 0xcc294024, 0x1a024952    ; 01cc0: v_pk_add_f32 v[36:37], v[82:83], v[36:37]
    dd 0xcc294010, 0x1a02211e    ; 01cc8: v_pk_add_f32 v[16:17], v[30:31], v[16:17]
    dd 0xcc29401a, 0x1a02355a    ; 01cd0: v_pk_add_f32 v[26:27], v[90:91], v[26:27]
    dd 0xcc29401e, 0x1a026932    ; 01cd8: v_pk_add_f32 v[30:31], v[50:51], v[52:53]
    dd 0xcc294028, 0x1a028162    ; 01ce0: v_pk_add_f32 v[40:41], v[98:99], v[64:65]
    dd 0xcc294004, 0x1a020936    ; 01ce8: v_pk_add_f32 v[4:5], v[54:55], v[4:5]
    dd 0xcc294008, 0x1a02113c    ; 01cf0: v_pk_add_f32 v[8:9], v[60:61], v[8:9]
    dd 0xcc294024, 0x1a025d24    ; 01cf8: v_pk_add_f32 v[36:37], v[36:37], v[46:47]
    dd 0xcc294026, 0x1a025926    ; 01d00: v_pk_add_f32 v[38:39], v[38:39], v[44:45]
    dd 0xcc29401a, 0x1a02611a    ; 01d08: v_pk_add_f32 v[26:27], v[26:27], v[48:49]
    dd 0xcc294010, 0x1a024510    ; 01d10: v_pk_add_f32 v[16:17], v[16:17], v[34:35]
    dd 0xcc294022, 0x1a028528    ; 01d18: v_pk_add_f32 v[34:35], v[40:41], v[66:67]
    dd 0xcc29401e, 0x1a027d1e    ; 01d20: v_pk_add_f32 v[30:31], v[30:31], v[62:63]
    dd 0xcc294008, 0x1a024108    ; 01d28: v_pk_add_f32 v[8:9], v[8:9], v[32:33]
    dd 0xcc294004, 0x1a021904    ; 01d30: v_pk_add_f32 v[4:5], v[4:5], v[12:13]
    dd 0xd610000c, 0x02052126    ; 01d38: v_bfe_u32 v12, v38, 16, 1
    dd 0xd610000d, 0x02052127    ; 01d40: v_bfe_u32 v13, v39, 16, 1
    dd 0xd6100020, 0x02052125    ; 01d48: v_bfe_u32 v32, v37, 16, 1
    dd 0xd6100021, 0x02052124    ; 01d50: v_bfe_u32 v33, v36, 16, 1
    dd 0xd6100028, 0x02052111    ; 01d58: v_bfe_u32 v40, v17, 16, 1
    dd 0xd6100029, 0x02052110    ; 01d60: v_bfe_u32 v41, v16, 16, 1
    dd 0xd610002a, 0x0205211b    ; 01d68: v_bfe_u32 v42, v27, 16, 1
    dd 0xd610002b, 0x0205211a    ; 01d70: v_bfe_u32 v43, v26, 16, 1
    dd 0xd610002c, 0x0205211e    ; 01d78: v_bfe_u32 v44, v30, 16, 1
    dd 0xd610002d, 0x0205211f    ; 01d80: v_bfe_u32 v45, v31, 16, 1
    dd 0xd610002e, 0x02052123    ; 01d88: v_bfe_u32 v46, v35, 16, 1
    dd 0xd610002f, 0x02052122    ; 01d90: v_bfe_u32 v47, v34, 16, 1
    dd 0xd6100030, 0x02052105    ; 01d98: v_bfe_u32 v48, v5, 16, 1
    dd 0xd6100031, 0x02052104    ; 01da0: v_bfe_u32 v49, v4, 16, 1
    dd 0xd6100032, 0x02052109    ; 01da8: v_bfe_u32 v50, v9, 16, 1
    dd 0xd6100033, 0x02052108    ; 01db0: v_bfe_u32 v51, v8, 16, 1
    dd 0xd6550021, 0x03fe4324, 0x00007fff    ; 01db8: v_add3_u32 v33, v36, v33, 0x7fff
    dd 0xd6550020, 0x03fe4125, 0x00007fff    ; 01dc4: v_add3_u32 v32, v37, v32, 0x7fff
    dd 0xd655000d, 0x03fe1b27, 0x00007fff    ; 01dd0: v_add3_u32 v13, v39, v13, 0x7fff
    dd 0xd655000c, 0x03fe1926, 0x00007fff    ; 01ddc: v_add3_u32 v12, v38, v12, 0x7fff
    dd 0xd6550024, 0x03fe571a, 0x00007fff    ; 01de8: v_add3_u32 v36, v26, v43, 0x7fff
    dd 0xd6550025, 0x03fe551b, 0x00007fff    ; 01df4: v_add3_u32 v37, v27, v42, 0x7fff
    dd 0xd6550010, 0x03fe5310, 0x00007fff    ; 01e00: v_add3_u32 v16, v16, v41, 0x7fff
    dd 0xd6550011, 0x03fe5111, 0x00007fff    ; 01e0c: v_add3_u32 v17, v17, v40, 0x7fff
    dd 0xd6550026, 0x03fe5f22, 0x00007fff    ; 01e18: v_add3_u32 v38, v34, v47, 0x7fff
    dd 0xd6550027, 0x03fe5d23, 0x00007fff    ; 01e24: v_add3_u32 v39, v35, v46, 0x7fff
    dd 0xd6550028, 0x03fe5b1f, 0x00007fff    ; 01e30: v_add3_u32 v40, v31, v45, 0x7fff
    dd 0xd6550029, 0x03fe591e, 0x00007fff    ; 01e3c: v_add3_u32 v41, v30, v44, 0x7fff
    dd 0xd655002a, 0x03fe6708, 0x00007fff    ; 01e48: v_add3_u32 v42, v8, v51, 0x7fff
    dd 0xd655002b, 0x03fe6509, 0x00007fff    ; 01e54: v_add3_u32 v43, v9, v50, 0x7fff
    dd 0xd655002c, 0x03fe6304, 0x00007fff    ; 01e60: v_add3_u32 v44, v4, v49, 0x7fff
    dd 0xd655002d, 0x03fe6105, 0x00007fff    ; 01e6c: v_add3_u32 v45, v5, v48, 0x7fff
    dd 0xbe8000ff, 0xffff0000    ; 01e78: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01e80: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x000c0000, 0x05400d2e    ; 01e84: v_dual_lshrrev_b32 v46, 16, v12 :: v_dual_bitop2_b32 v5, s0, v13 bitop3:0x40
    dd 0x360818ff, 0xffff0000    ; 01e90: v_and_b32_e32 v4, 0xffff0000, v12
    dd 0x361240ff, 0xffff0000    ; 01e98: v_and_b32_e32 v9, 0xffff0000, v32
    dd 0x361042ff, 0xffff0000    ; 01ea0: v_and_b32_e32 v8, 0xffff0000, v33
    dd 0xcc3d180c, 0x9a02190c    ; 01ea8: v_fma_mix_f32_bf16 v12, v12, v12, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x325e1a90    ; 01eb0: v_lshrrev_b32_e32 v47, 16, v13
    dd 0xcc3d1830, 0x9a021b0d    ; 01eb4: v_fma_mix_f32_bf16 v48, v13, v13, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x321a4290    ; 01ebc: v_lshrrev_b32_e32 v13, 16, v33
    dd 0xcc3d1831, 0x9a024321    ; 01ec0: v_fma_mix_f32_bf16 v49, v33, v33, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32644090    ; 01ec8: v_lshrrev_b32_e32 v50, 16, v32
    dd 0xcc3d1833, 0x9a024120    ; 01ecc: v_fma_mix_f32_bf16 v51, v32, v32, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x363622ff, 0xffff0000    ; 01ed4: v_and_b32_e32 v27, 0xffff0000, v17
    dd 0x363420ff, 0xffff0000    ; 01edc: v_and_b32_e32 v26, 0xffff0000, v16
    dd 0x363e4aff, 0xffff0000    ; 01ee4: v_and_b32_e32 v31, 0xffff0000, v37
    dd 0x363c48ff, 0xffff0000    ; 01eec: v_and_b32_e32 v30, 0xffff0000, v36
    dd 0xcc3d1834, 0x9a024924    ; 01ef4: v_fma_mix_f32_bf16 v52, v36, v36, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1835, 0x9a024b25    ; 01efc: v_fma_mix_f32_bf16 v53, v37, v37, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1836, 0x9a022110    ; 01f04: v_fma_mix_f32_bf16 v54, v16, v16, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1837, 0x9a022311    ; 01f0c: v_fma_mix_f32_bf16 v55, v17, v17, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xbe8000ff, 0xffff0000    ; 01f14: s_mov_b32 s0, 0xffff0000
    dd 0xbf870009    ; 01f1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf552090, 0x00290000, 0x21402811    ; 01f20: v_dual_lshrrev_b32 v17, 16, v41 :: v_dual_bitop2_b32 v33, s0, v40 bitop3:0x40
    dd 0x364052ff, 0xffff0000    ; 01f2c: v_and_b32_e32 v32, 0xffff0000, v41
    dd 0x36464eff, 0xffff0000    ; 01f34: v_and_b32_e32 v35, 0xffff0000, v39
    dd 0x36444cff, 0xffff0000    ; 01f3c: v_and_b32_e32 v34, 0xffff0000, v38
    dd 0xcc3d183c, 0x9a025329    ; 01f44: v_fma_mix_f32_bf16 v60, v41, v41, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x327a5090    ; 01f4c: v_lshrrev_b32_e32 v61, 16, v40
    dd 0xcc3d183e, 0x9a025128    ; 01f50: v_fma_mix_f32_bf16 v62, v40, v40, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x327e4c90    ; 01f58: v_lshrrev_b32_e32 v63, 16, v38
    dd 0xcc3d1840, 0x9a024d26    ; 01f5c: v_fma_mix_f32_bf16 v64, v38, v38, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x32824e90    ; 01f64: v_lshrrev_b32_e32 v65, 16, v39
    dd 0xcc3d1842, 0x9a024f27    ; 01f68: v_fma_mix_f32_bf16 v66, v39, v39, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0x364a5aff, 0xffff0000    ; 01f70: v_and_b32_e32 v37, 0xffff0000, v45
    dd 0x364858ff, 0xffff0000    ; 01f78: v_and_b32_e32 v36, 0xffff0000, v44
    dd 0x364e56ff, 0xffff0000    ; 01f80: v_and_b32_e32 v39, 0xffff0000, v43
    dd 0x364c54ff, 0xffff0000    ; 01f88: v_and_b32_e32 v38, 0xffff0000, v42
    dd 0xcc3d1843, 0x9a02552a    ; 01f90: v_fma_mix_f32_bf16 v67, v42, v42, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1844, 0x9a02572b    ; 01f98: v_fma_mix_f32_bf16 v68, v43, v43, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182c, 0x9a02592c    ; 01fa0: v_fma_mix_f32_bf16 v44, v44, v44, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182d, 0x9a025b2d    ; 01fa8: v_fma_mix_f32_bf16 v45, v45, v45, neg(0) op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc284028, 0x1a021118    ; 01fb0: v_pk_mul_f32 v[40:41], v[24:25], v[8:9]
    dd 0xcc28402a, 0x1a02091c    ; 01fb8: v_pk_mul_f32 v[42:43], v[28:29], v[4:5]
    dd 0xcf11210c, 0x0034011e, 0x08542e34    ; 01fc0: v_dual_add_f32 v52, v12, v52 :: v_dual_bitop2_b32 v8, v30, v46 bitop3:0x54
    dd 0x38085f1f    ; 01fcc: v_or_b32_e32 v4, v31, v47
    dd 0x38201b1a    ; 01fd0: v_or_b32_e32 v16, v26, v13
    dd 0x3818651b    ; 01fd4: v_or_b32_e32 v12, v27, v50
    dd 0xcc28401a, 0x1a023518    ; 01fd8: v_pk_mul_f32 v[26:27], v[24:25], v[26:27]
    dd 0xcc28401e, 0x1a023d1c    ; 01fe0: v_pk_mul_f32 v[30:31], v[28:29], v[30:31]
    dd 0xcc284022, 0x1a024518    ; 01fe8: v_pk_mul_f32 v[34:35], v[24:25], v[34:35]
    dd 0xcc284020, 0x1a02411c    ; 01ff0: v_pk_mul_f32 v[32:33], v[28:29], v[32:33]
    dd 0xcf11213c, 0x00430126, 0x0954112e    ; 01ff8: v_dual_add_f32 v46, v60, v67 :: v_dual_bitop2_b32 v9, v38, v17 bitop3:0x54
    dd 0x380a7b27    ; 02004: v_or_b32_e32 v5, v39, v61
    dd 0x38227f24    ; 02008: v_or_b32_e32 v17, v36, v63
    dd 0x381a8325    ; 0200c: v_or_b32_e32 v13, v37, v65
    dd 0xcc284018, 0x1a024918    ; 02010: v_pk_mul_f32 v[24:25], v[24:25], v[36:37]
    dd 0xcc28401c, 0x1a024d1c    ; 02018: v_pk_mul_f32 v[28:29], v[28:29], v[38:39]
    dd 0xc9086930, 0x26265d3e    ; 02020: v_dual_add_f32 v38, v48, v52 :: v_dual_add_f32 v39, v62, v46
    dd 0xca10012a, 0x24240120    ; 02028: v_dual_mov_b32 v36, v42 :: v_dual_mov_b32 v37, v32
    dd 0xbf870192    ; 02030: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf20412b, 0x00000135, 0x2a002620    ; 02034: v_dual_mov_b32 v32, v43 :: v_dual_add_f32 v42, v53, v38
    dd 0x06564f44    ; 02040: v_add_f32_e32 v43, v68, v39
    dd 0xca100128, 0x26260122    ; 02044: v_dual_mov_b32 v38, v40 :: v_dual_mov_b32 v39, v34
    dd 0xbf870193    ; 0204c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294020, 0x1a024124    ; 02050: v_pk_add_f32 v[32:33], v[36:37], v[32:33]
    dd 0xc9085531, 0x25285740    ; 02058: v_dual_add_f32 v37, v49, v42 :: v_dual_add_f32 v40, v64, v43
    dd 0xcf208129, 0x0000011e, 0x24000022    ; 02060: v_dual_mov_b32 v34, v41 :: v_dual_mov_b32 v36, v30
    dd 0xbf870193    ; 0206c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc294020, 0x1a024126    ; 02070: v_pk_add_f32 v[32:33], v[38:39], v[32:33]
    dd 0xc9084b36, 0x2626512c    ; 02078: v_dual_add_f32 v38, v54, v37 :: v_dual_add_f32 v39, v44, v40
    dd 0xca10011c, 0x251c011f    ; 02080: v_dual_mov_b32 v37, v28 :: v_dual_mov_b32 v28, v31
    dd 0xbf870193    ; 02088: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc29401e, 0x1a024122    ; 0208c: v_pk_add_f32 v[30:31], v[34:35], v[32:33]
    dd 0xc9084d33, 0x21224f42    ; 02094: v_dual_add_f32 v33, v51, v38 :: v_dual_add_f32 v34, v66, v39
    dd 0x7e40031a    ; 0209c: v_mov_b32_e32 v32, v26
    dd 0xbf870194    ; 020a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc29401c, 0x1a023924    ; 020a4: v_pk_add_f32 v[28:29], v[36:37], v[28:29]
    dd 0xc92a4337, 0x231a3e90    ; 020ac: v_dual_add_f32 v35, v55, v33 :: v_dual_lshrrev_b32 v26, 16, v31
    dd 0xbf8701a4    ; 020b4: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_1) | instid1(VALU_DEP_3)
    dd 0x0644452d    ; 020b8: v_add_f32_e32 v34, v45, v34
    dd 0xca2a0118, 0x21243c90    ; 020bc: v_dual_mov_b32 v33, v24 :: v_dual_lshrrev_b32 v36, 16, v30
    dd 0x364a3481    ; 020c4: v_and_b32_e32 v37, 1, v26
    dd 0xbf883f9f    ; 020c8: s_wait_alu depctr_va_vdst(3)
    dd 0xd8340048, 0x0000234b    ; 020cc: ds_store_b32 v75, v35 offset:72
    dd 0xbf88ff83    ; 020d4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf21211b, 0x00000081, 0x23402418    ; 020d8: v_dual_mov_b32 v24, v27 :: v_dual_bitop2_b32 v35, 1, v36 bitop3:0x40
    dd 0xcc29401a, 0x1a023920    ; 020e4: v_pk_add_f32 v[26:27], v[32:33], v[28:29]
    dd 0xd655001c, 0x03fe4b1f, 0x00007fff    ; 020ec: v_add3_u32 v28, v31, v37, 0x7fff
    dd 0xbf870193    ; 020f8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd655001d, 0x03fe471e, 0x00007fff    ; 020fc: v_add3_u32 v29, v30, v35, 0x7fff
    dd 0xcc294018, 0x1a023518    ; 02108: v_pk_add_f32 v[24:25], v[24:25], v[26:27]
    dd 0xbe8000ff, 0xffff0000    ; 02110: s_mov_b32 s0, 0xffff0000
    dd 0xbf870483    ; 02118: s_delay_alu instid0(VALU_DEP_3) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x001c0000, 0x1b401c1e    ; 0211c: v_dual_lshrrev_b32 v30, 16, v28 :: v_dual_bitop2_b32 v27, s0, v28 bitop3:0x40
    dd 0xbf870193    ; 02128: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x36343aff, 0xffff0000    ; 0212c: v_and_b32_e32 v26, 0xffff0000, v29
    dd 0xcf555090, 0x00190090, 0x1f00181c    ; 02134: v_dual_lshrrev_b32 v28, 16, v25 :: v_dual_lshrrev_b32 v31, 16, v24
    dd 0x32403a90    ; 02140: v_lshrrev_b32_e32 v32, 16, v29
    dd 0xbf870193    ; 02144: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcc28401a, 0x1a02351a    ; 02148: v_pk_mul_f32 v[26:27], v[26:27], v[26:27]
    dd 0x36383881    ; 02150: v_and_b32_e32 v28, 1, v28
    dd 0xbf870114    ; 02154: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x363a3e81    ; 02158: v_and_b32_e32 v29, 1, v31
    dd 0xd6550019, 0x03fe3919, 0x00007fff    ; 0215c: v_add3_u32 v25, v25, v28, 0x7fff
    dd 0xbf870112    ; 02168: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550018, 0x03fe3b18, 0x00007fff    ; 0216c: v_add3_u32 v24, v24, v29, 0x7fff
    dd 0x363a32ff, 0xffff0000    ; 02178: v_and_b32_e32 v29, 0xffff0000, v25
    dd 0xbf870112    ; 02180: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x363830ff, 0xffff0000    ; 02184: v_and_b32_e32 v28, 0xffff0000, v24
    dd 0x38323d1d    ; 0218c: v_or_b32_e32 v25, v29, v30
    dd 0xbf8700a2    ; 02190: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x3830411c    ; 02194: v_or_b32_e32 v24, v28, v32
    dd 0xcc28401c, 0x1a02391c    ; 02198: v_pk_mul_f32 v[28:29], v[28:29], v[28:29]
    dd 0xcc29401a, 0x1a02391a    ; 021a0: v_pk_add_f32 v[26:27], v[26:27], v[28:29]
    dd 0xbf880f9f    ; 021a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340048, 0x00001a3b    ; 021ac: ds_store_b32 v59, v26 offset:72
    dd 0xa9823036    ; 021b4: s_add_nc_u64 s[2:3], s[54:55], s[48:49]
    dd 0xd834006c, 0x0000224b    ; 021b8: ds_store_b32 v75, v34 offset:108
    dd 0xd834006c, 0x00001b3b    ; 021c0: ds_store_b32 v59, v27 offset:108
    dd 0x84008128    ; 021c8: s_lshl_b32 s0, s40, 1
    dd 0xaa84ff1e, 0x00002800    ; 021cc: s_mul_u64 s[4:5], s[30:31], 0x2800
    dd 0xa9820002    ; 021d4: s_add_nc_u64 s[2:3], s[2:3], s[0:1]
    dd 0x30020281    ; 021d8: v_lshlrev_b32_e32 v1, 1, v1
    dd 0xbea30001    ; 021dc: s_mov_b32 s35, s1
    dd 0xbf870149    ; 021e0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xa9822202    ; 021e4: s_add_nc_u64 s[2:3], s[2:3], s[34:35]
    dd 0xa9840424    ; 021e8: s_add_nc_u64 s[4:5], s[36:37], s[4:5]
    dd 0xd7600006, 0x02010d6c    ; 021ec: v_readlane_b32 s6, v108, 6
    dd 0xd7600007, 0x02010f6c    ; 021f4: v_readlane_b32 s7, v108, 7
    dd 0xd6350001, 0x0405fe06, 0x00001020    ; 021fc: v_mad_u32 v1, s6, 0x1020, v1
    dd 0xbf850003    ; 02208: s_clause 0x3
    dd 0xee074002, 0x03000000, 0x0000003a    ; 0220c: global_store_b128 v58, v[6:9], s[2:3]
    dd 0xee074002, 0x01000000, 0x0028003a    ; 02218: global_store_b128 v58, v[2:5], s[2:3] offset:10240
    dd 0xee074002, 0x07000000, 0x0050003a    ; 02224: global_store_b128 v58, v[14:17], s[2:3] offset:20480
    dd 0xee074002, 0x05000000, 0x0078003a    ; 02230: global_store_b128 v58, v[10:13], s[2:3] offset:30720
    dd 0xa9800004    ; 0223c: s_add_nc_u64 s[0:1], s[4:5], s[0:1]
    dd 0xbf870009    ; 02240: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9802200    ; 02244: s_add_nc_u64 s[0:1], s[0:1], s[34:35]
    dd 0xbf880f9f    ; 02248: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c2400, 0x00000601    ; 0224c: ds_store_b128 v1, v[6:9] offset:9216
    dd 0xee074000, 0x0b000000, 0x0000003a    ; 02254: global_store_b128 v58, v[22:25], s[0:1]
    dd 0xdb7c2800, 0x00000201    ; 02260: ds_store_b128 v1, v[2:5] offset:10240
    dd 0xdb7c2c00, 0x00000e01    ; 02268: ds_store_b128 v1, v[14:17] offset:11264
    dd 0xdb7c3000, 0x00000a01    ; 02270: ds_store_b128 v1, v[10:13] offset:12288
    dd 0xbfc60000    ; 02278: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 0227c: s_barrier_signal -1
    dd 0xbf88ff83    ; 02280: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3636009f    ; 02284: v_and_b32_e32 v27, 31, v0
    dd 0x7c9800ff, 0x00000100    ; 02288: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0xbf870002    ; 02290: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0000, 0x02023688    ; 02294: v_cmp_gt_u32_e64 s0, 8, v27
    dd 0x8b01006a    ; 0229c: s_and_b32 s1, vcc_lo, s0
    dd 0xbf94ffff    ; 022a0: s_barrier_wait 0xffff
    dd 0xbe802001    ; 022a4: s_and_saveexec_b32 s0, s1
    dd 0xd760001e, 0x0201096c    ; 022a8: v_readlane_b32 s30, v108, 4
    dd 0xd760001f, 0x02010b6c    ; 022b0: v_readlane_b32 s31, v108, 5
    dd 0xd7600004, 0x0201016c    ; 022b8: v_readlane_b32 s4, v108, 0
    dd 0xd7600005, 0x0201036c    ; 022c0: v_readlane_b32 s5, v108, 1
    dd 0xd7600006, 0x0201056c    ; 022c8: v_readlane_b32 s6, v108, 2
    dd 0xd7600007, 0x0201076c    ; 022d0: v_readlane_b32 s7, v108, 3
    dd 0xbeb20006    ; 022d8: s_mov_b32 s50, s6
    dd 0xbeb00104    ; 022dc: s_mov_b64 s[48:49], s[4:5]
    dd 0xbfa50074    ; 022e0: s_cbranch_execz 116
    dd 0x360200ff, 0x000000e0    ; 022e4: v_and_b32_e32 v1, 0xe0, v0
    dd 0xcf452082, 0x001b009f, 0x0254001a    ; 022ec: v_dual_lshlrev_b32 v26, 2, v27 :: v_dual_bitop2_b32 v2, 31, v0 bitop3:0x54
    dd 0xbf870112    ; 022f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x160602a4    ; 022fc: v_mul_u32_u24_e32 v3, 36, v1
    dd 0xd60b0002, 0x04694902    ; 02300: v_mad_u32_u24 v2, v2, 36, v26
    dd 0xbfc00002    ; 02308: s_wait_loadcnt 0x2
    dd 0xbf870002    ; 0230c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3850071a    ; 02310: v_or_b32_e32 v40, v26, v3
    dd 0xbf881f9f    ; 02314: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x2a000002    ; 02318: ds_load_b32 v42, v2
    dd 0xbf880f83    ; 02320: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8dc0900, 0x02000028    ; 02324: ds_load_2addr_b32 v[2:3], v40 offset1:9
    dd 0xd8dc1b12, 0x04000028    ; 0232c: ds_load_2addr_b32 v[4:5], v40 offset0:18 offset1:27
    dd 0xd8dc2d24, 0x06000028    ; 02334: ds_load_2addr_b32 v[6:7], v40 offset0:36 offset1:45
    dd 0xd8dc3f36, 0x08000028    ; 0233c: ds_load_2addr_b32 v[8:9], v40 offset0:54 offset1:63
    dd 0xbfc00001    ; 02344: s_wait_loadcnt 0x1
    dd 0xd8dc5148, 0x0a000028    ; 02348: ds_load_2addr_b32 v[10:11], v40 offset0:72 offset1:81
    dd 0xd8dc635a, 0x0c000028    ; 02350: ds_load_2addr_b32 v[12:13], v40 offset0:90 offset1:99
    dd 0xd8dc756c, 0x0e000028    ; 02358: ds_load_2addr_b32 v[14:15], v40 offset0:108 offset1:117
    dd 0xd8dc877e, 0x10000028    ; 02360: ds_load_2addr_b32 v[16:17], v40 offset0:126 offset1:135
    dd 0xd8dc9990, 0x1c000028    ; 02368: ds_load_2addr_b32 v[28:29], v40 offset0:144 offset1:153
    dd 0xd8dcaba2, 0x1e000028    ; 02370: ds_load_2addr_b32 v[30:31], v40 offset0:162 offset1:171
    dd 0xbfc00000    ; 02378: s_wait_loadcnt 0x0
    dd 0xd8dcbdb4, 0x20000028    ; 0237c: ds_load_2addr_b32 v[32:33], v40 offset0:180 offset1:189
    dd 0xd8dccfc6, 0x22000028    ; 02384: ds_load_2addr_b32 v[34:35], v40 offset0:198 offset1:207
    dd 0xd8dce1d8, 0x24000028    ; 0238c: ds_load_2addr_b32 v[36:37], v40 offset0:216 offset1:225
    dd 0xd8dcf3ea, 0x26000028    ; 02394: ds_load_2addr_b32 v[38:39], v40 offset0:234 offset1:243
    dd 0xd8d80438, 0x2b000028    ; 0239c: ds_load_b32 v43, v40 offset:1080
    dd 0xbf88ff83    ; 023a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a5050ff, 0x00000200    ; 023a8: v_add_nc_u32_e32 v40, 0x200, v40
    dd 0xbf880f9f    ; 023b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc857c, 0x28000028    ; 023b4: ds_load_2addr_b32 v[40:41], v40 offset0:124 offset1:133
    dd 0xbfc6000f    ; 023bc: s_wait_dscnt 0xf
    dd 0xc9080480, 0x02020680    ; 023c0: v_dual_add_f32 v2, 0, v2 :: v_dual_add_f32 v3, 0, v3
    dd 0xd6550001, 0x03fe3501, 0x00013c80    ; 023c8: v_add3_u32 v1, v1, v26, 0x13c80
    dd 0xbfc6000e    ; 023d4: s_wait_dscnt 0xe
    dd 0xbf8700a2    ; 023d8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9080902, 0x02020b03    ; 023dc: v_dual_add_f32 v2, v2, v4 :: v_dual_add_f32 v3, v3, v5
    dd 0xbfc6000d    ; 023e4: s_wait_dscnt 0xd
    dd 0xc9080d02, 0x02020f03    ; 023e8: v_dual_add_f32 v2, v2, v6 :: v_dual_add_f32 v3, v3, v7
    dd 0xbfc6000c    ; 023f0: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 023f4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9081102, 0x02021303    ; 023f8: v_dual_add_f32 v2, v2, v8 :: v_dual_add_f32 v3, v3, v9
    dd 0xbfc6000b    ; 02400: s_wait_dscnt 0xb
    dd 0xc9081502, 0x02021703    ; 02404: v_dual_add_f32 v2, v2, v10 :: v_dual_add_f32 v3, v3, v11
    dd 0xbfc6000a    ; 0240c: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 02410: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9081902, 0x02021b03    ; 02414: v_dual_add_f32 v2, v2, v12 :: v_dual_add_f32 v3, v3, v13
    dd 0xbfc60009    ; 0241c: s_wait_dscnt 0x9
    dd 0xc9081d02, 0x02021f03    ; 02420: v_dual_add_f32 v2, v2, v14 :: v_dual_add_f32 v3, v3, v15
    dd 0xbfc60008    ; 02428: s_wait_dscnt 0x8
    dd 0xbf8700a1    ; 0242c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9082102, 0x02022303    ; 02430: v_dual_add_f32 v2, v2, v16 :: v_dual_add_f32 v3, v3, v17
    dd 0xbfc60007    ; 02438: s_wait_dscnt 0x7
    dd 0xc9083902, 0x02023b03    ; 0243c: v_dual_add_f32 v2, v2, v28 :: v_dual_add_f32 v3, v3, v29
    dd 0xbfc60006    ; 02444: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 02448: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083d02, 0x02023f03    ; 0244c: v_dual_add_f32 v2, v2, v30 :: v_dual_add_f32 v3, v3, v31
    dd 0xbfc60005    ; 02454: s_wait_dscnt 0x5
    dd 0xc9084102, 0x02024303    ; 02458: v_dual_add_f32 v2, v2, v32 :: v_dual_add_f32 v3, v3, v33
    dd 0xbfc60004    ; 02460: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 02464: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084502, 0x02024703    ; 02468: v_dual_add_f32 v2, v2, v34 :: v_dual_add_f32 v3, v3, v35
    dd 0xbfc60003    ; 02470: s_wait_dscnt 0x3
    dd 0xc9084902, 0x02024b03    ; 02474: v_dual_add_f32 v2, v2, v36 :: v_dual_add_f32 v3, v3, v37
    dd 0xbfc60002    ; 0247c: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 02480: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084d02, 0x02024f03    ; 02484: v_dual_add_f32 v2, v2, v38 :: v_dual_add_f32 v3, v3, v39
    dd 0xbfc60000    ; 0248c: s_wait_dscnt 0x0
    dd 0xc9085102, 0x02025303    ; 02490: v_dual_add_f32 v2, v2, v40 :: v_dual_add_f32 v3, v3, v41
    dd 0xbf870091    ; 02498: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9085702, 0x02025503    ; 0249c: v_dual_add_f32 v2, v2, v43 :: v_dual_add_f32 v3, v3, v42
    dd 0x06040702    ; 024a4: v_add_f32_e32 v2, v2, v3
    dd 0xbf880f9f    ; 024a8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000201    ; 024ac: ds_store_b32 v1, v2
    dd 0x8c7e007e    ; 024b4: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7e020500    ; 024b8: v_readfirstlane_b32 s1, v0
    dd 0xbf88ff83    ; 024bc: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552084, 0x001b008f, 0x01400002    ; 024c0: v_dual_lshrrev_b32 v2, 4, v27 :: v_dual_bitop2_b32 v1, 15, v0 bitop3:0x40
    dd 0x36340083    ; 024cc: v_and_b32_e32 v26, 3, v0
    dd 0x36080090    ; 024d0: v_and_b32_e32 v4, 16, v0
    dd 0x85028501    ; 024d4: s_lshr_b32 s2, s1, 5
    dd 0xbf870009    ; 024d8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x84038802    ; 024dc: s_lshl_b32 s3, s2, 8
    dd 0x9614ff02, 0x00001200    ; 024e0: s_mul_i32 s20, s2, 0x1200
    dd 0x160634ff, 0x00001020    ; 024e8: v_mul_u32_u24_e32 v3, 0x1020, v26
    dd 0x8b00ff03, 0x00000100    ; 024f0: s_and_b32 s0, s3, 0x100
    dd 0x7c940480    ; 024f8: v_cmp_eq_u32_e32 vcc_lo, 0, v2
    dd 0xbf08ff01, 0x0000007f    ; 024fc: s_cmp_gt_u32 s1, 0x7f
    dd 0xbfa201bf    ; 02504: s_cbranch_scc1 447
    dd 0xbfcb0003    ; 02508: s_wait_tensorcnt 0x3
    dd 0xbe840090    ; 0250c: s_mov_b32 s4, 16
    dd 0xbe900081    ; 02510: s_mov_b32 s16, 1
    dd 0x84038103    ; 02514: s_lshl_b32 s3, s3, 1
    dd 0x8111ff14, 0x00006480    ; 02518: s_add_co_i32 s17, s20, 0x6480
    dd 0x8115ff14, 0x0000f480    ; 02520: s_add_co_i32 s21, s20, 0xf480
    dd 0x85018601    ; 02528: s_lshr_b32 s1, s1, 6
    dd 0xbfc00001    ; 0252c: s_wait_loadcnt 0x1
    dd 0x30140881    ; 02530: v_lshlrev_b32_e32 v10, 1, v4
    dd 0xbe970080    ; 02534: s_mov_b32 s23, 0
    dd 0xd646000b, 0x040d1402    ; 02538: v_lshl_add_u32 v11, s2, 10, v3
    dd 0xb8021400    ; 02540: s_mulk_i32 s2, 0x1400
    dd 0x30080087    ; 02544: v_lshlrev_b32_e32 v4, 7, v0
    dd 0xb8011400    ; 02548: s_mulk_i32 s1, 0x1400
    dd 0xd60b001c, 0x0051ff01, 0x00000090    ; 0254c: v_mad_u32_u24 v28, v1, 0x90, s20
    dd 0x81022802    ; 02558: s_add_co_i32 s2, s2, s40
    dd 0xd655001d, 0x04280703    ; 0255c: v_add3_u32 v29, v3, s3, v10
    dd 0x81012801    ; 02564: s_add_co_i32 s1, s1, s40
    dd 0x361808ff, 0x00000200    ; 02568: v_and_b32_e32 v12, 0x200, v4
    dd 0x8718ff02, 0x000a0000    ; 02570: s_lshl1_add_u32 s24, s2, 0xa0000
    dd 0xd6460036, 0x04710b02    ; 02578: v_lshl_add_u32 v54, v2, 5, v28
    dd 0xbf880f9f    ; 02580: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x0200001d    ; 02584: ds_load_b128 v[2:5], v29 offset:9216
    dd 0xdbfc2410, 0x0600001d    ; 0258c: ds_load_b128 v[6:9], v29 offset:9232
    dd 0xbfc00000    ; 02594: s_wait_loadcnt 0x0
    dd 0xdbfc2450, 0x2200001d    ; 02598: ds_load_b128 v[34:37], v29 offset:9296
    dd 0xdbfc2440, 0x1e00001d    ; 025a0: ds_load_b128 v[30:33], v29 offset:9280
    dd 0xdbfc6480, 0x26000036    ; 025a8: ds_load_b128 v[38:41], v54 offset:25728
    dd 0xdbfc6490, 0x2a000036    ; 025b0: ds_load_b128 v[42:45], v54 offset:25744
    dd 0xdbfcf490, 0x32000036    ; 025b8: ds_load_b128 v[50:53], v54 offset:62608
    dd 0xdbfcf480, 0x2e000036    ; 025c0: ds_load_b128 v[46:49], v54 offset:62592
    dd 0xdbfc64d0, 0x40000036    ; 025c8: ds_load_b128 v[64:67], v54 offset:25808
    dd 0xdbfc64c0, 0x3c000036    ; 025d0: ds_load_b128 v[60:63], v54 offset:25792
    dd 0xdbfcf4d0, 0x48000036    ; 025d8: ds_load_b128 v[72:75], v54 offset:62672
    dd 0xdbfcf4c0, 0x44000036    ; 025e0: ds_load_b128 v[68:71], v54 offset:62656
    dd 0x8c010001    ; 025e8: s_or_b32 s1, s1, s0
    dd 0xd6550037, 0x042a190b    ; 025ec: v_add3_u32 v55, v11, v12, v10
    dd 0x84168101    ; 025f4: s_lshl_b32 s22, s1, 1
    dd 0xbe990017    ; 025f8: s_mov_b32 s25, s23
    dd 0xbf880f9f    ; 025fc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2410, 0x50000037    ; 02600: ds_load_b128 v[80:83], v55 offset:9232
    dd 0xdbfc2400, 0x4c000037    ; 02608: ds_load_b128 v[76:79], v55 offset:9216
    dd 0xdbfc2450, 0x58000037    ; 02610: ds_load_b128 v[88:91], v55 offset:9296
    dd 0xdbfc2440, 0x54000037    ; 02618: ds_load_b128 v[84:87], v55 offset:9280
    dd 0xbfc6000a    ; 02620: s_wait_dscnt 0xa
    dd 0xcc62000a, 0x1a024d02    ; 02624: v_wmma_f32_16x16x32_bf16 v[10:17], v[2:9], v[38:45], 0
    dd 0xbfc60006    ; 0262c: s_wait_dscnt 0x6
    dd 0xbf8702c5    ; 02630: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(TRANS32_DEP_1)
    dd 0xcc62000a, 0x1c2a791e    ; 02634: v_wmma_f32_16x16x32_bf16 v[10:17], v[30:37], v[60:67], v[10:17]
    dd 0xbfc60002    ; 0263c: s_wait_dscnt 0x2
    dd 0xcc620002, 0x1a025d4c    ; 02640: v_wmma_f32_16x16x32_bf16 v[2:9], v[76:83], v[46:53], 0
    dd 0xbfc60000    ; 02648: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0a8954    ; 0264c: v_wmma_f32_16x16x32_bf16 v[2:9], v[84:91], v[68:75], v[2:9]
    dd 0xa99aff3c, 0x00000100    ; 02654: s_add_nc_u64 s[26:27], s[60:61], 0x100
    dd 0xbe8600ff, 0x00010000    ; 0265c: s_mov_b32 s6, 0x10000
    dd 0xbfc60000    ; 02664: s_wait_dscnt 0x0
    dd 0xbe8500ff, 0x0000a000    ; 02668: s_mov_b32 s5, 0xa000
    dd 0xbe8200ff, 0x00100000    ; 02670: s_mov_b32 s2, 0x100000
    dd 0xbe8100ff, 0x00800000    ; 02678: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 02680: s_mov_b32 s0, 0x7100000
    dd 0xbe870017    ; 02688: s_mov_b32 s7, s23
    dd 0xbe8c0088    ; 0268c: s_mov_b32 s12, 8
    dd 0xbe8f0017    ; 02690: s_mov_b32 s15, s23
    dd 0xbe8a00ff, 0x00080000    ; 02694: s_mov_b32 s10, 0x80000
    dd 0xbe830001    ; 0269c: s_mov_b32 s3, s1
    dd 0xa99c183c    ; 026a0: s_add_nc_u64 s[28:29], s[60:61], s[24:25]
    dd 0xbe880000    ; 026a4: s_mov_b32 s8, s0
    dd 0xa992161a    ; 026a8: s_add_nc_u64 s[18:19], s[26:27], s[22:23]
    dd 0xbe890001    ; 026ac: s_mov_b32 s9, s1
    dd 0x8b0dff13, 0x01ffffff    ; 026b0: s_and_b32 s13, s19, 0x1ffffff
    dd 0xbe8b0001    ; 026b8: s_mov_b32 s11, s1
    dd 0x8c13ff0d, 0x80000000    ; 026bc: s_or_b32 s19, s13, 0x80000000
    dd 0xbe8d0005    ; 026c4: s_mov_b32 s13, s5
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 026c8: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 026d4: v_nop
    dd 0xa992181a    ; 026d8: s_add_nc_u64 s[18:19], s[26:27], s[24:25]
    dd 0xbe8e0006    ; 026dc: s_mov_b32 s14, s6
    dd 0x8b13ff13, 0x01ffffff    ; 026e0: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe910015    ; 026e8: s_mov_b32 s17, s21
    dd 0xbe93129f    ; 026ec: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 026f0: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0810    ; 026f4: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 02700: v_nop
    dd 0x8111ff14, 0x0000f900    ; 02704: s_add_co_i32 s17, s20, 0xf900
    dd 0xa992ff1c, 0x00000300    ; 0270c: s_add_nc_u64 s[18:19], s[28:29], 0x300
    dd 0xbf870499    ; 02714: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff13, 0x01ffffff    ; 02718: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe93129f    ; 02720: s_bitset1_b32 s19, 31
    dd 0xbfcb000a    ; 02724: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0810    ; 02728: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 02734: v_nop
    dd 0xbfcb0003    ; 02738: s_wait_tensorcnt 0x3
    dd 0xbf882f9f    ; 0273c: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc6d90, 0x22000036    ; 02740: ds_load_b128 v[34:37], v54 offset:28048
    dd 0xdbfc2480, 0x2600001d    ; 02748: ds_load_b128 v[38:41], v29 offset:9344
    dd 0xdbfc2490, 0x2a00001d    ; 02750: ds_load_b128 v[42:45], v29 offset:9360
    dd 0xdbfc6d80, 0x1e000036    ; 02758: ds_load_b128 v[30:33], v54 offset:28032
    dd 0xbf881f9f    ; 02760: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfcfd80, 0x2e000036    ; 02764: ds_load_b128 v[46:49], v54 offset:64896
    dd 0xdbfcfd90, 0x32000036    ; 0276c: ds_load_b128 v[50:53], v54 offset:64912
    dd 0xdbfc2490, 0x40000037    ; 02774: ds_load_b128 v[64:67], v55 offset:9360
    dd 0xdbfc2480, 0x3c000037    ; 0277c: ds_load_b128 v[60:63], v55 offset:9344
    dd 0xbf880f9f    ; 02784: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc24d0, 0x4800001d    ; 02788: ds_load_b128 v[72:75], v29 offset:9424
    dd 0xdbfc24c0, 0x4400001d    ; 02790: ds_load_b128 v[68:71], v29 offset:9408
    dd 0xdbfc6dc0, 0x4c000036    ; 02798: ds_load_b128 v[76:79], v54 offset:28096
    dd 0xdbfc6dd0, 0x50000036    ; 027a0: ds_load_b128 v[80:83], v54 offset:28112
    dd 0xdbfc24d0, 0x58000037    ; 027a8: ds_load_b128 v[88:91], v55 offset:9424
    dd 0xdbfc24c0, 0x54000037    ; 027b0: ds_load_b128 v[84:87], v55 offset:9408
    dd 0xdbfcfdd0, 0x60000036    ; 027b8: ds_load_b128 v[96:99], v54 offset:64976
    dd 0xdbfcfdc0, 0x5c000036    ; 027c0: ds_load_b128 v[92:95], v54 offset:64960
    dd 0xbfc6000c    ; 027c8: s_wait_dscnt 0xc
    dd 0xcc62000a, 0x1c2a3d26    ; 027cc: v_wmma_f32_16x16x32_bf16 v[10:17], v[38:45], v[30:37], v[10:17]
    dd 0xbfc60008    ; 027d4: s_wait_dscnt 0x8
    dd 0xcc620002, 0x1c0a5d3c    ; 027d8: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[46:53], v[2:9]
    dd 0xbfc60004    ; 027e0: s_wait_dscnt 0x4
    dd 0xbf870326    ; 027e4: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc62000a, 0x1c2a9944    ; 027e8: v_wmma_f32_16x16x32_bf16 v[10:17], v[68:75], v[76:83], v[10:17]
    dd 0xbfc60000    ; 027f0: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0ab954    ; 027f4: v_wmma_f32_16x16x32_bf16 v[2:9], v[84:91], v[92:99], v[2:9]
    dd 0x8111ff14, 0x00006d80    ; 027fc: s_add_co_i32 s17, s20, 0x6d80
    dd 0xa99aff3c, 0x00000180    ; 02804: s_add_nc_u64 s[26:27], s[60:61], 0x180
    dd 0xbfc60000    ; 0280c: s_wait_dscnt 0x0
    dd 0xa992161a    ; 02810: s_add_nc_u64 s[18:19], s[26:27], s[22:23]
    dd 0xbf870499    ; 02814: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b13ff13, 0x01ffffff    ; 02818: s_and_b32 s19, s19, 0x1ffffff
    dd 0xbe93129f    ; 02820: s_bitset1_b32 s19, 31
    dd 0xbf8704b9    ; 02824: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0010    ; 02828: tensor_load_to_lds s[16:19], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02834: v_nop
    dd 0x8111ff14, 0x0000fd80    ; 02838: s_add_co_i32 s17, s20, 0xfd80
    dd 0xa992181a    ; 02840: s_add_nc_u64 s[18:19], s[26:27], s[24:25]
    dd 0x8b00ff13, 0x01ffffff    ; 02844: s_and_b32 s0, s19, 0x1ffffff
    dd 0xbf8704d9    ; 0284c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8c13ff00, 0x80000000    ; 02850: s_or_b32 s19, s0, 0x80000000
    dd 0xbfcb000a    ; 02858: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0810    ; 0285c: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 02868: v_nop
    dd 0x8111ff14, 0x00010200    ; 0286c: s_add_co_i32 s17, s20, 0x10200
    dd 0xa992ff1c, 0x00000380    ; 02874: s_add_nc_u64 s[18:19], s[28:29], 0x380
    dd 0x8b00ff13, 0x01ffffff    ; 0287c: s_and_b32 s0, s19, 0x1ffffff
    dd 0xbf870009    ; 02884: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c13ff00, 0x80000000    ; 02888: s_or_b32 s19, s0, 0x80000000
    dd 0xbfcb000a    ; 02890: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0810    ; 02894: tensor_load_to_lds s[16:19], s[8:15] th:TH_LOAD_NT
    dd 0x7e000000    ; 028a0: v_nop
    dd 0xbfcb0003    ; 028a4: s_wait_tensorcnt 0x3
    dd 0xbf883f9f    ; 028a8: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc6490, 0x22000036    ; 028ac: ds_load_b128 v[34:37], v54 offset:25744
    dd 0xdbfc2500, 0x2600001d    ; 028b4: ds_load_b128 v[38:41], v29 offset:9472
    dd 0xdbfc2510, 0x2a00001d    ; 028bc: ds_load_b128 v[42:45], v29 offset:9488
    dd 0xdbfc6480, 0x1e000036    ; 028c4: ds_load_b128 v[30:33], v54 offset:25728
    dd 0xbf882f9f    ; 028cc: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfcf480, 0x2e000036    ; 028d0: ds_load_b128 v[46:49], v54 offset:62592
    dd 0xdbfcf490, 0x32000036    ; 028d8: ds_load_b128 v[50:53], v54 offset:62608
    dd 0xdbfc2510, 0x40000037    ; 028e0: ds_load_b128 v[64:67], v55 offset:9488
    dd 0xdbfc2500, 0x3c000037    ; 028e8: ds_load_b128 v[60:63], v55 offset:9472
    dd 0xbf881f9f    ; 028f0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2550, 0x4800001d    ; 028f4: ds_load_b128 v[72:75], v29 offset:9552
    dd 0xdbfc2540, 0x4400001d    ; 028fc: ds_load_b128 v[68:71], v29 offset:9536
    dd 0xdbfc64c0, 0x4c000036    ; 02904: ds_load_b128 v[76:79], v54 offset:25792
    dd 0xdbfc64d0, 0x50000036    ; 0290c: ds_load_b128 v[80:83], v54 offset:25808
    dd 0xdbfc2550, 0x68000037    ; 02914: ds_load_b128 v[104:107], v55 offset:9552
    dd 0xdbfc2540, 0x64000037    ; 0291c: ds_load_b128 v[100:103], v55 offset:9536
    dd 0xbf880f9f    ; 02924: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfcf4d0, 0x58000036    ; 02928: ds_load_b128 v[88:91], v54 offset:62672
    dd 0xdbfcf4c0, 0x54000036    ; 02930: ds_load_b128 v[84:87], v54 offset:62656
    dd 0xbfc6000c    ; 02938: s_wait_dscnt 0xc
    dd 0xcc62000a, 0x1c2a3d26    ; 0293c: v_wmma_f32_16x16x32_bf16 v[10:17], v[38:45], v[30:37], v[10:17]
    dd 0xbfc60008    ; 02944: s_wait_dscnt 0x8
    dd 0xcc620002, 0x1c0a5d3c    ; 02948: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[46:53], v[2:9]
    dd 0xbfc60004    ; 02950: s_wait_dscnt 0x4
    dd 0xbf870326    ; 02954: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc62000a, 0x1c2a9944    ; 02958: v_wmma_f32_16x16x32_bf16 v[10:17], v[68:75], v[76:83], v[10:17]
    dd 0xbfc60000    ; 02960: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0aa964    ; 02964: v_wmma_f32_16x16x32_bf16 v[2:9], v[100:107], v[84:91], v[2:9]
    dd 0xbfcb0000    ; 0296c: s_wait_tensorcnt 0x0
    dd 0xbf883f9f    ; 02970: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc6d90, 0x22000036    ; 02974: ds_load_b128 v[34:37], v54 offset:28048
    dd 0xdbfc2580, 0x2600001d    ; 0297c: ds_load_b128 v[38:41], v29 offset:9600
    dd 0xdbfc2590, 0x2a00001d    ; 02984: ds_load_b128 v[42:45], v29 offset:9616
    dd 0xdbfc6d80, 0x1e000036    ; 0298c: ds_load_b128 v[30:33], v54 offset:28032
    dd 0xbf882f9f    ; 02994: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfcfd80, 0x2e000036    ; 02998: ds_load_b128 v[46:49], v54 offset:64896
    dd 0xdbfcfd90, 0x32000036    ; 029a0: ds_load_b128 v[50:53], v54 offset:64912
    dd 0xdbfc2590, 0x40000037    ; 029a8: ds_load_b128 v[64:67], v55 offset:9616
    dd 0xdbfc2580, 0x3c000037    ; 029b0: ds_load_b128 v[60:63], v55 offset:9600
    dd 0xbf881f9f    ; 029b8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25d0, 0x4800001d    ; 029bc: ds_load_b128 v[72:75], v29 offset:9680
    dd 0xdbfc25c0, 0x4400001d    ; 029c4: ds_load_b128 v[68:71], v29 offset:9664
    dd 0xdbfc6dc0, 0x4c000036    ; 029cc: ds_load_b128 v[76:79], v54 offset:28096
    dd 0xdbfc6dd0, 0x50000036    ; 029d4: ds_load_b128 v[80:83], v54 offset:28112
    dd 0xbf880f9f    ; 029dc: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25d0, 0x58000037    ; 029e0: ds_load_b128 v[88:91], v55 offset:9680
    dd 0xdbfc25c0, 0x54000037    ; 029e8: ds_load_b128 v[84:87], v55 offset:9664
    dd 0xdbfcfdd0, 0x60000036    ; 029f0: ds_load_b128 v[96:99], v54 offset:64976
    dd 0xdbfcfdc0, 0x5c000036    ; 029f8: ds_load_b128 v[92:95], v54 offset:64960
    dd 0xbfc6000c    ; 02a00: s_wait_dscnt 0xc
    dd 0xcc62000a, 0x1c2a3d26    ; 02a04: v_wmma_f32_16x16x32_bf16 v[10:17], v[38:45], v[30:37], v[10:17]
    dd 0xbfc60008    ; 02a0c: s_wait_dscnt 0x8
    dd 0xcc620002, 0x1c0a5d3c    ; 02a10: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[46:53], v[2:9]
    dd 0xbfc60004    ; 02a18: s_wait_dscnt 0x4
    dd 0xbf870326    ; 02a1c: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc62000a, 0x1c2a9944    ; 02a20: v_wmma_f32_16x16x32_bf16 v[10:17], v[68:75], v[76:83], v[10:17]
    dd 0xbfc60000    ; 02a28: s_wait_dscnt 0x0
    dd 0xcc620002, 0x1c0ab954    ; 02a2c: v_wmma_f32_16x16x32_bf16 v[2:9], v[84:91], v[92:99], v[2:9]
    dd 0xbfc60000    ; 02a34: s_wait_dscnt 0x0
    dd 0xbe95206a    ; 02a38: s_and_saveexec_b32 s21, vcc_lo
    dd 0xbfa5006f    ; 02a3c: s_cbranch_execz 111
    dd 0x7e000000    ; 02a40: v_nop
    dd 0x7e000000    ; 02a44: v_nop
    dd 0x7e000000    ; 02a48: v_nop
    dd 0x301c0287    ; 02a4c: v_lshlrev_b32_e32 v14, 7, v1
    dd 0x7c980288    ; 02a50: v_cmp_gt_u32_e32 vcc_lo, 8, v1
    dd 0xbf870002    ; 02a54: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4c021d1c    ; 02a58: v_sub_nc_u32_e32 v1, v28, v14
    dd 0xd501000e, 0x01a90084    ; 02a5c: v_cndmask_b32_e64 v14, 4, 0, vcc_lo
    dd 0x021e0702    ; 02a64: v_cndmask_b32_e32 v15, v2, v3, vcc_lo
    dd 0xd5010010, 0x01a90285    ; 02a68: v_cndmask_b32_e64 v16, 5, 1, vcc_lo
    dd 0xd5010011, 0x01a90486    ; 02a70: v_cndmask_b32_e64 v17, 6, 2, vcc_lo
    dd 0xd501001c, 0x01a90687    ; 02a78: v_cndmask_b32_e64 v28, 7, 3, vcc_lo
    dd 0xd44a0000, 0x02021c81    ; 02a80: v_cmp_eq_u32_e64 s0, 1, v14
    dd 0xd44a0001, 0x02021c82    ; 02a88: v_cmp_eq_u32_e64 s1, 2, v14
    dd 0xd44a0002, 0x02021c83    ; 02a90: v_cmp_eq_u32_e64 s2, 3, v14
    dd 0xd44a0003, 0x02021c85    ; 02a98: v_cmp_eq_u32_e64 s3, 5, v14
    dd 0xd44a0004, 0x02021c86    ; 02aa0: v_cmp_eq_u32_e64 s4, 6, v14
    dd 0xd44a0005, 0x02021c87    ; 02aa8: v_cmp_eq_u32_e64 s5, 7, v14
    dd 0xd44a0006, 0x02022082    ; 02ab0: v_cmp_eq_u32_e64 s6, 2, v16
    dd 0xd44a0007, 0x02022083    ; 02ab8: v_cmp_eq_u32_e64 s7, 3, v16
    dd 0xd44a0008, 0x02022084    ; 02ac0: v_cmp_eq_u32_e64 s8, 4, v16
    dd 0xd44a0009, 0x02022086    ; 02ac8: v_cmp_eq_u32_e64 s9, 6, v16
    dd 0xd44a000a, 0x02022087    ; 02ad0: v_cmp_eq_u32_e64 s10, 7, v16
    dd 0xd44a000b, 0x02022281    ; 02ad8: v_cmp_eq_u32_e64 s11, 1, v17
    dd 0xd44a000c, 0x02022283    ; 02ae0: v_cmp_eq_u32_e64 s12, 3, v17
    dd 0xd44a000d, 0x02022284    ; 02ae8: v_cmp_eq_u32_e64 s13, 4, v17
    dd 0xd44a000e, 0x02022285    ; 02af0: v_cmp_eq_u32_e64 s14, 5, v17
    dd 0xd44a000f, 0x02022287    ; 02af8: v_cmp_eq_u32_e64 s15, 7, v17
    dd 0xd44a0010, 0x02023881    ; 02b00: v_cmp_eq_u32_e64 s16, 1, v28
    dd 0xd44a0011, 0x02023882    ; 02b08: v_cmp_eq_u32_e64 s17, 2, v28
    dd 0xd44a0012, 0x02023884    ; 02b10: v_cmp_eq_u32_e64 s18, 4, v28
    dd 0xd44a0013, 0x02023885    ; 02b18: v_cmp_eq_u32_e64 s19, 5, v28
    dd 0xd44a0014, 0x02023886    ; 02b20: v_cmp_eq_u32_e64 s20, 6, v28
    dd 0xcf249102, 0x0003010f, 0x0f06040e    ; 02b28: v_dual_cndmask_b32 v14, v2, v3, s0 :: v_dual_cndmask_b32 v15, v15, v4, s6
    dd 0xcf249102, 0x0b030102, 0x02100310    ; 02b34: v_dual_cndmask_b32 v16, v2, v3, s11 :: v_dual_cndmask_b32 v2, v2, v3, s16
    dd 0xbf880f9f    ; 02b40: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6480, 0x00000a01    ; 02b44: ds_store_b128 v1, v[10:13] offset:25728
    dd 0xbf88ff83    ; 02b4c: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf24910e, 0x0104010f, 0x0a070503    ; 02b50: v_dual_cndmask_b32 v3, v14, v4, s1 :: v_dual_cndmask_b32 v10, v15, v5, s7
    dd 0xcf249110, 0x6a040102, 0x0211040b    ; 02b5c: v_dual_cndmask_b32 v11, v16, v4, vcc_lo :: v_dual_cndmask_b32 v2, v2, v4, s17
    dd 0xbf870112    ; 02b68: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249103, 0x0205010a, 0x04080603    ; 02b6c: v_dual_cndmask_b32 v3, v3, v5, s2 :: v_dual_cndmask_b32 v4, v10, v6, s8
    dd 0xcf24910b, 0x0c050102, 0x026a050a    ; 02b78: v_dual_cndmask_b32 v10, v11, v5, s12 :: v_dual_cndmask_b32 v2, v2, v5, vcc_lo
    dd 0xbf870112    ; 02b84: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca520706, 0x03040907    ; 02b88: v_dual_cndmask_b32 v3, v6, v3 :: v_dual_cndmask_b32 v4, v7, v4
    dd 0xd5010005, 0x00360d0a    ; 02b90: v_cndmask_b32_e64 v5, v10, v6, s13
    dd 0xbf870112    ; 02b98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x12060103, 0x03030702    ; 02b9c: v_dual_cndmask_b32 v2, v2, v6, s18 :: v_dual_cndmask_b32 v3, v3, v7, s3
    dd 0xcf249104, 0x09080105, 0x050e0704    ; 02ba8: v_dual_cndmask_b32 v4, v4, v8, s9 :: v_dual_cndmask_b32 v5, v5, v7, s14
    dd 0xbf870112    ; 02bb4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf249102, 0x13070103, 0x06040802    ; 02bb8: v_dual_cndmask_b32 v2, v2, v7, s19 :: v_dual_cndmask_b32 v6, v3, v8, s4
    dd 0xd5010003, 0x002a1304    ; 02bc4: v_cndmask_b32_e64 v3, v4, v9, s10
    dd 0xbf870092    ; 02bcc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249108, 0x6a050102, 0x05140804    ; 02bd0: v_dual_cndmask_b32 v4, v8, v5, vcc_lo :: v_dual_cndmask_b32 v5, v2, v8, s20
    dd 0xcf249106, 0x05090104, 0x040f0902    ; 02bdc: v_dual_cndmask_b32 v2, v6, v9, s5 :: v_dual_cndmask_b32 v4, v4, v9, s15
    dd 0xbf870002    ; 02be8: s_delay_alu instid0(VALU_DEP_2)
    dd 0x020a0b09    ; 02bec: v_cndmask_b32_e32 v5, v9, v5, vcc_lo
    dd 0xbf880f9f    ; 02bf0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cf480, 0x00000201    ; 02bf4: ds_store_b128 v1, v[2:5] offset:62592
    dd 0x8c7e157e    ; 02bfc: s_or_b32 exec_lo, exec_lo, s21
    dd 0xbfa000af    ; 02c00: s_branch 175
    dd 0xbfcb0001    ; 02c04: s_wait_tensorcnt 0x1
    dd 0x8b02ff03, 0x00000700    ; 02c08: s_and_b32 s2, s3, 0x700
    dd 0xbe840090    ; 02c10: s_mov_b32 s4, 16
    dd 0xbe880081    ; 02c14: s_mov_b32 s8, 1
    dd 0x8109ff14, 0x00006480    ; 02c18: s_add_co_i32 s9, s20, 0x6480
    dd 0x85068601    ; 02c20: s_lshr_b32 s6, s1, 6
    dd 0xbe870080    ; 02c24: s_mov_b32 s7, 0
    dd 0x84018102    ; 02c28: s_lshl_b32 s1, s2, 1
    dd 0x30080881    ; 02c2c: v_lshlrev_b32_e32 v4, 1, v4
    dd 0xaa82ff06, 0x00001400    ; 02c30: s_mul_u64 s[2:3], s[6:7], 0x1400
    dd 0xbfc00001    ; 02c38: s_wait_loadcnt 0x1
    dd 0xd60b000a, 0x0051ff01, 0x00000090    ; 02c3c: v_mad_u32_u24 v10, v1, 0x90, s20
    dd 0xbf870122    ; 02c48: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd655000b, 0x04100303    ; 02c4c: v_add3_u32 v11, v3, s1, v4
    dd 0xa9822802    ; 02c54: s_add_nc_u64 s[2:3], s[2:3], s[40:41]
    dd 0xd646000c, 0x04290b02    ; 02c58: v_lshl_add_u32 v12, v2, 5, v10
    dd 0x8c020002    ; 02c60: s_or_b32 s2, s2, s0
    dd 0xbf881f9f    ; 02c64: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2400, 0x1c00000b    ; 02c68: ds_load_b128 v[28:31], v11 offset:9216
    dd 0xbfc00000    ; 02c70: s_wait_loadcnt 0x0
    dd 0xdbfc2410, 0x2000000b    ; 02c74: ds_load_b128 v[32:35], v11 offset:9232
    dd 0xbf880f9f    ; 02c7c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6480, 0x2400000c    ; 02c80: ds_load_b128 v[36:39], v12 offset:25728
    dd 0xdbfc6490, 0x2800000c    ; 02c88: ds_load_b128 v[40:43], v12 offset:25744
    dd 0xdbfc64d0, 0x3000000c    ; 02c90: ds_load_b128 v[48:51], v12 offset:25808
    dd 0xdbfc2440, 0x3c00000b    ; 02c98: ds_load_b128 v[60:63], v11 offset:9280
    dd 0xdbfc64c0, 0x2c00000c    ; 02ca0: ds_load_b128 v[44:47], v12 offset:25792
    dd 0xdbfc2450, 0x4000000b    ; 02ca8: ds_load_b128 v[64:67], v11 offset:9296
    dd 0x84808102    ; 02cb0: s_lshl_b64 s[0:1], s[2:3], 1
    dd 0xbfc60004    ; 02cb4: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1a02491c    ; 02cb8: v_wmma_f32_16x16x32_bf16 v[2:9], v[28:35], v[36:43], 0
    dd 0xbfc60000    ; 02cc0: s_wait_dscnt 0x0
    dd 0xbf870005    ; 02cc4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a593c    ; 02cc8: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[44:51], v[2:9]
    dd 0xbfc60000    ; 02cd0: s_wait_dscnt 0x0
    dd 0xa98c003c    ; 02cd4: s_add_nc_u64 s[12:13], s[60:61], s[0:1]
    dd 0xbe8600ff, 0x00010000    ; 02cd8: s_mov_b32 s6, 0x10000
    dd 0xbe8500ff, 0x0000a000    ; 02ce0: s_mov_b32 s5, 0xa000
    dd 0xbe8200ff, 0x00100000    ; 02ce8: s_mov_b32 s2, 0x100000
    dd 0xbe8100ff, 0x00800000    ; 02cf0: s_mov_b32 s1, 0x800000
    dd 0xbe8000ff, 0x07100000    ; 02cf8: s_mov_b32 s0, 0x7100000
    dd 0xbe830001    ; 02d00: s_mov_b32 s3, s1
    dd 0xa98aff0c, 0x00000100    ; 02d04: s_add_nc_u64 s[10:11], s[12:13], 0x100
    dd 0xbf870499    ; 02d0c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b0bff0b, 0x01ffffff    ; 02d10: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbe8b129f    ; 02d18: s_bitset1_b32 s11, 31
    dd 0xbf870009    ; 02d1c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 02d20: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02d2c: v_nop
    dd 0xbfcb0001    ; 02d30: s_wait_tensorcnt 0x1
    dd 0xbf881f9f    ; 02d34: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6d90, 0x2000000c    ; 02d38: ds_load_b128 v[32:35], v12 offset:28048
    dd 0xdbfc2480, 0x2400000b    ; 02d40: ds_load_b128 v[36:39], v11 offset:9344
    dd 0xdbfc2490, 0x2800000b    ; 02d48: ds_load_b128 v[40:43], v11 offset:9360
    dd 0xdbfc6d80, 0x1c00000c    ; 02d50: ds_load_b128 v[28:31], v12 offset:28032
    dd 0xbf880f9f    ; 02d58: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2c00000c    ; 02d5c: ds_load_b128 v[44:47], v12 offset:28096
    dd 0xdbfc6dd0, 0x3000000c    ; 02d64: ds_load_b128 v[48:51], v12 offset:28112
    dd 0xdbfc24d0, 0x4000000b    ; 02d6c: ds_load_b128 v[64:67], v11 offset:9424
    dd 0xdbfc24c0, 0x3c00000b    ; 02d74: ds_load_b128 v[60:63], v11 offset:9408
    dd 0xbfc60004    ; 02d7c: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a3924    ; 02d80: v_wmma_f32_16x16x32_bf16 v[2:9], v[36:43], v[28:35], v[2:9]
    dd 0xbfc60000    ; 02d88: s_wait_dscnt 0x0
    dd 0xbf8704c5    ; 02d8c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc620002, 0x1c0a593c    ; 02d90: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[44:51], v[2:9]
    dd 0xbfc60000    ; 02d98: s_wait_dscnt 0x0
    dd 0x8109ff14, 0x00006d80    ; 02d9c: s_add_co_i32 s9, s20, 0x6d80
    dd 0xa98aff0c, 0x00000180    ; 02da4: s_add_nc_u64 s[10:11], s[12:13], 0x180
    dd 0x8b0bff0b, 0x01ffffff    ; 02dac: s_and_b32 s11, s11, 0x1ffffff
    dd 0xbf870499    ; 02db4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe8b129f    ; 02db8: s_bitset1_b32 s11, 31
    dd 0xd0710001, 0x7c100000, 0x7c7c0008    ; 02dbc: tensor_load_to_lds s[8:11], s[0:7] th:TH_LOAD_NT
    dd 0x7e000000    ; 02dc8: v_nop
    dd 0xbfcb0001    ; 02dcc: s_wait_tensorcnt 0x1
    dd 0xbf881f9f    ; 02dd0: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6490, 0x2000000c    ; 02dd4: ds_load_b128 v[32:35], v12 offset:25744
    dd 0xdbfc2500, 0x2400000b    ; 02ddc: ds_load_b128 v[36:39], v11 offset:9472
    dd 0xdbfc2510, 0x2800000b    ; 02de4: ds_load_b128 v[40:43], v11 offset:9488
    dd 0xdbfc6480, 0x1c00000c    ; 02dec: ds_load_b128 v[28:31], v12 offset:25728
    dd 0xbf880f9f    ; 02df4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2c00000c    ; 02df8: ds_load_b128 v[44:47], v12 offset:25792
    dd 0xdbfc64d0, 0x3000000c    ; 02e00: ds_load_b128 v[48:51], v12 offset:25808
    dd 0xdbfc2550, 0x4000000b    ; 02e08: ds_load_b128 v[64:67], v11 offset:9552
    dd 0xdbfc2540, 0x3c00000b    ; 02e10: ds_load_b128 v[60:63], v11 offset:9536
    dd 0xbfc60004    ; 02e18: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a3924    ; 02e1c: v_wmma_f32_16x16x32_bf16 v[2:9], v[36:43], v[28:35], v[2:9]
    dd 0xbfc60000    ; 02e24: s_wait_dscnt 0x0
    dd 0xbf870005    ; 02e28: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a593c    ; 02e2c: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[44:51], v[2:9]
    dd 0xbfcb0000    ; 02e34: s_wait_tensorcnt 0x0
    dd 0xbf881f9f    ; 02e38: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6d90, 0x2000000c    ; 02e3c: ds_load_b128 v[32:35], v12 offset:28048
    dd 0xdbfc2580, 0x2400000b    ; 02e44: ds_load_b128 v[36:39], v11 offset:9600
    dd 0xdbfc2590, 0x2800000b    ; 02e4c: ds_load_b128 v[40:43], v11 offset:9616
    dd 0xdbfc6d80, 0x1c00000c    ; 02e54: ds_load_b128 v[28:31], v12 offset:28032
    dd 0xbf880f9f    ; 02e5c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2c00000c    ; 02e60: ds_load_b128 v[44:47], v12 offset:28096
    dd 0xdbfc6dd0, 0x3000000c    ; 02e68: ds_load_b128 v[48:51], v12 offset:28112
    dd 0xdbfc25d0, 0x4000000b    ; 02e70: ds_load_b128 v[64:67], v11 offset:9680
    dd 0xdbfc25c0, 0x3c00000b    ; 02e78: ds_load_b128 v[60:63], v11 offset:9664
    dd 0xbfc60004    ; 02e80: s_wait_dscnt 0x4
    dd 0xcc620002, 0x1c0a3924    ; 02e84: v_wmma_f32_16x16x32_bf16 v[2:9], v[36:43], v[28:35], v[2:9]
    dd 0xbfc60000    ; 02e8c: s_wait_dscnt 0x0
    dd 0xbf870005    ; 02e90: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc620002, 0x1c0a593c    ; 02e94: v_wmma_f32_16x16x32_bf16 v[2:9], v[60:67], v[44:51], v[2:9]
    dd 0xbfc60000    ; 02e9c: s_wait_dscnt 0x0
    dd 0xbe80206a    ; 02ea0: s_and_saveexec_b32 s0, vcc_lo
    dd 0x30020287    ; 02ea4: v_lshlrev_b32_e32 v1, 7, v1
    dd 0xbf870001    ; 02ea8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4c02030a    ; 02eac: v_sub_nc_u32_e32 v1, v10, v1
    dd 0xbf880f9f    ; 02eb0: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6480, 0x00000201    ; 02eb4: ds_store_b128 v1, v[2:5] offset:25728
    dd 0x8c7e007e    ; 02ebc: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc60000    ; 02ec0: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 02ec4: s_barrier_signal -1
    dd 0xbf88ff83    ; 02ec8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 02ecc: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf94ffff    ; 02ed8: s_barrier_wait 0xffff
    dd 0xbe80007e    ; 02edc: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 02ee0: v_cmpx_gt_u32_e32 0x68, v0
    dd 0xbfa500c9    ; 02ee8: s_cbranch_execz 201
    dd 0xd7394001, 0x0202028b    ; 02eec: v_lshrrev_b16 v1.h, 11, v1.l op_sel:[0,0,1]
    dd 0x7e000000    ; 02ef4: v_nop
    dd 0xbf8700a2    ; 02ef8: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7e06d781    ; 02efc: v_cvt_u32_u16_e32 v3, v1.h
    dd 0xd7054801, 0x02013501    ; 02f00: v_mul_lo_u16 v1.h, v1.h, 26 op_sel:[1,0,1]
    dd 0xd7041002, 0x02020300    ; 02f08: v_sub_nc_u16 v2.l, v0.l, v1.h op_sel:[0,1,0]
    dd 0xbf870131    ; 02f10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd7624001, 0x0201ff02, 0x000000ff    ; 02f14: v_and_b16 v1.h, v2.l, 0xff op_sel:[0,0,1]
    dd 0x360804ff, 0x000000ff    ; 02f20: v_and_b32_e32 v4, 0xff, v2
    dd 0xbe81007e    ; 02f28: s_mov_b32 s1, exec_lo
    dd 0x7d730297    ; 02f2c: v_cmpx_lt_u16_e32 23, v1.h
    dd 0x8d01017e    ; 02f30: s_xor_b32 s1, exec_lo, s1
    dd 0xbfa5002c    ; 02f34: s_cbranch_execz 44
    dd 0x300a0683    ; 02f38: v_lshlrev_b32_e32 v5, 3, v3
    dd 0xbf870091    ; 02f3c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6460005, 0x04150504    ; 02f40: v_lshl_add_u32 v5, v4, 2, v5
    dd 0x4a140aff, 0x00013c80    ; 02f48: v_add_nc_u32_e32 v10, 0x13c80, v5
    dd 0x4a100aff, 0x00013c20    ; 02f50: v_add_nc_u32_e32 v8, 0x13c20, v5
    dd 0x4a120aff, 0x00013c40    ; 02f58: v_add_nc_u32_e32 v9, 0x13c40, v5
    dd 0x4a0a0aff, 0x00013c60    ; 02f60: v_add_nc_u32_e32 v5, 0x13c60, v5
    dd 0xbf880f9f    ; 02f68: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0800, 0x0600000a    ; 02f6c: ds_load_2addr_b32 v[6:7], v10 offset1:8
    dd 0xd8d80000, 0x0b000008    ; 02f74: ds_load_b32 v11, v8
    dd 0xd8d80000, 0x0c000009    ; 02f7c: ds_load_b32 v12, v9
    dd 0xd8d80000, 0x05000005    ; 02f84: ds_load_b32 v5, v5
    dd 0xbf88ff87    ; 02f8c: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8dc1810, 0x0800000a    ; 02f90: ds_load_2addr_b32 v[8:9], v10 offset0:16 offset1:24
    dd 0xbf88ff83    ; 02f98: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d80080, 0x0a00000a    ; 02f9c: ds_load_b32 v10, v10 offset:128
    dd 0xbfc60004    ; 02fa4: s_wait_dscnt 0x4
    dd 0x06161680    ; 02fa8: v_add_f32_e32 v11, 0, v11
    dd 0xbfc60003    ; 02fac: s_wait_dscnt 0x3
    dd 0xbf8700a1    ; 02fb0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0616190b    ; 02fb4: v_add_f32_e32 v11, v11, v12
    dd 0xbfc60002    ; 02fb8: s_wait_dscnt 0x2
    dd 0x060a0b0b    ; 02fbc: v_add_f32_e32 v5, v11, v5
    dd 0xbf870091    ; 02fc0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a0d05    ; 02fc4: v_add_f32_e32 v5, v5, v6
    dd 0x060a0f05    ; 02fc8: v_add_f32_e32 v5, v5, v7
    dd 0xbfc60001    ; 02fcc: s_wait_dscnt 0x1
    dd 0xbf870091    ; 02fd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060a1105    ; 02fd4: v_add_f32_e32 v5, v5, v8
    dd 0x060a1305    ; 02fd8: v_add_f32_e32 v5, v5, v9
    dd 0xbfc60000    ; 02fdc: s_wait_dscnt 0x0
    dd 0xbf870001    ; 02fe0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060a1505    ; 02fe4: v_add_f32_e32 v5, v5, v10
    dd 0xbe813001    ; 02fe8: s_and_not1_saveexec_b32 s1, s1
    dd 0xbfa50065    ; 02fec: s_cbranch_execz 101
    dd 0xbf10803c    ; 02ff0: s_cmp_eq_u64 s[60:61], 0
    dd 0xbfa20062    ; 02ff4: s_cbranch_scc1 98
    dd 0x7c790290    ; 02ff8: v_cmp_gt_u16_e32 vcc_lo, 16, v1.h
    dd 0xcf4110d0, 0x00040082, 0x06000305    ; 02ffc: v_dual_add_nc_u32 v5, -16, v4 :: v_dual_lshlrev_b32 v6, 2, v3
    dd 0xca2000ff, 0x070808c8, 0x00001200    ; 03008: v_dual_mov_b32 v7, 0x1200 :: v_dual_add_nc_u32 v8, -8, v4
    dd 0x7e1202ff, 0x00002400    ; 03014: v_mov_b32_e32 v9, 0x2400
    dd 0xbf88ff83    ; 0301c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e1402ff, 0x00003600    ; 03020: v_mov_b32_e32 v10, 0x3600
    dd 0x7e1602ff, 0x00004800    ; 03028: v_mov_b32_e32 v11, 0x4800
    dd 0x7e1802ff, 0x00005a00    ; 03030: v_mov_b32_e32 v12, 0x5a00
    dd 0x7e1a02ff, 0x00006c00    ; 03038: v_mov_b32_e32 v13, 0x6c00
    dd 0x7e1c02ff, 0x00007e00    ; 03040: v_mov_b32_e32 v14, 0x7e00
    dd 0xd501000f, 0x01a900ff, 0x00009000    ; 03048: v_cndmask_b32_e64 v15, 0x9000, 0, vcc_lo
    dd 0x020a0905    ; 03054: v_cndmask_b32_e32 v5, v5, v4, vcc_lo
    dd 0xca520eff, 0x07040908, 0x00009000    ; 03058: v_dual_cndmask_b32 v7, 0x9000, v7 :: v_dual_cndmask_b32 v4, v8, v4
    dd 0xca5212ff, 0x080814ff, 0x0000a200    ; 03064: v_dual_cndmask_b32 v8, 0xa200, v9 :: v_dual_cndmask_b32 v9, 0xa200, v10
    dd 0xca5216ff, 0x0a0a18ff, 0x0000b400    ; 03070: v_dual_cndmask_b32 v10, 0xb400, v11 :: v_dual_cndmask_b32 v11, 0xb400, v12
    dd 0xca521aff, 0x0c0c1cff, 0x0000c600    ; 0307c: v_dual_cndmask_b32 v12, 0xc600, v13 :: v_dual_cndmask_b32 v13, 0xc600, v14
    dd 0xbf870094    ; 03088: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf451084, 0x00050084, 0x04000405    ; 0308c: v_dual_lshlrev_b32 v5, 4, v5 :: v_dual_lshlrev_b32 v4, 4, v4
    dd 0xd655000e, 0x041a0b0f    ; 03098: v_add3_u32 v14, v15, v5, v6
    dd 0xbf870002    ; 030a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd6550007, 0x041a0907    ; 030a4: v_add3_u32 v7, v7, v4, v6
    dd 0xd6550008, 0x041a0b08    ; 030ac: v_add3_u32 v8, v8, v5, v6
    dd 0xd6550009, 0x041a0909    ; 030b4: v_add3_u32 v9, v9, v4, v6
    dd 0xd655000a, 0x041a0b0a    ; 030bc: v_add3_u32 v10, v10, v5, v6
    dd 0xd655000b, 0x041a090b    ; 030c4: v_add3_u32 v11, v11, v4, v6
    dd 0xbf880f9f    ; 030cc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x0e00000e    ; 030d0: ds_load_b32 v14, v14 offset:25728
    dd 0xd8d86480, 0x07000007    ; 030d8: ds_load_b32 v7, v7 offset:25728
    dd 0xd8d86480, 0x08000008    ; 030e0: ds_load_b32 v8, v8 offset:25728
    dd 0xd8d86480, 0x09000009    ; 030e8: ds_load_b32 v9, v9 offset:25728
    dd 0xd8d86480, 0x0a00000a    ; 030f0: ds_load_b32 v10, v10 offset:25728
    dd 0xd8d86480, 0x0b00000b    ; 030f8: ds_load_b32 v11, v11 offset:25728
    dd 0xd6550005, 0x041a0b0c    ; 03100: v_add3_u32 v5, v12, v5, v6
    dd 0xd6550004, 0x041a090d    ; 03108: v_add3_u32 v4, v13, v4, v6
    dd 0xbf881f9f    ; 03110: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86480, 0x05000005    ; 03114: ds_load_b32 v5, v5 offset:25728
    dd 0xbf880f9f    ; 0311c: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x04000004    ; 03120: ds_load_b32 v4, v4 offset:25728
    dd 0xbfc60007    ; 03128: s_wait_dscnt 0x7
    dd 0x060c1c80    ; 0312c: v_add_f32_e32 v6, 0, v14
    dd 0xbfc60006    ; 03130: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 03134: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c0f06    ; 03138: v_add_f32_e32 v6, v6, v7
    dd 0xbfc60005    ; 0313c: s_wait_dscnt 0x5
    dd 0x060c1106    ; 03140: v_add_f32_e32 v6, v6, v8
    dd 0xbfc60004    ; 03144: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 03148: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060c1306    ; 0314c: v_add_f32_e32 v6, v6, v9
    dd 0xbfc60003    ; 03150: s_wait_dscnt 0x3
    dd 0x060c1506    ; 03154: v_add_f32_e32 v6, v6, v10
    dd 0xbfc60002    ; 03158: s_wait_dscnt 0x2
    dd 0xbf8700b1    ; 0315c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x060c1706    ; 03160: v_add_f32_e32 v6, v6, v11
    dd 0xbfc60001    ; 03164: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 03168: s_wait_alu depctr_vm_vsrc(1)
    dd 0x060a0b06    ; 0316c: v_add_f32_e32 v5, v6, v5
    dd 0xbfc60000    ; 03170: s_wait_dscnt 0x0
    dd 0xbf870001    ; 03174: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060a0905    ; 03178: v_add_f32_e32 v5, v5, v4
    dd 0xbfa00001    ; 0317c: s_branch 1
    dd 0x7e0a0280    ; 03180: v_mov_b32_e32 v5, 0
    dd 0x8c7e017e    ; 03184: s_or_b32 exec_lo, exec_lo, s1
    dd 0x4a060621    ; 03188: v_add_nc_u32_e32 v3, s33, v3
    dd 0xbf870001    ; 0318c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c880633    ; 03190: v_cmp_gt_i32_e32 vcc_lo, s51, v3
    dd 0x8b7e6a7e    ; 03194: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5001d    ; 03198: s_cbranch_execz 29
    dd 0xbe8100ff, 0x000000ff    ; 0319c: s_mov_b32 s1, 0xff
    dd 0xbf88ff83    ; 031a4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf212080, 0x00000001, 0x04400207    ; 031a8: v_dual_mov_b32 v7, 0 :: v_dual_bitop2_b32 v4, s1, v2 bitop3:0x40
    dd 0x7c9a0ac1    ; 031b4: v_cmp_ne_u32_e32 vcc_lo, -1, v5
    dd 0xbe9f0080    ; 031b8: s_mov_b32 s31, 0
    dd 0xbf8704a9    ; 031bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd6fa0002, 0x00791503    ; 031c0: v_mad_nc_u64_u32 v[2:3], v3, 10, s[30:31]
    dd 0xbe8100ff, 0x7fc00000    ; 031c8: s_mov_b32 s1, 0x7fc00000
    dd 0xcf449082, 0x00040001, 0x086a0506    ; 031d0: v_dual_lshlrev_b32 v6, 2, v4 :: v_dual_cndmask_b32 v8, s1, v5, vcc_lo
    dd 0xbf870092    ; 031dc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x0099ff02, 0x00000068    ; 031e0: v_mad_nc_u64_u32 v[4:5], v2, 0x68, s[38:39]
    dd 0xd60b0005, 0x0415ff03, 0x00000068    ; 031ec: v_mad_u32_u24 v5, v3, 0x68, v5
    dd 0xbf870001    ; 031f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040d04    ; 031fc: v_add_nc_u64_e32 v[2:3], v[4:5], v[6:7]
    dd 0xbf880f9f    ; 03200: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000002    ; 03204: global_store_b32 v[2:3], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 03210: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03214: s_or_b32 exec_lo, exec_lo, s0
    dd 0x7e000500    ; 03218: v_readfirstlane_b32 s0, v0
    dd 0x7e000000    ; 0321c: v_nop
    dd 0x300c3684    ; 03220: v_lshlrev_b32_e32 v6, 4, v27
    dd 0x85018600    ; 03224: s_lshr_b32 s1, s0, 6
    dd 0xbf11803c    ; 03228: s_cmp_lg_u64 s[60:61], 0
    dd 0x980a80c1    ; 0322c: s_cselect_b32 s10, -1, 0
    dd 0xbf06891e    ; 03230: s_cmp_eq_u32 s30, 9
    dd 0x980b80c1    ; 03234: s_cselect_b32 s11, -1, 0
    dd 0xbf870009    ; 03238: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b070a0b    ; 0323c: s_and_b32 s7, s11, s10
    dd 0xbf0c8500    ; 03240: s_bitcmp0_b32 s0, 5
    dd 0x980880c1    ; 03244: s_cselect_b32 s8, -1, 0
    dd 0x81022101    ; 03248: s_add_co_i32 s2, s1, s33
    dd 0x8b010807    ; 0324c: s_and_b32 s1, s7, s8
    dd 0xbf043302    ; 03250: s_cmp_lt_i32 s2, s51
    dd 0x980980c1    ; 03254: s_cselect_b32 s9, -1, 0
    dd 0x84008400    ; 03258: s_lshl_b32 s0, s0, 4
    dd 0x8b030901    ; 0325c: s_and_b32 s3, s1, s9
    dd 0x8b06ff00, 0x00000c00    ; 03260: s_and_b32 s6, s0, 0xc00
    dd 0x8b007e03    ; 03268: s_and_b32 s0, s3, exec_lo
    dd 0xbfa10007    ; 0326c: s_cbranch_scc0 7
    dd 0xbf88ff83    ; 03270: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a040c06    ; 03274: v_add_nc_u32_e32 v2, s6, v6
    dd 0xbf880f9f    ; 03278: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c0000, 0x00001202    ; 0327c: ds_store_b128 v2, v[18:21]
    dd 0xdb7c0200, 0x00001602    ; 03284: ds_store_b128 v2, v[22:25] offset:512
    dd 0xbfc90000    ; 0328c: s_wait_storecnt_dscnt 0x0
    dd 0xbf068080    ; 03290: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 03294: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 03298: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 0329c: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 032a0: s_barrier_signal -3
    dd 0xbf94fffd    ; 032a4: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 032a8: global_inv scope:SCOPE_SE
    dd 0x7e000500    ; 032b4: v_readfirstlane_b32 s0, v0
    dd 0x85008600    ; 032b8: s_lshr_b32 s0, s0, 6
    dd 0xbf870499    ; 032bc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81002100    ; 032c0: s_add_co_i32 s0, s0, s33
    dd 0xbf033300    ; 032c4: s_cmp_ge_i32 s0, s51
    dd 0xbfa20088    ; 032c8: s_cbranch_scc1 136
    dd 0xbe810080    ; 032cc: s_mov_b32 s1, 0
    dd 0x7e080500    ; 032d0: v_readfirstlane_b32 s4, v0
    dd 0xaa80ff00, 0x00000410    ; 032d4: s_mul_u64 s[0:1], s[0:1], 0x410
    dd 0x850c8604    ; 032dc: s_lshr_b32 s12, s4, 6
    dd 0xbf0c8504    ; 032e0: s_bitcmp0_b32 s4, 5
    dd 0xa9840026    ; 032e4: s_add_nc_u64 s[4:5], s[38:39], s[0:1]
    dd 0x980080c1    ; 032e8: s_cselect_b32 s0, -1, 0
    dd 0x810c210c    ; 032ec: s_add_co_i32 s12, s12, s33
    dd 0x8b00000a    ; 032f0: s_and_b32 s0, s10, s0
    dd 0xbf8704b9    ; 032f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0x8b00000b    ; 032f8: s_and_b32 s0, s11, s0
    dd 0xbf0a330c    ; 032fc: s_cmp_lt_u32 s12, s51
    dd 0x980180c1    ; 03300: s_cselect_b32 s1, -1, 0
    dd 0x8b000100    ; 03304: s_and_b32 s0, s0, s1
    dd 0xbf870009    ; 03308: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 0330c: s_and_b32 s0, s0, exec_lo
    dd 0xbfa1007f    ; 03310: s_cbranch_scc0 127
    dd 0xbf88ff83    ; 03314: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7010102, 0x0201211b    ; 03318: v_sub_co_u32 v2, s1, v27, 16
    dd 0x4a063688    ; 03320: v_add_nc_u32_e32 v3, 8, v27
    dd 0xd44c0000, 0x02023698    ; 03324: v_cmp_gt_u32_e64 s0, 24, v27
    dd 0x7c98369a    ; 0332c: v_cmp_gt_u32_e32 vcc_lo, 26, v27
    dd 0xca100080, 0x08080080    ; 03330: v_dual_mov_b32 v8, 0 :: v_dual_mov_b32 v9, 0
    dd 0xca100080, 0x0a0a0080    ; 03338: v_dual_mov_b32 v10, 0 :: v_dual_mov_b32 v11, 0
    dd 0xca100080, 0x0c0c0080    ; 03340: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0e0e0080    ; 03348: v_dual_mov_b32 v14, 0 :: v_dual_mov_b32 v15, 0
    dd 0xca100080, 0x10040080    ; 03350: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v5, 0
    dd 0xcf209080, 0x0000011b, 0x02000211    ; 03358: v_dual_mov_b32 v17, 0 :: v_dual_cndmask_b32 v2, v27, v2, s0
    dd 0xbf870001    ; 03364: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd5010002, 0x00060702    ; 03368: v_cndmask_b32_e64 v2, v2, v3, s1
    dd 0xbe81206a    ; 03370: s_and_saveexec_b32 s1, vcc_lo
    dd 0xbfa50024    ; 03374: s_cbranch_execz 36
    dd 0x7e060280    ; 03378: v_mov_b32_e32 v3, 0
    dd 0xbf870001    ; 0337c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652001c, 0x00110502    ; 03380: v_lshl_add_u64 v[28:29], v[2:3], 2, s[4:5]
    dd 0xbf880f9f    ; 03388: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 0338c: s_clause 0x9
    dd 0xee05007c, 0x00080008, 0x0000001c    ; 03390: global_load_b32 v8, v[28:29], off scope:SCOPE_DEV
    dd 0xee05007c, 0x00080009, 0x0000681c    ; 0339c: global_load_b32 v9, v[28:29], off offset:104 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000a, 0x0000d01c    ; 033a8: global_load_b32 v10, v[28:29], off offset:208 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000b, 0x0001381c    ; 033b4: global_load_b32 v11, v[28:29], off offset:312 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000c, 0x0001a01c    ; 033c0: global_load_b32 v12, v[28:29], off offset:416 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000d, 0x0002081c    ; 033cc: global_load_b32 v13, v[28:29], off offset:520 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000e, 0x0002701c    ; 033d8: global_load_b32 v14, v[28:29], off offset:624 scope:SCOPE_DEV
    dd 0xee05007c, 0x0008000f, 0x0002d81c    ; 033e4: global_load_b32 v15, v[28:29], off offset:728 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080010, 0x0003401c    ; 033f0: global_load_b32 v16, v[28:29], off offset:832 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080011, 0x0003a81c    ; 033fc: global_load_b32 v17, v[28:29], off offset:936 scope:SCOPE_DEV
    dd 0xbfc50000    ; 03408: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0340c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbe812000    ; 03410: s_and_saveexec_b32 s1, s0
    dd 0xbfa50008    ; 03414: s_cbranch_execz 8
    dd 0x7e060280    ; 03418: v_mov_b32_e32 v3, 0
    dd 0xbf870001    ; 0341c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6520002, 0x00f90502    ; 03420: v_lshl_add_u64 v[2:3], v[2:3], 2, s[62:63]
    dd 0xbf880f9f    ; 03428: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x00000005, 0x00000002    ; 0342c: global_load_b32 v5, v[2:3], off
    dd 0xbfc50000    ; 03438: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0343c: s_or_b32 exec_lo, exec_lo, s1
    dd 0x7e0e0280    ; 03440: v_mov_b32_e32 v7, 0
    dd 0xbf880f83    ; 03444: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee058040, 0x00000002, 0x00000007    ; 03448: global_load_b96 v[2:4], v7, s[64:65]
    dd 0xbfc50000    ; 03454: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 03458: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5001a    ; 0345c: s_cbranch_execz 26
    dd 0xbfc0000a    ; 03460: s_wait_loadcnt 0xa
    dd 0xbf88ff83    ; 03464: s_wait_alu depctr_vm_vsrc(0)
    dd 0x060e1080    ; 03468: v_add_f32_e32 v7, 0, v8
    dd 0xbfc00009    ; 0346c: s_wait_loadcnt 0x9
    dd 0xbf8700a1    ; 03470: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f09    ; 03474: v_add_f32_e32 v7, v9, v7
    dd 0xbfc00008    ; 03478: s_wait_loadcnt 0x8
    dd 0x060e0f0a    ; 0347c: v_add_f32_e32 v7, v10, v7
    dd 0xbfc00007    ; 03480: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 03484: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f0b    ; 03488: v_add_f32_e32 v7, v11, v7
    dd 0xbfc00006    ; 0348c: s_wait_loadcnt 0x6
    dd 0x060e0f0c    ; 03490: v_add_f32_e32 v7, v12, v7
    dd 0xbfc00005    ; 03494: s_wait_loadcnt 0x5
    dd 0xbf8700a1    ; 03498: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f0d    ; 0349c: v_add_f32_e32 v7, v13, v7
    dd 0xbfc00004    ; 034a0: s_wait_loadcnt 0x4
    dd 0x060e0f0e    ; 034a4: v_add_f32_e32 v7, v14, v7
    dd 0xbfc00003    ; 034a8: s_wait_loadcnt 0x3
    dd 0xbf8700a1    ; 034ac: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x060e0f0f    ; 034b0: v_add_f32_e32 v7, v15, v7
    dd 0xbfc00002    ; 034b4: s_wait_loadcnt 0x2
    dd 0x060e0f10    ; 034b8: v_add_f32_e32 v7, v16, v7
    dd 0xbfc00001    ; 034bc: s_wait_loadcnt 0x1
    dd 0xbf870001    ; 034c0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x060e0f11    ; 034c4: v_add_f32_e32 v7, v17, v7
    dd 0x8c7e007e    ; 034c8: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf870001    ; 034cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd7600000, 0x02013107    ; 034d0: v_readlane_b32 s0, v7, 24
    dd 0xd7600001, 0x02013307    ; 034d8: v_readlane_b32 s1, v7, 25
    dd 0xa200ff00, 0x384ccccd    ; 034e0: s_mul_f32 s0, s0, 0x384ccccd
    dd 0xbfa0003f    ; 034e8: s_branch 63
    dd 0xbf88ff83    ; 034ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x02020080    ; 034f0: v_dual_mov_b32 v2, 0 :: v_dual_mov_b32 v3, 0
    dd 0xca100080, 0x04060080    ; 034f8: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v7, 0
    dd 0xbe800080    ; 03500: s_mov_b32 s0, 0
    dd 0x7e0a0280    ; 03504: v_mov_b32_e32 v5, 0
    dd 0xbe810080    ; 03508: s_mov_b32 s1, 0
    dd 0xbfa00036    ; 0350c: s_branch 54
    dd 0xbf88ff83    ; 03510: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x07020080    ; 03514: v_dual_mov_b32 v7, 0 :: v_dual_mov_b32 v2, 0
    dd 0xbe80007e    ; 0351c: s_mov_b32 s0, exec_lo
    dd 0x7d98368a    ; 03520: v_cmpx_gt_u32_e32 10, v27
    dd 0xbfa50005    ; 03524: s_cbranch_execz 5
    dd 0x1604369a    ; 03528: v_mul_u32_u24_e32 v2, 26, v27
    dd 0xbf880f9f    ; 0352c: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x00090002, 0x00006402    ; 03530: global_load_b32 v2, v2, s[4:5] offset:100 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 0353c: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 03540: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbfc00000    ; 03544: s_wait_loadcnt 0x0
    dd 0xd7600001, 0x02010102    ; 03548: v_readlane_b32 s1, v2, 0
    dd 0xd7600004, 0x02010302    ; 03550: v_readlane_b32 s4, v2, 1
    dd 0xd7600005, 0x02010502    ; 03558: v_readlane_b32 s5, v2, 2
    dd 0xd760000a, 0x02010702    ; 03560: v_readlane_b32 s10, v2, 3
    dd 0xbe800080    ; 03568: s_mov_b32 s0, 0
    dd 0xd760000b, 0x02010902    ; 0356c: v_readlane_b32 s11, v2, 4
    dd 0xa0018001    ; 03574: s_add_f32 s1, s1, 0
    dd 0xd760000c, 0x02010b02    ; 03578: v_readlane_b32 s12, v2, 5
    dd 0xd760000d, 0x02010d02    ; 03580: v_readlane_b32 s13, v2, 6
    dd 0xd760000e, 0x02010f02    ; 03588: v_readlane_b32 s14, v2, 7
    dd 0xa0010401    ; 03590: s_add_f32 s1, s1, s4
    dd 0xd7600004, 0x02011102    ; 03594: v_readlane_b32 s4, v2, 8
    dd 0xd760000f, 0x02011302    ; 0359c: v_readlane_b32 s15, v2, 9
    dd 0x7e0a0280    ; 035a4: v_mov_b32_e32 v5, 0
    dd 0xa0010501    ; 035a8: s_add_f32 s1, s1, s5
    dd 0xbf88ff83    ; 035ac: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf208080, 0x00000080, 0x02000004    ; 035b0: v_dual_mov_b32 v4, 0 :: v_dual_mov_b32 v2, 0
    dd 0x7e060280    ; 035bc: v_mov_b32_e32 v3, 0
    dd 0xa0010a01    ; 035c0: s_add_f32 s1, s1, s10
    dd 0xbf87059b    ; 035c4: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0010b01    ; 035c8: s_add_f32 s1, s1, s11
    dd 0xa0010c01    ; 035cc: s_add_f32 s1, s1, s12
    dd 0xbf87059b    ; 035d0: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0010d01    ; 035d4: s_add_f32 s1, s1, s13
    dd 0xa0010e01    ; 035d8: s_add_f32 s1, s1, s14
    dd 0xbf87059b    ; 035dc: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0010401    ; 035e0: s_add_f32 s1, s1, s4
    dd 0xa0010f01    ; 035e4: s_add_f32 s1, s1, s15
    dd 0xbf068080    ; 035e8: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 035ec: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 035f0: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 035f4: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 035f8: s_barrier_signal -3
    dd 0x8b037e03    ; 035fc: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10145    ; 03600: s_cbranch_scc0 325
    dd 0xa0010030    ; 03604: s_add_f32 s1, s48, s0
    dd 0xbe830080    ; 03608: s_mov_b32 s3, 0
    dd 0x360c0098    ; 0360c: v_and_b32_e32 v6, 24, v0
    dd 0xaa82ff02, 0x00000060    ; 03610: s_mul_u64 s[2:3], s[2:3], 0x60
    dd 0xa204ff01, 0x4f800000    ; 03618: s_mul_f32 s4, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 03620: s_cmp_lt_f32 s1, 0xf800000
    dd 0xbf8704b1    ; 03628: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd44a0000, 0x02020c90    ; 0362c: v_cmp_eq_u32_e64 s0, 16, v6
    dd 0xa982023a    ; 03634: s_add_nc_u64 s[2:3], s[58:59], s[2:3]
    dd 0x98040104    ; 03638: s_cselect_b32 s4, s4, s1
    dd 0xd6880005, 0x02010004    ; 0363c: v_s_sqrt_f32 s5, s4
    dd 0xd47e0006, 0x0201fe04, 0x00000260    ; 03644: v_cmp_class_f32_e64 s6, s4, 0x260
    dd 0xbe870004    ; 03650: s_mov_b32 s7, s4
    dd 0xbe880004    ; 03654: s_mov_b32 s8, s4
    dd 0xbf870495    ; 03658: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8109c105    ; 0365c: s_add_co_i32 s9, s5, -1
    dd 0x8d0aff09, 0x80000000    ; 03660: s_xor_b32 s10, s9, 0x80000000
    dd 0xbf870599    ; 03668: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa387050a    ; 0366c: s_fmac_f32 s7, s10, s5
    dd 0xbf438007    ; 03670: s_cmp_le_f32 s7, 0
    dd 0x98070509    ; 03674: s_cselect_b32 s7, s9, s5
    dd 0x81098105    ; 03678: s_add_co_i32 s9, s5, 1
    dd 0xbf870499    ; 0367c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d0aff09, 0x80000000    ; 03680: s_xor_b32 s10, s9, 0x80000000
    dd 0xa388050a    ; 03688: s_fmac_f32 s8, s10, s5
    dd 0xbf8705cb    ; 0368c: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf448008    ; 03690: s_cmp_gt_f32 s8, 0
    dd 0x98050709    ; 03694: s_cselect_b32 s5, s9, s7
    dd 0xbf41ff01, 0x0f800000    ; 03698: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff05, 0x37800000    ; 036a0: s_mul_f32 s1, s5, 0x37800000
    dd 0x98010501    ; 036a8: s_cselect_b32 s1, s1, s5
    dd 0xbf078006    ; 036ac: s_cmp_lg_u32 s6, 0
    dd 0x98010104    ; 036b0: s_cselect_b32 s1, s4, s1
    dd 0xbf870149    ; 036b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_2)
    dd 0xd6fc7c06, 0x03c80201    ; 036b8: v_div_scale_f32 v6, null, s1, s1, 1.0
    dd 0xbfc0000a    ; 036c0: s_wait_loadcnt 0xa
    dd 0xd6fc6a08, 0x03c802f2    ; 036c4: v_div_scale_f32 v8, vcc_lo, 1.0, s1, 1.0
    dd 0xbfc00009    ; 036cc: s_wait_loadcnt 0x9
    dd 0x7e125506    ; 036d0: v_rcp_f32_e32 v9, v6
    dd 0x7e000000    ; 036d4: v_nop
    dd 0x3a0c0cff, 0x80000000    ; 036d8: v_xor_b32_e32 v6, 0x80000000, v6
    dd 0xbfc00008    ; 036e0: s_wait_loadcnt 0x8
    dd 0xbf870085    ; 036e4: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd613000a, 0x03ca1306    ; 036e8: v_fma_f32 v10, v6, v9, 1.0
    dd 0xbf870091    ; 036f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5612130a    ; 036f4: v_fmac_f32_e32 v9, v10, v9
    dd 0x10141308    ; 036f8: v_mul_f32_e32 v10, v8, v9
    dd 0xbfc00007    ; 036fc: s_wait_loadcnt 0x7
    dd 0xbf870091    ; 03700: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613000b, 0x04221506    ; 03704: v_fma_f32 v11, v6, v10, v8
    dd 0x5614130b    ; 0370c: v_fmac_f32_e32 v10, v11, v9
    dd 0xbf870091    ; 03710: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56101506    ; 03714: v_fmac_f32_e32 v8, v6, v10
    dd 0xd6370006, 0x042a1308    ; 03718: v_div_fmas_f32 v6, v8, v9, v10
    dd 0xbf870091    ; 03720: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270006, 0x03c80306    ; 03724: v_div_fixup_f32 v6, v6, s1, 1.0
    dd 0x100c0d07    ; 0372c: v_mul_f32_e32 v6, v7, v6
    dd 0xbe812000    ; 03730: s_and_saveexec_b32 s1, s0
    dd 0xbfa50058    ; 03734: s_cbranch_execz 88
    dd 0xbe80007e    ; 03738: s_mov_b32 s0, exec_lo
    dd 0x7d923693    ; 0373c: v_cmpx_lt_u32_e32 19, v27
    dd 0x8d04007e    ; 03740: s_xor_b32 s4, exec_lo, s0
    dd 0xbfa50027    ; 03744: s_cbranch_execz 39
    dd 0xbfc00000    ; 03748: s_wait_loadcnt 0x0
    dd 0x10060706    ; 0374c: v_mul_f32_e32 v3, v6, v3
    dd 0xbf8700a1    ; 03750: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06060705    ; 03754: v_add_f32_e32 v3, v5, v3
    dd 0xbf88ff83    ; 03758: s_wait_alu depctr_vm_vsrc(0)
    dd 0x100e06ff, 0xbfb8aa3b    ; 0375c: v_mul_f32_e32 v7, 0xbfb8aa3b, v3
    dd 0x7c3c06ff, 0x42ce8ed0    ; 03764: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v3
    dd 0xd41b0000, 0x020206ff, 0xc2b17218    ; 0376c: v_cmp_ngt_f32_e64 s0, 0xc2b17218, v3
    dd 0xbf870123    ; 03778: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6130008, 0x841dff03, 0xbfb8aa3b    ; 0377c: v_fma_f32 v8, v3, 0xbfb8aa3b, -v7
    dd 0x7e124707    ; 03788: v_rndne_f32_e32 v9, v7
    dd 0x58061103, 0xb2a5705f    ; 0378c: v_fmamk_f32 v3, v3, 0xb2a5705f, v8
    dd 0xbf870122    ; 03794: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0x080e1307    ; 03798: v_sub_f32_e32 v7, v7, v9
    dd 0x7e101109    ; 0379c: v_cvt_i32_f32_e32 v8, v9
    dd 0x06060707    ; 037a0: v_add_f32_e32 v3, v7, v3
    dd 0xbf8702a1    ; 037a4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e064b03    ; 037a8: v_exp_f32_e32 v3, v3
    dd 0x7e000000    ; 037ac: v_nop
    dd 0xd71c0003, 0x02021103    ; 037b0: v_ldexp_f32 v3, v3, v8
    dd 0xbf870091    ; 037b8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02060680    ; 037bc: v_cndmask_b32_e32 v3, 0, v3, vcc_lo
    dd 0xd5010003, 0x000206ff, 0x7f800000    ; 037c0: v_cndmask_b32_e64 v3, 0x7f800000, v3, s0
    dd 0xbf870091    ; 037cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060606f2    ; 037d0: v_add_f32_e32 v3, 1.0, v3
    dd 0x7e065503    ; 037d4: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 037d8: v_nop
    dd 0xbf870005    ; 037dc: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x060e0703    ; 037e0: v_add_f32_e32 v7, v3, v3
    dd 0xbe843004    ; 037e4: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50026    ; 037e8: s_cbranch_execz 38
    dd 0xbfc00000    ; 037ec: s_wait_loadcnt 0x0
    dd 0x10040d02    ; 037f0: v_mul_f32_e32 v2, v2, v6
    dd 0xbf870091    ; 037f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040505    ; 037f8: v_add_f32_e32 v2, v5, v2
    dd 0x100604ff, 0xbfb8aa3b    ; 037fc: v_mul_f32_e32 v3, 0xbfb8aa3b, v2
    dd 0x7c3c04ff, 0x42ce8ed0    ; 03804: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v2
    dd 0xd41b0000, 0x020204ff, 0xc2b17218    ; 0380c: v_cmp_ngt_f32_e64 s0, 0xc2b17218, v2
    dd 0xbf88ff83    ; 03818: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf8700a3    ; 0381c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130007, 0x840dff02, 0xbfb8aa3b    ; 03820: v_fma_f32 v7, v2, 0xbfb8aa3b, -v3
    dd 0x7e104703    ; 0382c: v_rndne_f32_e32 v8, v3
    dd 0xc88a0f02, 0x02021103, 0xb2a5705f    ; 03830: v_dual_fmamk_f32 v2, v2, 0xb2a5705f, v7 :: v_dual_sub_f32 v3, v3, v8
    dd 0x7e0e1108    ; 0383c: v_cvt_i32_f32_e32 v7, v8
    dd 0xbf870092    ; 03840: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040503    ; 03844: v_add_f32_e32 v2, v3, v2
    dd 0x7e044b02    ; 03848: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 0384c: v_nop
    dd 0xbf870095    ; 03850: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0002, 0x02020f02    ; 03854: v_ldexp_f32 v2, v2, v7
    dd 0x02040480    ; 0385c: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0xbf870091    ; 03860: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 03864: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0x060404f2    ; 03870: v_add_f32_e32 v2, 1.0, v2
    dd 0xbf8702a1    ; 03874: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e045502    ; 03878: v_rcp_f32_e32 v2, v2
    dd 0x7e000000    ; 0387c: v_nop
    dd 0x060e0431    ; 03880: v_add_f32_e32 v7, s49, v2
    dd 0x8c7e047e    ; 03884: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf880f9f    ; 03888: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x03810000, 0xffffc01b    ; 0388c: global_store_b32 v27, v7, s[2:3] offset:-64 scale_offset
    dd 0xbfc50000    ; 03898: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 0389c: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbf870009    ; 038a0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe81007e    ; 038a4: s_mov_b32 s1, exec_lo
    dd 0x7d983690    ; 038a8: v_cmpx_gt_u32_e32 16, v27
    dd 0xbfa50097    ; 038ac: s_cbranch_execz 151
    dd 0xbfc00000    ; 038b0: s_wait_loadcnt 0x0
    dd 0x10040906    ; 038b4: v_mul_f32_e32 v2, v6, v4
    dd 0xbf048132    ; 038b8: s_cmp_lt_i32 s50, 1
    dd 0xbf870091    ; 038bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040505    ; 038c0: v_add_f32_e32 v2, v5, v2
    dd 0x7e0602fa, 0xff000002    ; 038c4: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 038cc: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 038d4: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 038dc: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870092    ; 038e4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0003, 0x04160903    ; 038e8: v_max3_num_f32 v3, v3, v4, v5
    dd 0x2c060d03    ; 038f0: v_max_num_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 038f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08040702    ; 038f8: v_sub_f32_e32 v2, v2, v3
    dd 0x100604ff, 0x3fb8aa3b    ; 038fc: v_mul_f32_e32 v3, 0x3fb8aa3b, v2
    dd 0x7c3604ff, 0xc2ce8ed0    ; 03904: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v2
    dd 0xd41e0000, 0x020204ff, 0x42b17218    ; 0390c: v_cmp_nlt_f32_e64 s0, 0x42b17218, v2
    dd 0xbf8700a3    ; 03918: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x840dff02, 0x3fb8aa3b    ; 0391c: v_fma_f32 v4, v2, 0x3fb8aa3b, -v3
    dd 0x7e0a4703    ; 03928: v_rndne_f32_e32 v5, v3
    dd 0xc88a0902, 0x02020b03, 0x32a5705f    ; 0392c: v_dual_fmamk_f32 v2, v2, 0x32a5705f, v4 :: v_dual_sub_f32 v3, v3, v5
    dd 0x7e081105    ; 03938: v_cvt_i32_f32_e32 v4, v5
    dd 0xbf870092    ; 0393c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06040503    ; 03940: v_add_f32_e32 v2, v3, v2
    dd 0x7e044b02    ; 03944: v_exp_f32_e32 v2, v2
    dd 0x7e000000    ; 03948: v_nop
    dd 0xbf870095    ; 0394c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0002, 0x02020902    ; 03950: v_ldexp_f32 v2, v2, v4
    dd 0x02040480    ; 03958: v_cndmask_b32_e32 v2, 0, v2, vcc_lo
    dd 0xbf870091    ; 0395c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010002, 0x000204ff, 0x7f800000    ; 03960: v_cndmask_b32_e64 v2, 0x7f800000, v2, s0
    dd 0x7e0602fa, 0xff000002    ; 0396c: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 03974: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 0397c: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 03984: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 0398c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060903    ; 03990: v_add_f32_e32 v3, v3, v4
    dd 0x06060b03    ; 03994: v_add_f32_e32 v3, v3, v5
    dd 0xbf870091    ; 03998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060d03    ; 0399c: v_add_f32_e32 v3, v3, v6
    dd 0x7e065503    ; 039a0: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 039a4: v_nop
    dd 0xbf870095    ; 039a8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040702    ; 039ac: v_mul_f32_e32 v2, v2, v3
    dd 0x06040431    ; 039b0: v_add_f32_e32 v2, s49, v2
    dd 0xbfa20051    ; 039b4: s_cbranch_scc1 81
    dd 0xbf8701c1    ; 039b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xca100102, 0x03040102    ; 039bc: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0x7e0a0302    ; 039c4: v_mov_b32_e32 v5, v2
    dd 0xbf068132    ; 039c8: s_cmp_eq_u32 s50, 1
    dd 0x7e0c0302    ; 039cc: v_mov_b32_e32 v6, v2
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 039d0: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 039dc: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 039e8: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xbf870194    ; 039f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 039f8: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0x06060903    ; 03a04: v_add_f32_e32 v3, v3, v4
    dd 0xbf870091    ; 03a08: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 03a0c: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 03a10: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 03a14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060631    ; 03a18: v_add_f32_e32 v3, s49, v3
    dd 0x7e065503    ; 03a1c: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 03a20: v_nop
    dd 0xbf870005    ; 03a24: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10040702    ; 03a28: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa20033    ; 03a2c: s_cbranch_scc1 51
    dd 0x8100c132    ; 03a30: s_add_co_i32 s0, s50, -1
    dd 0xbf8701d1    ; 03a34: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e0602fa, 0xff000002    ; 03a38: v_mov_b32_dpp v3, v2 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff005502    ; 03a40: v_mov_b32_dpp v4, v2 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0a02fa, 0xff00aa02    ; 03a48: v_mov_b32_dpp v5, v2 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0c02fa, 0xff00ff02    ; 03a50: v_mov_b32_dpp v6, v2 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x8100c100    ; 03a58: s_add_co_i32 s0, s0, -1
    dd 0x06060903    ; 03a5c: v_add_f32_e32 v3, v3, v4
    dd 0xbf068000    ; 03a60: s_cmp_eq_u32 s0, 0
    dd 0xbf870091    ; 03a64: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060b03    ; 03a68: v_add_f32_e32 v3, v3, v5
    dd 0x06060d03    ; 03a6c: v_add_f32_e32 v3, v3, v6
    dd 0xbf870091    ; 03a70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060631    ; 03a74: v_add_f32_e32 v3, s49, v3
    dd 0x7e065503    ; 03a78: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 03a7c: v_nop
    dd 0xbf870095    ; 03a80: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10040702    ; 03a84: v_mul_f32_e32 v2, v2, v3
    dd 0xca100102, 0x03040102    ; 03a88: v_dual_mov_b32 v3, v2 :: v_dual_mov_b32 v4, v2
    dd 0xca100102, 0x05060102    ; 03a90: v_dual_mov_b32 v5, v2 :: v_dual_mov_b32 v6, v2
    dd 0xbf870192    ; 03a98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0003, 0x03fdff03, 0x32103210    ; 03a9c: v_permlane16_b32 v3, v3, 0x32103210, 0x32103210
    dd 0xd65b0004, 0x03fdff04, 0x76547654    ; 03aa8: v_permlane16_b32 v4, v4, 0x76547654, 0x76547654
    dd 0xbf870213    ; 03ab4: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd65b0005, 0x03fdff05, 0xba98ba98    ; 03ab8: v_permlane16_b32 v5, v5, 0xba98ba98, 0xba98ba98
    dd 0xd65b0006, 0x03fdff06, 0xfedcfedc    ; 03ac4: v_permlane16_b32 v6, v6, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870093    ; 03ad0: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060903    ; 03ad4: v_add_f32_e32 v3, v3, v4
    dd 0x06060b03    ; 03ad8: v_add_f32_e32 v3, v3, v5
    dd 0xbf870091    ; 03adc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06060d03    ; 03ae0: v_add_f32_e32 v3, v3, v6
    dd 0x06060631    ; 03ae4: v_add_f32_e32 v3, s49, v3
    dd 0xbf8702a1    ; 03ae8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e065503    ; 03aec: v_rcp_f32_e32 v3, v3
    dd 0x7e000000    ; 03af0: v_nop
    dd 0x10040702    ; 03af4: v_mul_f32_e32 v2, v2, v3
    dd 0xbfa1ffce    ; 03af8: s_cbranch_scc0 65486
    dd 0xbf880f9f    ; 03afc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x01010000, 0x0000201b    ; 03b00: global_store_b32 v27, v2, s[2:3] offset:32 scale_offset
    dd 0xbfc50000    ; 03b0c: s_wait_xcnt 0x0
    dd 0x8c7e017e    ; 03b10: s_or_b32 exec_lo, exec_lo, s1
    dd 0xbfa002eb    ; 03b14: s_branch 747
    dd 0x7e000500    ; 03b18: v_readfirstlane_b32 s0, v0
    dd 0x85028600    ; 03b1c: s_lshr_b32 s2, s0, 6
    dd 0xbf8704d9    ; 03b20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x81022102    ; 03b24: s_add_co_i32 s2, s2, s33
    dd 0xbf118042    ; 03b28: s_cmp_lg_u64 s[66:67], 0
    dd 0x980a80c1    ; 03b2c: s_cselect_b32 s10, -1, 0
    dd 0xbf043302    ; 03b30: s_cmp_lt_i32 s2, s51
    dd 0x980380c1    ; 03b34: s_cselect_b32 s3, -1, 0
    dd 0x8b03030a    ; 03b38: s_and_b32 s3, s10, s3
    dd 0xbf870009    ; 03b3c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b037e03    ; 03b40: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10162    ; 03b44: s_cbranch_scc0 354
    dd 0xbfc00000    ; 03b48: s_wait_loadcnt 0x0
    dd 0xcf451090, 0x00170090, 0x02001603    ; 03b4c: v_dual_lshlrev_b32 v3, 16, v23 :: v_dual_lshlrev_b32 v2, 16, v22
    dd 0xcf451090, 0x00130090, 0x04001205    ; 03b58: v_dual_lshlrev_b32 v5, 16, v19 :: v_dual_lshlrev_b32 v4, 16, v18
    dd 0x36122eff, 0xffff0000    ; 03b64: v_and_b32_e32 v9, 0xffff0000, v23
    dd 0x36102cff, 0xffff0000    ; 03b6c: v_and_b32_e32 v8, 0xffff0000, v22
    dd 0x361626ff, 0xffff0000    ; 03b74: v_and_b32_e32 v11, 0xffff0000, v19
    dd 0xbe8300ff, 0xffff0000    ; 03b7c: s_mov_b32 s3, 0xffff0000
    dd 0xbf8704b9    ; 03b84: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00190003, 0x0a40120d    ; 03b88: v_dual_lshlrev_b32 v13, 16, v25 :: v_dual_bitop2_b32 v10, s3, v18 bitop3:0x40
    dd 0xcf451090, 0x00180090, 0x0f00150c    ; 03b94: v_dual_lshlrev_b32 v12, 16, v24 :: v_dual_lshlrev_b32 v15, 16, v21
    dd 0xbe8300ff, 0xffff0000    ; 03ba0: s_mov_b32 s3, 0xffff0000
    dd 0xcf452090, 0x00140003, 0x1140190e    ; 03ba8: v_dual_lshlrev_b32 v14, 16, v20 :: v_dual_bitop2_b32 v17, s3, v25 bitop3:0x40
    dd 0x362030ff, 0xffff0000    ; 03bb4: v_and_b32_e32 v16, 0xffff0000, v24
    dd 0x36262aff, 0xffff0000    ; 03bbc: v_and_b32_e32 v19, 0xffff0000, v21
    dd 0x362428ff, 0xffff0000    ; 03bc4: v_and_b32_e32 v18, 0xffff0000, v20
    dd 0xa204ff01, 0x394ccccd    ; 03bcc: s_mul_f32 s4, s1, 0x394ccccd
    dd 0xbe830080    ; 03bd4: s_mov_b32 s3, 0
    dd 0xbf87059a    ; 03bd8: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0040430    ; 03bdc: s_add_f32 s4, s48, s4
    dd 0xa205ff04, 0x4f800000    ; 03be0: s_mul_f32 s5, s4, 0x4f800000
    dd 0xbf41ff04, 0x0f800000    ; 03be8: s_cmp_lt_f32 s4, 0xf800000
    dd 0xbf87049a    ; 03bf0: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98050405    ; 03bf4: s_cselect_b32 s5, s5, s4
    dd 0xd688000b, 0x02010005    ; 03bf8: v_s_sqrt_f32 s11, s5
    dd 0xd47e000c, 0x0201fe05, 0x00000260    ; 03c00: v_cmp_class_f32_e64 s12, s5, 0x260
    dd 0xbe8d0005    ; 03c0c: s_mov_b32 s13, s5
    dd 0xbe8e0005    ; 03c10: s_mov_b32 s14, s5
    dd 0xbf870495    ; 03c14: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x810fc10b    ; 03c18: s_add_co_i32 s15, s11, -1
    dd 0x8d10ff0f, 0x80000000    ; 03c1c: s_xor_b32 s16, s15, 0x80000000
    dd 0xbf870599    ; 03c24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa38d0b10    ; 03c28: s_fmac_f32 s13, s16, s11
    dd 0xbf43800d    ; 03c2c: s_cmp_le_f32 s13, 0
    dd 0x980d0b0f    ; 03c30: s_cselect_b32 s13, s15, s11
    dd 0x810f810b    ; 03c34: s_add_co_i32 s15, s11, 1
    dd 0xbf870499    ; 03c38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8d10ff0f, 0x80000000    ; 03c3c: s_xor_b32 s16, s15, 0x80000000
    dd 0xa38e0b10    ; 03c44: s_fmac_f32 s14, s16, s11
    dd 0xbf8705cb    ; 03c48: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_3) | instid1(SALU_CYCLE_3)
    dd 0xbf44800e    ; 03c4c: s_cmp_gt_f32 s14, 0
    dd 0x980b0d0f    ; 03c50: s_cselect_b32 s11, s15, s13
    dd 0xbf41ff04, 0x0f800000    ; 03c54: s_cmp_lt_f32 s4, 0xf800000
    dd 0xa204ff0b, 0x37800000    ; 03c5c: s_mul_f32 s4, s11, 0x37800000
    dd 0x98040b04    ; 03c64: s_cselect_b32 s4, s4, s11
    dd 0x84008300    ; 03c68: s_lshl_b32 s0, s0, 3
    dd 0xbf870009    ; 03c6c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b00ff00, 0x00000100    ; 03c70: s_and_b32 s0, s0, 0x100
    dd 0xbf07800c    ; 03c78: s_cmp_lg_u32 s12, 0
    dd 0x98050405    ; 03c7c: s_cselect_b32 s5, s5, s4
    dd 0x8c042800    ; 03c80: s_or_b32 s4, s0, s40
    dd 0xbf88ff83    ; 03c84: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fc7c07, 0x03c80a05    ; 03c88: v_div_scale_f32 v7, null, s5, s5, 1.0
    dd 0xd6fc6a14, 0x03c80af2    ; 03c90: v_div_scale_f32 v20, vcc_lo, 1.0, s5, 1.0
    dd 0xbf11802e    ; 03c98: s_cmp_lg_u64 s[46:47], 0
    dd 0x7e2a5507    ; 03c9c: v_rcp_f32_e32 v21, v7
    dd 0x7e000000    ; 03ca0: v_nop
    dd 0x3a0e0eff, 0x80000000    ; 03ca4: v_xor_b32_e32 v7, 0x80000000, v7
    dd 0xbf870085    ; 03cac: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd6130016, 0x03ca2b07    ; 03cb0: v_fma_f32 v22, v7, v21, 1.0
    dd 0xbf870091    ; 03cb8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x562a2b16    ; 03cbc: v_fmac_f32_e32 v21, v22, v21
    dd 0x102c2b14    ; 03cc0: v_mul_f32_e32 v22, v20, v21
    dd 0xbf870091    ; 03cc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130017, 0x04522d07    ; 03cc8: v_fma_f32 v23, v7, v22, v20
    dd 0x562c2b17    ; 03cd0: v_fmac_f32_e32 v22, v23, v21
    dd 0xbf870091    ; 03cd4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282d07    ; 03cd8: v_fmac_f32_e32 v20, v7, v22
    dd 0xd6370007, 0x045a2b14    ; 03cdc: v_div_fmas_f32 v7, v20, v21, v22
    dd 0xbf870091    ; 03ce4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270014, 0x03c80b07    ; 03ce8: v_div_fixup_f32 v20, v7, s5, 1.0
    dd 0xcc284002, 0x12020514    ; 03cf0: v_pk_mul_f32 v[2:3], v[20:21], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284008, 0x12021114    ; 03cf8: v_pk_mul_f32 v[8:9], v[20:21], v[8:9] op_sel_hi:[0,1]
    dd 0xcc28400c, 0x12021914    ; 03d00: v_pk_mul_f32 v[12:13], v[20:21], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284010, 0x12022114    ; 03d08: v_pk_mul_f32 v[16:17], v[20:21], v[16:17] op_sel_hi:[0,1]
    dd 0xbf870214    ; 03d10: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284002, 0x1a020902    ; 03d14: v_pk_mul_f32 v[2:3], v[2:3], v[4:5]
    dd 0xcc284004, 0x1a021508    ; 03d1c: v_pk_mul_f32 v[4:5], v[8:9], v[10:11]
    dd 0xbf870214    ; 03d24: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400a, 0x1a021d0c    ; 03d28: v_pk_mul_f32 v[10:11], v[12:13], v[14:15]
    dd 0xcc28400c, 0x1a022510    ; 03d30: v_pk_mul_f32 v[12:13], v[16:17], v[18:19]
    dd 0xbf870214    ; 03d38: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00030090, 0x08000207    ; 03d3c: v_dual_lshrrev_b32 v7, 16, v3 :: v_dual_lshrrev_b32 v8, 16, v2
    dd 0xcf555090, 0x00050090, 0x0e000409    ; 03d48: v_dual_lshrrev_b32 v9, 16, v5 :: v_dual_lshrrev_b32 v14, 16, v4
    dd 0xbf870214    ; 03d54: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000b0090, 0x10000a0f    ; 03d58: v_dual_lshrrev_b32 v15, 16, v11 :: v_dual_lshrrev_b32 v16, 16, v10
    dd 0xcf555090, 0x000d0090, 0x12000c11    ; 03d64: v_dual_lshrrev_b32 v17, 16, v13 :: v_dual_lshrrev_b32 v18, 16, v12
    dd 0xbf870004    ; 03d70: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360e0e81    ; 03d74: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 03d78: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 03d7c: v_and_b32_e32 v9, 1, v9
    dd 0x361c1c81    ; 03d80: v_and_b32_e32 v14, 1, v14
    dd 0x361e1e81    ; 03d84: v_and_b32_e32 v15, 1, v15
    dd 0x36202081    ; 03d88: v_and_b32_e32 v16, 1, v16
    dd 0x36222281    ; 03d8c: v_and_b32_e32 v17, 1, v17
    dd 0x36242481    ; 03d90: v_and_b32_e32 v18, 1, v18
    dd 0xd6550007, 0x03fe0f03, 0x00007fff    ; 03d94: v_add3_u32 v7, v3, v7, 0x7fff
    dd 0xd6550008, 0x03fe1102, 0x00007fff    ; 03da0: v_add3_u32 v8, v2, v8, 0x7fff
    dd 0xd6550002, 0x03fe1305, 0x00007fff    ; 03dac: v_add3_u32 v2, v5, v9, 0x7fff
    dd 0xd6550004, 0x03fe1d04, 0x00007fff    ; 03db8: v_add3_u32 v4, v4, v14, 0x7fff
    dd 0xd6550009, 0x03fe1f0b, 0x00007fff    ; 03dc4: v_add3_u32 v9, v11, v15, 0x7fff
    dd 0xd655000a, 0x03fe210a, 0x00007fff    ; 03dd0: v_add3_u32 v10, v10, v16, 0x7fff
    dd 0xd6550005, 0x03fe230d, 0x00007fff    ; 03ddc: v_add3_u32 v5, v13, v17, 0x7fff
    dd 0xd655000b, 0x03fe250c, 0x00007fff    ; 03de8: v_add3_u32 v11, v12, v18, 0x7fff
    dd 0x360604ff, 0xffff0000    ; 03df4: v_and_b32_e32 v3, 0xffff0000, v2
    dd 0x360408ff, 0xffff0000    ; 03dfc: v_and_b32_e32 v2, 0xffff0000, v4
    dd 0xbf870214    ; 03e04: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 03e08: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360816ff, 0xffff0000    ; 03e10: v_and_b32_e32 v4, 0xffff0000, v11
    dd 0xbfa10018    ; 03e18: s_cbranch_scc0 24
    dd 0xcf555090, 0x00080090, 0x0d00070b    ; 03e1c: v_dual_lshrrev_b32 v11, 16, v8 :: v_dual_lshrrev_b32 v13, 16, v7
    dd 0xcf555090, 0x000a0090, 0x0f00090e    ; 03e28: v_dual_lshrrev_b32 v14, 16, v10 :: v_dual_lshrrev_b32 v15, 16, v9
    dd 0xaa8cff02, 0x00002800    ; 03e34: s_mul_u64 s[12:13], s[2:3], 0x2800
    dd 0xbf870192    ; 03e3c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38181702    ; 03e40: v_or_b32_e32 v12, v2, v11
    dd 0x381a1b03    ; 03e44: v_or_b32_e32 v13, v3, v13
    dd 0x840e8104    ; 03e48: s_lshl_b32 s14, s4, 1
    dd 0x381c1d04    ; 03e4c: v_or_b32_e32 v14, v4, v14
    dd 0xa98c0c2e    ; 03e50: s_add_nc_u64 s[12:13], s[46:47], s[12:13]
    dd 0xbe850003    ; 03e54: s_mov_b32 s5, s3
    dd 0x381e1f05    ; 03e58: v_or_b32_e32 v15, v5, v15
    dd 0xbe8f0003    ; 03e5c: s_mov_b32 s15, s3
    dd 0xbf870009    ; 03e60: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa98c0e0c    ; 03e64: s_add_nc_u64 s[12:13], s[12:13], s[14:15]
    dd 0xbf880f9f    ; 03e68: s_wait_alu depctr_va_vdst(0)
    dd 0xee07400c, 0x06000000, 0x0000003a    ; 03e6c: global_store_b128 v58, v[12:15], s[12:13]
    dd 0xbfa00001    ; 03e78: s_branch 1
    dd 0xbe850003    ; 03e7c: s_mov_b32 s5, s3
    dd 0xbf88ff83    ; 03e80: s_wait_alu depctr_vm_vsrc(0)
    dd 0x361a0eff, 0xffff0000    ; 03e84: v_and_b32_e32 v13, 0xffff0000, v7
    dd 0x361810ff, 0xffff0000    ; 03e8c: v_and_b32_e32 v12, 0xffff0000, v8
    dd 0x361212ff, 0xffff0000    ; 03e94: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361014ff, 0xffff0000    ; 03e9c: v_and_b32_e32 v8, 0xffff0000, v10
    dd 0xbe8000ff, 0xffffff81    ; 03ea4: s_mov_b32 s0, 0xffffff81
    dd 0xbf8701c9    ; 03eac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xcf208000, 0x00000080, 0x0f000007    ; 03eb0: v_dual_mov_b32 v7, s0 :: v_dual_mov_b32 v15, 0
    dd 0x7c943480    ; 03ebc: v_cmp_eq_u32_e32 vcc_lo, 0, v26
    dd 0xd62a050a, 0x0409010c    ; 03ec0: v_max3_num_f32 v10, |v12|, 0, |v2|
    dd 0xbe8b00ff, 0xc3e00000    ; 03ec8: s_mov_b32 s11, 0xc3e00000
    dd 0x36201eff, 0xffff0000    ; 03ed0: v_and_b32_e32 v16, 0xffff0000, v15
    dd 0xaa8cff02, 0x00001400    ; 03ed8: s_mul_u64 s[12:13], s[2:3], 0x1400
    dd 0xbf8700b1    ; 03ee0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x7e1e3910    ; 03ee4: v_mov_b16_e32 v15.l, v16.l
    dd 0xd62a060a, 0x040e1b0a    ; 03ee8: v_max3_num_f32 v10, v10, |v13|, |v3|
    dd 0xa98c0c2a    ; 03ef0: s_add_nc_u64 s[12:13], s[42:43], s[12:13]
    dd 0xd62a060e, 0x0412110a    ; 03ef4: v_max3_num_f32 v14, v10, |v8|, |v4|
    dd 0xa98c040c    ; 03efc: s_add_nc_u64 s[12:13], s[12:13], s[4:5]
    dd 0xbf870119    ; 03f00: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x5014700c    ; 03f04: v_add_nc_u64_e32 v[10:11], s[12:13], v[56:57]
    dd 0xd62a060e, 0x0416130e    ; 03f08: v_max3_num_f32 v14, v14, |v9|, |v5|
    dd 0xbf8701c1    ; 03f10: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0x7e2202fa, 0xff00000e    ; 03f14: v_mov_b32_dpp v17, v14 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff00550e    ; 03f1c: v_mov_b32_dpp v18, v14 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2602fa, 0xff00aa0e    ; 03f24: v_mov_b32_dpp v19, v14 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff00ff0e    ; 03f2c: v_mov_b32_dpp v14, v14 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x2c222511    ; 03f34: v_max_num_f32_e32 v17, v17, v18
    dd 0xbf870092    ; 03f38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x2c1c1d13    ; 03f3c: v_max_num_f32_e32 v14, v19, v14
    dd 0xd62a000e, 0x03fe1d11, 0x38d1b717    ; 03f40: v_max3_num_f32 v14, v17, v14, 0x38d1b717
    dd 0xbf870001    ; 03f4c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101c1cff, 0x3b124925    ; 03f50: v_mul_f32_e32 v14, 0x3b124925, v14
    dd 0xbe8000ff, 0x007fffff    ; 03f58: s_mov_b32 s0, 0x7fffff
    dd 0xbf870481    ; 03f60: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x000e0000, 0x0e400e11    ; 03f64: v_dual_lshrrev_b32 v17, 23, v14 :: v_dual_bitop2_b32 v14, s0, v14 bitop3:0x40
    dd 0xbf870091    ; 03f70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0000, 0x02021c80    ; 03f74: v_cmp_eq_u32_e64 s0, 0, v14
    dd 0xd5010007, 0x00020eff, 0xffffff82    ; 03f7c: v_cndmask_b32_e64 v7, 0xffffff82, v7, s0
    dd 0xbf870091    ; 03f88: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0e2307    ; 03f8c: v_add_nc_u32_e32 v7, v7, v17
    dd 0x301c0e97    ; 03f90: v_lshlrev_b32_e32 v14, 23, v7
    dd 0xbf870091    ; 03f94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c1c1cf2    ; 03f98: v_sub_nc_u32_e32 v14, 1.0, v14
    dd 0xcc28400c, 0x1202190e    ; 03f9c: v_pk_mul_f32 v[12:13], v[14:15], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284002, 0x1202050e    ; 03fa4: v_pk_mul_f32 v[2:3], v[14:15], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284008, 0x1202110e    ; 03fac: v_pk_mul_f32 v[8:9], v[14:15], v[8:9] op_sel_hi:[0,1]
    dd 0xcc284004, 0x1202090e    ; 03fb4: v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 03fbc: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd631000d, 0x03fc170d, 0x43e00000    ; 03fc0: v_med3_num_f32 v13, v13, s11, 0x43e00000
    dd 0xd631000c, 0x03fc170c, 0x43e00000    ; 03fcc: v_med3_num_f32 v12, v12, s11, 0x43e00000
    dd 0xd6310003, 0x03fc1703, 0x43e00000    ; 03fd8: v_med3_num_f32 v3, v3, s11, 0x43e00000
    dd 0xd6310002, 0x03fc1702, 0x43e00000    ; 03fe4: v_med3_num_f32 v2, v2, s11, 0x43e00000
    dd 0xd6310009, 0x03fc1709, 0x43e00000    ; 03ff0: v_med3_num_f32 v9, v9, s11, 0x43e00000
    dd 0xd6310008, 0x03fc1708, 0x43e00000    ; 03ffc: v_med3_num_f32 v8, v8, s11, 0x43e00000
    dd 0xd6310005, 0x03fc1705, 0x43e00000    ; 04008: v_med3_num_f32 v5, v5, s11, 0x43e00000
    dd 0xd6310004, 0x03fc1704, 0x43e00000    ; 04014: v_med3_num_f32 v4, v4, s11, 0x43e00000
    dd 0xd769000f, 0x0202050c    ; 04020: v_cvt_pk_fp8_f32 v15.l, v12, v2
    dd 0xbf8700a1    ; 04028: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36041eff, 0x0000ffff    ; 0402c: v_and_b32_e32 v2, 0xffff, v15
    dd 0x7e1e3910    ; 04034: v_mov_b16_e32 v15.l, v16.l
    dd 0xd769000f, 0x0202070d    ; 04038: v_cvt_pk_fp8_f32 v15.l, v13, v3
    dd 0xbf870131    ; 04040: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x0409210f    ; 04044: v_lshl_or_b32 v2, v15, 16, v2
    dd 0x7e1e3910    ; 0404c: v_mov_b16_e32 v15.l, v16.l
    dd 0xd7690010, 0x02020b09    ; 04050: v_cvt_pk_fp8_f32 v16.l, v9, v5
    dd 0xd769000f, 0x02020908    ; 04058: v_cvt_pk_fp8_f32 v15.l, v8, v4
    dd 0xbf870091    ; 04060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36061eff, 0x0000ffff    ; 04064: v_and_b32_e32 v3, 0xffff, v15
    dd 0xd6560003, 0x040d2110    ; 0406c: v_lshl_or_b32 v3, v16, 16, v3
    dd 0xbf880f9f    ; 04074: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x0000000a    ; 04078: global_store_b64 v[10:11], v[2:3], off
    dd 0xbfc50000    ; 04084: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 04088: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5000e    ; 0408c: s_cbranch_execz 14
    dd 0xbf88ff83    ; 04090: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38047004    ; 04094: v_or_b32_e32 v2, s4, v56
    dd 0xd7034001, 0x0201ff07, 0x0000007f    ; 04098: v_add_nc_u16 v1.h, v7.l, 0x7f op_sel:[0,0,1]
    dd 0xaa82ff02, 0x000000a0    ; 040a4: s_mul_u64 s[2:3], s[2:3], 0xa0
    dd 0xbf870002    ; 040ac: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 040b0: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xa982022c    ; 040b4: s_add_nc_u64 s[2:3], s[44:45], s[2:3]
    dd 0xbf880f9f    ; 040b8: s_wait_alu depctr_va_vdst(0)
    dd 0xee090002, 0x00800000, 0x00000002    ; 040bc: global_store_d16_hi_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 040c8: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 040cc: s_or_b32 exec_lo, exec_lo, s0
    dd 0x8d00c108    ; 040d0: s_xor_b32 s0, s8, -1
    dd 0xbf870499    ; 040d4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b000007    ; 040d8: s_and_b32 s0, s7, s0
    dd 0x8b000900    ; 040dc: s_and_b32 s0, s0, s9
    dd 0xbf870009    ; 040e0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b007e00    ; 040e4: s_and_b32 s0, s0, exec_lo
    dd 0xbfa10176    ; 040e8: s_cbranch_scc0 374
    dd 0x7e000500    ; 040ec: v_readfirstlane_b32 s0, v0
    dd 0x85008500    ; 040f0: s_lshr_b32 s0, s0, 5
    dd 0xbf870499    ; 040f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8100c100    ; 040f8: s_add_co_i32 s0, s0, -1
    dd 0x86028100    ; 040fc: s_ashr_i32 s2, s0, 1
    dd 0xbf870499    ; 04100: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81022102    ; 04104: s_add_co_i32 s2, s2, s33
    dd 0xbf043302    ; 04108: s_cmp_lt_i32 s2, s51
    dd 0x980380c1    ; 0410c: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 04110: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03030a    ; 04114: s_and_b32 s3, s10, s3
    dd 0x8b037e03    ; 04118: s_and_b32 s3, s3, exec_lo
    dd 0xbfa10169    ; 0411c: s_cbranch_scc0 361
    dd 0x4a0c0c06    ; 04120: v_add_nc_u32_e32 v6, s6, v6
    dd 0xa201ff01, 0x394ccccd    ; 04124: s_mul_f32 s1, s1, 0x394ccccd
    dd 0xbe850080    ; 0412c: s_mov_b32 s5, 0
    dd 0xbf87000a    ; 04130: s_delay_alu instid0(SALU_CYCLE_2)
    dd 0xa0010130    ; 04134: s_add_f32 s1, s48, s1
    dd 0xbfc00000    ; 04138: s_wait_loadcnt 0x0
    dd 0xbf880f83    ; 0413c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xdbfc0200, 0x02000006    ; 04140: ds_load_b128 v[2:5], v6 offset:512
    dd 0xbf88ff83    ; 04148: s_wait_alu depctr_vm_vsrc(0)
    dd 0xdbfc0000, 0x06000006    ; 0414c: ds_load_b128 v[6:9], v6
    dd 0xa203ff01, 0x4f800000    ; 04154: s_mul_f32 s3, s1, 0x4f800000
    dd 0xbf41ff01, 0x0f800000    ; 0415c: s_cmp_lt_f32 s1, 0xf800000
    dd 0xbf87049a    ; 04164: s_delay_alu instid0(SALU_CYCLE_2) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x98030103    ; 04168: s_cselect_b32 s3, s3, s1
    dd 0xd6880004, 0x02010003    ; 0416c: v_s_sqrt_f32 s4, s3
    dd 0xd47e0006, 0x0201fe03, 0x00000260    ; 04174: v_cmp_class_f32_e64 s6, s3, 0x260
    dd 0xbe870003    ; 04180: s_mov_b32 s7, s3
    dd 0xbe880003    ; 04184: s_mov_b32 s8, s3
    dd 0xbf870005    ; 04188: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x8109c104    ; 0418c: s_add_co_i32 s9, s4, -1
    dd 0xbfc60001    ; 04190: s_wait_dscnt 0x1
    dd 0xcf451090, 0x00030090, 0x0a00020b    ; 04194: v_dual_lshlrev_b32 v11, 16, v3 :: v_dual_lshlrev_b32 v10, 16, v2
    dd 0xbfc60000    ; 041a0: s_wait_dscnt 0x0
    dd 0xcf451090, 0x00070090, 0x0c00060d    ; 041a4: v_dual_lshlrev_b32 v13, 16, v7 :: v_dual_lshlrev_b32 v12, 16, v6
    dd 0x360606ff, 0xffff0000    ; 041b0: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 041b8: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0x360e0eff, 0xffff0000    ; 041c0: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0xbe8a00ff, 0xffff0000    ; 041c8: s_mov_b32 s10, 0xffff0000
    dd 0xbf88ff83    ; 041d0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452090, 0x0005000a, 0x0640060f    ; 041d4: v_dual_lshlrev_b32 v15, 16, v5 :: v_dual_bitop2_b32 v6, s10, v6 bitop3:0x40
    dd 0xcf451090, 0x00040090, 0x1100090e    ; 041e0: v_dual_lshlrev_b32 v14, 16, v4 :: v_dual_lshlrev_b32 v17, 16, v9
    dd 0xbe8a00ff, 0xffff0000    ; 041ec: s_mov_b32 s10, 0xffff0000
    dd 0xbf8704d9    ; 041f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x0008000a, 0x05400510    ; 041f8: v_dual_lshlrev_b32 v16, 16, v8 :: v_dual_bitop2_b32 v5, s10, v5 bitop3:0x40
    dd 0x360808ff, 0xffff0000    ; 04204: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0x361212ff, 0xffff0000    ; 0420c: v_and_b32_e32 v9, 0xffff0000, v9
    dd 0x361010ff, 0xffff0000    ; 04214: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x8d0aff09, 0x80000000    ; 0421c: s_xor_b32 s10, s9, 0x80000000
    dd 0xa387040a    ; 04224: s_fmac_f32 s7, s10, s4
    dd 0xbf8704bb    ; 04228: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbf438007    ; 0422c: s_cmp_le_f32 s7, 0
    dd 0x98070409    ; 04230: s_cselect_b32 s7, s9, s4
    dd 0x81098104    ; 04234: s_add_co_i32 s9, s4, 1
    dd 0x8d0aff09, 0x80000000    ; 04238: s_xor_b32 s10, s9, 0x80000000
    dd 0xbf870599    ; 04240: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa388040a    ; 04244: s_fmac_f32 s8, s10, s4
    dd 0xbf448008    ; 04248: s_cmp_gt_f32 s8, 0
    dd 0x98040709    ; 0424c: s_cselect_b32 s4, s9, s7
    dd 0xbf41ff01, 0x0f800000    ; 04250: s_cmp_lt_f32 s1, 0xf800000
    dd 0xa201ff04, 0x37800000    ; 04258: s_mul_f32 s1, s4, 0x37800000
    dd 0xbf8704ab    ; 04260: s_delay_alu instid0(SALU_CYCLE_3) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x98010401    ; 04264: s_cselect_b32 s1, s1, s4
    dd 0x84008800    ; 04268: s_lshl_b32 s0, s0, 8
    dd 0x8b00ff00, 0x00000100    ; 0426c: s_and_b32 s0, s0, 0x100
    dd 0xbf078006    ; 04274: s_cmp_lg_u32 s6, 0
    dd 0x98010103    ; 04278: s_cselect_b32 s1, s3, s1
    dd 0x8c04ff00, 0x00001200    ; 0427c: s_or_b32 s4, s0, 0x1200
    dd 0xd6fc7c12, 0x03c80201    ; 04284: v_div_scale_f32 v18, null, s1, s1, 1.0
    dd 0xd6fc6a13, 0x03c802f2    ; 0428c: v_div_scale_f32 v19, vcc_lo, 1.0, s1, 1.0
    dd 0xbf11802e    ; 04294: s_cmp_lg_u64 s[46:47], 0
    dd 0x7e285512    ; 04298: v_rcp_f32_e32 v20, v18
    dd 0x7e000000    ; 0429c: v_nop
    dd 0x3a2424ff, 0x80000000    ; 042a0: v_xor_b32_e32 v18, 0x80000000, v18
    dd 0xbf870085    ; 042a8: s_delay_alu instid0(TRANS32_DEP_1) | instid1(VALU_DEP_1)
    dd 0xd6130015, 0x03ca2912    ; 042ac: v_fma_f32 v21, v18, v20, 1.0
    dd 0xbf870091    ; 042b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56282915    ; 042b8: v_fmac_f32_e32 v20, v21, v20
    dd 0x102a2913    ; 042bc: v_mul_f32_e32 v21, v19, v20
    dd 0xbf870091    ; 042c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130016, 0x044e2b12    ; 042c4: v_fma_f32 v22, v18, v21, v19
    dd 0x562a2916    ; 042cc: v_fmac_f32_e32 v21, v22, v20
    dd 0xbf870091    ; 042d0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56262b12    ; 042d4: v_fmac_f32_e32 v19, v18, v21
    dd 0xd6370012, 0x04562913    ; 042d8: v_div_fmas_f32 v18, v19, v20, v21
    dd 0xbf870091    ; 042e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6270012, 0x03c80312    ; 042e4: v_div_fixup_f32 v18, v18, s1, 1.0
    dd 0xcc28400a, 0x12021512    ; 042ec: v_pk_mul_f32 v[10:11], v[18:19], v[10:11] op_sel_hi:[0,1]
    dd 0xcc284002, 0x12020512    ; 042f4: v_pk_mul_f32 v[2:3], v[18:19], v[2:3] op_sel_hi:[0,1]
    dd 0xcc28400e, 0x12021d12    ; 042fc: v_pk_mul_f32 v[14:15], v[18:19], v[14:15] op_sel_hi:[0,1]
    dd 0xcc284004, 0x12020912    ; 04304: v_pk_mul_f32 v[4:5], v[18:19], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870214    ; 0430c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400a, 0x1a02190a    ; 04310: v_pk_mul_f32 v[10:11], v[10:11], v[12:13]
    dd 0xcc284002, 0x1a020d02    ; 04318: v_pk_mul_f32 v[2:3], v[2:3], v[6:7]
    dd 0xbf870214    ; 04320: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc28400c, 0x1a02210e    ; 04324: v_pk_mul_f32 v[12:13], v[14:15], v[16:17]
    dd 0xcc284004, 0x1a021104    ; 0432c: v_pk_mul_f32 v[4:5], v[4:5], v[8:9]
    dd 0xbf870214    ; 04334: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000b0090, 0x07000a06    ; 04338: v_dual_lshrrev_b32 v6, 16, v11 :: v_dual_lshrrev_b32 v7, 16, v10
    dd 0xcf555090, 0x00030090, 0x09000208    ; 04344: v_dual_lshrrev_b32 v8, 16, v3 :: v_dual_lshrrev_b32 v9, 16, v2
    dd 0xbf870214    ; 04350: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x000d0090, 0x0f000c0e    ; 04354: v_dual_lshrrev_b32 v14, 16, v13 :: v_dual_lshrrev_b32 v15, 16, v12
    dd 0xcf555090, 0x00050090, 0x11000410    ; 04360: v_dual_lshrrev_b32 v16, 16, v5 :: v_dual_lshrrev_b32 v17, 16, v4
    dd 0xbf870004    ; 0436c: s_delay_alu instid0(VALU_DEP_4)
    dd 0x360c0c81    ; 04370: v_and_b32_e32 v6, 1, v6
    dd 0x360e0e81    ; 04374: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 04378: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 0437c: v_and_b32_e32 v9, 1, v9
    dd 0x361c1c81    ; 04380: v_and_b32_e32 v14, 1, v14
    dd 0x361e1e81    ; 04384: v_and_b32_e32 v15, 1, v15
    dd 0x36202081    ; 04388: v_and_b32_e32 v16, 1, v16
    dd 0x36222281    ; 0438c: v_and_b32_e32 v17, 1, v17
    dd 0xd6550006, 0x03fe0d0b, 0x00007fff    ; 04390: v_add3_u32 v6, v11, v6, 0x7fff
    dd 0xd6550007, 0x03fe0f0a, 0x00007fff    ; 0439c: v_add3_u32 v7, v10, v7, 0x7fff
    dd 0xd6550003, 0x03fe1103, 0x00007fff    ; 043a8: v_add3_u32 v3, v3, v8, 0x7fff
    dd 0xd6550002, 0x03fe1302, 0x00007fff    ; 043b4: v_add3_u32 v2, v2, v9, 0x7fff
    dd 0xd6550008, 0x03fe1d0d, 0x00007fff    ; 043c0: v_add3_u32 v8, v13, v14, 0x7fff
    dd 0xd6550009, 0x03fe1f0c, 0x00007fff    ; 043cc: v_add3_u32 v9, v12, v15, 0x7fff
    dd 0xd6550005, 0x03fe2105, 0x00007fff    ; 043d8: v_add3_u32 v5, v5, v16, 0x7fff
    dd 0xd6550004, 0x03fe2304, 0x00007fff    ; 043e4: v_add3_u32 v4, v4, v17, 0x7fff
    dd 0x360606ff, 0xffff0000    ; 043f0: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 043f8: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0xbf870214    ; 04400: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 04404: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 0440c: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbfa10018    ; 04414: s_cbranch_scc0 24
    dd 0xcf555090, 0x00070090, 0x0b00060a    ; 04418: v_dual_lshrrev_b32 v10, 16, v7 :: v_dual_lshrrev_b32 v11, 16, v6
    dd 0xcf555090, 0x00090090, 0x0d00080c    ; 04424: v_dual_lshrrev_b32 v12, 16, v9 :: v_dual_lshrrev_b32 v13, 16, v8
    dd 0x86039f02    ; 04430: s_ashr_i32 s3, s2, 31
    dd 0xbf870002    ; 04434: s_delay_alu instid0(VALU_DEP_2)
    dd 0x38141502    ; 04438: v_or_b32_e32 v10, v2, v10
    dd 0x84008100    ; 0443c: s_lshl_b32 s0, s0, 1
    dd 0x38161703    ; 04440: v_or_b32_e32 v11, v3, v11
    dd 0xaa86ff02, 0x00002800    ; 04444: s_mul_u64 s[6:7], s[2:3], 0x2800
    dd 0x38181904    ; 0444c: v_or_b32_e32 v12, v4, v12
    dd 0x381a1b05    ; 04450: v_or_b32_e32 v13, v5, v13
    dd 0xbe810005    ; 04454: s_mov_b32 s1, s5
    dd 0xa986062e    ; 04458: s_add_nc_u64 s[6:7], s[46:47], s[6:7]
    dd 0xbf870009    ; 0445c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9800006    ; 04460: s_add_nc_u64 s[0:1], s[6:7], s[0:1]
    dd 0xbf880f9f    ; 04464: s_wait_alu depctr_va_vdst(0)
    dd 0xee074000, 0x05000000, 0x0024003a    ; 04468: global_store_b128 v58, v[10:13], s[0:1] offset:9216
    dd 0xbfa00001    ; 04474: s_branch 1
    dd 0x86039f02    ; 04478: s_ashr_i32 s3, s2, 31
    dd 0xbf88ff83    ; 0447c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x36160cff, 0xffff0000    ; 04480: v_and_b32_e32 v11, 0xffff0000, v6
    dd 0x36140eff, 0xffff0000    ; 04488: v_and_b32_e32 v10, 0xffff0000, v7
    dd 0x361a10ff, 0xffff0000    ; 04490: v_and_b32_e32 v13, 0xffff0000, v8
    dd 0x361812ff, 0xffff0000    ; 04498: v_and_b32_e32 v12, 0xffff0000, v9
    dd 0xca1000ff, 0x06060080, 0xffffff81    ; 044a0: v_dual_mov_b32 v6, 0xffffff81 :: v_dual_mov_b32 v7, 0
    dd 0x7c943480    ; 044ac: v_cmp_eq_u32_e32 vcc_lo, 0, v26
    dd 0xd62a0508, 0x0409010a    ; 044b0: v_max3_num_f32 v8, |v10|, 0, |v2|
    dd 0xbe8600ff, 0xc3e00000    ; 044b8: s_mov_b32 s6, 0xc3e00000
    dd 0xbf8700a3    ; 044c0: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x361e0eff, 0xffff0000    ; 044c4: v_and_b32_e32 v15, 0xffff0000, v7
    dd 0xaa80ff02, 0x00001400    ; 044cc: s_mul_u64 s[0:1], s[2:3], 0x1400
    dd 0x7e0e390f    ; 044d4: v_mov_b16_e32 v7.l, v15.l
    dd 0xd62a0608, 0x040e1708    ; 044d8: v_max3_num_f32 v8, v8, |v11|, |v3|
    dd 0xa980002a    ; 044e0: s_add_nc_u64 s[0:1], s[42:43], s[0:1]
    dd 0xbf8704a1    ; 044e4: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd62a060e, 0x04121908    ; 044e8: v_max3_num_f32 v14, v8, |v12|, |v4|
    dd 0xa9800400    ; 044f0: s_add_nc_u64 s[0:1], s[0:1], s[4:5]
    dd 0x50107000    ; 044f4: v_add_nc_u64_e32 v[8:9], s[0:1], v[56:57]
    dd 0xbf870092    ; 044f8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a060e, 0x04161b0e    ; 044fc: v_max3_num_f32 v14, v14, |v13|, |v5|
    dd 0x7e2002fa, 0xff00000e    ; 04504: v_mov_b32_dpp v16, v14 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2202fa, 0xff00550e    ; 0450c: v_mov_b32_dpp v17, v14 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2402fa, 0xff00aa0e    ; 04514: v_mov_b32_dpp v18, v14 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e1c02fa, 0xff00ff0e    ; 0451c: v_mov_b32_dpp v14, v14 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870091    ; 04524: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf28a110, 0x00110112, 0x0e000e10    ; 04528: v_dual_max_num_f32 v16, v16, v17 :: v_dual_max_num_f32 v14, v18, v14
    dd 0xd62a000e, 0x03fe1d10, 0x38d1b717    ; 04534: v_max3_num_f32 v14, v16, v14, 0x38d1b717
    dd 0xbf870001    ; 04540: s_delay_alu instid0(VALU_DEP_1)
    dd 0x101c1cff, 0x3b124925    ; 04544: v_mul_f32_e32 v14, 0x3b124925, v14
    dd 0xbe8000ff, 0x007fffff    ; 0454c: s_mov_b32 s0, 0x7fffff
    dd 0xbf870481    ; 04554: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x000e0000, 0x0e400e10    ; 04558: v_dual_lshrrev_b32 v16, 23, v14 :: v_dual_bitop2_b32 v14, s0, v14 bitop3:0x40
    dd 0xbf870091    ; 04564: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0000, 0x02021c80    ; 04568: v_cmp_eq_u32_e64 s0, 0, v14
    dd 0xd5010006, 0x00020cff, 0xffffff82    ; 04570: v_cndmask_b32_e64 v6, 0xffffff82, v6, s0
    dd 0xbf870091    ; 0457c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a0c2106    ; 04580: v_add_nc_u32_e32 v6, v6, v16
    dd 0x301c0c97    ; 04584: v_lshlrev_b32_e32 v14, 23, v6
    dd 0xbf870091    ; 04588: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c1c1cf2    ; 0458c: v_sub_nc_u32_e32 v14, 1.0, v14
    dd 0xcc28400a, 0x1202150e    ; 04590: v_pk_mul_f32 v[10:11], v[14:15], v[10:11] op_sel_hi:[0,1]
    dd 0xcc284002, 0x1202050e    ; 04598: v_pk_mul_f32 v[2:3], v[14:15], v[2:3] op_sel_hi:[0,1]
    dd 0xcc28400c, 0x1202190e    ; 045a0: v_pk_mul_f32 v[12:13], v[14:15], v[12:13] op_sel_hi:[0,1]
    dd 0xcc284004, 0x1202090e    ; 045a8: v_pk_mul_f32 v[4:5], v[14:15], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 045b0: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd631000b, 0x03fc0d0b, 0x43e00000    ; 045b4: v_med3_num_f32 v11, v11, s6, 0x43e00000
    dd 0xd631000a, 0x03fc0d0a, 0x43e00000    ; 045c0: v_med3_num_f32 v10, v10, s6, 0x43e00000
    dd 0xd6310003, 0x03fc0d03, 0x43e00000    ; 045cc: v_med3_num_f32 v3, v3, s6, 0x43e00000
    dd 0xd6310002, 0x03fc0d02, 0x43e00000    ; 045d8: v_med3_num_f32 v2, v2, s6, 0x43e00000
    dd 0xd631000d, 0x03fc0d0d, 0x43e00000    ; 045e4: v_med3_num_f32 v13, v13, s6, 0x43e00000
    dd 0xd631000c, 0x03fc0d0c, 0x43e00000    ; 045f0: v_med3_num_f32 v12, v12, s6, 0x43e00000
    dd 0xd6310005, 0x03fc0d05, 0x43e00000    ; 045fc: v_med3_num_f32 v5, v5, s6, 0x43e00000
    dd 0xd6310004, 0x03fc0d04, 0x43e00000    ; 04608: v_med3_num_f32 v4, v4, s6, 0x43e00000
    dd 0xd7690007, 0x0202050a    ; 04614: v_cvt_pk_fp8_f32 v7.l, v10, v2
    dd 0xbf8700a1    ; 0461c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x36040eff, 0x0000ffff    ; 04620: v_and_b32_e32 v2, 0xffff, v7
    dd 0x7e0e390f    ; 04628: v_mov_b16_e32 v7.l, v15.l
    dd 0xd7690007, 0x0202070b    ; 0462c: v_cvt_pk_fp8_f32 v7.l, v11, v3
    dd 0xbf870131    ; 04634: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04092107    ; 04638: v_lshl_or_b32 v2, v7, 16, v2
    dd 0x7e0e390f    ; 04640: v_mov_b16_e32 v7.l, v15.l
    dd 0xd769000f, 0x02020b0d    ; 04644: v_cvt_pk_fp8_f32 v15.l, v13, v5
    dd 0xd7690007, 0x0202090c    ; 0464c: v_cvt_pk_fp8_f32 v7.l, v12, v4
    dd 0xbf870091    ; 04654: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x36060eff, 0x0000ffff    ; 04658: v_and_b32_e32 v3, 0xffff, v7
    dd 0xd6560003, 0x040d210f    ; 04660: v_lshl_or_b32 v3, v15, 16, v3
    dd 0xbf880f9f    ; 04668: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x00000008    ; 0466c: global_store_b64 v[8:9], v[2:3], off
    dd 0xbfc50000    ; 04678: s_wait_xcnt 0x0
    dd 0xbe80206a    ; 0467c: s_and_saveexec_b32 s0, vcc_lo
    dd 0xbfa5000e    ; 04680: s_cbranch_execz 14
    dd 0xbf88ff83    ; 04684: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38047004    ; 04688: v_or_b32_e32 v2, s4, v56
    dd 0xd7034001, 0x0201ff06, 0x0000007f    ; 0468c: v_add_nc_u16 v1.h, v6.l, 0x7f op_sel:[0,0,1]
    dd 0xaa82ff02, 0x000000a0    ; 04698: s_mul_u64 s[2:3], s[2:3], 0xa0
    dd 0xbf870002    ; 046a0: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 046a4: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xa982022c    ; 046a8: s_add_nc_u64 s[2:3], s[44:45], s[2:3]
    dd 0xbf880f9f    ; 046ac: s_wait_alu depctr_va_vdst(0)
    dd 0xee090002, 0x00800000, 0x00000002    ; 046b0: global_store_d16_hi_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 046bc: s_wait_xcnt 0x0
    dd 0x8c7e007e    ; 046c0: s_or_b32 exec_lo, exec_lo, s0
    dd 0xbf94fffd    ; 046c4: s_barrier_wait 0xfffd
    dd 0xbe80007e    ; 046c8: s_mov_b32 s0, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 046cc: v_cmpx_gt_u32_e32 0x68, v0
    dd 0xbfa514ee    ; 046d4: s_cbranch_execz 5358
    dd 0xd7394000, 0x0202028b    ; 046d8: v_lshrrev_b16 v0.h, 11, v1.l op_sel:[0,0,1]
    dd 0xbf88ff83    ; 046e0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870091    ; 046e4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x7e02d780    ; 046e8: v_cvt_u32_u16_e32 v1, v0.h
    dd 0x4a020221    ; 046ec: v_add_nc_u32_e32 v1, s33, v1
    dd 0xbf870001    ; 046f0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7c880233    ; 046f4: v_cmp_gt_i32_e32 vcc_lo, s51, v1
    dd 0x8b7e6a7e    ; 046f8: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa514e4    ; 046fc: s_cbranch_execz 5348
    dd 0xd7054800, 0x02013500    ; 04700: v_mul_lo_u16 v0.h, v0.h, 26 op_sel:[1,0,1]
    dd 0xbfc00000    ; 04708: s_wait_loadcnt 0x0
    dd 0xca100080, 0x030600c1    ; 0470c: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v6, -1
    dd 0xbe9f0080    ; 04714: s_mov_b32 s31, 0
    dd 0xbf8700a9    ; 04718: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6fa0004, 0x00791501    ; 0471c: v_mad_nc_u64_u32 v[4:5], v1, 10, s[30:31]
    dd 0xd7041000, 0x02020100    ; 04724: v_sub_nc_u16 v0.l, v0.l, v0.h op_sel:[0,1,0]
    dd 0x360400ff, 0x000000ff    ; 0472c: v_and_b32_e32 v2, 0xff, v0
    dd 0xbf870113    ; 04734: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6fa0000, 0x0099ff04, 0x00000068    ; 04738: v_mad_nc_u64_u32 v[0:1], v4, 0x68, s[38:39]
    dd 0x30040482    ; 04744: v_lshlrev_b32_e32 v2, 2, v2
    dd 0xbf870092    ; 04748: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b0001, 0x0405ff05, 0x00000068    ; 0474c: v_mad_u32_u24 v1, v5, 0x68, v1
    dd 0x50000500    ; 04758: v_add_nc_u64_e32 v[0:1], v[0:1], v[2:3]
    dd 0xbf880f9f    ; 0475c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x03080000, 0x00000000    ; 04760: global_store_b32 v[0:1], v6, off scope:SCOPE_DEV
    dd 0xbfb60003    ; 0476c: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 04770: s_endpgm
    dd 0xbf068004    ; 04774: s_cmp_eq_u32 s4, 0
    dd 0x7c940080    ; 04778: v_cmp_eq_u32_e32 vcc_lo, 0, v0
    dd 0x980380c1    ; 0477c: s_cselect_b32 s3, -1, 0
    dd 0xbf078902    ; 04780: s_cmp_lg_u32 s2, 9
    dd 0x980280c1    ; 04784: s_cselect_b32 s2, -1, 0
    dd 0xbf870499    ; 04788: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c040302    ; 0478c: s_or_b32 s4, s2, s3
    dd 0x8b02046a    ; 04790: s_and_b32 s2, vcc_lo, s4
    dd 0xbf870009    ; 04794: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe852002    ; 04798: s_and_saveexec_b32 s5, s2
    dd 0xbfa5000b    ; 0479c: s_cbranch_execz 11
    dd 0xf4102080, 0xf80000d0    ; 047a0: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xbfc70000    ; 047a8: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 047ac: s_cmp_eq_u64 s[2:3], 0
    dd 0xbfa20006    ; 047b0: s_cbranch_scc1 6
    dd 0xca100080, 0x01020081    ; 047b4: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 1
    dd 0xbf880f9f    ; 047bc: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x010c0000, 0x00000001    ; 047c0: global_store_b32 v1, v2, s[2:3] scope:SCOPE_SYS
    dd 0xbfc50000    ; 047cc: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 047d0: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf870009    ; 047d4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b6a047e    ; 047d8: s_and_b32 vcc_lo, exec_lo, s4
    dd 0xbfa414ac    ; 047dc: s_cbranch_vccnz 5292
    dd 0xbf850003    ; 047e0: s_clause 0x3
    dd 0xf4104300, 0xf80000b0    ; 047e4: s_load_b128 s[12:15], s[0:1], 0xb0 nv
    dd 0xf4100580, 0xf80000cc    ; 047ec: s_load_b32 s22, s[0:1], 0xcc nv
    dd 0xf4102200, 0xf8000040    ; 047f4: s_load_b64 s[8:9], s[0:1], 0x40 nv
    dd 0xf4102100, 0xf8000078    ; 047fc: s_load_b64 s[4:5], s[0:1], 0x78 nv
    dd 0x84218206    ; 04804: s_lshl_b32 s33, s6, 2
    dd 0x84448954    ; 04808: s_lshl_b32 s68, s84, 9
    dd 0xbec50080    ; 0480c: s_mov_b32 s69, 0
    dd 0x840a8a54    ; 04810: s_lshl_b32 s10, s84, 10
    dd 0xbe8b0045    ; 04814: s_mov_b32 s11, s69
    dd 0xbe830045    ; 04818: s_mov_b32 s3, s69
    dd 0xbec90045    ; 0481c: s_mov_b32 s73, s69
    dd 0xbe980045    ; 04820: s_mov_b32 s24, s69
    dd 0xbe990045    ; 04824: s_mov_b32 s25, s69
    dd 0xbe9a0045    ; 04828: s_mov_b32 s26, s69
    dd 0xbe9b0045    ; 0482c: s_mov_b32 s27, s69
    dd 0x7e0c0500    ; 04830: v_readfirstlane_b32 s6, v0
    dd 0xbe9c0045    ; 04834: s_mov_b32 s28, s69
    dd 0xbf88ff83    ; 04838: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30020083    ; 0483c: v_lshlrev_b32_e32 v1, 3, v0
    dd 0xbe9d0045    ; 04840: s_mov_b32 s29, s69
    dd 0x7e860280    ; 04844: v_mov_b32_e32 v67, 0
    dd 0x854e8606    ; 04848: s_lshr_b32 s78, s6, 6
    dd 0x84028306    ; 0484c: s_lshl_b32 s2, s6, 3
    dd 0x8c17214e    ; 04850: s_or_b32 s23, s78, s33
    dd 0x8b02ff02, 0x00000100    ; 04854: s_and_b32 s2, s2, 0x100
    dd 0xbfc70000    ; 0485c: s_wait_kmcnt 0x0
    dd 0x8107c10f    ; 04860: s_add_co_i32 s7, s15, -1
    dd 0x84488102    ; 04864: s_lshl_b32 s72, s2, 1
    dd 0x894a0717    ; 04868: s_min_i32 s74, s23, s7
    dd 0xbe9e0045    ; 0486c: s_mov_b32 s30, s69
    dd 0x864b9f4a    ; 04870: s_ashr_i32 s75, s74, 31
    dd 0xbf118004    ; 04874: s_cmp_lg_u64 s[4:5], 0
    dd 0xaaccff4a, 0x0000a000    ; 04878: s_mul_u64 s[76:77], s[74:75], 0xa000
    dd 0x985180c1    ; 04880: s_cselect_b32 s81, -1, 0
    dd 0xbf108004    ; 04884: s_cmp_eq_u64 s[4:5], 0
    dd 0x368402ff, 0x000000f8    ; 04888: v_and_b32_e32 v66, 0xf8, v1
    dd 0xbe9f0045    ; 04890: s_mov_b32 s31, s69
    dd 0xa9884c08    ; 04894: s_add_nc_u64 s[8:9], s[8:9], s[76:77]
    dd 0x7e043a18    ; 04898: v_mov_b64_e32 v[2:3], s[24:25]
    dd 0x7e083a1a    ; 0489c: v_mov_b64_e32 v[4:5], s[26:27]
    dd 0x7e0c3a1c    ; 048a0: v_mov_b64_e32 v[6:7], s[28:29]
    dd 0x7e103a1e    ; 048a4: v_mov_b64_e32 v[8:9], s[30:31]
    dd 0xa9880a08    ; 048a8: s_add_nc_u64 s[8:9], s[8:9], s[10:11]
    dd 0x30888481    ; 048ac: v_lshlrev_b32_e32 v68, 1, v66
    dd 0xa9884808    ; 048b0: s_add_nc_u64 s[8:9], s[8:9], s[72:73]
    dd 0xbf880f9f    ; 048b4: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850003    ; 048b8: s_clause 0x3
    dd 0xee05c008, 0x0000000a, 0x00000044    ; 048bc: global_load_b128 v[10:13], v68, s[8:9]
    dd 0xee05c008, 0x0000000e, 0x00280044    ; 048c8: global_load_b128 v[14:17], v68, s[8:9] offset:10240
    dd 0xee05c008, 0x00000012, 0x00500044    ; 048d4: global_load_b128 v[18:21], v68, s[8:9] offset:20480
    dd 0xee05c008, 0x00000016, 0x00780044    ; 048e0: global_load_b128 v[22:25], v68, s[8:9] offset:30720
    dd 0xbfa2000b    ; 048ec: s_cbranch_scc1 11
    dd 0xbe890045    ; 048f0: s_mov_b32 s9, s69
    dd 0x7e0c0343    ; 048f4: v_mov_b32_e32 v6, v67
    dd 0x84088144    ; 048f8: s_lshl_b32 s8, s68, 1
    dd 0x7e0e0343    ; 048fc: v_mov_b32_e32 v7, v67
    dd 0xa9840804    ; 04900: s_add_nc_u64 s[4:5], s[4:5], s[8:9]
    dd 0x7e100343    ; 04904: v_mov_b32_e32 v8, v67
    dd 0xa9844804    ; 04908: s_add_nc_u64 s[4:5], s[4:5], s[72:73]
    dd 0x7e120343    ; 0490c: v_mov_b32_e32 v9, v67
    dd 0xee05c004, 0x00000002, 0x00000044    ; 04910: global_load_b128 v[2:5], v68, s[4:5]
    dd 0xf4103180, 0xf8000060    ; 0491c: s_load_b64 s[70:71], s[0:1], 0x60 nv
    dd 0x8b048316    ; 04924: s_and_b32 s4, s22, 3
    dd 0x96050c4a    ; 04928: s_mul_i32 s5, s74, s12
    dd 0xbf06840e    ; 0492c: s_cmp_eq_u32 s14, 4
    dd 0x38028402    ; 04930: v_or_b32_e32 v1, s2, v66
    dd 0x980780c1    ; 04934: s_cselect_b32 s7, -1, 0
    dd 0xbf068104    ; 04938: s_cmp_eq_u32 s4, 1
    dd 0x982280c1    ; 0493c: s_cselect_b32 s34, -1, 0
    dd 0xbf8704a1    ; 04940: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0x38540244    ; 04944: v_or_b32_e32 v42, s68, v1
    dd 0x8b230722    ; 04948: s_and_b32 s35, s34, s7
    dd 0x8b047e23    ; 0494c: s_and_b32 s4, s35, exec_lo
    dd 0xbf870001    ; 04950: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd6470045, 0x02065405    ; 04954: v_add_lshl_u32 v69, s5, v42, 1
    dd 0xbfa10023    ; 0495c: s_cbranch_scc0 35
    dd 0xf4106600, 0xf8000000    ; 04960: s_load_b256 s[24:31], s[0:1], 0x0 nv
    dd 0xbe8b0080    ; 04968: s_mov_b32 s11, 0
    dd 0xbe8a00ff, 0x00ffffff    ; 0496c: s_mov_b32 s10, 0xffffff
    dd 0xbfc70000    ; 04974: s_wait_kmcnt 0x0
    dd 0x8c09ff19, 0xfe000000    ; 04978: s_or_b32 s9, s25, 0xfe000000
    dd 0xbe880018    ; 04980: s_mov_b32 s8, s24
    dd 0xbf880f9f    ; 04984: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c1026, 0x00000045    ; 04988: buffer_load_b128 v[38:41], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 04994: s_wait_xcnt 0x0
    dd 0x8c09ff1b, 0xfe000000    ; 04998: s_or_b32 s9, s27, 0xfe000000
    dd 0xbe88001a    ; 049a0: s_mov_b32 s8, s26
    dd 0xc405c07c, 0x408c1022, 0x00000045    ; 049a4: buffer_load_b128 v[34:37], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 049b0: s_wait_xcnt 0x0
    dd 0x8c09ff1d, 0xfe000000    ; 049b4: s_or_b32 s9, s29, 0xfe000000
    dd 0xbe88001c    ; 049bc: s_mov_b32 s8, s28
    dd 0xc405c07c, 0x408c101e, 0x00000045    ; 049c0: buffer_load_b128 v[30:33], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 049cc: s_wait_xcnt 0x0
    dd 0x8c88fe1e, 0x00000000, 0xfe000000    ; 049d0: s_or_b64 s[8:9], s[30:31], 0xfe00000000000000
    dd 0xc405c07c, 0x408c101a, 0x00000045    ; 049dc: buffer_load_b128 v[26:29], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfa00000    ; 049e8: s_branch 0
    dd 0xf4102500, 0xf8000050    ; 049ec: s_load_b64 s[20:21], s[0:1], 0x50 nv
    dd 0x85528506    ; 049f4: s_lshr_b32 s82, s6, 5
    dd 0xbfc70000    ; 049f8: s_wait_kmcnt 0x0
    dd 0xbf118046    ; 049fc: s_cmp_lg_u64 s[70:71], 0
    dd 0x985080c1    ; 04a00: s_cselect_b32 s80, -1, 0
    dd 0xbf108046    ; 04a04: s_cmp_eq_u64 s[70:71], 0
    dd 0xbfa2009d    ; 04a08: s_cbranch_scc1 157
    dd 0x9618ff52, 0x00001200    ; 04a0c: s_mul_i32 s24, s82, 0x1200
    dd 0xbf870009    ; 04a14: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8111ff18, 0x00006480    ; 04a18: s_add_co_i32 s17, s24, 0x6480
    dd 0xbf0aff06, 0x00000080    ; 04a20: s_cmp_lt_u32 s6, 0x80
    dd 0xbfa10068    ; 04a28: s_cbranch_scc0 104
    dd 0x9603ff4e, 0x00001400    ; 04a2c: s_mul_i32 s3, s78, 0x1400
    dd 0xbe900081    ; 04a34: s_mov_b32 s16, 1
    dd 0x811dff18, 0x0000f480    ; 04a38: s_add_co_i32 s29, s24, 0xf480
    dd 0x9604ff52, 0x00001400    ; 04a40: s_mul_i32 s4, s82, 0x1400
    dd 0xbe8b0080    ; 04a48: s_mov_b32 s11, 0
    dd 0xbeaa00ff, 0x00010000    ; 04a4c: s_mov_b32 s42, 0x10000
    dd 0xbea900ff, 0x0000a000    ; 04a54: s_mov_b32 s41, 0xa000
    dd 0xbea80090    ; 04a5c: s_mov_b32 s40, 16
    dd 0xbea600ff, 0x00100000    ; 04a60: s_mov_b32 s38, 0x100000
    dd 0xbea500ff, 0x00800000    ; 04a68: s_mov_b32 s37, 0x800000
    dd 0xbea400ff, 0x07100000    ; 04a70: s_mov_b32 s36, 0x7100000
    dd 0xbe880088    ; 04a78: s_mov_b32 s8, 8
    dd 0xbe8600ff, 0x00080000    ; 04a7c: s_mov_b32 s6, 0x80000
    dd 0x812dff18, 0x0000f900    ; 04a84: s_add_co_i32 s45, s24, 0xf900
    dd 0x81034403    ; 04a8c: s_add_co_i32 s3, s3, s68
    dd 0x81044404    ; 04a90: s_add_co_i32 s4, s4, s68
    dd 0x8c030203    ; 04a94: s_or_b32 s3, s3, s2
    dd 0x870aff04, 0x000a0000    ; 04a98: s_lshl1_add_u32 s10, s4, 0xa0000
    dd 0x84028103    ; 04aa0: s_lshl_b32 s2, s3, 1
    dd 0xa99a0a46    ; 04aa4: s_add_nc_u64 s[26:27], s[70:71], s[10:11]
    dd 0x8c30ff02, 0x00000080    ; 04aa8: s_or_b32 s48, s2, 0x80
    dd 0x8b03ff1b, 0x01ffffff    ; 04ab0: s_and_b32 s3, s27, 0x1ffffff
    dd 0xa9aeff1a, 0x00000200    ; 04ab8: s_add_nc_u64 s[46:47], s[26:27], 0x200
    dd 0x8c1fff03, 0x80000000    ; 04ac0: s_or_b32 s31, s3, 0x80000000
    dd 0x8b04ff2f, 0x01ffffff    ; 04ac8: s_and_b32 s4, s47, 0x1ffffff
    dd 0xbe83000b    ; 04ad0: s_mov_b32 s3, s11
    dd 0x8c2fff04, 0x80000000    ; 04ad4: s_or_b32 s47, s4, 0x80000000
    dd 0xa9920246    ; 04adc: s_add_nc_u64 s[18:19], s[70:71], s[2:3]
    dd 0xbea70025    ; 04ae0: s_mov_b32 s39, s37
    dd 0x8b02ff13, 0x01ffffff    ; 04ae4: s_and_b32 s2, s19, 0x1ffffff
    dd 0xbeab000b    ; 04aec: s_mov_b32 s43, s11
    dd 0x8c13ff02, 0x80000000    ; 04af0: s_or_b32 s19, s2, 0x80000000
    dd 0xbe9c0010    ; 04af8: s_mov_b32 s28, s16
    dd 0xd0710001, 0x7c100000, 0x7c7c2410    ; 04afc: tensor_load_to_lds s[16:19], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 04b08: v_nop
    dd 0xb7910900    ; 04b0c: s_addk_co_i32 s17, 0x900
    dd 0xbe840024    ; 04b10: s_mov_b32 s4, s36
    dd 0xbe850025    ; 04b14: s_mov_b32 s5, s37
    dd 0xbe870025    ; 04b18: s_mov_b32 s7, s37
    dd 0xbe890029    ; 04b1c: s_mov_b32 s9, s41
    dd 0xbeac0010    ; 04b20: s_mov_b32 s44, s16
    dd 0xbeb1000b    ; 04b24: s_mov_b32 s49, s11
    dd 0xbe8a002a    ; 04b28: s_mov_b32 s10, s42
    dd 0xa9924630    ; 04b2c: s_add_nc_u64 s[18:19], s[48:49], s[70:71]
    dd 0xbe9e001a    ; 04b30: s_mov_b32 s30, s26
    dd 0x8b02ff13, 0x01ffffff    ; 04b34: s_and_b32 s2, s19, 0x1ffffff
    dd 0xbfcb000a    ; 04b3c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c041c    ; 04b40: tensor_load_to_lds s[28:31], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 04b4c: v_nop
    dd 0xbfcb000a    ; 04b50: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c042c    ; 04b54: tensor_load_to_lds s[44:47], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 04b60: v_nop
    dd 0x8c13ff02, 0x80000000    ; 04b64: s_or_b32 s19, s2, 0x80000000
    dd 0xbfcb000a    ; 04b6c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c2410    ; 04b70: tensor_load_to_lds s[16:19], s[36:43] th:TH_LOAD_NT
    dd 0x7e000000    ; 04b7c: v_nop
    dd 0x8111ff18, 0x0000fd80    ; 04b80: s_add_co_i32 s17, s24, 0xfd80
    dd 0xa992ff1a, 0x00000080    ; 04b88: s_add_nc_u64 s[18:19], s[26:27], 0x80
    dd 0xbf870499    ; 04b90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b02ff13, 0x01ffffff    ; 04b94: s_and_b32 s2, s19, 0x1ffffff
    dd 0x8c13ff02, 0x80000000    ; 04b9c: s_or_b32 s19, s2, 0x80000000
    dd 0xbfcb000a    ; 04ba4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 04ba8: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 04bb4: v_nop
    dd 0x8111ff18, 0x00010200    ; 04bb8: s_add_co_i32 s17, s24, 0x10200
    dd 0xa992ff1a, 0x00000280    ; 04bc0: s_add_nc_u64 s[18:19], s[26:27], 0x280
    dd 0xbfa00023    ; 04bc8: s_branch 35
    dd 0xbecf0080    ; 04bcc: s_mov_b32 s79, 0
    dd 0xbe900081    ; 04bd0: s_mov_b32 s16, 1
    dd 0xbe8a00ff, 0x00010000    ; 04bd4: s_mov_b32 s10, 0x10000
    dd 0xbe8900ff, 0x0000a000    ; 04bdc: s_mov_b32 s9, 0xa000
    dd 0xbe880090    ; 04be4: s_mov_b32 s8, 16
    dd 0xbe8600ff, 0x00100000    ; 04be8: s_mov_b32 s6, 0x100000
    dd 0xbe8500ff, 0x00800000    ; 04bf0: s_mov_b32 s5, 0x800000
    dd 0xbe8400ff, 0x07100000    ; 04bf8: s_mov_b32 s4, 0x7100000
    dd 0xaa92ff4e, 0x00001400    ; 04c00: s_mul_u64 s[18:19], s[78:79], 0x1400
    dd 0xbe870005    ; 04c08: s_mov_b32 s7, s5
    dd 0xbe8b004f    ; 04c0c: s_mov_b32 s11, s79
    dd 0xa9924412    ; 04c10: s_add_nc_u64 s[18:19], s[18:19], s[68:69]
    dd 0xbf870499    ; 04c14: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c820212    ; 04c18: s_or_b64 s[2:3], s[18:19], s[2:3]
    dd 0x84828102    ; 04c1c: s_lshl_b64 s[2:3], s[2:3], 1
    dd 0xbf870499    ; 04c20: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xa9824602    ; 04c24: s_add_nc_u64 s[2:3], s[2:3], s[70:71]
    dd 0x8b13ff03, 0x01ffffff    ; 04c28: s_and_b32 s19, s3, 0x1ffffff
    dd 0xbe920002    ; 04c30: s_mov_b32 s18, s2
    dd 0xbe93129f    ; 04c34: s_bitset1_b32 s19, 31
    dd 0xbf870009    ; 04c38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 04c3c: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 04c48: v_nop
    dd 0xb7910900    ; 04c4c: s_addk_co_i32 s17, 0x900
    dd 0xa992ff02, 0x00000080    ; 04c50: s_add_nc_u64 s[18:19], s[2:3], 0x80
    dd 0xbf870499    ; 04c58: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b02ff13, 0x01ffffff    ; 04c5c: s_and_b32 s2, s19, 0x1ffffff
    dd 0x8c13ff02, 0x80000000    ; 04c64: s_or_b32 s19, s2, 0x80000000
    dd 0xbfcb000a    ; 04c6c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0410    ; 04c70: tensor_load_to_lds s[16:19], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 04c7c: v_nop
    dd 0xaa82ff4a, 0x00000060    ; 04c80: s_mul_u64 s[2:3], s[74:75], 0x60
    dd 0xbf040f17    ; 04c88: s_cmp_lt_i32 s23, s15
    dd 0xa9820214    ; 04c8c: s_add_nc_u64 s[2:3], s[20:21], s[2:3]
    dd 0xf4008901, 0xf8000000    ; 04c90: s_load_b512 s[36:51], s[2:3], 0x0
    dd 0xf4006601, 0xf8000040    ; 04c98: s_load_b256 s[24:31], s[2:3], 0x40
    dd 0xbfa10263    ; 04ca0: s_cbranch_scc0 611
    dd 0xbf0c8116    ; 04ca4: s_bitcmp0_b32 s22, 1
    dd 0xbfc70000    ; 04ca8: s_wait_kmcnt 0x0
    dd 0x984980c1    ; 04cac: s_cselect_b32 s73, -1, 0
    dd 0x8b027e23    ; 04cb0: s_and_b32 s2, s35, exec_lo
    dd 0xbfa1028a    ; 04cb4: s_cbranch_scc0 650
    dd 0xbfc00003    ; 04cb8: s_wait_loadcnt 0x3
    dd 0x36544cff, 0x0000ffff    ; 04cbc: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 04cc4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 04ccc: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 04cd4: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 04ce0: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 04ce8: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 04cf4: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 04cfc: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0xbfc00002    ; 04d08: s_wait_loadcnt 0x2
    dd 0x365c44ff, 0x0000ffff    ; 04d0c: v_and_b32_e32 v46, 0xffff, v34
    dd 0xd4440005, 0x020244ff, 0x80010000    ; 04d14: v_cmp_gt_i32_e64 s5, 0x80010000, v34
    dd 0x365e46ff, 0x0000ffff    ; 04d20: v_and_b32_e32 v47, 0xffff, v35
    dd 0xd4440006, 0x020246ff, 0x80010000    ; 04d28: v_cmp_gt_i32_e64 s6, 0x80010000, v35
    dd 0x366048ff, 0x0000ffff    ; 04d34: v_and_b32_e32 v48, 0xffff, v36
    dd 0xd4440007, 0x020248ff, 0x80010000    ; 04d3c: v_cmp_gt_i32_e64 s7, 0x80010000, v36
    dd 0x36624aff, 0x0000ffff    ; 04d48: v_and_b32_e32 v49, 0xffff, v37
    dd 0xd4440008, 0x02024aff, 0x80010000    ; 04d50: v_cmp_gt_i32_e64 s8, 0x80010000, v37
    dd 0xbfc00001    ; 04d5c: s_wait_loadcnt 0x1
    dd 0x36643cff, 0x0000ffff    ; 04d60: v_and_b32_e32 v50, 0xffff, v30
    dd 0xd4440009, 0x02023cff, 0x80010000    ; 04d68: v_cmp_gt_i32_e64 s9, 0x80010000, v30
    dd 0x36663eff, 0x0000ffff    ; 04d74: v_and_b32_e32 v51, 0xffff, v31
    dd 0xd444000a, 0x02023eff, 0x80010000    ; 04d7c: v_cmp_gt_i32_e64 s10, 0x80010000, v31
    dd 0x366840ff, 0x0000ffff    ; 04d88: v_and_b32_e32 v52, 0xffff, v32
    dd 0xd444000b, 0x020240ff, 0x80010000    ; 04d90: v_cmp_gt_i32_e64 s11, 0x80010000, v32
    dd 0x366a42ff, 0x0000ffff    ; 04d9c: v_and_b32_e32 v53, 0xffff, v33
    dd 0xd444000c, 0x020242ff, 0x80010000    ; 04da4: v_cmp_gt_i32_e64 s12, 0x80010000, v33
    dd 0xbfc00000    ; 04db0: s_wait_loadcnt 0x0
    dd 0x366c34ff, 0x0000ffff    ; 04db4: v_and_b32_e32 v54, 0xffff, v26
    dd 0xd444000d, 0x020234ff, 0x80010000    ; 04dbc: v_cmp_gt_i32_e64 s13, 0x80010000, v26
    dd 0x366e36ff, 0x0000ffff    ; 04dc8: v_and_b32_e32 v55, 0xffff, v27
    dd 0xd444000e, 0x020236ff, 0x80010000    ; 04dd0: v_cmp_gt_i32_e64 s14, 0x80010000, v27
    dd 0xf4102580, 0xf8000000    ; 04ddc: s_load_b64 s[22:23], s[0:1], 0x0 nv
    dd 0x367038ff, 0x0000ffff    ; 04de4: v_and_b32_e32 v56, 0xffff, v28
    dd 0xd444000f, 0x020238ff, 0x80010000    ; 04dec: v_cmp_gt_i32_e64 s15, 0x80010000, v28
    dd 0x36723aff, 0x0000ffff    ; 04df8: v_and_b32_e32 v57, 0xffff, v29
    dd 0xd4440010, 0x02023aff, 0x80010000    ; 04e00: v_cmp_gt_i32_e64 s16, 0x80010000, v29
    dd 0xd44a0011, 0x020254ff, 0x00008000    ; 04e0c: v_cmp_eq_u32_e64 s17, 0x8000, v42
    dd 0xd44a0012, 0x020256ff, 0x00008000    ; 04e18: v_cmp_eq_u32_e64 s18, 0x8000, v43
    dd 0xd44a0013, 0x020258ff, 0x00008000    ; 04e24: v_cmp_eq_u32_e64 s19, 0x8000, v44
    dd 0xd44a0014, 0x02025aff, 0x00008000    ; 04e30: v_cmp_eq_u32_e64 s20, 0x8000, v45
    dd 0xd44a0015, 0x02025cff, 0x00008000    ; 04e3c: v_cmp_eq_u32_e64 s21, 0x8000, v46
    dd 0x8c11116a    ; 04e48: s_or_b32 s17, vcc_lo, s17
    dd 0x8c021202    ; 04e4c: s_or_b32 s2, s2, s18
    dd 0x8c031303    ; 04e50: s_or_b32 s3, s3, s19
    dd 0x8c041404    ; 04e54: s_or_b32 s4, s4, s20
    dd 0x8c051505    ; 04e58: s_or_b32 s5, s5, s21
    dd 0x8c021102    ; 04e5c: s_or_b32 s2, s2, s17
    dd 0x7c945eff, 0x00008000    ; 04e60: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c030203    ; 04e68: s_or_b32 s3, s3, s2
    dd 0xd44a0002, 0x020260ff, 0x00008000    ; 04e6c: v_cmp_eq_u32_e64 s2, 0x8000, v48
    dd 0x8c040304    ; 04e78: s_or_b32 s4, s4, s3
    dd 0xd44a0003, 0x020262ff, 0x00008000    ; 04e7c: v_cmp_eq_u32_e64 s3, 0x8000, v49
    dd 0x8c066a06    ; 04e88: s_or_b32 s6, s6, vcc_lo
    dd 0x7c9464ff, 0x00008000    ; 04e8c: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v50
    dd 0x8c020207    ; 04e94: s_or_b32 s2, s7, s2
    dd 0x8c050506    ; 04e98: s_or_b32 s5, s6, s5
    dd 0x8c030308    ; 04e9c: s_or_b32 s3, s8, s3
    dd 0x8c020502    ; 04ea0: s_or_b32 s2, s2, s5
    dd 0x8c056a09    ; 04ea4: s_or_b32 s5, s9, vcc_lo
    dd 0x8c020203    ; 04ea8: s_or_b32 s2, s3, s2
    dd 0x7c9466ff, 0x00008000    ; 04eac: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c060402    ; 04eb4: s_or_b32 s6, s2, s4
    dd 0xd44a0002, 0x020268ff, 0x00008000    ; 04eb8: v_cmp_eq_u32_e64 s2, 0x8000, v52
    dd 0xd44a0003, 0x02026aff, 0x00008000    ; 04ec4: v_cmp_eq_u32_e64 s3, 0x8000, v53
    dd 0xd44a0004, 0x02026cff, 0x00008000    ; 04ed0: v_cmp_eq_u32_e64 s4, 0x8000, v54
    dd 0x8c076a0a    ; 04edc: s_or_b32 s7, s10, vcc_lo
    dd 0x7c946eff, 0x00008000    ; 04ee0: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v55
    dd 0x8c02020b    ; 04ee8: s_or_b32 s2, s11, s2
    dd 0x8c03030c    ; 04eec: s_or_b32 s3, s12, s3
    dd 0x8c04040d    ; 04ef0: s_or_b32 s4, s13, s4
    dd 0x8c050507    ; 04ef4: s_or_b32 s5, s7, s5
    dd 0x8c076a0e    ; 04ef8: s_or_b32 s7, s14, vcc_lo
    dd 0x8c020502    ; 04efc: s_or_b32 s2, s2, s5
    dd 0x8c070407    ; 04f00: s_or_b32 s7, s7, s4
    dd 0x8c020203    ; 04f04: s_or_b32 s2, s3, s2
    dd 0x7c9470ff, 0x00008000    ; 04f08: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v56
    dd 0x8c030602    ; 04f10: s_or_b32 s3, s2, s6
    dd 0xd44a0002, 0x020272ff, 0x00008000    ; 04f14: v_cmp_eq_u32_e64 s2, 0x8000, v57
    dd 0x8c066a0f    ; 04f20: s_or_b32 s6, s15, vcc_lo
    dd 0x8c020210    ; 04f24: s_or_b32 s2, s16, s2
    dd 0x8c060706    ; 04f28: s_or_b32 s6, s6, s7
    dd 0xbf870499    ; 04f2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020602    ; 04f30: s_or_b32 s2, s2, s6
    dd 0x8f020302    ; 04f34: s_nor_b32 s2, s2, s3
    dd 0xbf870499    ; 04f38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 04f3c: s_and_saveexec_b32 s3, s2
    dd 0x8d02037e    ; 04f40: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa5001b    ; 04f44: s_cbranch_execz 27
    dd 0xbf850001    ; 04f48: s_clause 0x1
    dd 0xf4104100, 0xf8000008    ; 04f4c: s_load_b128 s[4:7], s[0:1], 0x8 nv
    dd 0xf4102200, 0xf8000018    ; 04f54: s_load_b64 s[8:9], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 04f5c: s_wait_kmcnt 0x0
    dd 0x8c8afe16, 0x00000000, 0xfe000000    ; 04f60: s_or_b64 s[10:11], s[22:23], 0xfe00000000000000
    dd 0xbe8c01ff, 0x00ffffff    ; 04f6c: s_mov_b64 s[12:13], 0xffffff
    dd 0xbe9201ff, 0x00ffffff    ; 04f74: s_mov_b64 s[18:19], 0xffffff
    dd 0xbe9401ff, 0x00ffffff    ; 04f7c: s_mov_b64 s[20:21], 0xffffff
    dd 0xbea201ff, 0x00ffffff    ; 04f84: s_mov_b64 s[34:35], 0xffffff
    dd 0xca100129, 0x2a2a0125    ; 04f8c: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 04f94: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0x8c05ff05, 0xfe000000    ; 04f9c: s_or_b32 s5, s5, 0xfe000000
    dd 0x8c07ff07, 0xfe000000    ; 04fa4: s_or_b32 s7, s7, 0xfe000000
    dd 0x8c09ff09, 0xfe000000    ; 04fac: s_or_b32 s9, s9, 0xfe000000
    dd 0xbecf2202    ; 04fb4: s_or_saveexec_b32 s79, s2
    dd 0x7e743a0a    ; 04fb8: v_mov_b64_e32 v[58:59], s[10:11]
    dd 0x7e783a0c    ; 04fbc: v_mov_b64_e32 v[60:61], s[12:13]
    dd 0x7e6c3a04    ; 04fc0: v_mov_b64_e32 v[54:55], s[4:5]
    dd 0x7e703a12    ; 04fc4: v_mov_b64_e32 v[56:57], s[18:19]
    dd 0x7e643a06    ; 04fc8: v_mov_b64_e32 v[50:51], s[6:7]
    dd 0x7e683a14    ; 04fcc: v_mov_b64_e32 v[52:53], s[20:21]
    dd 0x7e5c3a08    ; 04fd0: v_mov_b64_e32 v[46:47], s[8:9]
    dd 0x7e603a22    ; 04fd4: v_mov_b64_e32 v[48:49], s[34:35]
    dd 0x8d7e4f7e    ; 04fd8: s_xor_b32 exec_lo, exec_lo, s79
    dd 0xbfa50369    ; 04fdc: s_cbranch_execz 873
    dd 0xbf850001    ; 04fe0: s_clause 0x1
    dd 0xf4104d00, 0xf8000008    ; 04fe4: s_load_b128 s[52:55], s[0:1], 0x8 nv
    dd 0xf4102500, 0xf8000018    ; 04fec: s_load_b64 s[20:21], s[0:1], 0x18 nv
    dd 0xbfc70000    ; 04ff4: s_wait_kmcnt 0x0
    dd 0x8cb8fe16, 0x00000000, 0xfe000000    ; 04ff8: s_or_b64 s[56:57], s[22:23], 0xfe00000000000000
    dd 0xbeba01ff, 0x00ffffff    ; 05004: s_mov_b64 s[58:59], 0xffffff
    dd 0xbebe01ff, 0x00ffffff    ; 0500c: s_mov_b64 s[62:63], 0xffffff
    dd 0xbe9300ff, 0x00100000    ; 05014: s_mov_b32 s19, 0x100000
    dd 0xbe920080    ; 0501c: s_mov_b32 s18, 0
    dd 0x8c3dff35, 0xfe000000    ; 05020: s_or_b32 s61, s53, 0xfe000000
    dd 0x8c41ff37, 0xfe000000    ; 05028: s_or_b32 s65, s55, 0xfe000000
    dd 0xbeb5003d    ; 05030: s_mov_b32 s53, s61
    dd 0x8c15ff15, 0xfe000000    ; 05034: s_or_b32 s21, s21, 0xfe000000
    dd 0xbeb70041    ; 0503c: s_mov_b32 s55, s65
    dd 0xbfa00009    ; 05040: s_branch 9
    dd 0x8c7e027e    ; 05044: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05048: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02177e    ; 0504c: s_and_b32 s2, exec_lo, s23
    dd 0x91037e22    ; 05050: s_and_not1_b32 s3, s34, exec_lo
    dd 0x8b047e23    ; 05054: s_and_b32 s4, s35, exec_lo
    dd 0x8c121202    ; 05058: s_or_b32 s18, s2, s18
    dd 0x8c220403    ; 0505c: s_or_b32 s34, s3, s4
    dd 0x917e127e    ; 05060: s_and_not1_b32 exec_lo, exec_lo, s18
    dd 0xbfa5031e    ; 05064: s_cbranch_execz 798
    dd 0x36544cff, 0x0000ffff    ; 05068: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 05070: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 05078: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 05080: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 0508c: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 05094: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 050a0: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 050a8: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 050b4: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 050c0: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 050cc: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 050d8: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 050e4: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 050e8: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 050ec: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 050f0: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 050f4: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 050f8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 050fc: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 05100: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 05104: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 05108: s_and_saveexec_b32 s2, s3
    dd 0xbfa50004    ; 0510c: s_cbranch_execz 4
    dd 0xbf884f9f    ; 05110: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c7026, 0x00000045    ; 05114: buffer_load_b128 v[38:41], v69, s[56:59], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05120: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 05124: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365444ff, 0x0000ffff    ; 05128: v_and_b32_e32 v42, 0xffff, v34
    dd 0x7c8844ff, 0x80010000    ; 05130: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v34
    dd 0x365646ff, 0x0000ffff    ; 05138: v_and_b32_e32 v43, 0xffff, v35
    dd 0xd4440002, 0x020246ff, 0x80010000    ; 05140: v_cmp_gt_i32_e64 s2, 0x80010000, v35
    dd 0x365848ff, 0x0000ffff    ; 0514c: v_and_b32_e32 v44, 0xffff, v36
    dd 0xd4440003, 0x020248ff, 0x80010000    ; 05154: v_cmp_gt_i32_e64 s3, 0x80010000, v36
    dd 0x365a4aff, 0x0000ffff    ; 05160: v_and_b32_e32 v45, 0xffff, v37
    dd 0xd4440004, 0x02024aff, 0x80010000    ; 05168: v_cmp_gt_i32_e64 s4, 0x80010000, v37
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 05174: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 05180: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 0518c: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 05198: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 051a4: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 051a8: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 051ac: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 051b0: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 051b4: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 051b8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 051bc: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 051c0: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 051c4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 051c8: s_and_saveexec_b32 s2, s3
    dd 0xbfa50005    ; 051cc: s_cbranch_execz 5
    dd 0xbebc0034    ; 051d0: s_mov_b32 s60, s52
    dd 0xbf884f9f    ; 051d4: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c7822, 0x00000045    ; 051d8: buffer_load_b128 v[34:37], v69, s[60:63], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 051e4: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 051e8: s_or_b32 exec_lo, exec_lo, s2
    dd 0x36543cff, 0x0000ffff    ; 051ec: v_and_b32_e32 v42, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 051f4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x36563eff, 0x0000ffff    ; 051fc: v_and_b32_e32 v43, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 05204: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365840ff, 0x0000ffff    ; 05210: v_and_b32_e32 v44, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 05218: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365a42ff, 0x0000ffff    ; 05224: v_and_b32_e32 v45, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 0522c: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 05238: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 05244: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 05250: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 0525c: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 05268: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 0526c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05270: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05274: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 05278: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 0527c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05280: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 05284: s_or_b32 s3, s4, s2
    dd 0xbf870009    ; 05288: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 0528c: s_and_saveexec_b32 s2, s3
    dd 0xbfa50007    ; 05290: s_cbranch_execz 7
    dd 0xbec00036    ; 05294: s_mov_b32 s64, s54
    dd 0xbec2003e    ; 05298: s_mov_b32 s66, s62
    dd 0xbec3003f    ; 0529c: s_mov_b32 s67, s63
    dd 0xbf884f9f    ; 052a0: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c801e, 0x00000045    ; 052a4: buffer_load_b128 v[30:33], v69, s[64:67], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 052b0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 052b4: s_or_b32 exec_lo, exec_lo, s2
    dd 0x365434ff, 0x0000ffff    ; 052b8: v_and_b32_e32 v42, 0xffff, v26
    dd 0x7c8834ff, 0x80010000    ; 052c0: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v26
    dd 0x365636ff, 0x0000ffff    ; 052c8: v_and_b32_e32 v43, 0xffff, v27
    dd 0xd4440002, 0x020236ff, 0x80010000    ; 052d0: v_cmp_gt_i32_e64 s2, 0x80010000, v27
    dd 0x365838ff, 0x0000ffff    ; 052dc: v_and_b32_e32 v44, 0xffff, v28
    dd 0xbe960080    ; 052e4: s_mov_b32 s22, 0
    dd 0xd4440003, 0x020238ff, 0x80010000    ; 052e8: v_cmp_gt_i32_e64 s3, 0x80010000, v28
    dd 0x365a3aff, 0x0000ffff    ; 052f4: v_and_b32_e32 v45, 0xffff, v29
    dd 0xd4440004, 0x02023aff, 0x80010000    ; 052fc: v_cmp_gt_i32_e64 s4, 0x80010000, v29
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 05308: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 05314: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 05320: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 0532c: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 05338: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 0533c: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05340: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05344: s_or_b32 s4, s4, s8
    dd 0x8c020502    ; 05348: s_or_b32 s2, s2, s5
    dd 0xbf870499    ; 0534c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05350: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05354: s_or_b32 s2, s4, s2
    dd 0xbf870009    ; 05358: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe892002    ; 0535c: s_and_saveexec_b32 s9, s2
    dd 0xbfa5002f    ; 05360: s_cbranch_execz 47
    dd 0xbe96003e    ; 05364: s_mov_b32 s22, s62
    dd 0xbe97003f    ; 05368: s_mov_b32 s23, s63
    dd 0xbf884f9f    ; 0536c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c281a, 0x00000045    ; 05370: buffer_load_b128 v[26:29], v69, s[20:23], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 0537c: s_wait_loadcnt 0x0
    dd 0x365434ff, 0x0000ffff    ; 05380: v_and_b32_e32 v42, 0xffff, v26
    dd 0x365636ff, 0x0000ffff    ; 05388: v_and_b32_e32 v43, 0xffff, v27
    dd 0x365838ff, 0x0000ffff    ; 05390: v_and_b32_e32 v44, 0xffff, v28
    dd 0x365a3aff, 0x0000ffff    ; 05398: v_and_b32_e32 v45, 0xffff, v29
    dd 0x7c8834ff, 0x80010000    ; 053a0: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v26
    dd 0xd4440002, 0x020236ff, 0x80010000    ; 053a8: v_cmp_gt_i32_e64 s2, 0x80010000, v27
    dd 0xd4440003, 0x020238ff, 0x80010000    ; 053b4: v_cmp_gt_i32_e64 s3, 0x80010000, v28
    dd 0xd4440004, 0x02023aff, 0x80010000    ; 053c0: v_cmp_gt_i32_e64 s4, 0x80010000, v29
    dd 0xd44a0005, 0x020254ff, 0x00008000    ; 053cc: v_cmp_eq_u32_e64 s5, 0x8000, v42
    dd 0xd44a0006, 0x020256ff, 0x00008000    ; 053d8: v_cmp_eq_u32_e64 s6, 0x8000, v43
    dd 0xd44a0007, 0x020258ff, 0x00008000    ; 053e4: v_cmp_eq_u32_e64 s7, 0x8000, v44
    dd 0xd44a0008, 0x02025aff, 0x00008000    ; 053f0: v_cmp_eq_u32_e64 s8, 0x8000, v45
    dd 0x8c05056a    ; 053fc: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05400: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05404: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05408: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 0540c: s_or_b32 s2, s5, s2
    dd 0xbf870009    ; 05410: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c020203    ; 05414: s_or_b32 s2, s3, s2
    dd 0xbfc50000    ; 05418: s_wait_xcnt 0x0
    dd 0x8c160204    ; 0541c: s_or_b32 s22, s4, s2
    dd 0x8c7e097e    ; 05420: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbfc00000    ; 05424: s_wait_loadcnt 0x0
    dd 0x36544cff, 0x0000ffff    ; 05428: v_and_b32_e32 v42, 0xffff, v38
    dd 0x7c884cff, 0x80010000    ; 05430: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v38
    dd 0x36564eff, 0x0000ffff    ; 05438: v_and_b32_e32 v43, 0xffff, v39
    dd 0xd4440002, 0x02024eff, 0x80010000    ; 05440: v_cmp_gt_i32_e64 s2, 0x80010000, v39
    dd 0x365850ff, 0x0000ffff    ; 0544c: v_and_b32_e32 v44, 0xffff, v40
    dd 0xd4440003, 0x020250ff, 0x80010000    ; 05454: v_cmp_gt_i32_e64 s3, 0x80010000, v40
    dd 0x365a52ff, 0x0000ffff    ; 05460: v_and_b32_e32 v45, 0xffff, v41
    dd 0xd4440004, 0x020252ff, 0x80010000    ; 05468: v_cmp_gt_i32_e64 s4, 0x80010000, v41
    dd 0x365c44ff, 0x0000ffff    ; 05474: v_and_b32_e32 v46, 0xffff, v34
    dd 0xd4440005, 0x020244ff, 0x80010000    ; 0547c: v_cmp_gt_i32_e64 s5, 0x80010000, v34
    dd 0x365e46ff, 0x0000ffff    ; 05488: v_and_b32_e32 v47, 0xffff, v35
    dd 0xbe9700c1    ; 05490: s_mov_b32 s23, -1
    dd 0xd4440006, 0x020246ff, 0x80010000    ; 05494: v_cmp_gt_i32_e64 s6, 0x80010000, v35
    dd 0x8c237e23    ; 054a0: s_or_b32 s35, s35, exec_lo
    dd 0x366048ff, 0x0000ffff    ; 054a4: v_and_b32_e32 v48, 0xffff, v36
    dd 0xd4440007, 0x020248ff, 0x80010000    ; 054ac: v_cmp_gt_i32_e64 s7, 0x80010000, v36
    dd 0x36624aff, 0x0000ffff    ; 054b8: v_and_b32_e32 v49, 0xffff, v37
    dd 0xd4440008, 0x02024aff, 0x80010000    ; 054c0: v_cmp_gt_i32_e64 s8, 0x80010000, v37
    dd 0x36643cff, 0x0000ffff    ; 054cc: v_and_b32_e32 v50, 0xffff, v30
    dd 0xd4440009, 0x02023cff, 0x80010000    ; 054d4: v_cmp_gt_i32_e64 s9, 0x80010000, v30
    dd 0x36663eff, 0x0000ffff    ; 054e0: v_and_b32_e32 v51, 0xffff, v31
    dd 0xd444000a, 0x02023eff, 0x80010000    ; 054e8: v_cmp_gt_i32_e64 s10, 0x80010000, v31
    dd 0x366840ff, 0x0000ffff    ; 054f4: v_and_b32_e32 v52, 0xffff, v32
    dd 0xd444000b, 0x020240ff, 0x80010000    ; 054fc: v_cmp_gt_i32_e64 s11, 0x80010000, v32
    dd 0x366a42ff, 0x0000ffff    ; 05508: v_and_b32_e32 v53, 0xffff, v33
    dd 0xd444000c, 0x020242ff, 0x80010000    ; 05510: v_cmp_gt_i32_e64 s12, 0x80010000, v33
    dd 0xd44a000d, 0x020254ff, 0x00008000    ; 0551c: v_cmp_eq_u32_e64 s13, 0x8000, v42
    dd 0xd44a000e, 0x020256ff, 0x00008000    ; 05528: v_cmp_eq_u32_e64 s14, 0x8000, v43
    dd 0xd44a000f, 0x020258ff, 0x00008000    ; 05534: v_cmp_eq_u32_e64 s15, 0x8000, v44
    dd 0xd44a0010, 0x02025aff, 0x00008000    ; 05540: v_cmp_eq_u32_e64 s16, 0x8000, v45
    dd 0xd44a0011, 0x02025cff, 0x00008000    ; 0554c: v_cmp_eq_u32_e64 s17, 0x8000, v46
    dd 0x8c0d0d6a    ; 05558: s_or_b32 s13, vcc_lo, s13
    dd 0x8c020e02    ; 0555c: s_or_b32 s2, s2, s14
    dd 0x8c030f03    ; 05560: s_or_b32 s3, s3, s15
    dd 0x8c041004    ; 05564: s_or_b32 s4, s4, s16
    dd 0x8c051105    ; 05568: s_or_b32 s5, s5, s17
    dd 0x8c020d02    ; 0556c: s_or_b32 s2, s2, s13
    dd 0x7c945eff, 0x00008000    ; 05570: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v47
    dd 0x8c030203    ; 05578: s_or_b32 s3, s3, s2
    dd 0xd44a0002, 0x020260ff, 0x00008000    ; 0557c: v_cmp_eq_u32_e64 s2, 0x8000, v48
    dd 0x8c040304    ; 05588: s_or_b32 s4, s4, s3
    dd 0xd44a0003, 0x020262ff, 0x00008000    ; 0558c: v_cmp_eq_u32_e64 s3, 0x8000, v49
    dd 0x8c066a06    ; 05598: s_or_b32 s6, s6, vcc_lo
    dd 0x7c9464ff, 0x00008000    ; 0559c: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v50
    dd 0x8c020207    ; 055a4: s_or_b32 s2, s7, s2
    dd 0x8c050506    ; 055a8: s_or_b32 s5, s6, s5
    dd 0x8c030308    ; 055ac: s_or_b32 s3, s8, s3
    dd 0x8c020502    ; 055b0: s_or_b32 s2, s2, s5
    dd 0x8c056a09    ; 055b4: s_or_b32 s5, s9, vcc_lo
    dd 0x8c020203    ; 055b8: s_or_b32 s2, s3, s2
    dd 0x7c9466ff, 0x00008000    ; 055bc: v_cmp_eq_u32_e32 vcc_lo, 0x8000, v51
    dd 0x8c040204    ; 055c4: s_or_b32 s4, s4, s2
    dd 0xd44a0002, 0x020268ff, 0x00008000    ; 055c8: v_cmp_eq_u32_e64 s2, 0x8000, v52
    dd 0xd44a0003, 0x02026aff, 0x00008000    ; 055d4: v_cmp_eq_u32_e64 s3, 0x8000, v53
    dd 0x8c066a0a    ; 055e0: s_or_b32 s6, s10, vcc_lo
    dd 0x8c02020b    ; 055e4: s_or_b32 s2, s11, s2
    dd 0x8c03030c    ; 055e8: s_or_b32 s3, s12, s3
    dd 0x8c050506    ; 055ec: s_or_b32 s5, s6, s5
    dd 0xbf870499    ; 055f0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020502    ; 055f4: s_or_b32 s2, s2, s5
    dd 0x8c020203    ; 055f8: s_or_b32 s2, s3, s2
    dd 0xbf870499    ; 055fc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020204    ; 05600: s_or_b32 s2, s4, s2
    dd 0x8c031602    ; 05604: s_or_b32 s3, s2, s22
    dd 0xbf870009    ; 05608: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 0560c: s_and_saveexec_b32 s2, s3
    dd 0xbfa5fe8c    ; 05610: s_cbranch_execz 65164
    dd 0x8113c113    ; 05614: s_add_co_i32 s19, s19, -1
    dd 0xbf870009    ; 05618: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068013    ; 0561c: s_cmp_eq_u32 s19, 0
    dd 0x980380c1    ; 05620: s_cselect_b32 s3, -1, 0
    dd 0x91237e23    ; 05624: s_and_not1_b32 s35, s35, exec_lo
    dd 0x92177e03    ; 05628: s_or_not1_b32 s23, s3, exec_lo
    dd 0xbfa0fe85    ; 0562c: s_branch 65157
    dd 0xbfc00003    ; 05630: s_wait_loadcnt 0x3
    dd 0x30140281    ; 05634: v_lshlrev_b32_e32 v10, 1, v1
    dd 0xbe840080    ; 05638: s_mov_b32 s4, 0
    dd 0x32020281    ; 0563c: v_lshrrev_b32_e32 v1, 1, v1
    dd 0x8b028652    ; 05640: s_and_b32 s2, s82, 6
    dd 0xbfc70000    ; 05644: s_wait_kmcnt 0x0
    dd 0xbfc00002    ; 05648: s_wait_loadcnt 0x2
    dd 0xd635000e, 0x0429fe4e, 0x00001020    ; 0564c: v_mad_u32 v14, s78, 0x1020, v10
    dd 0xbe850004    ; 05658: s_mov_b32 s5, s4
    dd 0x7e1e0280    ; 0565c: v_mov_b32_e32 v15, 0
    dd 0x84038252    ; 05660: s_lshl_b32 s3, s82, 2
    dd 0xbe860004    ; 05664: s_mov_b32 s6, s4
    dd 0x84028202    ; 05668: s_lshl_b32 s2, s2, 2
    dd 0xbe870004    ; 0566c: s_mov_b32 s7, s4
    dd 0xd60b0010, 0x00094901    ; 05670: v_mad_u32_u24 v16, v1, 36, s2
    dd 0x8c028403    ; 05678: s_or_b32 s2, s3, 4
    dd 0x7e183a06    ; 0567c: v_mov_b64_e32 v[12:13], s[6:7]
    dd 0x7e143a04    ; 05680: v_mov_b64_e32 v[10:11], s[4:5]
    dd 0xd60b0001, 0x00094901    ; 05684: v_mad_u32_u24 v1, v1, 36, s2
    dd 0xbf881f9f    ; 0568c: s_wait_alu depctr_va_vdst(1)
    dd 0xdb7c2400, 0x00000a0e    ; 05690: ds_store_b128 v14, v[10:13] offset:9216
    dd 0xdb7c2800, 0x00000a0e    ; 05698: ds_store_b128 v14, v[10:13] offset:10240
    dd 0xdb7c2c00, 0x00000a0e    ; 056a0: ds_store_b128 v14, v[10:13] offset:11264
    dd 0xdb7c3000, 0x00000a0e    ; 056a8: ds_store_b128 v14, v[10:13] offset:12288
    dd 0xbf880f9f    ; 056b0: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000f01    ; 056b4: ds_store_b32 v1, v15
    dd 0xd8380900, 0x000f0f10    ; 056bc: ds_store_2addr_b32 v16, v15, v15 offset1:9
    dd 0xd8381209, 0x000f0f01    ; 056c4: ds_store_2addr_b32 v1, v15, v15 offset0:9 offset1:18
    dd 0xd8381b12, 0x000f0f10    ; 056cc: ds_store_2addr_b32 v16, v15, v15 offset0:18 offset1:27
    dd 0xd834006c, 0x00000f01    ; 056d4: ds_store_b32 v1, v15 offset:108
    dd 0xbfa008f6    ; 056dc: s_branch 2294
    dd 0xbeba0054    ; 056e0: s_mov_b32 s58, s84
    dd 0xbf02800e    ; 056e4: s_cmp_gt_i32 s14, 0
    dd 0x980280c1    ; 056e8: s_cselect_b32 s2, -1, 0
    dd 0x8b037e22    ; 056ec: s_and_b32 s3, s34, exec_lo
    dd 0xbfa10265    ; 056f0: s_cbranch_scc0 613
    dd 0x8b027e02    ; 056f4: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10297    ; 056f8: s_cbranch_scc0 663
    dd 0xf4102300, 0xf80000d0    ; 056fc: s_load_b64 s[12:13], s[0:1], 0xd0 nv
    dd 0xbfc00003    ; 05704: s_wait_loadcnt 0x3
    dd 0xca100080, 0x2a280080    ; 05708: v_dual_mov_b32 v42, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x26260080    ; 05710: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xbfc00002    ; 05718: s_wait_loadcnt 0x2
    dd 0x7e480280    ; 0571c: v_mov_b32_e32 v36, 0
    dd 0xbe950080    ; 05720: s_mov_b32 s21, 0
    dd 0x7e4a0280    ; 05724: v_mov_b32_e32 v37, 0
    dd 0xbe8a00ff, 0x00ffffff    ; 05728: s_mov_b32 s10, 0xffffff
    dd 0x7e440280    ; 05730: v_mov_b32_e32 v34, 0
    dd 0xbe9201ff, 0x00ffffff    ; 05734: s_mov_b64 s[18:19], 0xffffff
    dd 0x7e460280    ; 0573c: v_mov_b32_e32 v35, 0
    dd 0xbe940015    ; 05740: s_mov_b32 s20, s21
    dd 0xbfc00000    ; 05744: s_wait_loadcnt 0x0
    dd 0xca100081, 0x2b1a00ff, 0x80008000    ; 05748: v_dual_mov_b32 v43, 1 :: v_dual_mov_b32 v26, 0x80008000
    dd 0xbf870001    ; 05754: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca100080, 0x281a011a    ; 05758: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v27, v26
    dd 0xbfc70000    ; 05760: s_wait_kmcnt 0x0
    dd 0xbf10800c    ; 05764: s_cmp_eq_u64 s[12:13], 0
    dd 0x7e38031a    ; 05768: v_mov_b32_e32 v28, v26
    dd 0x980f80c1    ; 0576c: s_cselect_b32 s15, -1, 0
    dd 0x7e3a031a    ; 05770: v_mov_b32_e32 v29, v26
    dd 0xbed4003a    ; 05774: s_mov_b32 s84, s58
    dd 0x84828314    ; 05778: s_lshl_b64 s[2:3], s[20:21], 3
    dd 0xbe8b0015    ; 0577c: s_mov_b32 s11, s21
    dd 0xa9820200    ; 05780: s_add_nc_u64 s[2:3], s[0:1], s[2:3]
    dd 0xf4102081, 0xf8000000    ; 05784: s_load_b64 s[2:3], s[2:3], 0x0 nv
    dd 0xbfc70000    ; 0578c: s_wait_kmcnt 0x0
    dd 0x8c90fe02, 0x00000000, 0xfe000000    ; 05790: s_or_b64 s[16:17], s[2:3], 0xfe00000000000000
    dd 0xbf870009    ; 0579c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe880010    ; 057a0: s_mov_b32 s8, s16
    dd 0xbe890011    ; 057a4: s_mov_b32 s9, s17
    dd 0xbf880f9f    ; 057a8: s_wait_alu depctr_va_vdst(0)
    dd 0xc405c07c, 0x408c101e, 0x00000045    ; 057ac: buffer_load_b128 v[30:33], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 057b8: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 057bc: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 057c4: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 057cc: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 057d4: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 057e0: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 057e8: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 057f4: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 057fc: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 05808: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05814: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05820: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xbfc50000    ; 0582c: s_wait_xcnt 0x0
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05830: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 0583c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05840: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05844: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05848: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 0584c: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 05850: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05854: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05858: s_or_b32 s2, s4, s2
    dd 0xbf870009    ; 0585c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe892002    ; 05860: s_and_saveexec_b32 s9, s2
    dd 0xbfa60027    ; 05864: s_cbranch_execnz 39
    dd 0x8c7e097e    ; 05868: s_or_b32 exec_lo, exec_lo, s9
    dd 0xbf88cf9f    ; 0586c: s_wait_alu depctr_va_vdst(12)
    dd 0xc407407c, 0x408c201a, 0x00000045    ; 05870: buffer_store_b128 v[26:29], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbe8200ff, 0xffff0000    ; 0587c: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05884: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001e0002, 0x2d401e2c    ; 05888: v_dual_lshlrev_b32 v44, 16, v30 :: v_dual_bitop2_b32 v45, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05894: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001f0002, 0x1f401f1e    ; 0589c: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 058a8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 058b0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00200002, 0x2f40202e    ; 058b4: v_dual_lshlrev_b32 v46, 16, v32 :: v_dual_bitop2_b32 v47, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 058c0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00210002, 0x21402120    ; 058c8: v_dual_lshlrev_b32 v32, 16, v33 :: v_dual_bitop2_b32 v33, s2, v33 bitop3:0x40
    dd 0xcc294026, 0x1a023d26    ; 058d4: v_pk_add_f32 v[38:39], v[38:39], v[30:31]
    dd 0xcc294028, 0x1a025928    ; 058dc: v_pk_add_f32 v[40:41], v[40:41], v[44:45]
    dd 0xcc294024, 0x1a025d24    ; 058e4: v_pk_add_f32 v[36:37], v[36:37], v[46:47]
    dd 0x81148114    ; 058ec: s_add_co_i32 s20, s20, 1
    dd 0xcc294022, 0x1a024122    ; 058f0: v_pk_add_f32 v[34:35], v[34:35], v[32:33]
    dd 0xbf060e14    ; 058f8: s_cmp_eq_u32 s20, s14
    dd 0xbfa1ff9e    ; 058fc: s_cbranch_scc0 65438
    dd 0xbfa00220    ; 05900: s_branch 544
    dd 0xbe9600ff, 0x00100000    ; 05904: s_mov_b32 s22, 0x100000
    dd 0xbe8b0080    ; 0590c: s_mov_b32 s11, 0
    dd 0xbfa00019    ; 05910: s_branch 25
    dd 0x8c7e027e    ; 05914: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 05918: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x92397e38    ; 0591c: s_or_not1_b32 s57, s56, exec_lo
    dd 0x92387e37    ; 05920: s_or_not1_b32 s56, s55, exec_lo
    dd 0x8c7e367e    ; 05924: s_or_b32 exec_lo, exec_lo, s54
    dd 0xbf870009    ; 05928: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x92377e39    ; 0592c: s_or_not1_b32 s55, s57, exec_lo
    dd 0x92367e38    ; 05930: s_or_not1_b32 s54, s56, exec_lo
    dd 0x8c7e357e    ; 05934: s_or_b32 exec_lo, exec_lo, s53
    dd 0xbf870009    ; 05938: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x91027e23    ; 0593c: s_and_not1_b32 s2, s35, exec_lo
    dd 0x8b037e37    ; 05940: s_and_b32 s3, s55, exec_lo
    dd 0x91047e22    ; 05944: s_and_not1_b32 s4, s34, exec_lo
    dd 0x8b057e36    ; 05948: s_and_b32 s5, s54, exec_lo
    dd 0x8c230302    ; 0594c: s_or_b32 s35, s2, s3
    dd 0x8c220504    ; 05950: s_or_b32 s34, s4, s5
    dd 0x8c7e347e    ; 05954: s_or_b32 exec_lo, exec_lo, s52
    dd 0xbf870009    ; 05958: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b02227e    ; 0595c: s_and_b32 s2, exec_lo, s34
    dd 0x91037e17    ; 05960: s_and_not1_b32 s3, s23, exec_lo
    dd 0x8b047e23    ; 05964: s_and_b32 s4, s35, exec_lo
    dd 0x8c0b0b02    ; 05968: s_or_b32 s11, s2, s11
    dd 0x8c170403    ; 0596c: s_or_b32 s23, s3, s4
    dd 0x917e0b7e    ; 05970: s_and_not1_b32 exec_lo, exec_lo, s11
    dd 0xbfa500cb    ; 05974: s_cbranch_execz 203
    dd 0x8c237e23    ; 05978: s_or_b32 s35, s35, exec_lo
    dd 0x8c227e22    ; 0597c: s_or_b32 s34, s34, exec_lo
    dd 0xbf884f9f    ; 05980: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 05984: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 05990: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 05994: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 0599c: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 059a4: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 059ac: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 059b8: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 059c0: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 059cc: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 059d4: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 059e0: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 059ec: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 059f8: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05a04: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 05a10: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05a14: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05a18: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05a1c: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 05a20: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 05a24: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05a28: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05a2c: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 05a30: s_wait_xcnt 0x0
    dd 0xbe832002    ; 05a34: s_and_saveexec_b32 s3, s2
    dd 0xbf870009    ; 05a38: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8d34037e    ; 05a3c: s_xor_b32 s52, exec_lo, s3
    dd 0xbfa5ffc4    ; 05a40: s_cbranch_execz 65476
    dd 0xbeb600c1    ; 05a44: s_mov_b32 s54, -1
    dd 0xbeb700c1    ; 05a48: s_mov_b32 s55, -1
    dd 0xbf884f9f    ; 05a4c: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 05a50: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 05a5c: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 05a60: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 05a68: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 05a70: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 05a78: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 05a84: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 05a8c: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 05a98: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 05aa0: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 05aac: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05ab8: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05ac4: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05ad0: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 05adc: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05ae0: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05ae4: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05ae8: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 05aec: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 05af0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05af4: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05af8: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 05afc: s_wait_xcnt 0x0
    dd 0xbeb52002    ; 05b00: s_and_saveexec_b32 s53, s2
    dd 0xbfa5ff8b    ; 05b04: s_cbranch_execz 65419
    dd 0xbeb800c1    ; 05b08: s_mov_b32 s56, -1
    dd 0xbeb900c1    ; 05b0c: s_mov_b32 s57, -1
    dd 0xbf884f9f    ; 05b10: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 05b14: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 05b20: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 05b24: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 05b2c: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 05b34: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 05b3c: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 05b48: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 05b50: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 05b5c: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 05b64: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 05b70: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05b7c: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05b88: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05b94: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 05ba0: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05ba4: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05ba8: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05bac: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 05bb0: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 05bb4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05bb8: s_or_b32 s2, s3, s2
    dd 0x8c020204    ; 05bbc: s_or_b32 s2, s4, s2
    dd 0xbfc50000    ; 05bc0: s_wait_xcnt 0x0
    dd 0xbeb62002    ; 05bc4: s_and_saveexec_b32 s54, s2
    dd 0xbfa5ff56    ; 05bc8: s_cbranch_execz 65366
    dd 0xbf884f9f    ; 05bcc: s_wait_alu depctr_va_vdst(4)
    dd 0xc405c07c, 0x408c201e, 0x00000045    ; 05bd0: buffer_load_b128 v[30:33], v69, s[16:19], null offen scope:SCOPE_SYS
    dd 0xbfc00000    ; 05bdc: s_wait_loadcnt 0x0
    dd 0x36583cff, 0x0000ffff    ; 05be0: v_and_b32_e32 v44, 0xffff, v30
    dd 0x7c883cff, 0x80010000    ; 05be8: v_cmp_gt_i32_e32 vcc_lo, 0x80010000, v30
    dd 0x365a3eff, 0x0000ffff    ; 05bf0: v_and_b32_e32 v45, 0xffff, v31
    dd 0xd4440002, 0x02023eff, 0x80010000    ; 05bf8: v_cmp_gt_i32_e64 s2, 0x80010000, v31
    dd 0x365c40ff, 0x0000ffff    ; 05c04: v_and_b32_e32 v46, 0xffff, v32
    dd 0xd4440003, 0x020240ff, 0x80010000    ; 05c0c: v_cmp_gt_i32_e64 s3, 0x80010000, v32
    dd 0x365e42ff, 0x0000ffff    ; 05c18: v_and_b32_e32 v47, 0xffff, v33
    dd 0xd4440004, 0x020242ff, 0x80010000    ; 05c20: v_cmp_gt_i32_e64 s4, 0x80010000, v33
    dd 0xd44a0005, 0x020258ff, 0x00008000    ; 05c2c: v_cmp_eq_u32_e64 s5, 0x8000, v44
    dd 0xd44a0006, 0x02025aff, 0x00008000    ; 05c38: v_cmp_eq_u32_e64 s6, 0x8000, v45
    dd 0xd44a0007, 0x02025cff, 0x00008000    ; 05c44: v_cmp_eq_u32_e64 s7, 0x8000, v46
    dd 0xd44a0008, 0x02025eff, 0x00008000    ; 05c50: v_cmp_eq_u32_e64 s8, 0x8000, v47
    dd 0x8c05056a    ; 05c5c: s_or_b32 s5, vcc_lo, s5
    dd 0x8c020602    ; 05c60: s_or_b32 s2, s2, s6
    dd 0x8c030703    ; 05c64: s_or_b32 s3, s3, s7
    dd 0x8c040804    ; 05c68: s_or_b32 s4, s4, s8
    dd 0x8c020205    ; 05c6c: s_or_b32 s2, s5, s2
    dd 0xbf870499    ; 05c70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c020203    ; 05c74: s_or_b32 s2, s3, s2
    dd 0x8c030204    ; 05c78: s_or_b32 s3, s4, s2
    dd 0xbfc50000    ; 05c7c: s_wait_xcnt 0x0
    dd 0xbe822003    ; 05c80: s_and_saveexec_b32 s2, s3
    dd 0xbfa5ff23    ; 05c84: s_cbranch_execz 65315
    dd 0x8116c416    ; 05c88: s_add_co_i32 s22, s22, -4
    dd 0xbf870009    ; 05c8c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbf068016    ; 05c90: s_cmp_eq_u32 s22, 0
    dd 0x980380c1    ; 05c94: s_cselect_b32 s3, -1, 0
    dd 0x8d38c17e    ; 05c98: s_xor_b32 s56, exec_lo, -1
    dd 0x92377e03    ; 05c9c: s_or_not1_b32 s55, s3, exec_lo
    dd 0xbfa0ff1c    ; 05ca0: s_branch 65308
    dd 0x8c7e0b7e    ; 05ca4: s_or_b32 exec_lo, exec_lo, s11
    dd 0x8d02c117    ; 05ca8: s_xor_b32 s2, s23, -1
    dd 0xbf870499    ; 05cac: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 05cb0: s_and_saveexec_b32 s3, s2
    dd 0x8d02037e    ; 05cb4: s_xor_b32 s2, exec_lo, s3
    dd 0xbfa50005    ; 05cb8: s_cbranch_execz 5
    dd 0x8b6a0f7e    ; 05cbc: s_and_b32 vcc_lo, exec_lo, s15
    dd 0xbfa40003    ; 05cc0: s_cbranch_vccnz 3
    dd 0xee06800c, 0x158c0000, 0x0000002a    ; 05cc4: global_store_b32 v42, v43, s[12:13] scope:SCOPE_SYS
    dd 0xbfc50000    ; 05cd0: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 05cd4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbed4003a    ; 05cd8: s_mov_b32 s84, s58
    dd 0xbfa0fee2    ; 05cdc: s_branch 65250
    dd 0x8c7e127e    ; 05ce0: s_or_b32 exec_lo, exec_lo, s18
    dd 0x8d02c122    ; 05ce4: s_xor_b32 s2, s34, -1
    dd 0xbf870499    ; 05ce8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe832002    ; 05cec: s_and_saveexec_b32 s3, s2
    dd 0x8d04037e    ; 05cf0: s_xor_b32 s4, exec_lo, s3
    dd 0xbfa5000f    ; 05cf4: s_cbranch_execz 15
    dd 0xf4102080, 0xf80000d0    ; 05cf8: s_load_b64 s[2:3], s[0:1], 0xd0 nv
    dd 0xca100129, 0x2a2a0125    ; 05d00: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 05d08: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0xbfc70000    ; 05d10: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 05d14: s_cmp_eq_u64 s[2:3], 0
    dd 0xbfa20006    ; 05d18: s_cbranch_scc1 6
    dd 0xca100080, 0x2e2e0081    ; 05d1c: v_dual_mov_b32 v46, 0 :: v_dual_mov_b32 v47, 1
    dd 0xbf880f9f    ; 05d24: s_wait_alu depctr_va_vdst(0)
    dd 0xee068002, 0x178c0000, 0x0000002e    ; 05d28: global_store_b32 v46, v47, s[2:3] scope:SCOPE_SYS
    dd 0xbfc50000    ; 05d34: s_wait_xcnt 0x0
    dd 0xbe823004    ; 05d38: s_and_not1_saveexec_b32 s2, s4
    dd 0xca100129, 0x2a2a0125    ; 05d3c: v_dual_mov_b32 v42, v41 :: v_dual_mov_b32 v43, v37
    dd 0xca100121, 0x2c2c011d    ; 05d44: v_dual_mov_b32 v44, v33 :: v_dual_mov_b32 v45, v29
    dd 0x8c7e027e    ; 05d4c: s_or_b32 exec_lo, exec_lo, s2
    dd 0x7e783aff, 0x00ffffff    ; 05d50: v_mov_b64_e32 v[60:61], 0xffffff
    dd 0x7e743a38    ; 05d58: v_mov_b64_e32 v[58:59], s[56:57]
    dd 0x7e703aff, 0x00ffffff    ; 05d5c: v_mov_b64_e32 v[56:57], 0xffffff
    dd 0x7e6c3a34    ; 05d64: v_mov_b64_e32 v[54:55], s[52:53]
    dd 0x7e683aff, 0x00ffffff    ; 05d68: v_mov_b64_e32 v[52:53], 0xffffff
    dd 0x7e643a36    ; 05d70: v_mov_b64_e32 v[50:51], s[54:55]
    dd 0x7e603aff, 0x00ffffff    ; 05d74: v_mov_b64_e32 v[48:49], 0xffffff
    dd 0xbf88ff83    ; 05d7c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e5c3a14    ; 05d80: v_mov_b64_e32 v[46:47], s[20:21]
    dd 0x8c7e4f7e    ; 05d84: s_or_b32 exec_lo, exec_lo, s79
    dd 0xbe8400ff, 0x80008000    ; 05d88: s_mov_b32 s4, 0x80008000
    dd 0xbe82007e    ; 05d90: s_mov_b32 s2, exec_lo
    dd 0xbe850004    ; 05d94: s_mov_b32 s5, s4
    dd 0xbe860004    ; 05d98: s_mov_b32 s6, s4
    dd 0xbe870004    ; 05d9c: s_mov_b32 s7, s4
    dd 0xbe830002    ; 05da0: s_mov_b32 s3, s2
    dd 0x7e803a06    ; 05da4: v_mov_b64_e32 v[64:65], s[6:7]
    dd 0x7e7c3a04    ; 05da8: v_mov_b64_e32 v[62:63], s[4:5]
    dd 0x7e10053a    ; 05dac: v_readfirstlane_b32 s8, v58
    dd 0x7e12053b    ; 05db0: v_readfirstlane_b32 s9, v59
    dd 0x7e14053c    ; 05db4: v_readfirstlane_b32 s10, v60
    dd 0x7e16053d    ; 05db8: v_readfirstlane_b32 s11, v61
    dd 0xbf870113    ; 05dbc: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db47408    ; 05dc0: v_cmpx_eq_u64_e32 s[8:9], v[58:59]
    dd 0x7db4780a    ; 05dc4: v_cmpx_eq_u64_e32 s[10:11], v[60:61]
    dd 0xbf880f9f    ; 05dc8: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c103e, 0x00000045    ; 05dcc: buffer_store_b128 v[62:65], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05dd8: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05ddc: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05de0: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05de4: s_mov_b32 exec_lo, s2
    dd 0x7e783a06    ; 05de8: v_mov_b64_e32 v[60:61], s[6:7]
    dd 0x7e743a04    ; 05dec: v_mov_b64_e32 v[58:59], s[4:5]
    dd 0xbe82007e    ; 05df0: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 05df4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 05df8: s_mov_b32 s3, s2
    dd 0x7e100536    ; 05dfc: v_readfirstlane_b32 s8, v54
    dd 0x7e120537    ; 05e00: v_readfirstlane_b32 s9, v55
    dd 0x7e140538    ; 05e04: v_readfirstlane_b32 s10, v56
    dd 0x7e160539    ; 05e08: v_readfirstlane_b32 s11, v57
    dd 0xbf870113    ; 05e0c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db46c08    ; 05e10: v_cmpx_eq_u64_e32 s[8:9], v[54:55]
    dd 0x7db4700a    ; 05e14: v_cmpx_eq_u64_e32 s[10:11], v[56:57]
    dd 0xbf880f9f    ; 05e18: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c103a, 0x00000045    ; 05e1c: buffer_store_b128 v[58:61], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05e28: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05e2c: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05e30: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05e34: s_mov_b32 exec_lo, s2
    dd 0x7e703a06    ; 05e38: v_mov_b64_e32 v[56:57], s[6:7]
    dd 0x7e6c3a04    ; 05e3c: v_mov_b64_e32 v[54:55], s[4:5]
    dd 0xbe82007e    ; 05e40: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 05e44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 05e48: s_mov_b32 s3, s2
    dd 0x7e100532    ; 05e4c: v_readfirstlane_b32 s8, v50
    dd 0x7e120533    ; 05e50: v_readfirstlane_b32 s9, v51
    dd 0x7e140534    ; 05e54: v_readfirstlane_b32 s10, v52
    dd 0x7e160535    ; 05e58: v_readfirstlane_b32 s11, v53
    dd 0xbf870113    ; 05e5c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db46408    ; 05e60: v_cmpx_eq_u64_e32 s[8:9], v[50:51]
    dd 0x7db4680a    ; 05e64: v_cmpx_eq_u64_e32 s[10:11], v[52:53]
    dd 0xbf880f9f    ; 05e68: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c1036, 0x00000045    ; 05e6c: buffer_store_b128 v[54:57], v69, s[8:11], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05e78: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05e7c: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05e80: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05e84: s_mov_b32 exec_lo, s2
    dd 0x7e683a06    ; 05e88: v_mov_b64_e32 v[52:53], s[6:7]
    dd 0x7e643a04    ; 05e8c: v_mov_b64_e32 v[50:51], s[4:5]
    dd 0xbe82007e    ; 05e90: s_mov_b32 s2, exec_lo
    dd 0xbf870009    ; 05e94: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe830002    ; 05e98: s_mov_b32 s3, s2
    dd 0x7e08052e    ; 05e9c: v_readfirstlane_b32 s4, v46
    dd 0x7e0a052f    ; 05ea0: v_readfirstlane_b32 s5, v47
    dd 0x7e0c0530    ; 05ea4: v_readfirstlane_b32 s6, v48
    dd 0x7e0e0531    ; 05ea8: v_readfirstlane_b32 s7, v49
    dd 0xbf870113    ; 05eac: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x7db45c04    ; 05eb0: v_cmpx_eq_u64_e32 s[4:5], v[46:47]
    dd 0x7db46006    ; 05eb4: v_cmpx_eq_u64_e32 s[6:7], v[48:49]
    dd 0xbf880f9f    ; 05eb8: s_wait_alu depctr_va_vdst(0)
    dd 0xc407407c, 0x408c0832, 0x00000045    ; 05ebc: buffer_store_b128 v[50:53], v69, s[4:7], null offen scope:SCOPE_SYS
    dd 0xbfc50000    ; 05ec8: s_wait_xcnt 0x0
    dd 0xbe833603    ; 05ecc: s_and_not1_wrexec_b32 s3, s3
    dd 0xbfa6fff2    ; 05ed0: s_cbranch_execnz 65522
    dd 0xbefe0002    ; 05ed4: s_mov_b32 exec_lo, s2
    dd 0xbe8200ff, 0xffff0000    ; 05ed8: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05ee0: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00260002, 0x2f40262e    ; 05ee4: v_dual_lshlrev_b32 v46, 16, v38 :: v_dual_bitop2_b32 v47, s2, v38 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05ef0: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00270002, 0x27402726    ; 05ef8: v_dual_lshlrev_b32 v38, 16, v39 :: v_dual_bitop2_b32 v39, s2, v39 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f04: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05f0c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00280002, 0x31402830    ; 05f10: v_dual_lshlrev_b32 v48, 16, v40 :: v_dual_bitop2_b32 v49, s2, v40 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f1c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00220002, 0x29402228    ; 05f24: v_dual_lshlrev_b32 v40, 16, v34 :: v_dual_bitop2_b32 v41, s2, v34 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f30: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704d9    ; 05f38: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x00230002, 0x23402322    ; 05f3c: v_dual_lshlrev_b32 v34, 16, v35 :: v_dual_bitop2_b32 v35, s2, v35 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f48: s_mov_b32 s2, 0xffff0000
    dd 0xbf88ff83    ; 05f50: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf452090, 0x00240002, 0x33402432    ; 05f54: v_dual_lshlrev_b32 v50, 16, v36 :: v_dual_bitop2_b32 v51, s2, v36 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f60: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001e0002, 0x25401e24    ; 05f68: v_dual_lshlrev_b32 v36, 16, v30 :: v_dual_bitop2_b32 v37, s2, v30 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f74: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05f7c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001f0002, 0x1f401f1e    ; 05f80: v_dual_lshlrev_b32 v30, 16, v31 :: v_dual_bitop2_b32 v31, s2, v31 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05f8c: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x00200002, 0x35402034    ; 05f94: v_dual_lshlrev_b32 v52, 16, v32 :: v_dual_bitop2_b32 v53, s2, v32 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05fa0: s_mov_b32 s2, 0xffff0000
    dd 0xbf8704a9    ; 05fa8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf452090, 0x001a0002, 0x21401a20    ; 05fac: v_dual_lshlrev_b32 v32, 16, v26 :: v_dual_bitop2_b32 v33, s2, v26 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05fb8: s_mov_b32 s2, 0xffff0000
    dd 0xcf452090, 0x001b0002, 0x1b401b1a    ; 05fc0: v_dual_lshlrev_b32 v26, 16, v27 :: v_dual_bitop2_b32 v27, s2, v27 bitop3:0x40
    dd 0xbe8200ff, 0xffff0000    ; 05fcc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870009    ; 05fd4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x001c0002, 0x37401c36    ; 05fd8: v_dual_lshlrev_b32 v54, 16, v28 :: v_dual_bitop2_b32 v55, s2, v28 bitop3:0x40
    dd 0xcc3d1038, 0x1a01e52a    ; 05fe4: v_fma_mix_f32_bf16 v56, v42, 1.0, 0 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1a01e52a    ; 05fec: v_fma_mix_f32_bf16 v42, v42, 1.0, 0 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x0a01012e    ; 05ff4: v_pk_add_f32 v[28:29], v[46:47], 0 op_sel_hi:[1,0]
    dd 0xcc294026, 0x0a010126    ; 05ffc: v_pk_add_f32 v[38:39], v[38:39], 0 op_sel_hi:[1,0]
    dd 0xcc29402e, 0x0a010130    ; 06004: v_pk_add_f32 v[46:47], v[48:49], 0 op_sel_hi:[1,0]
    dd 0xcc3d1030, 0x1ce1e52b    ; 0600c: v_fma_mix_f32_bf16 v48, v43, 1.0, v56 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d182a, 0x1ca9e52b    ; 06014: v_fma_mix_f32_bf16 v42, v43, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x1a02511c    ; 0601c: v_pk_add_f32 v[28:29], v[28:29], v[40:41]
    dd 0xcc294022, 0x1a024526    ; 06024: v_pk_add_f32 v[34:35], v[38:39], v[34:35]
    dd 0xcc294026, 0x1a02652e    ; 0602c: v_pk_add_f32 v[38:39], v[46:47], v[50:51]
    dd 0xcc3d1028, 0x1cc1e52c    ; 06034: v_fma_mix_f32_bf16 v40, v44, 1.0, v48 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1829, 0x1ca9e52c    ; 0603c: v_fma_mix_f32_bf16 v41, v44, 1.0, v42 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc29401c, 0x1a02491c    ; 06044: v_pk_add_f32 v[28:29], v[28:29], v[36:37]
    dd 0xcc29401e, 0x1a023d22    ; 0604c: v_pk_add_f32 v[30:31], v[34:35], v[30:31]
    dd 0xcc294024, 0x1a026926    ; 06054: v_pk_add_f32 v[36:37], v[38:39], v[52:53]
    dd 0xcc3d1022, 0x1ca1e52d    ; 0605c: v_fma_mix_f32_bf16 v34, v45, 1.0, v40 op_sel:[0,1,0] op_sel_hi:[1,1,0]
    dd 0xcc3d1823, 0x1ca5e52d    ; 06064: v_fma_mix_f32_bf16 v35, v45, 1.0, v41 op_sel:[1,1,0] op_sel_hi:[1,1,0]
    dd 0xcc294028, 0x1a02411c    ; 0606c: v_pk_add_f32 v[40:41], v[28:29], v[32:33]
    dd 0xcc294026, 0x1a02351e    ; 06074: v_pk_add_f32 v[38:39], v[30:31], v[26:27]
    dd 0xcc294024, 0x1a026d24    ; 0607c: v_pk_add_f32 v[36:37], v[36:37], v[54:55]
    dd 0xbfa0003f    ; 06084: s_branch 63
    dd 0x8b020249    ; 06088: s_and_b32 s2, s73, s2
    dd 0xbf870009    ; 0608c: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 06090: s_and_b32 s2, s2, exec_lo
    dd 0xbfa10030    ; 06094: s_cbranch_scc0 48
    dd 0xbe820100    ; 06098: s_mov_b64 s[2:3], s[0:1]
    dd 0xaa844a0c    ; 0609c: s_mul_u64 s[4:5], s[12:13], s[74:75]
    dd 0x7e560280    ; 060a0: v_mov_b32_e32 v43, 0
    dd 0x84848204    ; 060a4: s_lshl_b64 s[4:5], s[4:5], 2
    dd 0xbfc00003    ; 060a8: s_wait_loadcnt 0x3
    dd 0xbf870001    ; 060ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0xca10012b, 0x2828012b    ; 060b0: v_dual_mov_b32 v40, v43 :: v_dual_mov_b32 v41, v43
    dd 0xca10012b, 0x2626012b    ; 060b8: v_dual_mov_b32 v38, v43 :: v_dual_mov_b32 v39, v43
    dd 0xbfc00002    ; 060c0: s_wait_loadcnt 0x2
    dd 0xca10012b, 0x2424012b    ; 060c4: v_dual_mov_b32 v36, v43 :: v_dual_mov_b32 v37, v43
    dd 0xca10012b, 0x2222012b    ; 060cc: v_dual_mov_b32 v34, v43 :: v_dual_mov_b32 v35, v43
    dd 0xbed4003a    ; 060d4: s_mov_b32 s84, s58
    dd 0xf4102181, 0xf8000000    ; 060d8: s_load_b64 s[6:7], s[2:3], 0x0 nv
    dd 0x810ec10e    ; 060e0: s_add_co_i32 s14, s14, -1
    dd 0xbfc50000    ; 060e4: s_wait_xcnt 0x0
    dd 0xa9828802    ; 060e8: s_add_nc_u64 s[2:3], s[2:3], 8
    dd 0xbf07800e    ; 060ec: s_cmp_lg_u32 s14, 0
    dd 0xbfc70000    ; 060f0: s_wait_kmcnt 0x0
    dd 0xa9860406    ; 060f4: s_add_nc_u64 s[6:7], s[6:7], s[4:5]
    dd 0xbf88ff83    ; 060f8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd652002c, 0x0019052a    ; 060fc: v_lshl_add_u64 v[44:45], v[42:43], 2, s[6:7]
    dd 0xbfc00000    ; 06104: s_wait_loadcnt 0x0
    dd 0xbf880f9f    ; 06108: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850001    ; 0610c: s_clause 0x1
    dd 0xee05c07c, 0x0000001a, 0x0000002c    ; 06110: global_load_b128 v[26:29], v[44:45], off
    dd 0xee05c07c, 0x0000001e, 0x0000102c    ; 0611c: global_load_b128 v[30:33], v[44:45], off offset:16
    dd 0xbfc00001    ; 06128: s_wait_loadcnt 0x1
    dd 0xcc294026, 0x1a023926    ; 0612c: v_pk_add_f32 v[38:39], v[38:39], v[28:29]
    dd 0xbfc00000    ; 06134: s_wait_loadcnt 0x0
    dd 0xcc294022, 0x1a024122    ; 06138: v_pk_add_f32 v[34:35], v[34:35], v[32:33]
    dd 0xcc294024, 0x1a023d24    ; 06140: v_pk_add_f32 v[36:37], v[36:37], v[30:31]
    dd 0xcc294028, 0x1a023528    ; 06148: v_pk_add_f32 v[40:41], v[40:41], v[26:27]
    dd 0xbfa2ffe1    ; 06150: s_cbranch_scc1 65505
    dd 0xbfa0000b    ; 06154: s_branch 11
    dd 0xbfc00003    ; 06158: s_wait_loadcnt 0x3
    dd 0xca100080, 0x28280080    ; 0615c: v_dual_mov_b32 v40, 0 :: v_dual_mov_b32 v41, 0
    dd 0xca100080, 0x26260080    ; 06164: v_dual_mov_b32 v38, 0 :: v_dual_mov_b32 v39, 0
    dd 0xbfc00002    ; 0616c: s_wait_loadcnt 0x2
    dd 0xca100080, 0x24240080    ; 06170: v_dual_mov_b32 v36, 0 :: v_dual_mov_b32 v37, 0
    dd 0xca100080, 0x22220080    ; 06178: v_dual_mov_b32 v34, 0 :: v_dual_mov_b32 v35, 0
    dd 0xbed4003a    ; 06180: s_mov_b32 s84, s58
    dd 0xbfc00000    ; 06184: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 06188: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610001c, 0x02052128    ; 0618c: v_bfe_u32 v28, v40, 16, 1
    dd 0x30362c90    ; 06194: v_lshlrev_b32_e32 v27, 16, v22
    dd 0x30342490    ; 06198: v_lshlrev_b32_e32 v26, 16, v18
    dd 0x303e1c90    ; 0619c: v_lshlrev_b32_e32 v31, 16, v14
    dd 0x303c1490    ; 061a0: v_lshlrev_b32_e32 v30, 16, v10
    dd 0xd655001c, 0x03fe3928, 0x00007fff    ; 061a4: v_add3_u32 v28, v40, v28, 0x7fff
    dd 0x8b027e49    ; 061b0: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 061b4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 061bc: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf21211e, 0x00000002, 0x2e401c28    ; 061c0: v_dual_mov_b32 v40, v30 :: v_dual_bitop2_b32 v46, s2, v28 bitop3:0x40
    dd 0xbfa10015    ; 061cc: s_cbranch_scc0 21
    dd 0xc8c63c2c, 0x1c1c3e30    ; 061d0: v_dual_mul_f32 v28, s44, v30 :: v_dual_mul_f32 v29, s48, v31
    dd 0xc8c63418, 0x2020361c    ; 061d8: v_dual_mul_f32 v32, s24, v26 :: v_dual_mul_f32 v33, s28, v27
    dd 0xbf870092    ; 061e0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x002e011c, 0x1c001d28    ; 061e4: v_dual_mul_f32 v40, s40, v46 :: v_dual_add_f32 v28, v28, v29
    dd 0x06383920    ; 061f0: v_add_f32_e32 v28, v32, v28
    dd 0xbf870091    ; 061f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06383921    ; 061f8: v_add_f32_e32 v28, v33, v28
    dd 0x0638511c    ; 061fc: v_add_f32_e32 v28, v28, v40
    dd 0xbf870091    ; 06200: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610001d, 0x0205211c    ; 06204: v_bfe_u32 v29, v28, 16, 1
    dd 0xd655001c, 0x03fe3b1c, 0x00007fff    ; 0620c: v_add3_u32 v28, v28, v29, 0x7fff
    dd 0xbf870001    ; 06218: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365038ff, 0xffff0000    ; 0621c: v_and_b32_e32 v40, 0xffff0000, v28
    dd 0xd610002a, 0x02052129    ; 06224: v_bfe_u32 v42, v41, 16, 1
    dd 0x363a2cff, 0xffff0000    ; 0622c: v_and_b32_e32 v29, 0xffff0000, v22
    dd 0x363824ff, 0xffff0000    ; 06234: v_and_b32_e32 v28, 0xffff0000, v18
    dd 0x36421cff, 0xffff0000    ; 0623c: v_and_b32_e32 v33, 0xffff0000, v14
    dd 0x364014ff, 0xffff0000    ; 06244: v_and_b32_e32 v32, 0xffff0000, v10
    dd 0xd655000a, 0x03fe5529, 0x00007fff    ; 0624c: v_add3_u32 v10, v41, v42, 0x7fff
    dd 0x8b027e49    ; 06258: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 0625c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06264: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x0a400a29    ; 06268: v_dual_mov_b32 v41, v32 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbfa20044    ; 06274: s_cbranch_scc1 68
    dd 0x8b027e49    ; 06278: s_and_b32 s2, s73, exec_lo
    dd 0x7e54031f    ; 0627c: v_mov_b32_e32 v42, v31
    dd 0xbfa20059    ; 06280: s_cbranch_scc1 89
    dd 0x8b027e49    ; 06284: s_and_b32 s2, s73, exec_lo
    dd 0x7e560321    ; 06288: v_mov_b32_e32 v43, v33
    dd 0xbfa2006f    ; 0628c: s_cbranch_scc1 111
    dd 0x8b027e49    ; 06290: s_and_b32 s2, s73, exec_lo
    dd 0x7e58031a    ; 06294: v_mov_b32_e32 v44, v26
    dd 0xbfa20084    ; 06298: s_cbranch_scc1 132
    dd 0x8b027e49    ; 0629c: s_and_b32 s2, s73, exec_lo
    dd 0x7e5a031c    ; 062a0: v_mov_b32_e32 v45, v28
    dd 0xbfa2009a    ; 062a4: s_cbranch_scc1 154
    dd 0x8b027e49    ; 062a8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200af    ; 062ac: s_cbranch_scc1 175
    dd 0x8b027e49    ; 062b0: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c9    ; 062b4: s_cbranch_scc1 201
    dd 0x8b027e51    ; 062b8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100e3    ; 062bc: s_cbranch_scc0 227
    dd 0xcf0c3024, 0x00280025, 0x0a002a06    ; 062c0: v_dual_mul_f32 v6, s36, v40 :: v_dual_mul_f32 v10, s37, v42
    dd 0xcf0c3026, 0x002c0027, 0x12001b0e    ; 062cc: v_dual_mul_f32 v14, s38, v44 :: v_dual_mul_f32 v18, s39, v27
    dd 0xcf0c3024, 0x00290025, 0x1a002b16    ; 062d8: v_dual_mul_f32 v22, s36, v41 :: v_dual_mul_f32 v26, s37, v43
    dd 0x10385a26    ; 062e4: v_mul_f32_e32 v28, s38, v45
    dd 0xbf870194    ; 062e8: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xcf0c4027, 0x001d0106, 0x06000a1e    ; 062ec: v_dual_mul_f32 v30, s39, v29 :: v_dual_add_f32 v6, v6, v10
    dd 0x06143516    ; 062f8: v_add_f32_e32 v10, v22, v26
    dd 0xbf870112    ; 062fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060c1d06    ; 06300: v_add_f32_e32 v6, v6, v14
    dd 0x0614390a    ; 06304: v_add_f32_e32 v10, v10, v28
    dd 0xbf870112    ; 06308: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x060c2506    ; 0630c: v_add_f32_e32 v6, v6, v18
    dd 0x06143d0a    ; 06310: v_add_f32_e32 v10, v10, v30
    dd 0xbf870112    ; 06314: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x321c0c90    ; 06318: v_lshrrev_b32_e32 v14, 16, v6
    dd 0x32241490    ; 0631c: v_lshrrev_b32_e32 v18, 16, v10
    dd 0xbf870112    ; 06320: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361c1c81    ; 06324: v_and_b32_e32 v14, 1, v14
    dd 0x36242481    ; 06328: v_and_b32_e32 v18, 1, v18
    dd 0xbf870112    ; 0632c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550006, 0x03fe1d06, 0x00007fff    ; 06330: v_add3_u32 v6, v6, v14, 0x7fff
    dd 0xd655000a, 0x03fe250a, 0x00007fff    ; 0633c: v_add3_u32 v10, v10, v18, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 06348: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 06350: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00060002, 0x1e40060e    ; 06354: v_dual_lshrrev_b32 v14, 16, v6 :: v_dual_bitop2_b32 v30, s2, v6 bitop3:0x40
    dd 0xbf870092    ; 06360: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x363e14ff, 0xffff0000    ; 06364: v_and_b32_e32 v31, 0xffff0000, v10
    dd 0xcc284020, 0x1a023d1e    ; 0636c: v_pk_mul_f32 v[32:33], v[30:31], v[30:31]
    dd 0xbf870001    ; 06374: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x0021011f, 0x06540e0a    ; 06378: v_dual_add_f32 v10, v32, v33 :: v_dual_bitop2_b32 v6, v31, v14 bitop3:0x54
    dd 0xbfa000b2    ; 06384: s_branch 178
    dd 0xcf0c302c, 0x00200030, 0x1200210e    ; 06388: v_dual_mul_f32 v14, s44, v32 :: v_dual_mul_f32 v18, s48, v33
    dd 0xc8c63818, 0x16283a1c    ; 06394: v_dual_mul_f32 v22, s24, v28 :: v_dual_mul_f32 v41, s28, v29
    dd 0xbf870193    ; 0639c: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10541428    ; 063a0: v_mul_f32_e32 v42, s40, v10
    dd 0x061c250e    ; 063a4: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 063a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d16    ; 063ac: v_add_f32_e32 v14, v22, v14
    dd 0x061c1d29    ; 063b0: v_add_f32_e32 v14, v41, v14
    dd 0xbf870091    ; 063b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c550e    ; 063b8: v_add_f32_e32 v14, v14, v42
    dd 0xd6100012, 0x0205210e    ; 063bc: v_bfe_u32 v18, v14, 16, 1
    dd 0xbf870091    ; 063c4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 063c8: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0x36521cff, 0xffff0000    ; 063d4: v_and_b32_e32 v41, 0xffff0000, v14
    dd 0x8b027e49    ; 063dc: s_and_b32 s2, s73, exec_lo
    dd 0x7e54031f    ; 063e0: v_mov_b32_e32 v42, v31
    dd 0xbfa1ffa7    ; 063e4: s_cbranch_scc0 65447
    dd 0xcf0c302d, 0x001e0031, 0x12001f0e    ; 063e8: v_dual_mul_f32 v14, s45, v30 :: v_dual_mul_f32 v18, s49, v31
    dd 0xcf0c3019, 0x001a001d, 0x2a001b16    ; 063f4: v_dual_mul_f32 v22, s25, v26 :: v_dual_mul_f32 v42, s29, v27
    dd 0x10565c29    ; 06400: v_mul_f32_e32 v43, s41, v46
    dd 0xbf870093    ; 06404: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 06408: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 0640c: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06410: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2a    ; 06414: v_add_f32_e32 v14, v42, v14
    dd 0x061c570e    ; 06418: v_add_f32_e32 v14, v14, v43
    dd 0xbf870091    ; 0641c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 06420: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 06428: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 06434: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36541cff, 0xffff0000    ; 06438: v_and_b32_e32 v42, 0xffff0000, v14
    dd 0x8b027e49    ; 06440: s_and_b32 s2, s73, exec_lo
    dd 0x7e560321    ; 06444: v_mov_b32_e32 v43, v33
    dd 0xbfa1ff91    ; 06448: s_cbranch_scc0 65425
    dd 0xcf0c302d, 0x00200031, 0x1200210e    ; 0644c: v_dual_mul_f32 v14, s45, v32 :: v_dual_mul_f32 v18, s49, v33
    dd 0xc8c63819, 0x162a3a1d    ; 06458: v_dual_mul_f32 v22, s25, v28 :: v_dual_mul_f32 v43, s29, v29
    dd 0x10581429    ; 06460: v_mul_f32_e32 v44, s41, v10
    dd 0xbf870093    ; 06464: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 06468: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 0646c: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06470: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2b    ; 06474: v_add_f32_e32 v14, v43, v14
    dd 0x061c590e    ; 06478: v_add_f32_e32 v14, v14, v44
    dd 0xbf870091    ; 0647c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 06480: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 06488: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 06494: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36561cff, 0xffff0000    ; 06498: v_and_b32_e32 v43, 0xffff0000, v14
    dd 0x8b027e49    ; 064a0: s_and_b32 s2, s73, exec_lo
    dd 0x7e58031a    ; 064a4: v_mov_b32_e32 v44, v26
    dd 0xbfa1ff7c    ; 064a8: s_cbranch_scc0 65404
    dd 0xcf0c302e, 0x001e0032, 0x12001f0e    ; 064ac: v_dual_mul_f32 v14, s46, v30 :: v_dual_mul_f32 v18, s50, v31
    dd 0xcf0c301a, 0x001a001e, 0x2c001b16    ; 064b8: v_dual_mul_f32 v22, s26, v26 :: v_dual_mul_f32 v44, s30, v27
    dd 0x105a5c2a    ; 064c4: v_mul_f32_e32 v45, s42, v46
    dd 0xbf870093    ; 064c8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 064cc: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 064d0: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 064d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2c    ; 064d8: v_add_f32_e32 v14, v44, v14
    dd 0x061c5b0e    ; 064dc: v_add_f32_e32 v14, v14, v45
    dd 0xbf870091    ; 064e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 064e4: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 064ec: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 064f8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36581cff, 0xffff0000    ; 064fc: v_and_b32_e32 v44, 0xffff0000, v14
    dd 0x8b027e49    ; 06504: s_and_b32 s2, s73, exec_lo
    dd 0x7e5a031c    ; 06508: v_mov_b32_e32 v45, v28
    dd 0xbfa1ff66    ; 0650c: s_cbranch_scc0 65382
    dd 0xcf0c302e, 0x00200032, 0x1200210e    ; 06510: v_dual_mul_f32 v14, s46, v32 :: v_dual_mul_f32 v18, s50, v33
    dd 0xc8c6381a, 0x162c3a1e    ; 0651c: v_dual_mul_f32 v22, s26, v28 :: v_dual_mul_f32 v45, s30, v29
    dd 0x105e142a    ; 06524: v_mul_f32_e32 v47, s42, v10
    dd 0xbf870093    ; 06528: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c250e    ; 0652c: v_add_f32_e32 v14, v14, v18
    dd 0x061c1d16    ; 06530: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06534: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d2d    ; 06538: v_add_f32_e32 v14, v45, v14
    dd 0x061c5f0e    ; 0653c: v_add_f32_e32 v14, v14, v47
    dd 0xbf870091    ; 06540: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 06544: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 0654c: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 06558: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365a1cff, 0xffff0000    ; 0655c: v_and_b32_e32 v45, 0xffff0000, v14
    dd 0x8b027e49    ; 06564: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff51    ; 06568: s_cbranch_scc0 65361
    dd 0xcf0c802b, 0x002e001b, 0x2e00000e    ; 0656c: v_dual_mul_f32 v14, s43, v46 :: v_dual_mov_b32 v46, s27
    dd 0xca10001f, 0x2f30002f    ; 06578: v_dual_mov_b32 v47, s31 :: v_dual_mov_b32 v48, s47
    dd 0x7e620233    ; 06580: v_mov_b32_e32 v49, s51
    dd 0xbf870112    ; 06584: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28401a, 0x1a02352e    ; 06588: v_pk_mul_f32 v[26:27], v[46:47], v[26:27]
    dd 0xcc28401e, 0x1a023d30    ; 06590: v_pk_mul_f32 v[30:31], v[48:49], v[30:31]
    dd 0xbf870091    ; 06598: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06243f1e    ; 0659c: v_add_f32_e32 v18, v30, v31
    dd 0x0624251a    ; 065a0: v_add_f32_e32 v18, v26, v18
    dd 0xbf870091    ; 065a4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0624251b    ; 065a8: v_add_f32_e32 v18, v27, v18
    dd 0x061c1d12    ; 065ac: v_add_f32_e32 v14, v18, v14
    dd 0xbf870091    ; 065b0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210e    ; 065b4: v_bfe_u32 v18, v14, 16, 1
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 065bc: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0xbf870001    ; 065c8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x36361cff, 0xffff0000    ; 065cc: v_and_b32_e32 v27, 0xffff0000, v14
    dd 0x8b027e49    ; 065d4: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff37    ; 065d8: s_cbranch_scc0 65335
    dd 0xcf0c802b, 0x000a001b, 0x1e00000a    ; 065dc: v_dual_mul_f32 v10, s43, v10 :: v_dual_mov_b32 v30, s27
    dd 0xca10001f, 0x1f2e002f    ; 065e8: v_dual_mov_b32 v31, s31 :: v_dual_mov_b32 v46, s47
    dd 0x7e5e0233    ; 065f0: v_mov_b32_e32 v47, s51
    dd 0xbf870112    ; 065f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28401c, 0x1a02391e    ; 065f8: v_pk_mul_f32 v[28:29], v[30:31], v[28:29]
    dd 0xcc28401e, 0x1a02412e    ; 06600: v_pk_mul_f32 v[30:31], v[46:47], v[32:33]
    dd 0xbf870091    ; 06608: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c3f1e    ; 0660c: v_add_f32_e32 v14, v30, v31
    dd 0x061c1d1c    ; 06610: v_add_f32_e32 v14, v28, v14
    dd 0xbf870091    ; 06614: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d1d    ; 06618: v_add_f32_e32 v14, v29, v14
    dd 0x0614150e    ; 0661c: v_add_f32_e32 v10, v14, v10
    dd 0xbf870091    ; 06620: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210a    ; 06624: v_bfe_u32 v14, v10, 16, 1
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 0662c: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0xbf870001    ; 06638: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363a14ff, 0xffff0000    ; 0663c: v_and_b32_e32 v29, 0xffff0000, v10
    dd 0x8b027e51    ; 06644: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff1d    ; 06648: s_cbranch_scc1 65309
    dd 0x7e140280    ; 0664c: v_mov_b32_e32 v10, 0
    dd 0xcf0c3128, 0x00280129, 0x1200290e    ; 06650: v_dual_mul_f32 v14, v40, v40 :: v_dual_mul_f32 v18, v41, v41
    dd 0xcf0c312a, 0x002a012b, 0x1e002b16    ; 0665c: v_dual_mul_f32 v22, v42, v42 :: v_dual_mul_f32 v30, v43, v43
    dd 0xc8c6592c, 0x1f205b2d    ; 06668: v_dual_mul_f32 v31, v44, v44 :: v_dual_mul_f32 v32, v45, v45
    dd 0xc8c6371b, 0x212e3b1d    ; 06670: v_dual_mul_f32 v33, v27, v27 :: v_dual_mul_f32 v46, v29, v29
    dd 0xbf870004    ; 06678: s_delay_alu instid0(VALU_DEP_4)
    dd 0xcf544081, 0x0001010e, 0x0e00121c    ; 0667c: v_dual_lshrrev_b32 v28, 1, v1 :: v_dual_add_f32 v14, v14, v18
    dd 0x8b028652    ; 06688: s_and_b32 s2, s82, 6
    dd 0x84038252    ; 0668c: s_lshl_b32 s3, s82, 2
    dd 0x84028202    ; 06690: s_lshl_b32 s2, s2, 2
    dd 0x8c038403    ; 06694: s_or_b32 s3, s3, 4
    dd 0xd60b001a, 0x0009491c    ; 06698: v_mad_u32_u24 v26, v28, 36, s2
    dd 0xd60b001c, 0x000d491c    ; 066a0: v_mad_u32_u24 v28, v28, 36, s3
    dd 0x061c2d0e    ; 066a8: v_add_f32_e32 v14, v14, v22
    dd 0xbf881f9f    ; 066ac: s_wait_alu depctr_va_vdst(1)
    dd 0xd8340000, 0x00000a1c    ; 066b0: ds_store_b32 v28, v10
    dd 0xbf88ff83    ; 066b8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06143d0e    ; 066bc: v_add_f32_e32 v10, v14, v30
    dd 0xbf870091    ; 066c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06143f0a    ; 066c4: v_add_f32_e32 v10, v10, v31
    dd 0x0614410a    ; 066c8: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 066cc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614430a    ; 066d0: v_add_f32_e32 v10, v10, v33
    dd 0x06145d0a    ; 066d4: v_add_f32_e32 v10, v10, v46
    dd 0xbf880f9f    ; 066d8: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000a1a    ; 066dc: ds_store_b32 v26, v10
    dd 0xbf88ff83    ; 066e4: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610000a, 0x02052126    ; 066e8: v_bfe_u32 v10, v38, 16, 1
    dd 0x303e2e90    ; 066f0: v_lshlrev_b32_e32 v31, 16, v23
    dd 0x303c2690    ; 066f4: v_lshlrev_b32_e32 v30, 16, v19
    dd 0x30421e90    ; 066f8: v_lshlrev_b32_e32 v33, 16, v15
    dd 0x30401690    ; 066fc: v_lshlrev_b32_e32 v32, 16, v11
    dd 0xd655000a, 0x03fe1526, 0x00007fff    ; 06700: v_add3_u32 v10, v38, v10, 0x7fff
    dd 0x8b027e49    ; 0670c: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 06710: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06718: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x0a400a26    ; 0671c: v_dual_mov_b32 v38, v32 :: v_dual_bitop2_b32 v10, s2, v10 bitop3:0x40
    dd 0xbfa10016    ; 06728: s_cbranch_scc0 22
    dd 0xcf0c302c, 0x00200030, 0x1200210e    ; 0672c: v_dual_mul_f32 v14, s44, v32 :: v_dual_mul_f32 v18, s48, v33
    dd 0xcf0c3018, 0x001e001c, 0x26001f16    ; 06738: v_dual_mul_f32 v22, s24, v30 :: v_dual_mul_f32 v38, s28, v31
    dd 0xbf870193    ; 06744: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x105c1428    ; 06748: v_mul_f32_e32 v46, s40, v10
    dd 0x061c250e    ; 0674c: v_add_f32_e32 v14, v14, v18
    dd 0xbf870091    ; 06750: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d16    ; 06754: v_add_f32_e32 v14, v22, v14
    dd 0x061c1d26    ; 06758: v_add_f32_e32 v14, v38, v14
    dd 0xbf870091    ; 0675c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c5d0e    ; 06760: v_add_f32_e32 v14, v14, v46
    dd 0xd6100012, 0x0205210e    ; 06764: v_bfe_u32 v18, v14, 16, 1
    dd 0xbf870091    ; 0676c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000e, 0x03fe250e, 0x00007fff    ; 06770: v_add3_u32 v14, v14, v18, 0x7fff
    dd 0x364c1cff, 0xffff0000    ; 0677c: v_and_b32_e32 v38, 0xffff0000, v14
    dd 0xd6100012, 0x02052127    ; 06784: v_bfe_u32 v18, v39, 16, 1
    dd 0x362e2eff, 0xffff0000    ; 0678c: v_and_b32_e32 v23, 0xffff0000, v23
    dd 0x362c26ff, 0xffff0000    ; 06794: v_and_b32_e32 v22, 0xffff0000, v19
    dd 0x361e1eff, 0xffff0000    ; 0679c: v_and_b32_e32 v15, 0xffff0000, v15
    dd 0x361c16ff, 0xffff0000    ; 067a4: v_and_b32_e32 v14, 0xffff0000, v11
    dd 0xd655000b, 0x03fe2527, 0x00007fff    ; 067ac: v_add3_u32 v11, v39, v18, 0x7fff
    dd 0x8b027e49    ; 067b8: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 067bc: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 067c4: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf21210e, 0x00000002, 0x0b400b27    ; 067c8: v_dual_mov_b32 v39, v14 :: v_dual_bitop2_b32 v11, s2, v11 bitop3:0x40
    dd 0xbfa20040    ; 067d4: s_cbranch_scc1 64
    dd 0x8b027e49    ; 067d8: s_and_b32 s2, s73, exec_lo
    dd 0x7e5c0321    ; 067dc: v_mov_b32_e32 v46, v33
    dd 0xbfa20054    ; 067e0: s_cbranch_scc1 84
    dd 0x8b027e49    ; 067e4: s_and_b32 s2, s73, exec_lo
    dd 0x7e5e030f    ; 067e8: v_mov_b32_e32 v47, v15
    dd 0xbfa20069    ; 067ec: s_cbranch_scc1 105
    dd 0x8b027e49    ; 067f0: s_and_b32 s2, s73, exec_lo
    dd 0x7e60031e    ; 067f4: v_mov_b32_e32 v48, v30
    dd 0xbfa2007d    ; 067f8: s_cbranch_scc1 125
    dd 0x8b027e49    ; 067fc: s_and_b32 s2, s73, exec_lo
    dd 0x7e620316    ; 06800: v_mov_b32_e32 v49, v22
    dd 0xbfa20092    ; 06804: s_cbranch_scc1 146
    dd 0x8b027e49    ; 06808: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200a6    ; 0680c: s_cbranch_scc1 166
    dd 0x8b027e49    ; 06810: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c0    ; 06814: s_cbranch_scc1 192
    dd 0x8b027e51    ; 06818: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100da    ; 0681c: s_cbranch_scc0 218
    dd 0x100e4c24    ; 06820: v_mul_f32_e32 v7, s36, v38
    dd 0xc8c65c25, 0x0a0a6026    ; 06824: v_dual_mul_f32 v10, s37, v46 :: v_dual_mul_f32 v11, s38, v48
    dd 0x101c3e27    ; 0682c: v_mul_f32_e32 v14, s39, v31
    dd 0x101e4e24    ; 06830: v_mul_f32_e32 v15, s36, v39
    dd 0xc8c65e25, 0x12126226    ; 06834: v_dual_mul_f32 v18, s37, v47 :: v_dual_mul_f32 v19, s38, v49
    dd 0xbf870114    ; 0683c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xc8c82e27, 0x16061507    ; 06840: v_dual_mul_f32 v22, s39, v23 :: v_dual_add_f32 v7, v7, v10
    dd 0x0614250f    ; 06848: v_add_f32_e32 v10, v15, v18
    dd 0xbf870092    ; 0684c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x060e1707    ; 06850: v_add_f32_e32 v7, v7, v11
    dd 0xc908270a, 0x0a061d07    ; 06854: v_dual_add_f32 v10, v10, v19 :: v_dual_add_f32 v7, v7, v14
    dd 0xbf870091    ; 0685c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc92a2d0a, 0x0a0a0e90    ; 06860: v_dual_add_f32 v10, v10, v22 :: v_dual_lshrrev_b32 v11, 16, v7
    dd 0xcf552090, 0x000a0081, 0x0b400b0e    ; 06868: v_dual_lshrrev_b32 v14, 16, v10 :: v_dual_bitop2_b32 v11, 1, v11 bitop3:0x40
    dd 0xbf870111    ; 06874: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x361c1c81    ; 06878: v_and_b32_e32 v14, 1, v14
    dd 0xd6550007, 0x03fe1707, 0x00007fff    ; 0687c: v_add3_u32 v7, v7, v11, 0x7fff
    dd 0xbf870002    ; 06888: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000b, 0x03fe1d0a, 0x00007fff    ; 0688c: v_add3_u32 v11, v10, v14, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 06898: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 068a0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00070002, 0x0a400712    ; 068a4: v_dual_lshrrev_b32 v18, 16, v7 :: v_dual_bitop2_b32 v10, s2, v7 bitop3:0x40
    dd 0xbf870092    ; 068b0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x361616ff, 0xffff0000    ; 068b4: v_and_b32_e32 v11, 0xffff0000, v11
    dd 0xcc28400e, 0x1a02150a    ; 068bc: v_pk_mul_f32 v[14:15], v[10:11], v[10:11]
    dd 0xbf870001    ; 068c4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf11210e, 0x000f010b, 0x0754120a    ; 068c8: v_dual_add_f32 v10, v14, v15 :: v_dual_bitop2_b32 v7, v11, v18 bitop3:0x54
    dd 0xbfa000ad    ; 068d4: s_branch 173
    dd 0xc8c61c2c, 0x12121e30    ; 068d8: v_dual_mul_f32 v18, s44, v14 :: v_dual_mul_f32 v19, s48, v15
    dd 0xc8c62c18, 0x272e2e1c    ; 068e0: v_dual_mul_f32 v39, s24, v22 :: v_dual_mul_f32 v46, s28, v23
    dd 0xbf870193    ; 068e8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x105e1628    ; 068ec: v_mul_f32_e32 v47, s40, v11
    dd 0x06242712    ; 068f0: v_add_f32_e32 v18, v18, v19
    dd 0xbf870091    ; 068f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242527    ; 068f8: v_add_f32_e32 v18, v39, v18
    dd 0x0624252e    ; 068fc: v_add_f32_e32 v18, v46, v18
    dd 0xbf870091    ; 06900: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06245f12    ; 06904: v_add_f32_e32 v18, v18, v47
    dd 0xd6100013, 0x02052112    ; 06908: v_bfe_u32 v19, v18, 16, 1
    dd 0xbf870091    ; 06910: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06914: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0x364e24ff, 0xffff0000    ; 06920: v_and_b32_e32 v39, 0xffff0000, v18
    dd 0x8b027e49    ; 06928: s_and_b32 s2, s73, exec_lo
    dd 0x7e5c0321    ; 0692c: v_mov_b32_e32 v46, v33
    dd 0xbfa1ffac    ; 06930: s_cbranch_scc0 65452
    dd 0xc8c6402d, 0x12124231    ; 06934: v_dual_mul_f32 v18, s45, v32 :: v_dual_mul_f32 v19, s49, v33
    dd 0xc8c63c19, 0x2e2e3e1d    ; 0693c: v_dual_mul_f32 v46, s25, v30 :: v_dual_mul_f32 v47, s29, v31
    dd 0xbf870092    ; 06944: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x000a0112, 0x12001330    ; 06948: v_dual_mul_f32 v48, s41, v10 :: v_dual_add_f32 v18, v18, v19
    dd 0x0624252e    ; 06954: v_add_f32_e32 v18, v46, v18
    dd 0xbf870091    ; 06958: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0624252f    ; 0695c: v_add_f32_e32 v18, v47, v18
    dd 0x06246112    ; 06960: v_add_f32_e32 v18, v18, v48
    dd 0xbf870091    ; 06964: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 06968: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06970: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 0697c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365c24ff, 0xffff0000    ; 06980: v_and_b32_e32 v46, 0xffff0000, v18
    dd 0x8b027e49    ; 06988: s_and_b32 s2, s73, exec_lo
    dd 0x7e5e030f    ; 0698c: v_mov_b32_e32 v47, v15
    dd 0xbfa1ff97    ; 06990: s_cbranch_scc0 65431
    dd 0xc8c61c2d, 0x12121e31    ; 06994: v_dual_mul_f32 v18, s45, v14 :: v_dual_mul_f32 v19, s49, v15
    dd 0xc8c62c19, 0x2f302e1d    ; 0699c: v_dual_mul_f32 v47, s25, v22 :: v_dual_mul_f32 v48, s29, v23
    dd 0x10621629    ; 069a4: v_mul_f32_e32 v49, s41, v11
    dd 0xbf870093    ; 069a8: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 069ac: v_add_f32_e32 v18, v18, v19
    dd 0x0624252f    ; 069b0: v_add_f32_e32 v18, v47, v18
    dd 0xbf870091    ; 069b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242530    ; 069b8: v_add_f32_e32 v18, v48, v18
    dd 0x06246312    ; 069bc: v_add_f32_e32 v18, v18, v49
    dd 0xbf870091    ; 069c0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 069c4: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 069cc: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 069d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x365e24ff, 0xffff0000    ; 069dc: v_and_b32_e32 v47, 0xffff0000, v18
    dd 0x8b027e49    ; 069e4: s_and_b32 s2, s73, exec_lo
    dd 0x7e60031e    ; 069e8: v_mov_b32_e32 v48, v30
    dd 0xbfa1ff83    ; 069ec: s_cbranch_scc0 65411
    dd 0xc8c6402e, 0x12124232    ; 069f0: v_dual_mul_f32 v18, s46, v32 :: v_dual_mul_f32 v19, s50, v33
    dd 0xc8c63c1a, 0x30303e1e    ; 069f8: v_dual_mul_f32 v48, s26, v30 :: v_dual_mul_f32 v49, s30, v31
    dd 0xbf870092    ; 06a00: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x000a0112, 0x12001332    ; 06a04: v_dual_mul_f32 v50, s42, v10 :: v_dual_add_f32 v18, v18, v19
    dd 0x06242530    ; 06a10: v_add_f32_e32 v18, v48, v18
    dd 0xbf870091    ; 06a14: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242531    ; 06a18: v_add_f32_e32 v18, v49, v18
    dd 0x06246512    ; 06a1c: v_add_f32_e32 v18, v18, v50
    dd 0xbf870091    ; 06a20: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 06a24: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06a2c: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 06a38: s_delay_alu instid0(VALU_DEP_1)
    dd 0x366024ff, 0xffff0000    ; 06a3c: v_and_b32_e32 v48, 0xffff0000, v18
    dd 0x8b027e49    ; 06a44: s_and_b32 s2, s73, exec_lo
    dd 0x7e620316    ; 06a48: v_mov_b32_e32 v49, v22
    dd 0xbfa1ff6e    ; 06a4c: s_cbranch_scc0 65390
    dd 0xc8c61c2e, 0x12121e32    ; 06a50: v_dual_mul_f32 v18, s46, v14 :: v_dual_mul_f32 v19, s50, v15
    dd 0xc8c62c1a, 0x31322e1e    ; 06a58: v_dual_mul_f32 v49, s26, v22 :: v_dual_mul_f32 v50, s30, v23
    dd 0x1066162a    ; 06a60: v_mul_f32_e32 v51, s42, v11
    dd 0xbf870093    ; 06a64: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 06a68: v_add_f32_e32 v18, v18, v19
    dd 0x06242531    ; 06a6c: v_add_f32_e32 v18, v49, v18
    dd 0xbf870091    ; 06a70: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242532    ; 06a74: v_add_f32_e32 v18, v50, v18
    dd 0x06246712    ; 06a78: v_add_f32_e32 v18, v18, v51
    dd 0xbf870091    ; 06a7c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 06a80: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 06a88: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 06a94: s_delay_alu instid0(VALU_DEP_1)
    dd 0x366224ff, 0xffff0000    ; 06a98: v_and_b32_e32 v49, 0xffff0000, v18
    dd 0x8b027e49    ; 06aa0: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff5a    ; 06aa4: s_cbranch_scc0 65370
    dd 0xcf0c802b, 0x000a001b, 0x1200000a    ; 06aa8: v_dual_mul_f32 v10, s43, v10 :: v_dual_mov_b32 v18, s27
    dd 0xca10001f, 0x1332002f    ; 06ab4: v_dual_mov_b32 v19, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 06abc: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 06ac0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284012, 0x1a023d12    ; 06ac4: v_pk_mul_f32 v[18:19], v[18:19], v[30:31]
    dd 0xcc28401e, 0x1a024132    ; 06acc: v_pk_mul_f32 v[30:31], v[50:51], v[32:33]
    dd 0xbf870091    ; 06ad4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x063c3f1e    ; 06ad8: v_add_f32_e32 v30, v30, v31
    dd 0x06243d12    ; 06adc: v_add_f32_e32 v18, v18, v30
    dd 0xbf870091    ; 06ae0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242513    ; 06ae4: v_add_f32_e32 v18, v19, v18
    dd 0x06141512    ; 06ae8: v_add_f32_e32 v10, v18, v10
    dd 0xbf870091    ; 06aec: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100012, 0x0205210a    ; 06af0: v_bfe_u32 v18, v10, 16, 1
    dd 0xd655000a, 0x03fe250a, 0x00007fff    ; 06af8: v_add3_u32 v10, v10, v18, 0x7fff
    dd 0xbf870001    ; 06b04: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363e14ff, 0xffff0000    ; 06b08: v_and_b32_e32 v31, 0xffff0000, v10
    dd 0x8b027e49    ; 06b10: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff40    ; 06b14: s_cbranch_scc0 65344
    dd 0xcf0c802b, 0x000b001b, 0x0a00001e    ; 06b18: v_dual_mul_f32 v30, s43, v11 :: v_dual_mov_b32 v10, s27
    dd 0xca10001f, 0x0b12002f    ; 06b24: v_dual_mov_b32 v11, s31 :: v_dual_mov_b32 v18, s47
    dd 0x7e260233    ; 06b2c: v_mov_b32_e32 v19, s51
    dd 0xbf870112    ; 06b30: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400a, 0x1a022d0a    ; 06b34: v_pk_mul_f32 v[10:11], v[10:11], v[22:23]
    dd 0xcc28400e, 0x1a021d12    ; 06b3c: v_pk_mul_f32 v[14:15], v[18:19], v[14:15]
    dd 0xbf870091    ; 06b44: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1f0e    ; 06b48: v_add_f32_e32 v14, v14, v15
    dd 0x06141d0a    ; 06b4c: v_add_f32_e32 v10, v10, v14
    dd 0xbf870091    ; 06b50: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614150b    ; 06b54: v_add_f32_e32 v10, v11, v10
    dd 0x06143d0a    ; 06b58: v_add_f32_e32 v10, v10, v30
    dd 0xbf870091    ; 06b5c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 06b60: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 06b68: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870001    ; 06b74: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362e14ff, 0xffff0000    ; 06b78: v_and_b32_e32 v23, 0xffff0000, v10
    dd 0x8b027e51    ; 06b80: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff26    ; 06b84: s_cbranch_scc1 65318
    dd 0x7e140280    ; 06b88: v_mov_b32_e32 v10, 0
    dd 0xc8c64d26, 0x0b0e4f27    ; 06b8c: v_dual_mul_f32 v11, v38, v38 :: v_dual_mul_f32 v14, v39, v39
    dd 0xc8c65d2e, 0x0f125f2f    ; 06b94: v_dual_mul_f32 v15, v46, v46 :: v_dual_mul_f32 v18, v47, v47
    dd 0xc8c66130, 0x13166331    ; 06b9c: v_dual_mul_f32 v19, v48, v48 :: v_dual_mul_f32 v22, v49, v49
    dd 0x103c3f1f    ; 06ba4: v_mul_f32_e32 v30, v31, v31
    dd 0x10402f17    ; 06ba8: v_mul_f32_e32 v32, v23, v23
    dd 0x06161d0b    ; 06bac: v_add_f32_e32 v11, v11, v14
    dd 0xbf886f9f    ; 06bb0: s_wait_alu depctr_va_vdst(6)
    dd 0xd8340024, 0x00000a1c    ; 06bb4: ds_store_b32 v28, v10 offset:36
    dd 0xbf88ff83    ; 06bbc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x06141f0b    ; 06bc0: v_add_f32_e32 v10, v11, v15
    dd 0xbf870091    ; 06bc4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614250a    ; 06bc8: v_add_f32_e32 v10, v10, v18
    dd 0x0614270a    ; 06bcc: v_add_f32_e32 v10, v10, v19
    dd 0xbf870091    ; 06bd0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06142d0a    ; 06bd4: v_add_f32_e32 v10, v10, v22
    dd 0x06143d0a    ; 06bd8: v_add_f32_e32 v10, v10, v30
    dd 0xbf870001    ; 06bdc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0614410a    ; 06be0: v_add_f32_e32 v10, v10, v32
    dd 0xbf880f9f    ; 06be4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340024, 0x00000a1a    ; 06be8: ds_store_b32 v26, v10 offset:36
    dd 0xd610000e, 0x02052124    ; 06bf0: v_bfe_u32 v14, v36, 16, 1
    dd 0x30163090    ; 06bf8: v_lshlrev_b32_e32 v11, 16, v24
    dd 0xbf88ff83    ; 06bfc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x30142890    ; 06c00: v_lshlrev_b32_e32 v10, 16, v20
    dd 0x30262090    ; 06c04: v_lshlrev_b32_e32 v19, 16, v16
    dd 0x30241890    ; 06c08: v_lshlrev_b32_e32 v18, 16, v12
    dd 0xd655000e, 0x03fe1d24, 0x00007fff    ; 06c0c: v_add3_u32 v14, v36, v14, 0x7fff
    dd 0x8b027e49    ; 06c18: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 06c1c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06c24: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212112, 0x00000002, 0x32400e16    ; 06c28: v_dual_mov_b32 v22, v18 :: v_dual_bitop2_b32 v50, s2, v14 bitop3:0x40
    dd 0xbfa10016    ; 06c34: s_cbranch_scc0 22
    dd 0xc8c6242c, 0x0e0e2630    ; 06c38: v_dual_mul_f32 v14, s44, v18 :: v_dual_mul_f32 v15, s48, v19
    dd 0xcf0c3018, 0x000a001c, 0x1e000b16    ; 06c40: v_dual_mul_f32 v22, s24, v10 :: v_dual_mul_f32 v30, s28, v11
    dd 0xbf870092    ; 06c4c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x0032010e, 0x0e000f20    ; 06c50: v_dual_mul_f32 v32, s40, v50 :: v_dual_add_f32 v14, v14, v15
    dd 0x061c1d16    ; 06c5c: v_add_f32_e32 v14, v22, v14
    dd 0xbf870091    ; 06c60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d1e    ; 06c64: v_add_f32_e32 v14, v30, v14
    dd 0x061c410e    ; 06c68: v_add_f32_e32 v14, v14, v32
    dd 0xbf870091    ; 06c6c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000f, 0x0205210e    ; 06c70: v_bfe_u32 v15, v14, 16, 1
    dd 0xd655000e, 0x03fe1f0e, 0x00007fff    ; 06c78: v_add3_u32 v14, v14, v15, 0x7fff
    dd 0xbf870001    ; 06c84: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362c1cff, 0xffff0000    ; 06c88: v_and_b32_e32 v22, 0xffff0000, v14
    dd 0xd610001e, 0x02052125    ; 06c90: v_bfe_u32 v30, v37, 16, 1
    dd 0x361e30ff, 0xffff0000    ; 06c98: v_and_b32_e32 v15, 0xffff0000, v24
    dd 0x361c28ff, 0xffff0000    ; 06ca0: v_and_b32_e32 v14, 0xffff0000, v20
    dd 0x364220ff, 0xffff0000    ; 06ca8: v_and_b32_e32 v33, 0xffff0000, v16
    dd 0x364018ff, 0xffff0000    ; 06cb0: v_and_b32_e32 v32, 0xffff0000, v12
    dd 0xd6550010, 0x03fe3d25, 0x00007fff    ; 06cb8: v_add3_u32 v16, v37, v30, 0x7fff
    dd 0x8b027e49    ; 06cc4: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 06cc8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 06cd0: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x1040100c    ; 06cd4: v_dual_mov_b32 v12, v32 :: v_dual_bitop2_b32 v16, s2, v16 bitop3:0x40
    dd 0xbfa20045    ; 06ce0: s_cbranch_scc1 69
    dd 0x8b027e49    ; 06ce4: s_and_b32 s2, s73, exec_lo
    dd 0x7e280313    ; 06ce8: v_mov_b32_e32 v20, v19
    dd 0xbfa2005b    ; 06cec: s_cbranch_scc1 91
    dd 0x8b027e49    ; 06cf0: s_and_b32 s2, s73, exec_lo
    dd 0x7e3c0321    ; 06cf4: v_mov_b32_e32 v30, v33
    dd 0xbfa20071    ; 06cf8: s_cbranch_scc1 113
    dd 0x8b027e49    ; 06cfc: s_and_b32 s2, s73, exec_lo
    dd 0x7e48030a    ; 06d00: v_mov_b32_e32 v36, v10
    dd 0xbfa20086    ; 06d04: s_cbranch_scc1 134
    dd 0x8b027e49    ; 06d08: s_and_b32 s2, s73, exec_lo
    dd 0x7e4a030e    ; 06d0c: v_mov_b32_e32 v37, v14
    dd 0xbfa2009d    ; 06d10: s_cbranch_scc1 157
    dd 0x8b027e49    ; 06d14: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200b1    ; 06d18: s_cbranch_scc1 177
    dd 0x8b027e49    ; 06d1c: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200cb    ; 06d20: s_cbranch_scc1 203
    dd 0x8b027e51    ; 06d24: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100e5    ; 06d28: s_cbranch_scc0 229
    dd 0xcf0c3024, 0x00160025, 0x0a001408    ; 06d2c: v_dual_mul_f32 v8, s36, v22 :: v_dual_mul_f32 v10, s37, v20
    dd 0xcf0c3026, 0x00240027, 0x10000b0e    ; 06d38: v_dual_mul_f32 v14, s38, v36 :: v_dual_mul_f32 v16, s39, v11
    dd 0xc8c61824, 0x12123c25    ; 06d44: v_dual_mul_f32 v18, s36, v12 :: v_dual_mul_f32 v19, s37, v30
    dd 0xcf0c3026, 0x00250027, 0x20000f18    ; 06d4c: v_dual_mul_f32 v24, s38, v37 :: v_dual_mul_f32 v32, s39, v15
    dd 0xbf870092    ; 06d58: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf104108, 0x000a0112, 0x0a001308    ; 06d5c: v_dual_add_f32 v8, v8, v10 :: v_dual_add_f32 v10, v18, v19
    dd 0xcf104108, 0x000e010a, 0x0a001808    ; 06d68: v_dual_add_f32 v8, v8, v14 :: v_dual_add_f32 v10, v10, v24
    dd 0xbf870111    ; 06d74: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x06102108    ; 06d78: v_add_f32_e32 v8, v8, v16
    dd 0x0614410a    ; 06d7c: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 06d80: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf555090, 0x00080090, 0x10000a0e    ; 06d84: v_dual_lshrrev_b32 v14, 16, v8 :: v_dual_lshrrev_b32 v16, 16, v10
    dd 0x361c1c81    ; 06d90: v_and_b32_e32 v14, 1, v14
    dd 0xbf870112    ; 06d94: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x36202081    ; 06d98: v_and_b32_e32 v16, 1, v16
    dd 0xd6550008, 0x03fe1d08, 0x00007fff    ; 06d9c: v_add3_u32 v8, v8, v14, 0x7fff
    dd 0xbf870002    ; 06da8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000a, 0x03fe210a, 0x00007fff    ; 06dac: v_add3_u32 v10, v10, v16, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 06db8: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 06dc0: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00080002, 0x1240080e    ; 06dc4: v_dual_lshrrev_b32 v14, 16, v8 :: v_dual_bitop2_b32 v18, s2, v8 bitop3:0x40
    dd 0xbf870092    ; 06dd0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362614ff, 0xffff0000    ; 06dd4: v_and_b32_e32 v19, 0xffff0000, v10
    dd 0xcc284020, 0x1a022512    ; 06ddc: v_pk_mul_f32 v[32:33], v[18:19], v[18:19]
    dd 0xbf870001    ; 06de4: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x00210113, 0x08540e0a    ; 06de8: v_dual_add_f32 v10, v32, v33 :: v_dual_bitop2_b32 v8, v19, v14 bitop3:0x54
    dd 0xbfa000b3    ; 06df4: s_branch 179
    dd 0xcf0c302c, 0x00200030, 0x1400210c    ; 06df8: v_dual_mul_f32 v12, s44, v32 :: v_dual_mul_f32 v20, s48, v33
    dd 0xcf0c3018, 0x000e001c, 0x1e000f18    ; 06e04: v_dual_mul_f32 v24, s24, v14 :: v_dual_mul_f32 v30, s28, v15
    dd 0xbf870193    ; 06e10: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10482028    ; 06e14: v_mul_f32_e32 v36, s40, v16
    dd 0x0618290c    ; 06e18: v_add_f32_e32 v12, v12, v20
    dd 0xbf870091    ; 06e1c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06181918    ; 06e20: v_add_f32_e32 v12, v24, v12
    dd 0x0618191e    ; 06e24: v_add_f32_e32 v12, v30, v12
    dd 0xbf870091    ; 06e28: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0618490c    ; 06e2c: v_add_f32_e32 v12, v12, v36
    dd 0xd6100014, 0x0205210c    ; 06e30: v_bfe_u32 v20, v12, 16, 1
    dd 0xbf870091    ; 06e38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000c, 0x03fe290c, 0x00007fff    ; 06e3c: v_add3_u32 v12, v12, v20, 0x7fff
    dd 0x361818ff, 0xffff0000    ; 06e48: v_and_b32_e32 v12, 0xffff0000, v12
    dd 0x8b027e49    ; 06e50: s_and_b32 s2, s73, exec_lo
    dd 0x7e280313    ; 06e54: v_mov_b32_e32 v20, v19
    dd 0xbfa1ffa5    ; 06e58: s_cbranch_scc0 65445
    dd 0xcf0c302d, 0x00120031, 0x18001314    ; 06e5c: v_dual_mul_f32 v20, s45, v18 :: v_dual_mul_f32 v24, s49, v19
    dd 0xcf0c3019, 0x000a001d, 0x24000b1e    ; 06e68: v_dual_mul_f32 v30, s25, v10 :: v_dual_mul_f32 v36, s29, v11
    dd 0xbf870092    ; 06e74: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c86429, 0x25143114    ; 06e78: v_dual_mul_f32 v37, s41, v50 :: v_dual_add_f32 v20, v20, v24
    dd 0x0628291e    ; 06e80: v_add_f32_e32 v20, v30, v20
    dd 0xbf870091    ; 06e84: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06282924    ; 06e88: v_add_f32_e32 v20, v36, v20
    dd 0x06284b14    ; 06e8c: v_add_f32_e32 v20, v20, v37
    dd 0xbf870091    ; 06e90: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100018, 0x02052114    ; 06e94: v_bfe_u32 v24, v20, 16, 1
    dd 0xd6550014, 0x03fe3114, 0x00007fff    ; 06e9c: v_add3_u32 v20, v20, v24, 0x7fff
    dd 0xbf870001    ; 06ea8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362828ff, 0xffff0000    ; 06eac: v_and_b32_e32 v20, 0xffff0000, v20
    dd 0x8b027e49    ; 06eb4: s_and_b32 s2, s73, exec_lo
    dd 0x7e3c0321    ; 06eb8: v_mov_b32_e32 v30, v33
    dd 0xbfa1ff8f    ; 06ebc: s_cbranch_scc0 65423
    dd 0xcf0c302d, 0x00200031, 0x1e002118    ; 06ec0: v_dual_mul_f32 v24, s45, v32 :: v_dual_mul_f32 v30, s49, v33
    dd 0xc8c61c19, 0x24241e1d    ; 06ecc: v_dual_mul_f32 v36, s25, v14 :: v_dual_mul_f32 v37, s29, v15
    dd 0xbf870092    ; 06ed4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c82029, 0x33183d18    ; 06ed8: v_dual_mul_f32 v51, s41, v16 :: v_dual_add_f32 v24, v24, v30
    dd 0x06303124    ; 06ee0: v_add_f32_e32 v24, v36, v24
    dd 0xbf870091    ; 06ee4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303125    ; 06ee8: v_add_f32_e32 v24, v37, v24
    dd 0x06306718    ; 06eec: v_add_f32_e32 v24, v24, v51
    dd 0xbf870091    ; 06ef0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610001e, 0x02052118    ; 06ef4: v_bfe_u32 v30, v24, 16, 1
    dd 0xd6550018, 0x03fe3d18, 0x00007fff    ; 06efc: v_add3_u32 v24, v24, v30, 0x7fff
    dd 0xbf870001    ; 06f08: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363c30ff, 0xffff0000    ; 06f0c: v_and_b32_e32 v30, 0xffff0000, v24
    dd 0x8b027e49    ; 06f14: s_and_b32 s2, s73, exec_lo
    dd 0x7e48030a    ; 06f18: v_mov_b32_e32 v36, v10
    dd 0xbfa1ff7a    ; 06f1c: s_cbranch_scc0 65402
    dd 0xcf0c302e, 0x00120032, 0x24001318    ; 06f20: v_dual_mul_f32 v24, s46, v18 :: v_dual_mul_f32 v36, s50, v19
    dd 0xcf0c301a, 0x000a001e, 0x33000b25    ; 06f2c: v_dual_mul_f32 v37, s26, v10 :: v_dual_mul_f32 v51, s30, v11
    dd 0xbf870092    ; 06f38: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00320118, 0x18002434    ; 06f3c: v_dual_mul_f32 v52, s42, v50 :: v_dual_add_f32 v24, v24, v36
    dd 0x06303125    ; 06f48: v_add_f32_e32 v24, v37, v24
    dd 0xbf870091    ; 06f4c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303133    ; 06f50: v_add_f32_e32 v24, v51, v24
    dd 0x06306918    ; 06f54: v_add_f32_e32 v24, v24, v52
    dd 0xbf870091    ; 06f58: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100024, 0x02052118    ; 06f5c: v_bfe_u32 v36, v24, 16, 1
    dd 0xd6550018, 0x03fe4918, 0x00007fff    ; 06f64: v_add3_u32 v24, v24, v36, 0x7fff
    dd 0xbf870001    ; 06f70: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364830ff, 0xffff0000    ; 06f74: v_and_b32_e32 v36, 0xffff0000, v24
    dd 0x8b027e49    ; 06f7c: s_and_b32 s2, s73, exec_lo
    dd 0x7e4a030e    ; 06f80: v_mov_b32_e32 v37, v14
    dd 0xbfa1ff63    ; 06f84: s_cbranch_scc0 65379
    dd 0xc8c6402e, 0x18244232    ; 06f88: v_dual_mul_f32 v24, s46, v32 :: v_dual_mul_f32 v37, s50, v33
    dd 0xc8c61c1a, 0x33341e1e    ; 06f90: v_dual_mul_f32 v51, s26, v14 :: v_dual_mul_f32 v52, s30, v15
    dd 0xbf870092    ; 06f98: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c8202a, 0x35184b18    ; 06f9c: v_dual_mul_f32 v53, s42, v16 :: v_dual_add_f32 v24, v24, v37
    dd 0x06303133    ; 06fa4: v_add_f32_e32 v24, v51, v24
    dd 0xbf870091    ; 06fa8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06303134    ; 06fac: v_add_f32_e32 v24, v52, v24
    dd 0x06306b18    ; 06fb0: v_add_f32_e32 v24, v24, v53
    dd 0xbf870091    ; 06fb4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100025, 0x02052118    ; 06fb8: v_bfe_u32 v37, v24, 16, 1
    dd 0xd6550018, 0x03fe4b18, 0x00007fff    ; 06fc0: v_add3_u32 v24, v24, v37, 0x7fff
    dd 0xbf870001    ; 06fcc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364a30ff, 0xffff0000    ; 06fd0: v_and_b32_e32 v37, 0xffff0000, v24
    dd 0x8b027e49    ; 06fd8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff4f    ; 06fdc: s_cbranch_scc0 65359
    dd 0xcf0c802b, 0x0032001b, 0x32000018    ; 06fe0: v_dual_mul_f32 v24, s43, v50 :: v_dual_mov_b32 v50, s27
    dd 0xca10001f, 0x3334002f    ; 06fec: v_dual_mov_b32 v51, s31 :: v_dual_mov_b32 v52, s47
    dd 0x7e6a0233    ; 06ff4: v_mov_b32_e32 v53, s51
    dd 0xbf870112    ; 06ff8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400a, 0x1a021532    ; 06ffc: v_pk_mul_f32 v[10:11], v[50:51], v[10:11]
    dd 0xcc284012, 0x1a022534    ; 07004: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xbf870091    ; 0700c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242712    ; 07010: v_add_f32_e32 v18, v18, v19
    dd 0x0614250a    ; 07014: v_add_f32_e32 v10, v10, v18
    dd 0xbf870091    ; 07018: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614150b    ; 0701c: v_add_f32_e32 v10, v11, v10
    dd 0x0614310a    ; 07020: v_add_f32_e32 v10, v10, v24
    dd 0xbf870091    ; 07024: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000b, 0x0205210a    ; 07028: v_bfe_u32 v11, v10, 16, 1
    dd 0xd655000a, 0x03fe170a, 0x00007fff    ; 07030: v_add3_u32 v10, v10, v11, 0x7fff
    dd 0xbf870001    ; 0703c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361614ff, 0xffff0000    ; 07040: v_and_b32_e32 v11, 0xffff0000, v10
    dd 0x8b027e49    ; 07048: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff35    ; 0704c: s_cbranch_scc0 65333
    dd 0xcf0c802b, 0x0010001b, 0x1200000a    ; 07050: v_dual_mul_f32 v10, s43, v16 :: v_dual_mov_b32 v18, s27
    dd 0xca10001f, 0x1332002f    ; 0705c: v_dual_mov_b32 v19, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 07064: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 07068: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc28400e, 0x1a021d12    ; 0706c: v_pk_mul_f32 v[14:15], v[18:19], v[14:15]
    dd 0xcc284012, 0x1a024132    ; 07074: v_pk_mul_f32 v[18:19], v[50:51], v[32:33]
    dd 0xbf870091    ; 0707c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202712    ; 07080: v_add_f32_e32 v16, v18, v19
    dd 0x061c210e    ; 07084: v_add_f32_e32 v14, v14, v16
    dd 0xbf870091    ; 07088: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d0f    ; 0708c: v_add_f32_e32 v14, v15, v14
    dd 0x0614150e    ; 07090: v_add_f32_e32 v10, v14, v10
    dd 0xbf870091    ; 07094: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210a    ; 07098: v_bfe_u32 v14, v10, 16, 1
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 070a0: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0xbf870001    ; 070ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361e14ff, 0xffff0000    ; 070b0: v_and_b32_e32 v15, 0xffff0000, v10
    dd 0x8b027e51    ; 070b8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff1b    ; 070bc: s_cbranch_scc1 65307
    dd 0x7e140280    ; 070c0: v_mov_b32_e32 v10, 0
    dd 0xcf0c3116, 0x0016010c, 0x10000c0e    ; 070c4: v_dual_mul_f32 v14, v22, v22 :: v_dual_mul_f32 v16, v12, v12
    dd 0xc8c62914, 0x12123d1e    ; 070d0: v_dual_mul_f32 v18, v20, v20 :: v_dual_mul_f32 v19, v30, v30
    dd 0xcf0c3124, 0x00240125, 0x20002518    ; 070d8: v_dual_mul_f32 v24, v36, v36 :: v_dual_mul_f32 v32, v37, v37
    dd 0x1042170b    ; 070e4: v_mul_f32_e32 v33, v11, v11
    dd 0xbf8700d4    ; 070e8: s_delay_alu instid0(VALU_DEP_4) | instskip(SKIP_4) | instid1(VALU_DEP_1)
    dd 0xcf0c410f, 0x000f010e, 0x0e001032    ; 070ec: v_dual_mul_f32 v50, v15, v15 :: v_dual_add_f32 v14, v14, v16
    dd 0xbf885f9f    ; 070f8: s_wait_alu depctr_va_vdst(5)
    dd 0xd8340048, 0x00000a1c    ; 070fc: ds_store_b32 v28, v10 offset:72
    dd 0xbf88ff83    ; 07104: s_wait_alu depctr_vm_vsrc(0)
    dd 0x0614250e    ; 07108: v_add_f32_e32 v10, v14, v18
    dd 0x0614270a    ; 0710c: v_add_f32_e32 v10, v10, v19
    dd 0xbf870091    ; 07110: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614310a    ; 07114: v_add_f32_e32 v10, v10, v24
    dd 0x0614410a    ; 07118: v_add_f32_e32 v10, v10, v32
    dd 0xbf870091    ; 0711c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614430a    ; 07120: v_add_f32_e32 v10, v10, v33
    dd 0x0614650a    ; 07124: v_add_f32_e32 v10, v10, v50
    dd 0xbf880f9f    ; 07128: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340048, 0x00000a1a    ; 0712c: ds_store_b32 v26, v10 offset:72
    dd 0xbf88ff83    ; 07134: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd610000a, 0x02052122    ; 07138: v_bfe_u32 v10, v34, 16, 1
    dd 0x30263290    ; 07140: v_lshlrev_b32_e32 v19, 16, v25
    dd 0x30242a90    ; 07144: v_lshlrev_b32_e32 v18, 16, v21
    dd 0x30422290    ; 07148: v_lshlrev_b32_e32 v33, 16, v17
    dd 0x30401a90    ; 0714c: v_lshlrev_b32_e32 v32, 16, v13
    dd 0xd655000e, 0x03fe1522, 0x00007fff    ; 07150: v_add3_u32 v14, v34, v10, 0x7fff
    dd 0x8b027e49    ; 0715c: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 07160: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 07168: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212120, 0x00000002, 0x32400e0a    ; 0716c: v_dual_mov_b32 v10, v32 :: v_dual_bitop2_b32 v50, s2, v14 bitop3:0x40
    dd 0xbfa10016    ; 07178: s_cbranch_scc0 22
    dd 0xcf0c302c, 0x00200030, 0x0e00210a    ; 0717c: v_dual_mul_f32 v10, s44, v32 :: v_dual_mul_f32 v14, s48, v33
    dd 0xcf0c3018, 0x0012001c, 0x18001310    ; 07188: v_dual_mul_f32 v16, s24, v18 :: v_dual_mul_f32 v24, s28, v19
    dd 0xbf870193    ; 07194: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x10446428    ; 07198: v_mul_f32_e32 v34, s40, v50
    dd 0x06141d0a    ; 0719c: v_add_f32_e32 v10, v10, v14
    dd 0xbf870091    ; 071a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06141510    ; 071a4: v_add_f32_e32 v10, v16, v10
    dd 0x06141518    ; 071a8: v_add_f32_e32 v10, v24, v10
    dd 0xbf870091    ; 071ac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0614450a    ; 071b0: v_add_f32_e32 v10, v10, v34
    dd 0xd610000e, 0x0205210a    ; 071b4: v_bfe_u32 v14, v10, 16, 1
    dd 0xbf870091    ; 071bc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd655000a, 0x03fe1d0a, 0x00007fff    ; 071c0: v_add3_u32 v10, v10, v14, 0x7fff
    dd 0x361414ff, 0xffff0000    ; 071cc: v_and_b32_e32 v10, 0xffff0000, v10
    dd 0xd610000e, 0x02052123    ; 071d4: v_bfe_u32 v14, v35, 16, 1
    dd 0x363232ff, 0xffff0000    ; 071dc: v_and_b32_e32 v25, 0xffff0000, v25
    dd 0x36302aff, 0xffff0000    ; 071e4: v_and_b32_e32 v24, 0xffff0000, v21
    dd 0x362222ff, 0xffff0000    ; 071ec: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0x36201aff, 0xffff0000    ; 071f4: v_and_b32_e32 v16, 0xffff0000, v13
    dd 0xd655000e, 0x03fe1d23, 0x00007fff    ; 071fc: v_add3_u32 v14, v35, v14, 0x7fff
    dd 0x8b027e49    ; 07208: s_and_b32 s2, s73, exec_lo
    dd 0xbe8200ff, 0xffff0000    ; 0720c: s_mov_b32 s2, 0xffff0000
    dd 0xbf870481    ; 07214: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf212110, 0x00000002, 0x33400e0d    ; 07218: v_dual_mov_b32 v13, v16 :: v_dual_bitop2_b32 v51, s2, v14 bitop3:0x40
    dd 0xbfa2003f    ; 07224: s_cbranch_scc1 63
    dd 0x8b027e49    ; 07228: s_and_b32 s2, s73, exec_lo
    dd 0x7e1c0321    ; 0722c: v_mov_b32_e32 v14, v33
    dd 0xbfa20054    ; 07230: s_cbranch_scc1 84
    dd 0x8b027e49    ; 07234: s_and_b32 s2, s73, exec_lo
    dd 0x7e2a0311    ; 07238: v_mov_b32_e32 v21, v17
    dd 0xbfa20069    ; 0723c: s_cbranch_scc1 105
    dd 0x8b027e49    ; 07240: s_and_b32 s2, s73, exec_lo
    dd 0x7e440312    ; 07244: v_mov_b32_e32 v34, v18
    dd 0xbfa2007e    ; 07248: s_cbranch_scc1 126
    dd 0x8b027e49    ; 0724c: s_and_b32 s2, s73, exec_lo
    dd 0x7e460318    ; 07250: v_mov_b32_e32 v35, v24
    dd 0xbfa20093    ; 07254: s_cbranch_scc1 147
    dd 0x8b027e49    ; 07258: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200a8    ; 0725c: s_cbranch_scc1 168
    dd 0x8b027e49    ; 07260: s_and_b32 s2, s73, exec_lo
    dd 0xbfa200c2    ; 07264: s_cbranch_scc1 194
    dd 0x8b027e51    ; 07268: s_and_b32 s2, s81, exec_lo
    dd 0xbfa100dc    ; 0726c: s_cbranch_scc0 220
    dd 0x10121424    ; 07270: v_mul_f32_e32 v9, s36, v10
    dd 0x10201c25    ; 07274: v_mul_f32_e32 v16, s37, v14
    dd 0xc8c64426, 0x11122627    ; 07278: v_dual_mul_f32 v17, s38, v34 :: v_dual_mul_f32 v18, s39, v19
    dd 0x10301a24    ; 07280: v_mul_f32_e32 v24, s36, v13
    dd 0xc8c62a25, 0x20204626    ; 07284: v_dual_mul_f32 v32, s37, v21 :: v_dual_mul_f32 v33, s38, v35
    dd 0xbf870094    ; 0728c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc8c83227, 0x32082109    ; 07290: v_dual_mul_f32 v50, s39, v25 :: v_dual_add_f32 v9, v9, v16
    dd 0xc9084118, 0x10082309    ; 07298: v_dual_add_f32 v16, v24, v32 :: v_dual_add_f32 v9, v9, v17
    dd 0xbf870091    ; 072a0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc9084310, 0x10082509    ; 072a4: v_dual_add_f32 v16, v16, v33 :: v_dual_add_f32 v9, v9, v18
    dd 0xc92a6510, 0x10101290    ; 072ac: v_dual_add_f32 v16, v16, v50 :: v_dual_lshrrev_b32 v17, 16, v9
    dd 0xbf870091    ; 072b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf552090, 0x00100081, 0x11401112    ; 072b8: v_dual_lshrrev_b32 v18, 16, v16 :: v_dual_bitop2_b32 v17, 1, v17 bitop3:0x40
    dd 0x36242481    ; 072c4: v_and_b32_e32 v18, 1, v18
    dd 0xbf870112    ; 072c8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd6550009, 0x03fe2309, 0x00007fff    ; 072cc: v_add3_u32 v9, v9, v17, 0x7fff
    dd 0xd6550011, 0x03fe2510, 0x00007fff    ; 072d8: v_add3_u32 v17, v16, v18, 0x7fff
    dd 0xbe8200ff, 0xffff0000    ; 072e4: s_mov_b32 s2, 0xffff0000
    dd 0xbf870482    ; 072ec: s_delay_alu instid0(VALU_DEP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf552090, 0x00090002, 0x10400912    ; 072f0: v_dual_lshrrev_b32 v18, 16, v9 :: v_dual_bitop2_b32 v16, s2, v9 bitop3:0x40
    dd 0xbf870092    ; 072fc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x362222ff, 0xffff0000    ; 07300: v_and_b32_e32 v17, 0xffff0000, v17
    dd 0xcc284020, 0x1a022110    ; 07308: v_pk_mul_f32 v[32:33], v[16:17], v[16:17]
    dd 0xbf870001    ; 07310: s_delay_alu instid0(VALU_DEP_1)
    dd 0xcf112120, 0x00210111, 0x09541218    ; 07314: v_dual_add_f32 v24, v32, v33 :: v_dual_bitop2_b32 v9, v17, v18 bitop3:0x54
    dd 0xbfa000b0    ; 07320: s_branch 176
    dd 0xc8c6202c, 0x0d0e2230    ; 07324: v_dual_mul_f32 v13, s44, v16 :: v_dual_mul_f32 v14, s48, v17
    dd 0xc8c63018, 0x1522321c    ; 0732c: v_dual_mul_f32 v21, s24, v24 :: v_dual_mul_f32 v34, s28, v25
    dd 0xbf870092    ; 07334: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4028, 0x0033010d, 0x0d000e23    ; 07338: v_dual_mul_f32 v35, s40, v51 :: v_dual_add_f32 v13, v13, v14
    dd 0x061a1b15    ; 07344: v_add_f32_e32 v13, v21, v13
    dd 0xbf870091    ; 07348: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a1b22    ; 0734c: v_add_f32_e32 v13, v34, v13
    dd 0x061a470d    ; 07350: v_add_f32_e32 v13, v13, v35
    dd 0xbf870091    ; 07354: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd610000e, 0x0205210d    ; 07358: v_bfe_u32 v14, v13, 16, 1
    dd 0xd655000d, 0x03fe1d0d, 0x00007fff    ; 07360: v_add3_u32 v13, v13, v14, 0x7fff
    dd 0xbf870001    ; 0736c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361a1aff, 0xffff0000    ; 07370: v_and_b32_e32 v13, 0xffff0000, v13
    dd 0x8b027e49    ; 07378: s_and_b32 s2, s73, exec_lo
    dd 0x7e1c0321    ; 0737c: v_mov_b32_e32 v14, v33
    dd 0xbfa1ffac    ; 07380: s_cbranch_scc0 65452
    dd 0xc8c6402d, 0x0e144231    ; 07384: v_dual_mul_f32 v14, s45, v32 :: v_dual_mul_f32 v21, s49, v33
    dd 0xc8c62419, 0x2222261d    ; 0738c: v_dual_mul_f32 v34, s25, v18 :: v_dual_mul_f32 v35, s29, v19
    dd 0xbf870092    ; 07394: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x0032010e, 0x0e001534    ; 07398: v_dual_mul_f32 v52, s41, v50 :: v_dual_add_f32 v14, v14, v21
    dd 0x061c1d22    ; 073a4: v_add_f32_e32 v14, v34, v14
    dd 0xbf870091    ; 073a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061c1d23    ; 073ac: v_add_f32_e32 v14, v35, v14
    dd 0x061c690e    ; 073b0: v_add_f32_e32 v14, v14, v52
    dd 0xbf870091    ; 073b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100015, 0x0205210e    ; 073b8: v_bfe_u32 v21, v14, 16, 1
    dd 0xd655000e, 0x03fe2b0e, 0x00007fff    ; 073c0: v_add3_u32 v14, v14, v21, 0x7fff
    dd 0xbf870001    ; 073cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x361c1cff, 0xffff0000    ; 073d0: v_and_b32_e32 v14, 0xffff0000, v14
    dd 0x8b027e49    ; 073d8: s_and_b32 s2, s73, exec_lo
    dd 0x7e2a0311    ; 073dc: v_mov_b32_e32 v21, v17
    dd 0xbfa1ff97    ; 073e0: s_cbranch_scc0 65431
    dd 0xc8c6202d, 0x15222231    ; 073e4: v_dual_mul_f32 v21, s45, v16 :: v_dual_mul_f32 v34, s49, v17
    dd 0xc8c63019, 0x2334321d    ; 073ec: v_dual_mul_f32 v35, s25, v24 :: v_dual_mul_f32 v52, s29, v25
    dd 0xbf870092    ; 073f4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c4029, 0x00330115, 0x15002235    ; 073f8: v_dual_mul_f32 v53, s41, v51 :: v_dual_add_f32 v21, v21, v34
    dd 0x062a2b23    ; 07404: v_add_f32_e32 v21, v35, v21
    dd 0xbf870091    ; 07408: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x062a2b34    ; 0740c: v_add_f32_e32 v21, v52, v21
    dd 0x062a6b15    ; 07410: v_add_f32_e32 v21, v21, v53
    dd 0xbf870091    ; 07414: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100022, 0x02052115    ; 07418: v_bfe_u32 v34, v21, 16, 1
    dd 0xd6550015, 0x03fe4515, 0x00007fff    ; 07420: v_add3_u32 v21, v21, v34, 0x7fff
    dd 0xbf870001    ; 0742c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362a2aff, 0xffff0000    ; 07430: v_and_b32_e32 v21, 0xffff0000, v21
    dd 0x8b027e49    ; 07438: s_and_b32 s2, s73, exec_lo
    dd 0x7e440312    ; 0743c: v_mov_b32_e32 v34, v18
    dd 0xbfa1ff82    ; 07440: s_cbranch_scc0 65410
    dd 0xc8c6402e, 0x22224232    ; 07444: v_dual_mul_f32 v34, s46, v32 :: v_dual_mul_f32 v35, s50, v33
    dd 0xc8c6241a, 0x3434261e    ; 0744c: v_dual_mul_f32 v52, s26, v18 :: v_dual_mul_f32 v53, s30, v19
    dd 0xbf870092    ; 07454: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00320122, 0x22002336    ; 07458: v_dual_mul_f32 v54, s42, v50 :: v_dual_add_f32 v34, v34, v35
    dd 0x06444534    ; 07464: v_add_f32_e32 v34, v52, v34
    dd 0xbf870091    ; 07468: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06444535    ; 0746c: v_add_f32_e32 v34, v53, v34
    dd 0x06446d22    ; 07470: v_add_f32_e32 v34, v34, v54
    dd 0xbf870091    ; 07474: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100023, 0x02052122    ; 07478: v_bfe_u32 v35, v34, 16, 1
    dd 0xd6550022, 0x03fe4722, 0x00007fff    ; 07480: v_add3_u32 v34, v34, v35, 0x7fff
    dd 0xbf870001    ; 0748c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364444ff, 0xffff0000    ; 07490: v_and_b32_e32 v34, 0xffff0000, v34
    dd 0x8b027e49    ; 07498: s_and_b32 s2, s73, exec_lo
    dd 0x7e460318    ; 0749c: v_mov_b32_e32 v35, v24
    dd 0xbfa1ff6d    ; 074a0: s_cbranch_scc0 65389
    dd 0xc8c6202e, 0x23342232    ; 074a4: v_dual_mul_f32 v35, s46, v16 :: v_dual_mul_f32 v52, s50, v17
    dd 0xc8c6301a, 0x3536321e    ; 074ac: v_dual_mul_f32 v53, s26, v24 :: v_dual_mul_f32 v54, s30, v25
    dd 0xbf870092    ; 074b4: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf0c402a, 0x00330123, 0x23003437    ; 074b8: v_dual_mul_f32 v55, s42, v51 :: v_dual_add_f32 v35, v35, v52
    dd 0x06464735    ; 074c4: v_add_f32_e32 v35, v53, v35
    dd 0xbf870091    ; 074c8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06464736    ; 074cc: v_add_f32_e32 v35, v54, v35
    dd 0x06466f23    ; 074d0: v_add_f32_e32 v35, v35, v55
    dd 0xbf870091    ; 074d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100034, 0x02052123    ; 074d8: v_bfe_u32 v52, v35, 16, 1
    dd 0xd6550023, 0x03fe6923, 0x00007fff    ; 074e0: v_add3_u32 v35, v35, v52, 0x7fff
    dd 0xbf870001    ; 074ec: s_delay_alu instid0(VALU_DEP_1)
    dd 0x364646ff, 0xffff0000    ; 074f0: v_and_b32_e32 v35, 0xffff0000, v35
    dd 0x8b027e49    ; 074f8: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff58    ; 074fc: s_cbranch_scc0 65368
    dd 0xcf0c802b, 0x0032001b, 0x34000032    ; 07500: v_dual_mul_f32 v50, s43, v50 :: v_dual_mov_b32 v52, s27
    dd 0xca10001f, 0x3536002f    ; 0750c: v_dual_mov_b32 v53, s31 :: v_dual_mov_b32 v54, s47
    dd 0x7e6e0233    ; 07514: v_mov_b32_e32 v55, s51
    dd 0xbf870112    ; 07518: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284012, 0x1a022534    ; 0751c: v_pk_mul_f32 v[18:19], v[52:53], v[18:19]
    dd 0xcc284020, 0x1a024136    ; 07524: v_pk_mul_f32 v[32:33], v[54:55], v[32:33]
    dd 0xbf870091    ; 0752c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06404320    ; 07530: v_add_f32_e32 v32, v32, v33
    dd 0x06244112    ; 07534: v_add_f32_e32 v18, v18, v32
    dd 0xbf870091    ; 07538: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06242513    ; 0753c: v_add_f32_e32 v18, v19, v18
    dd 0x06246512    ; 07540: v_add_f32_e32 v18, v18, v50
    dd 0xbf870091    ; 07544: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100013, 0x02052112    ; 07548: v_bfe_u32 v19, v18, 16, 1
    dd 0xd6550012, 0x03fe2712, 0x00007fff    ; 07550: v_add3_u32 v18, v18, v19, 0x7fff
    dd 0xbf870001    ; 0755c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x362624ff, 0xffff0000    ; 07560: v_and_b32_e32 v19, 0xffff0000, v18
    dd 0x8b027e49    ; 07568: s_and_b32 s2, s73, exec_lo
    dd 0xbfa1ff3e    ; 0756c: s_cbranch_scc0 65342
    dd 0xcf0c802b, 0x0033001b, 0x20000012    ; 07570: v_dual_mul_f32 v18, s43, v51 :: v_dual_mov_b32 v32, s27
    dd 0xca10001f, 0x2132002f    ; 0757c: v_dual_mov_b32 v33, s31 :: v_dual_mov_b32 v50, s47
    dd 0x7e660233    ; 07584: v_mov_b32_e32 v51, s51
    dd 0xbf870112    ; 07588: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcc284018, 0x1a023120    ; 0758c: v_pk_mul_f32 v[24:25], v[32:33], v[24:25]
    dd 0xcc284010, 0x1a022132    ; 07594: v_pk_mul_f32 v[16:17], v[50:51], v[16:17]
    dd 0xbf870091    ; 0759c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202310    ; 075a0: v_add_f32_e32 v16, v16, v17
    dd 0x06202118    ; 075a4: v_add_f32_e32 v16, v24, v16
    dd 0xbf870091    ; 075a8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06202119    ; 075ac: v_add_f32_e32 v16, v25, v16
    dd 0x06202510    ; 075b0: v_add_f32_e32 v16, v16, v18
    dd 0xbf870091    ; 075b4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6100011, 0x02052110    ; 075b8: v_bfe_u32 v17, v16, 16, 1
    dd 0xd6550010, 0x03fe2310, 0x00007fff    ; 075c0: v_add3_u32 v16, v16, v17, 0x7fff
    dd 0xbf870001    ; 075cc: s_delay_alu instid0(VALU_DEP_1)
    dd 0x363220ff, 0xffff0000    ; 075d0: v_and_b32_e32 v25, 0xffff0000, v16
    dd 0x8b027e51    ; 075d8: s_and_b32 s2, s81, exec_lo
    dd 0xbfa2ff24    ; 075dc: s_cbranch_scc1 65316
    dd 0x7e300280    ; 075e0: v_mov_b32_e32 v24, 0
    dd 0xc8c6150a, 0x10101b0d    ; 075e4: v_dual_mul_f32 v16, v10, v10 :: v_dual_mul_f32 v17, v13, v13
    dd 0xcf0c310e, 0x000e0115, 0x20001512    ; 075ec: v_dual_mul_f32 v18, v14, v14 :: v_dual_mul_f32 v32, v21, v21
    dd 0xc8c64522, 0x21324723    ; 075f8: v_dual_mul_f32 v33, v34, v34 :: v_dual_mul_f32 v50, v35, v35
    dd 0xd6100033, 0x02052113    ; 07600: v_bfe_u32 v51, v19, 16, 1
    dd 0x10682713    ; 07608: v_mul_f32_e32 v52, v19, v19
    dd 0xd6100035, 0x0205210b    ; 0760c: v_bfe_u32 v53, v11, 16, 1
    dd 0xd6100036, 0x0205211f    ; 07614: v_bfe_u32 v54, v31, 16, 1
    dd 0xd6100037, 0x0205211b    ; 0761c: v_bfe_u32 v55, v27, 16, 1
    dd 0xd6100038, 0x0205211d    ; 07624: v_bfe_u32 v56, v29, 16, 1
    dd 0xd6100039, 0x02052117    ; 0762c: v_bfe_u32 v57, v23, 16, 1
    dd 0xd610003a, 0x0205210f    ; 07634: v_bfe_u32 v58, v15, 16, 1
    dd 0xd610003b, 0x02052119    ; 0763c: v_bfe_u32 v59, v25, 16, 1
    dd 0x10783319    ; 07644: v_mul_f32_e32 v60, v25, v25
    dd 0xd610003d, 0x02052122    ; 07648: v_bfe_u32 v61, v34, 16, 1
    dd 0xd610003e, 0x02052124    ; 07650: v_bfe_u32 v62, v36, 16, 1
    dd 0xd610003f, 0x02052130    ; 07658: v_bfe_u32 v63, v48, 16, 1
    dd 0xd6100040, 0x0205212c    ; 07660: v_bfe_u32 v64, v44, 16, 1
    dd 0xd6100041, 0x0205212d    ; 07668: v_bfe_u32 v65, v45, 16, 1
    dd 0xd6100045, 0x02052131    ; 07670: v_bfe_u32 v69, v49, 16, 1
    dd 0xd6100046, 0x02052125    ; 07678: v_bfe_u32 v70, v37, 16, 1
    dd 0xd6100047, 0x02052123    ; 07680: v_bfe_u32 v71, v35, 16, 1
    dd 0xd6100048, 0x0205210e    ; 07688: v_bfe_u32 v72, v14, 16, 1
    dd 0xd6100049, 0x02052114    ; 07690: v_bfe_u32 v73, v20, 16, 1
    dd 0xd610004a, 0x0205212e    ; 07698: v_bfe_u32 v74, v46, 16, 1
    dd 0xd610004b, 0x0205212a    ; 076a0: v_bfe_u32 v75, v42, 16, 1
    dd 0xd610004c, 0x0205212b    ; 076a8: v_bfe_u32 v76, v43, 16, 1
    dd 0xd610004d, 0x0205212f    ; 076b0: v_bfe_u32 v77, v47, 16, 1
    dd 0xd610004e, 0x0205211e    ; 076b8: v_bfe_u32 v78, v30, 16, 1
    dd 0xd610004f, 0x02052115    ; 076c0: v_bfe_u32 v79, v21, 16, 1
    dd 0xd6100050, 0x0205210a    ; 076c8: v_bfe_u32 v80, v10, 16, 1
    dd 0xd6100051, 0x02052116    ; 076d0: v_bfe_u32 v81, v22, 16, 1
    dd 0xd6100052, 0x02052126    ; 076d8: v_bfe_u32 v82, v38, 16, 1
    dd 0xd6100053, 0x02052128    ; 076e0: v_bfe_u32 v83, v40, 16, 1
    dd 0xd6100054, 0x02052129    ; 076e8: v_bfe_u32 v84, v41, 16, 1
    dd 0xd6100055, 0x02052127    ; 076f0: v_bfe_u32 v85, v39, 16, 1
    dd 0xd6100056, 0x0205210c    ; 076f8: v_bfe_u32 v86, v12, 16, 1
    dd 0xd6100057, 0x0205210d    ; 07700: v_bfe_u32 v87, v13, 16, 1
    dd 0x30020281    ; 07708: v_lshlrev_b32_e32 v1, 1, v1
    dd 0x06202310    ; 0770c: v_add_f32_e32 v16, v16, v17
    dd 0xd6550011, 0x03fe6713, 0x00007fff    ; 07710: v_add3_u32 v17, v19, v51, 0x7fff
    dd 0xd655000b, 0x03fe6b0b, 0x00007fff    ; 0771c: v_add3_u32 v11, v11, v53, 0x7fff
    dd 0xd6550013, 0x03fe6d1f, 0x00007fff    ; 07728: v_add3_u32 v19, v31, v54, 0x7fff
    dd 0xd6350001, 0x0405fe4e, 0x00001020    ; 07734: v_mad_u32 v1, s78, 0x1020, v1
    dd 0xd655001b, 0x03fe6f1b, 0x00007fff    ; 07740: v_add3_u32 v27, v27, v55, 0x7fff
    dd 0xd655001d, 0x03fe711d, 0x00007fff    ; 0774c: v_add3_u32 v29, v29, v56, 0x7fff
    dd 0xd6550017, 0x03fe7317, 0x00007fff    ; 07758: v_add3_u32 v23, v23, v57, 0x7fff
    dd 0xd655000f, 0x03fe750f, 0x00007fff    ; 07764: v_add3_u32 v15, v15, v58, 0x7fff
    dd 0xd6550019, 0x03fe7719, 0x00007fff    ; 07770: v_add3_u32 v25, v25, v59, 0x7fff
    dd 0xd655001f, 0x03fe7b22, 0x00007fff    ; 0777c: v_add3_u32 v31, v34, v61, 0x7fff
    dd 0xd6550022, 0x03fe7d24, 0x00007fff    ; 07788: v_add3_u32 v34, v36, v62, 0x7fff
    dd 0xd6550024, 0x03fe7f30, 0x00007fff    ; 07794: v_add3_u32 v36, v48, v63, 0x7fff
    dd 0xd655002c, 0x03fe812c, 0x00007fff    ; 077a0: v_add3_u32 v44, v44, v64, 0x7fff
    dd 0xd655002d, 0x03fe832d, 0x00007fff    ; 077ac: v_add3_u32 v45, v45, v65, 0x7fff
    dd 0xd6550030, 0x03fe8b31, 0x00007fff    ; 077b8: v_add3_u32 v48, v49, v69, 0x7fff
    dd 0xd6550025, 0x03fe8d25, 0x00007fff    ; 077c4: v_add3_u32 v37, v37, v70, 0x7fff
    dd 0xd6550023, 0x03fe8f23, 0x00007fff    ; 077d0: v_add3_u32 v35, v35, v71, 0x7fff
    dd 0xd655000e, 0x03fe910e, 0x00007fff    ; 077dc: v_add3_u32 v14, v14, v72, 0x7fff
    dd 0xd6550014, 0x03fe9314, 0x00007fff    ; 077e8: v_add3_u32 v20, v20, v73, 0x7fff
    dd 0xd655002e, 0x03fe952e, 0x00007fff    ; 077f4: v_add3_u32 v46, v46, v74, 0x7fff
    dd 0xd655002a, 0x03fe972a, 0x00007fff    ; 07800: v_add3_u32 v42, v42, v75, 0x7fff
    dd 0xd655002b, 0x03fe992b, 0x00007fff    ; 0780c: v_add3_u32 v43, v43, v76, 0x7fff
    dd 0xd655002f, 0x03fe9b2f, 0x00007fff    ; 07818: v_add3_u32 v47, v47, v77, 0x7fff
    dd 0xd655001e, 0x03fe9d1e, 0x00007fff    ; 07824: v_add3_u32 v30, v30, v78, 0x7fff
    dd 0xd6550015, 0x03fe9f15, 0x00007fff    ; 07830: v_add3_u32 v21, v21, v79, 0x7fff
    dd 0xd655000a, 0x03fea10a, 0x00007fff    ; 0783c: v_add3_u32 v10, v10, v80, 0x7fff
    dd 0xd6550016, 0x03fea316, 0x00007fff    ; 07848: v_add3_u32 v22, v22, v81, 0x7fff
    dd 0xd6550026, 0x03fea526, 0x00007fff    ; 07854: v_add3_u32 v38, v38, v82, 0x7fff
    dd 0xd6550028, 0x03fea728, 0x00007fff    ; 07860: v_add3_u32 v40, v40, v83, 0x7fff
    dd 0xd6550029, 0x03fea929, 0x00007fff    ; 0786c: v_add3_u32 v41, v41, v84, 0x7fff
    dd 0xd6550027, 0x03feab27, 0x00007fff    ; 07878: v_add3_u32 v39, v39, v85, 0x7fff
    dd 0xd6550031, 0x03fead0c, 0x00007fff    ; 07884: v_add3_u32 v49, v12, v86, 0x7fff
    dd 0xd6550033, 0x03feaf0d, 0x00007fff    ; 07890: v_add3_u32 v51, v13, v87, 0x7fff
    dd 0xc92a2510, 0x0c0c2290    ; 0789c: v_dual_add_f32 v12, v16, v18 :: v_dual_lshrrev_b32 v13, 16, v17
    dd 0x32201690    ; 078a4: v_lshrrev_b32_e32 v16, 16, v11
    dd 0x32162690    ; 078a8: v_lshrrev_b32_e32 v11, 16, v19
    dd 0x32223690    ; 078ac: v_lshrrev_b32_e32 v17, 16, v27
    dd 0xcf555090, 0x001f0090, 0x13002212    ; 078b0: v_dual_lshrrev_b32 v18, 16, v31 :: v_dual_lshrrev_b32 v19, 16, v34
    dd 0x32364890    ; 078bc: v_lshrrev_b32_e32 v27, 16, v36
    dd 0xcf555090, 0x002c0090, 0x22000e1f    ; 078c0: v_dual_lshrrev_b32 v31, 16, v44 :: v_dual_lshrrev_b32 v34, 16, v14
    dd 0xcf555090, 0x00140090, 0x24002e14    ; 078cc: v_dual_lshrrev_b32 v20, 16, v20 :: v_dual_lshrrev_b32 v36, 16, v46
    dd 0x32545490    ; 078d8: v_lshrrev_b32_e32 v42, 16, v42
    dd 0x32581490    ; 078dc: v_lshrrev_b32_e32 v44, 16, v10
    dd 0x325c2c90    ; 078e0: v_lshrrev_b32_e32 v46, 16, v22
    dd 0xcf555090, 0x00260090, 0x16002826    ; 078e4: v_dual_lshrrev_b32 v38, 16, v38 :: v_dual_lshrrev_b32 v22, 16, v40
    dd 0x0640410c    ; 078f0: v_add_f32_e32 v32, v12, v32
    dd 0xf4102080, 0xf8000048    ; 078f4: s_load_b64 s[2:3], s[0:1], 0x48 nv
    dd 0xd657000a, 0x0445ff1d, 0xffff0000    ; 078fc: v_and_or_b32 v10, v29, 0xffff0000, v17
    dd 0xd657000b, 0x042dff17, 0xffff0000    ; 07908: v_and_or_b32 v11, v23, 0xffff0000, v11
    dd 0xd657000c, 0x0441ff0f, 0xffff0000    ; 07914: v_and_or_b32 v12, v15, 0xffff0000, v16
    dd 0xd657000d, 0x0435ff19, 0xffff0000    ; 07920: v_and_or_b32 v13, v25, 0xffff0000, v13
    dd 0xd657000e, 0x047dff2d, 0xffff0000    ; 0792c: v_and_or_b32 v14, v45, 0xffff0000, v31
    dd 0xd657000f, 0x046dff30, 0xffff0000    ; 07938: v_and_or_b32 v15, v48, 0xffff0000, v27
    dd 0xd6570010, 0x044dff25, 0xffff0000    ; 07944: v_and_or_b32 v16, v37, 0xffff0000, v19
    dd 0xd6570011, 0x0449ff23, 0xffff0000    ; 07950: v_and_or_b32 v17, v35, 0xffff0000, v18
    dd 0xd6570012, 0x04a9ff2b, 0xffff0000    ; 0795c: v_and_or_b32 v18, v43, 0xffff0000, v42
    dd 0xd6570013, 0x0491ff2f, 0xffff0000    ; 07968: v_and_or_b32 v19, v47, 0xffff0000, v36
    dd 0xd6570014, 0x0451ff1e, 0xffff0000    ; 07974: v_and_or_b32 v20, v30, 0xffff0000, v20
    dd 0xd6570015, 0x0489ff15, 0xffff0000    ; 07980: v_and_or_b32 v21, v21, 0xffff0000, v34
    dd 0xd6570016, 0x0459ff29, 0xffff0000    ; 0798c: v_and_or_b32 v22, v41, 0xffff0000, v22
    dd 0xbf88ef9f    ; 07998: s_wait_alu depctr_va_vdst(14)
    dd 0xd834006c, 0x0000181c    ; 0799c: ds_store_b32 v28, v24 offset:108
    dd 0xd6570017, 0x0499ff27, 0xffff0000    ; 079a4: v_and_or_b32 v23, v39, 0xffff0000, v38
    dd 0xbf88ff83    ; 079b0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6570018, 0x04b9ff31, 0xffff0000    ; 079b4: v_and_or_b32 v24, v49, 0xffff0000, v46
    dd 0xd6570019, 0x04b1ff33, 0xffff0000    ; 079c0: v_and_or_b32 v25, v51, 0xffff0000, v44
    dd 0x06364320    ; 079cc: v_add_f32_e32 v27, v32, v33
    dd 0xbfc70000    ; 079d0: s_wait_kmcnt 0x0
    dd 0xbf108002    ; 079d4: s_cmp_eq_u64 s[2:3], 0
    dd 0xbf870091    ; 079d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0636651b    ; 079dc: v_add_f32_e32 v27, v27, v50
    dd 0x0636691b    ; 079e0: v_add_f32_e32 v27, v27, v52
    dd 0xbf870001    ; 079e4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x0636791b    ; 079e8: v_add_f32_e32 v27, v27, v60
    dd 0xbf880f9f    ; 079ec: s_wait_alu depctr_va_vdst(0)
    dd 0xd834006c, 0x00001b1a    ; 079f0: ds_store_b32 v26, v27 offset:108
    dd 0xdb7c2400, 0x00001601    ; 079f8: ds_store_b128 v1, v[22:25] offset:9216
    dd 0xdb7c2800, 0x00001201    ; 07a00: ds_store_b128 v1, v[18:21] offset:10240
    dd 0xdb7c2c00, 0x00000e01    ; 07a08: ds_store_b128 v1, v[14:17] offset:11264
    dd 0xdb7c3000, 0x00000a01    ; 07a10: ds_store_b128 v1, v[10:13] offset:12288
    dd 0xbfa20014    ; 07a18: s_cbranch_scc1 20
    dd 0xa9824c02    ; 07a1c: s_add_nc_u64 s[2:3], s[2:3], s[76:77]
    dd 0x84048144    ; 07a20: s_lshl_b32 s4, s68, 1
    dd 0xbe850080    ; 07a24: s_mov_b32 s5, 0
    dd 0xbf8704a9    ; 07a28: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xa9820402    ; 07a2c: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xbec90005    ; 07a30: s_mov_b32 s73, s5
    dd 0xa9824802    ; 07a34: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0xbf850003    ; 07a38: s_clause 0x3
    dd 0xee074002, 0x0b000000, 0x00000044    ; 07a3c: global_store_b128 v68, v[22:25], s[2:3]
    dd 0xee074002, 0x09000000, 0x00280044    ; 07a48: global_store_b128 v68, v[18:21], s[2:3] offset:10240
    dd 0xee074002, 0x07000000, 0x00500044    ; 07a54: global_store_b128 v68, v[14:17], s[2:3] offset:20480
    dd 0xee074002, 0x05000000, 0x00780044    ; 07a60: global_store_b128 v68, v[10:13], s[2:3] offset:30720
    dd 0xbfc50000    ; 07a6c: s_wait_xcnt 0x0
    dd 0x8b027e51    ; 07a70: s_and_b32 s2, s81, exec_lo
    dd 0xbfa10010    ; 07a74: s_cbranch_scc0 16
    dd 0xf4102080, 0xf8000080    ; 07a78: s_load_b64 s[2:3], s[0:1], 0x80 nv
    dd 0xaa84ff4a, 0x00002800    ; 07a80: s_mul_u64 s[4:5], s[74:75], 0x2800
    dd 0x84068144    ; 07a88: s_lshl_b32 s6, s68, 1
    dd 0xbe870080    ; 07a8c: s_mov_b32 s7, 0
    dd 0xbf8704b9    ; 07a90: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xbec90007    ; 07a94: s_mov_b32 s73, s7
    dd 0xbfc70000    ; 07a98: s_wait_kmcnt 0x0
    dd 0xa9820402    ; 07a9c: s_add_nc_u64 s[2:3], s[2:3], s[4:5]
    dd 0xa9820602    ; 07aa0: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf870009    ; 07aa4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9824802    ; 07aa8: s_add_nc_u64 s[2:3], s[2:3], s[72:73]
    dd 0xee074002, 0x03000000, 0x00000044    ; 07aac: global_store_b128 v68, v[6:9], s[2:3]
    dd 0xbfc50000    ; 07ab8: s_wait_xcnt 0x0
    dd 0x8c025150    ; 07abc: s_or_b32 s2, s80, s81
    dd 0xbf870009    ; 07ac0: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e02    ; 07ac4: s_and_b32 s2, s2, exec_lo
    dd 0xbfa107f1    ; 07ac8: s_cbranch_scc0 2033
    dd 0xbfc60000    ; 07acc: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 07ad0: s_barrier_signal -1
    dd 0xbfc00000    ; 07ad4: s_wait_loadcnt 0x0
    dd 0xbf88ff83    ; 07ad8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x3634009f    ; 07adc: v_and_b32_e32 v26, 31, v0
    dd 0x7c9800ff, 0x00000100    ; 07ae0: v_cmp_gt_u32_e32 vcc_lo, 0x100, v0
    dd 0xbf870002    ; 07ae8: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd44c0002, 0x02023488    ; 07aec: v_cmp_gt_u32_e64 s2, 8, v26
    dd 0x8b03026a    ; 07af4: s_and_b32 s3, vcc_lo, s2
    dd 0xbf94ffff    ; 07af8: s_barrier_wait 0xffff
    dd 0xbe822003    ; 07afc: s_and_saveexec_b32 s2, s3
    dd 0xbfa50071    ; 07b00: s_cbranch_execz 113
    dd 0x360200ff, 0x000000e0    ; 07b04: v_and_b32_e32 v1, 0xe0, v0
    dd 0xcf452082, 0x001a009f, 0x0a54001b    ; 07b0c: v_dual_lshlrev_b32 v27, 2, v26 :: v_dual_bitop2_b32 v10, 31, v0 bitop3:0x54
    dd 0xbf870112    ; 07b18: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0x161602a4    ; 07b1c: v_mul_u32_u24_e32 v11, 36, v1
    dd 0xd60b000a, 0x046d490a    ; 07b20: v_mad_u32_u24 v10, v10, 36, v27
    dd 0xbf870002    ; 07b28: s_delay_alu instid0(VALU_DEP_2)
    dd 0x3850171b    ; 07b2c: v_or_b32_e32 v40, v27, v11
    dd 0xbf881f9f    ; 07b30: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d80000, 0x2a00000a    ; 07b34: ds_load_b32 v42, v10
    dd 0xbf880f83    ; 07b3c: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xd8dc0900, 0x0a000028    ; 07b40: ds_load_2addr_b32 v[10:11], v40 offset1:9
    dd 0xd8dc1b12, 0x0c000028    ; 07b48: ds_load_2addr_b32 v[12:13], v40 offset0:18 offset1:27
    dd 0xd8dc2d24, 0x0e000028    ; 07b50: ds_load_2addr_b32 v[14:15], v40 offset0:36 offset1:45
    dd 0xd8dc3f36, 0x10000028    ; 07b58: ds_load_2addr_b32 v[16:17], v40 offset0:54 offset1:63
    dd 0xd8dc5148, 0x12000028    ; 07b60: ds_load_2addr_b32 v[18:19], v40 offset0:72 offset1:81
    dd 0xd8dc635a, 0x14000028    ; 07b68: ds_load_2addr_b32 v[20:21], v40 offset0:90 offset1:99
    dd 0xd8dc756c, 0x16000028    ; 07b70: ds_load_2addr_b32 v[22:23], v40 offset0:108 offset1:117
    dd 0xd8dc877e, 0x18000028    ; 07b78: ds_load_2addr_b32 v[24:25], v40 offset0:126 offset1:135
    dd 0xd8dc9990, 0x1c000028    ; 07b80: ds_load_2addr_b32 v[28:29], v40 offset0:144 offset1:153
    dd 0xd8dcaba2, 0x1e000028    ; 07b88: ds_load_2addr_b32 v[30:31], v40 offset0:162 offset1:171
    dd 0xd8dcbdb4, 0x20000028    ; 07b90: ds_load_2addr_b32 v[32:33], v40 offset0:180 offset1:189
    dd 0xd8dccfc6, 0x22000028    ; 07b98: ds_load_2addr_b32 v[34:35], v40 offset0:198 offset1:207
    dd 0xd8dce1d8, 0x24000028    ; 07ba0: ds_load_2addr_b32 v[36:37], v40 offset0:216 offset1:225
    dd 0xd8dcf3ea, 0x26000028    ; 07ba8: ds_load_2addr_b32 v[38:39], v40 offset0:234 offset1:243
    dd 0xd8d80438, 0x2b000028    ; 07bb0: ds_load_b32 v43, v40 offset:1080
    dd 0xbf88ff83    ; 07bb8: s_wait_alu depctr_vm_vsrc(0)
    dd 0x4a5050ff, 0x00000200    ; 07bbc: v_add_nc_u32_e32 v40, 0x200, v40
    dd 0xbf880f9f    ; 07bc4: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc857c, 0x28000028    ; 07bc8: ds_load_2addr_b32 v[40:41], v40 offset0:124 offset1:133
    dd 0xbfc6000f    ; 07bd0: s_wait_dscnt 0xf
    dd 0xc9081480, 0x0a0a1680    ; 07bd4: v_dual_add_f32 v10, 0, v10 :: v_dual_add_f32 v11, 0, v11
    dd 0xd6550001, 0x03fe3701, 0x00013c80    ; 07bdc: v_add3_u32 v1, v1, v27, 0x13c80
    dd 0xbfc6000e    ; 07be8: s_wait_dscnt 0xe
    dd 0xbf8700a2    ; 07bec: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908190a, 0x0a0a1b0b    ; 07bf0: v_dual_add_f32 v10, v10, v12 :: v_dual_add_f32 v11, v11, v13
    dd 0xbfc6000d    ; 07bf8: s_wait_dscnt 0xd
    dd 0xc9081d0a, 0x0a0a1f0b    ; 07bfc: v_dual_add_f32 v10, v10, v14 :: v_dual_add_f32 v11, v11, v15
    dd 0xbfc6000c    ; 07c04: s_wait_dscnt 0xc
    dd 0xbf8700a1    ; 07c08: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908210a, 0x0a0a230b    ; 07c0c: v_dual_add_f32 v10, v10, v16 :: v_dual_add_f32 v11, v11, v17
    dd 0xbfc6000b    ; 07c14: s_wait_dscnt 0xb
    dd 0xc908250a, 0x0a0a270b    ; 07c18: v_dual_add_f32 v10, v10, v18 :: v_dual_add_f32 v11, v11, v19
    dd 0xbfc6000a    ; 07c20: s_wait_dscnt 0xa
    dd 0xbf8700a1    ; 07c24: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908290a, 0x0a0a2b0b    ; 07c28: v_dual_add_f32 v10, v10, v20 :: v_dual_add_f32 v11, v11, v21
    dd 0xbfc60009    ; 07c30: s_wait_dscnt 0x9
    dd 0xc9082d0a, 0x0a0a2f0b    ; 07c34: v_dual_add_f32 v10, v10, v22 :: v_dual_add_f32 v11, v11, v23
    dd 0xbfc60008    ; 07c3c: s_wait_dscnt 0x8
    dd 0xbf8700a1    ; 07c40: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908310a, 0x0a0a330b    ; 07c44: v_dual_add_f32 v10, v10, v24 :: v_dual_add_f32 v11, v11, v25
    dd 0xbfc60007    ; 07c4c: s_wait_dscnt 0x7
    dd 0xc908390a, 0x0a0a3b0b    ; 07c50: v_dual_add_f32 v10, v10, v28 :: v_dual_add_f32 v11, v11, v29
    dd 0xbfc60006    ; 07c58: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 07c5c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9083d0a, 0x0a0a3f0b    ; 07c60: v_dual_add_f32 v10, v10, v30 :: v_dual_add_f32 v11, v11, v31
    dd 0xbfc60005    ; 07c68: s_wait_dscnt 0x5
    dd 0xc908410a, 0x0a0a430b    ; 07c6c: v_dual_add_f32 v10, v10, v32 :: v_dual_add_f32 v11, v11, v33
    dd 0xbfc60004    ; 07c74: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 07c78: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc908450a, 0x0a0a470b    ; 07c7c: v_dual_add_f32 v10, v10, v34 :: v_dual_add_f32 v11, v11, v35
    dd 0xbfc60003    ; 07c84: s_wait_dscnt 0x3
    dd 0xc908490a, 0x0a0a4b0b    ; 07c88: v_dual_add_f32 v10, v10, v36 :: v_dual_add_f32 v11, v11, v37
    dd 0xbfc60002    ; 07c90: s_wait_dscnt 0x2
    dd 0xbf8700a1    ; 07c94: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xc9084d0a, 0x0a0a4f0b    ; 07c98: v_dual_add_f32 v10, v10, v38 :: v_dual_add_f32 v11, v11, v39
    dd 0xbfc60000    ; 07ca0: s_wait_dscnt 0x0
    dd 0xc908510a, 0x0a0a530b    ; 07ca4: v_dual_add_f32 v10, v10, v40 :: v_dual_add_f32 v11, v11, v41
    dd 0xbf870091    ; 07cac: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xc908570a, 0x0a0a550b    ; 07cb0: v_dual_add_f32 v10, v10, v43 :: v_dual_add_f32 v11, v11, v42
    dd 0x0614170a    ; 07cb8: v_add_f32_e32 v10, v10, v11
    dd 0xbf880f9f    ; 07cbc: s_wait_alu depctr_va_vdst(0)
    dd 0xd8340000, 0x00000a01    ; 07cc0: ds_store_b32 v1, v10
    dd 0x8c7e027e    ; 07cc8: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870009    ; 07ccc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8b027e50    ; 07cd0: s_and_b32 s2, s80, exec_lo
    dd 0xbfa10284    ; 07cd4: s_cbranch_scc0 644
    dd 0x7e080500    ; 07cd8: v_readfirstlane_b32 s4, v0
    dd 0xbe880088    ; 07cdc: s_mov_b32 s8, 8
    dd 0xbf88ff83    ; 07ce0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf552084, 0x001a008f, 0x0140000a    ; 07ce4: v_dual_lshrrev_b32 v10, 4, v26 :: v_dual_bitop2_b32 v1, 15, v0 bitop3:0x40
    dd 0x36160083    ; 07cf0: v_and_b32_e32 v11, 3, v0
    dd 0x85058504    ; 07cf4: s_lshr_b32 s5, s4, 5
    dd 0xbf8700a9    ; 07cf8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x84068805    ; 07cfc: s_lshl_b32 s6, s5, 8
    dd 0x9602ff05, 0x00001200    ; 07d00: s_mul_i32 s2, s5, 0x1200
    dd 0x161616ff, 0x00001020    ; 07d08: v_mul_u32_u24_e32 v11, 0x1020, v11
    dd 0x8b03ff06, 0x00000100    ; 07d10: s_and_b32 s3, s6, 0x100
    dd 0x7c941480    ; 07d18: v_cmp_eq_u32_e32 vcc_lo, 0, v10
    dd 0xbf08ff04, 0x0000007f    ; 07d1c: s_cmp_gt_u32 s4, 0x7f
    dd 0xbfa201c0    ; 07d24: s_cbranch_scc1 448
    dd 0xbfcb0003    ; 07d28: s_wait_tensorcnt 0x3
    dd 0xbe900090    ; 07d2c: s_mov_b32 s16, 16
    dd 0xbe940081    ; 07d30: s_mov_b32 s20, 1
    dd 0x84068106    ; 07d34: s_lshl_b32 s6, s6, 1
    dd 0x8115ff02, 0x00006480    ; 07d38: s_add_co_i32 s21, s2, 0x6480
    dd 0x8122ff02, 0x0000f480    ; 07d40: s_add_co_i32 s34, s2, 0xf480
    dd 0x36180090    ; 07d48: v_and_b32_e32 v12, 16, v0
    dd 0x85048604    ; 07d4c: s_lshr_b32 s4, s4, 6
    dd 0xd646000d, 0x042d1405    ; 07d50: v_lshl_add_u32 v13, s5, 10, v11
    dd 0xbe990080    ; 07d58: s_mov_b32 s25, 0
    dd 0x301c0087    ; 07d5c: v_lshlrev_b32_e32 v14, 7, v0
    dd 0xb8051400    ; 07d60: s_mulk_i32 s5, 0x1400
    dd 0xd60b001b, 0x0009ff01, 0x00000090    ; 07d64: v_mad_u32_u24 v27, v1, 0x90, s2
    dd 0xb8041400    ; 07d70: s_mulk_i32 s4, 0x1400
    dd 0x30181881    ; 07d74: v_lshlrev_b32_e32 v12, 1, v12
    dd 0x81054405    ; 07d78: s_add_co_i32 s5, s5, s68
    dd 0x361c1cff, 0x00000200    ; 07d7c: v_and_b32_e32 v14, 0x200, v14
    dd 0x81044404    ; 07d84: s_add_co_i32 s4, s4, s68
    dd 0xd646003c, 0x046d0b0a    ; 07d88: v_lshl_add_u32 v60, v10, 5, v27
    dd 0x871aff05, 0x000a0000    ; 07d90: s_lshl1_add_u32 s26, s5, 0xa0000
    dd 0xd655003d, 0x04300d0b    ; 07d98: v_add3_u32 v61, v11, s6, v12
    dd 0x8c040304    ; 07da0: s_or_b32 s4, s4, s3
    dd 0xd655003e, 0x04321d0d    ; 07da4: v_add3_u32 v62, v13, v14, v12
    dd 0xbf880f9f    ; 07dac: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6490, 0x0e00003c    ; 07db0: ds_load_b128 v[14:17], v60 offset:25744
    dd 0xdbfc6480, 0x0a00003c    ; 07db8: ds_load_b128 v[10:13], v60 offset:25728
    dd 0xdbfc2400, 0x1c00003d    ; 07dc0: ds_load_b128 v[28:31], v61 offset:9216
    dd 0xdbfc2410, 0x2000003d    ; 07dc8: ds_load_b128 v[32:35], v61 offset:9232
    dd 0xdbfc2400, 0x2400003e    ; 07dd0: ds_load_b128 v[36:39], v62 offset:9216
    dd 0xdbfc2410, 0x2800003e    ; 07dd8: ds_load_b128 v[40:43], v62 offset:9232
    dd 0xdbfcf480, 0x2c00003c    ; 07de0: ds_load_b128 v[44:47], v60 offset:62592
    dd 0xdbfcf490, 0x3000003c    ; 07de8: ds_load_b128 v[48:51], v60 offset:62608
    dd 0xdbfc2450, 0x3800003d    ; 07df0: ds_load_b128 v[56:59], v61 offset:9296
    dd 0xdbfc2440, 0x3400003d    ; 07df8: ds_load_b128 v[52:55], v61 offset:9280
    dd 0xdbfc64d0, 0x4a00003c    ; 07e00: ds_load_b128 v[74:77], v60 offset:25808
    dd 0xdbfc64c0, 0x4600003c    ; 07e08: ds_load_b128 v[70:73], v60 offset:25792
    dd 0xdbfcf4d0, 0x5200003c    ; 07e10: ds_load_b128 v[82:85], v60 offset:62672
    dd 0xdbfcf4c0, 0x4e00003c    ; 07e18: ds_load_b128 v[78:81], v60 offset:62656
    dd 0xdbfc2450, 0x5a00003e    ; 07e20: ds_load_b128 v[90:93], v62 offset:9296
    dd 0xdbfc2440, 0x5600003e    ; 07e28: ds_load_b128 v[86:89], v62 offset:9280
    dd 0x84188104    ; 07e30: s_lshl_b32 s24, s4, 1
    dd 0xbe9b0019    ; 07e34: s_mov_b32 s27, s25
    dd 0xbfc6000c    ; 07e38: s_wait_dscnt 0xc
    dd 0xcc620012, 0x1a02151c    ; 07e3c: v_wmma_f32_16x16x32_bf16 v[18:25], v[28:35], v[10:17], 0
    dd 0xbfc60008    ; 07e44: s_wait_dscnt 0x8
    dd 0xcc62000a, 0x1a025924    ; 07e48: v_wmma_f32_16x16x32_bf16 v[10:17], v[36:43], v[44:51], 0
    dd 0xbfc60004    ; 07e50: s_wait_dscnt 0x4
    dd 0xbf870326    ; 07e54: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620012, 0x1c4a8d34    ; 07e58: v_wmma_f32_16x16x32_bf16 v[18:25], v[52:59], v[70:77], v[18:25]
    dd 0xbfc60000    ; 07e60: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2a9d56    ; 07e64: v_wmma_f32_16x16x32_bf16 v[10:17], v[86:93], v[78:85], v[10:17]
    dd 0xa99cff46, 0x00000100    ; 07e6c: s_add_nc_u64 s[28:29], s[70:71], 0x100
    dd 0xbfc60000    ; 07e74: s_wait_dscnt 0x0
    dd 0xbe9200ff, 0x00010000    ; 07e78: s_mov_b32 s18, 0x10000
    dd 0xbe9100ff, 0x0000a000    ; 07e80: s_mov_b32 s17, 0xa000
    dd 0xbe8e00ff, 0x00100000    ; 07e88: s_mov_b32 s14, 0x100000
    dd 0xbe8d00ff, 0x00800000    ; 07e90: s_mov_b32 s13, 0x800000
    dd 0xbe930019    ; 07e98: s_mov_b32 s19, s25
    dd 0xbe8c00ff, 0x07100000    ; 07e9c: s_mov_b32 s12, 0x7100000
    dd 0xbe8b0019    ; 07ea4: s_mov_b32 s11, s25
    dd 0xbe8600ff, 0x00080000    ; 07ea8: s_mov_b32 s6, 0x80000
    dd 0xbe8f000d    ; 07eb0: s_mov_b32 s15, s13
    dd 0xa99e1a46    ; 07eb4: s_add_nc_u64 s[30:31], s[70:71], s[26:27]
    dd 0xbe84000c    ; 07eb8: s_mov_b32 s4, s12
    dd 0xa996181c    ; 07ebc: s_add_nc_u64 s[22:23], s[28:29], s[24:25]
    dd 0xbe85000d    ; 07ec0: s_mov_b32 s5, s13
    dd 0x8b03ff17, 0x01ffffff    ; 07ec4: s_and_b32 s3, s23, 0x1ffffff
    dd 0xbe87000d    ; 07ecc: s_mov_b32 s7, s13
    dd 0x8c17ff03, 0x80000000    ; 07ed0: s_or_b32 s23, s3, 0x80000000
    dd 0xbe890011    ; 07ed8: s_mov_b32 s9, s17
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 07edc: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 07ee8: v_nop
    dd 0xa9961a1c    ; 07eec: s_add_nc_u64 s[22:23], s[28:29], s[26:27]
    dd 0xbe8a0012    ; 07ef0: s_mov_b32 s10, s18
    dd 0x8b03ff17, 0x01ffffff    ; 07ef4: s_and_b32 s3, s23, 0x1ffffff
    dd 0xbe950022    ; 07efc: s_mov_b32 s21, s34
    dd 0x8c17ff03, 0x80000000    ; 07f00: s_or_b32 s23, s3, 0x80000000
    dd 0xbfcb000a    ; 07f08: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 07f0c: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 07f18: v_nop
    dd 0x8115ff02, 0x0000f900    ; 07f1c: s_add_co_i32 s21, s2, 0xf900
    dd 0xa996ff1e, 0x00000300    ; 07f24: s_add_nc_u64 s[22:23], s[30:31], 0x300
    dd 0xbf870499    ; 07f2c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff17, 0x01ffffff    ; 07f30: s_and_b32 s3, s23, 0x1ffffff
    dd 0x8c17ff03, 0x80000000    ; 07f38: s_or_b32 s23, s3, 0x80000000
    dd 0xbfcb000a    ; 07f40: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 07f44: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 07f50: v_nop
    dd 0xbfcb0003    ; 07f54: s_wait_tensorcnt 0x3
    dd 0xbf883f9f    ; 07f58: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc6d90, 0x2000003c    ; 07f5c: ds_load_b128 v[32:35], v60 offset:28048
    dd 0xbf882f9f    ; 07f64: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfc2480, 0x2400003d    ; 07f68: ds_load_b128 v[36:39], v61 offset:9344
    dd 0xdbfc2490, 0x2800003d    ; 07f70: ds_load_b128 v[40:43], v61 offset:9360
    dd 0xdbfc6d80, 0x1c00003c    ; 07f78: ds_load_b128 v[28:31], v60 offset:28032
    dd 0xdbfcfd80, 0x2c00003c    ; 07f80: ds_load_b128 v[44:47], v60 offset:64896
    dd 0xdbfcfd90, 0x3000003c    ; 07f88: ds_load_b128 v[48:51], v60 offset:64912
    dd 0xbf881f9f    ; 07f90: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2490, 0x3800003e    ; 07f94: ds_load_b128 v[56:59], v62 offset:9360
    dd 0xdbfc2480, 0x3400003e    ; 07f9c: ds_load_b128 v[52:55], v62 offset:9344
    dd 0xdbfc24d0, 0x4a00003d    ; 07fa4: ds_load_b128 v[74:77], v61 offset:9424
    dd 0xdbfc24c0, 0x4600003d    ; 07fac: ds_load_b128 v[70:73], v61 offset:9408
    dd 0xbf880f9f    ; 07fb4: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x4e00003c    ; 07fb8: ds_load_b128 v[78:81], v60 offset:28096
    dd 0xdbfc6dd0, 0x5200003c    ; 07fc0: ds_load_b128 v[82:85], v60 offset:28112
    dd 0xdbfc24d0, 0x5a00003e    ; 07fc8: ds_load_b128 v[90:93], v62 offset:9424
    dd 0xdbfc24c0, 0x5600003e    ; 07fd0: ds_load_b128 v[86:89], v62 offset:9408
    dd 0xdbfcfdd0, 0x6200003c    ; 07fd8: ds_load_b128 v[98:101], v60 offset:64976
    dd 0xdbfcfdc0, 0x5e00003c    ; 07fe0: ds_load_b128 v[94:97], v60 offset:64960
    dd 0xbfc6000c    ; 07fe8: s_wait_dscnt 0xc
    dd 0xcc620012, 0x1c4a3924    ; 07fec: v_wmma_f32_16x16x32_bf16 v[18:25], v[36:43], v[28:35], v[18:25]
    dd 0xbfc60008    ; 07ff4: s_wait_dscnt 0x8
    dd 0xcc62000a, 0x1c2a5934    ; 07ff8: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[44:51], v[10:17]
    dd 0xbfc60004    ; 08000: s_wait_dscnt 0x4
    dd 0xbf870326    ; 08004: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620012, 0x1c4a9d46    ; 08008: v_wmma_f32_16x16x32_bf16 v[18:25], v[70:77], v[78:85], v[18:25]
    dd 0xbfc60000    ; 08010: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2abd56    ; 08014: v_wmma_f32_16x16x32_bf16 v[10:17], v[86:93], v[94:101], v[10:17]
    dd 0x8115ff02, 0x00006d80    ; 0801c: s_add_co_i32 s21, s2, 0x6d80
    dd 0xa99cff46, 0x00000180    ; 08024: s_add_nc_u64 s[28:29], s[70:71], 0x180
    dd 0xbfc60000    ; 0802c: s_wait_dscnt 0x0
    dd 0xa996181c    ; 08030: s_add_nc_u64 s[22:23], s[28:29], s[24:25]
    dd 0xbf870499    ; 08034: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff17, 0x01ffffff    ; 08038: s_and_b32 s3, s23, 0x1ffffff
    dd 0x8c17ff03, 0x80000000    ; 08040: s_or_b32 s23, s3, 0x80000000
    dd 0xbf8704b9    ; 08048: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c0c14    ; 0804c: tensor_load_to_lds s[20:23], s[12:19] th:TH_LOAD_NT
    dd 0x7e000000    ; 08058: v_nop
    dd 0x8115ff02, 0x0000fd80    ; 0805c: s_add_co_i32 s21, s2, 0xfd80
    dd 0xa9961a1c    ; 08064: s_add_nc_u64 s[22:23], s[28:29], s[26:27]
    dd 0x8b03ff17, 0x01ffffff    ; 08068: s_and_b32 s3, s23, 0x1ffffff
    dd 0xbf8704d9    ; 08070: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_4) | instid1(SALU_CYCLE_1)
    dd 0x8c17ff03, 0x80000000    ; 08074: s_or_b32 s23, s3, 0x80000000
    dd 0xbfcb000a    ; 0807c: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 08080: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 0808c: v_nop
    dd 0x8115ff02, 0x00010200    ; 08090: s_add_co_i32 s21, s2, 0x10200
    dd 0xa996ff1e, 0x00000380    ; 08098: s_add_nc_u64 s[22:23], s[30:31], 0x380
    dd 0x8b02ff17, 0x01ffffff    ; 080a0: s_and_b32 s2, s23, 0x1ffffff
    dd 0xbf870009    ; 080a8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c17ff02, 0x80000000    ; 080ac: s_or_b32 s23, s2, 0x80000000
    dd 0xbfcb000a    ; 080b4: s_wait_tensorcnt 0xa
    dd 0xd0710001, 0x7c100000, 0x7c7c0414    ; 080b8: tensor_load_to_lds s[20:23], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 080c4: v_nop
    dd 0xbfcb0003    ; 080c8: s_wait_tensorcnt 0x3
    dd 0xbf883f9f    ; 080cc: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc6490, 0x2000003c    ; 080d0: ds_load_b128 v[32:35], v60 offset:25744
    dd 0xdbfc2500, 0x2400003d    ; 080d8: ds_load_b128 v[36:39], v61 offset:9472
    dd 0xdbfc2510, 0x2800003d    ; 080e0: ds_load_b128 v[40:43], v61 offset:9488
    dd 0xdbfc6480, 0x1c00003c    ; 080e8: ds_load_b128 v[28:31], v60 offset:25728
    dd 0xbf882f9f    ; 080f0: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfcf480, 0x2c00003c    ; 080f4: ds_load_b128 v[44:47], v60 offset:62592
    dd 0xdbfcf490, 0x3000003c    ; 080fc: ds_load_b128 v[48:51], v60 offset:62608
    dd 0xdbfc2510, 0x3800003e    ; 08104: ds_load_b128 v[56:59], v62 offset:9488
    dd 0xdbfc2500, 0x3400003e    ; 0810c: ds_load_b128 v[52:55], v62 offset:9472
    dd 0xbf881f9f    ; 08114: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc2550, 0x4a00003d    ; 08118: ds_load_b128 v[74:77], v61 offset:9552
    dd 0xdbfc2540, 0x4600003d    ; 08120: ds_load_b128 v[70:73], v61 offset:9536
    dd 0xdbfc64c0, 0x4e00003c    ; 08128: ds_load_b128 v[78:81], v60 offset:25792
    dd 0xdbfc64d0, 0x5200003c    ; 08130: ds_load_b128 v[82:85], v60 offset:25808
    dd 0xbf880f9f    ; 08138: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2550, 0x5a00003e    ; 0813c: ds_load_b128 v[90:93], v62 offset:9552
    dd 0xdbfc2540, 0x5600003e    ; 08144: ds_load_b128 v[86:89], v62 offset:9536
    dd 0xdbfcf4d0, 0x6200003c    ; 0814c: ds_load_b128 v[98:101], v60 offset:62672
    dd 0xdbfcf4c0, 0x5e00003c    ; 08154: ds_load_b128 v[94:97], v60 offset:62656
    dd 0xbfc6000c    ; 0815c: s_wait_dscnt 0xc
    dd 0xcc620012, 0x1c4a3924    ; 08160: v_wmma_f32_16x16x32_bf16 v[18:25], v[36:43], v[28:35], v[18:25]
    dd 0xbfc60008    ; 08168: s_wait_dscnt 0x8
    dd 0xcc62000a, 0x1c2a5934    ; 0816c: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[44:51], v[10:17]
    dd 0xbfc60004    ; 08174: s_wait_dscnt 0x4
    dd 0xbf870326    ; 08178: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620012, 0x1c4a9d46    ; 0817c: v_wmma_f32_16x16x32_bf16 v[18:25], v[70:77], v[78:85], v[18:25]
    dd 0xbfc60000    ; 08184: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2abd56    ; 08188: v_wmma_f32_16x16x32_bf16 v[10:17], v[86:93], v[94:101], v[10:17]
    dd 0xbfcb0000    ; 08190: s_wait_tensorcnt 0x0
    dd 0xbf883f9f    ; 08194: s_wait_alu depctr_va_vdst(3)
    dd 0xdbfc6d90, 0x2000003c    ; 08198: ds_load_b128 v[32:35], v60 offset:28048
    dd 0xdbfc2580, 0x2400003d    ; 081a0: ds_load_b128 v[36:39], v61 offset:9600
    dd 0xdbfc2590, 0x2800003d    ; 081a8: ds_load_b128 v[40:43], v61 offset:9616
    dd 0xdbfc6d80, 0x1c00003c    ; 081b0: ds_load_b128 v[28:31], v60 offset:28032
    dd 0xbf882f9f    ; 081b8: s_wait_alu depctr_va_vdst(2)
    dd 0xdbfcfd80, 0x2c00003c    ; 081bc: ds_load_b128 v[44:47], v60 offset:64896
    dd 0xdbfcfd90, 0x3000003c    ; 081c4: ds_load_b128 v[48:51], v60 offset:64912
    dd 0xdbfc2590, 0x3800003e    ; 081cc: ds_load_b128 v[56:59], v62 offset:9616
    dd 0xdbfc2580, 0x3400003e    ; 081d4: ds_load_b128 v[52:55], v62 offset:9600
    dd 0xbf881f9f    ; 081dc: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc25d0, 0x4a00003d    ; 081e0: ds_load_b128 v[74:77], v61 offset:9680
    dd 0xdbfc25c0, 0x4600003d    ; 081e8: ds_load_b128 v[70:73], v61 offset:9664
    dd 0xdbfc6dc0, 0x4e00003c    ; 081f0: ds_load_b128 v[78:81], v60 offset:28096
    dd 0xdbfc6dd0, 0x5200003c    ; 081f8: ds_load_b128 v[82:85], v60 offset:28112
    dd 0xbf880f9f    ; 08200: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc25d0, 0x5a00003e    ; 08204: ds_load_b128 v[90:93], v62 offset:9680
    dd 0xdbfc25c0, 0x5600003e    ; 0820c: ds_load_b128 v[86:89], v62 offset:9664
    dd 0xdbfcfdd0, 0x6200003c    ; 08214: ds_load_b128 v[98:101], v60 offset:64976
    dd 0xdbfcfdc0, 0x5e00003c    ; 0821c: ds_load_b128 v[94:97], v60 offset:64960
    dd 0xbfc6000c    ; 08224: s_wait_dscnt 0xc
    dd 0xcc620012, 0x1c4a3924    ; 08228: v_wmma_f32_16x16x32_bf16 v[18:25], v[36:43], v[28:35], v[18:25]
    dd 0xbfc60008    ; 08230: s_wait_dscnt 0x8
    dd 0xcc62000a, 0x1c2a5934    ; 08234: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[44:51], v[10:17]
    dd 0xbfc60004    ; 0823c: s_wait_dscnt 0x4
    dd 0xbf870326    ; 08240: s_delay_alu instid0(TRANS32_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_2)
    dd 0xcc620012, 0x1c4a9d46    ; 08244: v_wmma_f32_16x16x32_bf16 v[18:25], v[70:77], v[78:85], v[18:25]
    dd 0xbfc60000    ; 0824c: s_wait_dscnt 0x0
    dd 0xcc62000a, 0x1c2abd56    ; 08250: v_wmma_f32_16x16x32_bf16 v[10:17], v[86:93], v[94:101], v[10:17]
    dd 0xbfc60000    ; 08258: s_wait_dscnt 0x0
    dd 0xbe97206a    ; 0825c: s_and_saveexec_b32 s23, vcc_lo
    dd 0xbfa5006f    ; 08260: s_cbranch_execz 111
    dd 0x7e000000    ; 08264: v_nop
    dd 0x7e000000    ; 08268: v_nop
    dd 0x7e000000    ; 0826c: v_nop
    dd 0x302c0287    ; 08270: v_lshlrev_b32_e32 v22, 7, v1
    dd 0x7c980288    ; 08274: v_cmp_gt_u32_e32 vcc_lo, 8, v1
    dd 0xbf870002    ; 08278: s_delay_alu instid0(VALU_DEP_2)
    dd 0x4c022d1b    ; 0827c: v_sub_nc_u32_e32 v1, v27, v22
    dd 0xd5010016, 0x01a90084    ; 08280: v_cndmask_b32_e64 v22, 4, 0, vcc_lo
    dd 0x022e170a    ; 08288: v_cndmask_b32_e32 v23, v10, v11, vcc_lo
    dd 0xd5010018, 0x01a90285    ; 0828c: v_cndmask_b32_e64 v24, 5, 1, vcc_lo
    dd 0xd5010019, 0x01a90486    ; 08294: v_cndmask_b32_e64 v25, 6, 2, vcc_lo
    dd 0xd501001b, 0x01a90687    ; 0829c: v_cndmask_b32_e64 v27, 7, 3, vcc_lo
    dd 0xd44a0002, 0x02022c81    ; 082a4: v_cmp_eq_u32_e64 s2, 1, v22
    dd 0xd44a0003, 0x02022c82    ; 082ac: v_cmp_eq_u32_e64 s3, 2, v22
    dd 0xd44a0004, 0x02022c83    ; 082b4: v_cmp_eq_u32_e64 s4, 3, v22
    dd 0xd44a0005, 0x02022c85    ; 082bc: v_cmp_eq_u32_e64 s5, 5, v22
    dd 0xd44a0006, 0x02022c86    ; 082c4: v_cmp_eq_u32_e64 s6, 6, v22
    dd 0xd44a0007, 0x02022c87    ; 082cc: v_cmp_eq_u32_e64 s7, 7, v22
    dd 0xd44a0008, 0x02023082    ; 082d4: v_cmp_eq_u32_e64 s8, 2, v24
    dd 0xd44a0009, 0x02023083    ; 082dc: v_cmp_eq_u32_e64 s9, 3, v24
    dd 0xd44a000a, 0x02023084    ; 082e4: v_cmp_eq_u32_e64 s10, 4, v24
    dd 0xd44a000b, 0x02023086    ; 082ec: v_cmp_eq_u32_e64 s11, 6, v24
    dd 0xd44a000c, 0x02023087    ; 082f4: v_cmp_eq_u32_e64 s12, 7, v24
    dd 0xd44a000d, 0x02023281    ; 082fc: v_cmp_eq_u32_e64 s13, 1, v25
    dd 0xd44a000e, 0x02023283    ; 08304: v_cmp_eq_u32_e64 s14, 3, v25
    dd 0xd44a000f, 0x02023284    ; 0830c: v_cmp_eq_u32_e64 s15, 4, v25
    dd 0xd44a0010, 0x02023285    ; 08314: v_cmp_eq_u32_e64 s16, 5, v25
    dd 0xd44a0011, 0x02023287    ; 0831c: v_cmp_eq_u32_e64 s17, 7, v25
    dd 0xd44a0012, 0x02023681    ; 08324: v_cmp_eq_u32_e64 s18, 1, v27
    dd 0xd44a0013, 0x02023682    ; 0832c: v_cmp_eq_u32_e64 s19, 2, v27
    dd 0xd44a0014, 0x02023684    ; 08334: v_cmp_eq_u32_e64 s20, 4, v27
    dd 0xd44a0015, 0x02023685    ; 0833c: v_cmp_eq_u32_e64 s21, 5, v27
    dd 0xd44a0016, 0x02023686    ; 08344: v_cmp_eq_u32_e64 s22, 6, v27
    dd 0xcf24910a, 0x020b0117, 0x17080c16    ; 0834c: v_dual_cndmask_b32 v22, v10, v11, s2 :: v_dual_cndmask_b32 v23, v23, v12, s8
    dd 0xcf24910a, 0x0d0b010a, 0x0a120b18    ; 08358: v_dual_cndmask_b32 v24, v10, v11, s13 :: v_dual_cndmask_b32 v10, v10, v11, s18
    dd 0xbf880f9f    ; 08364: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6480, 0x00001201    ; 08368: ds_store_b128 v1, v[18:21] offset:25728
    dd 0xbf88ff83    ; 08370: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf249116, 0x030c0117, 0x12090d0b    ; 08374: v_dual_cndmask_b32 v11, v22, v12, s3 :: v_dual_cndmask_b32 v18, v23, v13, s9
    dd 0xcf249118, 0x6a0c010a, 0x0a130c13    ; 08380: v_dual_cndmask_b32 v19, v24, v12, vcc_lo :: v_dual_cndmask_b32 v10, v10, v12, s19
    dd 0xbf870112    ; 0838c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910b, 0x040d0112, 0x0c0a0e0b    ; 08390: v_dual_cndmask_b32 v11, v11, v13, s4 :: v_dual_cndmask_b32 v12, v18, v14, s10
    dd 0xcf249113, 0x0e0d010a, 0x0a6a0d12    ; 0839c: v_dual_cndmask_b32 v18, v19, v13, s14 :: v_dual_cndmask_b32 v10, v10, v13, vcc_lo
    dd 0xbf870112    ; 083a8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xca52170e, 0x0b0c190f    ; 083ac: v_dual_cndmask_b32 v11, v14, v11 :: v_dual_cndmask_b32 v12, v15, v12
    dd 0xd501000d, 0x003e1d12    ; 083b4: v_cndmask_b32_e64 v13, v18, v14, s15
    dd 0xbf870112    ; 083bc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910a, 0x140e010b, 0x0b050f0a    ; 083c0: v_dual_cndmask_b32 v10, v10, v14, s20 :: v_dual_cndmask_b32 v11, v11, v15, s5
    dd 0xcf24910c, 0x0b10010d, 0x0d100f0c    ; 083cc: v_dual_cndmask_b32 v12, v12, v16, s11 :: v_dual_cndmask_b32 v13, v13, v15, s16
    dd 0xbf870112    ; 083d8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xcf24910a, 0x150f010b, 0x0e06100a    ; 083dc: v_dual_cndmask_b32 v10, v10, v15, s21 :: v_dual_cndmask_b32 v14, v11, v16, s6
    dd 0xd501000b, 0x0032230c    ; 083e8: v_cndmask_b32_e64 v11, v12, v17, s12
    dd 0xbf870092    ; 083f0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf249110, 0x6a0d010a, 0x0d16100c    ; 083f4: v_dual_cndmask_b32 v12, v16, v13, vcc_lo :: v_dual_cndmask_b32 v13, v10, v16, s22
    dd 0xcf24910e, 0x0711010c, 0x0c11110a    ; 08400: v_dual_cndmask_b32 v10, v14, v17, s7 :: v_dual_cndmask_b32 v12, v12, v17, s17
    dd 0xbf870002    ; 0840c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x021a1b11    ; 08410: v_cndmask_b32_e32 v13, v17, v13, vcc_lo
    dd 0xbf880f9f    ; 08414: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7cf480, 0x00000a01    ; 08418: ds_store_b128 v1, v[10:13] offset:62592
    dd 0x8c7e177e    ; 08420: s_or_b32 exec_lo, exec_lo, s23
    dd 0xbfa000b0    ; 08424: s_branch 176
    dd 0xbfcb0001    ; 08428: s_wait_tensorcnt 0x1
    dd 0x8b05ff06, 0x00000700    ; 0842c: s_and_b32 s5, s6, 0x700
    dd 0xbe880090    ; 08434: s_mov_b32 s8, 16
    dd 0xbe8c0081    ; 08438: s_mov_b32 s12, 1
    dd 0x810dff02, 0x00006480    ; 0843c: s_add_co_i32 s13, s2, 0x6480
    dd 0x850a8604    ; 08444: s_lshr_b32 s10, s4, 6
    dd 0xbe8b0080    ; 08448: s_mov_b32 s11, 0
    dd 0x36180090    ; 0844c: v_and_b32_e32 v12, 16, v0
    dd 0x84068105    ; 08450: s_lshl_b32 s6, s5, 1
    dd 0xd60b0012, 0x0009ff01, 0x00000090    ; 08454: v_mad_u32_u24 v18, v1, 0x90, s2
    dd 0xaa84ff0a, 0x00001400    ; 08460: s_mul_u64 s[4:5], s[10:11], 0x1400
    dd 0x30181881    ; 08468: v_lshlrev_b32_e32 v12, 1, v12
    dd 0xbf870122    ; 0846c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6460013, 0x04490b0a    ; 08470: v_lshl_add_u32 v19, v10, 5, v18
    dd 0xa9844404    ; 08478: s_add_nc_u64 s[4:5], s[4:5], s[68:69]
    dd 0xd6550014, 0x04300d0b    ; 0847c: v_add3_u32 v20, v11, s6, v12
    dd 0x8c040304    ; 08484: s_or_b32 s4, s4, s3
    dd 0xbf881f9f    ; 08488: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6480, 0x1c000013    ; 0848c: ds_load_b128 v[28:31], v19 offset:25728
    dd 0xdbfc6490, 0x20000013    ; 08494: ds_load_b128 v[32:35], v19 offset:25744
    dd 0xbf880f9f    ; 0849c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc2400, 0x24000014    ; 084a0: ds_load_b128 v[36:39], v20 offset:9216
    dd 0xdbfc2410, 0x28000014    ; 084a8: ds_load_b128 v[40:43], v20 offset:9232
    dd 0xdbfc2450, 0x30000014    ; 084b0: ds_load_b128 v[48:51], v20 offset:9296
    dd 0xdbfc64c0, 0x34000013    ; 084b8: ds_load_b128 v[52:55], v19 offset:25792
    dd 0xdbfc2440, 0x2c000014    ; 084c0: ds_load_b128 v[44:47], v20 offset:9280
    dd 0xdbfc64d0, 0x38000013    ; 084c8: ds_load_b128 v[56:59], v19 offset:25808
    dd 0x84848104    ; 084d0: s_lshl_b64 s[4:5], s[4:5], 1
    dd 0xbfc60004    ; 084d4: s_wait_dscnt 0x4
    dd 0xcc62000a, 0x1a023924    ; 084d8: v_wmma_f32_16x16x32_bf16 v[10:17], v[36:43], v[28:35], 0
    dd 0xbfc60000    ; 084e0: s_wait_dscnt 0x0
    dd 0xbf870005    ; 084e4: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62000a, 0x1c2a692c    ; 084e8: v_wmma_f32_16x16x32_bf16 v[10:17], v[44:51], v[52:59], v[10:17]
    dd 0xbfc60000    ; 084f0: s_wait_dscnt 0x0
    dd 0xa9900446    ; 084f4: s_add_nc_u64 s[16:17], s[70:71], s[4:5]
    dd 0xbe8a00ff, 0x00010000    ; 084f8: s_mov_b32 s10, 0x10000
    dd 0xbe8900ff, 0x0000a000    ; 08500: s_mov_b32 s9, 0xa000
    dd 0xbe8600ff, 0x00100000    ; 08508: s_mov_b32 s6, 0x100000
    dd 0xbe8500ff, 0x00800000    ; 08510: s_mov_b32 s5, 0x800000
    dd 0xbe8400ff, 0x07100000    ; 08518: s_mov_b32 s4, 0x7100000
    dd 0xbe870005    ; 08520: s_mov_b32 s7, s5
    dd 0xa98eff10, 0x00000100    ; 08524: s_add_nc_u64 s[14:15], s[16:17], 0x100
    dd 0xbf870499    ; 0852c: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b03ff0f, 0x01ffffff    ; 08530: s_and_b32 s3, s15, 0x1ffffff
    dd 0x8c0fff03, 0x80000000    ; 08538: s_or_b32 s15, s3, 0x80000000
    dd 0xbf870009    ; 08540: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 08544: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 08550: v_nop
    dd 0xbfcb0001    ; 08554: s_wait_tensorcnt 0x1
    dd 0xbf881f9f    ; 08558: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6d90, 0x20000013    ; 0855c: ds_load_b128 v[32:35], v19 offset:28048
    dd 0xdbfc2480, 0x24000014    ; 08564: ds_load_b128 v[36:39], v20 offset:9344
    dd 0xdbfc2490, 0x28000014    ; 0856c: ds_load_b128 v[40:43], v20 offset:9360
    dd 0xdbfc6d80, 0x1c000013    ; 08574: ds_load_b128 v[28:31], v19 offset:28032
    dd 0xbf880f9f    ; 0857c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2c000013    ; 08580: ds_load_b128 v[44:47], v19 offset:28096
    dd 0xdbfc6dd0, 0x30000013    ; 08588: ds_load_b128 v[48:51], v19 offset:28112
    dd 0xdbfc24d0, 0x38000014    ; 08590: ds_load_b128 v[56:59], v20 offset:9424
    dd 0xdbfc24c0, 0x34000014    ; 08598: ds_load_b128 v[52:55], v20 offset:9408
    dd 0xbfc60004    ; 085a0: s_wait_dscnt 0x4
    dd 0xcc62000a, 0x1c2a3924    ; 085a4: v_wmma_f32_16x16x32_bf16 v[10:17], v[36:43], v[28:35], v[10:17]
    dd 0xbfc60000    ; 085ac: s_wait_dscnt 0x0
    dd 0xbf8704c5    ; 085b0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_1)
    dd 0xcc62000a, 0x1c2a5934    ; 085b4: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[44:51], v[10:17]
    dd 0xbfc60000    ; 085bc: s_wait_dscnt 0x0
    dd 0x810dff02, 0x00006d80    ; 085c0: s_add_co_i32 s13, s2, 0x6d80
    dd 0xa98eff10, 0x00000180    ; 085c8: s_add_nc_u64 s[14:15], s[16:17], 0x180
    dd 0x8b02ff0f, 0x01ffffff    ; 085d0: s_and_b32 s2, s15, 0x1ffffff
    dd 0xbf870499    ; 085d8: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8c0fff02, 0x80000000    ; 085dc: s_or_b32 s15, s2, 0x80000000
    dd 0xd0710001, 0x7c100000, 0x7c7c040c    ; 085e4: tensor_load_to_lds s[12:15], s[4:11] th:TH_LOAD_NT
    dd 0x7e000000    ; 085f0: v_nop
    dd 0xbfcb0001    ; 085f4: s_wait_tensorcnt 0x1
    dd 0xbf881f9f    ; 085f8: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6490, 0x20000013    ; 085fc: ds_load_b128 v[32:35], v19 offset:25744
    dd 0xdbfc2500, 0x24000014    ; 08604: ds_load_b128 v[36:39], v20 offset:9472
    dd 0xdbfc2510, 0x28000014    ; 0860c: ds_load_b128 v[40:43], v20 offset:9488
    dd 0xdbfc6480, 0x1c000013    ; 08614: ds_load_b128 v[28:31], v19 offset:25728
    dd 0xbf880f9f    ; 0861c: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc64c0, 0x2c000013    ; 08620: ds_load_b128 v[44:47], v19 offset:25792
    dd 0xdbfc64d0, 0x30000013    ; 08628: ds_load_b128 v[48:51], v19 offset:25808
    dd 0xdbfc2550, 0x38000014    ; 08630: ds_load_b128 v[56:59], v20 offset:9552
    dd 0xdbfc2540, 0x34000014    ; 08638: ds_load_b128 v[52:55], v20 offset:9536
    dd 0xbfc60004    ; 08640: s_wait_dscnt 0x4
    dd 0xcc62000a, 0x1c2a3924    ; 08644: v_wmma_f32_16x16x32_bf16 v[10:17], v[36:43], v[28:35], v[10:17]
    dd 0xbfc60000    ; 0864c: s_wait_dscnt 0x0
    dd 0xbf870005    ; 08650: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62000a, 0x1c2a5934    ; 08654: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[44:51], v[10:17]
    dd 0xbfcb0000    ; 0865c: s_wait_tensorcnt 0x0
    dd 0xbf881f9f    ; 08660: s_wait_alu depctr_va_vdst(1)
    dd 0xdbfc6d90, 0x20000013    ; 08664: ds_load_b128 v[32:35], v19 offset:28048
    dd 0xdbfc2580, 0x24000014    ; 0866c: ds_load_b128 v[36:39], v20 offset:9600
    dd 0xdbfc2590, 0x28000014    ; 08674: ds_load_b128 v[40:43], v20 offset:9616
    dd 0xdbfc6d80, 0x1c000013    ; 0867c: ds_load_b128 v[28:31], v19 offset:28032
    dd 0xbf880f9f    ; 08684: s_wait_alu depctr_va_vdst(0)
    dd 0xdbfc6dc0, 0x2c000013    ; 08688: ds_load_b128 v[44:47], v19 offset:28096
    dd 0xdbfc6dd0, 0x30000013    ; 08690: ds_load_b128 v[48:51], v19 offset:28112
    dd 0xdbfc25d0, 0x38000014    ; 08698: ds_load_b128 v[56:59], v20 offset:9680
    dd 0xdbfc25c0, 0x34000014    ; 086a0: ds_load_b128 v[52:55], v20 offset:9664
    dd 0xbfc60004    ; 086a8: s_wait_dscnt 0x4
    dd 0xcc62000a, 0x1c2a3924    ; 086ac: v_wmma_f32_16x16x32_bf16 v[10:17], v[36:43], v[28:35], v[10:17]
    dd 0xbfc60000    ; 086b4: s_wait_dscnt 0x0
    dd 0xbf870005    ; 086b8: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0xcc62000a, 0x1c2a5934    ; 086bc: v_wmma_f32_16x16x32_bf16 v[10:17], v[52:59], v[44:51], v[10:17]
    dd 0xbfc60000    ; 086c4: s_wait_dscnt 0x0
    dd 0xbe82206a    ; 086c8: s_and_saveexec_b32 s2, vcc_lo
    dd 0x30020287    ; 086cc: v_lshlrev_b32_e32 v1, 7, v1
    dd 0xbf870001    ; 086d0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x4c020312    ; 086d4: v_sub_nc_u32_e32 v1, v18, v1
    dd 0xbf880f9f    ; 086d8: s_wait_alu depctr_va_vdst(0)
    dd 0xdb7c6480, 0x00000a01    ; 086dc: ds_store_b128 v1, v[10:13] offset:25728
    dd 0x8c7e027e    ; 086e4: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc60000    ; 086e8: s_wait_dscnt 0x0
    dd 0xbe804ec1    ; 086ec: s_barrier_signal -1
    dd 0xbf94ffff    ; 086f0: s_barrier_wait 0xffff
    dd 0xbe82007e    ; 086f4: s_mov_b32 s2, exec_lo
    dd 0x7d9800ff, 0x00000068    ; 086f8: v_cmpx_gt_u32_e32 0x68, v0
    dd 0x8d02027e    ; 08700: s_xor_b32 s2, exec_lo, s2
    dd 0xbfa500d7    ; 08704: s_cbranch_execz 215
    dd 0xbf88ff83    ; 08708: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 0870c: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf870121    ; 08718: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd7390001, 0x0202028b    ; 0871c: v_lshrrev_b16 v1.l, 11, v1.l
    dd 0x7e000000    ; 08724: v_nop
    dd 0x7e16d701    ; 08728: v_cvt_u32_u16_e32 v11, v1.l
    dd 0xd7050001, 0x02013501    ; 0872c: v_mul_lo_u16 v1.l, v1.l, 26
    dd 0xbf870091    ; 08734: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd704000a, 0x02020300    ; 08738: v_sub_nc_u16 v10.l, v0.l, v1.l
    dd 0xd7620001, 0x0201ff0a, 0x000000ff    ; 08740: v_and_b16 v1.l, v10.l, 0xff
    dd 0x361814ff, 0x000000ff    ; 0874c: v_and_b32_e32 v12, 0xff, v10
    dd 0xbe83007e    ; 08754: s_mov_b32 s3, exec_lo
    dd 0xbf870002    ; 08758: s_delay_alu instid0(VALU_DEP_2)
    dd 0x7d720297    ; 0875c: v_cmpx_lt_u16_e32 23, v1.l
    dd 0x8d03037e    ; 08760: s_xor_b32 s3, exec_lo, s3
    dd 0xbfa5002c    ; 08764: s_cbranch_execz 44
    dd 0x301a1683    ; 08768: v_lshlrev_b32_e32 v13, 3, v11
    dd 0xbf870091    ; 0876c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd646000d, 0x0435050c    ; 08770: v_lshl_add_u32 v13, v12, 2, v13
    dd 0x4a241aff, 0x00013c80    ; 08778: v_add_nc_u32_e32 v18, 0x13c80, v13
    dd 0x4a201aff, 0x00013c20    ; 08780: v_add_nc_u32_e32 v16, 0x13c20, v13
    dd 0x4a221aff, 0x00013c40    ; 08788: v_add_nc_u32_e32 v17, 0x13c40, v13
    dd 0x4a1a1aff, 0x00013c60    ; 08790: v_add_nc_u32_e32 v13, 0x13c60, v13
    dd 0xbf880f9f    ; 08798: s_wait_alu depctr_va_vdst(0)
    dd 0xd8dc0800, 0x0e000012    ; 0879c: ds_load_2addr_b32 v[14:15], v18 offset1:8
    dd 0xd8d80000, 0x13000010    ; 087a4: ds_load_b32 v19, v16
    dd 0xd8d80000, 0x14000011    ; 087ac: ds_load_b32 v20, v17
    dd 0xd8d80000, 0x0d00000d    ; 087b4: ds_load_b32 v13, v13
    dd 0xbf88ff87    ; 087bc: s_wait_alu depctr_vm_vsrc(1)
    dd 0xd8dc1810, 0x10000012    ; 087c0: ds_load_2addr_b32 v[16:17], v18 offset0:16 offset1:24
    dd 0xbf88ff83    ; 087c8: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd8d80080, 0x12000012    ; 087cc: ds_load_b32 v18, v18 offset:128
    dd 0xbfc60004    ; 087d4: s_wait_dscnt 0x4
    dd 0x06262680    ; 087d8: v_add_f32_e32 v19, 0, v19
    dd 0xbfc60003    ; 087dc: s_wait_dscnt 0x3
    dd 0xbf8700a1    ; 087e0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06262913    ; 087e4: v_add_f32_e32 v19, v19, v20
    dd 0xbfc60002    ; 087e8: s_wait_dscnt 0x2
    dd 0x061a1b13    ; 087ec: v_add_f32_e32 v13, v19, v13
    dd 0xbf870091    ; 087f0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a1d0d    ; 087f4: v_add_f32_e32 v13, v13, v14
    dd 0x061a1f0d    ; 087f8: v_add_f32_e32 v13, v13, v15
    dd 0xbfc60001    ; 087fc: s_wait_dscnt 0x1
    dd 0xbf870091    ; 08800: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x061a210d    ; 08804: v_add_f32_e32 v13, v13, v16
    dd 0x061a230d    ; 08808: v_add_f32_e32 v13, v13, v17
    dd 0xbfc60000    ; 0880c: s_wait_dscnt 0x0
    dd 0xbf870001    ; 08810: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061a250d    ; 08814: v_add_f32_e32 v13, v13, v18
    dd 0xbe833003    ; 08818: s_and_not1_saveexec_b32 s3, s3
    dd 0xbfa50068    ; 0881c: s_cbranch_execz 104
    dd 0xf4102100, 0xf8000060    ; 08820: s_load_b64 s[4:5], s[0:1], 0x60 nv
    dd 0xbfc70000    ; 08828: s_wait_kmcnt 0x0
    dd 0xbf108004    ; 0882c: s_cmp_eq_u64 s[4:5], 0
    dd 0xbfa20062    ; 08830: s_cbranch_scc1 98
    dd 0x7c780290    ; 08834: v_cmp_gt_u16_e32 vcc_lo, 16, v1.l
    dd 0xcf4110d0, 0x000c0082, 0x0d000b01    ; 08838: v_dual_add_nc_u32 v1, -16, v12 :: v_dual_lshlrev_b32 v13, 2, v11
    dd 0xca2000ff, 0x0e0e18c8, 0x00001200    ; 08844: v_dual_mov_b32 v14, 0x1200 :: v_dual_add_nc_u32 v15, -8, v12
    dd 0x7e2002ff, 0x00002400    ; 08850: v_mov_b32_e32 v16, 0x2400
    dd 0x7e2202ff, 0x00003600    ; 08858: v_mov_b32_e32 v17, 0x3600
    dd 0xbf88ff83    ; 08860: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e2402ff, 0x00004800    ; 08864: v_mov_b32_e32 v18, 0x4800
    dd 0x7e2602ff, 0x00005a00    ; 0886c: v_mov_b32_e32 v19, 0x5a00
    dd 0x7e2802ff, 0x00006c00    ; 08874: v_mov_b32_e32 v20, 0x6c00
    dd 0x7e2a02ff, 0x00007e00    ; 0887c: v_mov_b32_e32 v21, 0x7e00
    dd 0xd5010016, 0x01a900ff, 0x00009000    ; 08884: v_cndmask_b32_e64 v22, 0x9000, 0, vcc_lo
    dd 0xca521901, 0x010e1cff, 0x00009000    ; 08890: v_dual_cndmask_b32 v1, v1, v12 :: v_dual_cndmask_b32 v14, 0x9000, v14
    dd 0x0218190f    ; 0889c: v_cndmask_b32_e32 v12, v15, v12, vcc_lo
    dd 0xca5220ff, 0x0f1022ff, 0x0000a200    ; 088a0: v_dual_cndmask_b32 v15, 0xa200, v16 :: v_dual_cndmask_b32 v16, 0xa200, v17
    dd 0xca5224ff, 0x111226ff, 0x0000b400    ; 088ac: v_dual_cndmask_b32 v17, 0xb400, v18 :: v_dual_cndmask_b32 v18, 0xb400, v19
    dd 0xca5228ff, 0x13142aff, 0x0000c600    ; 088b8: v_dual_cndmask_b32 v19, 0xc600, v20 :: v_dual_cndmask_b32 v20, 0xc600, v21
    dd 0xbf870094    ; 088c4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf451084, 0x00010084, 0x0c000c01    ; 088c8: v_dual_lshlrev_b32 v1, 4, v1 :: v_dual_lshlrev_b32 v12, 4, v12
    dd 0xd6550015, 0x04360316    ; 088d4: v_add3_u32 v21, v22, v1, v13
    dd 0xbf870002    ; 088dc: s_delay_alu instid0(VALU_DEP_2)
    dd 0xd655000e, 0x0436190e    ; 088e0: v_add3_u32 v14, v14, v12, v13
    dd 0xd655000f, 0x0436030f    ; 088e8: v_add3_u32 v15, v15, v1, v13
    dd 0xd6550010, 0x04361910    ; 088f0: v_add3_u32 v16, v16, v12, v13
    dd 0xd6550011, 0x04360311    ; 088f8: v_add3_u32 v17, v17, v1, v13
    dd 0xd6550012, 0x04361912    ; 08900: v_add3_u32 v18, v18, v12, v13
    dd 0xbf880f9f    ; 08908: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x15000015    ; 0890c: ds_load_b32 v21, v21 offset:25728
    dd 0xd8d86480, 0x0e00000e    ; 08914: ds_load_b32 v14, v14 offset:25728
    dd 0xd8d86480, 0x0f00000f    ; 0891c: ds_load_b32 v15, v15 offset:25728
    dd 0xd8d86480, 0x10000010    ; 08924: ds_load_b32 v16, v16 offset:25728
    dd 0xd8d86480, 0x11000011    ; 0892c: ds_load_b32 v17, v17 offset:25728
    dd 0xd8d86480, 0x12000012    ; 08934: ds_load_b32 v18, v18 offset:25728
    dd 0xd6550001, 0x04360313    ; 0893c: v_add3_u32 v1, v19, v1, v13
    dd 0xd655000c, 0x04361914    ; 08944: v_add3_u32 v12, v20, v12, v13
    dd 0xbf881f9f    ; 0894c: s_wait_alu depctr_va_vdst(1)
    dd 0xd8d86480, 0x01000001    ; 08950: ds_load_b32 v1, v1 offset:25728
    dd 0xbf880f9f    ; 08958: s_wait_alu depctr_va_vdst(0)
    dd 0xd8d86480, 0x0c00000c    ; 0895c: ds_load_b32 v12, v12 offset:25728
    dd 0xbfc60007    ; 08964: s_wait_dscnt 0x7
    dd 0x061a2a80    ; 08968: v_add_f32_e32 v13, 0, v21
    dd 0xbfc60006    ; 0896c: s_wait_dscnt 0x6
    dd 0xbf8700a1    ; 08970: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061a1d0d    ; 08974: v_add_f32_e32 v13, v13, v14
    dd 0xbfc60005    ; 08978: s_wait_dscnt 0x5
    dd 0x061a1f0d    ; 0897c: v_add_f32_e32 v13, v13, v15
    dd 0xbfc60004    ; 08980: s_wait_dscnt 0x4
    dd 0xbf8700a1    ; 08984: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x061a210d    ; 08988: v_add_f32_e32 v13, v13, v16
    dd 0xbfc60003    ; 0898c: s_wait_dscnt 0x3
    dd 0x061a230d    ; 08990: v_add_f32_e32 v13, v13, v17
    dd 0xbfc60002    ; 08994: s_wait_dscnt 0x2
    dd 0xbf8700b1    ; 08998: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0x061a250d    ; 0899c: v_add_f32_e32 v13, v13, v18
    dd 0xbfc60001    ; 089a0: s_wait_dscnt 0x1
    dd 0xbf88ff87    ; 089a4: s_wait_alu depctr_vm_vsrc(1)
    dd 0x0602030d    ; 089a8: v_add_f32_e32 v1, v13, v1
    dd 0xbfc60000    ; 089ac: s_wait_dscnt 0x0
    dd 0xbf870001    ; 089b0: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061a1901    ; 089b4: v_add_f32_e32 v13, v1, v12
    dd 0xbfa00001    ; 089b8: s_branch 1
    dd 0x7e1a0280    ; 089bc: v_mov_b32_e32 v13, 0
    dd 0x8c7e037e    ; 089c0: s_or_b32 exec_lo, exec_lo, s3
    dd 0xf41000c0, 0xf80000bc    ; 089c4: s_load_b32 s3, s[0:1], 0xbc nv
    dd 0x4a021621    ; 089cc: v_add_nc_u32_e32 v1, s33, v11
    dd 0xbe84007e    ; 089d0: s_mov_b32 s4, exec_lo
    dd 0xbfc70000    ; 089d4: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 089d8: s_delay_alu instid0(VALU_DEP_1)
    dd 0x7d880203    ; 089dc: v_cmpx_gt_i32_e32 s3, v1
    dd 0xbfa5001e    ; 089e0: s_cbranch_execz 30
    dd 0xf4102180, 0xf8000088    ; 089e4: s_load_b64 s[6:7], s[0:1], 0x88 nv
    dd 0xbe8500ff, 0x000000ff    ; 089ec: s_mov_b32 s5, 0xff
    dd 0xbf8704b9    ; 089f4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_2) | instid1(SALU_CYCLE_1)
    dd 0xcf212080, 0x00000005, 0x0a400a0b    ; 089f8: v_dual_mov_b32 v11, 0 :: v_dual_bitop2_b32 v10, s5, v10 bitop3:0x40
    dd 0x7c9a1ac1    ; 08a04: v_cmp_ne_u32_e32 vcc_lo, -1, v13
    dd 0xbed50080    ; 08a08: s_mov_b32 s85, 0
    dd 0xd6fa000e, 0x01511501    ; 08a0c: v_mad_nc_u64_u32 v[14:15], v1, 10, s[84:85]
    dd 0xbf870133    ; 08a14: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xca621aff, 0x010a1482, 0x7fc00000    ; 08a18: v_dual_cndmask_b32 v1, 0x7fc00000, v13 :: v_dual_lshlrev_b32 v10, 2, v10
    dd 0xbfc70000    ; 08a24: s_wait_kmcnt 0x0
    dd 0xbf88ff83    ; 08a28: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd6fa000c, 0x0019ff0e, 0x00000068    ; 08a2c: v_mad_nc_u64_u32 v[12:13], v14, 0x68, s[6:7]
    dd 0xbf870091    ; 08a38: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd60b000d, 0x0435ff0f, 0x00000068    ; 08a3c: v_mad_u32_u24 v13, v15, 0x68, v13
    dd 0x5014150c    ; 08a48: v_add_nc_u64_e32 v[10:11], v[12:13], v[10:11]
    dd 0xbf880f9f    ; 08a4c: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x00880000, 0x0000000a    ; 08a50: global_store_b32 v[10:11], v1, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 08a5c: s_wait_xcnt 0x0
    dd 0x8c7e047e    ; 08a60: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbe822202    ; 08a64: s_or_saveexec_b32 s2, s2
    dd 0x7e000000    ; 08a68: v_nop
    dd 0x7e000000    ; 08a6c: v_nop
    dd 0x7e000000    ; 08a70: v_nop
    dd 0x7e1c0203    ; 08a74: v_mov_b32_e32 v14, s3
    dd 0x8d7e027e    ; 08a78: s_xor_b32 exec_lo, exec_lo, s2
    dd 0xbfa50004    ; 08a7c: s_cbranch_execz 4
    dd 0xf41000c0, 0xf80000bc    ; 08a80: s_load_b32 s3, s[0:1], 0xbc nv
    dd 0xbfc70000    ; 08a88: s_wait_kmcnt 0x0
    dd 0x7e1c0203    ; 08a8c: v_mov_b32_e32 v14, s3
    dd 0x8c7e027e    ; 08a90: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbfc10000    ; 08a94: s_wait_storecnt 0x0
    dd 0xbf068080    ; 08a98: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 08a9c: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 08aa0: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 08aa4: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 08aa8: s_barrier_signal -3
    dd 0xbf94fffd    ; 08aac: s_barrier_wait 0xfffd
    dd 0xee0ac07c, 0x00040000, 0x00000000    ; 08ab0: global_inv scope:SCOPE_SE
    dd 0x7e040500    ; 08abc: v_readfirstlane_b32 s2, v0
    dd 0xbf88ff83    ; 08ac0: s_wait_alu depctr_vm_vsrc(0)
    dd 0xca100080, 0x10000080    ; 08ac4: v_dual_mov_b32 v16, 0 :: v_dual_mov_b32 v1, 0
    dd 0xcf208080, 0x00000080, 0x0d00000f    ; 08acc: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v13, 0
    dd 0xcf208080, 0x00000080, 0x0a00000c    ; 08ad8: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v10, 0
    dd 0x7e160280    ; 08ae4: v_mov_b32_e32 v11, 0
    dd 0x85028602    ; 08ae8: s_lshr_b32 s2, s2, 6
    dd 0xbf870009    ; 08aec: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x81022102    ; 08af0: s_add_co_i32 s2, s2, s33
    dd 0xbe86007e    ; 08af4: s_mov_b32 s6, exec_lo
    dd 0x7d821c02    ; 08af8: v_cmpx_lt_i32_e32 s2, v14
    dd 0xbfa500d6    ; 08afc: s_cbranch_execz 214
    dd 0xbf850001    ; 08b00: s_clause 0x1
    dd 0xf4102100, 0xf8000060    ; 08b04: s_load_b64 s[4:5], s[0:1], 0x60 nv
    dd 0xf4102200, 0xf8000088    ; 08b0c: s_load_b64 s[8:9], s[0:1], 0x88 nv
    dd 0xbe830080    ; 08b14: s_mov_b32 s3, 0
    dd 0x7e0e0500    ; 08b18: v_readfirstlane_b32 s7, v0
    dd 0xaa8aff02, 0x00000410    ; 08b1c: s_mul_u64 s[10:11], s[2:3], 0x410
    dd 0x85028607    ; 08b24: s_lshr_b32 s2, s7, 6
    dd 0xbfc70000    ; 08b28: s_wait_kmcnt 0x0
    dd 0xbf108004    ; 08b2c: s_cmp_eq_u64 s[4:5], 0
    dd 0xa9840a08    ; 08b30: s_add_nc_u64 s[4:5], s[8:9], s[10:11]
    dd 0x980880c1    ; 08b34: s_cselect_b32 s8, -1, 0
    dd 0xbe900054    ; 08b38: s_mov_b32 s16, s84
    dd 0xbf078954    ; 08b3c: s_cmp_lg_u32 s84, 9
    dd 0x980980c1    ; 08b40: s_cselect_b32 s9, -1, 0
    dd 0xbf870009    ; 08b44: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0x8c080809    ; 08b48: s_or_b32 s8, s9, s8
    dd 0xbf0d8507    ; 08b4c: s_bitcmp1_b32 s7, 5
    dd 0x980780c1    ; 08b50: s_cselect_b32 s7, -1, 0
    dd 0x81022102    ; 08b54: s_add_co_i32 s2, s2, s33
    dd 0x8c070708    ; 08b58: s_or_b32 s7, s8, s7
    dd 0x7c9c1c02    ; 08b5c: v_cmp_ge_u32_e32 vcc_lo, s2, v14
    dd 0x8c026a07    ; 08b60: s_or_b32 s2, s7, vcc_lo
    dd 0xbf870499    ; 08b64: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0xbe872002    ; 08b68: s_and_saveexec_b32 s7, s2
    dd 0x8d02077e    ; 08b6c: s_xor_b32 s2, exec_lo, s7
    dd 0xbfa5002e    ; 08b70: s_cbranch_execz 46
    dd 0x7e020280    ; 08b74: v_mov_b32_e32 v1, 0
    dd 0xbe83007e    ; 08b78: s_mov_b32 s3, exec_lo
    dd 0x7d98348a    ; 08b7c: v_cmpx_gt_u32_e32 10, v26
    dd 0xbfa50005    ; 08b80: s_cbranch_execz 5
    dd 0x1602349a    ; 08b84: v_mul_u32_u24_e32 v1, 26, v26
    dd 0xbf880f9f    ; 08b88: s_wait_alu depctr_va_vdst(0)
    dd 0xee050004, 0x00090001, 0x00006401    ; 08b8c: global_load_b32 v1, v1, s[4:5] offset:100 scale_offset scope:SCOPE_DEV
    dd 0xbfc50000    ; 08b98: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08b9c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbfc00000    ; 08ba0: s_wait_loadcnt 0x0
    dd 0xd7600003, 0x02010101    ; 08ba4: v_readlane_b32 s3, v1, 0
    dd 0xd7600007, 0x02010301    ; 08bac: v_readlane_b32 s7, v1, 1
    dd 0xd7600008, 0x02010501    ; 08bb4: v_readlane_b32 s8, v1, 2
    dd 0xd7600009, 0x02010701    ; 08bbc: v_readlane_b32 s9, v1, 3
    dd 0xd760000a, 0x02010901    ; 08bc4: v_readlane_b32 s10, v1, 4
    dd 0xa0038003    ; 08bcc: s_add_f32 s3, s3, 0
    dd 0xd760000b, 0x02010b01    ; 08bd0: v_readlane_b32 s11, v1, 5
    dd 0xd760000c, 0x02010d01    ; 08bd8: v_readlane_b32 s12, v1, 6
    dd 0xd760000d, 0x02010f01    ; 08be0: v_readlane_b32 s13, v1, 7
    dd 0xa0030703    ; 08be8: s_add_f32 s3, s3, s7
    dd 0xd7600007, 0x02011101    ; 08bec: v_readlane_b32 s7, v1, 8
    dd 0xd760000e, 0x02011301    ; 08bf4: v_readlane_b32 s14, v1, 9
    dd 0xbf870599    ; 08bfc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030803    ; 08c00: s_add_f32 s3, s3, s8
    dd 0xa0030903    ; 08c04: s_add_f32 s3, s3, s9
    dd 0xbf87059b    ; 08c08: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030a03    ; 08c0c: s_add_f32 s3, s3, s10
    dd 0xa0030b03    ; 08c10: s_add_f32 s3, s3, s11
    dd 0xbf87059b    ; 08c14: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030c03    ; 08c18: s_add_f32 s3, s3, s12
    dd 0xa0030d03    ; 08c1c: s_add_f32 s3, s3, s13
    dd 0xbf87059b    ; 08c20: s_delay_alu instid0(SALU_CYCLE_3) | instskip(NEXT) | instid1(SALU_CYCLE_3)
    dd 0xa0030703    ; 08c24: s_add_f32 s3, s3, s7
    dd 0xa0030e03    ; 08c28: s_add_f32 s3, s3, s14
    dd 0xbe872202    ; 08c2c: s_or_saveexec_b32 s7, s2
    dd 0xca100080, 0x0b0a0080    ; 08c30: v_dual_mov_b32 v11, 0 :: v_dual_mov_b32 v10, 0
    dd 0xca100080, 0x0c0c0080    ; 08c38: v_dual_mov_b32 v12, 0 :: v_dual_mov_b32 v13, 0
    dd 0xca100080, 0x0f100080    ; 08c40: v_dual_mov_b32 v15, 0 :: v_dual_mov_b32 v16, 0
    dd 0xbf88ff83    ; 08c48: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e020203    ; 08c4c: v_mov_b32_e32 v1, s3
    dd 0x8d7e077e    ; 08c50: s_xor_b32 exec_lo, exec_lo, s7
    dd 0xbfa5007e    ; 08c54: s_cbranch_execz 126
    dd 0xd701030a, 0x0201211a    ; 08c58: v_sub_co_u32 v10, s3, v26, 16
    dd 0x4a163488    ; 08c60: v_add_nc_u32_e32 v11, 8, v26
    dd 0xd44c0002, 0x02023498    ; 08c64: v_cmp_gt_u32_e64 s2, 24, v26
    dd 0x7c98349a    ; 08c6c: v_cmp_gt_u32_e32 vcc_lo, 26, v26
    dd 0xca100080, 0x01100080    ; 08c70: v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v16, 0
    dd 0xca100080, 0x11120080    ; 08c78: v_dual_mov_b32 v17, 0 :: v_dual_mov_b32 v18, 0
    dd 0xca100080, 0x13140080    ; 08c80: v_dual_mov_b32 v19, 0 :: v_dual_mov_b32 v20, 0
    dd 0xca100080, 0x15160080    ; 08c88: v_dual_mov_b32 v21, 0 :: v_dual_mov_b32 v22, 0
    dd 0xcf208080, 0x00000080, 0x0d000017    ; 08c90: v_dual_mov_b32 v23, 0 :: v_dual_mov_b32 v13, 0
    dd 0xcf209080, 0x0000011a, 0x0a020a18    ; 08c9c: v_dual_mov_b32 v24, 0 :: v_dual_cndmask_b32 v10, v26, v10, s2
    dd 0xbf870001    ; 08ca8: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd501000a, 0x000e170a    ; 08cac: v_cndmask_b32_e64 v10, v10, v11, s3
    dd 0xbe83206a    ; 08cb4: s_and_saveexec_b32 s3, vcc_lo
    dd 0xbfa50024    ; 08cb8: s_cbranch_execz 36
    dd 0x7e160280    ; 08cbc: v_mov_b32_e32 v11, 0
    dd 0xbf870001    ; 08cc0: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652001c, 0x0011050a    ; 08cc4: v_lshl_add_u64 v[28:29], v[10:11], 2, s[4:5]
    dd 0xbf880f9f    ; 08ccc: s_wait_alu depctr_va_vdst(0)
    dd 0xbf850009    ; 08cd0: s_clause 0x9
    dd 0xee05007c, 0x00080001, 0x0000001c    ; 08cd4: global_load_b32 v1, v[28:29], off scope:SCOPE_DEV
    dd 0xee05007c, 0x00080010, 0x0000681c    ; 08ce0: global_load_b32 v16, v[28:29], off offset:104 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080011, 0x0000d01c    ; 08cec: global_load_b32 v17, v[28:29], off offset:208 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080012, 0x0001381c    ; 08cf8: global_load_b32 v18, v[28:29], off offset:312 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080013, 0x0001a01c    ; 08d04: global_load_b32 v19, v[28:29], off offset:416 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080014, 0x0002081c    ; 08d10: global_load_b32 v20, v[28:29], off offset:520 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080015, 0x0002701c    ; 08d1c: global_load_b32 v21, v[28:29], off offset:624 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080016, 0x0002d81c    ; 08d28: global_load_b32 v22, v[28:29], off offset:728 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080017, 0x0003401c    ; 08d34: global_load_b32 v23, v[28:29], off offset:832 scope:SCOPE_DEV
    dd 0xee05007c, 0x00080018, 0x0003a81c    ; 08d40: global_load_b32 v24, v[28:29], off offset:936 scope:SCOPE_DEV
    dd 0xbfc50000    ; 08d4c: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08d50: s_or_b32 exec_lo, exec_lo, s3
    dd 0xbe832002    ; 08d54: s_and_saveexec_b32 s3, s2
    dd 0xbfa5000b    ; 08d58: s_cbranch_execz 11
    dd 0xf4102100, 0xf8000068    ; 08d5c: s_load_b64 s[4:5], s[0:1], 0x68 nv
    dd 0x7e160280    ; 08d64: v_mov_b32_e32 v11, 0
    dd 0xbfc70000    ; 08d68: s_wait_kmcnt 0x0
    dd 0xbf870001    ; 08d6c: s_delay_alu instid0(VALU_DEP_1)
    dd 0xd652000a, 0x0011050a    ; 08d70: v_lshl_add_u64 v[10:11], v[10:11], 2, s[4:5]
    dd 0xbf880f9f    ; 08d78: s_wait_alu depctr_va_vdst(0)
    dd 0xee05007c, 0x0000000d, 0x0000000a    ; 08d7c: global_load_b32 v13, v[10:11], off
    dd 0xbfc50000    ; 08d88: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 08d8c: s_or_b32 exec_lo, exec_lo, s3
    dd 0xf4102080, 0xf8000070    ; 08d90: s_load_b64 s[2:3], s[0:1], 0x70 nv
    dd 0x7e1e0280    ; 08d98: v_mov_b32_e32 v15, 0
    dd 0xbfc70000    ; 08d9c: s_wait_kmcnt 0x0
    dd 0xbf880f83    ; 08da0: s_wait_alu depctr_va_vdst(0) depctr_vm_vsrc(0)
    dd 0xee058002, 0x0000000a, 0x0000000f    ; 08da4: global_load_b96 v[10:12], v15, s[2:3]
    dd 0xbfc50000    ; 08db0: s_wait_xcnt 0x0
    dd 0xbe82206a    ; 08db4: s_and_saveexec_b32 s2, vcc_lo
    dd 0xbfa5001a    ; 08db8: s_cbranch_execz 26
    dd 0xbfc0000a    ; 08dbc: s_wait_loadcnt 0xa
    dd 0x06020280    ; 08dc0: v_add_f32_e32 v1, 0, v1
    dd 0xbfc00009    ; 08dc4: s_wait_loadcnt 0x9
    dd 0xbf8700a1    ; 08dc8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020310    ; 08dcc: v_add_f32_e32 v1, v16, v1
    dd 0xbfc00008    ; 08dd0: s_wait_loadcnt 0x8
    dd 0x06020311    ; 08dd4: v_add_f32_e32 v1, v17, v1
    dd 0xbfc00007    ; 08dd8: s_wait_loadcnt 0x7
    dd 0xbf8700a1    ; 08ddc: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020312    ; 08de0: v_add_f32_e32 v1, v18, v1
    dd 0xbfc00006    ; 08de4: s_wait_loadcnt 0x6
    dd 0x06020313    ; 08de8: v_add_f32_e32 v1, v19, v1
    dd 0xbfc00005    ; 08dec: s_wait_loadcnt 0x5
    dd 0xbf8700a1    ; 08df0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020314    ; 08df4: v_add_f32_e32 v1, v20, v1
    dd 0xbfc00004    ; 08df8: s_wait_loadcnt 0x4
    dd 0x06020315    ; 08dfc: v_add_f32_e32 v1, v21, v1
    dd 0xbfc00003    ; 08e00: s_wait_loadcnt 0x3
    dd 0xbf8700a1    ; 08e04: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x06020316    ; 08e08: v_add_f32_e32 v1, v22, v1
    dd 0xbfc00002    ; 08e0c: s_wait_loadcnt 0x2
    dd 0x06020317    ; 08e10: v_add_f32_e32 v1, v23, v1
    dd 0xbfc00001    ; 08e14: s_wait_loadcnt 0x1
    dd 0xbf88ff83    ; 08e18: s_wait_alu depctr_vm_vsrc(0)
    dd 0xbf870001    ; 08e1c: s_delay_alu instid0(VALU_DEP_1)
    dd 0x061e0318    ; 08e20: v_add_f32_e32 v15, v24, v1
    dd 0x8c7e027e    ; 08e24: s_or_b32 exec_lo, exec_lo, s2
    dd 0xbf870541    ; 08e28: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(SALU_CYCLE_2)
    dd 0xd7600002, 0x0201310f    ; 08e2c: v_readlane_b32 s2, v15, 24
    dd 0xd7600003, 0x0201330f    ; 08e34: v_readlane_b32 s3, v15, 25
    dd 0xa202ff02, 0x384ccccd    ; 08e3c: s_mul_f32 s2, s2, 0x384ccccd
    dd 0xbfc00009    ; 08e44: s_wait_loadcnt 0x9
    dd 0xca100003, 0x01100002    ; 08e48: v_dual_mov_b32 v1, s3 :: v_dual_mov_b32 v16, s2
    dd 0x8c7e077e    ; 08e50: s_or_b32 exec_lo, exec_lo, s7
    dd 0xbed40010    ; 08e54: s_mov_b32 s84, s16
    dd 0x8c7e067e    ; 08e58: s_or_b32 exec_lo, exec_lo, s6
    dd 0xbf068080    ; 08e5c: s_cmp_eq_u32 0, 0
    dd 0xbe804fc1    ; 08e60: s_barrier_signal_isfirst -1
    dd 0xbf94ffff    ; 08e64: s_barrier_wait 0xffff
    dd 0xbfa10001    ; 08e68: s_cbranch_scc0 1
    dd 0xbe804ec3    ; 08e6c: s_barrier_signal -3
    dd 0xf4102100, 0xf8000078    ; 08e70: s_load_b64 s[4:5], s[0:1], 0x78 nv
    dd 0x7e040500    ; 08e78: v_readfirstlane_b32 s2, v0
    dd 0x85038602    ; 08e7c: s_lshr_b32 s3, s2, 6
    dd 0xbf870499    ; 08e80: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x81062103    ; 08e84: s_add_co_i32 s6, s3, s33
    dd 0x7c821c06    ; 08e88: v_cmp_lt_i32_e32 vcc_lo, s6, v14
    dd 0xbfc70000    ; 08e8c: s_wait_kmcnt 0x0
    dd 0xbf118004    ; 08e90: s_cmp_lg_u64 s[4:5], 0
    dd 0x980380c1    ; 08e94: s_cselect_b32 s3, -1, 0
    dd 0xbf870499    ; 08e98: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b036a03    ; 08e9c: s_and_b32 s3, s3, vcc_lo
    dd 0xbe852003    ; 08ea0: s_and_saveexec_b32 s5, s3
    dd 0xbfa5016d    ; 08ea4: s_cbranch_execz 365
    dd 0xbe8300ff, 0x394ccccd    ; 08ea8: s_mov_b32 s3, 0x394ccccd
    dd 0xbfc00006    ; 08eb0: s_wait_loadcnt 0x6
    dd 0xcf0d1003, 0x00010090, 0x13000701    ; 08eb4: v_dual_mul_f32 v1, s3, v1 :: v_dual_lshlrev_b32 v19, 16, v7
    dd 0xbfc00004    ; 08ec0: s_wait_loadcnt 0x4
    dd 0xcf451090, 0x00060090, 0x15000312    ; 08ec4: v_dual_lshlrev_b32 v18, 16, v6 :: v_dual_lshlrev_b32 v21, 16, v3
    dd 0xbe8300ff, 0xffff0000    ; 08ed0: s_mov_b32 s3, 0xffff0000
    dd 0xbf870009    ; 08ed8: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf452090, 0x00020003, 0x07400714    ; 08edc: v_dual_lshlrev_b32 v20, 16, v2 :: v_dual_bitop2_b32 v7, s3, v7 bitop3:0x40
    dd 0x360c0cff, 0xffff0000    ; 08ee8: v_and_b32_e32 v6, 0xffff0000, v6
    dd 0x360606ff, 0xffff0000    ; 08ef0: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0xbe8300ff, 0xffff0000    ; 08ef8: s_mov_b32 s3, 0xffff0000
    dd 0xbfc00002    ; 08f00: s_wait_loadcnt 0x2
    dd 0xcf452090, 0x00090003, 0x02400217    ; 08f04: v_dual_lshlrev_b32 v23, 16, v9 :: v_dual_bitop2_b32 v2, s3, v2 bitop3:0x40
    dd 0xcf451090, 0x00080090, 0x19000516    ; 08f10: v_dual_lshlrev_b32 v22, 16, v8 :: v_dual_lshlrev_b32 v25, 16, v5
    dd 0xbe8300ff, 0xffff0000    ; 08f1c: s_mov_b32 s3, 0xffff0000
    dd 0xbfc00001    ; 08f24: s_wait_loadcnt 0x1
    dd 0xcf452090, 0x00040003, 0x09400918    ; 08f28: v_dual_lshlrev_b32 v24, 16, v4 :: v_dual_bitop2_b32 v9, s3, v9 bitop3:0x40
    dd 0x361010ff, 0xffff0000    ; 08f34: v_and_b32_e32 v8, 0xffff0000, v8
    dd 0x360a0aff, 0xffff0000    ; 08f3c: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 08f44: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbf850001    ; 08f4c: s_clause 0x1
    dd 0xf4102280, 0xf80000a8    ; 08f50: s_load_b64 s[10:11], s[0:1], 0xa8 nv
    dd 0xf41000c0, 0xf80000c0    ; 08f58: s_load_b32 s3, s[0:1], 0xc0 nv
    dd 0x84028302    ; 08f60: s_lshl_b32 s2, s2, 3
    dd 0xbe870080    ; 08f64: s_mov_b32 s7, 0
    dd 0x8b02ff02, 0x00000100    ; 08f68: s_and_b32 s2, s2, 0x100
    dd 0xbf8700c9    ; 08f70: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x8c084402    ; 08f74: s_or_b32 s8, s2, s68
    dd 0xbfc70000    ; 08f78: s_wait_kmcnt 0x0
    dd 0xbf11800a    ; 08f7c: s_cmp_lg_u64 s[10:11], 0
    dd 0x06020203    ; 08f80: v_add_f32_e32 v1, s3, v1
    dd 0x7c2802ff, 0x0f800000    ; 08f84: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v1
    dd 0x102202ff, 0x4f800000    ; 08f8c: v_mul_f32_e32 v17, 0x4f800000, v1
    dd 0xbf870091    ; 08f94: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02022301    ; 08f98: v_cndmask_b32_e32 v1, v1, v17, vcc_lo
    dd 0x7e226701    ; 08f9c: v_sqrt_f32_e32 v17, v1
    dd 0xd47e0002, 0x0201ff01, 0x00000260    ; 08fa0: v_cmp_class_f32_e64 s2, v1, 0x260
    dd 0xbf870095    ; 08fac: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4100c1, 0x00110081, 0x1c00111b    ; 08fb0: v_dual_add_nc_u32 v27, -1, v17 :: v_dual_add_nc_u32 v28, 1, v17
    dd 0xcf4d311b, 0x0111131c, 0x1e01111d    ; 08fbc: v_dual_fma_f32 v29, -v27, v17, v1 :: v_dual_fma_f32 v30, -v28, v17, v1
    dd 0xbf870111    ; 08fc8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4160003, 0x02023a80    ; 08fcc: v_cmp_ge_f32_e64 s3, 0, v29
    dd 0xd4110004, 0x02023c80    ; 08fd4: v_cmp_lt_f32_e64 s4, 0, v30
    dd 0xbf870092    ; 08fdc: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010011, 0x000e3711    ; 08fe0: v_cndmask_b32_e64 v17, v17, v27, s3
    dd 0xd5010011, 0x00123911    ; 08fe8: v_cndmask_b32_e64 v17, v17, v28, s4
    dd 0xbf870091    ; 08ff0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x103622ff, 0x37800000    ; 08ff4: v_mul_f32_e32 v27, 0x37800000, v17
    dd 0x02223711    ; 08ffc: v_cndmask_b32_e32 v17, v17, v27, vcc_lo
    dd 0xbf870091    ; 09000: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a0311    ; 09004: v_cndmask_b32_e64 v1, v17, v1, s2
    dd 0xd6fc7c11, 0x03ca0301    ; 0900c: v_div_scale_f32 v17, null, v1, v1, 1.0
    dd 0xd6fc6a1b, 0x03ca02f2    ; 09014: v_div_scale_f32 v27, vcc_lo, 1.0, v1, 1.0
    dd 0xbf8702a2    ; 0901c: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e385511    ; 09020: v_rcp_f32_e32 v28, v17
    dd 0x7e000000    ; 09024: v_nop
    dd 0xd613001d, 0x23ca3911    ; 09028: v_fma_f32 v29, -v17, v28, 1.0
    dd 0xbf870091    ; 09030: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x5638391d    ; 09034: v_fmac_f32_e32 v28, v29, v28
    dd 0x103a391b    ; 09038: v_mul_f32_e32 v29, v27, v28
    dd 0xbf870091    ; 0903c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd613001e, 0x246e3b11    ; 09040: v_fma_f32 v30, -v17, v29, v27
    dd 0x563a391e    ; 09048: v_fmac_f32_e32 v29, v30, v28
    dd 0xbf870091    ; 0904c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130011, 0x246e3b11    ; 09050: v_fma_f32 v17, -v17, v29, v27
    dd 0xd6370011, 0x04763911    ; 09058: v_div_fmas_f32 v17, v17, v28, v29
    dd 0xbf870091    ; 09060: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd627001c, 0x03ca0311    ; 09064: v_div_fixup_f32 v28, v17, v1, 1.0
    dd 0xcc284012, 0x1202251c    ; 0906c: v_pk_mul_f32 v[18:19], v[28:29], v[18:19] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d1c    ; 09074: v_pk_mul_f32 v[6:7], v[28:29], v[6:7] op_sel_hi:[0,1]
    dd 0xcc284016, 0x12022d1c    ; 0907c: v_pk_mul_f32 v[22:23], v[28:29], v[22:23] op_sel_hi:[0,1]
    dd 0xcc284008, 0x1202111c    ; 09084: v_pk_mul_f32 v[8:9], v[28:29], v[8:9] op_sel_hi:[0,1]
    dd 0xbf870214    ; 0908c: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284012, 0x1a022912    ; 09090: v_pk_mul_f32 v[18:19], v[18:19], v[20:21]
    dd 0xcc284002, 0x1a020506    ; 09098: v_pk_mul_f32 v[2:3], v[6:7], v[2:3]
    dd 0xbf870214    ; 090a0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcc284014, 0x1a023116    ; 090a4: v_pk_mul_f32 v[20:21], v[22:23], v[24:25]
    dd 0xcc284004, 0x1a020908    ; 090ac: v_pk_mul_f32 v[4:5], v[8:9], v[4:5]
    dd 0xbf870214    ; 090b4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00130090, 0x06001201    ; 090b8: v_dual_lshrrev_b32 v1, 16, v19 :: v_dual_lshrrev_b32 v6, 16, v18
    dd 0xcf555090, 0x00030090, 0x08000207    ; 090c4: v_dual_lshrrev_b32 v7, 16, v3 :: v_dual_lshrrev_b32 v8, 16, v2
    dd 0xbf870214    ; 090d0: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xcf555090, 0x00150090, 0x11001409    ; 090d4: v_dual_lshrrev_b32 v9, 16, v21 :: v_dual_lshrrev_b32 v17, 16, v20
    dd 0xcf555090, 0x00050090, 0x17000416    ; 090e0: v_dual_lshrrev_b32 v22, 16, v5 :: v_dual_lshrrev_b32 v23, 16, v4
    dd 0xbf870004    ; 090ec: s_delay_alu instid0(VALU_DEP_4)
    dd 0x36020281    ; 090f0: v_and_b32_e32 v1, 1, v1
    dd 0x360c0c81    ; 090f4: v_and_b32_e32 v6, 1, v6
    dd 0x360e0e81    ; 090f8: v_and_b32_e32 v7, 1, v7
    dd 0x36101081    ; 090fc: v_and_b32_e32 v8, 1, v8
    dd 0x36121281    ; 09100: v_and_b32_e32 v9, 1, v9
    dd 0x36222281    ; 09104: v_and_b32_e32 v17, 1, v17
    dd 0x362c2c81    ; 09108: v_and_b32_e32 v22, 1, v22
    dd 0x362e2e81    ; 0910c: v_and_b32_e32 v23, 1, v23
    dd 0xd6550001, 0x03fe0313, 0x00007fff    ; 09110: v_add3_u32 v1, v19, v1, 0x7fff
    dd 0xd6550006, 0x03fe0d12, 0x00007fff    ; 0911c: v_add3_u32 v6, v18, v6, 0x7fff
    dd 0xd6550003, 0x03fe0f03, 0x00007fff    ; 09128: v_add3_u32 v3, v3, v7, 0x7fff
    dd 0xd6550002, 0x03fe1102, 0x00007fff    ; 09134: v_add3_u32 v2, v2, v8, 0x7fff
    dd 0xd6550007, 0x03fe1315, 0x00007fff    ; 09140: v_add3_u32 v7, v21, v9, 0x7fff
    dd 0xd6550008, 0x03fe2314, 0x00007fff    ; 0914c: v_add3_u32 v8, v20, v17, 0x7fff
    dd 0xd6550005, 0x03fe2d05, 0x00007fff    ; 09158: v_add3_u32 v5, v5, v22, 0x7fff
    dd 0xd6550004, 0x03fe2f04, 0x00007fff    ; 09164: v_add3_u32 v4, v4, v23, 0x7fff
    dd 0x360606ff, 0xffff0000    ; 09170: v_and_b32_e32 v3, 0xffff0000, v3
    dd 0x360404ff, 0xffff0000    ; 09178: v_and_b32_e32 v2, 0xffff0000, v2
    dd 0xbf870214    ; 09180: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0x360a0aff, 0xffff0000    ; 09184: v_and_b32_e32 v5, 0xffff0000, v5
    dd 0x360808ff, 0xffff0000    ; 0918c: v_and_b32_e32 v4, 0xffff0000, v4
    dd 0xbfa10018    ; 09194: s_cbranch_scc0 24
    dd 0xcf555090, 0x00060090, 0x11000109    ; 09198: v_dual_lshrrev_b32 v9, 16, v6 :: v_dual_lshrrev_b32 v17, 16, v1
    dd 0xcf555090, 0x00080090, 0x15000714    ; 091a4: v_dual_lshrrev_b32 v20, 16, v8 :: v_dual_lshrrev_b32 v21, 16, v7
    dd 0xaa82ff06, 0x00002800    ; 091b0: s_mul_u64 s[2:3], s[6:7], 0x2800
    dd 0xbf870192    ; 091b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0x38241302    ; 091bc: v_or_b32_e32 v18, v2, v9
    dd 0x38262303    ; 091c0: v_or_b32_e32 v19, v3, v17
    dd 0x840c8108    ; 091c4: s_lshl_b32 s12, s8, 1
    dd 0x38282904    ; 091c8: v_or_b32_e32 v20, v4, v20
    dd 0xa982020a    ; 091cc: s_add_nc_u64 s[2:3], s[10:11], s[2:3]
    dd 0xbe890007    ; 091d0: s_mov_b32 s9, s7
    dd 0x382a2b05    ; 091d4: v_or_b32_e32 v21, v5, v21
    dd 0xbe8d0007    ; 091d8: s_mov_b32 s13, s7
    dd 0xbf870009    ; 091dc: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xa9820c02    ; 091e0: s_add_nc_u64 s[2:3], s[2:3], s[12:13]
    dd 0xbf880f9f    ; 091e4: s_wait_alu depctr_va_vdst(0)
    dd 0xee074002, 0x09000000, 0x00000044    ; 091e8: global_store_b128 v68, v[18:21], s[2:3]
    dd 0xbfa00001    ; 091f4: s_branch 1
    dd 0xbe890007    ; 091f8: s_mov_b32 s9, s7
    dd 0xbf88ff83    ; 091fc: s_wait_alu depctr_vm_vsrc(0)
    dd 0x362602ff, 0xffff0000    ; 09200: v_and_b32_e32 v19, 0xffff0000, v1
    dd 0x36240cff, 0xffff0000    ; 09208: v_and_b32_e32 v18, 0xffff0000, v6
    dd 0x360e0eff, 0xffff0000    ; 09210: v_and_b32_e32 v7, 0xffff0000, v7
    dd 0x360c10ff, 0xffff0000    ; 09218: v_and_b32_e32 v6, 0xffff0000, v8
    dd 0xbe8200ff, 0xffffff81    ; 09220: s_mov_b32 s2, 0xffffff81
    dd 0xbf870009    ; 09228: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xcf208002, 0x00000080, 0x11000001    ; 0922c: v_dual_mov_b32 v1, s2 :: v_dual_mov_b32 v17, 0
    dd 0x36100083    ; 09238: v_and_b32_e32 v8, 3, v0
    dd 0xd62a0509, 0x04090112    ; 0923c: v_max3_num_f32 v9, |v18|, 0, |v2|
    dd 0xf4102080, 0xf8000098    ; 09244: s_load_b64 s[2:3], s[0:1], 0x98 nv
    dd 0xbe8400ff, 0xc3e00000    ; 0924c: s_mov_b32 s4, 0xc3e00000
    dd 0x362a22ff, 0xffff0000    ; 09254: v_and_b32_e32 v21, 0xffff0000, v17
    dd 0xbf8700c1    ; 0925c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0x7e223915    ; 09260: v_mov_b16_e32 v17.l, v21.l
    dd 0x7c941080    ; 09264: v_cmp_eq_u32_e32 vcc_lo, 0, v8
    dd 0xd62a0608, 0x040e2709    ; 09268: v_max3_num_f32 v8, v9, |v19|, |v3|
    dd 0xaa8aff06, 0x00001400    ; 09270: s_mul_u64 s[10:11], s[6:7], 0x1400
    dd 0xd62a0608, 0x04120d08    ; 09278: v_max3_num_f32 v8, v8, |v6|, |v4|
    dd 0xbf870091    ; 09280: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd62a0608, 0x04160f08    ; 09284: v_max3_num_f32 v8, v8, |v7|, |v5|
    dd 0x7e2802fa, 0xff00ff08    ; 0928c: v_mov_b32_dpp v20, v8 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x7e1202fa, 0xff000008    ; 09294: v_mov_b32_dpp v9, v8 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e2c02fa, 0xff005508    ; 0929c: v_mov_b32_dpp v22, v8 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e2e02fa, 0xff00aa08    ; 092a4: v_mov_b32_dpp v23, v8 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0xbfc70000    ; 092ac: s_wait_kmcnt 0x0
    dd 0xa9820a02    ; 092b0: s_add_nc_u64 s[2:3], s[2:3], s[10:11]
    dd 0xbf8700c9    ; 092b4: s_delay_alu instid0(SALU_CYCLE_1) | instskip(SKIP_3) | instid1(VALU_DEP_1)
    dd 0xa9820802    ; 092b8: s_add_nc_u64 s[2:3], s[2:3], s[8:9]
    dd 0x2c2c2d09    ; 092bc: v_max_num_f32_e32 v22, v9, v22
    dd 0x50108402    ; 092c0: v_add_nc_u64_e32 v[8:9], s[2:3], v[66:67]
    dd 0x2c282917    ; 092c4: v_max_num_f32_e32 v20, v23, v20
    dd 0xd62a0014, 0x03fe2916, 0x38d1b717    ; 092c8: v_max3_num_f32 v20, v22, v20, 0x38d1b717
    dd 0xbf870001    ; 092d4: s_delay_alu instid0(VALU_DEP_1)
    dd 0x102828ff, 0x3b124925    ; 092d8: v_mul_f32_e32 v20, 0x3b124925, v20
    dd 0xbe8200ff, 0x007fffff    ; 092e0: s_mov_b32 s2, 0x7fffff
    dd 0xbf870481    ; 092e8: s_delay_alu instid0(VALU_DEP_1) | instid1(SALU_CYCLE_1)
    dd 0xcf552097, 0x00140002, 0x14401416    ; 092ec: v_dual_lshrrev_b32 v22, 23, v20 :: v_dual_bitop2_b32 v20, s2, v20 bitop3:0x40
    dd 0xbf870091    ; 092f8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd44a0002, 0x02022880    ; 092fc: v_cmp_eq_u32_e64 s2, 0, v20
    dd 0xd5010001, 0x000a02ff, 0xffffff82    ; 09304: v_cndmask_b32_e64 v1, 0xffffff82, v1, s2
    dd 0xbf870091    ; 09310: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a022d01    ; 09314: v_add_nc_u32_e32 v1, v1, v22
    dd 0x30280297    ; 09318: v_lshlrev_b32_e32 v20, 23, v1
    dd 0xbf870091    ; 0931c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4c2828f2    ; 09320: v_sub_nc_u32_e32 v20, 1.0, v20
    dd 0xcc284012, 0x12022514    ; 09324: v_pk_mul_f32 v[18:19], v[20:21], v[18:19] op_sel_hi:[0,1]
    dd 0xcc284002, 0x12020514    ; 0932c: v_pk_mul_f32 v[2:3], v[20:21], v[2:3] op_sel_hi:[0,1]
    dd 0xcc284006, 0x12020d14    ; 09334: v_pk_mul_f32 v[6:7], v[20:21], v[6:7] op_sel_hi:[0,1]
    dd 0xcc284004, 0x12020914    ; 0933c: v_pk_mul_f32 v[4:5], v[20:21], v[4:5] op_sel_hi:[0,1]
    dd 0xbf870004    ; 09344: s_delay_alu instid0(VALU_DEP_4)
    dd 0xd6310013, 0x03fc0913, 0x43e00000    ; 09348: v_med3_num_f32 v19, v19, s4, 0x43e00000
    dd 0xd6310012, 0x03fc0912, 0x43e00000    ; 09354: v_med3_num_f32 v18, v18, s4, 0x43e00000
    dd 0xd6310003, 0x03fc0903, 0x43e00000    ; 09360: v_med3_num_f32 v3, v3, s4, 0x43e00000
    dd 0xd6310002, 0x03fc0902, 0x43e00000    ; 0936c: v_med3_num_f32 v2, v2, s4, 0x43e00000
    dd 0xd6310007, 0x03fc0907, 0x43e00000    ; 09378: v_med3_num_f32 v7, v7, s4, 0x43e00000
    dd 0xd6310006, 0x03fc0906, 0x43e00000    ; 09384: v_med3_num_f32 v6, v6, s4, 0x43e00000
    dd 0xd6310005, 0x03fc0905, 0x43e00000    ; 09390: v_med3_num_f32 v5, v5, s4, 0x43e00000
    dd 0xd6310004, 0x03fc0904, 0x43e00000    ; 0939c: v_med3_num_f32 v4, v4, s4, 0x43e00000
    dd 0xd7690011, 0x02020512    ; 093a8: v_cvt_pk_fp8_f32 v17.l, v18, v2
    dd 0xbf8700a1    ; 093b0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x360422ff, 0x0000ffff    ; 093b4: v_and_b32_e32 v2, 0xffff, v17
    dd 0x7e223915    ; 093bc: v_mov_b16_e32 v17.l, v21.l
    dd 0xd7690011, 0x02020713    ; 093c0: v_cvt_pk_fp8_f32 v17.l, v19, v3
    dd 0xbf870131    ; 093c8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(VALU_DEP_2)
    dd 0xd6560002, 0x04092111    ; 093cc: v_lshl_or_b32 v2, v17, 16, v2
    dd 0x7e223915    ; 093d4: v_mov_b16_e32 v17.l, v21.l
    dd 0xd7690015, 0x02020b07    ; 093d8: v_cvt_pk_fp8_f32 v21.l, v7, v5
    dd 0xd7690011, 0x02020906    ; 093e0: v_cvt_pk_fp8_f32 v17.l, v6, v4
    dd 0xbf870091    ; 093e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360622ff, 0x0000ffff    ; 093ec: v_and_b32_e32 v3, 0xffff, v17
    dd 0xd6560003, 0x040d2115    ; 093f4: v_lshl_or_b32 v3, v21, 16, v3
    dd 0xbf880f9f    ; 093fc: s_wait_alu depctr_va_vdst(0)
    dd 0xee06c07c, 0x01000000, 0x00000008    ; 09400: global_store_b64 v[8:9], v[2:3], off
    dd 0xbfc50000    ; 0940c: s_wait_xcnt 0x0
    dd 0x8b7e6a7e    ; 09410: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa50011    ; 09414: s_cbranch_execz 17
    dd 0xf4102080, 0xf80000a0    ; 09418: s_load_b64 s[2:3], s[0:1], 0xa0 nv
    dd 0xbf88ff83    ; 09420: s_wait_alu depctr_vm_vsrc(0)
    dd 0x38048408    ; 09424: v_or_b32_e32 v2, s8, v66
    dd 0xd7030001, 0x0201ff01, 0x0000007f    ; 09428: v_add_nc_u16 v1.l, v1.l, 0x7f
    dd 0xaa86ff06, 0x000000a0    ; 09434: s_mul_u64 s[6:7], s[6:7], 0xa0
    dd 0xbf870002    ; 0943c: s_delay_alu instid0(VALU_DEP_2)
    dd 0x32040485    ; 09440: v_lshrrev_b32_e32 v2, 5, v2
    dd 0xbfc70000    ; 09444: s_wait_kmcnt 0x0
    dd 0xa9820602    ; 09448: s_add_nc_u64 s[2:3], s[2:3], s[6:7]
    dd 0xbf880f9f    ; 0944c: s_wait_alu depctr_va_vdst(0)
    dd 0xee060002, 0x00800000, 0x00000002    ; 09450: global_store_b8 v2, v1, s[2:3]
    dd 0xbfc50000    ; 0945c: s_wait_xcnt 0x0
    dd 0x8c7e057e    ; 09460: s_or_b32 exec_lo, exec_lo, s5
    dd 0xbf94fffd    ; 09464: s_barrier_wait 0xfffd
    dd 0x7c9800ff, 0x00000068    ; 09468: v_cmp_gt_u32_e32 vcc_lo, 0x68, v0
    dd 0xbf88ff83    ; 09470: s_wait_alu depctr_vm_vsrc(0)
    dd 0xd7050001, 0x0201ff00, 0x0000004f    ; 09474: v_mul_lo_u16 v1.l, v0.l, 0x4f
    dd 0xbf870091    ; 09480: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd7390001, 0x0202028b    ; 09484: v_lshrrev_b16 v1.l, 11, v1.l
    dd 0x7e04d701    ; 0948c: v_cvt_u32_u16_e32 v2, v1.l
    dd 0xbf870091    ; 09490: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x4a040421    ; 09494: v_add_nc_u32_e32 v2, s33, v2
    dd 0xd4410002, 0x02021d02    ; 09498: v_cmp_lt_i32_e64 s2, v2, v14
    dd 0x8b03026a    ; 094a0: s_and_b32 s3, vcc_lo, s2
    dd 0xbf870009    ; 094a4: s_delay_alu instid0(SALU_CYCLE_1)
    dd 0xbe822003    ; 094a8: s_and_saveexec_b32 s2, s3
    dd 0xbfa5001e    ; 094ac: s_cbranch_execz 30
    dd 0xf4102100, 0xf8000088    ; 094b0: s_load_b64 s[4:5], s[0:1], 0x88 nv
    dd 0xd7050001, 0x02013501    ; 094b8: v_mul_lo_u16 v1.l, v1.l, 26
    dd 0xca100080, 0x030800c1    ; 094c0: v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v8, -1
    dd 0xbed50080    ; 094c8: s_mov_b32 s85, 0
    dd 0xbf870199    ; 094cc: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd6fa0004, 0x01511502    ; 094d0: v_mad_nc_u64_u32 v[4:5], v2, 10, s[84:85]
    dd 0xd7040001, 0x02020300    ; 094d8: v_sub_nc_u16 v1.l, v0.l, v1.l
    dd 0xbf870091    ; 094e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x360202ff, 0x000000ff    ; 094e4: v_and_b32_e32 v1, 0xff, v1
    dd 0x30040282    ; 094ec: v_lshlrev_b32_e32 v2, 2, v1
    dd 0xbfc70000    ; 094f0: s_wait_kmcnt 0x0
    dd 0xbf870094    ; 094f4: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6fa0006, 0x0011ff04, 0x00000068    ; 094f8: v_mad_nc_u64_u32 v[6:7], v4, 0x68, s[4:5]
    dd 0xd60b0007, 0x041dff05, 0x00000068    ; 09504: v_mad_u32_u24 v7, v5, 0x68, v7
    dd 0xbf870001    ; 09510: s_delay_alu instid0(VALU_DEP_1)
    dd 0x50040506    ; 09514: v_add_nc_u64_e32 v[2:3], v[6:7], v[2:3]
    dd 0xbf880f9f    ; 09518: s_wait_alu depctr_va_vdst(0)
    dd 0xee06807c, 0x04080000, 0x00000002    ; 0951c: global_store_b32 v[2:3], v8, off scope:SCOPE_DEV
    dd 0xbfc50000    ; 09528: s_wait_xcnt 0x0
    dd 0x8c7e027e    ; 0952c: s_or_b32 exec_lo, exec_lo, s2
    dd 0xf4102080, 0xf8000060    ; 09530: s_load_b64 s[2:3], s[0:1], 0x60 nv
    dd 0xbe850080    ; 09538: s_mov_b32 s5, 0
    dd 0x7e080500    ; 0953c: v_readfirstlane_b32 s4, v0
    dd 0x85068604    ; 09540: s_lshr_b32 s6, s4, 6
    dd 0xbfc70000    ; 09544: s_wait_kmcnt 0x0
    dd 0xbf118002    ; 09548: s_cmp_lg_u64 s[2:3], 0
    dd 0x980280c1    ; 0954c: s_cselect_b32 s2, -1, 0
    dd 0xbf068954    ; 09550: s_cmp_eq_u32 s84, 9
    dd 0x980380c1    ; 09554: s_cselect_b32 s3, -1, 0
    dd 0xbf0c8504    ; 09558: s_bitcmp0_b32 s4, 5
    dd 0x980480c1    ; 0955c: s_cselect_b32 s4, -1, 0
    dd 0x81062106    ; 09560: s_add_co_i32 s6, s6, s33
    dd 0x8b030403    ; 09564: s_and_b32 s3, s3, s4
    dd 0x7c821c06    ; 09568: v_cmp_lt_i32_e32 vcc_lo, s6, v14
    dd 0x8b020203    ; 0956c: s_and_b32 s2, s3, s2
    dd 0xbf870499    ; 09570: s_delay_alu instid0(SALU_CYCLE_1) | instskip(NEXT) | instid1(SALU_CYCLE_1)
    dd 0x8b026a02    ; 09574: s_and_b32 s2, s2, vcc_lo
    dd 0xbe832002    ; 09578: s_and_saveexec_b32 s3, s2
    dd 0xbfa50144    ; 0957c: s_cbranch_execz 324
    dd 0xf4102180, 0xf80000c0    ; 09580: s_load_b64 s[6:7], s[0:1], 0xc0 nv
    dd 0x7e040500    ; 09588: v_readfirstlane_b32 s2, v0
    dd 0x36000098    ; 0958c: v_and_b32_e32 v0, 24, v0
    dd 0xf4102200, 0xf8000058    ; 09590: s_load_b64 s[8:9], s[0:1], 0x58 nv
    dd 0x85038602    ; 09598: s_lshr_b32 s3, s2, 6
    dd 0xbf8704a1    ; 0959c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(SALU_CYCLE_1)
    dd 0xd44a0002, 0x02020090    ; 095a0: v_cmp_eq_u32_e64 s2, 16, v0
    dd 0x81042103    ; 095a8: s_add_co_i32 s4, s3, s33
    dd 0xaa84ff04, 0x00000060    ; 095ac: s_mul_u64 s[4:5], s[4:5], 0x60
    dd 0xbfc70000    ; 095b4: s_wait_kmcnt 0x0
    dd 0x06002006    ; 095b8: v_add_f32_e32 v0, s6, v16
    dd 0xa9880408    ; 095bc: s_add_nc_u64 s[8:9], s[8:9], s[4:5]
    dd 0xbf8700a1    ; 095c0: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x7c2800ff, 0x0f800000    ; 095c4: v_cmp_gt_f32_e32 vcc_lo, 0xf800000, v0
    dd 0x100200ff, 0x4f800000    ; 095cc: v_mul_f32_e32 v1, 0x4f800000, v0
    dd 0x02000300    ; 095d4: v_cndmask_b32_e32 v0, v0, v1, vcc_lo
    dd 0xbf8702b1    ; 095d8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_2) | instid1(TRANS32_DEP_1)
    dd 0x7e026700    ; 095dc: v_sqrt_f32_e32 v1, v0
    dd 0xd47e0003, 0x0201ff00, 0x00000260    ; 095e0: v_cmp_class_f32_e64 s3, v0, 0x260
    dd 0xbf88ff83    ; 095ec: s_wait_alu depctr_vm_vsrc(0)
    dd 0xcf4100c1, 0x00010081, 0x03000102    ; 095f0: v_dual_add_nc_u32 v2, -1, v1 :: v_dual_add_nc_u32 v3, 1, v1
    dd 0xbf870091    ; 095fc: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xcf4d3102, 0x00011303, 0x05000104    ; 09600: v_dual_fma_f32 v4, -v2, v1, v0 :: v_dual_fma_f32 v5, -v3, v1, v0
    dd 0xd4160004, 0x02020880    ; 0960c: v_cmp_ge_f32_e64 s4, 0, v4
    dd 0xbf870112    ; 09614: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_2)
    dd 0xd4110005, 0x02020a80    ; 09618: v_cmp_lt_f32_e64 s5, 0, v5
    dd 0xd5010001, 0x00120501    ; 09620: v_cndmask_b32_e64 v1, v1, v2, s4
    dd 0xbf870091    ; 09628: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x00160701    ; 0962c: v_cndmask_b32_e64 v1, v1, v3, s5
    dd 0x100402ff, 0x37800000    ; 09634: v_mul_f32_e32 v2, 0x37800000, v1
    dd 0xbf870091    ; 0963c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x02020501    ; 09640: v_cndmask_b32_e32 v1, v1, v2, vcc_lo
    dd 0xd5010000, 0x000e0101    ; 09644: v_cndmask_b32_e64 v0, v1, v0, s3
    dd 0xbf870121    ; 0964c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_2)
    dd 0xd6fc7c01, 0x03ca0100    ; 09650: v_div_scale_f32 v1, null, v0, v0, 1.0
    dd 0xd6fc6a02, 0x03ca00f2    ; 09658: v_div_scale_f32 v2, vcc_lo, 1.0, v0, 1.0
    dd 0x7e065501    ; 09660: v_rcp_f32_e32 v3, v1
    dd 0x7e000000    ; 09664: v_nop
    dd 0xbf870095    ; 09668: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6130004, 0x23ca0701    ; 0966c: v_fma_f32 v4, -v1, v3, 1.0
    dd 0x56060704    ; 09674: v_fmac_f32_e32 v3, v4, v3
    dd 0xbf870091    ; 09678: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10080702    ; 0967c: v_mul_f32_e32 v4, v2, v3
    dd 0xd6130005, 0x240a0901    ; 09680: v_fma_f32 v5, -v1, v4, v2
    dd 0xbf870091    ; 09688: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x56080705    ; 0968c: v_fmac_f32_e32 v4, v5, v3
    dd 0xd6130001, 0x240a0901    ; 09690: v_fma_f32 v1, -v1, v4, v2
    dd 0xbf870091    ; 09698: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd6370001, 0x04120701    ; 0969c: v_div_fmas_f32 v1, v1, v3, v4
    dd 0xd6270000, 0x03ca0101    ; 096a4: v_div_fixup_f32 v0, v1, v0, 1.0
    dd 0xbf870001    ; 096ac: s_delay_alu instid0(VALU_DEP_1)
    dd 0x1000010f    ; 096b0: v_mul_f32_e32 v0, v15, v0
    dd 0xbe832002    ; 096b4: s_and_saveexec_b32 s3, s2
    dd 0xbfa50055    ; 096b8: s_cbranch_execz 85
    dd 0xbe82007e    ; 096bc: s_mov_b32 s2, exec_lo
    dd 0x7d923493    ; 096c0: v_cmpx_lt_u32_e32 19, v26
    dd 0x8d04027e    ; 096c4: s_xor_b32 s4, exec_lo, s2
    dd 0xbfa50025    ; 096c8: s_cbranch_execz 37
    dd 0xbfc00000    ; 096cc: s_wait_loadcnt 0x0
    dd 0x1002010b    ; 096d0: v_mul_f32_e32 v1, v11, v0
    dd 0xbf870091    ; 096d4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0602030d    ; 096d8: v_add_f32_e32 v1, v13, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 096dc: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 096e4: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0002, 0x020202ff, 0xc2b17218    ; 096ec: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v1
    dd 0xbf8700a3    ; 096f8: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 096fc: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e084702    ; 09708: v_rndne_f32_e32 v4, v2
    dd 0xc88a0701, 0x01020902, 0xb2a5705f    ; 0970c: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v4
    dd 0x7e061104    ; 09718: v_cvt_i32_f32_e32 v3, v4
    dd 0xbf870092    ; 0971c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 09720: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 09724: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 09728: v_nop
    dd 0xbf870095    ; 0972c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 09730: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 09738: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 0973c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a02ff, 0x7f800000    ; 09740: v_cndmask_b32_e64 v1, 0x7f800000, v1, s2
    dd 0x060202f2    ; 0974c: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 09750: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 09754: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 09758: v_nop
    dd 0x06020301    ; 0975c: v_add_f32_e32 v1, v1, v1
    dd 0xbe843004    ; 09760: s_and_not1_saveexec_b32 s4, s4
    dd 0xbfa50025    ; 09764: s_cbranch_execz 37
    dd 0xbfc00000    ; 09768: s_wait_loadcnt 0x0
    dd 0x1002010a    ; 0976c: v_mul_f32_e32 v1, v10, v0
    dd 0xbf870091    ; 09770: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x0602030d    ; 09774: v_add_f32_e32 v1, v13, v1
    dd 0x100402ff, 0xbfb8aa3b    ; 09778: v_mul_f32_e32 v2, 0xbfb8aa3b, v1
    dd 0x7c3c02ff, 0x42ce8ed0    ; 09780: v_cmp_nlt_f32_e32 vcc_lo, 0x42ce8ed0, v1
    dd 0xd41b0002, 0x020202ff, 0xc2b17218    ; 09788: v_cmp_ngt_f32_e64 s2, 0xc2b17218, v1
    dd 0xbf8700a3    ; 09794: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130003, 0x8409ff01, 0xbfb8aa3b    ; 09798: v_fma_f32 v3, v1, 0xbfb8aa3b, -v2
    dd 0x7e084702    ; 097a4: v_rndne_f32_e32 v4, v2
    dd 0xc88a0701, 0x01020902, 0xb2a5705f    ; 097a8: v_dual_fmamk_f32 v1, v1, 0xb2a5705f, v3 :: v_dual_sub_f32 v2, v2, v4
    dd 0x7e061104    ; 097b4: v_cvt_i32_f32_e32 v3, v4
    dd 0xbf870092    ; 097b8: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020302    ; 097bc: v_add_f32_e32 v1, v2, v1
    dd 0x7e024b01    ; 097c0: v_exp_f32_e32 v1, v1
    dd 0x7e000000    ; 097c4: v_nop
    dd 0xbf870095    ; 097c8: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0001, 0x02020701    ; 097cc: v_ldexp_f32 v1, v1, v3
    dd 0x02020280    ; 097d4: v_cndmask_b32_e32 v1, 0, v1, vcc_lo
    dd 0xbf870091    ; 097d8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010001, 0x000a02ff, 0x7f800000    ; 097dc: v_cndmask_b32_e64 v1, 0x7f800000, v1, s2
    dd 0x060202f2    ; 097e8: v_add_f32_e32 v1, 1.0, v1
    dd 0xbf8702a1    ; 097ec: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 097f0: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 097f4: v_nop
    dd 0x06020207    ; 097f8: v_add_f32_e32 v1, s7, v1
    dd 0x8c7e047e    ; 097fc: s_or_b32 exec_lo, exec_lo, s4
    dd 0xbf880f9f    ; 09800: s_wait_alu depctr_va_vdst(0)
    dd 0xee068008, 0x00810000, 0xffffc01a    ; 09804: global_store_b32 v26, v1, s[8:9] offset:-64 scale_offset
    dd 0xbfc50000    ; 09810: s_wait_xcnt 0x0
    dd 0x8c7e037e    ; 09814: s_or_b32 exec_lo, exec_lo, s3
    dd 0x7c983490    ; 09818: v_cmp_gt_u32_e32 vcc_lo, 16, v26
    dd 0x8b7e6a7e    ; 0981c: s_and_b32 exec_lo, exec_lo, vcc_lo
    dd 0xbfa5009b    ; 09820: s_cbranch_execz 155
    dd 0xbfc00000    ; 09824: s_wait_loadcnt 0x0
    dd 0x1000010c    ; 09828: v_mul_f32_e32 v0, v12, v0
    dd 0xf4100040, 0xf80000c8    ; 0982c: s_load_b32 s1, s[0:1], 0xc8 nv
    dd 0xbf8700a1    ; 09834: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0x0600010d    ; 09838: v_add_f32_e32 v0, v13, v0
    dd 0xbf88ff83    ; 0983c: s_wait_alu depctr_vm_vsrc(0)
    dd 0x7e0202fa, 0xff000000    ; 09840: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 09848: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 09850: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 09858: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf8700b2    ; 09860: s_delay_alu instid0(VALU_DEP_2) | instskip(SKIP_2) | instid1(VALU_DEP_1)
    dd 0xd62a0001, 0x040e0501    ; 09864: v_max3_num_f32 v1, v1, v2, v3
    dd 0xbfc70000    ; 0986c: s_wait_kmcnt 0x0
    dd 0xbf048101    ; 09870: s_cmp_lt_i32 s1, 1
    dd 0x2c020901    ; 09874: v_max_num_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 09878: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x08000300    ; 0987c: v_sub_f32_e32 v0, v0, v1
    dd 0x100200ff, 0x3fb8aa3b    ; 09880: v_mul_f32_e32 v1, 0x3fb8aa3b, v0
    dd 0x7c3600ff, 0xc2ce8ed0    ; 09888: v_cmp_ngt_f32_e32 vcc_lo, 0xc2ce8ed0, v0
    dd 0xd41e0000, 0x020200ff, 0x42b17218    ; 09890: v_cmp_nlt_f32_e64 s0, 0x42b17218, v0
    dd 0xbf8700a3    ; 0989c: s_delay_alu instid0(VALU_DEP_3) | instskip(SKIP_1) | instid1(VALU_DEP_1)
    dd 0xd6130002, 0x8405ff00, 0x3fb8aa3b    ; 098a0: v_fma_f32 v2, v0, 0x3fb8aa3b, -v1
    dd 0x7e064701    ; 098ac: v_rndne_f32_e32 v3, v1
    dd 0xc88a0500, 0x00000701, 0x32a5705f    ; 098b0: v_dual_fmamk_f32 v0, v0, 0x32a5705f, v2 :: v_dual_sub_f32 v1, v1, v3
    dd 0x7e041103    ; 098bc: v_cvt_i32_f32_e32 v2, v3
    dd 0xbf870092    ; 098c0: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06000101    ; 098c4: v_add_f32_e32 v0, v1, v0
    dd 0x7e004b00    ; 098c8: v_exp_f32_e32 v0, v0
    dd 0x7e000000    ; 098cc: v_nop
    dd 0xbf870095    ; 098d0: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd71c0000, 0x02020500    ; 098d4: v_ldexp_f32 v0, v0, v2
    dd 0x02000080    ; 098dc: v_cndmask_b32_e32 v0, 0, v0, vcc_lo
    dd 0xbf870091    ; 098e0: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0xd5010000, 0x000200ff, 0x7f800000    ; 098e4: v_cndmask_b32_e64 v0, 0x7f800000, v0, s0
    dd 0x7e0202fa, 0xff000000    ; 098f0: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 098f8: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 09900: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 09908: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0xbf870093    ; 09910: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 09914: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 09918: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 0991c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 09920: v_add_f32_e32 v1, v1, v4
    dd 0x7e025501    ; 09924: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 09928: v_nop
    dd 0xbf870095    ; 0992c: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 09930: v_mul_f32_e32 v0, v0, v1
    dd 0x06000007    ; 09934: v_add_f32_e32 v0, s7, v0
    dd 0xbfa20051    ; 09938: s_cbranch_scc1 81
    dd 0xbf8701c1    ; 0993c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_3) | instid1(VALU_DEP_3)
    dd 0xca100100, 0x01020100    ; 09940: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0x7e060300    ; 09948: v_mov_b32_e32 v3, v0
    dd 0xbf068101    ; 0994c: s_cmp_eq_u32 s1, 1
    dd 0x7e080300    ; 09950: v_mov_b32_e32 v4, v0
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 09954: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 09960: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 0996c: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xbf870194    ; 09978: s_delay_alu instid0(VALU_DEP_4) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 0997c: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0x06020501    ; 09988: v_add_f32_e32 v1, v1, v2
    dd 0xbf870091    ; 0998c: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 09990: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 09994: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 09998: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020207    ; 0999c: v_add_f32_e32 v1, s7, v1
    dd 0x7e025501    ; 099a0: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 099a4: v_nop
    dd 0xbf870005    ; 099a8: s_delay_alu instid0(TRANS32_DEP_1)
    dd 0x10000300    ; 099ac: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa20033    ; 099b0: s_cbranch_scc1 51
    dd 0x8100c101    ; 099b4: s_add_co_i32 s0, s1, -1
    dd 0xbf8701d1    ; 099b8: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_4) | instid1(VALU_DEP_3)
    dd 0x7e0202fa, 0xff000000    ; 099bc: v_mov_b32_dpp v1, v0 quad_perm:[0,0,0,0] row_mask:0xf bank_mask:0xf
    dd 0x7e0402fa, 0xff005500    ; 099c4: v_mov_b32_dpp v2, v0 quad_perm:[1,1,1,1] row_mask:0xf bank_mask:0xf
    dd 0x7e0602fa, 0xff00aa00    ; 099cc: v_mov_b32_dpp v3, v0 quad_perm:[2,2,2,2] row_mask:0xf bank_mask:0xf
    dd 0x7e0802fa, 0xff00ff00    ; 099d4: v_mov_b32_dpp v4, v0 quad_perm:[3,3,3,3] row_mask:0xf bank_mask:0xf
    dd 0x8100c100    ; 099dc: s_add_co_i32 s0, s0, -1
    dd 0x06020501    ; 099e0: v_add_f32_e32 v1, v1, v2
    dd 0xbf068000    ; 099e4: s_cmp_eq_u32 s0, 0
    dd 0xbf870091    ; 099e8: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020701    ; 099ec: v_add_f32_e32 v1, v1, v3
    dd 0x06020901    ; 099f0: v_add_f32_e32 v1, v1, v4
    dd 0xbf870091    ; 099f4: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020207    ; 099f8: v_add_f32_e32 v1, s7, v1
    dd 0x7e025501    ; 099fc: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 09a00: v_nop
    dd 0xbf870095    ; 09a04: s_delay_alu instid0(TRANS32_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x10000300    ; 09a08: v_mul_f32_e32 v0, v0, v1
    dd 0xca100100, 0x01020100    ; 09a0c: v_dual_mov_b32 v1, v0 :: v_dual_mov_b32 v2, v0
    dd 0xca100100, 0x03040100    ; 09a14: v_dual_mov_b32 v3, v0 :: v_dual_mov_b32 v4, v0
    dd 0xbf870192    ; 09a1c: s_delay_alu instid0(VALU_DEP_2) | instskip(NEXT) | instid1(VALU_DEP_3)
    dd 0xd65b0001, 0x03fdff01, 0x32103210    ; 09a20: v_permlane16_b32 v1, v1, 0x32103210, 0x32103210
    dd 0xd65b0002, 0x03fdff02, 0x76547654    ; 09a2c: v_permlane16_b32 v2, v2, 0x76547654, 0x76547654
    dd 0xbf870213    ; 09a38: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_4)
    dd 0xd65b0003, 0x03fdff03, 0xba98ba98    ; 09a3c: v_permlane16_b32 v3, v3, 0xba98ba98, 0xba98ba98
    dd 0xd65b0004, 0x03fdff04, 0xfedcfedc    ; 09a48: v_permlane16_b32 v4, v4, 0xfedcfedc, 0xfedcfedc
    dd 0xbf870093    ; 09a54: s_delay_alu instid0(VALU_DEP_3) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020501    ; 09a58: v_add_f32_e32 v1, v1, v2
    dd 0x06020701    ; 09a5c: v_add_f32_e32 v1, v1, v3
    dd 0xbf870091    ; 09a60: s_delay_alu instid0(VALU_DEP_1) | instskip(NEXT) | instid1(VALU_DEP_1)
    dd 0x06020901    ; 09a64: v_add_f32_e32 v1, v1, v4
    dd 0x06020207    ; 09a68: v_add_f32_e32 v1, s7, v1
    dd 0xbf8702a1    ; 09a6c: s_delay_alu instid0(VALU_DEP_1) | instskip(SKIP_1) | instid1(TRANS32_DEP_1)
    dd 0x7e025501    ; 09a70: v_rcp_f32_e32 v1, v1
    dd 0x7e000000    ; 09a74: v_nop
    dd 0x10000300    ; 09a78: v_mul_f32_e32 v0, v0, v1
    dd 0xbfa1ffce    ; 09a7c: s_cbranch_scc0 65486
    dd 0xbf880f9f    ; 09a80: s_wait_alu depctr_va_vdst(0)
    dd 0xee068008, 0x00010000, 0x0000201a    ; 09a84: global_store_b32 v26, v0, s[8:9] offset:32 scale_offset
    dd 0xbfb60003    ; 09a90: s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)
    dd 0xbfb00000    ; 09a94: s_endpgm
